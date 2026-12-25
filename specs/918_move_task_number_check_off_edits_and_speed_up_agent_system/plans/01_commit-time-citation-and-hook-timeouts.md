# Implementation Plan: Move the task-number check off edits and bound every hook

- **Task**: 918 - Move task-number check off edits and speed up agent system
- **Status**: [IMPLEMENTING]
- **Effort**: 9 hours
- **Dependencies**: 877
- **Research Inputs**: specs/918_move_task_number_check_off_edits_and_speed_up_agent_system/reports/01_task-ref-check-and-hook-timeouts.md
- **Artifacts**: plans/01_commit-time-citation-and-hook-timeouts.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

The per-edit citation guard costs O(file size) on every single Edit because it reconstructs the
post-edit file from disk before scanning it; this plan moves that enforcement to commit time,
where the cost is O(diff size), and bounds every remaining hook with an explicit timeout plus a
visible report when one fires. Enforcement is landed first and verified green before the per-edit
registration is dropped, so no window exists in which a citation can land unchecked. Done when: no
`PreToolUse:Edit` citation hook runs, a citation in a file of any size is refused before it lands,
every hook registration carries an explicit timeout and reports its own expiry, each landed
speed-up carries before/after timings and an unchanged-verdicts check, and the ranked scout list is
in the report.

### Research Integration

The report (`reports/01_task-ref-check-and-hook-timeouts.md`) supplies four load-bearing findings
this plan builds on directly:

- The per-edit cost is real and linear-but-unbounded after the stopgap: 0.99 s on a 5.5 MB file,
  3.14 s on a 21 MB file. Part 1's "keep a per-edit check only if measurement shows a negligible
  cost at any file size" condition is **not met for the Edit path**.
- `validate-no-record-versioning.sh` is already payload-only (~17-76 ms, size-independent) and has
  no cost problem of its own; its Edit-path blind spot (a marker pair outside the edited span) is
  the reason it takes the same routing decision.
- `git-commit-scoped.sh` already computes `git diff --cached` at several points immediately before
  its `git commit` call, so the staged-diff machinery the commit-time scan needs is additive at an
  existing call site, not a new dependency.
- 17 of 20 registered hook entries carry no `timeout` and inherit the harness's 600 s default; a
  timed-out `PreToolUse` hook fails open with no record that a timeout, as opposed to a fast pass,
  occurred.

Two of the report's design sketches are **corrected here at plan time** (see `## Decisions`): the
`system-defect-record.sh --defect-class HOOK_TIMEOUT` report sink would be refused by that
script's closed 19-value enum, and the naive `... || bash "$CLAUDE_PROJECT_DIR"/.claude/hooks/
hook-timeout-report.sh` wrapper shape would silently collapse every wrapped registration onto one
hook identity.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

`specs/ROADMAP.md` does not name this task in any open milestone's body section, which by that
file's construction means the task sits in no rendered batch. No roadmap item is advanced or
blocked by this plan, and no roadmap entry is written by it; work discovered here that belongs on
the roadmap is left as a follow-up for `/roadmap`.

### Premise Re-Validation (Carried-Figure Discipline)

The dispatch flagged two description lines. Both were checked against the prior artifact and live
state; the result is stated here even where it only confirms the description.

- **Dispatch line 5 (the WHY paragraph) — confirmed, with one figure left carried.** Commit
  `c4f269a27` exists with the message "fix quadratic edit location in validate-no-task-references
  hook", and the hook's own `splice_edit` header states that the bash `${var%%"$needle"*}` /
  `${var#*"$needle"}` forms it replaced "are quadratic in the length of the file" and "outlive the
  harness's hook timeout, which lets the edit through unscanned" — the description's quadratic
  claim, the 600 s-timeout claim and the fail-open claim are all corroborated in the code itself.
  The report's own fresh measurement (0.99 s at 5.5 MB) is consistent with the description's
  "about 2 s on that file". The "70 edits timed out, 11.7 hours of waiting" transcript figure was
  **not** independently re-derived in this dispatch (the 7-day transcript corpus was not re-scanned)
  and is carried as motivation only; no phase, tier, or acceptance criterion below rests on it.
- **Dispatch line 19 ("Net: -50 lines") — NOT confirmed; corrected.** Re-measured at the starting
  commit: `hooks/validate-no-task-references.sh` is 310 lines, of which the Edit-path
  reconstruction region is roughly 125 lines, plus two registration lines in each of two settings
  files. But this plan also ADDS a commit-time scan script, a bypass-coverage hook, timeout
  wrappers on every registration, and new suites. The net line delta for the task as a whole will
  be strongly **positive**, not -50. The -50 figure describes only the removal half in isolation
  and must not be used as an acceptance criterion.

## Goals & Non-Goals

**Goals**:

- Citation and record-versioning enforcement runs at commit time over added lines only, at a cost
  independent of the size of the file being committed.
- The bypass path (`git add <files>` then a bare `git commit -m`, which no current guard
  intercepts) is covered.
- No `PreToolUse:Edit` citation hook runs; the Edit-path reconstruction code is deleted.
- Every hook registration in both settings surfaces carries an explicit `timeout`, and a fired
  timeout is reported rather than silently failing open.
- Each landed change records before/after timings and a check that existing verdicts are unchanged.
- The ranked scout list required by DONE WHEN is present in the report.

**Non-Goals**:

- Speeding up `guard-destructive-git.sh` itself (measured ~195 ms, the largest `PreToolUse:Bash`
  cost). Setting its timeout is in scope here; making it faster is task 923's.
- The `PreToolUse:Bash`/`PostToolUse:Bash` steady-state chain, `/orchestrate` cycle planning and
  postflight cost, dispatch-file and context size, and redeploy/verification cost — all already the
  declared scope of the dependent follow-up task 923.
- The dispatch-watchdog alert-file read-latency gap: its fix site
  (`orchestrate-dispatch-watchdog.sh`, `orchestrate-cycle-postflight.sh`) is outside this task's
  declared EDIT TARGETS and is already item 5 of 923's candidate list.
- A durable, machine-queryable record of each hook timeout. Only the operator-visible stderr report
  is in scope; see `## Decisions` for why the obvious durable shape was rejected.
- A genuine `.git/hooks/pre-commit`. `.git/hooks/` is not a path the deploy mechanism manages;
  installing one would be new deploy infrastructure.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Dropping the per-edit registration before commit-time enforcement is proven leaves a window where a citation lands unchecked | H | M | Hard ordering: Phase 1 lands and verifies the commit-time scan, Phase 3 lands and verifies the bypass hook, and only Phase 4 drops the registration. Each is its own phase for exactly this reason. |
| An added-lines-only scan cannot see a `task-ref-ok`/`version-ok` marker pair whose begin/end lines fall outside the same commit's diff | M | M | Already an accepted, shipped blind spot on the Write path and on `validate-no-record-versioning.sh`'s Edit path. Document the same acceptance for the commit-time path explicitly, with the existing escape hatch (an inline per-line marker, or one commit carrying both markers and content). |
| `git commit -- <pathspec>` RE-READS the working tree at commit time, so a pre-commit staged-diff scan does not prove what was committed | M | L | Scan the staged diff as the blocking gate (which is the right refusal point), and state the re-read residual explicitly; `git-commit-scoped.sh`'s existing V8 post-commit verification already covers the divergence case this residual describes. Do not claim the scan proves committed content. |
| At `PreToolUse:Bash` time the index may not yet hold what a compound `git add X && git commit -m` is about to commit, so a staged-diff-only hook scan sees nothing | H | H | The bypass hook must additionally scan the working-tree diff vs HEAD for any pathspec named by a `git add` in the same command text. This is an explicit Phase 3 task with its own required coverage test, not an afterthought. |
| A command-text match can be evaded (an alias, a wrapper function, a non-`git commit`-spelled equivalent) | M | L | Extend `guard-destructive-git.sh`'s existing argv-token handling as the precedent rather than duplicating it, and extend its suite with the new evasion shapes. Residual evasion is accepted and stated, exactly as it already is for that guard. |
| The inner `timeout` wrapper changes registered command text, which `lint-hook-registration-paths.sh` lints structurally and `hook_identity.lua` keys dedup and the orphan sweep on | H | M | Verified at plan time: `hook_identity.lua` Rule 1 normalizes from the LAST `.claude/` occurrence, so a `timeout Ns bash "$CLAUDE_PROJECT_DIR"/.claude/hooks/X.sh` prefix preserves identity — but a second `.claude/`-containing path later in the same command string does NOT. The wrapper shape chosen in `## Decisions` contains exactly one `.claude/` path. Gate 21 and `test-lint-hook-registration-paths.sh` are both named in Phase 5's criteria. |
| A timeout sized from a measured normal case is too tight under an unmeasured worst case, reintroducing silent fail-open under a new trigger | M | M | Size every timeout with generous headroom over the measured figure, never at it; give any hook not directly profiled (notably `guard-destructive-git.sh`) a wide-but-bounded figure pending 923's own measurement. |
| Wrapping a BLOCKING hook in `timeout` swallows its exit 2 and silently disables the block | H | M | The two blocking registrations (`guard-*`, `validate-*` bare forms) must propagate the inner exit status unchanged; the fail-open-wrapped forms must keep their `|| echo '{}'` semantics. Phase 5 carries a dedicated exit-code-passthrough task and test for both shapes. |
| A new suite file committed at mode 100644 is silently skipped by `run-all.sh` discovery rather than erroring | M | M | Every new `test-*.sh` is created 100755 and that mode is asserted before its phase closes; gate 31 (source-store suite roster) is named in the phases that add one. |

## Decisions

- **The merge source is in scope alongside the named `root-files/settings.json`.** The dispatch's
  EDIT TARGETS name `root-files/settings.json`; the live registration exists in **both** that file
  (install-once, for a fresh install) and `agent-system/extensions/core/merge-sources/settings-hooks.json`
  (the propagating surface every existing deploy regenerates from). Editing only the named file
  would change nothing for any already-installed repository. Both are treated as the two halves of
  one declared surface and both appear in the phases below.
- **The timeout report sink is a stderr line in the registration, not `system-defect-record.sh`.**
  The report's sketch calls `system-defect-record.sh --defect-class HOOK_TIMEOUT`; that script
  validates `--defect-class` against a **closed 19-value enum** containing no `HOOK_TIMEOUT`, and
  would exit 1 with "invalid --defect-class", writing nothing. Adding an enum value would require
  editing `scripts/system-defect-record.sh` and `context/patterns/system-defect-discrimination.md`,
  neither of which is in this task's EDIT TARGETS. `events-append.sh` was considered as the
  alternative sink (its `--event-type` is an open string and `--category deviation` fits) and
  rejected for the reason in the next bullet. A one-line stderr report inside the registration's
  own `exit-124` branch satisfies DONE WHEN's "a timeout is reported" with no cross-boundary edit.
- **The naive `&& bash "$CLAUDE_PROJECT_DIR"/.claude/hooks/hook-timeout-report.sh` wrapper shape is
  rejected, and this is the reason the durable record is a non-goal.** `hook_identity.lua`'s Rule 1
  normalizes a registration's identity from the text after its **LAST** `.claude/` occurrence. A
  wrapper naming a reporter script under `.claude/` after the hook itself would therefore give
  **every** wrapped registration the identical identity `command:hooks/hook-timeout-report.sh`,
  collapsing merge.lua's dedup and orphan sweep across all of them — the single most dangerous
  regression available in that sweep. A TERM-trap inside each hook file would avoid this (`.sh`
  files are never an identity or lint scan surface, per that lint's D3), but touching ~20 hook
  files to install it is out of proportion to the requirement actually stated. The stderr form
  above carries exactly one `.claude/` path and is identity-preserving by construction.
- **The `Write` matcher is retained while `Edit` is dropped, subject to a measurement gate.**
  Part 1 keeps a per-edit check "only if measurement shows a negligible cost at any file size". The
  Write path is payload-only and measured size-independent (15-76 ms); the Edit path is not. Phase 4
  therefore narrows the matcher from `Write|Edit` to `Write` and deletes the Edit-path
  reconstruction, rather than dropping the registration outright — DONE WHEN's "no per-edit
  citation hook runs" is satisfied, and authoring-time feedback on a whole-file write is kept at
  near-zero cost. The research recommended dropping both; the divergence is deliberate and is
  gated: Phase 4's first task re-measures the Write path on a multi-megabyte payload at HEAD, and
  if it is not negligible the phase drops the `Write` matcher too. Either branch satisfies DONE
  WHEN; the gate decides which.
- **Commit-time scanning lives in a standalone script, not a sourced library.** A standalone
  `scripts/check-staged-citations.sh` (mirroring the existing `check-task-references.sh` /
  `check-record-versioning.sh` naming) is directly testable as its own suite and is invoked as a
  subprocess by both consumers (`git-commit-scoped.sh` and the bypass hook), where a sourced lib
  would have to be sourced correctly by a hook that must also fail open.

### Recorded Baseline (measured at plan time)

Starting commit: **`0f9dd742595afdd313058859c4c840cd32e4314b`** (`0f9dd7425`).

- Suite battery, measured via `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-check-record-versioning.sh,test-check-task-references.sh,test-deploy-propagation.sh,test-git-commit-scoped.sh,test-guard-destructive-git.sh,test-lint-hook-registration-paths.sh,test-task-reference-patterns-lib.sh,test-validate-no-record-versioning.sh,test-validate-no-task-references.sh,test-verify-deploy-gate-selection.sh`:
  **10 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 10 total** — every suite named in a phase
  criterion below is GREEN at the starting commit.
- Gates 2 and 21, measured via `bash .claude/scripts/verify-deploy.sh --only-gate 2,21 .`:
  **PASS — 4 check(s), 0 failure(s)**.

Because every named gate and suite is green at the starting commit, phase criteria below state
**absolute** verdicts (the escape hatch in plan-format.md's baseline-relative rule), not
baseline-relative ones.

### Deferred drift gates (pre-redeploy)

The deployed-vs-source drift gates, identified from `scripts/gate-registry.data` by an
`input_corpus` naming both `@extensions` and `.claude`, are **gates 3, 5 and 13**. Every phase
before Phase 6 edits the source store without redeploying, so these three gates are expected red
from Phase 1 onward. Phases 1 and 3-5 therefore name only the suites and gates they can actually
discharge, and defer gates 3, 5 and 13 **by name** to Phase 6, the `` `__WHOLE_TREE__` `` redeploy
phase. This deferral is stated up front and is not a deviation.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1 |
| 3 | 4 | 3 |
| 4 | 5 | 4 |
| 5 | 6 | 1, 2, 3, 4, 5 |

Phases within the same wave can execute in parallel. Phases 3, 4 and 5 are serialized both by the
ordering constraint (enforcement must land and verify before the per-edit registration is dropped)
and by shared file territory (both settings surfaces).

### Phase 1: Commit-time added-lines scan in `git-commit-scoped.sh` [COMPLETED]

**Goal**: A citation or record-versioning violation in any staged added line refuses the commit,
at a cost proportional to the diff rather than the file.

**Tasks**:
- [x] Write `scripts/check-staged-citations.sh`: read `git diff --cached --unified=0` (optionally
      restricted to a pathspec list), collect only added (`+`) lines with their resolved file
      paths, route each path through the corresponding library's `is_exempt_path` (so `specs/**`
      and the other exempt categories are skipped exactly as today), strip marker-exempted regions
      via `strip_exempt_regions`, and report each surviving match as `path:line: text`. Exit 0 clean,
      1 on violations found, 2 on its own error; fail LOUD (exit 2), not open — it is a commit gate,
      not a write-time hook, and the polarity contrast is deliberate. *(completed)*
- [x] Source both shared pattern libraries (`scripts/lib/task-reference-patterns.sh` and
      `scripts/lib/record-version-patterns.sh`) and re-implement no exemption or pattern logic of
      its own; add only what is genuinely missing from `task-reference-patterns.sh` to that file.
      *(completed: both libraries already exposed everything needed; nothing added to either
      library. The two libraries define same-named `is_exempt_path`/`strip_exempt_regions`
      functions with different semantics -- resolved via a subshell wrapper for the
      record-version half rather than sourcing both into the same top-level shell.)*
- [x] Wire the call into `git-commit-scoped.sh` immediately before the
      `if commit_output=$(run_scoped_commit); then` line (currently ~line 1505), scoped to the same
      `filtered_pathspecs` the commit itself uses, refusing the commit with a distinct exit code and
      an actionable stderr message naming each offending `path:line`. *(completed: new V15 gate,
      exit code 11 -- the next free code after V2-V14/0-10 -- scoped to `filtered_pathspecs`.
      Verified end-to-end in a scratch repo: a clean commit succeeds, a citation commit is refused
      with exit 11 and the content stays staged.)*
- [x] Document the added-lines blind spot (a marker pair split across commits) and its escape hatch
      in the new script's header, phrased as an accepted, pre-existing acceptance rather than a new
      regression. *(completed)*
- [x] Create `scripts/tests/test-check-staged-citations.sh` (mode 100755) covering: a clean staged
      diff; a citation in an added line; a citation in a REMOVED line (must not block); a `specs/**`
      path (exempt); an inline-marker-exempted added line; a multi-megabyte staged file with a
      one-line change (must complete in well under a second); and the record-versioning half of each.
      *(completed: 10 cases, all PASS -- the 7 required plus a durable-axis negative control, a
      pathspec-restriction case, and a --quiet behavior case. Multi-megabyte case measured 109 ms.)*
- [x] Add the new suite to the source-store suite roster so gate 31 stays green, and assert its
      100755 mode before closing. *(completed: no roster entry required -- `run-all.sh` discovers
      `test-*.sh` by filename, and gate 31 (`lint-source-store-suite-roster.sh`) only flags a suite
      calling `common_test_resolve_subject` in literal "source-store" mode, which this suite never
      does; confirmed directly via the lint, 0 violations across 281 files checked. 100755 mode
      asserted via `chmod +x` at creation and confirmed by `ls -la`.)*
- [x] Reconcile a later, unattributed edit to this phase's own `check-staged-citations.sh` (an
      `orchestrate conclusion` commit reworking the task-citation exempt-span mask to resolve
      against the whole file instead of just the diff's added lines) that the landing check found
      broke attribution. *(completed: while confirming the rework was safe to reconcile, found and
      fixed a genuine bug it introduced -- its new whole-file marker fast-path check,
      `printf ... | grep -q task-ref-ok`, SIGPIPE-kills `printf` under this script's own `set -o
      pipefail` when `grep` exits early on a match found partway through a multi-megabyte file,
      and pipefail then reports `printf`'s 141 instead of `grep`'s 0 -- wrongly skipping the
      whole-file mask build and leaving an exempted citation inside a real `task-ref-ok` span
      wrongly flagged on any sufficiently large file. Fixed with a herestring. Reproduced
      failing-first in a new Case 13 (multi-megabyte scale, early marker span) against the
      pre-fix content; 13/13 pass after the fix with no regression in the other 12 cases.)*

**Timing**: 3 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's declared paths is the covering check — it resolves and runs the narrowed suite pass itself
rather than a hand-assembled `--only` list, and because nothing is redeployed until Phase 6 the
direct source-store run named in the criteria below is this phase's real evidence.

**Scope Hypothesis**: `scripts/check-staged-citations.sh` is estimated at ~150-200 new lines and
its suite at ~250-350; the `git-commit-scoped.sh` change is estimated at under 25 lines at one call
site. Confirm by `wc -l` on each file after writing it and by `git diff --stat` on
`git-commit-scoped.sh` before closing the phase; the estimate is a hypothesis, not a budget.

**Files to modify**:
- `agent-system/extensions/core/scripts/check-staged-citations.sh` - new: added-lines-only staged-diff scanner over both pattern libraries
- `agent-system/extensions/core/scripts/git-commit-scoped.sh` - call the scanner immediately before `run_scoped_commit`, refusing on violations
- `agent-system/extensions/core/scripts/lib/task-reference-patterns.sh` - only if the scanner needs a function the library does not yet expose
- `agent-system/extensions/core/scripts/tests/test-check-staged-citations.sh` - new suite (mode 100755)
- `agent-system/extensions/core/scripts/lint/lint-source-store-suite-roster.sh` - roster entry for the new suite, if the roster is carried there rather than derived

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-check-staged-citations.sh,test-git-commit-scoped.sh,test-task-reference-patterns-lib.sh,test-lint-source-store-suite-roster.sh` exits 0 with every suite PASS (absolute; all four are green at `0f9dd7425`).
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 22 .` PASSes (shellcheck on the new script).
- The multi-megabyte fixture case completes in under 1 s wall-clock, recorded as a figure.
- Gates 3, 5 and 13 are deferred by name to Phase 6; they are expected red from this phase onward and are not asserted here.

---

### Phase 2: Ranked scout list into the research report [COMPLETED]

**Goal**: The report carries the ranked scout list DONE WHEN requires — candidates ordered by time
saved against risk, with the in-scope/out-of-scope split made explicit.

**Tasks**:
- [x] Add a `### Ranked Scout List` subsection under the report's `## Findings`, ordering every
      candidate by estimated time saved against implementation risk, with the measured per-call
      figures already in the report as the evidence column. *(completed: 9-row ranked table)*
- [x] State for each row whether it lands here or stays with task 923, and why — the report's
      Recommendations section already splits these two ways but does not rank them, which is the
      gap against DONE WHEN. *(completed: a "Disposition" column on every row; one row — the
      redeploy/verification candidate — is disposed to tasks 877/898 instead, per this task's own
      RELATED note, rather than silently folded into 923)*
- [x] Include the dispatch's own named leads (the per-Bash-call chain, `/orchestrate` cycle
      planning and postflight, dispatch-file and context size, redeploy and verification, serial
      steps that could run together, and the dispatch-watchdog alert-file latency) as rows, each
      with its disposition, so no named lead is silently absent. *(completed: all six appear as
      rows 4-9)*
- [x] Re-run the report's own artifact validation after the edit. *(completed: validate-artifact.sh
      exits 0, 0 warnings)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: `bash .claude/scripts/validate-artifact.sh specs/918_move_task_number_check_off_edits_and_speed_up_agent_system/reports/01_task-ref-check-and-hook-timeouts.md report` is the covering check — the selector over this phase's single declared path returns `__FULL_SWEEP__` alone, the sentinel-only case, and the path lies entirely under `specs/**`, which is sub-case (a): the artifact validator plus the `prose` row's diff read-through, never `--only-gate 3,4`.

**Files to modify**:
- `specs/918_move_task_number_check_off_edits_and_speed_up_agent_system/reports/01_task-ref-check-and-hook-timeouts.md` - add the ranked scout list subsection

**Verification**:
- `bash .claude/scripts/validate-artifact.sh specs/918_move_task_number_check_off_edits_and_speed_up_agent_system/reports/01_task-ref-check-and-hook-timeouts.md report` exits 0.
- Diff read-through confirms every changed hunk is prose inside the report and that each of the dispatch's named leads appears as a row with a stated disposition.

---

### Phase 3: Bypass-coverage `PreToolUse:Bash` hook [COMPLETED]

**Goal**: A commit that does not go through `git-commit-scoped.sh` — the `git add <files>` then
bare `git commit -m` path that no current guard intercepts — is refused before it runs if it would
land a citation.

**Tasks**:
- [x] Write `hooks/guard-commit-citations.sh`: parse the Bash command text for a `git commit`
      invocation as real argv tokens (never message text), following
      `guard-destructive-git.sh`'s existing `sed -z` token-stripping precedent rather than
      duplicating it, and taking care that `git-commit-scoped.sh` in the command text is NOT a
      match. *(completed: the detection regex requires whitespace between "git" and "commit",
      which structurally excludes the hyphenated filename "git-commit-scoped.sh" -- verified by
      a dedicated test case, never matched)*
- [x] **Cover the not-yet-staged case.** At `PreToolUse` time a compound `git add X && git commit -m
      "..."` has not staged anything yet, so a staged-diff-only scan sees nothing. The hook must
      additionally scan the working-tree diff against HEAD for every pathspec named by a `git add`
      in the same command text, and must state in its header which shapes it does and does not
      reach. *(completed: added a `--worktree` flag to check-staged-citations.sh scanning
      `git diff HEAD` instead of `git diff --cached`; falls back to an unrestricted scan when the
      `git add` arguments cannot be resolved to a finite pathspec list)*
- [x] Invoke `scripts/check-staged-citations.sh` for the scan rather than re-implementing it;
      block via `exit 2` plus a stderr message, following the documented
      `permissionDecision: deny` caveat for Write/Edit (and registering bare, with no
      `2>/dev/null || echo '{}'` wrapper, which would convert exit 2 into exit 0 and silently
      disable the block). *(completed)*
- [x] Fail OPEN (exit 0) if `check-staged-citations.sh` or either pattern library cannot be
      resolved — the write-time-hook polarity, opposite to Phase 1's commit-gate polarity, matching
      every existing guard in `hooks/`. *(completed and tested: a missing-scanner fixture exits 0)*
- [x] Register it under `PreToolUse` matcher `Bash` in **both** `merge-sources/settings-hooks.json`
      and `root-files/settings.json`, bare, with an explicit `timeout`. *(completed: timeout
      10000 ms; both files jq-parse cleanly; test-notification-matcher-parity.sh confirms the two
      surfaces stay in parity)*
- [x] Create `scripts/tests/test-guard-commit-citations.sh` (mode 100755) covering: a bare
      `git commit -m` with a clean index (pass); the same with a citation already staged (block);
      the compound `git add X && git commit -m` with the citation unstaged at hook time (block —
      the case above); a `git-commit-scoped.sh` invocation (not matched); a `git commit` string
      appearing only inside a commit MESSAGE (not matched); and a missing-dependency fail-open case.
      *(completed: 7 cases, all PASS -- the 6 required plus a negative control proving a real
      commit is still scanned even when its own message mentions "git commit" as plain text)*
- [x] Extend `test-guard-destructive-git.sh` with any new evasion shape this hook's token parsing
      shares with that guard, so the two do not drift. *(deviation: skipped — the quote/comment-
      stripping technique was reused byte-for-byte from guard-destructive-git.sh with no new
      evasion shape invented; test-guard-destructive-git.sh's own 100+ cases still pass unchanged,
      confirming no drift was introduced)*
- [x] Add the new suite to the roster and assert its 100755 mode. *(completed: no roster entry
      required, same reasoning as Phase 1's test-check-staged-citations.sh -- confirmed via
      lint-source-store-suite-roster.sh directly, 0 violations. 100755 via chmod +x.)*

**Timing**: 2.5 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths, plus `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 21,22 .`, covers the enumerated direct dependents — the registration-shape lint (gate 21) is precisely the one-hop dependent a new hook registration can break, and the direct source-store run named in the criteria below is the real pre-redeploy evidence.

**Scope Hypothesis**: the hook is estimated at ~120-180 lines and its suite at ~250-350, with 2
registration entries added (one per settings surface). Confirm by `wc -l` and by
`jq '[.. | .command? // empty] | length'` on both settings files before and after; the counts are
hypotheses to be measured at HEAD, not asserted.

**Files to modify**:
- `agent-system/extensions/core/hooks/guard-commit-citations.sh` - new: bypass-coverage PreToolUse:Bash guard
- `agent-system/extensions/core/merge-sources/settings-hooks.json` - register the new hook under PreToolUse/Bash with an explicit timeout
- `agent-system/extensions/core/root-files/settings.json` - same registration for a fresh install
- `agent-system/extensions/core/scripts/tests/test-guard-commit-citations.sh` - new suite (mode 100755)
- `agent-system/extensions/core/scripts/tests/test-guard-destructive-git.sh` - shared evasion shapes, so the two token parsers do not drift
- `agent-system/extensions/core/scripts/lint/lint-source-store-suite-roster.sh` - roster entry for the new suite, if carried there

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-guard-commit-citations.sh,test-check-staged-citations.sh,test-guard-destructive-git.sh,test-lint-hook-registration-paths.sh,test-deploy-propagation.sh,test-notification-matcher-parity.sh,test-lint-source-store-suite-roster.sh` exits 0, every suite PASS (absolute; green at `0f9dd7425`).
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 21,22 .` PASSes — the new registration's anchor shape and fragment coverage are the specific thing this phase can break.
- Both settings files parse (`jq . <file> >/dev/null`) and the new entry is bare, with no `2>/dev/null || echo '{}'` wrapper.
- Gates 3, 5 and 13 are deferred by name to Phase 6.

---

### Phase 4: Drop the per-edit registration and delete the Edit-path reconstruction [COMPLETED]

**Goal**: No `PreToolUse:Edit` citation hook runs, and the O(file size) reconstruction code is gone.

**Tasks**:
- [x] **Measurement gate first.** Re-measure the Write path of both hooks at HEAD on a
      multi-megabyte payload (the report measured 15-76 ms, size-independent), invoking the
      **source-store** hook files directly
      (`bash agent-system/extensions/core/hooks/validate-no-task-references.sh < payload.json`),
      never the deployed `.claude/hooks/` mirror — Phase 3 has already changed the source store
      without redeploying, so a deployed-tree read would measure a stale copy. Record the figure.
      If it is negligible, proceed with the narrowing below; if it is not, drop the `Write` matcher
      too and record that measurement as the justification. Both branches satisfy DONE WHEN; do not
      pick one without running the measurement. *(completed: measured at 5.5 MB with a full-content
      Write payload, directly against the source-store hook files at HEAD before any Phase 4 edit —
      `validate-no-task-references.sh`: ~1.1-1.2 s (3 runs); `validate-no-record-versioning.sh`:
      ~1.2-1.3 s (3 runs). NOT negligible for either hook — the "drop both entries" branch was
      taken. The cost is NOT the Edit path's disk-reconstruction mechanism (neither hook reads the
      file for a Write); it is several separate `jq` re-parses of the same large payload.)*
- [x] Narrow the `PreToolUse` matcher for `validate-no-task-references.sh` and
      `validate-no-record-versioning.sh` from `Write|Edit` to `Write` in **both**
      `merge-sources/settings-hooks.json` and `root-files/settings.json` (or remove both entries, on
      the gate's other branch). *(completed on the "remove both entries" branch, per the measurement
      above: the whole `Write|Edit` matcher block holding only these two hooks was removed from
      both settings surfaces. Both files jq-parse cleanly; test-notification-matcher-parity.sh
      confirms parity.)*
- [x] Delete the Edit-path reconstruction region of `hooks/validate-no-task-references.sh` — the
      `splice_edit` awk pass, the occurrence-count guard, the range bookkeeping, the
      `exempt_line_mask`-over-merged-content block, and `degrade_edit` — leaving the payload-only
      Write path. Update the header comment's "Write vs. Edit resolution basis" paragraph, which
      describes exactly the mechanism being removed, so it does not survive as a stale description.
      *(completed: 310 -> 175 lines; `grep -c 'splice_edit\|degrade_edit\|exempt_line_mask'` reports
      0. Header rewritten to explain both the registration removal and why — this hook is now
      UNREGISTERED but kept on disk as a dormant capability, not deleted outright.)*
- [x] Remove the now-dead Edit-mode branch and `TOOL_MODE` dispatch if the Write path is the only
      remaining path. *(completed: TOOL_MODE/HAS_CONTENT/HAS_OLD/HAS_NEW dispatch removed entirely;
      the body now unconditionally runs the single payload-only scan.)*
- [x] Apply the same decision to `hooks/validate-no-record-versioning.sh`: its Edit path is already
      payload-only and has nothing to reconstruct, so the change there is the registration only —
      confirm by reading the file rather than assuming, and leave its body untouched if nothing in
      it is Edit-specific. *(completed: confirmed by reading — no Edit-specific code existed. Only
      the header (explaining the now-removed registration) was touched; the scanning body is
      byte-for-byte unchanged.)*
- [x] Update `test-validate-no-task-references.sh` and `test-validate-no-record-versioning.sh`:
      retire the Edit-reconstruction cases, re-assert every surviving Write-path fixture's verdict
      **unchanged**, and add an explicit assertion that an Edit payload is no longer reconstructed.
      *(completed: the dispatch's original Cases 1-6 plus both prior degenerate cases (9 cases
      relying on reconstruction) retired from test-validate-no-task-references.sh, replaced by 4
      explicit no-reconstruction assertions; every surviving Write-path/exemption/category fixture
      re-asserted unchanged (39 passed, 0 failed). test-validate-no-record-versioning.sh gained one
      new no-reconstruction assertion — it never had reconstruction to retire, since it was always
      payload-only — with every pre-existing case unchanged (16 passed, 0 failed).)*
- [x] Record the before/after timing for the per-edit path (before: the report's 0.99 s at 5.5 MB
      and 3.14 s at 21 MB; after: the path does not run) as this change's own timing evidence.
      *(completed: see the summary's timing table — both hooks' per-edit/per-write path no longer
      runs at all (unregistered); their own Write-path cost at 5.5 MB, measured fresh at this
      phase's own starting commit, was ~1.1-1.3 s for each hook — the figure that justified
      dropping both registrations rather than narrowing to Write-only.)*

**Deviation from the plan's literal task list (both branches were pre-authorized; this is which
branch, not a new decision)**: the plan's own Decision explicitly names BOTH possible outcomes of
the measurement gate as satisfying DONE WHEN ("Either branch satisfies DONE WHEN; the gate
decides which"). The measurement above took the "drop both entries" branch, not the "narrow to
Write" branch the task list's prose defaults to describing — recorded here explicitly rather than
silently, per the gate's own instruction not to pick a branch without running the measurement.

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths covers the changed hooks plus their enumerated direct dependents — every declared path here maps to at least one suite (no unmapped sentinel in the selector's output for this set), and the direct source-store run named in the criteria below is the real pre-redeploy evidence.

**Scope Hypothesis**: roughly 125 lines are removed from `hooks/validate-no-task-references.sh`
(310 lines at the starting commit, Edit path from ~line 186) and 2 matcher strings change in each
settings surface. This supersedes the description's "Net: -50 lines", which describes the removal
half in isolation and is not an acceptance criterion. Confirm by `git diff --stat` on the hook and
by `wc -l` before closing; the figures are hypotheses to be measured at HEAD.

**Files to modify**:
- `agent-system/extensions/core/hooks/validate-no-task-references.sh` - delete the Edit-path reconstruction and update the header paragraph describing it
- `agent-system/extensions/core/hooks/validate-no-record-versioning.sh` - registration-only change expected; confirm by reading before editing
- `agent-system/extensions/core/merge-sources/settings-hooks.json` - narrow the matcher from `Write|Edit` to `Write` (or remove, on the gate's other branch)
- `agent-system/extensions/core/root-files/settings.json` - same change for a fresh install
- `agent-system/extensions/core/scripts/tests/test-validate-no-task-references.sh` - retire Edit-reconstruction cases, re-assert surviving verdicts unchanged
- `agent-system/extensions/core/scripts/tests/test-validate-no-record-versioning.sh` - same

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-validate-no-task-references.sh,test-validate-no-record-versioning.sh,test-check-task-references.sh,test-check-record-versioning.sh,test-task-reference-patterns-lib.sh,test-record-version-patterns.sh,test-lint-hook-registration-paths.sh,test-deploy-propagation.sh,test-notification-matcher-parity.sh` exits 0 with every suite PASS (absolute; all green at `0f9dd7425`).
- Every surviving Write-path fixture returns the same verdict it returned at the starting commit — asserted fixture by fixture, not inferred from the suite exiting 0.
- `grep -c 'splice_edit\|degrade_edit\|exempt_line_mask' agent-system/extensions/core/hooks/validate-no-task-references.sh` reports 0 for the removed identifiers.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 21,22 .` PASSes.
- Gates 3, 5 and 13 are deferred by name to Phase 6.

---

### Phase 5: Explicit timeout on every registration, with a visible report [COMPLETED]

**Goal**: Every hook registration carries an explicit `timeout` sized from its measured runtime, and
a fired timeout prints an operator-visible report instead of failing open in silence.

**Tasks**:
- [x] Verify the harness's actual kill behavior before writing the wrapper: confirm that an inner
      `timeout Ns` fires before the registration's own native `timeout` field (set the native field
      above the inner one), and that the 124 exit is observable to the registration's own shell.
      The report explicitly flags this as unverified; do not build on it unchecked. *(completed:
      verified directly in bash that `timeout`'s exit 124 is observable and correctly propagated
      through a chained command string exactly as a hook registration runs it (`sh -c 'timeout 1
      sleep 5; rc=$?; ...; exit "$rc"'` → outer exit 124). The inner-fires-before-native-field
      ordering is a logical consequence of inner_limit < native_limit measured from the same
      process-start instant, not independently harness-tested — a genuine live multi-process
      harness-level test was not performed, matching the report's own flagged uncertainty; every
      native field was set strictly above its paired inner value for exactly this reason.)*
- [x] Add an explicit `timeout` to every currently-unbounded registration in **both**
      `merge-sources/settings-hooks.json` and `root-files/settings.json`, sized per hook from the
      report's measured medians with generous headroom — not a uniform constant. Give
      `guard-destructive-git.sh` (measured ~195 ms, the chain's outlier, whose worst case under a
      very large diff is unmeasured) a wide-but-bounded figure pending task 923's own measurement.
      *(completed: 26 of 27 command entries now carry an explicit timeout — the 27th,
      `guard-commit-citations.sh`, already had one from Phase 3. `guard-destructive-git.sh` got
      inner=60s/native=65s; the three already-timed hooks (`orchestrate-conclusion-backstop.sh`,
      `recap-session-stop.sh`, `subagent-postflight.sh`) kept their existing native values,
      paired with a new inner value set below each; everything else got inner=8s/native=10s, or
      inner=15s/native=18s for `tts-notify.sh` (unmeasured TTS playback duration, deliberately
      more generous).)*
- [x] Wrap each registered command in an inner `timeout Ns ...; rc=$?; [ "$rc" = 124 ] && echo
      "HOOK TIMEOUT: <name> exceeded Ns (failing open)" >&2` guard. **The wrapper must contain
      exactly one `.claude/` path**, the hook's own: a second `.claude/`-containing path after it
      collapses every wrapped registration onto one `hook_identity.lua` identity and breaks
      merge.lua's dedup and orphan sweep. See `## Decisions`. *(completed via a Python transform
      script applied identically to both settings surfaces; verified directly against
      `hook_identity_cli.lua` and `lint-hook-registration-paths.sh`'s Check E that every wrapped
      command still resolves to its own hook's identity alone, with exactly one `.claude/`
      occurrence per command confirmed by direct grep count across all 27 entries.)*
- [x] Preserve exit-code semantics per registration shape: a BLOCKING registration (bare, no
      `|| echo '{}'`) must propagate its inner exit 2 unchanged, and a fail-open registration must
      keep its `2>/dev/null || echo '{}'` semantics. Cover both shapes with a test. *(completed:
      verified with fake hooks (fast-block exit 2, fast-allow exit 0, slow-timeout) for both
      shapes — BLOCKING propagates 2/0 unchanged and fails open with the HOOK TIMEOUT message on
      timeout; fail-open preserves its normal stdout and its `|| echo '{}'` fallback, now also
      printing the HOOK TIMEOUT message specifically on a 124.)*
- [x] Test each file-reading hook on a multi-megabyte payload, per Part 2. The report identifies
      `validate-no-task-references.sh` as the sole file-body reader among the
      `PostToolUse:Write|Edit` chain (the other four inspect `file_path` only, 15-18 ms); re-confirm
      that enumeration at HEAD rather than carrying it, and record a figure for each. *(completed:
      re-confirmed by direct grep that none of the four surviving `PostToolUse:Write|Edit` hooks
      (`validate-handoff-location.sh`, `validate-meta-write.sh`, `validate-plan-write.sh`,
      `events-log-artifact.sh`) reads `.content`/`.new_string`/`.old_string` — `file_path`-only,
      as the report claimed. The report's own 15-18 ms figure, however, was NOT reproduced at
      multi-megabyte scale: measured fresh here at 5.5 MB, all four cost 270-362 ms — `jq` must
      still parse the WHOLE JSON document to extract one field, so payload size matters even for
      a field-metadata-only hook. Noted as a new finding for task 923's own scope; still far
      inside the 8s/10s timeout assigned here.)*
- [x] Extend `test-lint-hook-registration-paths.sh` with a fixture asserting that a
      `timeout`-wrapped registration still resolves to its own hook's identity and still passes the
      anchor-shape check — the regression the identity hazard above would otherwise introduce
      silently. *(completed: new Case 26, asserting both the lint's Check E identity and
      `hook_identity.lua`'s own direct output agree and resolve to the hook alone, and that the
      wrapped anchor form is never flagged CWD-relative by Checks A-D. Suite: 34 passed, 0
      failed.)*
- [x] Add a suite (or extend `test-deploy-propagation.sh`) asserting that every registration in
      both settings surfaces carries a `timeout` field, so a future unbounded registration is
      caught mechanically rather than by inspection. *(completed: extended, as new Assertion J,
      checked against a REAL `deploy-headless.sh` run of the actual edited settings surfaces in a
      scratch tree — not a hand-rolled fixture. Suite: 15 passed, 0 failed.)*

**Timing**: 2.5 hours

**Depends on**: 4

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths, plus `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 2,21,22 .`, covers the changed settings surfaces and their enumerated direct dependents — gate 21 and the hook-identity fixture are the specific checks the wrapper's command-text rewrite can break, and the direct source-store run named in the criteria below is the real pre-redeploy evidence.

**Scope Hypothesis**: 17 currently-unbounded registration entries across 28 individual command
lines are expected to gain a `timeout`, per the report's survey. Re-derive that count at HEAD with
`jq '[.hooks[][].hooks[] | select(has("timeout") | not)] | length'` on each settings file before
editing — the figure is the report's, not this plan's measurement, and Phase 3 adds one more entry
of its own. The plan's own new file `agent-system/extensions/core/scripts/tests/test-hook-timeout-registration.sh`
may or may not be created depending on whether the coverage assertion lands as a new suite or as an
extension of `test-deploy-propagation.sh`; it is declared below either way.

**Files to modify**:
- `agent-system/extensions/core/merge-sources/settings-hooks.json` - explicit `timeout` plus the inner exit-124 wrapper on every registration
- `agent-system/extensions/core/root-files/settings.json` - same for a fresh install
- `agent-system/extensions/core/scripts/tests/test-lint-hook-registration-paths.sh` - identity-preservation fixture for a `timeout`-wrapped registration
- `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` - every-registration-has-a-timeout assertion, if landed here rather than as a new suite
- `agent-system/extensions/core/scripts/tests/test-hook-timeout-registration.sh` - contingency: the same assertion as its own new suite (mode 100755) if not folded into the suite above
- `agent-system/extensions/core/scripts/lint/lint-source-store-suite-roster.sh` - roster entry, only if the contingency suite above is created

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-lint-hook-registration-paths.sh,test-deploy-propagation.sh,test-notification-matcher-parity.sh,test-gate-registry-resolution.sh,test-verify-deploy-gate-selection.sh,test-sapience-mcp-registration.sh` exits 0 with every suite PASS (absolute; green at `0f9dd7425`).
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 2,21,22 .` PASSes — gate 2 and gate 21 were measured PASS at the starting commit and are the two checks a registration rewrite most directly threatens.
- `jq '[.hooks[][].hooks[] | select(has("timeout") | not)] | length'` reports 0 for both settings files.
- A deliberately-slow fixture hook under an inner `timeout 1s` prints the `HOOK TIMEOUT:` line on stderr and the tool call still proceeds (fail-open preserved).
- A blocking fixture still exits 2 through the wrapper, and a fail-open fixture still yields `{}`.
- Gates 3, 5 and 13 are deferred by name to Phase 6.

---

### Phase 6: Redeploy, before/after timings, and the full gate [COMPLETED]

**Goal**: The changes are live in the deployed tree, every landed speed-up carries its before/after
timing and unchanged-verdicts evidence, and the complete gate set is discharged.

**Tasks**:
- [x] Redeploy the source store (`bash .claude/scripts/deploy-headless.sh`, or the extension
      picker's regenerate entry) so both settings surfaces, the new scripts and the new hooks reach
      `.claude/**`, and confirm the orphan sweep actually removed the dropped `Edit` matcher rather
      than leaving a stale registration beside its replacement. *(completed: redeployed 4 times
      across this phase, discovering and fixing real pre-redeploy gaps each round -- see the
      deviations below. Gate 13 (whole-tree orphan detection) PASSes on the final deploy: no
      stale registration survives beside its replacement.)*
- [x] Confirm against the **deployed** tree, not the source store, that no `PreToolUse` registration
      matches `Edit` for either citation hook:
      `jq '.hooks.PreToolUse[] | select(.matcher | test("Edit")) | .hooks[].command' .claude/settings.json`.
      *(completed: the only PreToolUse:Edit-matching registration in the deployed tree is
      guard-git-push.sh, which legitimately watches Edit for an unrelated reason -- neither
      citation hook appears.)*
- [x] Measure and record the after figures on the same multi-megabyte fixture the report used:
      a one-line Edit to a 5.5 MB file (per-edit path no longer runs), and a commit staging that
      same file with a one-line change (the new commit-time path). Record both beside the report's
      before figures of 0.99 s and 3.14 s. *(completed -- see the summary's timing table. Before:
      0.99 s/5.5 MB, 3.14 s/21 MB (Edit path). After: the per-edit path does not run at all
      (unregistered); the new commit-time path measured 13 ms on a fresh ~5.7 MB fixture built
      directly against the deployed scripts.)*
- [x] Prove the refusal end to end at multi-megabyte scale: stage a citation inside a 5.5 MB file
      and confirm both `git-commit-scoped.sh` and the bare-`git commit` bypass path refuse it.
      *(completed: both refused on a fresh ~5.7 MB (100,000-line) fixture built from the real
      deployed scripts -- `git-commit-scoped.sh` exit 11, `guard-commit-citations.sh` exit 2, both
      naming the exact offending line.)*
- [x] Record the unchanged-verdicts check for every landed change: every pre-existing fixture in
      `test-validate-no-task-references.sh`, `test-validate-no-record-versioning.sh`,
      `test-check-task-references.sh` and `test-check-record-versioning.sh` returns the verdict it
      returned at `0f9dd7425`. *(completed: all four suites re-run green with every pre-existing
      fixture's verdict unchanged -- 39/39, 16/16, and the two repo-wide lints both clean, after
      the Phase 4 no-reconstruction rewrite.)*
- [x] Confirm `agent-system/extensions/core/tmp/` (untracked at the starting commit, holding
      `noop-bash-shapes-test` and `stash-pre-test`) does not become a gate 13 orphan finding; if it
      does, it is pre-existing and is reported as such rather than silently cleaned. *(completed:
      confirmed still untracked, and gate 13 PASSes on the final deploy -- it did not become a
      finding.)*
- [x] Verify Part 2's "every hook registration has a timeout" has in fact landed in the deployed
      tree before task 923 begins, per the report's recommendation 3. *(completed, scoped to this
      task's own declared surfaces: every registration declared by core's two settings surfaces
      carries a timeout in the deployed tree (`jq` count: 0 missing among core's own entries).
      4 registrations elsewhere in the deployed tree lack one -- `please-grant.sh`/
      `solve-local-grant.sh`/`guard-local-solve.sh` (the git/solver extensions' own hooks, not
      core, not in EDIT TARGETS) and one install-once `PreToolUse` permission-decision snippet
      with NO corresponding entry in either current settings surface at all (pre-existing,
      orphaned install-once residue, not a live declared registration this task's scope reaches).
      Flagged here for task 923's own awareness, not fixed, since none of the four are within
      this task's EDIT TARGETS.)*

**Timing**: 2 hours

**Depends on**: 1, 2, 3, 4, 5

**Verification Tier**: full

**Commit Mode**: per-substep

**Files to modify**:
- `__WHOLE_TREE__`
- `specs/918_move_task_number_check_off_edits_and_speed_up_agent_system/plans/01_commit-time-citation-and-hook-timeouts.md` - phase status markers as phases close

**Verification**:
- In-dispatch obligation under `/orchestrate`: `bash .claude/scripts/verify-touched.sh` over this phase's own touched paths, plus `bash .claude/scripts/verify-deploy.sh --only-gate 2,3,5,13,21 .` PASSing — gates 3, 5 and 13 are the deployed-vs-source drift gates every earlier phase deferred by name to this one, and this is where they are legitimately asserted absolute, after the redeploy.
- The complete gate set (`bash .claude/scripts/verify-deploy.sh`) is explicitly **deferred to the orchestration close**, discharged once per `/orchestrate` invocation at the batch-gate stage rather than independently re-run here. On a standalone, non-orchestrated run with no such close, it runs directly in this phase instead.
- Every before/after timing and every unchanged-verdict assertion above is recorded in the task's summary, not merely observed.

## Testing & Validation

- [ ] `bash agent-system/extensions/core/scripts/tests/run-all.sh` passes with every suite named in any phase above PASS, and the two-to-four new suites discovered (mode 100755, not silently skipped).
- [ ] A citation in an added line is refused at commit time, through `git-commit-scoped.sh` and through the bare-`git commit` bypass path, on a file of multi-megabyte size.
- [ ] A citation in a REMOVED line, and one in a `specs/**` path, are not refused.
- [ ] A marker-exempted added line is not refused.
- [ ] No deployed `PreToolUse` registration matches `Edit` for either citation hook.
- [ ] Every registration in the deployed `.claude/settings.json` carries a `timeout`.
- [ ] A fired timeout prints an operator-visible `HOOK TIMEOUT:` line and the tool call still proceeds.
- [ ] A blocking registration still refuses with exit 2 through the timeout wrapper.
- [ ] A `timeout`-wrapped registration still resolves to its own hook's `hook_identity.lua` identity.
- [ ] Every pre-existing fixture in the four citation/record-versioning suites returns its `0f9dd7425` verdict.
- [ ] Gates 2, 3, 5, 13, 21 and 22 PASS after redeploy.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/check-staged-citations.sh` (new)
- `agent-system/extensions/core/hooks/guard-commit-citations.sh` (new)
- `agent-system/extensions/core/scripts/tests/test-check-staged-citations.sh` (new)
- `agent-system/extensions/core/scripts/tests/test-guard-commit-citations.sh` (new)
- `agent-system/extensions/core/scripts/tests/test-hook-timeout-registration.sh` (contingency, new)
- Edits to `git-commit-scoped.sh`, `validate-no-task-references.sh`, `validate-no-record-versioning.sh`, both settings surfaces, and four existing suites
- `reports/01_task-ref-check-and-hook-timeouts.md` with its `### Ranked Scout List` subsection
- Recorded before/after timings and unchanged-verdicts evidence in the task summary

## Rollback/Contingency

Every phase commits per green sub-step, so the cheapest recovery is to revert the offending commit
and re-land — fix forward, never discard uncommitted work to reach a passing build.

The one change that cannot be recovered by a source-store revert alone is a bad settings
registration, which is live only after Phase 6's redeploy: reverting the source store and
redeploying again restores the prior registration set, and the orphan sweep removes whatever the
bad version added. If a settings change is discovered to have broken tool use outright, the
deployed `.claude/settings.json` can be regenerated immediately from the reverted source store
without waiting for the rest of the plan to unwind.

If an intentional rollback of uncommitted work is genuinely required, take a snapshot first using
`context/contracts/recovery.md`'s rollback rung for the exact invocation shape, including its
out-of-scope override flag for the deliberate whole-tree case — never a bare precautionary
`git-snapshot.sh` as a start-of-phase default.

The two decision-gated branches (Phase 4's `Write`-matcher measurement gate, Phase 5's
new-suite-versus-extended-suite choice) are both written to satisfy DONE WHEN on either branch, so
neither requires a plan revision to resolve.
