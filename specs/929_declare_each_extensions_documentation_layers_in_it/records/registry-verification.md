# Registry Verification Record

Recorded at Phase 4 (redeploy and close) of task 929's implementation. Captures the post-redeploy
registry listing and the gate-comparison figures Phase 4's own verification criteria cite.

## Redeploy

`timeout 540 bash .claude/scripts/deploy-headless.sh` -- `RESULT=landed_verify_clean`,
`verify-deploy.sh PASS -- 43 check(s), 0 failure(s)`.

## Loaded-Subset Registry (`ROUTE_MANIFEST_ROOT` unset -- deployed, loaded-only tree)

`doc_layers_resolve` lists exactly:

```
approvals
core
git
lean
literature
logos
nvim
sapience
typst
```

Nine extension names: `core` plus the eight loaded declaring extensions. Zero rows for `books`,
`cslib`, or `present` -- confirmed by direct grep over the resolved set.

## Full Registry (`ROUTE_MANIFEST_ROOT=agent-system` -- every source-store extension)

`doc_layers_resolve` lists all twelve declaring extensions plus `core`:

```
approvals
books
core
cslib
git
lean
literature
logos
nvim
present
sapience
typst
```

`books`, `cslib`, and `present` all appear here, proving the absence above is load-state
scoping and not a dropped declaration -- the built-in negative control this task's DONE WHEN
names.

## Lint Resolution

All three declared `lint` basenames resolve to deployed, executable scripts, flat under
`.claude/scripts/`:

| Lint | Resolved path | Executable |
|------|----------------|------------|
| `chapter-quality-check.sh` | `.claude/scripts/chapter-quality-check.sh` | yes |
| `typst-element-lint.sh` | `.claude/scripts/typst-element-lint.sh` | yes |
| `logos-manual-lint.sh` | `.claude/scripts/logos-manual-lint.sh` | yes |

## Gate Comparison Against the Recorded Baseline

| Gate / tool | Baseline at `7a62af846` (recorded in the plan) | Post-redeploy result (this phase) |
|---|---|---|
| `bash .claude/scripts/check-extension-docs.sh` | exit 1, 4 drift FAILs, 0 `documentation.*` findings | **exit 0, 0 FAILs, 0 `documentation.*` findings** -- the four baseline drift FAILs are gone, cleared by this phase's redeploy as expected |
| `bash .claude/scripts/check-task-references.sh` | exit 1, 1 occurrence (`agent-system/extensions/git/scripts/tests/test-slice-series.sh:3691`, a sibling's then-uncommitted edit) | **exit 0, 0 occurrences** -- the sibling (task 933) has since landed its own commit, clearing the occurrence |

Both results are no worse than the recorded baseline; both improved. No new `documentation.*`
finding and no new drift FAIL naming any file this task edited.

## Scoped Touched-Path Discharge (this invocation)

This task's own touched paths outside the fixed task-directory scope, discharged via
`bash .claude/scripts/verify-touched.sh --task-dir <task_dir> <path...>` over
`.claude-extensions.json` (rewritten by `deploy-headless.sh` as a side effect of this phase's
redeploy). The complete gate set (the unfiltered `verify-deploy.sh` battery) is **deferred to
the once-per-invocation orchestration close**, per this dispatch's own Batch Gate Deferral
directive -- never independently re-run here, and never forgiven.
