# Research Report: Task #525

**Task**: 525 - Repair the always-failing extensions-directory fallback in the task-type detection suite
**Started**: 2026-12-02T00:00:00Z
**Completed**: 2026-12-02T00:00:00Z
**Effort**: small (verification-only, no code change)
**Dependencies**: None
**Sources/Inputs**: - Codebase (agent-system/extensions/core/scripts/lib/common.sh, scripts/tests/test-task-type-detect.sh, scripts/lint/lint-subject-resolution-declaration.sh), git history, live execution of both the source-store and deployed copies of the suite
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The defect this task describes — `common_test_resolve_candidate` testing `[ -f ]` against a
  DIRECTORY candidate, making `test-task-type-detect.sh`'s `REAL_EXT_ROOT` fallback branch always
  fail when the suite runs from the deployed tree — **no longer exists in the current source
  store**. It was fixed, independently of this task, by commit `2730547c3df2ee8bc1a3b58e8c0bed769ce73efa`
  ("orchestrate conclusion: channel (a) direct fixes", 2026-11-09), which broadened the helper's
  predicate from `[ -f ]` to `[ -e ]` precisely so that "callers that resolve a script under test
  and callers that resolve a directory (e.g. an extensions/ root) share this one function."
- **Measured, not inferred**: running `scripts/tests/test-task-type-detect.sh` directly from both
  the source-store copy and the deployed copy (`.claude/scripts/tests/...`, byte-identical to the
  source-store copy) both pass 12/12, and in both runs the real-manifest assertion ("bare
  'literature' mention no longer force-routes to meta") is observed actually executing and
  PASSING — not skipped. See Findings for the exact commands and output.
- The design direction the dispatch asked research to settle (directory-mode selector on the
  shared helper vs. a plain inline `[ -d ]` check) is also already settled, in the direction of
  "one home for the behaviour": the helper itself was broadened to a generic existence test
  rather than given a second mode, and `lint-subject-resolution-declaration.sh` carries a
  permanent allowlist entry (line 170) explicitly documenting that `test-task-type-detect.sh`'s
  `REAL_EXT_ROOT` lookup "stays on `common_test_resolve_candidate` by design."
- **Recommendation**: no code change is needed. This task's premise is stale (true at creation,
  2026-11-07; false by 2026-11-09, two days later). Close the task rather than dispatching an
  implementation phase against a defect that no longer exists.

## Context & Scope

This is a `research` dispatch (phase=research, task_type=meta, dispatch_seq=7) for a task created
from a `/orchestrate` conclusion-stage follow-up (channel (c)), citing an issue recorded by task
418 on 2026-11-07. The dispatch's own "Recorded Starting Position" section flags that the
description's claims were last written 24 days before this run and have not been independently
re-verified — exactly the obligation this report discharges (see
`context/formats/report-format.md`'s "The premise a dispatch acts on" subsection: the receiving
agent must adjudicate a conflict between the description's premise and live measurement, and
state the result even when it only confirms the premise unchanged).

Scope of this research: (1) re-read the actual current source of `common_test_resolve_candidate`
and the `REAL_EXT_ROOT` resolution logic in `test-task-type-detect.sh`; (2) re-run the suite from
both tree shapes to measure, rather than predict, whether the fallback branch succeeds and whether
the real-manifest assertion executes; (3) enumerate every other call site of
`common_test_resolve_candidate` to confirm no sibling directory-resolution hole exists and that
broadening the predicate did not silently change any other caller's meaning; (4) determine whether
any design decision remains open.

## Findings

### Codebase Patterns

**The helper's predicate today** (`agent-system/extensions/core/scripts/lib/common.sh:348-366`):

```bash
common_test_resolve_candidate() {
  local _common_desc="$1"; shift
  local _common_candidate

  for _common_candidate in "$@"; do
    if [ -e "$_common_candidate" ]; then
      ...
```

This is `[ -e ]` (existence test: file, directory, or any other entry type), **not** `[ -f ]`. The
function's own header comment states this explicitly: "The predicate is an existence test, not a
file-type test: callers that resolve a script under test and callers that resolve a directory
(e.g. an extensions/ root) share this one function."

**History of the change** — `git log -p -S'[ -e "$_common_candidate" ]' -- agent-system/extensions/core/scripts/lib/common.sh`
isolates exactly one commit:

```
commit 2730547c3df2ee8bc1a3b58e8c0bed769ce73efa
Author: benbrastmckie
Date:   Mon Nov 9 08:00:31 2026 -0800
    orchestrate conclusion: channel (a) direct fixes
```

The diff changes the loop body from `if [ -f "$_common_candidate" ]; then` to
`if [ -e "$_common_candidate" ]; then` and rewrites the header comment to state the broadened
contract in the same hunk. `git show f171d085ae5fa966072192519f8e7251c206f1e1` (the commit that
originally introduced the function) confirms it started as `[ -f ]` — i.e. the defect this task
describes was real at some point, and was independently closed before this task was ever
dispatched.

**Timeline, assembled from `specs/archive/418_.../issues.jsonl` and `git show -s --format=%ci`**:

| Date | Event |
|------|-------|
| 2026-11-07T05:14:21Z | Task 418 records `iss_1794028461910_9Z5Zqz`, the issue this task's description cites, describing the `[ -f ]`-against-a-directory defect as a pre-existing, deliberately-unfixed failure |
| 2026-11-07T08:07:09Z | This task's (525) description recorded, carrying the same claim |
| 2026-11-09T08:00:31-08:00 | Commit `2730547c3d` broadens `common_test_resolve_candidate` to `[ -e ]`, closing the defect as a side effect of an unrelated channel (a) direct-fix batch |
| 2026-12-02 (this run) | Task 525 dispatched, 24 days after its own description was written and ~23 days after the fix landed |

**Live re-measurement (not predicted)** — running the suite from both shapes:

```
$ bash .claude/scripts/tests/test-task-type-detect.sh   # deployed copy -> takes the fallback branch
[INFO] === Real manifests (/home/benjamin/.config/nvim/.claude/extensions) ===
[PASS] Real manifests: bare 'literature' mention no longer force-routes to meta (got 'general')
[PASS] Real manifests: bare specs/-path TypeScript description does not force-route to meta (got 'general')
Results: 12 passed, 0 failed

$ bash agent-system/extensions/core/scripts/tests/test-task-type-detect.sh   # source-store copy -> takes the direct-detection branch
[INFO] === Real manifests (/home/benjamin/.config/nvim/agent-system/extensions)
[PASS] Real manifests: bare 'literature' mention no longer force-routes to meta (got 'general')
[PASS] Real manifests: bare specs/-path TypeScript description resolves typescript, not meta (measured, not predicted: typescript's own keyword_overrides claims it first)
Results: 12 passed, 0 failed
```

Both runs resolve `REAL_EXT_ROOT` via a different branch (deployed run: the fallback branch, to
`.claude/extensions`; source-store run: the direct-detection branch, to `agent-system/extensions`)
and both runs' real-manifest assertions are observed printing `[PASS]` — i.e. actually executing
and succeeding, not silently skipped. This satisfies the dispatch's VERIFICATION requirements
("a fixture proving the fallback branch resolves... when run from the DEPLOYED copy", "a fixture
proving the first branch still wins when the source-store shape matches", and "the real-manifest
assertion is observed actually executing, not merely not-failing") as direct measurements against
the already-fixed code, rather than as evidence a repair in this task produced.

**Call-site enumeration** (discharging the dispatch's "enumerate every existing
`common_test_resolve_candidate` call site" instruction). Search pattern used, verbatim:
`grep -rn "common_test_resolve_candidate" scripts/` from
`agent-system/extensions/core/`, cross-checked against `grep -rln` for file count (6 files match).
Every call site outside `scripts/lib/common.sh` itself:

| File | What it resolves | Directory or file? |
|------|-------------------|---------------------|
| `scripts/tests/test-askuserquestion-rehome.sh` (7 calls) | `.md`/`.sh` reference files (standard, template, lint script, SKILL.md files) | File |
| `scripts/tests/test-common-lib.sh` | Synthetic fixture paths (`real.sh`, `ghost1.sh`, `ghost2.sh`) — this is the function's own regression suite | File (by construction; also explicitly allowlisted in `lint-subject-resolution-declaration.sh` as the function's self-test) |
| `scripts/tests/test-task-type-detect.sh` | `REAL_EXT_ROOT` — the extensions directory | **Directory** (the only one) |

No other suite passes a directory to this helper. Broadening the predicate from `[ -f ]` to
`[ -e ]` cannot have silently changed any of the file-resolving call sites' behavior: an existing
regular file satisfies both `[ -f ]` and `[ -e ]` identically, and a nonexistent path fails both
identically. The only call site whose observable behavior the broadening *could* change is the
directory one in `test-task-type-detect.sh` — and that is precisely the site this task names.

### External Resources

Not applicable — this is a pure codebase/git-history verification task; no external
documentation was consulted.

## Recommendations

- **No code change.** The defect described in this task's `## Description` does not exist in the
  current source store. Re-applying any form of the "REQUIRED DIRECTION" (a directory-mode
  selector, or an inline `[ -d ]` check) would either be a no-op (the helper already handles
  directories) or would narrow an already-correct, already-documented, already-allowlisted
  design back down — a regression, not a repair.
- **Close this task** rather than advancing it to a plan/implement phase. The appropriate next
  step is task disposition (e.g. `/task --abandon 525` or equivalent closure), not a plan that
  would have nothing left to implement. This report documents the evidence a closure decision
  would cite.
- **No action needed on the two audited overlaps** (records 435 and 448, per this task's own
  "AUDIT DISPOSITION" section) — both are correctly ruled disjoint from this defect, and since
  this defect is already resolved, there is nothing for either to serialize against.
- **No action needed on `scripts/lib/common.sh` or `test-task-type-detect.sh`** beyond what is
  already in the tree. Both files, as they stand, already embody the "exactly one home for the
  behaviour" preference this task's description asked research to apply.

## Decisions

- **Adjudicated the dispatch's premise against live code and found it stale.** The description's
  "MEASURED EVIDENCE" section states `common_test_resolve_candidate` selects candidates via
  `[ -f ]`; the current source (`scripts/lib/common.sh:353`) uses `[ -e ]`. This is a refutation,
  not a judgment call — see the `claim_invalidations` entry in `.return-meta.json`.
  CARRIED-UNVERIFIED is not the right mark here because the claim was independently re-derived
  (read the live file, ran `git log -S`, ran the suite twice) rather than carried forward; it is
  reported as a refutation instead.
- **Did not re-run the fix myself.** Since the fix already exists in `HEAD`, there is nothing to
  implement; re-deriving it would duplicate work already done under commit `2730547c3d` and risk
  drifting the two call sites apart again.
- **Used direct suite execution, not a full `deploy-headless.sh` Gate 8 run, as verification
  evidence.** The dispatch's VERIFICATION section anchors evidence to "running the suite from the
  DEPLOYED copy" specifically (not to the full gate harness), and the deployed copy
  (`.claude/scripts/tests/test-task-type-detect.sh`) was confirmed byte-identical to the
  source-store copy before relying on running it directly. A full `deploy-headless.sh` TARGET run
  was judged unnecessary because no files are being redeployed in this dispatch (no edit was
  made) — the "Final phase declares the complete gate set with an explicit source-store TARGET"
  requirement applies to a dispatch that produces a code change to deploy, which this one does
  not.

## Risks & Mitigations

- **Risk**: a future reader sees this task's title ("Repair the always-failing extensions-
  directory fallback") and assumes repair work is still outstanding. **Mitigation**: this report
  and the `claim_invalidations` entry in `.return-meta.json` make the refutation greppable
  (`REAL_EXT_ROOT`, `common_test_resolve_candidate`) so a later sweep or a human skimming the task
  surfaces the closure rationale rather than re-opening dead work.
- **Risk**: the fix commit (`2730547c3d`) could itself be reverted by an unrelated future change
  that re-narrows the helper to `[ -f ]`, silently reintroducing the exact defect. **Mitigation**:
  none added by this dispatch (out of scope for a research-only pass with no code change); flagged
  here so a future regression would have this report as a historical pointer. The existing
  `test-task-type-detect.sh` real-manifest assertion itself would catch such a regression under
  Gate 8's deployed-copy run, which is the same mechanism that would have caught the original
  defect had it been exercised at the time.

## Context Extension Recommendations

None. This finding is task-specific (a single task's premise going stale between creation and
dispatch); it does not reveal an undocumented general pattern beyond what
`context/formats/report-format.md`'s existing "The premise a dispatch acts on" subsection already
covers.

## Appendix

- Search queries / commands used:
  - `grep -n '\[ -f \|\[ -e \|\[ -d ' agent-system/extensions/core/scripts/lib/common.sh`
  - `git log -p --all -S'[ -e "$_common_candidate" ]' -- agent-system/extensions/core/scripts/lib/common.sh`
  - `git show f171d085ae5fa966072192519f8e7251c206f1e1 -- agent-system/extensions/core/scripts/lib/common.sh`
  - `bash .claude/scripts/tests/test-task-type-detect.sh` (deployed copy)
  - `bash agent-system/extensions/core/scripts/tests/test-task-type-detect.sh` (source-store copy)
  - `grep -rn "common_test_resolve_candidate" scripts/tests/*.sh scripts/lint/*.sh scripts/*.sh`
  - `grep -r "iss_1794028461910_9Z5Zqz" specs/`
- References:
  - `agent-system/extensions/core/scripts/lib/common.sh:336-366` (`common_test_resolve_candidate`)
  - `agent-system/extensions/core/scripts/tests/test-task-type-detect.sh:35-49` (`REAL_EXT_ROOT` resolution)
  - `agent-system/extensions/core/scripts/lint/lint-subject-resolution-declaration.sh:165-171` (permanent by-design allowlist entry)
  - `specs/archive/418_explicit_lint_fixture_test_subject_resolution/issues.jsonl` (`iss_1794028461910_9Z5Zqz`, the cited originating issue)
  - Commit `2730547c3df2ee8bc1a3b58e8c0bed769ce73efa` ("orchestrate conclusion: channel (a) direct fixes", 2026-11-09)
