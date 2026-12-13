# Implementation Summary: Task #803

- **Task**: 803 - Rule on which surface yields where the default specs-tree-ignore posture meets task-landing-verify.sh's V2 attribution check
- **Status**: [COMPLETED]
- **Started**: 2026-12-10T20:52Z
- **Completed**: 2026-12-10T21:20Z
- **Effort**: ~2.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_narrow-fresh-repo-specs-ignore-default.md, reports/01_v2-attribution-ignore-posture-ruling.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Implemented the research round's ruling — disposition (c): a fresh consumer repository's
`init-specs.sh` run no longer writes a whole-tree `/specs/` ignore rule to the repo root.
Whole-tree ignore is retired as a scripted default and survives only as a hand-applied opt-in,
documented with its full durability and landing-verification consequences.
`scripts/task-landing-verify.sh` was not edited, per the task's explicit implementation boundary.

## What Changed

- `agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh` — removed
  `specs_tree_ignore_block()` (the whole-tree generator) entirely.
- `agent-system/extensions/core/scripts/init-specs.sh` — removed Step 5b (the repo-root
  whole-tree write), its two sentinel variables, and the header prose describing it.
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` — retitled and
  rewrote the former "Fresh-Repo Default" section to "Ignore Posture for specs/: Ephemeral Class
  by Default, Whole-Tree Only by Explicit Opt-In"; deleted the `gitignore-specs-tree-ignore`
  fenced block and its doc-sync pinning paragraph; preserved and reframed the durability warning
  and opt-in runbook (now a literal hand-applied `.gitignore` write, since no script can trigger
  it any more); added a residual-terminus paragraph and a rejected-disposition paragraph, both
  using durable anchors instead of task numbers.
- `agent-system/extensions/core/scripts/tests/test-runtime-file-tracking.sh` — removed Case 7
  (the doc-sync pin for the retired generator).
- `agent-system/extensions/core/scripts/tests/test-init-specs.sh` — rewrote Cases 9-10 (not in
  the original plan's file list; see Plan Deviations) to assert the new invariant (no repo-root
  `.gitignore` write occurs, in either posture) in place of the retired automatic-write
  assertion.
- `agent-system/extensions/core/index-entries.json` — reconciled `line_count` for the edited doc
  (856 → 873).
- Deployed `.claude/**` tree regenerated twice via `deploy-headless.sh` (once before, once after
  the mid-phase `test-init-specs.sh` correction, per the Deploy Ordering constraint).

## Decisions

- Shape (ii) for the `init-specs.sh` call-site tension: clean removal of Step 5b's call site,
  not a comment-only retarget of the generator.
- The opt-in runbook is now a literal, hand-written `.gitignore` append rather than a re-invoked
  `init-specs.sh` call, since Phase 1 removed the only code path that could auto-write the block.
- Task-number-bearing ruling statements (the dependent task's disposition, the sf1-engine-179
  remedy class) live in this summary and the plan, never in the deliverable doc, per
  `no-task-references-in-deliverables.md`'s `specs/**` exemption.

## Plan Deviations

- **Mid-Phase-3 correction (not a numbered plan task)**: the plan's Phase 1/2 file lists omitted
  `scripts/tests/test-init-specs.sh`. That suite's Case 9/10 asserted the automatic repo-root
  whole-tree write Phase 1 intentionally retired; after Phase 3's redeploy (the suite's true-read
  point), running it surfaced 3 genuine NEW failures, not a flake. Rewrote Case 9/10 to assert
  the new invariant instead — this directly implements Phase 1's own stated Goal ("a fresh
  repository's `init-specs.sh` run writes nothing to the repo-root `.gitignore`"), which the
  plan's test coverage had not caught up to. `file_scope` was widened via `update-task-status.sh
  preflight 803 implement <session> --file-scope-add`, and `deploy-headless.sh` was re-run as the
  new final step per the dispatch's Deploy Ordering constraint. Recorded via `issue-record.sh`
  (class `plan-gap`).

## Verification

- Build: N/A (shell/markdown, no build step)
- Tests: Passed — `test-runtime-file-tracking.sh` 14/14, `test-init-specs.sh` 30/30 (both
  post-redeploy, the suites' true-read point), `deploy-headless.sh`'s own `verify-deploy.sh` pass
  43/43 (run twice, both clean), `verify-touched.sh` over all 6 touched source-store paths: 24
  passed / 0 failed / 1 skipped (slow bucket, deferred by design) / 0 owed.
- Files verified: Yes — `specs_tree_ignore_block()`/`SPECS_TREE_GITIGNORE_*` confirmed to have no
  remaining caller anywhere in the source store; `index-entries.json`'s `line_count` for the
  edited doc matches (873); `scripts/task-landing-verify.sh` confirmed byte-unchanged
  (`git diff --stat` empty) — the task's explicit implementation boundary.
- `check-task-references.sh` on the edited doc: 0 occurrences. `check-record-versioning.sh` on
  the edited doc: 21 ADVISORY (exact pre-existing baseline), 0 BLOCKING, 0 new findings
  introduced by this task's prose.

## Impacts

- A fresh consumer repository bootstrapped via `init-specs.sh` from this point forward tracks
  `specs/` by default (only the 32-member ephemeral runtime-file class is gitignored); a
  consumer that wants the whole tree ignored applies the documented opt-in by hand.
- `scripts/task-landing-verify.sh`'s V2 attribution check is unchanged and untouched by this
  task; it now simply never encounters the all-ignored posture by default, closing the class of
  structurally-unlandable task this task's description opened with.
- **Task 764** (`Carve out the gitignored-specs case in task-landing-verify.sh's V2 attribution
  predicate`) is **abandoned** per the ruling report's own disposition: its design
  (exemption-declaration inside V2) was the correct shape only under a checker-side disposition
  ((a)/(b)), which this ruling did not select. This task deliberately does not perform that
  cross-task state write itself (Decision 3) — it is a **user follow-up**:
  `/task --abandon 764`.
- **sf1-engine's task 179** (and any consumer already stuck in the all-ignored posture): the
  remedy is the existing reverse-direction runbook now documented in
  `orchestrator-runtime-files.md`'s residual-terminus paragraph — untrack the whole-tree rule,
  `git add` the now-trackable durable files, commit under the task's own commit-subject
  convention. This requires no code change from this task or from task 764 and is already
  available today; applying it to any specific stuck consumer is that consumer's own follow-up
  action, outside this task's scope (out-of-repo).

## Follow-ups

- User follow-up: abandon task 764 (`/task --abandon 764`), per the ruling's own stated
  disposition.
- A consumer repository already stuck in the all-ignored posture (sf1-engine's task 179 is the
  measured instance) should apply the reverse-direction runbook to the specific task(s) it needs
  to land; this is that consumer's own action, not something this task can perform.

## References

- Plan: `specs/803_landing_verify_v2_vs_specs_ignore_posture/plans/01_narrow-fresh-repo-specs-ignore-default.md`
- Research: `specs/803_landing_verify_v2_vs_specs_ignore_posture/reports/01_v2-attribution-ignore-posture-ruling.md`
- Dependent task record: `specs/764_landing_verify_gitignored_specs_exemption/`
