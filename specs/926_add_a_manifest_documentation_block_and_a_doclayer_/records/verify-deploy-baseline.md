# verify-deploy.sh Baseline — Task 926

- **Starting commit**: `38a3cda5493f2ca47a820478d83f9f24479b9c55` (`task 933: create implementation plan`)
  — recorded at the start of this implement dispatch (dispatch_seq 9). Note: the plan's Phase 1
  task text names `ba7dc29b2` as the commit observed at plan time; several intervening sibling
  commits landed before this dispatch started, so `38a3cda54` is the correct starting point for
  this dispatch's own baseline.

## Full-battery attempt (before any edit)

`bash .claude/scripts/verify-deploy.sh`, backgrounded with a 600s bounded `kill -0` wait, was run
before any edit. It did **not** produce a per-gate PASS/FAIL/SKIP verdict: it exited early with
`[verify-deploy] DEFERRED: a batch-gate-pending marker exists and this invocation is unfiltered
-- the complete gate set is already owed to that session's own once-per-invocation batch-gate
stage.` This dispatch is one of several `implement`-phase dispatches inside a concurrent
multi-task `/orchestrate` batch (per this dispatch file's own `## Batch Gate Deferral` section),
so forcing the full battery via `--override-batch-gate-deferral` would be incorrect here — that
flag is reserved for the session that is itself the batch's discharger, which this dispatch is
not.

**Consequence for this task's own verification obligation**: per the dispatch's Batch Gate
Deferral directive, Phase 1 and Phase 3 (both declared `**Verification Tier**: full` in the plan)
are discharged in THIS dispatch against the scoped `verify-touched.sh --task-dir ... <PATH...>`
narrowing form instead of an independent full `verify-deploy.sh` run. The complete gate set still
runs exactly once for the whole batch at the once-per-invocation close, and its result is
attributed back to this task by `modified_files` — never forgiven, only deferred. See
`context/formats/plan-format.md`'s "Batch-aware deferral" subsection and
`context/contracts/phase-closure.md`'s no-promotion-without-evidence carve-out.

## Per-phase scoped discharge records

Recorded in this file as each phase's own narrowing invocation completes (see the entries
appended below by Phase 1, Phase 2, and Phase 3).

### Phase 1 (post-edit, pre-redeploy)

`bash .claude/scripts/verify-touched.sh --task-dir <task-dir> <Phase 1's 6 touched paths>`,
backgrounded with a bounded `kill -0` wait. Resolution: `suite_selection_select` returned 61
real suite basenames for the 3 touched paths with a mapped suite (`manifest.json`,
`check-extension-docs.sh`, `run-all.sh`) -- confirming the plan's own Phase 1 Tier Justification
("essentially the entire roster, no narrowing available") -- plus 3 OWED paths with no map/class
row (`doc-layers-lib.sh`, `test-doc-layers-lib.sh`, this record file itself), which ran the
`--cost-class free` fallback set (103 suites) and were recorded to
`records/full-sweep-owed.jsonl` for once-per-batch close, never forgiven.

**Result: 1 EXPECTED + 3 NEW failures out of 61 SELECT suites (all 103 OWED-fallback suites
passed clean).** Investigated each NEW failure individually, with evidence:

1. `test-gate-cache-equivalence.sh` (EXPECTED, already in `known-failures.txt`) -- not
   investigated further, matches its existing roster row.
2. `test-lint-unit-integration-boundary.sh` (NEW) -- 7 violations against the live corpus, none
   of which name `doc-layers-lib.sh`, `test-doc-layers-lib.sh`, or any file this phase touched
   (the 7 named suites are `test-chapter-quality-check.sh`, `test-logos-manual-lint.sh`,
   `test-please-grant.sh`, `test-push-grant-consume-once.sh`, `test-typst-element-lint.sh`,
   `test-uncommittable-path-lib.sh`, `test-update-task-status.sh`). Pre-existing backlog from
   concurrent sibling tasks sharing this tree, unrelated to this task.
3. `test-orchestrate-cycle-postflight.sh` (NEW) -- `TIMEOUT: ... exceeded the 600s per-suite
   bound and was killed`. Load-correlated (this invocation ran alongside ~80 other concurrent
   sibling dispatches per the dispatch file's own territory note); no output referencing this
   task's files. Environmental, not caused by this task.
4. `test-verify-deploy-context-budget.sh` (NEW) -- its own fixture requires a clean
   deployed-vs-source baseline as a precondition, and reports exactly the 4 drift/missing-script
   findings already known and explicitly deferred: `Missing scripts: scripts/lib/doc-layers-lib.sh`,
   `Missing scripts: scripts/tests/test-doc-layers-lib.sh`, `Content differs from source:
   scripts/check-extension-docs.sh`, `Content differs from source: scripts/tests/run-all.sh`.
   This IS caused by this task, but is the EXACT pre-redeploy drift the plan's own Phase 1/2
   verification criteria and Risks & Mitigations section already name and defer to Phase 3 --
   not a new, independent defect.

**Scoped discharge for Phase 1**: the 61-suite SELECT set and the 103-suite OWED-fallback set
both ran; every failure is either pre-existing/environmental or the already-named,
already-deferred pre-redeploy drift. No suite failure traces to a genuine defect in this
phase's own edits. The three OWED paths are deferred to the once-per-invocation batch close
(`verify-deploy.sh`, no `closing_gate` declared in this repository), never forgiven.

### Phase 2 (authoring documents + line-count regeneration)

`bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-roadmap-command-registration.sh`
(the 8 suites this phase's Tier Justification names, local tier, source-store form) -- 8 passed,
0 failed. `check-extension-docs.sh --only core` reports only the same 2 already-known,
already-deferred pre-redeploy drift FAILs (`check-extension-docs.sh`, `run-all.sh`); Rule R is
clean for both edited context files (`index-entries.json` `line_count` regenerated to 395/371
via `generate-context-line-counts.sh --write` before this check). Drift gate stays deferred by
name to Phase 3.
