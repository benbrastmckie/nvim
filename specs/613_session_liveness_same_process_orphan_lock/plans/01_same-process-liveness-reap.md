# Implementation Plan: Task #613

- **Task**: 613 - Make session liveness distinguish a dead same-process session from a live one, so an orphaned lock stops blocking acquire forever
- **Status**: [IMPLEMENTING]
- **Effort**: 8 hours
- **Dependencies**: None (ancestry only — tasks 272, 81, 310, all closed)
- **Research Inputs**: specs/613_session_liveness_same_process_orphan_lock/reports/01_same-process-liveness-gap.md
- **Artifacts**: plans/01_same-process-liveness-reap.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/context/standards/artifact-management.md
  - .claude/context/workflows/tasks.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `3623fc2464828ecfceb4d910dc28f87e57b6077e`

## Overview

`session_liveness()` returns `pid-alive` whenever the registry entry's recorded pid is alive and
its own heartbeat is within `SESSION_REGISTRY_REAP_MIN` (240 min). For a Claude Code session that
pid is `pid_source: ancestor-claude` — the shared host process — so every session ever registered
from one `claude` process reads as pid-alive for up to four hours past its own last heartbeat,
and two other call sites that never consult the registry at all (`cmd_acquire`'s own-task
stale-override and `cmd_reap`'s pid floor) read it as alive *without any time bound*. The fix is
threefold: give `session_liveness()` a caller-supplied freshness band so a task-lock consumer can
ask at task-lock timescales instead of registry-housekeeping timescales; route the two raw-pid
sites through that same banded verdict keyed on the holder's already-recorded `session_id`; and
close the two diagnostic defects that made the incident unreadable and unrecoverable (`check`
reporting `free` while `acquire` refuses, and `reap` having no call site an `/orchestrate` run
ever reaches). Done when a registered-then-abandoned same-process session's lock becomes
overridable and reapable once its own heartbeat is stale past the new band, with every existing
`session-reap`/`session-list`/batch-admission caller byte-identical.

### Research Integration

The research report (`reports/01_same-process-liveness-gap.md`) is integrated as follows:

- Its primary recommendation — parameterize the freshness band rather than mutate the shared
  default — is adopted verbatim as Phase 1, including its explicit requirement that
  `session-reap`, `session-list`, and `session_contention()`'s own housekeeping cadence stay on
  240.
- Its "two raw-pid gaps" finding (`task-lock.sh:1171`, `task-lock.sh:1474`) is adopted as Phase 3,
  including its ruling that a holder whose `session_id` has no registry entry falls through to
  "not pid-alive" — with one plan-time addition (see Decisions): that fall-through is gated on the
  holder's `pid_source`, so a holder whose pid genuinely *is* 1:1 with its process keeps today's
  protection.
- Its two confirmed diagnostic defects become Phases 4 and 5.
- Its deliberately-deferred decision ("did not propose a concrete band value") is settled in
  Decisions below.
- **One correction to the report, found at plan time** (see Decisions): the report names *two*
  task-lock consumers of `session_liveness()`'s verdict and rules `session_contention()`'s cadence
  "correct as-is". There is a THIRD consumer on the same hot path — `cmd_acquire`'s
  session-registry contention pass (`task-lock.sh:1093-1123`), which consumes the verdict
  indirectly through `cmd_session_list`'s `live` flag — and it would independently ABORT the
  very acquire this task exists to unblock. Phase 2 therefore also gives `session-list` an
  opt-in band, consumed only by that one pass.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch and no roadmap flag was set; `specs/ROADMAP.md`
was not consulted and is not written by this plan.

### Carried-Figure Re-Validation

Every trigger-class claim in the dispatch `## Description` was re-derived against live state at
plan time (source store: `agent-system/extensions/core/`, starting commit `3623fc2`):

| Claim from the description | Verdict |
|---|---|
| `session_liveness()` confirms liveness with `kill -0` on the registry's recorded pid | CONFIRMED — `task-lock.sh:2110` |
| That pid is `pid_source: ancestor-claude`, shared across sessions in one `claude` process | CONFIRMED — `resolve_session_pid()`, `task-lock.sh:604-645` |
| The stale-overlap escalation aborts on `liveness_reason=pid-alive`, overriding the 30-minute stale-heartbeat threshold | CONFIRMED — `task-lock.sh:1065-1088`; `TASK_LOCK_STALE_MIN=30` at `task-lock.sh:307` |
| `reap`'s 120-minute threshold is unreachable from the orchestrator | CONFIRMED — `TASK_LOCK_REAP_MIN=$(( TASK_LOCK_STALE_MIN * 4 ))` = 120 at `task-lock.sh:315`; the only executable `task-lock.sh reap` call site in the source store is `skills/skill-refresh/SKILL.md:202,204` |
| `check N` reports `free` while `acquire` refuses | CONFIRMED structurally — `cmd_check` returns `free` at `task-lock.sh:1359-1363` before any scan; `cmd_acquire`'s cross-task scan at `task-lock.sh:1043-1123` has no analogue there |
| The header already forbids pid-equality self-exclusion in the opposite direction | CONFIRMED — `task-lock.sh:192` and `context/patterns/task-lock.md`'s "Keyed on `session_id`, never on `pid`" paragraph |
| The inverse hazard (a dead same-process session reading as live) is unaddressed | CONFIRMED — no occurrence in `context/patterns/task-lock.md`; `scripts/tests/test-task-lock-liveness.sh` (305 lines) has no case for a stale-but-same-pid entry inside the 240-minute band |

One citation in the report's own `Sources/Inputs` block is corrected here: `test-task-lock-reap.sh`
and `test-session-registry.sh` do **not** live under `scripts/tests/`. They are flat suites at
`agent-system/extensions/core/scripts/test-task-lock-reap.sh` and
`agent-system/extensions/core/scripts/test-session-registry.sh` (the report's own `References`
block has them right). Every phase below names the flat paths.

## Goals & Non-Goals

**Goals**:

- `session_liveness()` accepts an optional caller-supplied freshness band, defaulting to
  `SESSION_REGISTRY_REAP_MIN`, so every existing caller's behavior is byte-identical when the
  argument is omitted.
- The four task-lock-side liveness decisions (`cmd_check`'s `held-live`, `cmd_acquire`'s cross-task
  overlap escalation, `cmd_acquire`'s session-registry contention pass, and the two raw-pid sites)
  all consult a verdict computed at task-lock timescales, not registry-housekeeping timescales.
- `cmd_acquire`'s own-task stale-override and `cmd_reap`'s pid floor key liveness on the holder's
  `session_id` through the session registry, mirroring `held-live`'s already-established principle,
  instead of a raw `kill -0` against a shared ancestor pid.
- `task-lock.sh check N` stops reporting a bare `free` for a task that `acquire` would refuse on a
  cross-task `file_scope`/session overlap, without changing its stdout verdict line or any of its
  exit codes.
- `reap` acquires a call site an `/orchestrate` run actually reaches, so a same-process orphaned
  lock self-heals within a run.
- `context/patterns/task-lock.md` records the new band, the new reap call site, and why the
  registry's own band and the task-lock consumers' band are deliberately different constants.

**Non-Goals**:

- The `specs/.scope-lock/` mutex's own reverted `kill -0` fast path (`task-lock.sh:799-819`) is a
  different code path with a different root cause (the recorded pid is a short-lived CLI
  subprocess) and is not touched.
- `orchestrate-batch-admit.sh`'s own `session-list` consumption stays on the default 240-minute
  band. Its outcome is a *deferral* that is re-evaluated on the next cycle, not the permanent
  acquire refusal this task is about; narrowing an admission band is a separate judgment with its
  own concurrency consequences and is deliberately out of scope.
- `SESSION_REGISTRY_REAP_MIN` (240) and `SESSION_REGISTRY_DEAD_PID_MIN` (10) keep their current
  defaults and their current meaning for `session-reap`/`session-list`.
- No new field is added to `holder.json` or to a session-registry entry. The discriminator this
  task needs (`pid_source`, plus the entry's own independently-updated `heartbeat_at`) is already
  recorded on both.
- `docs/architecture/orchestrate-state-machine.md`, `docs/guides/user-guide.md`, and
  `commands/orchestrate.md` are not edited — they are concurrent sibling territory this cycle (see
  Risks) and nothing in this fix changes a claim they make.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Tightening the band by mutating the shared default instead of adding a parameter silently shrinks `session-reap`'s own housekeeping window and prematurely reaps a legitimately long-running batch session | H | M | Phase 1 adds an OPTIONAL trailing argument and changes no default. Phase 1's own verification asserts `session-reap`/`session-list` output is byte-identical against the pre-change fixture set. |
| Routing `cmd_reap`'s pid floor through the registry changes behavior on the pre-existing missing/unparseable-`holder.json` fallback (`task-lock.sh:1448-1464`), which never populates `holder_pid` or `session_id` | M | M | Phase 3 scopes the redirect strictly to the branch that already parsed a valid `holder.json` carrying a `session_id`; the corrupt/missing-holder fallback keeps its mtime-only decision untouched, asserted by a dedicated case. |
| A holder whose pid genuinely IS 1:1 with its process (`pid_source` of `self`/`ppid`/`explicit`) loses today's protection once a missing registry entry falls through to "reapable" | M | M | Phase 3's fall-through is gated on `pid_source`: only `ancestor-claude` (the non-discriminating case that is this defect) falls through to the registry verdict alone; every other `pid_source` retains the raw `kill -0` floor as a secondary check. |
| Territory collision with concurrent siblings: task 574 declares `scripts/task-lock.sh` and `context/patterns/task-lock.md` in its own `file_scope`, and task 514 declares `scripts/orchestrate-cycle-plan.sh` and `scripts/tests/test-orchestrate-cycle-plan.sh` — this plan declares all four | H | H | This is a reason to batch and serialize, never to narrow scope: the declared `file_scope` is left honest so `orchestrate-batch-admit.sh` can serialize 613 against 574 and 514 rather than running them concurrently on one tree. Every phase re-reads each file immediately before editing and stages only its own hunks (explicit file lists, never a directory or glob add). |
| Adding a `reap` sweep to the per-cycle path adds a `find specs -mindepth 2 -maxdepth 3 -type d -name .lock` to a hot loop in a repo with a large `specs/` tree | M | M | Phase 5 carries a Scope Hypothesis requiring the sweep's wall-clock to be measured at implementation time before the call is accepted as unconditional; the call is best-effort (`|| true`, stderr suppressed) and its output is filtered to `reaped:` lines so a no-op sweep adds no noise. |
| Making `cmd_check` do a cross-task scan adds that same cost to every `check` call, including hot-path callers (`orchestrate-cycle-plan.sh:2221`, `reconcile-task-status.sh:329`, `lib/redeploy-checkpoint-lib.sh`) | M | M | Phase 4 emits the diagnostic on **stderr** only, leaving stdout and every exit code byte-identical, and runs the scan only when the task has a non-empty own `file_scope`; the work is the same single `find_held_locks` + `session-list` pass `acquire` already performs. |
| `reap` becoming effective means a genuinely wedged-but-live holder's lock can now be removed | M | L | The protection that remains is the right one: the band keys on the *session's own* heartbeat, and `orchestrate-cycle-plan.sh:1352` refreshes `session-heartbeat` every cycle, so a live orchestration is never inside the band. A lock whose session stopped heartbeating for longer than the band AND whose own heartbeat is past 120 minutes is what `reap` exists to be the final word on. |

## Decisions

1. **The band value is a new constant, `TASK_LOCK_LIVENESS_BAND_MIN`, defaulting to
   `$(( TASK_LOCK_STALE_MIN * 2 ))` (60 min at defaults).** The research report deliberately left
   this to plan time. 60 gives a wedged-but-genuinely-live holder one full extra stale window to
   resume heartbeating before pid-aliveness stops rescuing its lock, and it places the new
   threshold strictly inside the existing ordering — 30 (stale) < 60 (liveness band) < 120 (reap)
   < 240 (registry reap) — so `reap`, the documented "final word that a lock is dead", can always
   act once the band has expired. Deriving it from `TASK_LOCK_STALE_MIN` rather than pinning a
   literal keeps the proportional movement the existing `TASK_LOCK_REAP_MIN` derivation already
   establishes as intentional (`task-lock.sh:309-315`).

2. **`pid_source` is the within-process discriminator; no new schema field is added.** The task
   description reaches for "a session start-time or monotonic token". Both already exist in effect:
   `pid_source` records *how* the pid was resolved (and therefore whether it discriminates at all),
   and each registry entry carries its own independently-updated `heartbeat_at`. A
   `pid_source: ancestor-claude` pid is structurally non-discriminating; any other value is 1:1
   with a real process and keeps its current weight. Adding a new token would require a schema
   change, a migration path for legacy entries, and a second liveness idiom — all for information
   the two existing fields already carry.

3. **A third consumer is in scope that the research report ruled out.** `cmd_acquire`'s
   session-registry contention pass (`task-lock.sh:1093-1123`) feeds `cmd_session_list`'s output
   into `session_contention()`, whose exclusion 2 keys on the `live` flag that
   `cmd_session_list:2258-2264` derives from `session_liveness()`'s reason. For the observed
   incident's orphaned session, `live` is `true`, so that pass ABORTs the acquire even after the
   held-lock escalation is fixed. Phase 2 therefore adds an opt-in band flag to `session-list` and
   consumes it from that one pass only. `orchestrate-batch-admit.sh:737`'s own `session-list` call
   is left on the default band (see Non-Goals).

4. **`cmd_check`'s new diagnostic goes to stderr, and its exit codes are frozen.** A new exit code
   was considered and rejected: `reconcile-task-status.sh:335-382` and
   `lib/redeploy-checkpoint-lib.sh` both gate on the 0/1/2/3 table with a catch-all that fails
   CLOSED on anything else, so a fourth code would turn a correct `free` verdict into a refused
   demotion at two sites. Appending a field to the `free` stdout line was also rejected: the same
   two consumers embed `$lock_check_output` in their own log messages and one of them
   prefix-matches it. stderr leaves both untouched (each captures stdout, or captures `2>&1` only
   into an informational string) while an operator running `check` interactively sees the warning.

5. **Regeneration of `index-entries.json` is declared in the phase that moves it but deferred.**
   Editing `context/patterns/task-lock.md` moves that file's `line_count` (currently `1842`,
   matching `wc -l`) in `agent-system/extensions/core/index-entries.json`, which
   `check-extension-docs.sh` Rule R checks. That check is **not** commit-blocking in this
   repository (no hook is installed under `.git/hooks/`), so the declaration is owed in Phase 6 but
   the repair may land later — and it does, automatically, since `deploy-headless.sh` runs
   `generate-context-line-counts.sh` before every deploy. Running the regenerator in-phase was
   rejected because it rewrites every extension's entries at once, which under this cycle's
   concurrency would stage sibling tasks' line-count movements alongside this one.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |
| 6 | 6 | 5 |

Phases within the same wave can execute in parallel. This plan is fully sequential: Phases 2, 3,
and 4 all edit `scripts/task-lock.sh` in overlapping regions, so declaring any of them parallel
would be false.

### Phase 1: Parameterize `session_liveness()` with a Caller-Supplied Freshness Band [COMPLETED]

**Goal**: `session_liveness()` takes an optional trailing band argument and a new
`TASK_LOCK_LIVENESS_BAND_MIN` constant exists, with every current caller's behavior byte-identical
because none of them passes it yet.

**Tasks**:
- [x] Add `TASK_LOCK_LIVENESS_BAND_MIN="${TASK_LOCK_LIVENESS_BAND_MIN:-$(( TASK_LOCK_STALE_MIN * 2 ))}"` beside the existing constants (`scripts/task-lock.sh:307-333`), with a header comment stating the 30 < 60 < 120 < 240 ordering and why this band is deliberately NOT `SESSION_REGISTRY_REAP_MIN`, mirroring the existing "Deliberately NOT derived from `TASK_LOCK_REAP_MIN`" comment's shape. *(completed)*
- [x] Change `session_liveness()`'s signature to `session_liveness <entry_file_path> [band_min]`, defaulting `band_min` to `SESSION_REGISTRY_REAP_MIN` when the argument is absent or empty, and substitute it for the literal `$SESSION_REGISTRY_REAP_MIN` in the `stale-heartbeat` comparison only. `SESSION_REGISTRY_DEAD_PID_MIN`'s grace floor is untouched. *(completed)*
- [x] Update `session_liveness()`'s own header comment block (`scripts/task-lock.sh:2062-2089`) so the `stale-heartbeat` and `pid-alive` reason descriptions name the band parameter rather than the constant. *(completed)*
- [x] Add cases to `scripts/test-session-registry.sh`: (a) a one-argument call reproduces today's verdict for each of the six reasons; (b) a two-argument call with the band set below an entry's heartbeat age flips `pid-alive` to `stale-heartbeat` for the same fixture; (c) an empty-string second argument behaves exactly as the one-argument form. *(completed: added Case 13a/13b/13c, extracting now_epoch/age_minutes/session_liveness via the sed-range technique test-orchestrate-cycle-plan.sh already established, since no CLI subcommand exposes a caller band yet at this phase)*
- [x] Confirm, by grep, that no existing call site in the source store passes a second argument after this change (`session_liveness "` occurrences in `scripts/task-lock.sh`). *(completed: all 6 call sites at lines 1099, 1406, 2202, 2291, 2529, 2660 pass exactly one argument)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` invoked over this phase's two declared `Files to modify` paths is the covering check — this is an arity change whose call sites span this file and, through `session-list`, other scripts, and the selector measured at plan time resolves that declared path set to 48 real suites with no unmapped member.

**Scope Hypothesis**: This phase asserts exactly 48 selected suites for its declared path set, and exactly one `stale-heartbeat` comparison site inside `session_liveness()` to substitute. Both were measured at plan time against starting commit `3623fc2` (the suite count via `suite_selection_select` over the two declared paths; the comparison site at `scripts/task-lock.sh:2118`). Confirm both at implementation time by re-running the selector and by grepping `SESSION_REGISTRY_REAP_MIN` inside the function body before editing.

**Files to modify**:
- `agent-system/extensions/core/scripts/task-lock.sh` - new `TASK_LOCK_LIVENESS_BAND_MIN` constant; `session_liveness()` gains an optional trailing band argument; its header comment updated
- `agent-system/extensions/core/scripts/test-session-registry.sh` - new cases for the default-band, explicit-band, and empty-argument forms

**Verification**:
- `bash agent-system/extensions/core/scripts/test-session-registry.sh` passes, including the three new cases.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/task-lock.sh agent-system/extensions/core/scripts/test-session-registry.sh` exits 0; or, if non-zero, every failing suite basename is a row in `agent-system/extensions/core/scripts/tests/known-failures.txt`. Baseline measured at plan time against starting commit `3623fc2`: that manifest carries 3 rows, of which exactly one — `test-run-all-parallel.sh` — is inside this phase's selected suite set, so the honest verdict here is baseline-relative, not an absolute "exits 0".
- `bash agent-system/extensions/core/scripts/task-lock.sh session-list` and `session-reap --dry-run` produce output identical to a pre-change run against the same registry fixture.

---

### Phase 2: Adopt the Tight Band at the Three Registry-Consulting Sites [COMPLETED]

**Goal**: `cmd_check`'s `held-live`, `cmd_acquire`'s cross-task overlap escalation, and
`cmd_acquire`'s session-registry contention pass all evaluate liveness against
`TASK_LOCK_LIVENESS_BAND_MIN`, while `session-reap`, `session-list`'s default invocation, and
`orchestrate-batch-admit.sh` stay on 240.

**Tasks**:
- [x] Pass `TASK_LOCK_LIVENESS_BAND_MIN` as `session_liveness()`'s second argument at `cmd_check`'s `held-live` branch (`scripts/task-lock.sh:1386`) and at `cmd_acquire`'s cross-task overlap escalation (`scripts/task-lock.sh:1079`). *(completed)*
- [x] Add an opt-in `--liveness-band-min N` flag to `cmd_session_list`, forwarded to its per-entry `session_liveness()` call and therefore to the `live` flag it derives; the no-flag invocation stays byte-identical, so `orchestrate-batch-admit.sh:737` and both existing test suites are unaffected. *(completed)*
- [x] Have `cmd_acquire`'s session-registry contention pass call `cmd_session_list --liveness-band-min "$TASK_LOCK_LIVENESS_BAND_MIN"` (`scripts/task-lock.sh:1104`) so `session_contention()`'s liveness exclusion sees the same band the held-lock pass now uses. `session_contention()` itself and `scripts/lib/file-scope-overlap.sh` are NOT edited — the band enters through its `$sessions` input. *(completed)*
- [x] Extend the `held-live` output line's existing appended-field convention with the band actually applied, so an operator can tell which threshold produced the verdict. *(completed: appended `liveness_band_min=$TASK_LOCK_LIVENESS_BAND_MIN`)*
- [x] Add cases to `scripts/tests/test-task-lock-liveness.sh` reproducing the reported incident: a registry entry whose pid is the test process's own `$$` (the same fixture technique that suite's header at lines 16-19 already documents) and whose `heartbeat_at` is 90 minutes old — inside 240, outside 60 — must now yield `held-stale` from `check`, must NOT escalate the cross-task overlap pass to ABORT, and must not produce a `session_contention()` hit. *(completed: Cases 8/9/10)*
- [x] Add the mirror-image case: the same fixture at 45 minutes (inside both 60 and 240) still yields `held-live` and still ABORTs, so the fix does not strip protection from a recently-heartbeating session. *(completed: Case 11)*
- [x] *(deviation: added, not in original task list)* Fixed an unplanned regression surfaced by this phase's own band tightening: `scripts/tests/test-reconcile-demote-stranded.sh` Cases 4/6 used a 120-minute same-pid fixture to exercise the held-live+probe path, which the new 60-minute band now correctly resolves to held-stale (bypassing the probe). Changed those fixture ages to 50 minutes so the suite keeps exercising the path it exists to test. See issues.jsonl for the full record.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` invoked over this phase's two declared `Files to modify` paths is the covering check — a new `session-list` flag plus three changed call sites whose consumers span this file and `orchestrate-batch-admit.sh`, and the selector measured at plan time resolves that declared path set to 48 real suites with no unmapped member.

**Scope Hypothesis**: This phase asserts exactly three registry-consulting sites to convert (`cmd_check`'s `held-live`, `cmd_acquire`'s overlap escalation, `cmd_acquire`'s contention pass) and exactly 48 selected suites for its declared path set. Both were measured at plan time against starting commit `3623fc2` by grepping `session_liveness` and `cmd_session_list` call sites in `scripts/task-lock.sh` and by running `suite_selection_select` over the two declared paths. Confirm at implementation time by re-running both before editing; a fourth site found by that grep is in scope for this phase, not a reason to defer it.

**Files to modify**:
- `agent-system/extensions/core/scripts/task-lock.sh` - three call sites pass the tight band; `cmd_session_list` gains `--liveness-band-min`; `held-live` line reports the applied band
- `agent-system/extensions/core/scripts/tests/test-task-lock-liveness.sh` - new in-band and out-of-band same-pid fixtures for `check`, the overlap escalation, and the contention pass

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-task-lock-liveness.sh` passes, including the two new fixture pairs.
- `bash agent-system/extensions/core/scripts/test-conflict-predicate.sh` and `bash agent-system/extensions/core/scripts/test-session-registry.sh` pass unchanged — this is the assertion that the no-flag `session-list` path and `session_contention()`'s own semantics did not move.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/task-lock.sh agent-system/extensions/core/scripts/tests/test-task-lock-liveness.sh` exits 0; or, if non-zero, every failing suite basename is a row in `agent-system/extensions/core/scripts/tests/known-failures.txt` (baseline as recorded in Phase 1: `test-run-all-parallel.sh` is the only such row inside this phase's selected set).

---

### Phase 3: Route the Two Raw-Pid Holder Sites Through the Banded Verdict [COMPLETED]

**Goal**: `cmd_acquire`'s own-task stale-override and `cmd_reap`'s pid-liveness floor stop keying
on a raw `kill -0` against a possibly-shared ancestor pid, and instead consult the banded
`session_liveness()` verdict for the holder's recorded `session_id`.

**Tasks**:
- [x] Add one shared helper, `holder_is_live <lock_dir>`, returning success only when the holder is demonstrably live under the new rules: resolve `session_id` and `pid_source` from `holder.json`; if a registry entry exists for that `session_id`, use `session_liveness "$entry" "$TASK_LOCK_LIVENESS_BAND_MIN"` and treat only `pid-alive` as live; if no entry exists, fall through to live-only-when `pid_source` is NOT `ancestor-claude` AND the raw `kill -0` succeeds. One helper, two call sites — never two transcriptions. *(completed: also prints a reason token on stdout for the caller's own ABORT/SKIP message)*
- [x] Replace `cmd_acquire`'s stale-override pid check (`scripts/task-lock.sh:1171`) with `holder_is_live`, keeping the ABORT message's existing field set and adding the reason that produced the verdict so the refusal stays diagnosable. *(completed)*
- [x] Replace `cmd_reap`'s pid floor (`scripts/task-lock.sh:1474`) with `holder_is_live`, keeping the `SKIP:` line's existing field set and extending it the same way. *(completed)*
- [x] Leave the missing/unparseable-`holder.json` fallback branch (`scripts/task-lock.sh:1448-1464`) strictly untouched: it never populates `holder_pid` or `session_id`, and its mtime-only reap decision must stay byte-identical. *(completed: verified by Case J re-asserting Case E's own verdicts)*
- [x] Add cases to `scripts/test-task-lock-reap.sh`: (a) a `pid_source: ancestor-claude` holder with a 90-minute-stale registry entry and a live `$$` pid IS reaped; (b) the same holder with a 45-minute-stale entry is SKIPped; (c) a `pid_source: self` holder with NO registry entry and a live pid is still SKIPped; (d) the corrupt-`holder.json` fallback's verdict is unchanged. *(completed: Cases G/H/I/J)*
- [x] Add the matching override cases to `scripts/tests/test-task-lock-liveness.sh` for `cmd_acquire`'s stale-override branch. *(completed: Cases 12/13/14)*

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` invoked over this phase's three declared `Files to modify` paths is the covering check — a new internal helper replacing two decision sites whose consumers span this file and every gate-in caller of `acquire`, and the selector measured at plan time resolves that declared path set to 49 real suites with no unmapped member.

**Scope Hypothesis**: This phase asserts exactly two raw `kill -0` holder-pid sites to convert (`scripts/task-lock.sh:1171` and `:1474`) and exactly 49 selected suites for its declared path set — both measured at plan time against starting commit `3623fc2` via `grep -n "kill -0" scripts/task-lock.sh` (which also returns `:2110`, inside `session_liveness()` itself, deliberately NOT converted, plus three comment-only matches and the out-of-scope scope-mutex comment at `:800`) and `suite_selection_select` over the three declared paths. Re-run both before editing; a third genuine holder-pid site found by that grep is in scope for this phase.

**Files to modify**:
- `agent-system/extensions/core/scripts/task-lock.sh` - new `holder_is_live` helper; `cmd_acquire`'s stale-override and `cmd_reap`'s pid floor both routed through it; both messages extended with the deciding reason
- `agent-system/extensions/core/scripts/test-task-lock-reap.sh` - four new reap cases covering both `pid_source` classes, both sides of the band, and the corrupt-holder fallback
- `agent-system/extensions/core/scripts/tests/test-task-lock-liveness.sh` - matching stale-override cases for `cmd_acquire`

**Verification**:
- `bash agent-system/extensions/core/scripts/test-task-lock-reap.sh` and `bash agent-system/extensions/core/scripts/tests/test-task-lock-liveness.sh` both pass, including every new case.
- An end-to-end fixture reproduces the reported incident and now resolves: a held lock on task A from a `pid_source: ancestor-claude` session whose registry heartbeat is 90 minutes old, with task B's `file_scope` overlapping A's, lets `acquire B` succeed (with a WARN) where it previously ABORTed, and lets `reap` remove A's lock where it previously SKIPped.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/task-lock.sh agent-system/extensions/core/scripts/test-task-lock-reap.sh agent-system/extensions/core/scripts/tests/test-task-lock-liveness.sh` exits 0; or, if non-zero, every failing suite basename is a row in `agent-system/extensions/core/scripts/tests/known-failures.txt` (baseline as recorded in Phase 1).

---

### Phase 4: Make `check` Report What `acquire` Would Refuse [COMPLETED]

**Goal**: `task-lock.sh check N` no longer reports a bare `free` for a task whose `acquire` would
be refused by a cross-task `file_scope` or session-registry overlap, with stdout and every exit
code unchanged.

**Tasks**:
- [x] In `cmd_check`, after the verdict line is decided and before returning, run a read-only cross-task pass — reusing the SAME primitives `cmd_acquire` already uses (`get_file_scope`, `find_held_locks`, `scopes_overlap`, and `session_contention` fed by `cmd_session_list --liveness-band-min`) — gated on the task having a non-empty own `file_scope`. No scope mutex is taken: this pass only reads. *(completed: cmd_check restructured to defer its echo/return to the end so every verdict branch, including free, runs the diagnostic first)*
- [x] Emit one `NOTE:` line per hit to **stderr**, naming the overlapping path, the other task number, the other session, and whether the hit came from a held lock or the session registry. stdout's verdict line and the 0/1/2/3 exit codes are unchanged. *(completed)*
- [x] Do NOT extract or re-implement `cmd_acquire`'s branch logic: its ABORT/WARN message text is a contract `cmd_acquire_retry` depends on byte-for-byte (`scripts/task-lock.sh:1226` header), so this pass composes the shared primitives independently rather than refactoring that function. *(completed: new standalone `cmd_check_cross_task_note` helper, `cmd_acquire` itself untouched in this phase)*
- [x] Add cases to `scripts/tests/test-task-lock-liveness.sh`: (a) a task with no lock of its own but a cross-task overlap against a held fresh lock still prints exactly `free` on stdout, exits 0, and emits the `NOTE:` line on stderr; (b) the same task with no overlap emits nothing on stderr; (c) a `held-fresh`/`held-stale`/`held-live` verdict's stdout line and exit code are byte-identical to before. *(completed: Cases 15/16/17)*
- [x] Assert the hot-path consumers are unaffected: `bash agent-system/extensions/core/scripts/test-reconcile-demote-stranded.sh` and `bash agent-system/extensions/core/scripts/tests/test-redeploy-checkpoint-promotion.sh` pass unchanged. *(completed: 7/7 and 26/26)*

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` invoked over this phase's two declared `Files to modify` paths is the covering check — `check`'s output surface is consumed by three scripts outside this file, and the selector measured at plan time resolves that declared path set to 48 real suites with no unmapped member.

**Scope Hypothesis**: This phase asserts that exactly three scripts outside `task-lock.sh` consume `check`'s exit code or output text — `scripts/reconcile-task-status.sh:329`, `scripts/orchestrate-cycle-plan.sh:2221`, and `scripts/lib/redeploy-checkpoint-lib.sh` — measured at plan time against starting commit `3623fc2` by grepping `task-lock.sh" check` / `task-lock.sh check` across the source store. Re-run that grep before editing; a fourth consumer found there must be checked against the stdout/exit-code-frozen guarantee before this phase is accepted, and is a reason to widen this phase's verification, not to skip it.

**Files to modify**:
- `agent-system/extensions/core/scripts/task-lock.sh` - `cmd_check` gains a read-only cross-task overlap/contention pass reported on stderr only
- `agent-system/extensions/core/scripts/tests/test-task-lock-liveness.sh` - cases pinning stdout/exit-code invariance and the new stderr `NOTE:` line

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-task-lock-liveness.sh` passes, including the stdout/exit-code invariance cases.
- `bash agent-system/extensions/core/scripts/test-reconcile-demote-stranded.sh` and `bash agent-system/extensions/core/scripts/tests/test-redeploy-checkpoint-promotion.sh` pass unchanged.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/task-lock.sh agent-system/extensions/core/scripts/tests/test-task-lock-liveness.sh` exits 0; or, if non-zero, every failing suite basename is a row in `agent-system/extensions/core/scripts/tests/known-failures.txt` (baseline as recorded in Phase 1).

---

### Phase 5: Give `reap` a Call Site an `/orchestrate` Run Reaches [COMPLETED]

**Goal**: A same-process orphaned lock self-heals within a single `/orchestrate` run, and
`task-lock.sh`'s own `cmd_reap` header no longer claims a call-site exclusivity that is no longer
true.

**Tasks**:
- [x] Add a best-effort `task-lock.sh reap` call to `orchestrate-cycle-plan.sh`'s section (a) non-dry-run block, co-sited with the existing `session-heartbeat`/`queue-heartbeat` calls (`scripts/orchestrate-cycle-plan.sh:1350-1358`), with the same `|| true` posture so a sweep failure can never take down the cycle. *(completed)*
- [x] Filter the sweep's output to `reaped:` lines only, so the common no-op case adds no cycle noise while a real self-heal is visible to the operator; suppress stderr as the adjacent calls do. *(completed: also redirects the filtered output to stderr, never stdout — this script's stdout is a single JSON blob every consumer parses as such, and an interleaved plain-text line would corrupt that contract)*
- [x] Correct `cmd_reap`'s own header comment (`scripts/task-lock.sh:1399-1415`), which currently states reap is "reachable ONLY via this explicit `reap` subcommand" and is "NEVER called from cmd_acquire/cmd_heartbeat/cmd_release/cmd_check". The second clause stays true and is kept; the first is replaced with the two call sites that now exist (`/refresh`'s explicit step and this per-cycle maintenance call), so the comment cannot drift against the code it sits above. *(completed)*
- [x] Add a case to `scripts/tests/test-orchestrate-cycle-plan.sh` asserting the reap call fires in a non-dry-run cycle, does NOT fire under `--dry-run`, and that a sweep that finds nothing produces no added cycle output. *(completed: Group 41, Cases A/B/C — also asserts the reaped: line never leaks into stdout's JSON contract)*
- [x] Measure the sweep's wall-clock cost in this repository and record the figure in the phase's commit message; if it exceeds a cycle-noticeable budget, gate the call behind a cycle-count threshold rather than accepting it unconditionally. *(completed: measured 0.045s real / 1 lock scanned against this repo's live specs/ tree via `task-lock.sh reap --dry-run` — far below any cycle-noticeable budget, so the call stays unconditional, no gating added)*

**Timing**: 1 hour

**Depends on**: 4

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` invoked over this phase's three declared `Files to modify` paths is the covering check — the edit adds one guarded call plus a comment correction and changes no signature, and the selector measured at plan time resolves that declared path set to 61 real suites with no unmapped member.

**Scope Hypothesis**: This phase asserts one new reap call site and exactly 61 selected suites for its declared path set, measured at plan time against starting commit `3623fc2` (`grep -rn 'task-lock.sh reap'` over the source store returns the `/refresh` skill's two lines, `commands/refresh.md`'s prose, `task-lock.sh`'s own usage banner, and a `reap-session-runtime-files.sh` comment — no orchestrate call site; suite count via `suite_selection_select` over the three declared paths). The wall-clock figure for the `find` sweep is deliberately NOT asserted here and must be measured at implementation time per this phase's last task.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - best-effort per-cycle `task-lock.sh reap` call co-sited with the existing heartbeat refreshes, output filtered to `reaped:` lines
- `agent-system/extensions/core/scripts/task-lock.sh` - `cmd_reap`'s header comment corrected to name both call sites instead of claiming explicit-invocation exclusivity
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - cases for the non-dry-run firing, the `--dry-run` suppression, and the silent no-op sweep

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` passes, including the three new cases.
- A fixture run confirms an orphaned same-process lock older than `TASK_LOCK_REAP_MIN` is removed by a single non-dry-run cycle, with a `reaped:` line in the cycle output.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh agent-system/extensions/core/scripts/task-lock.sh agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` exits 0; or, if non-zero, every failing suite basename is a row in `agent-system/extensions/core/scripts/tests/known-failures.txt` (baseline as recorded in Phase 1).

---

### Phase 6: Document the Band, the New Call Site, and the Deliberate Threshold Split [COMPLETED]

**Goal**: `context/patterns/task-lock.md` records the new band constant and why the registry's band
and the task-lock consumers' band are deliberately different, names the inverse pid-sharing hazard
this task closed, and corrects the Reap Contract's call-site claim.

**Tasks**:
- [x] Extend the `### session_liveness(): the shared two-signal computation` section (around `context/patterns/task-lock.md:1233`) with the band parameter, its default, and the statement that one freshness threshold was previously reused across callers whose natural timescales differ by 8x. *(completed)*
- [x] Extend `### Threshold Constants` (around line 1282) with `TASK_LOCK_LIVENESS_BAND_MIN`, its derivation from `TASK_LOCK_STALE_MIN`, and the 30 < 60 < 120 < 240 ordering — mirroring the existing "Deliberately NOT derived from `TASK_LOCK_REAP_MIN`" explanation's shape rather than inventing a second idiom. *(completed)*
- [x] Extend the `### Keyed on session_id, never on pid` paragraph (inside `### held-live`, around line 300) with the INVERSE hazard: the same shared ancestor pid that forbids pid-equality self-exclusion also makes a dead same-process session read as live, which is why the two raw-pid holder sites now resolve through the registry and why a `pid_source: ancestor-claude` holder with no registry entry is treated as not-live. *(completed)*
- [x] Rewrite `### Pid-Liveness Floor (Reap and Stale-Override)` (around line 60) to describe `holder_is_live`'s actual rules rather than the raw `kill -0` it replaces. *(completed)*
- [x] Correct the `## Reap Contract` section's "reachable ONLY via this explicit subcommand" claim (around line 533) to name the per-cycle orchestrate call site added in Phase 5, keeping the still-true "never called from acquire/heartbeat/release/check" clause. *(completed)*
- [x] Extend `### check <task_number>` (around line 251) with the stderr cross-task `NOTE:` line, stating explicitly that stdout and the exit-code table are unchanged. *(completed)*
- [x] Add the per-cycle reap call to `## Consumers (Six Distinct Wiring Paths)` (around line 1701), updating that section's own count in its heading. *(completed: heading now "Seven Distinct Wiring Paths", new item 7; also fixed a stale quoted reference to the old heading text in the nearby residue note)*

**Timing**: 1.5 hours

**Depends on**: 5

**Verification Tier**: full

**Scope Hypothesis**: This phase asserts seven sections of `context/patterns/task-lock.md` to update, that file's current length of 1842 lines (matching its `index-entries.json` `line_count`), and exactly 13 selected suites for its declared path set — all three measured at plan time against starting commit `3623fc2` (`wc -l` on the file, `jq` on `index-entries.json`, `suite_selection_select` over the two declared paths; the seven sections located by `grep -n "^## \|^### "`). Re-derive all three before editing; the section line numbers cited in the task list above will have MOVED if any earlier phase's doc edits landed, so locate each section by its heading text, never by the cited line number.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/task-lock.md` - seven sections updated: `session_liveness()`, Threshold Constants, the `session_id`-not-`pid` paragraph, the Pid-Liveness Floor, the Reap Contract's call-site claim, `check`'s contract, and the Consumers wiring list
- `agent-system/extensions/core/index-entries.json` - `patterns/task-lock.md`'s derived `line_count` moves off its current value of `1842`; declared here per the coupled-generated-surface obligation, repair deferred to the orchestration's own redeploy (which runs `generate-context-line-counts.sh`), since `check-extension-docs.sh` Rule R is not commit-blocking in this repository

**Verification**:
- In-dispatch obligation under `/orchestrate`: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/patterns/task-lock.md agent-system/extensions/core/index-entries.json` exits 0; or, if non-zero, every failing suite basename is a row in `agent-system/extensions/core/scripts/tests/known-failures.txt`. The selector resolves this path set to 13 real suites with no `__FULL_SWEEP__` member (measured at plan time against starting commit `3623fc2`), none of which is a `known-failures.txt` row — so an absolute exit-0 is the expected outcome for this phase's own scoped check.
- The complete gate set is DEFERRED to the orchestration close (`context/contracts/batch-gate-stage.md`), not run independently by this dispatch. Under a standalone, non-orchestrated run instead, `bash .claude/scripts/verify-deploy.sh` runs here directly.
- Every claim added to `context/patterns/task-lock.md` names a line or construct that exists in `scripts/task-lock.sh` and `scripts/orchestrate-cycle-plan.sh` as landed by Phases 1-5, checked by re-reading each cited construct rather than by grepping for the same wording the doc edit introduced.

## Testing & Validation

- [x] `bash agent-system/extensions/core/scripts/test-session-registry.sh` — band parameter's default, explicit, and empty-argument forms. *(16/16 passing: Cases 13a/13b/13c)*
- [x] `bash agent-system/extensions/core/scripts/tests/test-task-lock-liveness.sh` — in-band/out-of-band same-pid fixtures for `check`, the overlap escalation, the contention pass, and `cmd_acquire`'s stale-override; `check`'s stdout/exit-code invariance. *(33/33 passing: Cases 8-17)*
- [x] `bash agent-system/extensions/core/scripts/test-task-lock-reap.sh` — both `pid_source` classes, both sides of the band, and the corrupt-`holder.json` fallback's unchanged verdict. *(10/10 passing: Cases G/H/I/J)*
- [x] `bash agent-system/extensions/core/scripts/test-conflict-predicate.sh` — `session_contention()` and default-band `session-list` unchanged. *(35/35 passing, unchanged)*
- [x] `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` — per-cycle reap fires outside `--dry-run`, is suppressed under it, and is silent on a no-op sweep. *(495/495 passing: Group 41 Cases A/B/C)*
- [x] `bash agent-system/extensions/core/scripts/test-reconcile-demote-stranded.sh` and `bash agent-system/extensions/core/scripts/tests/test-redeploy-checkpoint-promotion.sh` — `check`'s hot-path consumers unaffected. *(7/7 and 26/26 passing)*
- [x] End-to-end incident reproduction: an orphaned `pid_source: ancestor-claude` lock whose registry heartbeat is 90 minutes stale no longer blocks a `__WHOLE_TREE__`-scoped acquire, and is reaped by one non-dry-run cycle. *(Group 41 Case A reproduces the reap half directly against a real non-dry-run cycle; the acquire-unblocking half is covered by Phase 2/3's Cases 9/10/12 against the same fixture shape)*
- [x] Manual: `task-lock.sh check N` against a task with no lock of its own but a live cross-task overlap prints `free` on stdout, exits 0, and names the overlap on stderr. *(Case 15 in test-task-lock-liveness.sh)*

## Artifacts & Outputs

- `specs/613_session_liveness_same_process_orphan_lock/plans/01_same-process-liveness-reap.md` (this plan)
- `agent-system/extensions/core/scripts/task-lock.sh` — banded `session_liveness()`, `TASK_LOCK_LIVENESS_BAND_MIN`, `holder_is_live`, `session-list --liveness-band-min`, `cmd_check`'s cross-task diagnostic, corrected `cmd_reap` header
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — per-cycle best-effort reap
- `agent-system/extensions/core/scripts/test-session-registry.sh`, `.../scripts/test-task-lock-reap.sh`, `.../scripts/tests/test-task-lock-liveness.sh`, `.../scripts/tests/test-orchestrate-cycle-plan.sh` — new cases
- `agent-system/extensions/core/context/patterns/task-lock.md` — seven updated sections
- `agent-system/extensions/core/index-entries.json` — `patterns/task-lock.md`'s `line_count`, repaired at the next deploy
- `specs/613_session_liveness_same_process_orphan_lock/summaries/01_*-summary.md` at completion

## Rollback/Contingency

Every phase lands as its own commit under the default `per-substep` commit mode, so a failed phase
is reverted with `git revert` of that phase's commits — no working-tree discard is required and no
snapshot is needed for the ordinary case.

If a phase must be abandoned mid-edit with uncommitted work on a shared tree, follow
`context/contracts/recovery.md`'s rollback rung for the exact `git-snapshot.sh` invocation shape
(including its out-of-scope override flag) before any destructive command; do not emit a bare
reverting `git-snapshot.sh` as a precaution outside a genuine rollback.

Partial landing is safe at every phase boundary by construction:

- After Phase 1 alone, nothing has changed behaviorally (no caller passes the new argument).
- After Phase 2, the three registry-consulting sites are fixed while the two raw-pid sites still
  refuse — strictly no worse than today at either.
- After Phase 3, the primary defect is closed even if Phases 4-6 never land; Phases 4 and 5 are
  the diagnostic and self-healing halves and are independently revertable.
- Reverting Phase 5 alone restores explicit-invocation-only reap without touching the liveness
  rules.

The contingency for Phase 5's measured sweep cost is stated in that phase's own task list: gate
the call behind a cycle-count threshold rather than accept an unconditional per-cycle sweep.
