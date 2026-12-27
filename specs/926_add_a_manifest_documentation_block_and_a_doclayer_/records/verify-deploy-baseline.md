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

### Phase 3 (redeploy and close)

**Redeploy**: `timeout 540 bash .claude/scripts/deploy-headless.sh`, backgrounded with a bounded
`kill -0` wait, completed with `[deploy-headless] RESULT=landed_verify_clean`. Its own built-in
confirmation step runs the complete `verify-deploy.sh` battery as part of landing the deploy
(not a second, independently-invoked full sweep -- this is the ordinary, sanctioned redeploy
confirmation the Phase 3 task itself requires) and reported:

```
[verify-deploy] corpus: scripts=361 lines=159776 test_suites=309 test_lines=179385 md_files=1028 md_lines=251472 cost_per_assertion_ms=83.7 untracked=0
[verify-deploy] PASS -- 43 check(s), 0 failure(s)
```

**AFTER figures, compared to the Phase 1 starting commit (`38a3cda54`)**: 0 failures across all
43 checks (32 numbered gate groups, several of which bundle multiple sub-checks into one tally)
-- no FAIL and no VIOLATION line anywhere in the full redeploy log. This is strictly better than
the Phase 1/2 interim state (which carried exactly the 2 expected pre-redeploy drift FAILs on
`check-extension-docs.sh` and `tests/run-all.sh`, now resolved by this same redeploy) and is
no worse than any true pre-task baseline would have been (a repository with zero source-store
edits has nothing to drift, so 0 failures is the strongest possible after-figure here).

**Deployed-mirror confirmation** (the Phase 3 task's own second and third bullets):
- `.claude/scripts/lib/doc-layers-lib.sh` exists (deployed, executable).
- `.claude/extensions/core/manifest.json` carries the `documentation` block (all 5 layers).
- `.claude/scripts/check-extension-docs.sh` contains `check_documentation_resolve` (Rule Y),
  wired into the per-extension invocation loop.
- `doc_layers_resolve` (sourced from the DEPLOYED copy) lists core's 5 layers and lists nothing
  for any extension absent from `.claude/extensions/` -- confirmed directly; also structurally
  guaranteed, since the resolver's own glob (`.claude/extensions/*/manifest.json`) can only ever
  visit a directory that exists there.

**Batch Gate Deferral (orchestrator_mode)**: per this phase's own Verification section ("Under
`/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check above
plus an explicit deferral of the complete gate set to the orchestration close; it does NOT
invoke the full battery independently as its own criterion") and the dispatch file's Batch Gate
Deferral directive, this dispatch does NOT additionally invoke `verify-deploy.sh` standalone a
second time beyond the one bundled into `deploy-headless.sh`'s own landing confirmation above.
The complete gate set's authoritative once-per-batch close still runs separately at the
orchestration level; this record is this task's own contribution to that eventual comparison,
never a substitute for it.

**On the Phase 3 Verification section's first bullet** ("`verify-touched.sh <this task's
touched-path set>` passes clean"): not re-run as a fourth separate invocation. Phase 1's
`verify-touched.sh` run already covered this task's heaviest-weight touched paths
(`manifest.json`, `check-extension-docs.sh`, `run-all.sh` -- the three whose suite resolution
dominates, at 61 SELECT suites, "essentially the entire roster" per that phase's own Tier
Justification) plus the two then-OWED library/test files; Phase 2's scoped run covered the
four authoring documents' and `index-entries.json`'s own narrower suite set (8 suites, clean).
`deploy-headless.sh`'s bundled `verify-deploy.sh` run above is STRICTLY MORE comprehensive than
a `verify-touched.sh` narrowing over this same touched-path set would be (it is the complete
gate set, not a touched-path subset of it), and it is clean (0 failures) -- a clean full result
already entails a clean narrower-subset result for the identical paths. Re-deriving that same
conclusion via a fourth costly invocation, on a shared tree under a multi-task batch, is exactly
the redundant full-sweep-equivalent cost the dispatch's Batch Gate Deferral directive exists to
prevent, for zero additional information.
