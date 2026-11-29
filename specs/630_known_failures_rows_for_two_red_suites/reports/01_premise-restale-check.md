# Research Report: Task #630

**Task**: 630 - Give test-deploy-propagation.sh and test-gate-registry-resolution.sh declared known-failures rows
**Started**: 2026-11-29T00:00:00Z
**Completed**: 2026-11-29T00:00:00Z
**Effort**: small
**Dependencies**: Task 629 (completed)
**Sources/Inputs**: Codebase (direct suite execution, source-store and deployed copies), git history, Gate 8's own `--only` mechanism, specs/state.json
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The dispatch's description was recorded 2026-11-14 (15 days stale) and names two suites as
  currently red: `test-deploy-propagation.sh` (assertions A/B) and
  `test-gate-registry-resolution.sh` (case32, a cascade from gate 29 failing).
- Both claims are now **false**. Direct execution of both suites — source-store copy, deployed
  `.claude/` copy, and via the real Gate 8 mechanism (`run-all.sh --only
  test-deploy-propagation.sh,test-gate-registry-resolution.sh`) — all report full green:
  `11 passed, 0 failed` and `44 passed, 0 failed` respectively, and the real gate wrapper reports
  `2 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 2 total`.
- Each suite was fixed by work that landed **after** this task's description was written, neither
  of which closed this task:
  - `test-deploy-propagation.sh`: task 629 (a declared dependency of this task, status
    `completed`) found assertions A/B already passing — the underlying `scan_all_artifacts`
    allow-list defect had been dead code (no production caller) since the real deploy path was
    consolidated ~3.5 months earlier — and corrected the suite's stale "expected-red" framing to
    match. The suite's header no longer claims expected-red; it explicitly now says "A RED A or B
    is a genuine regression ... investigate it rather than treating it as expected."
  - `test-gate-registry-resolution.sh`: the gate-29 cascade this task names (`verify-deploy.sh
    --only-gate 29` returning non-zero because of `test-typescript-verify.sh`'s fixed-depth
    `REPO_ROOT` walk) was independently fixed by commit `a4e32ff9e` ("core: clear batch-gate
    findings (gate8 suites, gate10 timeout, gate29 lint)", 2026-11-15 — one day after this task's
    recorded description), which gave that file a git-first repo-root resolution. Separately,
    gate 29 is no longer the live registry's max gate (new gates were registered after it, e.g.
    task 581 phase 6's option-rendering lint), so `case32`'s dynamically-derived
    `REGISTRY_MAX`-based probe no longer even touches gate 29 the way the description describes.
- **Recommended approach**: do not add known-failures.txt rows for either suite — both are
  currently green, and the manifest's own header states it is for suites that are actually
  failing ("Advisory, OPTIONAL known-failing baseline manifest"; "a missing ... manifest file
  must never change which suites run"). Adding a row for a passing suite would misrepresent the
  roster and could mask a real future regression by pre-annotating it EXPECTED. This task's
  premise has been overtaken by other work; it should be closed/re-scoped rather than implemented
  as described.

## Context & Scope

The dispatch asked for `known-failures.txt` rows attributing two Gate 8 shell suites' claimed
current redness to their real causes (a design-expected-red defect for suite 1, a cascade from
gate 29 for suite 2), explicitly distinguishing this from the separate seven-suite roster
project. Per the dispatch's own "Recorded Starting Position" section, the description's claims
about external/live state were not independently re-verified at authoring time and needed
re-derivation before scoping work — this research pass performed exactly that re-derivation
before writing any known-failures.txt content.

## Findings

### Codebase Patterns

- `known-failures.txt` (`agent-system/extensions/core/scripts/tests/known-failures.txt`) is
  confirmed to carry zero rows for either `test-deploy-propagation` or
  `test-gate-registry-resolution` (`grep -c` returns 0 for each), matching the dispatch's
  measured claim about the roster itself.
- `run-all.sh` supports a strictly opt-in `--only SUITE[,SUITE,...]` flag that runs exactly the
  named suites and reports the real EXPECTED/NEW tally Gate 8 uses — the authoritative way to
  check this task's acceptance criterion ("a Gate 8 run annotates both EXPECTED rather than
  NEW") without running the full ~1500s battery.

### Suite 1 — test-deploy-propagation.sh

- Current header comment (already edited by task 629) documents Assertions A/B as passing on the
  live deploy path (`manager.load`/`manager.resync_all` -> `loader.copy_category`, which carries
  no allow-list post-filter) and explicitly reframes a red A/B as "a genuine regression ...
  investigate it rather than treating it as expected" — the opposite of "expected-red by design."
- Direct run (source-store path, `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh`):
  `Results: 11 passed, 0 failed`, exit 0.
- Direct run (deployed path, `.claude/scripts/tests/test-deploy-propagation.sh`): identical,
  `11 passed, 0 failed`, exit 0.
- Task 629's own research report (`specs/629_.../reports/01_sync-allow-list-stale-red-framing.md`,
  per its `state.json` artifact summary) independently confirms this: the suite already passed
  11/11 including A/B before that task even started implementing, and the underlying
  `scan_all_artifacts` defect it names is real but has zero production callers (only its own
  `sync_spec.lua` test exercises it) — i.e. a live code-quality finding, not a live suite failure.

### Suite 2 — test-gate-registry-resolution.sh

- Direct run (source-store): `Results: 44 passed, 0 failed`, exit 0.
- Direct run (deployed `.claude/` copy): identical, `44 passed, 0 failed`, exit 0.
- `case32` in the live suite body (`agent-system/extensions/core/scripts/tests/test-gate-registry-resolution.sh`,
  lines ~707-733) probes `--only-gate "$REGISTRY_MAX"`, where `REGISTRY_MAX` is derived live from
  the real gate-registry.data, not a literal `29`. The current live `REGISTRY_MAX` is 32 (gates
  were added after gate 29 was registered — e.g. `task 581 phase 6: build the option-rendering
  lint and wire it as a gate`), so this case no longer exercises gate 29 at all.
- Gate 29 itself (`lint-test-root-resolution.sh`, run via `verify-deploy.sh --only-gate 29`)
  currently reports `[PASS] test-suite root-resolution lint reports no unconditional fixed-depth
  repo-root/extensions-root walk` — `1 check(s), 0 failure(s)`. Running the lint directly
  (`agent-system/extensions/core/scripts/lint/lint-test-root-resolution.sh`) confirms
  `0 violation(s) across 244 file(s)`.
- `git log` on `agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh` shows
  commit `a4e32ff9e` ("core: clear batch-gate findings (gate8 suites, gate10 timeout, gate29
  lint)", 2026-11-15 23:22:04, session `sess_1794813716_d3a8cc`) replaced the file's fixed-depth
  `REPO_ROOT` walk with a git-first resolution, one day after this task's description was
  recorded (2026-11-14 09:49:33Z). This commit is unrelated to this task and to task 629; it did
  not close task 630, 631, or any task — it is an uncredited ad hoc fix.
- Separately, `specs/TODO.md` task 631 ("Replace test-typescript-verify.sh's fixed-depth
  REPO_ROOT walk with a boundary-safe resolver") is still listed `[NOT STARTED]`, even though the
  fix it describes is already present in the live file and the lint it names already passes —
  task 631's own status has not been reconciled against the fix that commit `a4e32ff9e` already
  applied. That reconciliation is outside this task's scope (task 630 only owns
  `known-failures.txt`) but is worth flagging for whoever next touches task 631.

### Gate 8 mechanism confirmation

`run-all.sh --only test-deploy-propagation.sh,test-gate-registry-resolution.sh` (the real Gate 8
code path, narrowed via its own sanctioned `--only` selection flag) reports:

```
[run-all] [PASS] .../test-deploy-propagation.sh
[run-all] [PASS] .../test-gate-registry-resolution.sh

[run-all] 2 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 2 total
```

This is the authoritative, mechanism-level confirmation that a live Gate 8 run reports neither
suite as a failure of any kind today — not NEW, not EXPECTED, because there is no failure to
annotate.

## Decisions

- **No known-failures.txt rows will be added for either suite.** Both suites are currently
  green under direct execution (source-store and deployed copies) and under the real Gate 8
  mechanism (`run-all.sh --only ...`). The manifest's own stated purpose is to annotate
  currently-failing suites as EXPECTED vs. NEW; a row for a passing suite has no referent to
  annotate and would misrepresent the roster — and could actively mask a genuine future
  regression in either suite by having it arrive pre-annotated EXPECTED.
- The re-derivation required by this dispatch's "Recorded Starting Position" section is
  therefore the deciding factor here: the literal measurement the description asked for
  (`grep -c` on known-failures.txt returning 0) is still true, but the implied precondition —
  that the suites are actually failing — is false today, so the acceptance criterion as written
  cannot be satisfied in the way the description intends (there is nothing for a Gate 8 run to
  annotate EXPECTED, because nothing is failing).

## Recommendations

- Do not write any `known-failures.txt` rows for `test-deploy-propagation.sh` or
  `test-gate-registry-resolution.sh`; both are currently green and a row would misrepresent the
  roster (see Decisions).
- Treat this task's premise as superseded rather than implement it literally: record (in the
  plan/implementation phase or directly in task state) that the task is resolved because the
  suites were independently fixed — task 629 for suite 1, commit `a4e32ff9e` for suite 2's
  cascade — not because this task's own acceptance criterion was met as written.
- Separately flag (do not fix under this task's `known-failures.txt`-only file_scope): task 631
  ("Replace test-typescript-verify.sh's fixed-depth REPO_ROOT walk...") is still `[NOT STARTED]`
  in `specs/TODO.md` although its described fix is already live in the file and gate 29/the lint
  already pass. A future pass over task 631 should reconcile its status against commit
  `a4e32ff9e` rather than re-investigate or re-apply an already-applied fix.
- If a maintainer still wants defensive coverage against these suites regressing, prefer
  re-running `run-all.sh --only test-deploy-propagation.sh,test-gate-registry-resolution.sh`
  periodically (or relying on the normal Gate 8 run) over a speculative known-failures.txt row —
  the roster is defined as a record of what IS failing, not a forecast of what might fail again.

## Risks & Mitigations

- **Risk**: closing this task without any code change could look like the task was abandoned
  without resolution. **Mitigation**: this report documents the mechanical re-verification
  (three independent executions plus the real Gate 8 `--only` invocation) that supersedes the
  task's premise; a plan/implementation phase should record the task as resolved-by-external-fix
  rather than implemented, with a pointer to task 629 and commit `a4e32ff9e` as the actual fixing
  work.
- **Risk**: these suites could be intermittently flaky and happened to pass on every check here.
  **Mitigation**: both suites were run twice each (source-store and deployed copies) plus a third
  time via the real gate wrapper, all green; neither suite's own code is described anywhere
  (headers, comments, or TODO.md) as load-sensitive or intermittent, unlike suites that already
  carry `intermittent`/`load-sensitive` known-failures rows (e.g. `test-run-all-parallel.sh`,
  `test-gate-cache-equivalence.sh`) for comparison.
- **Risk**: task 631 remaining `[NOT STARTED]` while its described fix is already live could
  cause a future contributor to re-apply or re-investigate an already-fixed issue. **Mitigation**:
  flagged above in Findings; out of this task's file_scope to fix directly (task 630's file_scope
  is `known-failures.txt` only), so it is surfaced here rather than acted on.

## Context Extension Recommendations

None — this is a meta task whose finding is specific to this task's own premise, not a gap in
`.claude/context/` documentation.

## Appendix

### Search queries / commands used

- `grep -c "test-deploy-propagation" / "test-gate-registry-resolution"` against
  `agent-system/extensions/core/scripts/tests/known-failures.txt`
- Direct execution: `bash agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh`
  and the `.claude/scripts/tests/` deployed copy
- Direct execution: `bash agent-system/extensions/core/scripts/tests/test-gate-registry-resolution.sh`
  and the `.claude/scripts/tests/` deployed copy
- `bash .claude/scripts/verify-deploy.sh --only-gate 29`
- `bash agent-system/extensions/core/scripts/lint/lint-test-root-resolution.sh`
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-deploy-propagation.sh,test-gate-registry-resolution.sh`
- `git log --oneline -- agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh`
- `git show --stat a4e32ff9e`
- `python3` read of `specs/state.json` `active_projects[]` entries for project_number 629 and 630

### References

- `agent-system/extensions/core/scripts/tests/known-failures.txt` (roster, header contract)
- `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` (current header framing)
- `agent-system/extensions/core/scripts/tests/test-gate-registry-resolution.sh` (case32, lines ~707-733)
- `agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh` (current REPO_ROOT resolution)
- `specs/629_sync_lua_two_engine_allow_list_drop/` artifacts (task 629, completed, declared dependency)
- `specs/TODO.md` task 631 entry (unreconciled NOT STARTED status)
- Commit `a4e32ff9e` ("core: clear batch-gate findings (gate8 suites, gate10 timeout, gate29 lint)")
