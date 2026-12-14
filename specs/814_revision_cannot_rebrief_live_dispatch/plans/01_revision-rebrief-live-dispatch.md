# Implementation Plan: Task #814

- **Task**: 814 - Revision cannot re-brief a live dispatch
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: None
- **Research Inputs**: specs/814_revision_cannot_rebrief_live_dispatch/reports/01_plan-revision-live-dispatch-gap.md
- **Artifacts**: plans/01_revision-rebrief-live-dispatch.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: 1734b16a6

## Overview

Close the mid-phase blind spot by mechanizing the plan-revision freshness check at the one place
sub-step work actually lands: inside `git-commit-phase.sh`, which every implement call site must
already invoke. The check reads the revision sentinel the reviser already writes and compares its
`revised_at` against the committing dispatch's own `dispatch_start_ts` — the freshness rule
`plan-revision-notification.md` already defines — so a dispatch that never polls is checked on its
behalf, at commit time, by a script it calls itself. The commit still lands (the work is green and
reverting under concurrency is barred); what changes is that the condition becomes impossible to
miss and the agent is contractually required to re-brief before taking another sub-step.

### Research Integration

The research report's central structural findings are adopted: a postflight-only check is a
detector rather than a preventer, because the Commit-Per-Green-Substep Mandate lands each sub-step
in git during the dispatch's own run; `git-commit-phase.sh`'s existing Containment Self-Check is
the right shape and posture to mirror; and advancing `dispatch_seq` on revision is not viable
because the seq-keyed precheck is read once, at a dispatch's Stage 0, and can never reach an
already-running dispatch.

Two of the report's premises were re-checked at the starting commit and did **not** hold; the
design below is built on the measured state, not the reported one.

- The report states `git-commit-phase.sh` already receives `--plan-path` "on every call (both
  per-objective and per-phase-closing commits)". Measured: `--plan-path` appears at exactly one
  site in the whole source store, `agent-system/extensions/core/agents/general-implementation-agent.md:1091`
  (the phase-closing commit). The per-objective sub-step call site in the same file omits it, and
  `agent-system/extensions/lean/agents/lean-implementation-agent.md` passes it at no site at all.
  A check keyed on the caller's `--plan-path` would therefore have left the per-objective sub-step
  commit uncovered — precisely the commit the mid-phase gap lets land, and the report's own stated
  primary target. The sentinel freshness comparison is made the primary signal for this reason, and
  plan-path identity is demoted to a fail-open secondary signal.
- The report concludes each revision writes a new plan path, making a path-string comparison
  reliable. Partly confirmed, partly not: `skill-reviser/SKILL.md` Stage 3a does take
  `next_artifact_number` directly and increment it, so the `/revise N` path writes a new path. But
  the aux-row path (`orchestrate-build-aux-dispatch.sh`'s `plan-revision` arm, the path
  `plan-revision-notification.md` identifies as the actual hazard) passes **no** `artifact_number`
  in its prompt at all, leaving that path's numbering agent-derived and unspecified. A path change
  is therefore not a guaranteed consequence of a revision on the very path that matters most.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_flag` was set on this dispatch; `specs/ROADMAP.md` was not consulted and is not
modified by this plan.

## Goals & Non-Goals

**Goals**:

- Give a revision landing against a live dispatch a single defined outcome, mechanized inside a
  script the dispatch itself invokes rather than asserted in agent prose.
- Make that outcome effective against a dispatch that does not poll, and demonstrate it with
  fixtures rather than asserting it.
- Record the three decisions the task description poses, with rationale, in the canonical document
  that already owns this hazard.
- State the relationship to the existing superseded-seq guard where a later reader will meet it,
  so the two are not mistaken for one mechanism.

**Non-Goals**:

- Redesigning the sentinel/re-read pattern. Its writer side already behaves correctly on both call
  paths; only its reader-side granularity and its inaccurate in-place-rewrite description change.
- Making a revision refuse while a dispatch is live (see Decision 1).
- Reverting, amending, or annotating a git commit already landed against a superseded plan (see
  Decision 3).
- Advancing `dispatch_seq` on revision (ruled out on mechanism, not preference).
- Introducing mutual exclusion between a `plan-revision` aux row and a same-task `implement` row.

## Decisions

These three were open in the task description and are settled here. Phase 2 publishes them in
`plan-revision-notification.md`; this section is the authoritative record at implementation time.

**Decision 1 — proceed and invalidate, not refuse.** `plan-revision-notification.md` documents the
absence of mutual exclusion between a `plan-revision` aux row and a same-task `implement` row as a
deliberate design, chosen so a blocker- or drift-driven correction can land *while* a long implement
dispatch is still in flight. Refusing a revision against a live dispatch reverses that choice and
costs exactly what it was chosen to buy: a blocker correction would queue behind an arbitrarily long
build or solve step, which is the case the origin incident was already stuck in. Refusal is also not
cheaply enforceable on the path that matters — the aux row and the implement row are issued in one
message by Move 2, so there is no point at which one can observe the other and decline. The
`/revise N` path already contends on `task-lock.sh` and needs no second refusal layer.

**Decision 2 — a commit-time check inside `git-commit-phase.sh`, keyed on the sentinel's freshness
rule.** Commit-time rather than postflight, because the Commit-Per-Green-Substep Mandate means
sub-step work is already in git before postflight runs. Inside `git-commit-phase.sh` rather than as
a new sibling script, because every implement commit call site already invokes it and it already
derives the phase's touched paths, so the check adds no new call site. Keyed on the sentinel's
`revised_at >= dispatch_start_ts` rather than on a plan-path comparison, because of the two measured
premise corrections above: the caller's `--plan-path` is absent at two of the three call sites, and
a revision on the aux path is not guaranteed to change the path at all. The sentinel rule covers
both revision shapes — a new-path revision and an in-place rewrite — and is already the canonical
freshness test, so the check mechanizes an existing rule rather than inventing a second one.

**Decision 3 — the commit lands; the dispatch stops taking new sub-steps.** Work already committed
against a superseded plan is not reverted, amended, or retracted. Three reasons, all mechanical
rather than preferential: `git-workflow.md` bars a HEAD-moving reset or bare `--amend` while another
writer is live in the repo, which under a co-dispatched aux row is exactly the condition; the work
is green by construction (a sub-step commit only fires once its own verification passed); and
`git-commit-phase.sh`'s own stated design philosophy for its sibling Containment Self-Check is to
never refuse the whole commit over a scope finding. What changes instead is forward motion: the
check surfaces a distinct exit status, the commit is already in history, and the agent is required
to re-brief from the now-linked plan and return `partial` rather than beginning another sub-step
from the stale excerpt. The stale commit is named in the handoff, so the work's provenance is
recorded rather than silently inherited.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A hard-blocking commit refusal strands a dispatch mid-phase, trading correctness for availability | H | M | The check never refuses the commit. It warns, records a non-fatal issue, and returns a distinct non-blocking exit status, mirroring exit 4's existing "non-blocking notice" precedent in the same script |
| Fail-open on a missing or malformed sentinel or dispatch file means a broken tree defeats the check silently | M | L | Accepted, explicitly, as the identical and already-accepted limitation the sibling Containment Self-Check carries. Recorded in the pattern doc as a stated trade-off rather than left to be rediscovered |
| A new exit status is ignored because two of three call sites do not handle it | H | M | Phase 2 adds the `7)` arm to all three `case "$rc"` blocks in the same change that Phase 1's producer lands, and Phase 2 depends on Phase 1 so the flag exists before any call site passes it |
| Scope creep into rewriting the sentinel mechanism wholesale | M | M | Writer side (`reviser-agent.md` Stage 5c, the aux prompt arm) is explicitly untouched; only the reader granularity and the inaccurate in-place description change |
| The aux path's unspecified `artifact_number` is a second, separate defect this plan does not fix | M | H | Out of scope and stated as such in Reasoned Exclusions; the chosen sentinel key is deliberately insensitive to it, so this plan's mechanism works either way |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel.

### Phase 1: Mechanize the Plan Linkage Self-Check in git-commit-phase.sh [COMPLETED]

**Goal**: `git-commit-phase.sh` detects, at every phase and sub-step commit, that a plan revision
landed after the committing dispatch began, and reports it through a distinct non-blocking exit
status — without refusing the commit and without requiring the caller to pass the plan path.

**Tasks**:

- [x] Add one new optional argument, `--dispatch-seq N`, to the argument parser alongside the
      existing `--plan-path`. It is optional for the same reason `--plan-path` is: a caller that
      omits it gets the pre-change behaviour exactly, with the new check skipped. *(completed)*
- [x] Add a "Plan Linkage Self-Check" section, structurally mirroring the existing Phase-Commit
      Containment Self-Check: read `{task_dir}/.dispatch/<dispatch_seq>.md` and extract
      `dispatch_start_ts` from its `## Identity` block; read `{task_dir}/.plan-revised.json` and
      extract `revised_at`; the check fires when `revised_at >= dispatch_start_ts`. `task_dir` is
      the value the script already computes for its fixed stage-path scope — do not recompute it. *(completed)*
- [x] Make the check fail OPEN on every one of: `--dispatch-seq` absent, dispatch file absent or
      unparseable, sentinel absent, sentinel malformed, either timestamp non-numeric, or any
      internal error. Fail-open means proceed exactly as if the check were not present — never
      refuse and never warn on absence, since an absent sentinel is the overwhelmingly common
      normal case. *(completed)*
- [x] On a fire: `warn()` with a message naming the sentinel's own `revised_at`, `plan_path`, and
      `summary` fields and the dispatch's `dispatch_start_ts`; record a non-fatal
      `issue-record.sh --kind issue --class "stale plan"` row through the same call shape the
      Containment Self-Check's drop path already uses; and let the commit proceed to completion
      unchanged. *(completed)*
- [x] Add a secondary, independent plan-path identity comparison that runs only when `--plan-path`
      was supplied: compare it against `specs/state.json`'s current `type: "plan"` artifact path
      for this task. A mismatch fires the same warn/record path. Fail open on a missing, malformed,
      or absent-plan-artifact state file, and skip silently when `--plan-path` was not passed. *(completed)*
- [x] Make the script return exit status `7` when either signal fired AND the commit itself
      succeeded. Exit 7 is the next free code (0-6 are in use) and is a non-blocking notice in the
      same sense exit 4 already is. When the commit itself failed, the commit's own failure code
      wins — never mask a real commit failure with 7. *(completed)*
- [x] Document the check in the script header in the same register as the Containment Self-Check's
      own header block, including the fail-open posture and the stated accepted limitation. *(completed)*
- [x] Extend `tests/test-git-commit-phase.sh` with fixtures covering, at minimum: no sentinel
      present (no fire, exit unchanged); a stale sentinel with `revised_at < dispatch_start_ts`
      (no fire); a fresh sentinel with `revised_at >= dispatch_start_ts` (fires, exit 7, commit
      present in history); `--dispatch-seq` omitted entirely with a fresh sentinel present (no
      fire — the omission path); a malformed sentinel (fail open, no fire, no refusal); a
      `--plan-path` disagreeing with `state.json`'s linked plan (fires via the secondary signal);
      and a fired check alongside a genuinely failing commit (the commit's own code wins, not 7). *(completed: Cases 50-56, all passing)*
- [x] Assert in a fixture that the commit the fired case produced is actually in `git log` — the
      "commit lands" half of Decision 3 is a behavioural claim and must be tested, not assumed from
      the exit code alone. *(completed: Case 52)*

**Timing**: 2.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-commit-source-store-path.sh,test-derived-artifact-probe-lib.sh,test-git-commit-phase.sh,test-git-commit-scoped.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-retract-blocked-phase.sh,test-scope-excursion-record-lib.sh,test-skill-base-lifecycle.sh,test-task-reference-patterns-lib.sh,test-update-task-status.sh` — the selector's own single-invocation output over this phase's whole declared path set, run from the source store because the edit is not yet redeployed.

**Scope Hypothesis**: Exit code `7` is asserted to be the next free status (0-6 observed in use at
the starting commit). Confirm at implementation time by re-grepping the script's own exit sites and
the `case "$rc"` arms in all three call sites before allocating it; if 7 is taken, take the next
free code and carry that value consistently into Phase 2's call-site arms.

**Files to modify**:

- `agent-system/extensions/core/scripts/git-commit-phase.sh` - new `--dispatch-seq` argument, the
  Plan Linkage Self-Check section, the secondary plan-path identity comparison, exit status 7, and
  the header documentation block
- `agent-system/extensions/core/scripts/tests/test-git-commit-phase.sh` - the fixtures enumerated
  above

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-commit-source-store-path.sh,test-derived-artifact-probe-lib.sh,test-git-commit-phase.sh,test-git-commit-scoped.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-retract-blocked-phase.sh,test-scope-excursion-record-lib.sh,test-skill-base-lifecycle.sh,test-task-reference-patterns-lib.sh,test-update-task-status.sh`
  passes with zero failures. `test-git-commit-phase.sh` alone was measured green at the starting
  commit `1734b16a6`, so an absolute clean pass is the correct bar for it rather than a
  baseline-relative one.
- Run from the source store, not via `verify-touched.sh`: that tool resolves its suites against the
  deployed `.claude/scripts/tests/run-all.sh` mirror first, which at this phase still holds the
  pre-change script and would prove nothing about this edit.
- The deployed-vs-source drift gate is NOT clean at this phase and must not be asserted here: these
  edits are source-store-only until Phase 3 redeploys. That gate is deferred by name to Phase 3.

---

### Phase 2: Wire the Call Sites, Tighten the Reader Grain, and Publish the Decisions [COMPLETED]

**Goal**: Every implement commit call site passes `--dispatch-seq` and handles the new exit status;
the reader obligation covers each sub-step rather than only the first edit of a phase; and
`plan-revision-notification.md` carries the three decisions, the corrected description of what a
revision actually does to the plan file, and the explicit distinction from the superseded-seq guard.

**Tasks**:

- [x] Add `--dispatch-seq "{dispatch_seq}"` to all three `git-commit-phase.sh` invocations: the
      per-objective sub-step commit and the phase-closing commit in
      `general-implementation-agent.md`, and the commit call site in `lean-implementation-agent.md`.
      Add `--plan-path "{plan_path}"` to the two sites that currently omit it, so the secondary
      signal is live everywhere rather than at one site only. *(deviation: altered — re-grepping found
      only TWO real `git-commit-phase.sh` call sites, both in `general-implementation-agent.md`;
      `lean-implementation-agent.md`'s Phase Checkpoint Protocol commits via `git-commit-scoped.sh`
      directly, with no `git-commit-phase.sh` call site to wire and no `case "$rc"` block to extend.
      Both real call sites got `--dispatch-seq`; the per-objective site also got the `--plan-path` it
      was missing. Wiring lean's own commit path into this mechanism is recorded as a separate,
      out-of-scope defect rather than silently expanded into — see issues.jsonl.)*
- [x] Add a `7)` arm to each of those three `case "$rc"` blocks. The arm states the outcome
      Decision 3 fixes: the commit landed; do NOT revert, amend, or retract it; re-read the plan
      path now linked in `specs/state.json` before any further work; name the stale-plan commit and
      the sentinel's `summary` in the handoff; and return `partial` with a `continuation_path`
      rather than starting another sub-step from the stale excerpt. *(deviation: altered — a `7)` arm
      was added to both of the two real `case "$rc"` blocks in `general-implementation-agent.md`;
      `lean-implementation-agent.md` has no such block to extend, per the premise correction above.)*
- [x] Tighten the "Pre-write re-read obligation" in both agents from "immediately before writing the
      first edit of this phase" to "immediately before each sub-step's own commit, and before the
      first edit of the phase". Keep the existing narrow scope (that phase's section only, never the
      full plan) verbatim — the grain changes, the breadth does not. State that the mechanized
      commit-time check is the backstop and the prose obligation is the earlier, cheaper catch,
      neither substituting for the other. *(completed: both agents tightened; lean-implementation-agent.md
      additionally notes that this prose re-read is its ONLY guarantee, having no git-commit-phase.sh
      backstop of its own.)*
- [x] In `plan-revision-notification.md`, correct "can rewrite `plans/*.md` in place" in "## The
      hazard": the `/revise N` path takes `next_artifact_number` directly and increments it, so it
      writes a new plan path, while the aux-row prompt supplies no `artifact_number`, leaving that
      path's numbering agent-derived. State both, and state that this is why the commit-time check
      keys on the sentinel's freshness rather than on a plan-path change. *(completed)*
- [x] Extend "## Which remedy carries which guarantee" with the commit-time Plan Linkage Self-Check
      as a third guarantee layer: what it covers that the per-sub-step re-read does not (it is
      mechanized, and the re-read is prose), its fail-open posture, its accepted limitation, and
      exit status 7 as its carrier. *(completed)*
- [x] Add a short subsection recording Decisions 1, 2, and 3 with their rationale, so the
      no-mutual-exclusion design and the choice not to reverse it are stated in one place. *(completed)*
- [x] Add, to "## Adjacent mechanisms that are NOT coverage", a bullet for the `dispatch_seq`
      superseded-seq guard explaining why it structurally cannot fire here: a revision mints no
      dispatch and advances no seq, and the precheck is read once at a dispatch's own Stage 0, so it
      cannot reach an already-running dispatch. This is the task's stated requirement that a later
      reader not mistake the two mechanisms for one. *(completed)*
- [x] Review both of this note's registration descriptions against the rewritten content and reach a
      stated conclusion on each, rather than assuming either is stable: the `summary` field of the
      `patterns/plan-revision-notification.md` entry in `agent-system/extensions/core/index-entries.json`
      (currently "Sentinel and re-read contract for detecting a plan revision landing concurrently
      with a live implement dispatch" — likely now understating the note, which gains a third,
      mechanized layer), and any row for this note in `agent-system/extensions/core/README.md`. A
      grep at the starting commit found no README row for this note; if that still holds, record "no
      README row exists" as the conclusion rather than adding one. *(completed: summary field rewritten
      to name the third mechanized layer and the decision record; a fresh grep confirmed no README row
      exists for this note, so "no README row exists" is the conclusion and README.md is unchanged.)*
- [x] Regenerate the coupled `line_count` in this same phase, since Rule R is commit-blocking
      (`INDEX_TRUTH_GATE_MODE` defaults to `hard`, so a mismatch is a FAIL, not an advisory):
      `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/core/context/patterns/plan-revision-notification.md`.
      The `--only` argument requires that full repo-root-relative form, not the bare
      `patterns/plan-revision-notification.md` entry path, which is refused with exit 2.
      *(completed: ran with the full repo-root-relative form; 0 changed, confirming the manually
      computed line_count of 190 was already exact)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-check-record-versioning.sh,test-check-task-references.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-gate3-parallel-equivalence.sh,test-gate3-strict-equivalence.sh,test-gate-cache-equivalence.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-plan-compliance-check.sh,test-lean-src-roots.sh,test-lint-agent-contracts-await-notification.sh,test-lint-agent-contracts-heartbeat.sh,test-lint-agent-contracts.sh,test-lint-dead-command-recommendations.sh,test-lint-extension-readme-table.sh,test-manifest-scripts-sync.sh,test-milestone-review-handoff.sh,test-orchestrate-batch-admit.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-triage-classify.sh,test-plan-file-scope-harvest.sh,test-record-version-patterns.sh,test-resume-scan-nonconformance.sh,test-roadmap-command-registration.sh,test-script-inventory.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-solver-offload-provider-seam.sh,test-validate-state.sh` — the selector's own single-invocation output over this phase's whole declared path set, run from the source store because these edits are not yet redeployed.

**Scope Hypothesis**: Three `git-commit-phase.sh` call sites are asserted across the two agent
files, and no README row is asserted to exist for the context note. Confirm both at implementation
time — re-grep `git-commit-phase.sh` across `agent-system/extensions/*/agents/` and re-grep
`plan-revision-notification` across `agent-system/**/README.md` — and if a fourth call site or a
README row turns up, extend this phase to cover it rather than deferring it.

**Files to modify**:

- `agent-system/extensions/core/agents/general-implementation-agent.md` - `--dispatch-seq` and the
  `7)` arm at both call sites, `--plan-path` at the per-objective site, and the tightened pre-write
  re-read grain in Stage 4
- `agent-system/extensions/lean/agents/lean-implementation-agent.md` - the same three changes at its
  single call site and its "Before Starting a Phase" re-read obligation
- `agent-system/extensions/core/context/patterns/plan-revision-notification.md` - the corrected
  in-place claim, the third guarantee layer, the decision record, and the superseded-seq
  distinction bullet
- `agent-system/extensions/core/index-entries.json` - the `summary` review conclusion for this
  note's registration, and the regenerated `line_count` for the same entry
- `agent-system/extensions/core/README.md` - review target only; expected to need no change (no row
  for this note was found at the starting commit), but declared because the review reaches a stated
  conclusion about it

**Verification**:

- The 34-suite list in the Tier Justification above passes with zero failures, run from the source
  store rather than via `verify-touched.sh`, for the same not-yet-redeployed reason as Phase 1. The
  list is wider than the files edited because `README.md` and `index-entries.json` are declared
  review targets in this phase and the selector maps them to the extension-registration and
  doc-lint equivalence suites; the justification names what covers the declared set, not only what
  covers the files expected to change.
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` reports no
  drift for the `patterns/plan-revision-notification.md` entry.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  passes. Both gates were measured green at the starting commit `1734b16a6`, so an absolute clean
  pass is the correct bar rather than a baseline-relative one. `TARGET` must be the repository root
  (the directory holding `.claude-extensions.json`), never the resolved `source_dir`, which has no
  `.claude/` subdirectory and would fail gate 0 before gate selection.
- The deployed-vs-source drift gate is NOT asserted clean at this phase and is deferred by name to
  Phase 3, which declares `__WHOLE_TREE__`.

---

### Phase 3: Redeploy and Close [COMPLETED]

**Goal**: The source-store changes from Phases 1 and 2 are live in the deployed tree, and the
mechanism is demonstrated end to end against a deployed dispatch rather than only in fixtures.

**Tasks**:

- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed `.claude/**` tree
      from the source store. This also auto-runs `generate-context-line-counts.sh --write`, which
      should report zero corrections if Phase 2 discharged its own regeneration correctly — a
      non-zero count here means Phase 2 left drift and should be noted. *(completed: deploy-headless.sh
      ran to RESULT=landed_verify_clean, 43 checks 0 failures; the line-count regen reported zero
      corrections, confirming Phase 2's own manual regen was already exact.)*
- [x] Confirm the deployed `.claude/scripts/git-commit-phase.sh` carries the new `--dispatch-seq`
      argument and the Plan Linkage Self-Check, and that the deployed copies of both agent files
      carry the `7)` arm. A grep of the deployed tree, not an assumption from the deploy's exit
      status. *(completed: `diff -q` confirmed byte-identical deployed copies of git-commit-phase.sh,
      test-git-commit-phase.sh, both agent files, and plan-revision-notification.md against their
      source-store originals.)*
- [x] Demonstrate the mechanism end to end against the deployed tree in a throwaway fixture task
      directory: write a `.dispatch/<seq>.md` carrying a `dispatch_start_ts`, write a
      `.plan-revised.json` whose `revised_at` exceeds it, invoke the deployed
      `git-commit-phase.sh --dispatch-seq <seq>`, and observe exit 7, the warning text, the
      `issues.jsonl` row, and the commit present in `git log`. This is the "demonstrated rather than
      asserted" half of the task's DONE WHEN and is distinct from Phase 1's in-suite fixtures, which
      exercise the source-store copy. *(completed: a disjoint scratch git repo running the deployed
      .claude/scripts/git-commit-phase.sh observed exit 7, the "plan linkage" warning naming the
      sentinel's fields, a "stale plan" issues.jsonl row, and HEAD advancing 1->2 with the commit
      present in git log.)*
- [x] Record the issue log for this round and confirm the Phase 2 registration-description review
      reached stated conclusions for both descriptions. *(completed: both conclusions stand -- the
      summary field was rewritten and README.md confirmed to need no row.)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/**` tree, so this
  phase claims the whole tree rather than any enumerable path list
- `specs/814_revision_cannot_rebrief_live_dispatch/issues.jsonl` - the round's issue log entries

**Verification**:

- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check —
  `bash .claude/scripts/verify-touched.sh` over the paths Phases 1 and 2 touched, which is
  meaningful here for the first time because the redeploy has landed and the deployed mirror it
  resolves against now holds the change — plus an explicit deferral of the complete gate set to the
  orchestration close at the once-per-invocation batch gate stage. This phase does not run an
  independent full battery.
- The deployed-vs-source drift gate deferred by name from Phases 1 and 2 is discharged here, after
  the redeploy, and must be clean.
- A standalone, non-orchestrated run of this phase instead runs
  `bash .claude/scripts/verify-deploy.sh` directly, with no deferral available.

---

## Reasoned Exclusions

- **The aux-row path's unspecified `artifact_number`.** `orchestrate-build-aux-dispatch.sh`'s
  `plan-revision` prompt supplies no artifact number, so whether an aux-dispatched revision writes a
  new plan path or overwrites the existing one is agent-derived rather than mechanical. This is a
  genuine, separate defect in the revision path's own numbering contract. It is excluded because the
  mechanism this plan builds is deliberately insensitive to it — keying on the sentinel's freshness
  rather than on a path change means the check works identically under either numbering outcome —
  and fixing it would mean changing the reviser's dispatch contract, a different surface from the
  one this task is about.
- **Mutual exclusion between a `plan-revision` aux row and a same-task `implement` row.** Excluded
  by Decision 1, on the stated rationale rather than by omission.
- **Retraction or annotation of a stale commit already in history.** Excluded by Decision 3, on the
  stated mechanical grounds rather than as a deferral.

## Testing & Validation

- [x] Every fixture enumerated in Phase 1 passes, including the fail-open cases and the
  commit-is-in-history assertion *(completed: Cases 50-56, 135/135 passing)*
- [x] The end-to-end deployed-tree demonstration in Phase 3 shows exit 7, the warning, the
  `issues.jsonl` row, and the landed commit *(completed)*
- [x] Both named selector suite lists pass with zero failures from the source store *(completed:
  Phase 1's 10-suite list 10/10; Phase 2's 34-suite list 32/34, with the 2 non-failures accounted
  for -- test-gate-cache-equivalence.sh is the suite's own pre-existing EXPECTED baseline entry,
  and test-manifest-scripts-sync.sh's failure is a different, concurrently-dispatched task's
  pre-existing untracked files, unrelated to any file this task touched -- see issues.jsonl)*
- [x] `generate-context-line-counts.sh --check` reports no drift *(completed: 618/618 exact)*
- [x] Doc-lint and task-reference lint (`--only-gate 3,4`) pass against the repository root
  *(completed: both gates clean after the Phase 3 redeploy)*
- [x] No file landing under `agent-system/**` contains a task-number reference or
  record-versioning language *(completed: check-record-versioning.sh reports 0 BLOCKING findings
  in every file this task touched; the few ADVISORY findings present are all pre-existing lines
  this task did not write)*

## Artifacts & Outputs

- A `--dispatch-seq`-aware `git-commit-phase.sh` with a Plan Linkage Self-Check and exit status 7
- Fixture coverage for the fire, no-fire, fail-open, and commit-lands cases
- Three wired call sites across two agent definitions, with a tightened per-sub-step reader grain
- `plan-revision-notification.md` carrying the decision record, the corrected revision description,
  the third guarantee layer, and the superseded-seq distinction
- A regenerated `line_count` and a stated registration-description review conclusion
- A redeployed `.claude/**` tree

## Rollback/Contingency

Each phase lands as its own commit against source-store paths only, so reverting a phase is an
ordinary revert of its commit followed by a redeploy. No migration, no state-schema change, and no
data is rewritten. The riskiest single change is exit status 7: if a call site turns out to treat an
unhandled status as fatal, the contingency is to leave the producer in place and have the affected
`case` arm treat 7 as benign, since the check's whole posture is non-blocking and the commit has
already landed by the time the status is returned. If the deployed-tree demonstration in Phase 3
fails while Phase 1's fixtures pass, the fault is in deployment rather than in the check, and the
remedy is a re-run of `deploy-headless.sh` before any change to the script itself.
