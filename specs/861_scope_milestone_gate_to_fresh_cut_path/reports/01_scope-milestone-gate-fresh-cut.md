# Research Report: Task #861

**Task**: 861 - Scope milestone gate to fresh-cut path
**Started**: 2026-12-16T08:00:00Z
**Completed**: 2026-12-16T08:09:00Z
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/git/commands/slice.md`
- Codebase: `agent-system/extensions/git/scripts/slice-series.sh`
- Codebase: `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`
- Codebase: `agent-system/extensions/git/scripts/tests/test-slice-series.sh`
- Codebase: `agent-system/extensions/git/scripts/tests/test-slice-greenness.sh`
**Artifacts**: `specs/861_scope_milestone_gate_to_fresh_cut_path/reports/01_scope-milestone-gate-fresh-cut.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The defect is exactly as described: STEP 1's goal-grain and milestone-grain maturity checks in
  `commands/slice.md` both **unconditionally STOP** on `refuse`, before STEP 2 (where the
  in-flight-series "continue" detection lives) is ever reached. The STOP text is explicit —
  "Still **STOP** — no partial proposal, no continuation to STEP 2." — on both branches.
- `scripts/slice-series.sh status` (the command STEP 6 drives) is a pure report with no maturity
  dependency; it never calls `milestone_maturity_evaluate`/`goal_maturity_evaluate`. The gate's
  only live caller is the markdown prose in STEP 1 — there is no shell entry point to fix.
- Two implementation shapes satisfy the SCOPE's "pick one, do not implement both" instruction.
  **Recommended: scope the gate to STEP 2's "Otherwise" branch** (defer the STOP, not the
  computation) — it changes the fewest lines, preserves STEP 1's existing check order verbatim
  (as SCOPE item 2 requires), and avoids duplicating STEP 2's own in-flight-series detection
  logic a second time inside STEP 1. The alternative (moving in-flight-series detection ahead of
  the gate) is mechanically harder to do safely without duplicating that detection and still
  needs the same deferred-STOP machinery to avoid under-gating a fresh target chosen alongside an
  existing series. Full comparison in Findings and Recommendations below.
- `scripts/tests/test-slice-series.sh` already carries an established, directly-reusable
  precedent for testing `commands/slice.md` — a markdown/prose file with "no drivable control
  flow" (the suite's own words, in `test-slice-greenness.sh`) — via **static** line-order and
  text-presence assertions (see the STEP 2.5 insertion-point block, lines 2218-2351). The new
  ordering property this task introduces should be tested the same way; no new test
  infrastructure is needed.
- Every protection SCOPE item 4 requires preserved (non-ancestor target, missing/unresolvable
  remote, the `pushed`/`open`/`merged` locked-paths rule) lives in STEP 6/STEP 7/the
  `slice-series.sh` D9 logic, entirely downstream of and independent from STEP 1's milestone/goal
  gate — none of it needs to change.

## Context & Scope

This research phase investigates how to re-scope `commands/slice.md`'s STEP 1 milestone/goal
maturity gate so it blocks only the fresh-cut path (STEP 2.5 → STEP 3 → STEP 4 → STEP 5), never
the continue path for an already-cut series (STEP 6), per the task description's six-point SCOPE
and its DONE WHEN criteria. The declared edit targets are source-store paths under
`agent-system/extensions/git/`:
`commands/slice.md` and `scripts/tests/test-slice-series.sh` (or a sibling test file) — resolved
via `.claude-extensions.json`'s `.extensions.git.source_dir`
(`/home/benjamin/.config/nvim/agent-system/extensions/git`), never the deployed `.claude/**`
mirror. No redeploy was run in this research phase (per the dispatching lead's explicit
instruction); `verify-deploy.sh` passing after a redeploy is a DONE WHEN criterion for the
implementation phase, not this one.

Out of scope for this research (and, per the task description, out of scope for the eventual
implementation): the shared `milestone-maturity-lib.sh` functions themselves
(`milestone_maturity_evaluate`, `goal_maturity_evaluate`, their member-report/clause outputs) —
these live in `agent-system/extensions/core/`, are unchanged, and are not part of this task's
declared edit territory. Nothing about *what* counts as mature changes; only *which control-flow
branch the verdict is allowed to STOP* changes.

## Findings

### Codebase Patterns

**STEP 1's current structure** (`commands/slice.md`, lines 76-226):
1. Integration-branch admission (declared `integration_branch` vs. current branch): STOP on
   mismatch, fail-open advisory when undeclared. Unaffected by this task.
2. Goal-grain branch, checked first: scans the invocation's free-text description for a token
   matching `primary_goals[].id` but not `roadmap_milestones[].id`. If found, runs
   `goal_maturity_evaluate`; on `refuse`, prints `$GOAL_MATURITY_MESSAGE` + a route line selected
   by `$GOAL_MATURITY_CLAUSE`, then **"Still STOP — no partial proposal, no continuation to STEP
   2."** (line 160). On `ready`, records `slice_grain="goal"` / `slice_target_id="$goal_token"`
   and falls through into the shared work-ref/remote resolution block.
3. Milestone-grain branch (when no goal token matched): resolves `candidate` via
   `milestone_maturity_candidate` (`head -1` of non-closed `roadmap_milestones`, matching the
   task description's own quoted evidence). No candidate → STOP. Otherwise runs
   `milestone_maturity_evaluate`; on `refuse`, prints `$MILESTONE_MATURITY_MESSAGE` + the
   per-member report from `milestone_maturity_member_report` + a route line selected by
   `$MILESTONE_MATURITY_CLAUSE`, then the identical **"Still STOP — no partial proposal, no
   continuation to STEP 2."** (line 189). On `ready`, records `slice_target_id="$candidate"` and
   falls through into the same shared block.
4. Shared work-ref/remote resolution (lines 194-224): computes `work_ref`, `work_sha`, resolves
   the remote (configured / sole / ask-via-`AskUserQuestion` / "no remote" STOP), attempts a
   fetch, prints the `work ref` / `remote` / `fetched` / `tree` / `plan dir` block. **This block
   is only reached today when the goal/milestone verdict was `ready`** — a `refuse` STOPs before
   it, which is precisely the defect: the operator never even sees the resolution block (let
   alone a `continue <series_id>` option) once the gate refuses.
5. `**IMMEDIATELY CONTINUE** to STEP 2.` (line 226).

**STEP 2** (lines 230-291) builds the candidate set from four sources, the first of which is "An
in-flight series for this work ref" (item 1, lines 235-241): a live scan of
`specs/.orchestration/slices/*.json` for a document whose `.work_ref.name` matches `work_ref` and
that is not fully `merged`/closed, shown first as `continue <series_id>: <n> of <m> merged`.
Choosing it is the **only** way to reach STEP 6 directly from STEP 2 (`**If "continue ..." was
chosen**: **IMMEDIATELY CONTINUE** to STEP 6.`, line 290). Every other choice (`**Otherwise**:`,
line 291) records the target and continues to STEP 2.5 — the fresh-cut path.

**STEP 6 (the continue step)** (lines 989+) is reached "either from STEP 2's `continue` choice or
because exactly one in-flight series exists and resolution found it unambiguous" — confirming the
task description's claim that the continue step "operates on already-built refs using the series
document's own recorded target" and needs no milestone candidate. Its own report call,
`scripts/slice-series.sh status`, is a pure read with an explicit doc comment: "never writes to
the document, never refuses on a condition `build`/`check` would refuse on ... since the whole
point of `status` is to inform the caller about current reality ... without blocking on it. No
push, no merge, ever performed here." (`slice-series.sh` lines 1183-1188). `status` and the
`defer`/`abandon` subcommands it can lead to have no dependency on milestone/goal maturity at all.

**Protections that must survive unchanged** (SCOPE item 4), confirmed independent of the gate:
- **Non-ancestor target**: STEP 6's own "A stale target" bullet (line 1169) — "if the target is
  no longer an ancestor of the work ref, print one line naming the merge-up needed and nothing
  else." Independent of STEP 1's gate; already correctly scoped to the continue path.
- **Missing/unresolvable remote**: the "no remote at all" STOP (line 209-210) lives inside the
  *shared* work-ref/remote resolution block that both paths pass through — it stays a universal
  STOP for both continue and fresh-cut, which is correct and already satisfies SCOPE item 4; no
  change needed there.
- **Locked-paths rule for a pushed/open/merged slice**: `slice-series.sh`'s D9 logic
  (`locked_slice_paths`, exit 29) and the `abandon_open_request` refusal (exit 33) — both are
  content/document-level refusals inside `slice-series.sh`'s `check`/`build`/`abandon`
  subcommands, entirely unrelated to the milestone/goal admission gate in `commands/slice.md`.

**`slice-series.sh` does not implement the gate.** A grep for `milestone_maturity`/`goal_maturity`
inside `slice-series.sh` surfaces only commented "un-headed twin" helper duplications used for
unrelated internal bookkeeping (milestone-grain proposal construction for STEP 4, not the STEP 1
admission gate) — confirmed by reading the surrounding doc comments at those line numbers. The
admission gate exists solely as prose + inline bash fences inside `commands/slice.md`'s STEP 1;
there is no separate script to patch.

### External Resources

Not applicable — this is a pure in-repo command/prose and shell-fixture defect with no external
dependency or library involved.

### Generated/Derived Companion Surfaces

None identified. `commands/slice.md` is hand-authored prose (not generated from another source),
and `scripts/tests/test-slice-series.sh` is a hand-authored fixture suite, not a generated
artifact. `.claude-extensions.json`'s `coupled_generated_surfaces` declares no entry matching
`agent-system/extensions/git/**`. The only "regeneration" this task touches is the deploy step
(`deploy-headless.sh` mirroring the source store into `.claude/**`), which is deploy-boundary
mechanics already covered by `rules/source-store-deploy-boundary.md`, not a generated-surface
coupling.

## Decisions

- **No change to `milestone-maturity-lib.sh`/`goal_maturity_evaluate`/
  `milestone_maturity_evaluate`**: confirmed these functions, their clause/message exports, and
  `milestone_maturity_member_report` need no modification — the defect is purely about *when* the
  already-correct verdict is allowed to STOP, not about the verdict itself. This matches the task
  description's own framing ("a step-ordering defect, not a safety property") and keeps the edit
  entirely inside the declared git-extension territory.
- **`slice-series.sh` is not an edit target for this task.** Its `status`/`defer`/`abandon`
  subcommands already have zero dependency on milestone/goal maturity; nothing there needs to
  change to satisfy any DONE WHEN bullet.
- **Static assertion is the primary verifiable-test strategy**, not a new behavioral driver for
  `commands/slice.md`. This repository's own test suite already states, in
  `test-slice-greenness.sh`, that "commands/slice.md is markdown prose with no drivable control
  [flow]" for a materially identical gating question (`--local-greenness` opt-in), and
  `test-slice-series.sh`'s STEP 2.5 insertion-point block is a complete, directly-reusable
  precedent for asserting a heading/line-order property over this exact file via `grep -n` /
  `sed -n` line-number arithmetic and `common_test_pass`/`common_test_fail`.

## Recommendations

1. **Implementation shape: scope the gate to STEP 2's "Otherwise" branch (SCOPE item 1's second
   option).** Concretely:
   - Keep STEP 1's goal-grain and milestone-grain verdict computation (the `goal_maturity_evaluate`
     / `milestone_maturity_evaluate` calls, in the same order, at the same point) exactly as
     today, but stop them from STOPping: on `refuse`, print the existing headline message, (for
     milestone) the per-member report, and the route line — exactly as today, satisfying SCOPE
     item 5's visibility requirement and DONE WHEN's "existing message, per-member report, and
     route line all unchanged" — but record the verdict (e.g. `admission_verdict="refuse"` plus
     the already-rendered text) instead of stopping, and fall through into the shared
     work-ref/remote resolution block unconditionally (on `ready` too, unchanged). This is what
     satisfies SCOPE item 2: the integration-branch half, remote resolution, fetch attempt, and
     printed resolution block run identically regardless of the verdict.
   - STEP 2 runs exactly as today, including the in-flight-series "continue" detection.
   - **At STEP 2's `**If "continue ..." was chosen**` branch**: unaffected — proceeds straight to
     STEP 6 regardless of `admission_verdict`. The gate never binds this branch at all.
   - **At STEP 2's `**Otherwise**` branch**: insert the actual STOP here — if
     `admission_verdict == "refuse"`, STOP now (the message was already shown in STEP 1's output
     per SCOPE item 5; a plan may choose to also repeat it at this point for locality, but is not
     required to by any DONE WHEN bullet). If `ready`, continue to STEP 2.5 exactly as today.
   - Apply the identical transformation to the goal-grain branch (SCOPE item 3): one shared
     `admission_verdict`/message/route-line triple regardless of which grain produced it, checked
     once at the STEP 2 Otherwise branch.
   - Net effect: STEP 2's question is now always reached (even when the verdict is `refuse` and no
     in-flight series exists) — a mild UX change from today's "refuse before any candidate is
     shown," but one that is consistent with SCOPE item 5's "never suppress" spirit and does not
     violate any stated DONE WHEN bullet; every fresh-target choice still lands on the STOP.
   - This shape touches STEP 1 only by replacing two `STOP` actions with "record and fall
     through," and touches STEP 2 only by adding one conditional STOP inside the `**Otherwise**`
     branch — the minimal diff of the two options.

2. **Rejected-but-documented alternative: move in-flight-series detection ahead of the gate
   (SCOPE item 1's first option).** This would require either (a) duplicating STEP 2 item 1's
   live `specs/.orchestration/slices/*.json` scan earlier in STEP 1 (before `work_ref` is even
   computed today, so that computation would need to move too), or (b) still deferring the actual
   STOP exactly as in option 1 above whenever a fresh target is chosen instead of continuing —
   because an operator with an in-flight series can still choose a *different*, fresh target in
   the same STEP 2 question, and that choice must still be gated (SCOPE item 4, "no new bypass").
   Either sub-variant ends up needing the same deferred-STOP machinery as option 1, but pays an
   extra cost: duplicated series-detection logic (two places that must agree on what counts as
   "in-flight") or an early, STEP-1-local re-implementation of STEP 2's own candidate-detection
   rules. Recommend against this shape unless the plan phase identifies a concrete reason option
   1 cannot satisfy a DONE WHEN bullet.

3. **Tests**: extend `scripts/tests/test-slice-series.sh` with a new static-assertion block
   mirroring the existing STEP 2.5 insertion-point precedent (lines 2218-2351), asserting the
   ordering property rather than attempting to drive the prose behaviorally:
   - Locate the milestone-grain and goal-grain `refuse` STOP text. Assert it **no longer** reads
     "no continuation to STEP 2" verbatim at that point in STEP 1 (the literal phrase this task's
     own DONE WHEN criteria require removing from the unconditional path) — a regression here
     would mean the STOP text was edited but the control flow wasn't actually moved.
   - Assert the `**If "continue ...**` branch line (`STEP 2`'s continue arm) appears, in line
     order, *before* any new gate-STOP text that references the recorded admission verdict —
     pinning that the continue arm is textually unreachable from the new STOP, mirroring the STEP
     2.5 suite's existing "no `slice-series.sh check` invocation appears above STEP 2.5's
     heading" technique (grep + line-number comparison, not execution).
   - Assert the new STOP text *does* appear inside the `**Otherwise**` branch's bounded region
     (STEP 2's `**Otherwise**:` line through the STEP 2.5 heading), using the same
     `sed -n "${start},${end}p"` bounded-body extraction the STEP 2.5 block already demonstrates.
   - Add the same three assertions for the goal-grain branch (SCOPE item 3), reusing the same
     bounded-body helper variables.
   - A fourth, lower-value assertion: grep-count that the milestone per-member report call
     (`milestone_maturity_member_report`) and the route-line clause table are still present
     verbatim in STEP 1 (unchanged content, just unconditional execution) — a cheap regression
     guard against accidentally deleting the report instead of relocating its STOP.
   - No new script subject needs to be added to the suite's `common_test_declare_subject` list —
     `CMD` (already resolved at line 49-51) is the only subject these assertions read.

4. **Do not touch `milestone-maturity-lib.sh`, `goal_maturity_evaluate`/`milestone_maturity_evaluate`,
   or `slice-series.sh`.** Confirmed out of scope by the findings above; touching them would
   exceed the task's declared edit territory (`agent-system/extensions/git/`) for no benefit.

## Risks & Mitigations

- **Risk**: making STEP 2's question always reachable (even in the fully-blocked, no-series case)
  could read as a UX regression ("why was I asked if the answer is always refused?"). **Mitigation**:
  this is explicitly consistent with SCOPE item 5's "never suppress the refusal text" principle,
  and no DONE WHEN bullet requires an early STOP when no continue option exists; the plan phase
  can still choose to special-case "no in-flight series AND verdict is refuse" as an early STOP
  if it independently re-verifies that doing so does not require duplicating STEP 2's detection
  logic (i.e., only if a cheap, single-purpose presence check — not the full candidate-set build —
  can determine "no series exists" before STEP 2 runs). This is a plan-phase judgment call, not a
  research-phase blocker.
- **Risk**: forgetting to apply the same treatment to the goal-grain branch (SCOPE item 3) would
  leave an asymmetry where a goal-scoped invocation can still be wrongly blocked on a continue
  path. **Mitigation**: both branches converge into the same shared `admission_verdict`
  check-point design in Recommendation 1 above; the plan should write one shared variable/message
  mechanism consumed by both grains rather than two parallel STOP sites, which structurally
  prevents the asymmetry from recurring.
- **Risk**: a reviewer might expect a *behavioral* test (actually running a sandboxed `/slice`
  invocation end-to-end) to prove the continue path is reachable. **Mitigation**: this repository's
  own precedent (`test-slice-greenness.sh`'s explicit "markdown prose with no drivable control
  flow" note) already establishes that behavioral driving of `commands/slice.md`'s control flow is
  not attempted elsewhere in this suite; static assertions over heading/line order are the
  established and sufficient substitute, and the task description's own SCOPE item 6 explicitly
  sanctions "statically where the existing suite's style allows it."

## Context Extension Recommendations

None identified. The existing `context/standards/repo-level-declarations.md` (slice_plan_dir) and
the git extension's own command/test files already document everything this task needs; no gap in
`.claude/context/` documentation was found during this research pass.

## Appendix

### Search queries / commands used
- `grep -n "^## STEP\|^### STEP" commands/slice.md` — step heading map.
- `grep -n "milestone_maturity_evaluate\|milestone_maturity_candidate\|goal_maturity_evaluate" **/*.sh` — located every live caller (confirmed `slice-series.sh`'s hits are unrelated internal helper duplications, not the admission gate).
- `grep -n "slice\.md\|STEP 1\|STEP 2\|batch_admission\|milestone_maturity\|goal_maturity" test-slice-series.sh test-slice-greenness.sh` — located the existing static-assertion precedent and the "no drivable control flow" note.
- Direct reads of `commands/slice.md` lines 1-300 and 989-1140 (STEP 1/2/2.5/6), and
  `scripts/tests/test-slice-series.sh` lines 1-70 and 2218-2352 (subject resolution + STEP 2.5
  static-assertion block).

### References
- `agent-system/extensions/git/commands/slice.md`
- `agent-system/extensions/git/scripts/slice-series.sh`
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh`
- `agent-system/extensions/git/scripts/tests/test-slice-greenness.sh`
- `.claude-extensions.json` (`.extensions.git.source_dir`)
