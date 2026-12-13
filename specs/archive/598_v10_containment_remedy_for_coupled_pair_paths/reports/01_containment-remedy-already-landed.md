# Research Report: Task #598

**Task**: 598 - Provide a sanctioned in-dispatch remedy for a mechanically coupled pair path
dropped by git-commit-scoped.sh's V10 containment guard
**Started**: 2026-12-09T11:23Z
**Completed**: 2026-12-09T12:05Z
**Effort**: medium (as declared)
**Dependencies**: 548 (completed), 553 (completed), 597 (completed, archived) — missing edge onto
740 (completed, archived) identified below
**Sources/Inputs**: codebase (agent-system source store), specs/state.json, specs/archive/,
`git log` on the source store
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The task description's central premise — "there is no sanctioned in-dispatch remedy for a
  mechanically coupled pair file" and "`update-task-status.sh`'s `--file-scope-add` is RESTRICTED
  to `operation=postflight` ... i.e. it fires AFTER the phase's commits" — is **stale and now
  false**. A sanctioned, documented, tested, mid-dispatch remedy already exists and has existed
  since 2026-11-30 (task 740, `file_scope_widening_without_status_transition`, completed,
  archived), 20 days after this task's description was written (2026-11-10).
- The remedy is exactly task 598's own candidate shape (b): `update-task-status.sh preflight <N>
  implement <session_id> --file-scope-add='["<path>"]'` is a no-status-transition,
  additive-only, mid-dispatch `file_scope` widening call (narrower than the full
  `--file-scope-add` surface — gated to `operation=preflight` + `target_status=implement` only),
  paired with `emit_file_scope_notice()`'s own stderr announcement, followed by a
  `--task`-bearing scoped follow-up commit through `git-commit-scoped.sh` (or, for a source-store
  path, `commit-source-store-path.sh`). It is documented verbatim as the "Mechanical
  follow-up-commit trigger" in `agents/general-implementation-agent.md` (two sites: lines
  486-524 and 1097-1115) and in `context/standards/git-staging-scope.md` (lines 666-699,
  "the one sanctioned route").
- The same mechanism's producer half — `git-commit-phase.sh`'s `propose_file_scope_addition()` /
  `already_proposed()` — deposits every containment-dropped path into the task's own
  `.return-meta.json` `proposed_file_scope` array at drop time (not postflight), and is covered
  by 12 dedicated fixtures in `test-git-commit-phase.sh` (Cases 18-29: deposit, idempotence,
  fail-open, deployed-tree refusal, source-store exclusion, repeat-drop annotation).
- Task 598's own declared `file_scope` (`git-commit-scoped.sh`, `update-task-status.sh`,
  `git-staging-scope.md`, `test-git-commit-scoped.sh`) needs **no code change**: the two files that
  did change for this mechanism (`update-task-status.sh`, `git-staging-scope.md`) already carry
  it; the two that correctly did NOT change (`git-commit-scoped.sh`'s own V10, and its test suite)
  are unchanged **by design** — task 740's own mechanism deliberately leaves `git-commit-scoped.sh`
  "un-patched" (its own words), and task 548's "Reasoned Exclusions" section already ruled out
  adding a case to `test-git-commit-scoped.sh` for the identical reason (its existing Z1-Z19
  series already pins the unchanged drop-and-warn posture).
- Recommended disposition: a light plan that (1) adds the missing dependency edge 598 -> 740, and
  (2) authors a disposition record under `specs/598_.../records/` naming task 740 (mechanism),
  548 (confirms the mechanism is sufficient, rejects the bypass-flag alternative on the same
  reasoning this task would have reached independently), 597 (the complementary plan-time
  prevention layer), and 553 (ruled out as not this record's subject, status corrected to
  completed) — no further code change is required.

## Context & Scope

This research round checked the task description's own factual premise against live code,
because the premise is exactly the kind of checkable assertion `research-route-rubric.md`
Signal 1 flags: "a validator already checks a condition X" (here, inverted: "no mechanism exists
to do X"). The dispatch's own "Recorded Starting Position" section flagged the description as
28 days old at run start and un-reverified; this round re-derives it.

Scope: (1) re-verify the V10 containment guard's current shape in `git-commit-scoped.sh` and
`git-commit-phase.sh`; (2) re-verify `update-task-status.sh`'s `--file-scope-add` flag
restriction; (3) resolve the three declared dependencies' (548, 553, 597) actual current status
and content, since the task description names them as a stale-at-migration-time "LIVE,
not_started" pair (548, 553) that this round finds are now both **completed**; (4) search for any
task that may have independently closed the gap between 2026-11-10 (description authored) and
2026-12-09 (this research round).

Out of scope, per the dispatch's own binding instruction: this repository's own gates
(`.githooks/pre-commit`, `check-module-invariants.sh`, `nolint-attribute-allowlist.txt`,
`typst-sync-check.sh`) are correct as-is and not examined for defects — they appear in the task
description only as an illustrative concrete instance from a different (BimodalLogic) repository.

## Findings

### Codebase Patterns

- **`git-commit-scoped.sh`'s V10 (Site 3)** is unchanged and still drop-and-warns a path outside
  the task's currently-declared `file_scope`, re-reading `specs/state.json` fresh on every
  invocation with no override once `--task` is passed. This part of the task description is
  still accurate. `git-commit-scoped.sh` indeed has no `--allow-out-of-scope` flag — that flag
  belongs only to `git-snapshot.sh`, as the description states.
- **`git-commit-phase.sh`'s Containment Self-Check (Site 2)** (created 2026-10-09, task 375;
  `propose_file_scope_addition()` added in the same lineage) runs a pre-filter *before* calling
  `git-commit-scoped.sh`: an uncontained `files_touched` entry is dropped, warned, recorded via
  `issue-record.sh --class "scope excursion"`, and deposited into `.return-meta.json`'s
  `proposed_file_scope` array (skip-if-absent, never create; refuses a `.claude/**` or
  out-of-repository path defensively). A path already present in `proposed_file_scope` from an
  earlier phase in the *same* dispatch draws an annotated repeat-drop warning via
  `already_proposed()` rather than reading as a fresh incident
  (`agent-system/extensions/core/scripts/git-commit-phase.sh:129-149, 385-459, 790-840`).
- **`update-task-status.sh`'s `--file-scope-add` flag — the premise refuted.** Line 519 of the
  live script reads: `"--file-scope-add is only valid with (operation=postflight and
  target_status in {research, plan, implement}) or (operation=preflight and
  target_status=implement)"`. The `preflight`+`implement` branch is a **no-status-transition**
  call: on a task already at `implementing` it resolves to the script's own status-no-op branch
  and performs *only* the `file_scope` union-merge (confirmed at
  `agent-system/extensions/core/scripts/update-task-status.sh:1115-1128` and the PHASE 1 widening
  logic the same header references). This directly contradicts the task description's claim that
  `--file-scope-add` "is RESTRICTED to `operation=postflight` ... i.e. it fires AFTER the phase's
  commits." The restriction is real for the *postflight* half of the allow-list, but a second,
  narrower, *preflight*-gated branch exists specifically to fire **before** a phase's commit, and
  is the entire reason this task's structural objection no longer holds.
- **`emit_file_scope_notice()`** — exactly task 598's own candidate shape (b) ("its own stderr
  announcement in the shape of `emit_file_scope_notice()`") already exists verbatim
  (`update-task-status.sh:1377`, called at both the postflight merge site and the preflight
  no-op-merge site), emitting `"[file-scope] Task ${num}: file_scope widened by ${delta_len} new
  path(s) via --file-scope-add: ${delta_json} -- proceeding."` on every delta-widening merge.
- **The documented end-to-end procedure** ("Mechanical follow-up-commit trigger") in
  `agents/general-implementation-agent.md` (lines 486-524, repeated for the per-phase site at
  1097-1115) is the two-step remedy: (1) widen via the preflight no-status-transition call; (2)
  immediately issue a scoped follow-up commit of that one path via `git-commit-scoped.sh`
  directly (or `commit-source-store-path.sh` for a source-store path) — "never a widened
  pathspec, never a directory or glob `git add`, and never a second `git-commit-phase.sh` call for
  the same path." `context/standards/git-staging-scope.md` (lines 666-699) states this is "the
  one sanctioned route" and explains *why* a bare follow-up commit alone fails: `git-commit-scoped.sh`'s
  own V10 still vetoes the still-unwidened scope, so step 1 must land first.
- **Test coverage already exists** for the deposit/recovery machinery, in
  `test-git-commit-phase.sh` (not task 598's declared `test-git-commit-scoped.sh` — see
  Recommendations): Cases 18/19 (deposit), 20 (idempotence of repeated drops), 21 (fixed-scope
  carve-out never proposed), 22 (fail-open on missing/malformed `file_scope`), 23 (deposit
  fail-open on missing/malformed `.return-meta.json`), 25 (deployed-tree path never proposed), 26
  (claude-only scope strips to empty at both sites), 27 (annotated repeat-drop warning), 28
  (planted deployed-tree entry excluded from the annotation), 29 (source-store path recorded
  under a distinct "source store excursion" class, never proposed). `test-update-task-status.sh`
  separately pins Case 19 (the preflight status-no-op widening branch) and Case 20 (the
  postflight lead-call gate that makes the mid-dispatch call the sanctioned route rather than a
  direct finalizing call).
- **Timeline**: the task description was authored 2026-11-10 (`## Recorded Starting Position`).
  `git log` on the source store shows the preflight widening branch landed 2026-11-30 (commit
  `219b60b94`, "task 740 phase 1: Scope-Widening Invocation (preflight:implement
  --file-scope-add)"), 20 days later — independently of this task, which was still in
  `[NOT STARTED]`/`[RESEARCHING]` the whole time. Task 598's declared dependencies (548, 553, 597)
  do **not** include 740; the dependency edge is missing, not merely undeclared-but-irrelevant,
  since 740 is the task that actually closed the gap 598 asks to close.
- **548's own Decision 1 already independently reaches the same conclusion for a sibling trigger.**
  Task 548 (`plan_contingency_file_scope_and_containment_drop`, completed) explicitly rejects a
  new `--allow-out-of-scope`-style bypass flag because "the question this record posed ('is a
  warning a sufficient terminus for a V10 drop?') is already answered in production by a
  different site's mechanism" — citing `git-commit-phase.sh`'s `propose_file_scope_addition()`
  deposit-and-recover loop, i.e. task 740's mechanism. 548's trigger (a plan's Scope Hypothesis
  naming an unharvested contingency path) differs from 598's trigger (a mechanically-required
  pairing no plan phase ever named at all), but the remedy mechanism is agnostic to *why* a path
  was never in `file_scope` — it recovers any dropped path uniformly. 548's ruling therefore
  settles 598's identical underlying design question (is drop-and-warn-plus-recovery sufficient,
  or is a new mechanism-level bypass needed?) by the same reasoning, for a different root cause.
- **597 (`coupled_generated_surfaces_in_plan_authoring`, completed, archived) is the
  complementary prevention layer**, not a duplicate of 740's recovery layer: it adds a
  plan-authoring-time declaration obligation (`plan-format.md`, a `coupled_generated_surfaces`
  schema in `repo-level-declarations.md`, an advisory fail-open completeness check in
  `validate-artifact.sh`) so a *known* coupled pair gets declared in a plan's own `Files to
  modify` block up front, and therefore gets harvested into `file_scope` *before* V10 ever has a
  chance to drop it. Together, 597 (prevent) and 740 (recover) form the full loop task 598's
  candidate shapes (a)/(b)/(c) each gesture at separately; neither alone would be as complete as
  the two together already are.
- **553 (`git_commit_scoped_gate_refusal_diagnostic`, completed, archived)** is confirmed, per
  the migration note's own ruling, NOT this record's subject (a message-only diagnostic fix for a
  *different* defect — misattributing a typst-sync pre-commit gate refusal to the V8 defect). The
  migration note's "(#845, ABANDONED)" status label was already corrected by the same note to
  "LIVE, not_started"; this round finds it has since progressed further, to completed. No action
  needed beyond this status note, which the migration text itself already anticipated needing no
  further action.
- **PRIOR RECORDS directive discharged.** The migration note required deciding explicitly,
  not silently resurrecting, whether #839 (now 548)'s design question was left unsettled. It was
  not abandoned — it was answered, on 2026-12-09, by a decision that itself rests on task 740's
  2026-11-30 mechanism. 598's design question is the same question, decided the same way.

### External Resources

None consulted — this is a closed-corpus question entirely answered by the agent-system's own
source store and its own git history.

### Generated/Derived Companion Surfaces

None identified. This task's anticipated edits (a disposition record under `specs/598_.../`, and
a `--depends-on-add` state.json edge) touch no generated/derived surface — `.claude-extensions.json`'s
`coupled_generated_surfaces` key (the mechanism task 597 built) is not declared in this
repository's own `.claude-extensions.json` at all, which is itself consistent with 597's summary
("this repository's own behavior is unaffected — it declares nothing").

## Recommendations

- **Do not design a new remedy.** The remedy task 598 asks for already exists, is documented in
  two standards files and an agent contract, and is covered by 12+ dedicated test cases. Any new
  mechanism-level change would duplicate or contradict an already-landed, already-tested design
  that task 740 built and task 548 has already confirmed sufficient.
- **Add the missing dependency edge 598 -> 740** via
  `update-task-status.sh --depends-on-add`, for provenance correctness — 740 is the task that
  actually discharges 598's structural objection, and it is presently absent from 598's
  `dependencies` array (`[548, 553, 597]`).
- **Author a disposition record**, not a code change, under
  `specs/598_v10_containment_remedy_for_coupled_pair_paths/records/`, following the precedent
  this task's own dispatch context names ("Disposition-record pattern for an already-complete
  tracking task": terminus COMPLETED, not ABANDONED, when a task's described goal was achieved by
  independently-numbered records outside its own lifecycle, provided a real deliverable — here,
  the disposition record itself — ships under the tracking task's own number). The record should
  name: task 740 (the mechanism), task 548 (confirms sufficiency, rejects the bypass-flag
  alternative), task 597 (the complementary prevention layer), and task 553 (ruled out, status
  corrected).
- **No edit to any of this task's four declared `file_scope` files is needed.** `update-task-status.sh`
  and `git-staging-scope.md` already carry the mechanism; `git-commit-scoped.sh` and
  `test-git-commit-scoped.sh` correctly remain unchanged, for the same reason task 548's own
  "Reasoned Exclusions" section already gives for not touching `test-git-commit-scoped.sh`: the
  mechanism deliberately keeps `git-commit-scoped.sh`'s own V10 "un-patched," and that suite's
  existing Z1-Z19 series already pins the unchanged drop-and-warn posture a new case would only
  duplicate.
- A short, single-wave plan (no phase ordering beyond "write the record, then add the edge, then
  verify the state.json write") is sufficient — this is the `light_plan` case, not `phased_plan`:
  two small, unordered deliverables (one dependency edge, one new record file), neither gating the
  other, with no build/test step since no source code changes.

## Decisions

- **The task's core design question is answered, not open.** Between candidate shapes (a)
  (repo-declared pairing manifest baked into `git-commit-scoped.sh`), (b) (narrow pre-commit
  in-dispatch widening with its own notice function), and (c) (discharge entirely at
  plan-authoring time), the codebase has already landed (c) for *known* pairings (task 597) and a
  general-purpose version of (b) for *any* dropped path regardless of cause (task 740), rather
  than (a). (a) was never built and this round found no indication it is still being considered —
  548's Decision 2 independently rejects a closely related widening (a lint-ledger-class literal
  baked into the containment predicate) on grounds that generalize to (a): a bespoke manifest
  literal would duplicate machinery two existing, narrower-purpose widening mechanisms
  (`engine_written_state_paths`, `derived_artifact_probes`) already decline to absorb for
  articulable reasons.
- **598 is not absorbed into 548.** The migration note raised this as the first open question.
  This round resolves it: 548 and 598 share the same V10 mechanism and reach the same conclusion
  about it, but from genuinely different triggers (an unharvested Scope Hypothesis contingency
  path vs. a mechanically-required pairing no plan phase ever named). 548 is already completed
  under its own scope; 598 does not need to be folded into it retroactively — it instead needs
  only to record that the question it independently arrives at was already settled.

## Risks & Mitigations

- **Risk**: a future task re-reads 598's stale description without re-deriving it against live
  code, and re-proposes a bypass flag or a new widening mechanism already rejected twice (548's
  Decision 1, this report). **Mitigation**: this report's `claim_invalidations` entry (see
  `.return-meta.json`) names the grep-able claim text so a future sweep can find and flag any
  other task description asserting the same stale premise; the disposition record recommended
  above gives a durable, citable terminus.
- **Risk**: the disposition record, if written loosely, could read as though task 598 "built"
  the remedy, miscrediting task 740. **Mitigation**: the implementing/planning phase should cite
  740, 548, and 597 by their own artifacts (summaries, decisions) rather than restate their
  content, per `no-record-versioning-in-deliverables.md`'s durable-anchor citation convention.

## Context Extension Recommendations

- **Topic**: cross-referencing a task's own dependency edges against the mechanism it depends on.
- **Gap**: nothing in the current tooling flags a task whose description asserts "no mechanism
  exists for X" when a *different*, un-depended-upon task has since built exactly that mechanism.
  The `claim_invalidations` sweep (`sweep-invalidated-claims.sh`) is the closest existing
  infrastructure, but per its own documented scope it is advisory-only and not yet wired into
  any call site (`orchestrate-cycle-postflight.sh` integration is a deferred follow-up, per
  `return-metadata-file.md`'s own field spec).
- **Recommendation**: no new context file — this is better served by eventually wiring the
  already-specified `claim_invalidations` consumer, which is already a recorded, deliberately
  deferred follow-up elsewhere; duplicating that recommendation here would not add information.

## Appendix

- Search queries / commands used:
  - `jq`/`python3 -c` reads of `specs/state.json` for tasks 548, 553, 597, 598, 740
  - `grep -n "propose_file_scope_addition\|proposed_file_scope"` over `git-commit-phase.sh`,
    `git-commit-scoped.sh`
  - `grep -n "file-scope-add\|file_scope_add"` over `update-task-status.sh`
  - `grep -n "Mechanical follow-up-commit trigger" -A 60` over `general-implementation-agent.md`
  - `git log --oneline --follow -- extensions/core/scripts/git-commit-phase.sh`
  - `git log -p --follow -S "preflight and target_status=implement" -- extensions/core/scripts/update-task-status.sh`
  - Read of `agent-system/extensions/core/context/standards/git-staging-scope.md` lines 590-740
  - Read of the two completed dependency summaries (548, 597) and the archived task 740 summary
- References:
  - `agent-system/extensions/core/scripts/git-commit-phase.sh`
  - `agent-system/extensions/core/scripts/git-commit-scoped.sh`
  - `agent-system/extensions/core/scripts/update-task-status.sh`
  - `agent-system/extensions/core/context/standards/git-staging-scope.md`
  - `agent-system/extensions/core/agents/general-implementation-agent.md`
  - `specs/548_plan_contingency_file_scope_and_containment_drop/summaries/01_scope-hypothesis-contingency-path-obligation-summary.md`
  - `specs/archive/597_coupled_generated_surfaces_in_plan_authoring/summaries/01_coupled-generated-surfaces-plan-authoring-summary.md`
  - `specs/archive/740_file_scope_widening_without_status_transition/summaries/01_file-scope-widening-without-status-summary.md`
