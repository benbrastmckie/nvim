# Implementation Summary: Task #708

- **Task**: 708 - CI absolute source_dir breaks deploy
- **Status**: [COMPLETED]
- **Started**: 2026-11-26T01:05:42Z
- **Completed**: 2026-11-26T02:30:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_ci-deploy-global-dir-plumbing.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The `full-gate-suite` deploy step failed on every CI run with `DEPLOY_ERROR bootstrap: Extension
not found: core`. The research report falsified the dispatch's own stated root cause (the
absolute `source_dir` field in `.claude-extensions.json`) by reproducing the failure in full with
that file completely untouched, via an overridden `$HOME` alone. The real defect: neither
`deploy-headless.sh` nor `verify-deploy.sh` threaded their explicitly-supplied `--minimal-init
DIR` through to the extension manager's `ext_config.claude(global_dir)` call — only to the nvim
runtime path. Absent that argument, the manager falls back to `vim.fn.expand("~/.config/nvim")`,
which coincides with the real checkout on the authoring machine (masking the gap) but names a
nonexistent directory on any CI runner or second checkout. This task threaded the existing
`MINIMAL_INIT_DIR` value through to `global_dir` at all four call sites, added regression
coverage, and documented the contract.

## What Changed

- `agent-system/extensions/core/scripts/deploy-headless.sh` — added a `GLOBAL_DIR_ARG` shell
  variable (empty when `MINIMAL_INIT_DIR` is empty, else a complete quoted Lua string literal)
  and spliced it into both `ext_config.claude(${GLOBAL_DIR_ARG})` call sites (the `--wipe`
  branch and the default-mode bootstrap/resync branch); amended the `--minimal-init DIR` header
  paragraph to state the `global_dir` threading.
- `agent-system/extensions/core/scripts/verify-deploy.sh` — the identical `GLOBAL_DIR_ARG`
  construction, spliced into both of its call sites (`manager.verify_all` at gate 5,
  `manager.find_orphans` at gate 13).
- `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` — added Assertion H:
  a real `deploy-headless.sh --minimal-init` run under an overridden, empty `$HOME`, asserting a
  landed result with no `Extension not found` text and no `RESULT=not_landed` line; restated the
  header's "Source resolution" paragraph to describe the real post-fix contract.
- `agent-system/extensions/core/context/patterns/ci-deploy-tree-bootstrap.md` — documented that
  `--minimal-init DIR` threads DIR to the extension manager's `global_dir` as well as the nvim
  runtime path, that `.claude-extensions.json`'s `source_dir` is write-only telemetry never read
  back by the deploy engine, and the one-sentence pointer to the separately-owned portability
  gap for the fail-soft consumers that do read that field.
- `agent-system/extensions/core/index-entries.json` — `line_count` row reconciled for the above
  context file (92 -> 117), via the redeploy's own auto-repair step.
- Deployed `.claude/` tree — regenerated twice (once mid-implementation, once at close) from the
  edited source store.

## Decisions

- Neither of the dispatch's two offered shapes for making `.claude-extensions.json`'s `source_dir`
  resolution checkout-independent was adopted: the research report falsified the premise that the
  absolute field causes the failure (the failure reproduces and is fixed with that file
  completely untouched, in both directions). The fix target is the two shell scripts' own
  `global_dir` plumbing, not the declaration file's schema.
- Shape (b) (resolver-side acceptance of a relative `source_dir`, legacy absolute form still
  honored) is the recorded preference for a future, separate record on that field's own
  portability, should it be pursued — additive at the resolver, touches no consumer, versus
  shape (a)'s schema change across every consumer.
- `config.lua` itself was not touched: its `global_dir` parameter already exists and already
  works; the defect was purely that no caller supplied a value.

## Plan Deviations

- None in substance. Two adaptations are recorded, both already reflected in the relevant
  phases' progress files and handoffs:
  - Phase 2/3's in-dispatch scoped `verify-touched.sh` check could not complete within a bounded
    local wait on this shared, heavily-loaded machine (unrelated sibling-task dirty-tree noise
    for the no-args form; unrelated host CPU contention for the explicit-path form even once
    correctly scoped). Substituted a direct, strictly more thorough verification each time: the
    real foreign-path deploy + full `verify-deploy.sh` battery, which passed.
  - Phase 4's new assertion required `--minimal-init "$REPO_ROOT" "$TARGET"`, not the literal
    `<scratch> <scratch>` the dispatch's generic CI example suggested — `$TARGET` in this harness
    is a bare scratch git repo with no `lua/neotex/...` runtime tree, so `DIR` must be the real
    nvim config directory, matching this harness's own header rationale and
    `deploy-headless.sh`'s documented DIR-vs-TARGET_REPO distinction.
  - Phase 4's own exit-0 criterion required running the local redeploy earlier than Phase 6's
    schedule, because `test-deploy-propagation.sh` resolves its subject deploy-tree-first; this
    directly furnished Phase 6's own no-regression evidence ahead of time rather than duplicating
    it.

## Verification

- Build: N/A (shell scripts; `bash -n` syntax-checked both edited scripts)
- Tests: `test-deploy-propagation.sh` exits 0 (11 passed, 0 failed, including the new Assertion
  H). Local redeploy on the authoring machine: `RESULT=landed_verify_clean`, 41/41 checks.
  Foreign-path demonstration (fresh detached worktree, empty fake `$HOME`, `--minimal-init`):
  `RESULT=landed_verify_clean`, 41/41 checks, zero `Extension not found` text anywhere in the
  output — reproduced from a fully clean post-commit worktree as the final closing evidence.
- Files verified: Yes — `grep -c "ext_config\.claude"` confirms no bare call site remains in
  either edited script; both edited scripts syntax-check clean.

## Impacts

- A fresh checkout of this repository at any path, under any `$HOME`, now deploys and verifies
  cleanly via `--minimal-init`, unblocking the `full-gate-suite` workflow's deploy step on every
  CI runner — the actual defect this record owned.
- No change to local, non-`--minimal-init` behavior on the authoring machine: the no-flag path
  still emits a bare `ext_config.claude()` call, confirmed both by direct logic test and by a
  clean local redeploy.
- Two facts are now documented for future readers (`ci-deploy-tree-bootstrap.md`): the
  `--minimal-init DIR`-to-`global_dir` contract, and that `.claude-extensions.json`'s `source_dir`
  field is write-only telemetry the deploy engine never reads back.

## Follow-ups

- **Operator-discharged residual** (outside agent reach): a green "Deploy .claude/ from the
  source store" step on a real `full-gate-suite` run on the remote. Agents may not push
  (`rules/pr-prohibition.md`); the local foreign-path demonstrations above (fresh worktree,
  overridden `$HOME`, repeated to a final clean result) are the in-plan proxy actually performed
  for this record. The operator should confirm the real CI run goes green after this lands.
- **Deferred to a separate record**: `.claude-extensions.json`'s `source_dir` field remains
  absolute and machine-specific, which is a real (but non-gating) portability gap for the
  fail-soft freshness/attribution helpers that do read it back (degraded `CANNOTVERIFY`/`?`
  reporting on a foreign checkout). Shape (b) — resolver-side acceptance of a relative form, with
  the absolute form still honored as legacy — is the recorded preference should this be pursued.
- **Deferred to a separate record**: the uncommitted `.claude-extensions.json`'s own
  generation-order reflow churn (observed as a near-total line reflow with almost no semantic
  change against the committed copy), which pollutes every future diff/review of that file. Not
  touched here per the dispatch's explicit instruction.

## References

- Plan: `specs/708_ci_absolute_source_dir_breaks_deploy/plans/01_ci-deploy-global-dir-plumbing.md`
- Research report: `specs/708_ci_absolute_source_dir_breaks_deploy/reports/01_ci-deploy-source-dir-resolution.md`
- Progress files: `specs/708_ci_absolute_source_dir_breaks_deploy/progress/phase-{1..6}-progress.json`
- Handoffs: `specs/708_ci_absolute_source_dir_breaks_deploy/handoffs/phase-{1..6}-handoff-*.md`
