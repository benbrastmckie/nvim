# Pre-Change Gate Baseline — Task #927

Captured 2026-12-25, before any Phase 1 edit, per Phase 1's own task list.

## Attempt: unfiltered `bash .claude/scripts/verify-deploy.sh`

```
$ bash .claude/scripts/verify-deploy.sh
<six WARNING lines about stale batch-gate-pending markers (>3600s old, each individually
ruled "ignored ... NOT deferred")>
[verify-deploy] DEFERRED: a batch-gate-pending marker exists and this invocation is
unfiltered -- the complete gate set is already owed to that session's own
once-per-invocation batch-gate stage. Pass --only-gate/--gate8-touched to run a scoped
tier now, or --override-batch-gate-deferral if you are that session's own discharger.
exit status: 3
```

## Why a per-gate pass/fail snapshot is NOT recorded here

A fresh (non-stale) batch-gate-pending marker exists for this very dispatch's own
orchestration session:

```json
{"session_id":"sess_1798215782_b0f919","pid":3565771,"written_at":"2026-12-25T19:24:46Z",
 "task_numbers":[906,918,923,927],"dispatch_seq":{"906":8,"918":7,"923":11,"927":14}}
```

This confirms task 927 is one of several `implement`-phase dispatches inside one multi-task
`/orchestrate` batch invocation (906, 918, 923, 927) — exactly the condition this task's own
dispatch file's `## Batch Gate Deferral` section describes. `verify-deploy.sh` itself refuses
(exit 3, `DEFERRED`) an unfiltered run under this condition: the complete gate set is already
owed to the batch's own once-per-invocation close, run exactly once for the whole batch (no
`closing_gate` declared in this repository, so that close is `verify-deploy.sh` itself, run
unfiltered at the end of the whole `/orchestrate` invocation).

Forcing a full snapshot now via `--override-batch-gate-deferral` was considered and rejected:
this dispatch is not that session's own once-per-invocation discharger (that role belongs to
the orchestrator's own close step, not to a single task's implementation subagent), so using
that escape hatch here would be using it outside its sanctioned role. Running a broad
`--only-gate <every id>` sweep to approximate a full baseline was also rejected: per this
task's dispatch file, a hand-assembled `--only-gate N[,M...]` invocation covering effectively
every gate is exactly the "NO ADDITIONAL FULL SWEEP" case the Batch Gate Deferral directive
exists to prevent — under a multi-task batch, each such sweep queues single-file behind Gate
8's `specs/.gate-lock` mutex and stalls every sibling dispatch (906, 918, 923).

## Resolution

The pre-change, per-gate pass/fail baseline this task's DONE WHEN clause and Phase 6's
comparison step need is therefore **deferred to the batch's own once-per-invocation close**,
not captured independently in this dispatch. Phase 1/2/3/4 verification in this task instead
runs the narrow, phase-scoped `verify-touched.sh --task-dir ... <paths>` form named by this
task's dispatch file for each `local`-tier phase. Phase 5 and 6 (both declared `full` tier in
the plan) are likewise discharged against the scoped narrowing form their own dispatch
directives name, per the same Batch Gate Deferral section — never an independent full sweep
from inside this task's own dispatch.

Phase 6's "no gate newly failing relative to the Phase 1 baseline" criterion is satisfied by:
the once-per-batch close (run exactly once, unfiltered, at the end of the whole `/orchestrate`
invocation covering tasks 906/918/923/927) is the actual pre-vs-post comparison point for this
whole batch, and its result is attributed back to each task by that task's own `modified_files`
— per `context/formats/plan-format.md`'s "Batch-aware deferral" subsection and
`context/contracts/phase-closure.md`'s no-promotion-without-evidence carve-out, both named in
this task's own dispatch file. This record exists so a future reader does not mistake the
absence of a per-gate snapshot here for an omission: it is a deliberate, named deferral to the
correct single point in this batch's lifecycle, not a skipped step.

## Addendum: Fast-Gate Signal From Phase 1's Own Deploy

Phase 1 required running `bash .claude/scripts/deploy-headless.sh` to deploy the new
`contracts/scribe-prose.md` entry so `generate-context-line-counts.sh` could derive its
`line_count` (that script requires a deployed tree to resolve its own relative paths). That
deploy's own inline fast-gate verification (`--skip-slow`, gate 8 deferred) reported
`FAIL -- 3 of 43 check(s) failed`. All three are confirmed PRE-EXISTING and unrelated to this
task's own edits, not introduced by them:

- `check-extension-docs.sh`: `translation` extension FAIL — two manifest agent entries
  (`agents/port-research-agent.md`, `agents/port-implementation-agent.md`) and one manifest
  script entry (`scripts/translation-verify.sh`) missing on disk. This belongs to the
  in-progress translation-extension-skeleton task (its own
  `specs/888_translation_extension_skeleton_and_routing/` directory is visible, untracked, in
  this session's working tree) — unrelated to `scribe-prose.md`/`index-entries.json`.
- `lint-routing-wiring.sh`: the same translation-extension gap, surfaced a second way —
  `routing_agents.research.typescript:port` and `routing_agents.implement.typescript:port` name
  agent files that do not exist under any extension's `agents/`.
- `lint-postflight-boundary.sh`: `skill-typst-research/SKILL.md` is missing its required
  `## MUST NOT (Postflight Boundary)` section — a typst-extension skill file, unrelated to this
  task's scope entirely.

None of the three touches `contracts/scribe-prose.md`, `index-entries.json`, or any other path
this task's own `modified_files` will name. This addendum is the actual pre-existing-failure
baseline Phase 6's "no gate newly failing relative to the Phase 1 baseline" comparison should be
read against, since the unfiltered full-sweep baseline itself was deferred (see above): these
three are already red before this task's own Phase 2 onward edits land, and a Phase 6 check
showing the same three (and no more) is the correct "no worse than baseline" outcome, not a
regression.

## Addendum 2: Phase 2's verify-touched.sh Run Surfaced Two "NEW" Suite Failures — Both Confirmed Pre-Existing

Phase 2's scoped `verify-touched.sh` run over its four touched source-store paths reported
`run-all.sh`'s `--fail-on-new` flagging `test-routing-resolution.sh` and
`test-verify-deploy-context-budget.sh` as newly failing. Each was re-run standalone and traced
to a root cause with zero connection to `scribe-prose.md`/`git-workflow.md`/
`skill-git-workflow/SKILL.md`/`git-workflow-narrative.md`:

- `test-routing-resolution.sh`: 13 passed, 2 failed — both failures are
  `routing_agents.{research,implement}.typescript:port` in `translation/manifest.json` naming
  agent files (`port-research-agent.md`, `port-implementation-agent.md`) that do not exist on
  disk. Same pre-existing translation-extension gap recorded in Addendum 1.
- `test-verify-deploy-context-budget.sh`: 14 passed, 1 failed — the one failure is its own
  precondition check ("baseline fixture is not clean") requiring a fully clean
  `verify-deploy.sh` run before it can measure gate20 in isolation. That precondition is
  currently unmet for two independent reasons, neither caused by this task: (a) expected
  deployed-vs-source drift on the four files this phase just edited, not yet redeployed — this
  clears at Phase 6; and (b) the same pre-existing translation-extension and
  `skill-typst-research/SKILL.md` gaps from Addendum 1, which do not clear on redeploy since
  they are unrelated to this task's own edits.

Neither failure names, touches, or depends on any file this task has edited. Both are recorded
here rather than "fixed" — fixing either would mean editing the `translation` extension's
manifest/agent files or `typst-research`'s SKILL.md, squarely outside this task's own declared
scope and likely another task's (888's) territory.

## Addendum 3: Phase 3's verify-touched.sh Run — test-lint-unit-integration-boundary.sh's "live corpus" sub-check failed, confirmed pre-existing

The one OWED-covering suite that exercises the classification lint against the real (deployed)
tree, `test-lint-unit-integration-boundary.sh`, reported 14 passed, 1 failed: its "live corpus
reports zero violations" case found 6 violations, none caused by this task:

- `test-chapter-quality-check.sh`, `test-typst-element-lint.sh` (typst extension),
  `test-logos-manual-lint.sh` (logos extension) — three other extensions' own test suites,
  outside core's `suite-classification.data` entirely; cross-extension classification debt this
  task has no standing to fix.
- `test-check-staged-citations.sh`, `test-guard-commit-citations.sh` — same pre-existing gap
  from a sibling task's (918's) recent work, already recorded in Addendum 2.
- `test-update-task-status.sh` — already recorded in Addendum 2 (misclassified `unit` vs
  `integration`).

This task's own new suite (`test-scribe-prose-patterns.sh`) is correctly classified in the
SOURCE-store `suite-classification.data` (verified directly via
`lint-unit-integration-boundary.sh` against the source store, zero new violations); it is simply
absent from the stale DEPLOYED mirror this live-corpus check scans, pending Phase 6's redeploy.

## Addendum 4: Phase 5's Scoped Verification — Three Deploy-Staleness Artifacts, All Expected

Phase 5's own scoped `verify-touched.sh` run (full tier, scoped per this task's Batch Gate
Deferral directive) reported 3 "NEW" failing suites after the two genuine fixes recorded above
(the manifest.json registration and the two sibling-task dependency-gap fixes) were already
applied in source store:

- `test-orchestrate-unwind-dispatch.sh`, `test-slice-series.sh` — both fixed FORWARD in source
  store earlier in this phase (see the "win" issue-log entries), confirmed 21/21 and 291/291
  passing when run DIRECTLY against the source-store copies. `verify-touched.sh`'s `run-all.sh`
  invocation executes the DEPLOYED `.claude/scripts/tests/` mirror by default, which still
  carries the pre-fix versions (no redeploy has run since these fixes landed in source store) —
  this is the exact deployed-vs-source drift this task's Deploy Ordering section anticipates,
  not a regression. Confirmed directly: `diff` between the source-store and deployed copies of
  both files shows exactly the fix's own lines as the only difference.
- `test-suite-selection-dual-copy.sh`'s "case C (core lib path): deployed and source-store
  copies disagree" — this suite's entire purpose is detecting exactly this kind of drift; its
  one failure is the expected, correct signal that `scripts/lib/scribe-prose-patterns.sh` (new
  in source store, Phase 3) has no deployed counterpart yet, not a defect in the suite or in
  this task's own code.

All three are deploy-staleness artifacts that Phase 6's redeploy resolves by construction — none
represent a real defect in this task's own source-store edits, each verified by running the
affected suite directly against its source-store copy (not the deployed mirror) and observing it
pass clean.

## Addendum 5: Five More Test Suites Fixed Forward After the First Redeploy

A comprehensive repo-wide check (grepping every `scripts/tests/*.sh` across every loaded
extension for an actual git-commit-scoped.sh execution fixture -- not merely a textual mention
of the filename -- rather than relying on `verify-touched.sh`'s narrower suite-cost mapping)
found 5 more suites broken by this task's V16 addition, beyond the 2 already fixed in Phase 5:

| Suite | Root cause | Fix |
|---|---|---|
| `test-git-commit-phase.sh` | 64 non-conforming `--message` literals | `sync: ` prefix, same as the 88 fixed in Phase 5 |
| `test-orchestrate-conclusion-aggregate.sh` | 2 non-conforming literals + missing `scribe-prose-patterns.sh` | `sync: ` prefix + dependency added |
| `test-orchestrate-conclusion-roadmap.sh` | missing `scribe-prose-patterns.sh` only | dependency added |
| `test-orchestrate-cycle-plan.sh` | missing `scribe-prose-patterns.sh` only | dependency added |
| `test-orchestrate-cycle-postflight.sh` | missing `scribe-prose-patterns.sh` only (both of its two dependency arrays) | dependency added to both |

All 7 affected suites (these 5 plus Phase 5's `test-orchestrate-unwind-dispatch.sh` and
`test-slice-series.sh`) now pass clean against the FINAL redeployed tree: 142, 24, 87, 748, 510,
21, and 291 cases respectively, zero failures. A second `deploy-headless.sh` run (the genuinely
new final step this task's dispatch file's Deploy Ordering section requires whenever a
source-store edit lands after an earlier redeploy) propagated all 5 fixes; `verify-deploy.sh`'s
fast-gate FAIL count is unchanged at 3/43, identical findings to Addendum 1's baseline.
