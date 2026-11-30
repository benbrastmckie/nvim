# Implementation Plan: Task #577

- **Task**: 577 - Make a blocker-triggered aux plan-revision consumable by triage, and stop the
  same-cycle `failed_tasks` charge from killing dependents
- **Status**: [IMPLEMENTING]
- **Effort**: 6 hours
- **Dependencies**: 543, 547, 551 (all closed/archived; read for prior-art mechanics, not blocking)
- **Research Inputs**: specs/577_aux_revision_cannot_clear_handoff_blocker/reports/01_aux-revision-handoff-blocker-supersession.md
- **Artifacts**: plans/01_aux-revision-handoff-blocker-supersession.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `1d0b67800` (the commit every baseline below was measured against)

## Overview

A blocker-triggered aux plan-revision currently succeeds and changes nothing: the reviser
withdraws the blocker in the plan and writes `.plan-revised.json`, but
`orchestrate-triage-classify.sh` keys its `partial` verdict purely on
`.orchestrator-handoff.json`'s `blockers | length`, which the aux path is contractually forbidden
to rewrite. The remedy is two cuts, both required. On the triage side, the per-candidate handoff
read is extended to consult the existing `.plan-revised.json` sentinel and, on a fresh
`reason: "blocker"` hit, classify against an effective blocker count one lower than the raw
length. On the charge side, `orchestrate-cycle-plan.sh`'s `needs_human` bucket stops charging
`failed_tasks` in the same cycle it prepares that task's own aux remedy, so a dependent is never
written off while its predecessor's remedy is in flight. Done means: two regression suites that
fail on today's code and pass after, three architecture/skill documents stating the supersession
rule, and the source store redeployed.

### Research Integration

The research report's recommended design is adopted over the dispatch's literal remedy (i)
wording. Four findings drive the phases below:

- The sentinel already exists and is written unconditionally by `reviser-agent` Stage 5c
  (`context/patterns/plan-revision-notification.md` pins the field list: `revised_at`,
  `dispatch_seq`, `reason` ∈ {`blocker`, `drift`}, `plan_path`, `summary`). No new writer, no new
  file, no new schema field is introduced by this task.
- The single-blocker-at-a-time invariant (`orchestrate-cycle-postflight.sh`'s
  `partial_with_blockers` arm derives `blocker_desc` from `(.blockers[0] // {})`, index `0`
  unconditionally) licenses decrementing by exactly one rather than clearing the array.
- Reading plan prose instead of the sentinel was rejected: it contradicts
  `orchestrate-triage-classify.sh`'s own documented Context Flatness Constraint, and buys nothing
  the sentinel does not already buy.
- A standalone retraction sidecar was rejected as strictly more mechanism than the invariant
  above requires.

The charge-side half follows the `ask_user` non-charge precedent that
`docs/architecture/orchestrate-state-machine.md` already states as settled ("A pending user
question is not a failure"; "declining to charge at dispatch time forfeits nothing"), rather than
re-opening that document's deliberate four-permanent-sites / one-re-derived-site split.

### Premise Re-Validation (Carried-Figure Discipline)

Every line the dispatch's Premise Re-Validation block extracted was re-derived against the live
source store at plan time. Result, stated explicitly even where it only confirms the description:

| Carried claim | Re-derivation result |
|---|---|
| Source store is the edit target; `.claude/**` is a regenerated deploy artifact | CONFIRMED. `.claude-extensions.json` resolves `core.source_dir` to `/home/benjamin/.config/nvim/agent-system/extensions/core`. The dispatch also reports the deployed tree STALE for `core`, so Phase 5's redeploy is load-bearing, not cosmetic. |
| `orchestrate-triage-classify.sh`'s `partial` branch order is `$cont` -> implement; `elif ($bc > 0)` -> needs_human; else implement | CONFIRMED verbatim at lines 449-465 (report said 449-467; the arm ends at 465 — a 2-line drift, no semantic change). |
| `$hinfo` reads only the handoff; the "Context Flatness Constraint" comment says so in those words | CONFIRMED. Comment at line 321: "only `.orchestrator-handoff.json` — never a plan, report, or summary". The loop runs lines 321-392 (report said 321-391). |
| An `aux_dispatch[]` row carries `orchestrator_mode: false`, no `handoff_path`, and never writes the handoff | CONFIRMED. `skills/skill-orchestrate/SKILL.md:183` — "NO `handoff_path` key at all: an aux dispatch never writes `.orchestrator-handoff.json`". `agents/reviser-agent.md` MUST NOT #10 repeats it. `docs/architecture/handoff-schema.md`'s Postflight Boundary (line 1058) confirmed present. |
| An aux row never reaches Move 3, so no postflight clears the blocker | CONFIRMED. `SKILL.md`'s MUST NOT after the aux loop: "an `aux_dispatch[]` row never reaches Move 3 or contributes to `failed_tasks`". |
| The `needs_human` bucket charges `failed_tasks` with no provenance tag, around line 2241 | CONFIRMED at line 2240-2242; the `mt_set` writes `.failed_tasks` only, no `failed_tasks_cause` key. |
| A dependent is declared "a predecessor dependency reached a non-completed terminal status or is itself failed; this task can never proceed" | CONFIRMED as an exact string at two sites (lines 1792 and 1848). |
| `blockers[0]`-only derivation in postflight | CONFIRMED at `orchestrate-cycle-postflight.sh:2177-2182`. |
| Shared territory with the aux-carrier record on both scripts | CONFIRMED by `specs/state.json`: three concurrent siblings this cycle (570, 742) declare `docs/architecture/orchestrate-state-machine.md`, and 742 also declares `skills/skill-orchestrate/SKILL.md`. See Risks. |

One correction to the research report's own account, found at plan time and NOT in the report:
`orchestrate-cycle-plan.sh` carries a **second** `needs_human` source the report never named — a
post-triage override (lines ~1991-2015) that flips any `implement` verdict back to `needs_human`
while `aux_pending[t].kind == "blocker-research"` is still set. The triage-side fix therefore
cannot by itself make such a task implement-eligible in a cycle where that obligation is
outstanding. This does not invalidate the design: in exactly those cycles an aux row IS emitted,
so the charge-withhold half covers them. It does mean the charge-withhold half is load-bearing
rather than merely additive, and it is recorded as an explicit non-goal boundary below.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

`specs/ROADMAP.md` milestone M6 ("The dispatch handoff contract"), Batch 1. The milestone gate
names this task's outcome in its own words: "a blocker-triggered aux revision clears its blocker
through triage". One roadmap-tracked task is blocked on this one landing (the `ask_user`
non-charge record, M6 Batch 2), and this plan deliberately reuses the same non-charge precedent
that record will extend rather than pre-empting its scope. No roadmap file is written by this
task.

## Goals & Non-Goals

**Goals**:

- A `partial` task whose handoff carries a non-empty `blockers[]` AND whose `.plan-revised.json`
  is fresher than that handoff with `reason == "blocker"` does NOT classify `needs_human`.
- `orchestrate-cycle-plan.sh` does not charge a `needs_human` task into `failed_tasks` in the
  same cycle it prepares that task's own `aux_dispatch[]` row, and says so in a `blocked[]` row.
- A dependent is not declared permanently unreachable while its predecessor's own aux remedy is
  in flight.
- Two regression suites that demonstrably fail on today's code (mutation-check discipline, per
  `context/standards/shell-script-testing.md`).
- `docs/architecture/orchestrate-state-machine.md`, `docs/architecture/handoff-schema.md`, and
  `skills/skill-orchestrate/SKILL.md` state the chosen supersession rule.

**Non-Goals**:

- Granting `aux_dispatch[]` rows any handoff-write access. The Postflight Boundary and
  `SKILL.md`'s "an aux dispatch never writes `.orchestrator-handoff.json`" survive unchanged;
  this task adds a READ on the triage side, never a write on the aux side.
- Reading plan-file prose or phase markers from `orchestrate-triage-classify.sh`. The Context
  Flatness Constraint is extended by exactly one bounded JSON sidecar of the same genre as the
  handoff, and its header comment is corrected to say so.
- Multi-blocker precision. A handoff carrying 2+ blockers stays `needs_human` after one is
  withdrawn. This is correct under the single-blocker-at-a-time invariant and is a pre-existing
  gap (nothing ever re-triggers a second blocker-research round against the same stale handoff),
  not one this task introduces.
- Extending the supersession to the `blocked`-status arm's own `($bc > 0)` discharge check
  (line ~501). That arm is a different decision, reached only after dependencies are satisfied.
- Retagging the `needs_human` charge as `"dependency"`-equivalent or folding it into the
  every-cycle re-derivation loop. The one-cycle withhold reaches the acceptance criterion
  without re-opening that split.
- Changing the post-triage `blocker-research` override (lines ~1991-2015). It stays exactly as
  written; the charge-withhold half is what makes its verdict non-fatal.
- Closing the `--dry-run` / live divergence in `aux_pending` consumption (the clear loop runs
  only in the live half, so a dry-run cycle can see an `aux_pending` entry a live cycle would
  already have cleared). Pre-existing, orthogonal, and recorded in Risks for fixture design only.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A stale `reason: "blocker"` sentinel predating the current handoff is read as having cleared it | H | M | Both gates required together, never either alone: `reason == "blocker"` AND `revised_at` strictly greater than the handoff file's own mtime. The handoff is re-read fresh on every triage call, so any new dispatch's handoff necessarily post-dates the old sentinel and the supersession self-expires. |
| A `drift`-reason revision is misread as clearing a blocker | M | M | The `reason == "blocker"` gate excludes it. A dedicated negative fixture pins this. |
| Over-relaxation: the decrement fires where no sentinel applies, silently dropping a real blocker | H | L | The decrement is `max($bc - 1, 0)`, never a clear-to-zero, and three negative fixtures (no sentinel; `drift` sentinel; stale `blocker` sentinel) assert the verdict stays `needs_human`. |
| Withholding the charge reads as weakening human escalation | M | L | The task is still classified `needs_human` and still emits a `blocked[]` row naming the in-flight remedy; only the session-permanent exclusion is deferred by one cycle. When no aux row is prepared, the charge fires exactly as today — pinned by a mutation-guard fixture. |
| Territory collision: siblings 570 and 742 declare `docs/architecture/orchestrate-state-machine.md` this same cycle, and 742 also declares `skills/skill-orchestrate/SKILL.md` | M | M | Per `context/contracts/territory.md` (Cross-Task Territory): re-read each of those three files immediately before editing; stage this task's own hunks by explicit file list, never a directory or glob add; never run `git-snapshot.sh` in its reverting default mode; treat an unexpected failure outside this task's own `file_scope` as possibly a sibling's in-flight edit; on observing a foreign commit or modification, stop and report after checking `git log`. |
| `--dry-run` sees an `aux_pending` entry a live cycle would have cleared, so a dry-run fixture can reach the post-triage override where a live one would not | M | M | Charge-side fixtures use REAL (non-dry-run) cycles with stubbed `orchestrate-build-dispatch.sh` and `update-task-status.sh`, following the Group 42 minimal-LIVE-cycle convention already in the suite. |
| The deployed `.claude/` tree is already stale for `core`, so a gate run against the deployed copy could measure pre-change code | M | H | Phase 5 redeploys before the final verification, and no phase hand-patches anything under `.claude/**`. |

## Decisions

- **`blocker_count` stays the raw array length in the emitted verdict.** The classifier's own
  header documents it as "Length of the handoff's `blockers` array"; redefining it to mean the
  effective count would silently change a documented output field. The effective count is used
  for branching only, and a new boolean output field carries the supersession fact so the verdict
  stays auditable.
- **`handoff_state` gains one new value, `"superseded"`.** Emitting `"empty"` for a handoff that
  demonstrably carries a blocker would be false. A live grep over `scripts/`, `skills/`, `docs/`,
  `context/`, and `agents/` found `handoff_state` has **no consumer outside
  `orchestrate-triage-classify.sh` and its own test suite** (`test-orchestrate-cycle-plan.sh`
  reads only `.task_number`, `.group`, and `.reason`), so adding a value is safe and needs no
  consumer migration.
- **The withhold is keyed on any non-empty `aux_emit_kind[$t]`, not only `plan-revision`.** The
  blocker chain's first round emits `blocker-research`, and that is precisely the round in which
  the post-triage override forces `needs_human`; keying only on `plan-revision` would leave the
  first round charging and defeat the remedy before it starts.
- **No coupled generated surface is owed by any phase of this plan.** Checked at plan time rather
  than assumed: `agent-system/extensions/core/index-entries.json` carries a `line_count` field for
  all 182 of its entries, but every one of those paths is `context/`-relative (`architecture/`,
  `patterns/`, `standards/`, and the other `context/` subtrees). This plan touches `scripts/`,
  `scripts/tests/`, `docs/architecture/`, and `skills/` and nothing under `context/`, so no phase
  moves an indexed line count and no generated artifact's path is owed as a declaration. Re-run
  the prefix check before widening any phase's file list into `context/`.
- **The withhold lives in the `needs_human` bucket arm, not in `compute_dependency_verdict()`.**
  The aux decision block (line ~1425) already runs before the bucketing loop (line ~2236), so
  `aux_emit_kind` is populated where the arm needs it; and because only the charge is withheld,
  every dependent's `has_failed_pred` is automatically correct that cycle with no change to the
  dependency machinery or the section-(a3) re-derivation loop.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3, 4 | 2 |
| 4 | 5 | 3, 4 |

Phases within the same wave can execute in parallel.

### Phase 1: Triage-Side Sentinel Supersession [COMPLETED]

**Goal**: `orchestrate-triage-classify.sh`'s `partial` branch stops classifying `needs_human`
when a fresh `reason: "blocker"` plan revision has withdrawn the one blocker the handoff still
names.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-triage-classify.sh` immediately
      before editing (concurrency; see Risks). *(completed)*
- [x] In the per-candidate loop (lines ~321-392), after the existing `mtime` computation, read
      `{task_dir}/.plan-revised.json` guarded exactly the way the handoff read is guarded: file
      exists AND `jq empty` parses. Resolve the directory with the same
      `task_lookup_dir`-based expression the handoff path already uses — never a second path
      idiom. *(completed: introduced `row_task_dir` once, reused for both the handoff and
      sentinel paths)*
- [x] Compute `revision_supersedes=true` iff all three hold: the sentinel parsed, its `reason`
      equals the string `blocker`, and its `revised_at` is an integer strictly greater than the
      handoff file's own `mtime` (reuse the `mtime` variable already in scope; do not introduce
      a second timestamp source). Default `false` on any missing, unparseable, non-integer, or
      absent-`mtime` case — fail closed, never supersede on a doubt. *(completed)*
- [x] Add `revision_supersedes` to both `$hinfo` shapes the loop writes, including the two
      `state: "absent"` early-`continue` writes, so the key is never missing for a candidate the
      loop touched. *(completed)*
- [x] In the `partial` branch only (lines ~449-465), bind
      `$eff_bc = (if $sup then ([$bc - 1, 0] | max) else $bc end)` and branch the
      `elif ($bc > 0)` test on `$eff_bc`. Leave the `blocked` arm's own `($bc > 0)` test
      (line ~501) and its `$hstate_out` derivation reading the raw `$bc`, unchanged. *(completed)*
- [x] Emit `blocker_supersession` (bool) as a new output field on every row of the `partial`
      branch, and emit `handoff_state: "superseded"` on the arm reached when `$bc > 0` but
      `$eff_bc == 0`. Keep `blocker_count` as the raw `$bc` on every row. *(completed)*
- [x] Extend the script's own header: the `handoff_state` enum gains `"superseded"`, the new
      `blocker_supersession` field is documented, and the Context Flatness Constraint comment at
      line 321 is corrected to name `.plan-revised.json`'s freshness fields as the one additional
      bounded JSON this loop reads for the `partial` branch. *(completed)*
- [x] Add to `agent-system/extensions/core/scripts/tests/test-orchestrate-triage-classify.sh`, in
      the established sibling-fixtures-in-one-state.json style: (1) the RED fixture — `partial`,
      handoff with one `blockers[]` entry, no continuation, sentinel `reason: "blocker"` with
      `revised_at` newer than the handoff mtime -> expect `group: "implement"`,
      `handoff_state: "superseded"`, `blocker_count: 1`, `blocker_supersession: true`;
      (2) negative — `reason: "drift"`, same freshness -> `needs_human`;
      (3) negative — `reason: "blocker"` but `revised_at` OLDER than the handoff mtime ->
      `needs_human`; (4) negative — no sentinel file at all -> `needs_human`;
      (5) precedence — continuation pointer present AND a fresh `blocker` sentinel -> still
      `continuation`/`implement` (continuation outranks everything);
      (6) two `blockers[]` entries with one fresh `blocker` sentinel -> still `needs_human`
      (the documented multi-blocker non-goal). Control mtimes with `touch -d` and set
      `revised_at` literally in the fixture JSON — never a `sleep` or a wall-clock read.
      *(completed: tasks 150-155, project numbers were free; suite now 72 passed, 0 failed)*
- [x] Run the suite against the PRE-fix script once (stash the script edit, or run the fixture
      block against a pristine copy) and record in the commit body that case (1) FAILED before
      the fix — the mutation-check evidence `shell-script-testing.md` requires. *(completed: used
      the pristine-copy alternative, not git stash, per git-workflow.md's stash-identity
      restrictions — `git show HEAD:...` extracted the pre-fix script into a sandboxed scratch
      copy; Fixture 1 classified `needs_human`/`blockers` there vs. `implement`/`superseded`
      post-fix)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-triage-classify.sh agent-system/extensions/core/scripts/tests/test-orchestrate-triage-classify.sh` covers the changed module plus its enumerated direct dependents, resolving and running `suite_selection_select`'s measured output for this phase's whole touched set: test-force-phases.sh, test-lint-json-channel-discipline.sh, test-orchestrate-build-dispatch.sh, test-orchestrate-context-growth.sh, test-orchestrate-cycle-plan.sh, test-orchestrate-cycle-postflight.sh, test-orchestrate-suggest-next-batch.sh, test-orchestrate-triage-classify.sh, test-orchestrate-unwind-dispatch.sh, test-routing-resolution.sh.

**Scope Hypothesis**: the edit is hypothesized to touch 2 files and to need no change in any
`handoff_state` consumer, on the plan-time measurement that `handoff_state` appears nowhere under
`scripts/`, `skills/`, `docs/`, `context/`, or `agents/` outside the classifier and its own suite.
Confirm at implementation time by re-running that grep before editing; if a new consumer has
appeared, add it to this phase's `Files to modify` rather than proceeding.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-triage-classify.sh` - sentinel read in the per-candidate loop, `revision_supersedes` in `$hinfo`, `$eff_bc` branching in the `partial` arm, two new output facts, header/Context-Flatness comment correction
- `agent-system/extensions/core/scripts/tests/test-orchestrate-triage-classify.sh` - six fixtures: one RED mutation-check case plus five negative/precedence guards

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-triage-classify.sh` exits 0
  with no `[FAIL]` line, and its pass count is at least 60 plus the six cases this phase adds.
  Absolute criterion, legitimate here: this suite was measured GREEN at starting commit
  `1d0b67800` (60 passed, 0 failed, exit 0) at plan time.
- The scoped check named in Tier Justification above exits 0, with its exit status checked rather
  than a stdout diff. A failure in a selected suite other than the two measured under Testing &
  Validation is re-run at `1d0b67800` before being attributed to this phase.
- `grep -c 'superseded' agent-system/extensions/core/scripts/orchestrate-triage-classify.sh`
  returns at least 2 (the emitted value and the header enum entry) — confirming the header was
  updated in the same change as the behavior, not left stale.

---

### Phase 2: Withhold the `failed_tasks` Charge While a Remedy Is In Flight [COMPLETED]

**Goal**: `orchestrate-cycle-plan.sh`'s `needs_human` bucket stops charging `failed_tasks` in the
same cycle it prepares that task's own `aux_dispatch[]` row, while charging exactly as today when
no remedy is in flight.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` immediately before
      editing (concurrency; see Risks). *(completed)*
- [x] In the `needs_human)` bucket arm (lines ~2240-2243), guard the `mt_set` charge on
      `[ -z "${aux_emit_kind[$t]:-}" ]`. When `aux_emit_kind[$t]` IS non-empty: emit no charge,
      and emit a `blocked[]` row whose reason names the in-flight remedy and its kind explicitly
      (the kind value, the task number, and the fact that the charge is deferred to the next
      cycle), then `continue` exactly as the arm already does. The classification itself is NOT
      changed — the task stays `needs_human` this cycle. *(completed)*
- [x] Keep the existing unguarded `blocked[]` row for the no-remedy case byte-identical, so the
      Group 42 and Group 43 fixtures that assert its exact reason text keep passing. *(completed:
      Group 42/43 re-ran green, 0 regressions)*
- [x] Add a comment at the arm naming the `ask_user` non-charge precedent in
      `docs/architecture/orchestrate-state-machine.md` as the reasoning this withhold reuses, and
      stating that the next cycle's ordinary classification is the safety net if the remedy never
      lands. *(completed)*
- [x] Add Group 44 to `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh`
      (44 is the next free number; 43 is the current highest), Cases A and B, following Group 42's
      minimal-LIVE-cycle convention verbatim: stub `orchestrate-build-dispatch.sh` and
      `update-task-status.sh` at group entry, restore the real copies in a group-scoped teardown.
      *(completed)*
- [x] Case A (RED on today's code): a `partial` task with a one-entry handoff `blockers[]`, no
      continuation, and a parseable `.blocker-research.json` carrier in its task dir, run as a
      REAL cycle -> assert the task is NOT in `failed_tasks` on disk in the per-session state
      file, that exactly one `blocked[]` row names it, that the row's reason mentions the
      in-flight remedy, and that an `aux_dispatch[]` row of kind `plan-revision` was emitted for
      it in the same cycle. *(completed)*
- [x] Case B (mutation guard, must pass both before and after): the same `partial` task with the
      same handoff blockers but NO `.blocker-research.json`, NO `.drift-inspection.json`, and no
      `aux_pending` entry -> assert the task IS charged into `failed_tasks` on disk and the
      `blocked[]` row carries the unchanged `needs_human` reason text. *(completed)*
- [x] Record in the commit body that Case A FAILED before the fix and Case B passed both sides.
      *(completed: verified via a scratch sandbox built from `git show HEAD:path` against the
      pre-fix script, not git stash — see Phase 1's same finding)*
- [x] *(deviation, not in the original task list)* The implementation-time re-run surfaced a
      PRE-EXISTING fixture this phase's own Scope Hypothesis did not name: Group 40 Case I (added
      by an earlier, unrelated change) seeds exactly the "second needs_human source" scenario this
      plan's Research Integration section already flagged — an `aux_pending[t].kind ==
      "blocker-research"` obligation with no carrier yet, which sets `aux_emit_kind[$t] =
      "blocker-research"` and is therefore now correctly covered by this phase's withhold. Case I
      previously asserted the OLD (pre-fix) behavior: the colliding task charged to `failed_tasks`
      and labelled "(failed this session...)" in the `stop.message`. That assertion is no longer
      true by design (the plan's own Decision: the withhold is keyed on ANY non-empty
      `aux_emit_kind[$t]`, not only `plan-revision`, precisely to cover the blocker-research
      round). Updated Case I's comment and three assertions to the new correct expectations
      (absent from `failed_tasks`, an `aux_dispatch[]` row of kind `blocker-research` present, and
      the `stop.message` naming the collision WITHOUT the failed-this-session clause) rather than
      leaving a stale, now-incorrect fixture in a suite this plan claims a green baseline for.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` covers the edit (one arm of one script, no externally visible signature change: the emitted `plan_json` keys are unchanged and only a `blocked[]` reason string and a conditional `failed_tasks` write differ), resolving and running `suite_selection_select`'s measured output for this phase's whole touched set: test-batch-gate-pending-marker.sh, test-deploy-baseline-lib.sh, test-deploy-ledger-lib.sh, test-force-phases.sh, test-gate-out-self-attribution.sh, test-git-commit-scoped.sh, test-handoff-dispatch-identity.sh, test-handoff-reader-parity.sh, test-lint-deploy-caller-wrap.sh, test-lint-json-channel-discipline.sh, test-mint-dispatch-seq.sh, test-orchestrate-batch-gate.sh, test-orchestrate-build-dispatch.sh, test-orchestrate-churn.sh, test-orchestrate-context-growth.sh, test-orchestrate-cycle-plan.sh, test-orchestrate-cycle-postflight.sh, test-orchestrate-predispatch-review.sh, test-orchestrate-record-decision.sh, test-orchestrate-triage-classify.sh, test-orchestrate-unwind-dispatch.sh, test-postflight-deploy-gate.sh, test-redeploy-checkpoint-promotion.sh, test-resume-scan-nonconformance.sh, test-routing-resolution.sh, test-session-registry.sh, test-session-runtime-files.sh.

**Scope Hypothesis**: the edit is hypothesized to be confined to the `needs_human)` arm plus one
new test group, 2 files, with no change required in `compute_dependency_verdict()` or the
section-(a3) re-derivation loop — on the plan-time reading that withholding only the charge leaves
every dependent's `has_failed_pred` automatically correct. Confirm at implementation time by
running Group 42 and Group 43 unchanged after the edit; if either regresses, the dependency
machinery was in scope after all and this phase's file list widens. The hypothesis also carries
the plan-time measurement that `aux_emit_kind` is already populated at the bucketing loop (the
aux decision block runs at line ~1425, the bucket at ~2240); confirm that ordering still holds by
reading both line regions before editing, since either could have moved.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - conditional charge in the `needs_human)` bucket arm, plus the remedy-in-flight `blocked[]` row and its precedent comment
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - Group 44 Cases A and B with the Group 42 stub/teardown convention

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` exits 0 with
  no `[FAIL]` line, and its pass count is at least 525 plus the cases this phase adds. Absolute
  criterion, legitimate here: this suite was measured GREEN at starting commit `1d0b67800` (525
  passed, 0 failed, exit 0) at plan time.
- The scoped check named in Tier Justification above exits 0, with its exit status checked rather
  than a stdout diff. A failure in a selected suite other than the two measured under Testing &
  Validation is re-run at `1d0b67800` before being attributed to this phase.
- Group 42 Cases A-F and Group 43 Cases A-C each still pass, pinning that the unguarded
  `needs_human` reason text and the dependency-tagged re-derivation are untouched.

---

### Phase 3: The Dependent Is Not Written Off While the Remedy Is In Flight [COMPLETED]

**Goal**: prove end to end, across two cycles of one session, that a dependent of a task with an
in-flight aux remedy is never told it "can never proceed".

**Tasks**:

- [x] Re-read `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh`
      immediately before editing (Phase 2 touched it; a sibling may have too). *(completed)*
- [x] Add Group 44 Case C: two sibling tasks in one batch — a predecessor in the Case A shape
      (`partial`, one handoff blocker, parseable `.blocker-research.json`) and a dependent whose
      `dependencies` names it. Run cycle 1 as a REAL cycle under one session. *(completed)*
- [x] Cycle 1 assertions: the predecessor is NOT in `failed_tasks`; the dependent is NOT in
      `failed_tasks`; the dependent carries NO `blocked[]` row with the exact string "a
      predecessor dependency reached a non-completed terminal status or is itself failed; this
      task can never proceed"; the dependent appears as `deferred[]` (ordinary wave ordering on a
      live in-batch predecessor) rather than blocked. *(deviation: altered — empirically verified
      at implementation time, via a standalone scratch harness built from the current source
      store, that the dependent is NOT in `deferred[]` at all in this scenario: it is silently
      absent from `dispatch[]`, `deferred[]`, AND `blocked[]` alike, because
      `compute_dependency_verdict`'s in-batch-pending branch `continue`s with no row of any kind
      ("ordinary wave ordering ... Stay silent", per that function's own comment). This plan's
      prose describing a `deferred[]` row did not match the actual code path. Asserted the
      verified-correct behavior — absence from all three arrays, plus absence from
      `failed_tasks` — instead of the originally-assumed `deferred[]` presence; the underlying
      acceptance goal ("never written off") is unchanged by this correction.)*
- [x] Between cycles, simulate what the aux dispatch does rather than dispatching it: write
      `{predecessor task_dir}/.plan-revised.json` with `reason: "blocker"` and a `revised_at`
      strictly greater than the handoff file's mtime, and leave the handoff's `blockers[]`
      untouched — that is the whole point of the defect. *(completed)*
- [x] Cycle 2 assertions (the same session, same per-session state file): the predecessor is
      still NOT in `failed_tasks`; the dependent still carries no "can never proceed" row and is
      not in `failed_tasks`; and the predecessor is no longer classified `needs_human` — Phase 1's
      supersession is what makes this cycle's verdict differ, so this case is the integration
      proof that both halves compose. *(completed)*
- [x] Record in the commit body which cycle-2 assertion FAILED before Phase 1's fix (it must be
      the predecessor's classification) and which FAILED before Phase 2's (the charge), so the RED
      evidence attributes each failure to its own remedy rather than to the pair. *(completed: see
      commit body — verified via two scratch sandboxes built from commit `1d0b67800`, each
      carrying exactly one of the two fixes)*
- [x] Add a group-scoped teardown restoring the real `orchestrate-build-dispatch.sh` and
      `update-task-status.sh` if Case C introduced its own stubs beyond Phase 2's. *(completed:
      Case C reuses Phase 2's own group-entry stubs and group-exit teardown; no separate stub/
      teardown pair was needed)*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` covers this phase (fixtures added to one suite file, no production script changed), resolving and running `suite_selection_select`'s measured output for this phase's touched path: test-batch-gate-pending-marker.sh, test-deploy-ledger-lib.sh, test-force-phases.sh, test-gate-out-self-attribution.sh, test-mint-dispatch-seq.sh, test-orchestrate-batch-gate.sh, test-orchestrate-churn.sh, test-orchestrate-context-growth.sh, test-orchestrate-cycle-plan.sh, test-orchestrate-cycle-postflight.sh, test-orchestrate-record-decision.sh, test-resume-scan-nonconformance.sh, test-session-registry.sh.

**Files to modify**:

- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - Group 44 Case C, the two-cycle dependent-cascade integration case

**Verification**:

- Group 44 Case C passes, and `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh`
  exits 0 with no `[FAIL]` line and a pass count at least that of the Phase 2 close plus Case C's
  own assertions (the 525-case plan-time baseline under Testing & Validation is the floor).
- The cycle-2 assertion that the predecessor is no longer `needs_human` is asserted on the
  classifier's own verdict for that task, not on the absence of a `failed_tasks` entry — the two
  are independent facts and conflating them would let Phase 2's fix alone make Phase 1's
  acceptance vacuously true.

---

### Phase 4: State the Supersession Rule in the Architecture and Skill Documents [COMPLETED]

**Goal**: the three documents that describe the handoff contract, the `failed_tasks` charge sites,
and the aux-dispatch boundary each state the rule this task implements, so a future reader is not
left with text the code has outgrown.

**Tasks**:

- [x] Re-read all three target files immediately before editing. Two concurrent siblings declare
      `docs/architecture/orchestrate-state-machine.md` and one declares
      `skills/skill-orchestrate/SKILL.md` in their own `file_scope` this same cycle (see Risks);
      check `git log` before concluding any foreign change is your own, and stop and report a
      foreign uncommitted modification rather than editing over it. *(completed: `git status`
      showed no uncommitted foreign changes; `git log` showed sibling task 742 had already
      committed its own changes to both files earlier this cycle — built on top of that committed
      state, re-read fresh before editing, no collision)*
- [x] In `docs/architecture/orchestrate-state-machine.md`'s "What may be charged to
      `failed_tasks`, and by whom" section (lines ~897-941): amend the `needs_human` bullet so it
      names the new conditional exemption explicitly — withheld in any cycle in which an
      `aux_dispatch[]` row is prepared for that same task, charged by the next cycle's ordinary
      classification if the remedy never lands — written parallel to the `ask_user` exemption two
      bullets above it. Keep the four-permanent-causes / one-re-derived-cause split intact; the
      `needs_human` site is still untagged and still permanent once it fires. *(completed: added
      as a new bullet directly after the two `ask_user` bullets)*
- [x] In the same document's "Context Flatness Guarantee" section (lines ~454-492): state that
      the `partial`-branch handoff read additionally consults `.plan-revised.json`'s freshness
      fields, and say whether that read is counted among the three sanctioned grep-only exceptions
      or sits outside them (it is a bounded JSON read of the handoff's own genre, not an artifact
      prose grep, so it is NOT a fourth grep exception — say so in those terms rather than leaving
      the question open). *(completed)*
- [x] In `docs/architecture/handoff-schema.md`'s `blockers` section (lines ~259-293): add the
      supersession rule where the base engine's `blockers | length` read is described — a fresh
      `reason: "blocker"` `.plan-revised.json` supersedes exactly one entry of that length for
      `partial`-branch classification purposes, the handoff itself is never rewritten by the aux
      path, and the Postflight Boundary is unchanged. *(completed)*
- [x] In the same document's "Postflight Boundary" section (line ~1058): add one sentence stating
      that the rule above is a READ on the triage side, adding no write capability to any aux
      dispatch, so nothing in that boundary is relaxed. *(completed)*
- [x] In `skills/skill-orchestrate/SKILL.md`'s MUST NOT after the aux loop (~line 186): sharpen
      "its only effect is a written file or a revised plan a later cycle picks up" to name
      `.plan-revised.json` as the specific sanctioned channel through which a later cycle's triage
      picks up a plan revision — the "never writes `.orchestrator-handoff.json`" prohibition at
      line 183 stays verbatim. *(completed: a first, fuller phrasing pushed the file 260 bytes
      over its configured `verify-deploy.sh` size-ceiling gate; condensed to a shorter form
      naming the same channel and section reference, confirmed green on redeploy)*
- [x] Verify no task-number reference and no record-versioning language entered any of the three
      files (both rules bind under `agent-system/**`): cite durable anchors — section headings,
      filenames, the `.plan-revised.json` field names — never a record number, and state the
      current rule without narrating that it replaces an earlier one. *(completed:
      check-task-references.sh reports 0 occurrences for both target directories)*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` is the covering check for a source-store, non-`specs/**` markdown edit (doc-lint plus the task-reference lint), with `TARGET` the repository root that holds both a deployed `.claude/` tree and the `agent-system/extensions` source store — the selector's output for these three paths is mixed (real suites alongside the no-mapped-suite sentinel), so the sentinel is not claimed here.

**Files to modify**:

- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - `needs_human` charge-site exemption bullet; Context Flatness Guarantee amended for the sentinel read
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` - supersession rule in the `blockers` section; one Postflight-Boundary sentence confirming no write capability is added
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - name `.plan-revised.json` as the aux-revision consumption channel in the aux-loop MUST NOT

**Verification**:

- `bash agent-system/extensions/core/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  exits 0, with the exit status itself checked — gate 3 (doc-lint) and gate 4 (task-reference
  lint) must each report a real result, not SKIP; a run in which both SKIP attests to nothing.
- `bash .claude/scripts/check-task-references.sh agent-system/extensions/core/docs/architecture agent-system/extensions/core/skills/skill-orchestrate`
  reports no finding, exit status checked.
- Each of the three files names the rule in its own section: a `grep -n 'plan-revised'` returns at
  least one hit in each of the three.

---

### Phase 5: Redeploy the Source Store and Close the Gate [COMPLETED]

**Goal**: the deployed `.claude/` tree carries every change in this task, and the complete gate
set is accounted for.

**Tasks**:

- [x] Confirm every prior phase's work is committed and the working tree holds no half-applied
      edit, then regenerate the deployed tree:
      `timeout 540 bash .claude/scripts/deploy-headless.sh` — invoked with the Bash tool's
      `timeout` parameter raised to 600000, per `context/patterns/external-process-wait.md`
      Rule 1. Hand-patching any file under `.claude/**` as a substitute is forbidden. *(completed:
      a mid-Phase-4 redeploy already landed this task's full edit set cleanly, 42/42 checks;
      this phase's own redeploy re-confirmed the identical clean result since no further
      source-store edit landed in between)*
- [x] Check `git status --short` for any file the regeneration left dirty that this task did not
      author, and commit only this task's own hunks by explicit file list. No coupled generated
      surface is owed by this task (see Decisions), so a dirty generated file here is a signal to
      investigate, not an expected reconciliation. *(completed: no new dirty file attributable to
      this task's own edits. Two FOREIGN, pre-existing uncommitted files were observed —
      `agent-system/extensions/core/index-entries.json` and
      `agent-system/extensions/core/scripts/validate-handoff.sh`, confirmed via `git log` to
      belong to the still-in-flight task 665 dispatch (not this task's own work), per the
      Territory contract this was reported to the team lead rather than edited over or
      dismissed; this task's own commits never stage those two paths)*
- [x] Re-run both acceptance suites from the deployed tree as well as the source store, so the
      change is proven in the tree that actually executes:
      `bash .claude/scripts/tests/test-orchestrate-triage-classify.sh` and
      `bash .claude/scripts/tests/test-orchestrate-cycle-plan.sh`. *(completed: 72 passed/0 failed
      and 541 passed/0 failed respectively, from the deployed tree)*
- [x] Run the scoped touched-path check over this task's own modified paths:
      `bash .claude/scripts/verify-touched.sh <this task's own touched paths>` — explicit path
      arguments, never the no-argument form, which would sweep in every concurrent sibling's edits
      on this shared tree. *(completed: 47 suites selected, 102 passed, 0 failed, 1 owed — see
      below)*
- [x] Record in the handoff that the complete gate set is deferred to the orchestration close
      (`context/contracts/batch-gate-stage.md`), not independently run by this phase, and name the
      scoped check above as this dispatch's own discharge. *(completed: see handoff. The scoped
      run recorded exactly one OWED-NOT-PAID entry in this task's own
      `records/full-sweep-owed.jsonl` —
      `agent-system/extensions/core/docs/architecture/handoff-schema.md`, "no map row and no
      class row; ran the --cost-class free fallback set" — a markdown doc with no suite mapping,
      not silently dropped, deferred to the once-per-batch `verify-deploy.sh` close per the
      dispatch's own UNMAPPABLE-CRITERION/NO-APPLICABLE-NARROWING-FORM carve-out)*

**Timing**: 1 hour

**Depends on**: 3, 4

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, which is an implicit scope claim over the entire deployed tree

**Verification**:

- `bash .claude/scripts/verify-touched.sh <this task's own touched paths>` exits 0, with its exit
  status checked rather than a stdout diff. A failure in a selected suite other than the two
  measured under Testing & Validation is re-run at `1d0b67800` before being attributed to this
  task.
- Both acceptance suites pass from the DEPLOYED tree (`.claude/scripts/tests/`), not only from the
  source store — this is the independent re-sweep that would catch a deploy that silently dropped
  a change, and it does not reuse the source-store run's own invocation as its evidence.
- The complete gate set (`verify-deploy.sh`) is explicitly DEFERRED to the orchestration close
  under `/orchestrate`, per `plan-format.md`'s Verification Tiers invariant; this phase runs the
  scoped check above as its own in-dispatch obligation and states the deferral in its handoff. A
  standalone, non-orchestrated run of this phase instead runs
  `bash .claude/scripts/verify-deploy.sh` directly.

## Testing & Validation

Plan-time baselines, measured against starting commit `1d0b67800`:

- [ ] `test-orchestrate-triage-classify.sh` — **GREEN at the starting commit: 60 passed,
      0 failed, exit 0.** Absolute criteria are legitimate against this suite.
- [ ] `test-orchestrate-cycle-plan.sh` — **GREEN at the starting commit: 525 passed, 0 failed,
      exit 0.** Absolute criteria are legitimate against this suite too; the escape hatch in
      `plan-format.md`'s baseline-relative rule applies precisely because the gate IS green at
      the named starting commit.
- [ ] `verify-touched.sh` over any phase's paths pulls in a suite set WIDER than the two suites
      measured above — 10 suites for Phase 1's paths and 28 for Phase 2's, as measured at plan
      time with `suite_selection_select`. Those wider sets were deliberately NOT swept at plan
      time (the cycle-plan suite alone runs for roughly 20 minutes, and sweeping both unions
      would dominate the plan phase). Criteria naming `verify-touched.sh` are therefore absolute
      (exit status 0, checked as a status and never as a stdout diff) with an explicit
      attribution procedure rather than an invented baseline: a failure in a selected suite
      OTHER than the two measured above is re-run at commit `1d0b67800` before being attributed
      to this task. No baseline is asserted for a suite nobody measured.
- [ ] Mutation-check discipline is satisfied per suite: Phase 1 case (1), Phase 2 Case A, and
      Phase 3 Case C's cycle-2 assertions must each be demonstrated FAILING on the pre-fix code
      and recorded as such in the relevant commit body. A suite that passes unchanged on both
      sides of the fix proves nothing.
- [ ] Negative coverage is asserted explicitly, not assumed: a `drift`-reason sentinel, a stale
      `blocker`-reason sentinel, an absent sentinel, a continuation pointer outranking a fresh
      sentinel, a two-blocker handoff, and a `needs_human` task with no remedy in flight must each
      keep today's verdict.
- [ ] Both acceptance suites pass from the deployed tree after Phase 5's redeploy, independently
      of the source-store run.

**Measured baselines at starting commit `1d0b67800`** (run at plan time, not inherited from
dispatch or hand-off prose):

| Suite | Result at `1d0b67800` |
|---|---|
| `agent-system/extensions/core/scripts/tests/test-orchestrate-triage-classify.sh` | 60 passed, 0 failed, exit 0 |
| `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` | 525 passed, 0 failed, exit 0 |

Both are green, so each suite's post-change criterion is an absolute exit-0 claim and the pass
counts above serve as a sanity floor (a suite that passes with FEWER cases than its baseline plus
the new ones has silently dropped coverage, which is a failure even at exit 0).

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/orchestrate-triage-classify.sh` — sentinel-aware `partial` branch
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — remedy-in-flight charge withhold
- `agent-system/extensions/core/scripts/tests/test-orchestrate-triage-classify.sh` — six new fixtures
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` — Group 44, Cases A-C
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — charge-site exemption and Context Flatness amendment
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` — supersession rule and Postflight-Boundary confirmation
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` — named aux-revision consumption channel
- A regenerated `.claude/` deploy tree (not a committed artifact; gitignored by design)
- `specs/577_aux_revision_cannot_clear_handoff_blocker/summaries/01_*-summary.md` — completion summary

## Rollback/Contingency

Every phase is a separate commit, so the cheapest contingency is a forward revert of the single
offending commit — preferred over any working-tree rollback.

If a working-tree rollback is genuinely needed (an edit that cannot be fixed forward), take the
snapshot first per `context/contracts/recovery.md`'s rollback rung, with the task number explicit,
and note that Phase 5's whole-tree claim means a rollback touching the deployed tree needs that
rung's out-of-scope override flag. Do not emit a bare reverting snapshot as a routine
start-of-phase precaution; for an ordinary defensive checkpoint before risky work use the
non-reverting `--no-revert` form, which is durable without reverting the tree.

Partial-landing contingencies, in order of preference:

- Phase 1 lands and Phase 2 does not: the triage acceptance test passes, but a task whose
  `aux_pending[t].kind == "blocker-research"` obligation is still outstanding is flipped back to
  `needs_human` by the post-triage override and charged, so the cascade half of the defect
  survives. Mark the task `[PARTIAL]` with Phase 2 named as the remaining work; do not report the
  defect closed.
- Phase 2 lands and Phase 1 does not: dependents stop being written off, but the predecessor is
  re-classified `needs_human` every cycle forever once its remedy chain is exhausted. Same
  disposition — `[PARTIAL]`, Phase 1 named.
- Phase 5's redeploy fails: the source store is still correct and committed, so nothing is lost;
  record the failure via `issue-record.sh` and leave the deploy for a follow-up rather than
  hand-patching `.claude/**`.
