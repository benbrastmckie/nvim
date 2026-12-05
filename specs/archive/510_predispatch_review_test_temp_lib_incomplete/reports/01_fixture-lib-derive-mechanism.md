# Research Report: Task #510

**Task**: 510 - predispatch_review_test_temp_lib_incomplete
**Started**: 2026-11-30T00:00:00Z
**Completed**: 2026-11-30T00:00:00Z
**Effort**: small (single-suite scope; root cause already resolved upstream, remaining work is
one additive derive-based guard)
**Dependencies**: None
**Sources/Inputs**: Codebase exploration (`agent-system/extensions/core/scripts/`), direct
execution of the named suite, `git log`, and prior-art archived task summaries/reports
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The originally-described defect (scenario 10 of `test-orchestrate-predispatch-review.sh`
  failing 2 of 34/37 assertions because the fixture's throwaway `lib/` omitted
  `lib/project-number-inuse.sh`) is **already fixed** on the current source store and is **not
  reproducible**. A live run reports **48 passed, 0 failed**.
- The dispatch's cited evidence (`iss_1793953314830_G6QG5A`, recorded 2026-11-06) predates the
  fix. The fix landed in commit `4c96ccb4f` — "task 569 phase 3: add project-number-inuse.sh to
  test-orchestrate-predispatch-review.sh" — part of the now-archived task
  `specs/archive/569_repair_stale_fixture_lib_dependency_lists`, completed 2026-11-11. That task
  closed this exact gap in this exact suite (plus two sibling suites), taking it from 35/2 to
  37/0.
- The dispatch's deeper ask — "preferably by deriving it ... so it cannot drift again" — is the
  one part of this record still genuinely open. Task 569 *explicitly considered and declined* to
  build a general derive-based drift detector (`lint-test-fixture-dependency-drift.sh`),
  recording it as a follow-up candidate rather than a blocker, on the grounds that a corpus-wide
  re-derivation at the time found zero drift beyond the three suites it fixed. This is now the
  **second** time (after task `206_fix_test_fixtures_missing_task_lookup_lib`, which fixed the
  same defect class for a different missing lib) this suite's lib list has silently drifted
  stale, and the **third** time overall across the corpus — recurrence the task 569 record itself
  anticipated as the trigger for finally building the detector.
- A derive mechanism is directly implementable and was validated experimentally against the live
  corpus during this research: a single regex, applied to the SUT and its three direct
  collaborator scripts, exactly reproduces the current (complete, green) required-lib set with no
  manual enumeration — see Findings below for the pattern and its validation.

## Context & Scope

Scope is the single suite named in the dispatch,
`agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh`, and its
subject (`orchestrate-predispatch-review.sh`) plus the three scripts the fixture copies alongside
it (`deploy-root-guard.sh`, `state-write.sh`, `task-lock.sh`). All investigation ran against the
source store directly, never `.claude/**` (per
`.claude/rules/source-store-deploy-boundary.md`); no files were modified during this research.

## Findings

### The described defect is already fixed, upstream of this task

Re-running the suite today:

```
Results: 48 passed, 0 failed
```

`git log --oneline -- agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh`
shows the fix commit directly:

```
4c96ccb4f task 569 phase 3: add project-number-inuse.sh to test-orchestrate-predispatch-review.sh
```

The suite's preflight (`require_file`) and `setup_sandbox()` already carry
`lib/project-number-inuse.sh` (lines 50–52 and 73 of the current file), with an explanatory
comment citing `state-write.sh`'s unconditional `source` of it — exactly the fix this dispatch's
description asks for, already landed. The archived task 569 summary
(`specs/archive/569_repair_stale_fixture_lib_dependency_lists/summaries/...`) confirms this was a
deliberate, verified fix: "`test-orchestrate-predispatch-review.sh`: 37 passed, 0 failed (was 35
passed, 2 failed). No `No such file or directory` text for `lib/project-number-inuse.sh` remains
in its output."

### The "derive, don't enumerate" ask is real and still open

Task 569's own summary, under Decisions, explicitly declined to build the general fix:

> Did not build a runtime drift detector (`lint-test-fixture-dependency-drift.sh`) that would
> derive each fixture's copy list from the subject script's own `source` lines. The research
> report's corpus-wide re-derivation found zero drift beyond these three suites, so a runtime
> change replacing the arrays would touch 8+ otherwise-working suites to fix a defect that is not
> currently recurring elsewhere. A lint-time drift detector is the right-sized durable remedy and
> is recorded below as a follow-up candidate, not built in this task.

This is now the pattern's third occurrence (task 206, then task 569's three suites, now this
dispatch again citing the identical suite from stale pre-569 evidence) — exactly the recurrence
signal task 569 said would justify building the detector. The dispatch's own prior-art pointer
(task `206_fix_test_fixtures_missing_task_lookup_lib`) makes the same point independently: that
task fixed the identical defect class for a different missing lib (`task-lookup-lib.sh`) across
multiple suites, also via one-line enumeration, also without building a general detector.

### A derive mechanism validated against the live corpus

A naive `grep -n '^source\|^\. '` (anchored to line start) **under-counts**: it misses
`orchestrate-predispatch-review.sh`'s and `task-lock.sh`'s conditional-source idiom (`if ! . "..."`),
used for `lib/file-scope-overlap.sh`, because the `.` there is not the first token on the line.
This matters for any derive-based fix — anchoring the pattern to line-start would silently drop a
real dependency and reintroduce exactly the gap it is meant to close.

A broadened, unanchored pattern catches every shape actually in use in this corpus:

```bash
grep -noE '\.\s+"[^"]*lib/[a-zA-Z0-9_.-]*\.sh"|source\s+"[^"]*lib/[a-zA-Z0-9_.-]*\.sh"' "$file"
```

Applied to the SUT (`orchestrate-predispatch-review.sh`) and its three fixture-copied
collaborators (`deploy-root-guard.sh`, `state-write.sh`, `task-lock.sh`), this derives:

| Script | Derived `lib/` dependencies |
|---|---|
| `orchestrate-predispatch-review.sh` | `common.sh`, `task-lookup-lib.sh`, `phase-heading-patterns.sh`, `file-scope-overlap.sh` |
| `deploy-root-guard.sh` | (none) |
| `state-write.sh` | `common.sh`, `project-number-inuse.sh` |
| `task-lock.sh` | `common.sh`, `task-lookup-lib.sh`, `file-scope-overlap.sh` |

The union — `common.sh`, `task-lookup-lib.sh`, `phase-heading-patterns.sh`,
`file-scope-overlap.sh`, `project-number-inuse.sh` — is exactly the fixture's current, complete,
green `require_file`/`setup_sandbox()` set. The derivation needed no manual correction to match
reality, confirming the pattern is sufficient for this suite's four scripts without false
negatives (it was deliberately checked against the conditional-source case, the one shape a
naive line-start anchor would have missed).

### Scope sizing relative to task 569's declined general fix

Task 569 declined a *repo-wide* lint tool because, at the time, drift was confirmed nowhere else
in the corpus — building a generic detector then would have been scope creep against a
single-suite defect. That calculus does not transfer unchanged to this dispatch: this record asks
only about *this one suite*, and a suite-scoped guard (assert, at suite-run or preflight time,
that the derived union above is a subset of what the suite's `require_file`/copy list already
names) is proportionate, additive, and does not require touching the other 8+ suites task 569's
research surveyed. It closes the drift path for this one suite's future dependency additions
(the same path that already drifted twice for different libs) without re-opening the repo-wide
scope task 569 explicitly deferred.

## Recommendations

- Treat the dispatch's literal defect claim (scenario 10 red) as **moot** — it is not
  reproducible and was already fixed by task 569. No red-to-green repair work is needed on that
  front; a plan phase should not re-apply the already-landed one-line fix.
- The actionable remainder is scoped to `test-orchestrate-predispatch-review.sh` alone: replace
  (or supplement) its hand-maintained `require_file`/`setup_sandbox()` enumeration with a
  derive-and-assert step, using the validated unanchored regex above over the SUT plus its three
  fixture-copied collaborator scripts, unioned, and diffed against the suite's own declared copy
  set. On any derived name absent from the copy set, fail the suite loudly (preflight `exit 2`,
  matching the suite's existing `require_file` failure convention) rather than silently continuing
  to the kind of hard-to-diagnose downstream failure this defect class has produced twice before.
- Do not widen this into the repo-wide `lint-test-fixture-dependency-drift.sh` tool task 569
  deferred — that remains a separate, larger follow-up candidate (now with one additional
  recurrence as evidence toward eventually justifying it), out of this dispatch's declared scope.
- Add a short regression note/comment at the derive-and-assert call site citing this defect
  class's two prior landings (task 206, task 569) and this record, so a future reader does not
  need to re-discover the recurrence pattern from scratch.

## Decisions

- Confirmed via live execution (not inference) that scenario 10 and the full suite are currently
  green (48/0); this is not an assumption carried from the dispatch's cited evidence.
- Confirmed via `git log` and the archived task 569 summary that the fix commit and its
  verification are real and already merged, not merely claimed.
- Validated the proposed derive regex experimentally against all four fixture-copied scripts
  rather than proposing it speculatively; confirmed it reproduces the current complete set exactly
  and does not under-count the conditional-source shape a naive anchored pattern would miss.

## Risks & Mitigations

- **Risk**: a future new library sourcing idiom (e.g., a function-scoped `source`, or a
  `source`/`.` invoked via a variable holding the whole command rather than a literal path) could
  still evade even the broadened regex. **Mitigation**: the plan phase should keep the
  derive-and-assert step as a floor check (anything the regex finds must be present) rather than
  a ceiling guarantee (absence of a regex match is not proof of completeness) — consistent with
  how `require_file` already behaves today (fails closed on a known-missing name, is silent about
  unknown-unknowns).
- **Risk**: scoping the fix to one suite, as recommended, leaves the identical drift risk live in
  every other fixture suite that hand-enumerates a lib copy list. **Mitigation**: this is the same
  trade-off task 569 made deliberately and disclosed as a follow-up candidate; this record should
  not silently expand scope to cover it, and should instead note the recurrence count increase
  (now 3) for whoever next evaluates building the repo-wide detector.

## Context Extension Recommendations

- none

## Appendix

- Live suite execution: `bash agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh` → `Results: 48 passed, 0 failed`.
- `git log --oneline -- agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh` (fix commit `4c96ccb4f`).
- `grep -n '^source\|^\. '` vs. unanchored `grep -noE '\.\s+"[^"]*lib/[a-zA-Z0-9_.-]*\.sh"|source\s+"[^"]*lib/[a-zA-Z0-9_.-]*\.sh"'` comparison across `orchestrate-predispatch-review.sh`, `deploy-root-guard.sh`, `state-write.sh`, `task-lock.sh`.
- Prior art read in full: `specs/archive/569_repair_stale_fixture_lib_dependency_lists/summaries/`, `specs/archive/206_fix_test_fixtures_missing_task_lookup_lib/reports/` and `/summaries/`.
- Evidence record re-read: `specs/archive/401_cross_repo_source_store_gate_blindness/issues.jsonl`, entry `iss_1793953314830_G6QG5A`.

## Correction: derive-based detector already exists

This section corrects this report's own "Recommendations" conclusion that a derive-based drift
detector "remains a separate, larger follow-up candidate." That conclusion is **superseded**: the
detector was built and gate-wired after this report's prior-art review, by record
`specs/archive/604_fixture_dependency_declaration_drift_lint`, as
`agent-system/extensions/core/scripts/lint/lint-fixture-dependency-declaration.sh`. It derives
each fixture suite's mandatory `lib/` dependency set from the scripts that suite copies — the
same corpus-wide, derive-rather-than-enumerate remedy this report's Findings section scoped to a
single suite — and runs as gate 30 of `verify-deploy.sh`
(`agent-system/extensions/core/scripts/verify-deploy.sh:2840-2853`), registered in
`agent-system/extensions/core/manifest.json:268`, and documented at
`agent-system/extensions/core/context/standards/shell-script-testing.md:118`.

Re-measured live, at plan/implementation time:

- The lint's own suite: `bash agent-system/extensions/core/scripts/tests/test-lint-fixture-dependency-declaration.sh` → `Results: 18 passed, 0 failed`.
- A live-corpus run: `bash agent-system/extensions/core/scripts/lint/lint-fixture-dependency-declaration.sh --verbose` → `Suites selected: 16`, `Total violations: 0`, with `test-orchestrate-predispatch-review.sh` explicitly `[SELECTED]`.

**What survives from this report**: the defect-is-moot finding (scenario 10 is not reproducible);
the validated unanchored regex as a correct independent derivation of this suite's `lib/` set
(it reproduces gate 30's own result for this suite); the floor-check-not-completeness-proof
framing of any such derivation.

**What does not survive**: the "remains a follow-up candidate" availability claim, and the
Recommendations' call to build a suite-local derive-and-assert guard on the strength of that
claim. That guard would duplicate coverage gate 30 already provides for this exact suite, with no
coverage gain — see `specs/510_predispatch_review_test_temp_lib_incomplete/plans/01_fixture-drift-guard-already-discharged.md`
for the plan that acts on this correction instead of the original recommendation.
