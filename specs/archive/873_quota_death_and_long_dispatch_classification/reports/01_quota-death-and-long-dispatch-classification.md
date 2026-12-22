# Research Report: Task #873

**Task**: 873 - Classify a dispatch that died on a usage limit, or is waiting on a long rented build, for what it is
**Started**: 2026-12-16T08:57:00Z
**Completed**: 2026-12-16T09:40:00Z
**Effort**: 3 days
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`,
  `orchestrate-dispatch-watchdog.sh`, `orchestrate-recover-outcome.sh`,
  `dispatch-return-meta-probe.sh`, `context/formats/return-metadata-file.md`,
  `context/patterns/early-metadata-pattern.md`, `context/patterns/orchestrate-batch-results-template.md`,
  `context/contracts/conclusion-stage.md`
- Codebase: `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh`,
  `solver-offload-ledger.sh`, `solver-offload-reap.sh`, `solver-offload-run.sh`
- External evidence (consumer repo, read-only):
  `/home/benjamin/Projects/Sapience/sapience-hackathon/specs/028_row_settlement_verdict_charge_freshness_questions/notes/phase9-run-evidence/{remote,recovered}/`
- `specs/TODO.md` entries for sibling/related tasks #870, #872
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Defect (1) is confirmed and precisely located.** `orchestrate-cycle-postflight.sh` already
  computes a correct `handoff_stale` flag (mtime predates the dispatch window, or
  `dispatch_seq` mismatch) and correctly routes the *recovery* read around a stale handoff
  (`orchestrate-cycle-postflight.sh:831` gates on `[ -f "$handoff_file" ] && [ "$handoff_stale" != "true" ]`).
  But the entire `QUOTA_EXHAUSTED`/`CONTEXT_EXHAUSTED`/`RECOVERY_DECLINED` case machinery —
  including the usage-limit arm the task names — is gated at `orchestrate-cycle-postflight.sh:1146`
  on raw file existence alone: `if [ ! -f "$handoff_file" ]`. A stale handoff (from an older
  dispatch of the same task) makes this test false, so the whole block, and with it the
  `--quota-exhausted true` arm, is skipped even though `handoff_stale` was already correctly
  set `true` upstream. The fix is a one-line widening of that gate's condition
  (`[ ! -f "$handoff_file" ] || [ "$handoff_stale" = "true" ]`), not new detection logic — the
  detection already exists and is simply not consulted at the one site that matters.
- **Defect (2) is confirmed.** `orchestrate-dispatch-watchdog.sh` wraps its whole sweep loop in
  one external `timeout "$OUTER_BOUND"` (default 3000s), and on expiry (`rc -eq 124`)
  unconditionally writes `outer_bound_reached` for every still-unresolved task
  (`orchestrate-dispatch-watchdog.sh:484-504`). There is no read of any offload ledger anywhere
  in this script. `outer_bound_reached` is folded into the stall/strand re-prompt predicate in
  `orchestrate-cycle-postflight.sh` (`mv3_extra_signals="outer_bound"`,
  `orchestrate-cycle-postflight.sh:3226`), which is exactly the false-positive path the task
  describes. The solver extension's own run record (`run.json`, written by
  `solver-offload-runstate-lib.sh`) already carries everything needed to discriminate a healthy
  long build from a stall: `owner` (session identity), `last_updated` (progress heartbeat),
  `closed_at` (null while open). No code anywhere reads this record from core today.
- **Defect (3) is confirmed as a visibility gap, not a missing capability.** The conclusion
  template (`context/patterns/orchestrate-batch-results-template.md`) has no section naming an
  open offload run; nothing in the Move-3/Move-4 pipeline surfaces one. Separately,
  "the command that takes it over" does not exist yet as a non-destructive operation —
  `solver-offload-reap.sh` only destroys. A fetch/attach command (F1/F3 in the evidence base's
  draft) is explicitly the scope of a **different, already-filed task (#870)**, currently
  `[BLOCKED]` on task #860. Task #873's own scope, per its DONE WHEN clause ("an open run
  appears in the conclusion"), is the naming/visibility half only — the command it names should
  degrade honestly depending on whether #870's non-destructive command exists yet.
- **ALSO CHECK is confirmed, and the cause is in the shared contract, not the one agent.**
  `context/patterns/early-metadata-pattern.md`'s Stage 0 JSON template — the template every
  research/implementation agent's own "Stage 0: Initialize Early Metadata" section points at —
  never includes a `dispatch_seq` field, in either of its two worked examples ("What to write"
  and "Agent Integration Template"). `dispatch-return-meta-probe.sh` (the watchdog's resolution
  carrier) treats a present-but-`dispatch_seq`-missing `.return-meta.json` as `unknown` by
  design (`dispatch-return-meta-probe.sh:26`, "a dispatch_seq/status field missing from an
  otherwise-present file" is explicitly one of the `unknown` triggers) — exactly the symptom
  described ("the probe reported it missing, so freshness could not be decided"). This is a gap
  in the one shared pattern file every agent's Stage 0 is written against, so the fix belongs
  there (plus `context/formats/return-metadata-file.md`'s field spec, which never states that
  `dispatch_seq` is expected at the EARLY write specifically), not in `lean-implementation-agent.md`
  alone.

## Context & Scope

This is a `meta` task whose edit target is the source store
(`agent-system/extensions/**` in this repository), per the task description's own banner. The
evidence base is one real offload run (`t28-ph9-1797356625`, 2026-12-15 to 2026-12-16) that
exposed two separate misreadings by the orchestrator while a rented machine was live, plus one
data point about a Stage-0 write missing `dispatch_seq`. The task names four things to verify
and fix: (1) the quota-exhaustion arm's handoff-staleness blind spot, (2) the watchdog's
outer-bound unawareness of a progressing offload build, (3) conclusion-time visibility of a
still-running, still-billing machine, and the ALSO CHECK item on `dispatch_seq` provenance.
A fifth, adjacent concern — a non-destructive way to retrieve a dead dispatch's rented machine
(fetch/attach) — is explicitly out of scope here: it is task #870's own territory
(`specs/TODO.md` entry #870, `[BLOCKED]` on #860), confirmed by reading the recovered draft's own
closing section ("Proposed task shape ... two tasks").

Both evidence files named in the dispatch (`offload-observations.md`,
`solver-offload-resilience-draft.md`, both under
`/home/benjamin/Projects/Sapience/sapience-hackathon/specs/028_row_settlement_verdict_charge_freshness_questions/notes/phase9-run-evidence/recovered/`)
were read in full before any code was examined, per the dispatch's own instruction. Every dollar
figure, billed-hour figure, and timeline reconstruction quoted from those two files in this
report is **CARRIED-UNVERIFIED** from them — the rented machine (`ccx43/hel1`,
`t28-ph9-1797356625`) no longer exists and its ledger lives in the consumer repository's own
runtime state, outside this research session's reach; they are reported as background/evidence,
not re-measured. Every code-location claim and script-behavior claim in the Findings section
below (line numbers, gating conditions, field names) was re-derived directly from the live
source in this repository during this session by reading the files cited.

## Findings

### Codebase Patterns

**(1) The quota-exhaustion arm's handoff-staleness blind spot — confirmed, located precisely.**

- `orchestrate-cycle-postflight.sh:744-759` computes `handoff_stale=true` when the handoff file's
  mtime predates `dispatch_start_ts`.
- `orchestrate-cycle-postflight.sh:761-807` additionally sets `handoff_stale=true` when the
  handoff's own `dispatch_seq` does not match `expected_dispatch_seq` (and discriminates
  "older"/"newer" for attribution purposes). This is exactly the scenario named in the task:
  a task dispatched 33 times has a handoff from dispatch 31 sitting on disk; `handoff_dispatch_seq=31`,
  `expected_dispatch_seq=33`, mismatch → `handoff_stale=true`.
- `orchestrate-cycle-postflight.sh:831` — the handoff-present/handoff-recovery split — already
  does the right thing: `if [ -f "$handoff_file" ] && [ "$handoff_stale" != "true" ]` routes to
  the handoff-present path; its `else` (line 924, labelled "handoff missing or gated stale" in
  its own header comment) routes a stale handoff into the `.return-meta.json` recovery probe
  (`orchestrate-recover-outcome.sh`), exactly as a genuinely-absent handoff would be.
- The bug is downstream of that correct split, at `orchestrate-cycle-postflight.sh:1146`:
  `if [ ! -f "$handoff_file" ]; then` — this re-tests raw file existence, not `handoff_stale`.
  Because the stale handoff file still physically exists on disk, this condition is `false`, so
  the entire block from line 1146 through its matching `fi` at line 1453 — the
  `QUOTA_EXHAUSTED` arm (`:1147-1213`), the `CONTEXT_EXHAUSTED` arm (`:1214-1267`), and the
  `decline_reason` switch including `RECOVERY_DECLINED` (`:1268-1452`) — is skipped entirely,
  regardless of `--quota-exhausted true`.
- This reproduces the exact observed symptom: `--quota-exhausted true` produced
  `quota_halt=null`, `verdict=failed`, `stall_suspected=true`, no infra exemption, and a
  re-prompt recommendation, because none of the quota-specific handling ever ran; the dispatch
  fell through to whatever downstream verdict/stall computation runs unconditionally later in
  the script (the `stall_suspected`/`stranded_suspected` fields computed near lines 2727/2770+,
  per that code's own cross-reference comments at `:1308-1320`).
- **Existing test coverage**: `scripts/tests/test-orchestrate-cycle-postflight.sh:6473-6541`
  (fixture `QUOTA_EXHAUSTED`, candidate #1100) already exercises `--quota-exhausted true` with
  **no handoff file at all** (the genuinely-absent case) and passes. There is no fixture that
  pairs `--quota-exhausted true` with a *present-but-stale* handoff (a different `dispatch_seq`)
  — exactly the gap this defect lives in, and exactly the new fixture the eventual fix needs.

**(2) The watchdog's outer bound — confirmed, mechanism fully traced; no code reads the offload
ledger today.**

- `orchestrate-dispatch-watchdog.sh` defaults `OUTER_BOUND=3000` (`:245`) and wraps the entire
  internal sweep loop in one external `timeout "$OUTER_BOUND" bash "${BASH_SOURCE[0]}" ...`
  (`:475-480`). On expiry, `wait` returns `rc=124` (`:481-484`), and for every task not already
  resolved (`dispatch_resolved()`, which reads `dispatch-return-meta-probe.sh`'s resolution, not
  the handoff) or already alerted, it writes one `outer_bound_reached` alert row and exits 3
  (`:484-507`).
- `dispatch_resolved()` (`:401-435`) has no awareness of offload runs; it only asks whether
  `.return-meta.json` reports a terminal status at the expected `dispatch_seq`.
- `orchestrate-cycle-postflight.sh:3222-3227` reads the alert file and folds an
  `outer_bound_reached` verdict into `mv3_extra_signals="outer_bound"`, which (per the
  surrounding comments at `:3176-3185`) is OR'd into the same one-re-prompt relay
  `stall_suspected`/`stranded_suspected` already feed — this is the "folded into postflight as a
  stall signal" path the task's evidence names.
- The solver extension's run record already carries exactly the three facts a progress check
  would need, with no new field required: `owner` (`runstate_open`, written from
  `runstate_owner_identity` = `SOLVER_OFFLOAD_OWNER` or `CLAUDE_CODE_SESSION_ID`),
  `last_updated` (refreshed by `_runstate_write_atomic`'s callers on every state-changing call —
  `solver-offload-runstate-lib.sh`), and `closed_at` (`null` while the run is open). "Owned by
  its session" is directly answerable by comparing `owner` to the dispatch's own
  `CLAUDE_CODE_SESSION_ID`/`SOLVER_OFFLOAD_OWNER`; "shows progress" is directly answerable by
  comparing `last_updated` against a staleness window (the same kind of check
  `solver-offload-reap.sh`'s own header explicitly declines to do for *destroy* decisions, for a
  different reason — "no staleness threshold is sound because a healthy build leaves run.json
  unwritten for the better part of an hour" — but an *extend-the-watchdog's-patience* decision is
  a much lower-stakes use of the same staleness read than a destroy decision is, since erring
  toward "keep watching" costs nothing but a later timeout).
- Run records live under `${XDG_STATE_HOME:-$HOME/.local/state}/solver-offload/runs/<run_id>/run.json`
  — a per-machine, per-user path, not tracked in this repository and not task-scoped. There is
  currently no indexed way to go from "task N, dispatch M" to "run_id" other than
  `solver-offload-ledger.sh view`, which lists every run (open and closed) without a task-number
  column; a `view` filtered or joined by task number does not exist today.
- **Core-independence precedent**: this codebase's established idiom for "read an optional
  collaborator if present, else behave exactly as before" is the candidate-array-and-loop
  pattern already used repeatedly in `orchestrate-cycle-postflight.sh` itself (e.g. `_hv_candidates`
  at `:850-862` for `validate-handoff.sh`, mirrored at `:632-646` and `:1381-1386` for
  agent-file resolution) — check `[ -f "$path" ]`/`[ -x "$path" ]` before sourcing or invoking,
  fall through silently when absent. No existing core script reads anything under
  `agent-system/extensions/solver/**` conditionally today (the three hits for "solver" in core
  scripts are an install/uninstall extension-manifest script and a comment in
  `lake-build-guard.sh`), so this would be a new instance of an established pattern, not a
  precedent-free one.

**(3) "What is left running" — confirmed gap, and scope boundary against task #870.**

- `context/patterns/orchestrate-batch-results-template.md` enumerates every rendered section of
  the conclusion report (`### ZERO DISPATCH`, `### Needs Attention` with its ~9 named bullet
  classes, `### Batch Gate Stage Result`, `### Next Batch`). None names a still-open, still-
  billing external resource. The natural slot is a new bullet class inside `### Needs Attention`
  (same section that already hosts "System Defects Detected" — an observation, not a failure,
  rendered on a clean batch just as readily as a partial one, per that bullet's own stated
  rationale), fed by a new `mt_state_file` field populated at the same site that would detect a
  quota/stall/strand death with an open offload run attached.
- `solver-offload-reap.sh` is the **only** existing command that acts on an orphaned run, and it
  is unconditionally destructive — its own header states it has "no transfer logic at all"
  (confirmed also by the recovered draft's F1 defect write-up, itself citing
  `solver-offload-run.sh:242`'s `_remote_copy_from` as the only rsync call in the whole
  transport, never invoked from the reap path). A non-destructive fetch/attach command (the
  draft's F1/F3) does not exist in this codebase today.
- That non-destructive command is explicitly the subject of a **separate, already-filed task**:
  `specs/TODO.md` entry **#870**, "Let a rented run survive the death of the session driving it:
  stage per batch, attach, and fetch before destroying" — currently `[BLOCKED]`, held by task
  #860 (status `researching`). Its own DONE WHEN clause covers exactly stage-per-batch, `--attach`,
  and `--fetch`. Task #873's DONE WHEN clause, by contrast, only requires "an open run appears
  in the conclusion" — a visibility/naming requirement, not a new transport command.
- **Scope implication for planning**: #873's conclusion-visibility bullet should name whatever
  takeover command actually exists at the time #873 is implemented. If #870 has not yet landed,
  the honest content of that bullet is the run id, its measured or price-table cost per hour
  (`solver-offload-ledger.sh`'s own `cost_lookup_shape` join), and the **destructive** reap
  command with an explicit warning that it discards unretrieved artifacts (citing #870's own
  entry as the pending non-destructive alternative) — not a fabricated non-destructive command
  that does not exist. If #870 lands first, the bullet should name its `--fetch`/`--attach`
  command instead. This is a planning-time decision (see Decisions below), not a research
  finding to resolve here.

**(4) ALSO CHECK — `dispatch_seq` omission at the Stage-0 write — confirmed, contract-level
cause identified.**

- `context/patterns/early-metadata-pattern.md` is the single shared pattern file every
  research/plan/implement agent's own "Stage 0: Initialize Early Metadata" section points at
  (confirmed directly in `lean-implementation-agent.md:169-174`, and structurally identical in
  this report's own dispatching agent's Stage 0 instructions). Its "Stage 0: Initial Metadata
  Creation" JSON example (`## Stage 0: Initial Metadata Creation`) and its "Agent Integration
  Template" copy-paste JSON example (near the file's end) both omit `dispatch_seq` entirely —
  neither worked example mentions the field.
- `context/formats/return-metadata-file.md`'s own `### dispatch_seq (optional)` field
  specification (`:251-269`) describes `dispatch_seq` as a legitimate top-level field,
  "producer-owned", "echoed verbatim from this dispatch's own identity" — but never states that
  it is expected specifically at the EARLY (Stage 0) write, as distinct from the terminal write.
  Every agent-type-specific Stage 7/terminal-metadata section in this repository's own agent
  files that this research session observed (including this report's own dispatching contract)
  instructs echoing `dispatch_seq` at the **terminal** write, but none instructs it at Stage 0.
- The consumer that surfaced the symptom, `dispatch-return-meta-probe.sh` (read by the watchdog
  as its resolution carrier — see Finding (2)), explicitly classifies a present file with a
  missing `dispatch_seq` field as resolution `unknown` (`:26-27`, "a dispatch_seq/status field
  missing from an otherwise-present file" is named as one of the `unknown` triggers, alongside
  an unparseable file). This exactly reproduces "the probe reported it missing, so freshness
  could not be decided."
- A second consumer, `orchestrate-recover-outcome.sh` (`:262-270`), degrades more gracefully on
  the same absence: it logs a `WARN` and falls back to mtime-only discrimination rather than
  reporting `unknown`. The two consumers of the same field therefore disagree on how harsh an
  absent `dispatch_seq` is — worth noting to whoever fixes this, since closing the Stage-0 gap
  will change `dispatch-return-meta-probe.sh`'s behavior (fewer `unknown` resolutions) without
  touching `orchestrate-recover-outcome.sh`'s behavior (which already degrades gracefully and so
  has nothing to gain from the fix, only `dispatch-return-meta-probe.sh`'s watchdog-facing path
  does).
- **Conclusion**: the cause is in the shared contract (`early-metadata-pattern.md`'s two worked
  examples, and `return-metadata-file.md`'s field spec not scoping `dispatch_seq` to "every
  write, including Stage 0"), not a one-off omission in `lean-implementation-agent.md`. Per the
  task's own instruction ("If the cause is in an agent file or the shared metadata contract,
  widen the scope to it and say so"), the fix belongs in both shared files; no individual
  agent file needs its own correction once those two are fixed, since every agent's Stage 0
  instruction is a pointer to the shared pattern, not an inlined copy.

### External Resources

None consulted beyond the two recovered evidence files named in the dispatch (both read in
full; see Context & Scope) and the live repository source. No web search was needed or
performed — this task's claims are all checkable directly against this repository's own scripts
and context files, and the research strategy table's "codebase first" guidance fully resolved
every question the dispatch asked.

### Generated/Derived Companion Surfaces

None identified. The files this task's anticipated edits would touch
(`orchestrate-cycle-postflight.sh`, `orchestrate-dispatch-watchdog.sh`,
`early-metadata-pattern.md`, `return-metadata-file.md`, `orchestrate-batch-results-template.md`,
and their test files) are hand-authored source and hand-authored test fixtures, not generated
output of any build/regeneration step. The deployed `.claude/**` mirror these source-store files
feed (`deploy-headless.sh`, per the task's own banner) is a deploy artifact of the whole source
store, not a per-file generated companion with its own hand-authored sub-region — redeploying
after the fix, to both this repository and the sapience-hackathon consumer named in the task
description, is a deployment step, not a companion-surface regeneration concern.

## Recommendations

1. **Fix (1) is a minimal, surgical change.** Widen the gate at
   `orchestrate-cycle-postflight.sh:1146` from `if [ ! -f "$handoff_file" ]` to
   `if [ ! -f "$handoff_file" ] || [ "$handoff_stale" = "true" ]`. No new variables are needed —
   `handoff_stale` is already computed and in scope at that point in the script. Add a new test
   fixture pairing `--quota-exhausted true` with a present handoff carrying an older
   `dispatch_seq` (mirroring the existing #1100 fixture at
   `scripts/tests/test-orchestrate-cycle-postflight.sh:6473`, but with a `.orchestrator-handoff.json`
   written at a stale `dispatch_seq`), asserting the quota arm still fires (`infra_exempt_cycle=true`,
   `quota_halt` populated, `verdict` not `failed`, no `RECOVERY_DECLINED` defect, no re-prompt).
   Verify the `pending_defect_class` captured by the mtime/seq-mismatch gates at `:744-807` is
   correctly suppressed (not recorded) on this quota path too, matching the existing
   "record-after-recovery" suppression discipline the script already applies on a *recovered*
   outcome (`:925-940`) — a quota death is evidence-backed exactly as a recovered outcome is
   (per the existing `QUOTA_EXHAUSTED` arm's own header comment at `:1150-1153`), so the same
   non-defect treatment should extend to this now-reachable stale-handoff case.
2. **Fix (2) should land as a change to `orchestrate-dispatch-watchdog.sh`'s internal sweep
   loop**, not as a bigger external `--outer-bound` value: a static larger default just moves
   the false-positive threshold rather than removing it, and risks the opposite failure (a truly
   stuck dispatch watched for far too long). Inside the `_WATCHDOG_INTERNAL_SWEEP_LOOP` branch
   (`:443-465`), before the external `timeout` would otherwise expire, add an optional read:
   locate `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` (or its
   deployed path) via the same `[ -f "$path" ]`-then-source idiom this script's own repo-root
   resolution and its sibling `orchestrate-cycle-postflight.sh` both already use elsewhere; if
   present and a run record exists whose `owner` matches this dispatch's session and whose
   `last_updated` is recent (progressing), extend the effective bound for that task rather than
   writing `outer_bound_reached`. If the library is absent, or no matching open run is found, or
   the record's `last_updated` is itself stale, behave exactly as today. This needs a design
   decision on mechanism (re-arming the external `timeout` is not directly possible once it has
   fired; the more natural shape is for the *internal* loop to track its own elapsed time against
   a possibly-extended effective bound, and for the external `timeout` to be set generously
   enough from the start that it is never the binding constraint when a progressing offload run
   exists — deferred to planning, flagged explicitly as a research-open mechanism choice, not a
   decision this report makes).
3. **Fix (3) should be scoped to visibility only in this task**, explicitly deferring the
   fetch/attach command itself to task #870. Add a new field to the multi-task state
   (`mt_state_file`) — e.g. `open_offload_runs: [{task, run_id, server_type, hourly_cost,
   takeover_command}]` — populated at the same site Fix (2)'s ledger read happens (or
   independently, at the point a dispatch is classified quota/stall/strand-dead), and a new
   bullet class in `### Needs Attention` of `orchestrate-batch-results-template.md` rendering it
   unconditionally whenever non-empty (same "advisory, never changes verdict" posture as
   "System Defects Detected"). The `takeover_command` value should be computed, not hardcoded:
   today it is `solver-offload-reap.sh <run_id>` with an explicit "destroys what it has not
   retrieved" caveat; once #870 lands, it becomes that task's own `--fetch`/`--attach` command.
   Do not hardcode the destructive command as permanent fixture text — key its rendering off
   whether the fetch/attach flag exists at implementation time (a cheap `grep` of
   `solver-offload-run.sh --help`/usage banner, or a `grep -q -- '--attach'` check, at render
   time, is enough) so the two tasks do not need to coordinate a landing order by hand.
4. **Fix for ALSO CHECK**: add `dispatch_seq` to both of
   `context/patterns/early-metadata-pattern.md`'s worked JSON examples ("Stage 0: Initial
   Metadata Creation" and "Agent Integration Template"), with the same "echo verbatim from the
   delegation context; omit if absent" instruction every terminal-write section already carries.
   Separately, add one sentence to `context/formats/return-metadata-file.md`'s
   `### dispatch_seq (optional)` field spec stating explicitly that it is expected at **every**
   write to this file that has a `dispatch_seq` to echo, including the Stage 0 early write, not
   only the terminal one — this closes the ambiguity a future reader of that section alone would
   otherwise have. No agent `.md` file needs its own edit: every agent's Stage 0 section is
   already a pointer into the shared pattern file, so fixing the pattern file fixes every agent
   at once. Confirm this by grepping agent files under
   `agent-system/extensions/*/agents/*.md` for `## Stage 0` sections that inline a JSON example
   rather than pointing at `early-metadata-pattern.md` — any such agent would need its own,
   separate fix; this research session observed none, but did not exhaustively enumerate every
   agent file, so the planner should run that grep before closing this item as "contract-only."
5. **Redeploy obligation**: the task banner requires redeploying to both this repository (via
   `deploy-headless.sh`) and `/home/benjamin/Projects/Sapience/sapience-hackathon` after any of
   these fixes land, since that repository is the consumer that hit the original defects. This
   is an implementation-phase action item, not a research finding, but is recorded here so the
   plan does not drop it.

## Decisions

- **Scope boundary accepted**: task #873 covers detection/classification/visibility only for
  all three numbered items; the non-destructive offload-run takeover command itself (fetch/attach)
  is task #870's territory and is explicitly out of scope here, per #870's own DONE WHEN clause
  and the evidence draft's own "two tasks" proposal. This boundary should be stated in the plan's
  own scope section so an implementer does not drift into rebuilding #870's work inside #873.
- **Fix (1) mechanism decided**: widen the existing `handoff_stale`-unaware gate at
  `orchestrate-cycle-postflight.sh:1146` rather than adding a second, parallel staleness check.
  `handoff_stale` is already the single source of truth for "is this handoff usable", computed
  once upstream; duplicating that logic at the quota-arm gate would reintroduce exactly the kind
  of two-copies-can-drift risk this codebase's own comments repeatedly warn against (e.g. the
  `phases_completed`/`phases_total` nesting-collision callout in `return-metadata-file.md`).
- **Fix (2) mechanism left open, not decided**: whether to make the external `timeout` itself
  dynamic (not straightforwardly possible — bash's `timeout` cannot be re-armed mid-flight) or to
  move bound-enforcement into the internal loop with a generously-sized outer `timeout` as a true
  backstop is a planning-stage architectural choice, not resolved by this research. Flagging it
  explicitly rather than picking one, since the planner has more context on this codebase's
  bounded-waiter conventions (`context/patterns/bounded-build-waiter.md`) than this research pass
  does.

## Risks & Mitigations

- **Risk**: widening the gate in Fix (1) could unintentionally route a dispatch that wrote a
  genuinely fresh, non-stale handoff through the stale-handoff path if `handoff_stale` were ever
  mis-set. **Mitigation**: `handoff_stale` is set in exactly two guarded places
  (`:744-759` mtime, `:761-807` dispatch_seq mismatch), both already exercised by existing test
  fixtures for the non-quota paths; the new quota+stale fixture recommended above only needs to
  confirm the *same* already-trusted flag is consulted one more place, not that the flag itself
  is computed correctly (already covered).
- **Risk**: Fix (2)'s ledger read, if written carelessly, could make the watchdog depend on the
  solver extension being loaded (violating the task's explicit "core must not depend on the
  solver extension being loaded" instruction) if a `source` call is unguarded. **Mitigation**:
  follow the existing `[ -f "$path" ]`-then-source idiom used throughout
  `orchestrate-cycle-postflight.sh` itself (cited in Findings), which already has the right
  fail-open shape; a unit test asserting the watchdog behaves identically to today when the
  solver extension's library file is absent (simulated by pointing `--repo-root` at a sandbox
  with no `agent-system/extensions/solver/` directory) should be part of the eventual plan's
  test list.
- **Risk**: Fix (3)'s `takeover_command` field, if hardcoded to the destructive reap command,
  could survive past #870 landing and keep telling operators to destroy a recoverable run.
  **Mitigation**: compute the command at render time rather than hardcoding it (see
  Recommendation 3) and/or add a cross-task note so #870's own implementation flips this
  rendering when it lands — this report cannot create that dependency edge itself (research
  dispatches do not land `specs/state.json` edits), so the planner or implementer should
  surface it as a `depends-on`-style note or a follow-up issue if #870 and #873 land out of
  order.
- **Risk (ALSO CHECK)**: the recommended grep for agent files with an inlined (non-pointer)
  Stage 0 JSON example was not run exhaustively in this research pass (see Recommendation 4's
  closing caveat). **Mitigation**: stated explicitly above rather than silently assumed
  complete; the planner should run `grep -rL "early-metadata-pattern.md" agent-system/extensions/*/agents/*.md`
  cross-referenced against which of those files actually inline a Stage 0 JSON example, as a
  cheap confirming step before closing this item.

## Context Extension Recommendations

- **Topic**: offload-run-to-dispatch linkage. **Gap**: there is no indexed way to go from
  "task N, dispatch M" to the solver-offload `run_id`(s) it opened; `solver-offload-ledger.sh
  view` lists every run globally with no task-number column. **Recommendation**: once Fix (2) or
  Fix (3) lands, consider documenting (in
  `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`) whatever
  linkage mechanism gets built (e.g. a `task_number`/`dispatch_seq` field on `run.json` itself,
  written by `solver-offload-run.sh` at `runstate_open` time) so a future reader does not have to
  rediscover this gap from scratch.
- **Topic**: the two-consumer disagreement on a missing `dispatch_seq` (`dispatch-return-meta-probe.sh`
  reports `unknown`; `orchestrate-recover-outcome.sh` degrades to mtime-only with a `WARN`).
  **Gap**: nothing documents that these two consumers of the same optional field handle its
  absence differently. **Recommendation**: a short note in
  `context/formats/return-metadata-file.md`'s `### dispatch_seq (optional)` section naming both
  consumers and their differing degrade behavior, so a future contract change to this field
  does not have to rediscover which consumers exist.

## Appendix

### Carried figures (explicit list)

The following figures appear in this report and in the task description, carried from the
recovered evidence files rather than re-measured in this session (see Context & Scope):
- `t28-ph9-1797356625`, `ccx43/hel1`, `$7.0896` over `16` billed hours for one usable module of
  four — source: task description and
  `.../recovered/offload-observations.md` ("Run facts" section).
- Dispatch 31 (stale handoff) vs. dispatch 33 (dead dispatch) — source: task description and
  `.../recovered/solver-offload-resilience-draft.md`'s evidence-base paragraph.
- "Fired `outer_bound_reached` ... against a legitimately-running 2h21m cloud build" — source:
  task description and `.../recovered/offload-observations.md`'s D4 entry.
All other figures in this report (line numbers, field names, default values such as
`OUTER_BOUND=3000`, gate conditions) were read directly from the live repository source during
this session and are not carried.

### Search queries / commands used

- `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh ... ` (freshness precheck, per
  dispatch contract)
- Direct reads of the two recovered evidence files (full contents)
- `grep -n "quota_exhausted\|handoff_file\|quota-exhausted\|quota_halt" orchestrate-cycle-postflight.sh`
- `grep -rln "outer_bound_reached\|outer_bound"` across `core/scripts/`
- `grep -n "dispatch_seq"` across `return-metadata-file.md`, `early-metadata-pattern.md`,
  `orchestrate-recover-outcome.sh`, `dispatch-return-meta-probe.sh`, `lean-implementation-agent.md`
- `grep -n "conclusion"` across `core/scripts/*.sh` and `skill-orchestrate/SKILL.md`
- Direct reads of `orchestrate-dispatch-watchdog.sh` (full), `solver-offload-runstate-lib.sh`
  (head), `solver-offload-ledger.sh` (head), `solver-offload-reap.sh` (head),
  `orchestrate-batch-results-template.md` (full), `context/contracts/conclusion-stage.md`
  (preview; file is 46 KB and was not read in full — see note below)
- `grep -n "solver-offload-reap\|solver-offload-run\|cloud offload\|offload resilience\|deadman\|orphan sweep" specs/TODO.md`
- Existing test fixture read: `scripts/tests/test-orchestrate-cycle-postflight.sh:6473-6541`

### Note on `conclusion-stage.md`

`context/contracts/conclusion-stage.md` is 46 KB; only its preview (first ~2 KB) was read in
this session, sufficient to confirm its role (Move 5's executable body, proposing channels
(a)/(b)/(c) of follow-on work) and that it defers the actual template rendering to
`orchestrate-batch-results-template.md`, which was read in full. A planner designing Fix (3)'s
exact wiring should read this file in full rather than relying on this report's preview-level
characterization.
