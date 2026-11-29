# Implementation Summary: Working Tree Residue Disposition Policy

- **Task**: Determine what leaves files in the working tree and give every residue class a disposition policy
- **Status**: [COMPLETED]
- **Started**: 2026-11-26
- **Completed**: 2026-11-27
- **Effort**: ~11 hours
- **Dependencies**: None blocking. A dependency edge was added sequencing the open task-support-file sweep after this one (shared territory on `runtime-file-patterns.sh` and `orchestrator-runtime-files.md`).
- **Artifacts**: plans/01_working-tree-residue-disposition.md, reports/01_working-tree-residue-disposition.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The working tree accumulates files from several distinct mechanisms, each requiring its own
disposition rather than a uniform fix. This task closed three commit-site omissions by widening
the writer's own pathspec (or, where that is structurally impossible, adding a second commit
site), closed one write-location defect by guarding its single chokepoint, gave two genuine
ephemeral entries an ignore disposition through the canonical generator, confirmed three durable
stores already have the correct disposition, built an advisory detection mechanism, and landed a
durable policy record with the full per-class ruling.

## What Changed

- `agent-system/extensions/core/scripts/lib/redeploy-checkpoint-lib.sh` — the post-deploy-reconcile promotion commit now widens its pathspec to include the promoted task's `.return-meta.json`, plan file, and `issues.jsonl` when present (Class 1).
- `agent-system/extensions/core/skills/skill-meta/SKILL.md`, `agent-system/extensions/core/commands/task.md` — the task-creation postflight commit now conditionally appends the created task's own `.return-meta.json` (Class 2).
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` — emits a `PREPARED: <path>` stdout contract on the real path (Class B).
- `agent-system/extensions/core/scripts/orchestrate-conclusion-roadmap.sh` — captures that stdout, parses the `PREPARED:` lines, and fires a second, separate scoped commit; also wires `check-working-tree-residue.sh` as a second cycle-boundary advisory.
- `lua/neotex/plugins/ai/shared/extensions/state.lua` — `M.write` now refuses, loudly, a `project_dir` resolving inside a source-store extension directory (Class 4).
- `lua/neotex/plugins/ai/shared/extensions/state_spec.lua` — new, both-direction spec for the guard above.
- `agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh` — new 29th ephemeral-class member, `plan-revised`, across all six parallel arrays (Class A).
- `.gitignore`, `specs/.gitignore` — `**/.plan-revised.json` and a root-scoped `/.pid` entry (Classes A, 3a).
- `agent-system/extensions/core/scripts/check-working-tree-residue.sh` — new advisory classifier (create).
- `agent-system/extensions/core/scripts/tests/test-check-working-tree-residue.sh` — its fixture-driven suite (create).
- `agent-system/extensions/core/manifest.json` — registers both new files.
- `agent-system/extensions/core/context/standards/working-tree-residue-disposition.md` — the policy record (create).
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` — two new Class Table rows, cross-reference to the new record.
- `agent-system/extensions/core/docs/reference/utility-scripts-inventory.md` — catalogues the new script.
- `agent-system/extensions/core/scripts/tests/test-redeploy-checkpoint-promotion.sh`, `test-lint-postflight-boundary.sh`, `test-milestone-review-handoff.sh`, `test-orchestrate-conclusion-roadmap.sh`, `test-runtime-file-tracking.sh` — extended with new regression cases pinning each fix.
- Dependency edge: task 338 now depends on this task (`dependencies: [275, 618]`), plus a coordination note appended to its description.
- Four already-tracked `.plan-revised.json` instances under `specs/archive/` were untracked (`git rm --cached`, files intact on disk) by `init-specs.sh`'s own untrack sweep.

## Decisions

- Three different structural shapes for three different classes, each argued on its own merits (widen a pathspec for Classes 1/2; add a second commit site for Class B, since the existing one fires before the file exists; narrow the write at its chokepoint for Class 4) — see the policy record's "Structural Ruling" section.
- Rejected a terminal auto-commit sweep (would commit half-applied work, bans outright by `rules/git-workflow.md`) and a global `.return-meta.json` narrowing (would discard durable provenance the root `.gitignore`'s own comment requires staying tracked).
- The detection mechanism lands advisory-first, following the repository's existing local precedent for advisory-before-blocking detection, with a named promotion criterion (two or more separate unattributed findings at a cycle boundary) rather than blocking from day one.
- Declined to commit a `generate-context-line-counts.sh --write` regeneration of `index-entries.json`: it rewrites the whole file and would have swept in a concurrently-dispatching sibling task's own uncommitted, unrelated edit. Reverted the one line_count value by hand instead; the drift is deferred to the once-per-invocation batch-level deploy.

## Plan Deviations

- Phase 1's planned test case (plan file AND `issues.jsonl` both absent) could not be exercised through full-stack promotion — a totally-missing plan file triggers a separate, pre-existing fatal path in `update-task-status.sh` (exit 3) unrelated to this widening. The case was revised to test `issues.jsonl` absence alone; the plan-file-absent degradation is proven at the unit level instead.
- Phase 2's declared test-extension target (`test-lint-postflight-boundary.sh` "reads skill-meta/SKILL.md's postflight block") was carried-unverified and did not hold on re-reading; added a new case instead of extending a nonexistent reference.
- Phase 5's "five parallel arrays" premise was corrected on re-read: there are six (`RUNTIME_FILE_IS_DIR` is distinct from `RUNTIME_FILE_DIR_BASENAME`); the new member was added to all six. Also found and fixed an undeclared staleness beyond the plan's own checklist: the markdown "Consumer Repo Setup" fenced block and a hardcoded `-eq 28` test assertion both needed updating to 29.

## Verification

- Build: N/A (bash scripts + Lua module + markdown)
- Tests: Every new/extended suite passes in full — `test-redeploy-checkpoint-promotion.sh` (26/0), `test-lint-postflight-boundary.sh` (8/0), `test-milestone-review-handoff.sh` (21/0), `test-orchestrate-conclusion-roadmap.sh` (38/0), `test-runtime-file-tracking.sh` (15/0), `test-deploy-orphans.sh` (8/0), `test-deploy-propagation.sh` (11/0), `state_spec.lua` (2/0 via plenary), `test-check-working-tree-residue.sh` (12/0), `test-script-inventory.sh` (32/0), `test-manifest-scripts-sync.sh` (21/0, confirmed resolved post-commit). Phase 7's scoped `verify-touched.sh` run: 97/98 (the one failure, `test-handoff-dispatch-identity.sh`, is a pre-existing, unrelated finding — recorded separately).
- Files verified: Yes — `check-runtime-file-tracking.sh` passes all three checks; `git check-ignore` confirms both `.pid` and `.plan-revised.json` now match; `check-working-tree-residue.sh` run live attributes every entry to a class in the new record except one genuinely new, open finding (see Follow-ups) and this dispatch's own then-uncommitted files.

## Impacts

- Future `.return-meta.json`/plan-file residue from a completed task, a bare-`.return-meta.json`-only task directory, and an untracked milestone handoff file should no longer accumulate once this change is deployed.
- `agent-system/extensions/core/.claude-extensions.json` can no longer reappear inside the source store.
- `.plan-revised.json` and the root `.pid` no longer appear in `git status` for any consumer repo that redeploys this policy.
- `check-working-tree-residue.sh` gives a cheap, on-demand, advisory measurement of drift from this policy going forward.

## Follow-ups

- A genuinely new, sixth residue class was discovered live while verifying this record: a bare, untracked `.return-meta.json` at the repository root, written by a `/meta` prompt-mode (`mode_target: global`) dispatch that has no task directory of its own. Root cause sits outside this task's declared `file_scope`; recorded in the policy record as an open finding, not fixed here.
- `merge_spec.lua`'s fixture-siting repair is confirmed already landed, but running the spec live surfaces one separate, unrelated assertion failure (a hook-orphan-count mismatch from live hook-declaration drift against the frozen fixture) — recorded via `issue-record.sh`, out of scope here.
- `test-handoff-dispatch-identity.sh` fails independently of this task's own files (confirmed: neither failing assertion touches a file this task modified) — recorded via `issue-record.sh`.
- The root `.pid`'s writer remains unidentified after a bounded repo-wide sweep; finding it is a named follow-up, not reopened here.
- The detection mechanism has no `suite-selection-map.data` entry yet; registering it belongs to the task that owns that file this cycle.

## Gate Finding Closure

A self-attribution screen withheld this task from reconcile over two verify-deploy findings
attributed to its own `modified_files`, closed as follows:

- `gate13 orphan file: manifest.json` — the deployed tree carried a stray, byte-identical
  duplicate of the core extension's manifest at the deploy root (`.claude/manifest.json`),
  distinct from its correctly-declared deploy path (`.claude/extensions/core/manifest.json`).
  No active extension declares a root-level `manifest.json`, and no script reads it there,
  confirmed by a repo-wide grep. Deleted directly from the deployed tree (a `.claude/`-scoped
  cleanup, not a source-store edit — `.claude/` is gitignored, so this required no commit). A
  direct `manager.find_orphans` headless re-run confirms zero orphans and zero ghost index rows
  afterward.
- `gate3 [project-wide] FAIL: Rule S: deployed context/standards/working-tree-residue-disposition.md has no entry in .claude/context/index.json`
  — the source-store fix (an `index-entries.json` row for this record) was already committed by
  a concurrently-dispatching sibling task this same cycle before this dispatch reached it;
  confirmed byte-identical, zero-diff against HEAD. The deployed `.claude/context/index.json` is
  still stale relative to that commit (it predates the fix), which is what Rule S is actually
  reporting — it resolves at the next redeploy that merges the now-committed entry, per the
  Inter-Cycle Redeploy Checkpoint's own deferred-convergence design; this dispatch deliberately
  does not force an out-of-turn redeploy while other dispatches may still be in flight this
  cycle.

## References

- Plan: `specs/618_working_tree_residue_disposition_policy/plans/01_working-tree-residue-disposition.md`
- Report: `specs/618_working_tree_residue_disposition_policy/reports/01_working-tree-residue-disposition.md`
- Policy record: `agent-system/extensions/core/context/standards/working-tree-residue-disposition.md`
