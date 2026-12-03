# Implementation Summary: Task #524

- **Task**: 524 - Rule on a staged-vs-working-tree divergence signal for a pathspec commit, and name the partial-stage trap in the staging-scope standard
- **Status**: [COMPLETED]
- **Started**: 2026-12-02T18:00:00Z
- **Completed**: 2026-12-02T18:55:00Z
- **Effort**: ~3 hours
- **Dependencies**: 461, 484, 501, 717 (all open; file-territory sequencing on the shared two-script/one-doc scope)
- **Artifacts**: plans/01_scoped-commit-divergence-ruling.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

This task ruled on whether `git-commit-scoped.sh` needs a new pre-commit divergence check to
catch a caller's sub-file partial stage being silently discarded by a scoped pathspec commit.
The ruling is option (2): documentation only — no new gate, no new exit code. Four phases then
landed that documentation durably: the script header, the staging-scope standard, an executable
regression pin, and a redeploy discharging the deployed-vs-source drift gates.

## What Changed

- `agent-system/extensions/core/scripts/git-commit-scoped.sh` — header extended with the second,
  independent working-tree-wins mechanism (the script's own unconditional `git add` re-stages
  the full working-tree content of every positive pathspec before its own commit), the
  plain-language contract sentence, the gate-authority map (V7 consults the index for presence
  only, after `git add`; V8 consults the working tree, before `git add`), and the ruling itself
  (no new gate; exit code 10 remains unconsumed). Comment-only; `bash -n` confirms the executable
  body is unchanged.
- `agent-system/extensions/core/context/standards/git-staging-scope.md` — the Concurrency
  Qualifier section now names the partial-stage trap explicitly between the "path granularity is
  the file" sentence and the remedies paragraph: sub-file partial staging does not survive a
  `git commit -- <pathspec>`, nor does routing through `git-commit-scoped.sh` preserve it, so the
  first-claim contended-path lease and per-dispatch working-tree isolation remain the only two
  sanctioned remedies.
- `agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh` — added case CC1 (a
  positive pin: a caller's sub-file partial stage does not survive, and the commit lands the
  full working-tree content with no divergence diagnostic) and case CC2 (a negative control that
  fails if the partial stage had in fact been preserved). The pin was verified to genuinely
  observe behavior by deliberately inverting its expected value, confirming it then FAILS, and
  restoring the original content.
- `agent-system/extensions/core/index-entries.json` — reconciled the derived `line_count` for
  `standards/git-staging-scope.md` (1361 -> 1373).
- The deployed `.claude/**` tree was regenerated via `deploy-headless.sh` and carries all three
  source-store edits.

## Decisions

- **The ruling (option 2, documentation only)**: no pre-`git add` divergence check is added.
  Evidence: the incident that raised the question was a hand-run commit, never routed through
  this script, so a gate inside it could not have fired; and a repository-wide grep found zero
  `git apply --cached` call sites and confirmed both non-test `git add` sites already stage
  whole working-tree paths, so the idiom a divergence check would guard against has no caller
  population in this pipeline. A check sited there would misattribute a concurrent sibling's
  unrelated index state as this caller's own narrowing intent.
- **Gate-authority map**: V7 and V8 consult different authorities (index-for-presence vs.
  working-tree-for-content) at different points relative to `git add`, which is why V8 correctly
  reported a MATCH in the cited incident rather than missing a real defect.

## Plan Deviations

- **Phase 4**: `deploy-headless.sh`'s own internal `verify-deploy.sh` battery exited 3 on gate 20
  (orchestrator context budget lock), an eager-load total exceeding its recorded baseline against
  `commands/orchestrate.md` and `skills/skill-orchestrate/SKILL.md` — neither file touched by
  this task. The deploy itself landed; this task's own named obligation (gates 3, 5, 13, and the
  scoped touched-path check) all confirmed green. Recorded via `issue-record.sh` (class: gate
  collision, severity: minor) as pre-existing/concurrent-sibling drift, not a defect this task
  introduced. The complete gate set (including gate 20) remains deferred to the once-per-batch
  orchestration close per the dispatch's Batch Gate Deferral directive.

## Verification

- Build: N/A (no executable behavior change)
- Tests: Passed — the nine-suite source-store invocation named in Phase 3's Tier Justification
  reports 9 passed / 0 failed, `Mode: source-store`; the scoped touched-path check over all four
  touched paths reports 32 passed / 0 failed / 0 owed; gates 3, 5, and 13 all PASS after redeploy.
- Files verified: Yes — `bash -n` on the edited script exits 0; deployed mirrors of all three
  edited files confirmed by direct grep to carry the new content.

## Impacts

- A future reader of `git-commit-scoped.sh`'s header or `git-staging-scope.md`'s Concurrency
  Qualifier section now finds the partial-stage question already answered, rather than
  re-deriving it and possibly concluding V8 is defective.
- The regression pin (CC1/CC2) means a future change to the unconditional `git add` call breaks
  an executed test rather than silently falsifying three documents.

## Follow-ups

- None within this task's scope. `scripts/commit-source-store-path.sh` was found during planning
  to carry the same working-tree-wins property via its own independent `git add` + `git commit`
  pair, but amending it is out of this task's declared three-file territory and is left for
  whichever task takes up that file.
- Gate 20's pre-existing/concurrent-sibling drift (orchestrator context budget) is unrelated to
  this task and is left for whichever task owns `commands/orchestrate.md` /
  `skills/skill-orchestrate/SKILL.md`.

## References

- specs/524_scoped_commit_staged_vs_worktree_divergence/plans/01_scoped-commit-divergence-ruling.md
- specs/524_scoped_commit_staged_vs_worktree_divergence/reports/01_scoped-commit-divergence.md
- specs/524_scoped_commit_staged_vs_worktree_divergence/progress/phase-1-progress.json through phase-4-progress.json
- specs/524_scoped_commit_staged_vs_worktree_divergence/handoffs/
