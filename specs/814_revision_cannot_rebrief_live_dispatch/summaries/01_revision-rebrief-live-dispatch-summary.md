# Implementation Summary: Task #814

- **Task**: 814 - Revision cannot re-brief a live dispatch
- **Status**: [COMPLETED]
- **Started**: 2026-12-13T20:40:00Z
- **Completed**: 2026-12-13T21:14:00Z
- **Effort**: ~45 minutes
- **Dependencies**: None
- **Artifacts**: plans/01_revision-rebrief-live-dispatch.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Closed the mid-phase blind spot where a plan revision landing against a live `implement`
dispatch had no effective, mechanized remedy. Added a commit-time "Plan Linkage Self-Check" to
`git-commit-phase.sh`, wired it into the three real implement commit call sites (two in
`general-implementation-agent.md`; the third asserted call site in
`lean-implementation-agent.md` turned out not to exist, see Plan Deviations), tightened the
per-sub-step pre-write re-read grain in both implementation agents, published the three settled
decisions and the corrected hazard description in `plan-revision-notification.md`, redeployed,
and demonstrated the mechanism end to end against the deployed tree.

## What Changed

- `agent-system/extensions/core/scripts/git-commit-phase.sh` — new optional `--dispatch-seq N`
  argument; a new "Plan Linkage Self-Check" section with a primary signal (sentinel freshness:
  `revised_at >= dispatch_start_ts`, read from `{task_dir}/.dispatch/<seq>.md` and
  `{task_dir}/.plan-revised.json`) and a secondary signal (`--plan-path` vs. `specs/state.json`'s
  linked plan artifact); fail-open on every missing/malformed input; a non-fatal `warn()` +
  `issue-record.sh --class "stale plan"` row on a fire; a new non-blocking exit status `7`
  (fired AND the commit did not genuinely fail) that never masks the completeness check's own 6
  or `git-commit-scoped.sh`'s genuine-failure 10; full header documentation mirroring the
  Containment Self-Check's register, including the accepted limitation and the one pre-existing
  exit-code ambiguity class this new code knowingly joins.
- `agent-system/extensions/core/scripts/tests/test-git-commit-phase.sh` — Cases 50-56: no
  sentinel (no fire), a stale sentinel (no fire), a fresh sentinel (fires, exit 7, commit present
  in `git log`), `--dispatch-seq` omitted with a fresh sentinel present (no fire), a malformed
  sentinel (fail open), a disagreeing `--plan-path` (fires via the secondary signal), and a fired
  check alongside a genuinely failing commit (the commit's own code wins, not 7). 135/135 passing.
- `agent-system/extensions/core/agents/general-implementation-agent.md` — `--dispatch-seq` and a
  `7)` case arm at both real `git-commit-phase.sh` call sites; `--plan-path` added to the
  per-objective site, which was missing it; the "Pre-write re-read obligation" tightened to fire
  before each sub-step's own commit (not only before the phase's first edit), with a new
  paragraph distinguishing the prose re-read (earlier, cheaper catch) from the mechanized
  commit-time backstop.
- `agent-system/extensions/lean/agents/lean-implementation-agent.md` — the same re-read grain
  tightening in "Before Starting a Phase", plus a note that this agent commits via
  `git-commit-scoped.sh` directly and so carries no mechanized backstop of its own, making the
  prose re-read its ONLY guarantee (see Plan Deviations).
- `agent-system/extensions/core/context/patterns/plan-revision-notification.md` — corrected "##
  The hazard"'s "can rewrite `plans/*.md` in place" claim to state both revision-path behaviors
  (`/revise N` always writes a new path; the aux-row path's numbering is agent-derived and
  unspecified); extended "## Which remedy carries which guarantee" with the commit-time check as
  a third guarantee layer; added a "### Decision record" subsection recording Decisions 1-3 with
  rationale; added a bullet to "## Adjacent mechanisms that are NOT coverage" distinguishing this
  mechanism from the `dispatch_seq` superseded-seq guard.
- `agent-system/extensions/core/index-entries.json` — rewrote the `plan-revision-notification.md`
  entry's `summary` to name the third mechanized layer and the decision record; regenerated
  `line_count` (190, confirmed exact via `generate-context-line-counts.sh`).
- `agent-system/extensions/core/README.md` — reviewed, not edited: a fresh grep confirmed no row
  exists for this note, matching the plan's own prediction; "no README row exists" is the stated
  conclusion.
- Deployed `.claude/**` tree — regenerated via `deploy-headless.sh` (`RESULT=landed_verify_clean`,
  43 checks, 0 failures); `diff -q` confirmed every deployed copy byte-identical to its
  source-store original.

## Decisions

- **Proceed and invalidate a live dispatch on revision, never refuse the revision.** The
  deliberate absence of mutual exclusion between a `plan-revision` aux row and a same-task
  `implement` row is preserved; refusing the revision would reverse the reason that design was
  chosen (letting a blocker/drift correction land without queueing behind an arbitrarily long
  build or solve step).
- **Key the commit-time check on the sentinel's freshness rule, never on a plan-path comparison.**
  Measured at implementation time: the aux-row revision path supplies no `artifact_number`, so a
  plan-path change is not a guaranteed consequence of a revision on the path that matters most.
  The sentinel's `revised_at >= dispatch_start_ts` rule covers both revision shapes uniformly.
- **The commit lands; the dispatch stops taking new sub-steps.** Nothing already committed is
  reverted, amended, or retracted — `git-workflow.md` bars a HEAD-moving reset or bare `--amend`
  while another writer may be live, the work is green by construction, and the sibling
  Containment Self-Check already establishes the precedent of never refusing a commit over a
  scope finding.
- **Exit status 7 is allocated as the next free code**, confirmed unused at every real call site's
  `case "$rc"` block before allocation, accepting (not resolving) the pre-existing ambiguity class
  this collides with (`git-commit-scoped.sh`'s own passed-through inner 6/7 codes).

## Plan Deviations

- **Phase 2, Task 1 (altered)**: the plan asserted three real `git-commit-phase.sh` call sites
  (two in `general-implementation-agent.md`, one in `lean-implementation-agent.md`). Re-grepping
  at implementation time found only the two in `general-implementation-agent.md`;
  `lean-implementation-agent.md`'s Phase Checkpoint Protocol commits via `git-commit-scoped.sh`
  directly, with no `git-commit-phase.sh` call site to wire and no `case "$rc"` block to extend.
  Both real call sites were wired; wiring lean's own commit path into this mechanism is recorded
  as a separate, out-of-scope defect (see Follow-ups) rather than silently expanded into.
- **Phase 2, Task 2 (altered)**: the `7)` case arm was added to both of the two real `case "$rc"`
  blocks in `general-implementation-agent.md`; there is no such block in
  `lean-implementation-agent.md` to extend, for the same reason as above.

## Verification

- Build: N/A (no build step for this task type)
- Tests: Phase 1's 10-suite Tier Justification list — 10/10 passed. Phase 2's 34-suite Tier
  Justification list — 32/34 passed; the 2 non-passes are accounted for and unrelated to this
  task's own files (see Follow-ups and issues.jsonl).
- `generate-context-line-counts.sh --check`: 618/618 exact, no drift.
- `verify-deploy.sh --skip-slow --only-gate 3,4`: both gates clean after the Phase 3 redeploy
  (the pre-redeploy gate-3 FAIL during Phases 1-2 was the expected, explicitly-deferred
  deployed-vs-source drift for the two files Phase 1 edited).
- `check-record-versioning.sh`: 0 BLOCKING findings in every file this task touched.
- Files verified: Yes — every deployed copy confirmed byte-identical to its source-store
  original; the end-to-end deployed-tree demonstration (a disjoint scratch git repo) observed
  exit 7, the warning, the `issues.jsonl` row, and the landed commit, reproducing the mechanism
  against the actually-deployed script rather than only the in-suite source-store fixtures.

## Impacts

- A dispatch that calls `git-commit-phase.sh` with `--dispatch-seq` now receives a mechanized,
  non-blocking notice the moment any of its own commits lands against a plan a concurrently
  co-dispatched `plan-revision` aux row has since revised — closing the gap the prose-only
  pre-write re-read could not reach for a dispatch that began before the first revision or that
  skips the re-read mid-run.
- `lean-implementation-agent.md` dispatches remain covered only by the (now per-sub-step)
  prose re-read; they gain no mechanized backstop from this task, and that asymmetry is now
  stated explicitly in that agent's own file rather than left implicit.

## Follow-ups

- Wiring `lean-implementation-agent.md`'s own `git-commit-scoped.sh`-based commit path into an
  equivalent mechanized check is a separate, out-of-scope defect (recorded in issues.jsonl under
  "design-record defect or ambiguity") — this task's chosen sentinel key is insensitive to which
  commit wrapper is used, so a future task could add the check to `git-commit-scoped.sh` itself,
  or give lean its own call through `git-commit-phase.sh`, without revisiting this design.
- `test-manifest-scripts-sync.sh`'s NEW failure observed during Phase 2's 34-suite run (a
  different, concurrently-dispatched task's untracked `scripts/tests/test-validate-load-generator.sh`
  / `hooks/validate-load-generator.sh` manifest-declared-but-untracked pair) is unrelated to this
  task and was not fixed here — out of territory (see issues.jsonl).
- A tooling incident during Phase 3's end-to-end demonstration briefly corrupted `specs/TODO.md`
  to a 1-line stub (via a scratch-fixture script whose relative-path writes, after a mid-script
  `cd` to a disjoint scratch repo, also landed identical content at this repo's own root). Caught
  before this dispatch returned, recovered via `generate-todo.sh` plus a scoped follow-up commit
  (`c7fabe913`), and three untracked debris paths were removed after confirming their content was
  this dispatch's own fixture output. Recorded as a tooling gap worth a future write-isolation
  review for any task constructing a disjoint scratch git repo via relative-path writes after a
  mid-script `cd` (see issues.jsonl) — the safer recipe is to prefix every write with the scratch
  path explicitly, never relying on a mid-script `cd` alone.

## References

- `specs/814_revision_cannot_rebrief_live_dispatch/reports/01_plan-revision-live-dispatch-gap.md`
- `specs/814_revision_cannot_rebrief_live_dispatch/plans/01_revision-rebrief-live-dispatch.md`
- `agent-system/extensions/core/context/patterns/plan-revision-notification.md`
- `specs/814_revision_cannot_rebrief_live_dispatch/issues.jsonl`
