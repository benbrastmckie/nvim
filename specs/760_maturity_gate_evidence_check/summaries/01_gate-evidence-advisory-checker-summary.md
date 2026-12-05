# Implementation Summary: Task #760

- **Task**: 760 - A mechanical check that a goal or milestone gate is met by named evidence
- **Status**: [COMPLETED]
- **Started**: 2026-12-05T10:14:00Z
- **Completed**: 2026-12-05T13:20:00Z
- **Effort**: ~3 hours
- **Dependencies**: 759 (structured primary_goals with derived maturity) -- COMPLETED
- **Artifacts**: plans/01_gate-evidence-advisory-checker.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md, source-store-deploy-boundary.md

## Overview

Built an advisory checker that decides, per roadmap goal and per milestone, whether that entry's
`gate` prose is met by **authored, executable evidence** -- never by derived batch counts and
never by parsing the gate string. A new optional `gate_evidence[]` array of
`{clause, check_command}` pairs lives on the roadmap entry beside the `gate` it evidences,
executed under the bounded-probe posture `derived-artifact-probe-lib.sh` already establishes. The
checker emits one verdict per entry from `{met, unmet, cannot-determine}`, names the evidence it
acted on, and is wired as a third advisory block at the `/orchestrate` conclusion stage,
positioned after the review-handoff block so its non-blocking guarantee is structural rather than
a promise in prose. All six plan phases completed; 74 new assertions across three suites.

## What Changed

- `agent-system/extensions/core/context/schemas/state-schema.json` — `gate_evidence` declared on
  both `roadmapMilestoneEntry` and `roadmapGoalEntry` (`maxItems: 12`; each element requires a
  non-empty `clause` and `check_command`, `additionalProperties: false`). Both shapes carry
  `additionalProperties: false`, so both needed the change.
- `agent-system/extensions/core/scripts/lib/gate-evidence-lib.sh` — Created. Entry reader
  (bare-string `primary_goals` items skipped per `validate-state.sh`'s own convention), element
  validator (malformed element dropped with one named warning, never aborting), bounded probe
  runner, single verdict producer, and the clause-segment disclosure helper.
- `agent-system/extensions/core/scripts/check-gate-evidence.sh` — Created. The advisory CLI:
  human report on stderr, `--json` stream on stdout, `--quiet`, `--help`, and one unconditional
  `exit 0`.
- `agent-system/extensions/core/scripts/tests/test-gate-evidence-lib.sh` — Created. 29
  assertions over all six required fixtures plus malformed-evidence, absence handling, and a
  structural no-met-for-undecided sweep.
- `agent-system/extensions/core/scripts/tests/test-check-gate-evidence.sh` — Created. 30
  assertions over the exit posture and the stdout/stderr split.
- `agent-system/extensions/core/scripts/orchestrate-conclusion-roadmap.sh` — Third advisory
  block, after the residue block and therefore after the review-handoff block.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh` — Cases
  GE-A/B/C/D, 15 assertions.
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — "The
  Gate-Evidence Check" decision record, anchored off the existing Maturity Predicate section.
- `agent-system/extensions/core/context/reference/state-management-schema.md` — `gate_evidence`
  field reference on both roadmap rows.
- `agent-system/extensions/core/context/formats/roadmap-entry-template.md` — Field-table rows for
  both entry shapes plus an "Evidencing a Gate" section with a worked example.
- `agent-system/extensions/core/agents/roadmap-agent.md` — Authoring guidance: four rules
  covering both entry shapes.
- `agent-system/extensions/core/manifest.json` — `provides.scripts` rows for all four new scripts.
- `agent-system/extensions/core/scripts/tests/suite-classification.data` — `unit` rows for both
  new suites.
- `agent-system/extensions/core/index-entries.json` — `line_count` regenerated for the three
  edited context files.

## Decisions

- **Evidence is authored and co-located, not derived.** The decisive ground is that it survives
  the entry closing: the closing convention drops a closed milestone's completed member ids, so
  any member-derived signal goes undecidable exactly when the entry becomes most complete. All
  five rejected alternatives are recorded on their own merits with their genuine merit named.
- **No coverage threshold.** The clause-segment count prints beside the probe count as a
  disclosure and never changes a verdict, because both candidate thresholds behave unevenly
  across the live corpus of authored gates.
- **The advisory guarantee is positional.** The block sits after the review-handoff block, so by
  the time a verdict is reported the decision it might have influenced is already committed. Case
  GE-D asserts that ordering structurally rather than trusting the block's own comment.
- **GE-B installs a deliberately failing stub.** The real checker always exits 0, so running it
  could never distinguish "the exit code is ignored" from "it happened to be 0". Only a failing
  stub makes the never-acted-on assertion mean anything.
- **The reference suite's counter defect was not reproduced.** The house-convention `pass()`/
  `fail()` wrappers in the named model suite increment counters that `common_test_pass`/`_fail`
  already increment, reporting double the assertions run. Both new suites drop the second
  increment; their reported counts match their `[PASS]` line counts exactly. A suite whose
  subject is honest reporting should not inflate its own count.

## Plan Deviations

- **Task 1.7** altered: two `line_count` rows needed regeneration, not the one the Scope
  Hypothesis asserted — `context/schemas/state-schema.json` carries an index row too. The
  `--only` token also resolves against the repo root, not the context dir, so the plan's literal
  spelling exits 2.
- **Task 2.6** altered: the named model suite's counter wrappers double-increment; the convention
  was followed except for that defect.
- **Task 2.11** altered: `sync-manifest-scripts.sh` enumerates via `git ls-files`, so the two new
  scripts were invisible to `--check` until staged. The plan expected `--check` to name them
  immediately; it reported exact parity instead. Staging first makes the hypothesis hold exactly.
- **Task 5.1** altered: the anchor section's own closing clause ("nothing here mechanically checks
  that prose against anything") would have contradicted the new section, so it was restated in
  present tense with a forward pointer rather than left standing.
- **Task 6.2** altered: the dispatch's Batch Gate Deferral directive supersedes the plan's
  instruction to run `run-all.sh` unnarrowed on a `__FULL_SWEEP__` sentinel. Discharged via the
  directive's mandated `verify-touched.sh` narrowing with 14 explicit paths, which selected 60
  suites.

## Verification

- Build: N/A. Deploy: `deploy-headless.sh` landed (run twice — a genuinely new final run after
  the shellcheck fix, per the dispatch's Deploy Ordering rule).
- Tests: `test-gate-evidence-lib.sh` 29/29; `test-check-gate-evidence.sh` 30/30;
  `test-orchestrate-conclusion-roadmap.sh` 65/65 (15 new), run under
  `CORE_TEST_SUBJECT_MODE=source-store` with `[SUBJECT]` lines confirming the source-store copy
  was the subject — the plan's required true-read mechanism, since that suite resolves
  `deploy-tree-first` and a bare pre-redeploy run would have exercised the stale deployed copy.
  `test-milestone-review-handoff.sh` 21/21 and `test-orchestrate-recap.sh` 9/9 under the same
  override.
- Scoped touched-path discharge: `verify-touched.sh --task-dir ... <14 paths>` selected 60
  suites — 59 passed, 1 failed (1 expected, 0 NEW). That one failure
  (`test-gate-cache-equivalence.sh`) was investigated rather than accepted on its `(EXPECTED)`
  tag: its fixture runs `git worktree add --detach HEAD` and then executes the shellcheck gate
  over that checkout, so the SC2034 findings already committed to `HEAD` with the fix still
  uncommitted made it fail legitimately. A scoped single-suite re-run after committing returned
  rc=0, 17 passed, 0 failed, zero shellcheck findings — it now passes outright.
- Coupled surfaces, post-deploy: `check-extension-docs.sh --quiet` exit 0;
  `generate-context-line-counts.sh --check` exit 0, 0 mismatches;
  `sync-manifest-scripts.sh --check` exit 0, exact parity; `lint-shellcheck.sh` 0 findings across
  559 files; `lint-unit-integration-boundary.sh` 0 violations across 199 suites.
- Deployed checker census, exactly as predicted: 25 entries — 24 `cannot-determine` /
  `no_authored_evidence` plus goal G4 `cannot-determine` / `no_gate`. `met=0 unmet=0`. No entry
  renders `met` in either output mode. This is the correct first-landing result, not a broken
  checker: `gate_evidence` is an authoring act, and the census of what lacks it is the signal.
  The CLI's `--help`, its summary line, and this paragraph all say so, so a first reader does not
  meet it cold.
- Files verified: Yes. All four new scripts `bash -n` clean and byte-identical between source
  store and deployed tree.

### One gate not green, not attributable to this task

Gate 20 (orchestrator context budget) fails: eager-load total 75,013 B against a 72,700 B
recorded baseline, a 2,313 B overage. This task contributed **0 bytes** to it and the baseline was
deliberately **not** moved. `measure-eager-context.sh`'s own per-file listing shows the total is
composed solely of the parent-chain `CLAUDE.md`, the repo `CLAUDE.md`, the predicted assembled
`.claude/CLAUDE.md`, and nine eager rules files; `git diff` from this task's starting commit to
HEAD over every one of those paths is empty, and the measured figure was byte-identical before and
after this task's own shellcheck fix. The eager constituents last changed 2026-12-02, before this
work began. `baseline_bytes` is documented as movable only by a deliberate reviewed decision, so
adopting another change's drift into this task was declined. This criterion is discharged
baseline-relative: no new findings attributable to this task.

## Impacts

- A fourth advisory surface now runs at every `/orchestrate` conclusion. Its cost today is one
  `jq` pass over the roadmap layers and zero probe executions, because no gate carries evidence
  yet; cost grows only as evidence is authored.
- `gate_evidence` is optional and unread by anything but the new checker, so no existing entry
  becomes schema-invalid and no existing exit code, status transition, or schema requirement
  changes.
- Verdicts are emitted machine-readably on stdout under `--json`, so a downstream consumer can
  read them without parsing prose.
- Nothing in this change gates `review.state` or refuses a slice invitation.

## Follow-ups

- **No gate carries evidence yet.** Authoring `gate_evidence` for the 24 live gates is a
  `/roadmap` act by each gate's own author, deliberately out of scope here — the first-landing
  census is itself the signal of what lacks evidence.
- **Gate 20's 2,313 B overage is unowned** and will re-fire on every deploy until someone with
  standing either trims the eager set or makes a reviewed baseline move. It is independent of
  this task.
- **The counter double-increment in `test-milestone-maturity-lib.sh`** is left untouched (outside
  this task's file scope). Its reported "Passed: N" is double the assertions it runs; exit status
  is unaffected because `FAILED` doubles identically.
- **Whether this check should ever become blocking** is a later, separate decision. The named
  promotion criterion is recorded in `repo-level-declarations.md`.
- Multi-clause live gates versus the Anti-Fluff Rule's "one statement" remains reported and
  unresolved, as the research left it.

## References

- `specs/760_maturity_gate_evidence_check/plans/01_gate-evidence-advisory-checker.md`
- `specs/760_maturity_gate_evidence_check/reports/01_gate-evidence-check-model.md`
- `specs/760_maturity_gate_evidence_check/progress/phase-{1..6}-progress.json`
- `specs/760_maturity_gate_evidence_check/issues.jsonl`
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — "The
  Gate-Evidence Check" decision record
