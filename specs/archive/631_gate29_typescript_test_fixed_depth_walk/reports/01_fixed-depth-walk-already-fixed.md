# Research Report: Task #631

**Task**: 631 - Replace test-typescript-verify.sh's fixed-depth REPO_ROOT walk with a boundary-safe resolver
**Started**: 2026-12-02T08:06:16Z
**Completed**: 2026-12-02T08:20:00Z
**Effort**: small
**Dependencies**: None
**Sources/Inputs**: - Codebase (git log/show, live gate/lint/test execution)
**Artifacts**: - specs/631_gate29_typescript_test_fixed_depth_walk/reports/01_fixed-depth-walk-already-fixed.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary
- The violation this task describes no longer exists: `lint-test-root-resolution.sh` (gate 29)
  reports **0 violations across 251 files**, not the single violation in
  `agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh` the task
  description names.
- The exact remedy the task asks for was already applied, independently of this task, in commit
  `a4e32ff9e` ("core: clear batch-gate findings (gate8 suites, gate10 timeout, gate29 lint)"),
  dated 2026-11-15 — one day after this task's `recorded_at` (2026-11-14T09:49:33Z). That commit
  replaced the file's fixed-depth `REPO_ROOT="$(cd "$SCRIPT_DIR/../../../../.." && pwd)"` with a
  git-first resolution (`git rev-parse --show-toplevel`), exactly the "git-first fallback" the
  lint's own violation message recommends.
- Both acceptance criteria in the task description are independently confirmed green on live
  code: `lint-test-root-resolution.sh` reports 0 violations, and
  `test-typescript-verify.sh` passes standalone (15/15 cases). The named cascade
  (`test-gate-registry-resolution.sh`) also passes in full (44/44 cases); its current `case32`
  is unrelated to gate 29 (it asserts `--only-gate 32` against the live registry's current max,
  which has grown to 32 gates since this task's description was written — it never invokes
  `--only-gate 29`).
- **Recommendation**: close this task with no code change. The task's own `roadmap_annotation`
  field already carries exactly this verdict ("gate 29 reports 0 violations and the fixed-depth
  walk is already replaced -- confirm before dispatch"); this report is the independent
  confirmation that annotation asked for.

## Context & Scope

The dispatch (`.dispatch/5.md`) described a single named defect: an unconditional fixed-depth
`REPO_ROOT` walk in `agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh`,
flagged by `lint-test-root-resolution.sh` (verify-deploy.sh gate 29) at effective depth 5 against
a safe boundary of 2, plus a claimed cascade into `test-gate-registry-resolution.sh`'s `case32`.
The dispatch's own "Recorded Starting Position" section flags this description as 17 days old at
run start and requires re-derivation before acting on it — this report is that re-derivation.

Scope: confirm or refute the described violation and its cascade against live code, and
determine whether any implementation work remains.

## Findings

### Codebase Patterns

- `agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh` (current, lines
  34-40) resolves its fallback `REPO_ROOT` via `git rev-parse --show-toplevel`, guarded by
  `${REPO_ROOT:+...}` parameter expansion so `TOOL_SRC` is never set to a broken path when git
  resolution fails — this is the canonical "git-first fallback" shape
  `lint-test-root-resolution.sh`'s own header (`## TWO VALID (SANCTIONED) GUARDED SHAPES`, shape
  (a)) explicitly sanctions.
- `git log --oneline -- agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh`
  shows the fix landed in commit `a4e32ff9e` (2026-11-15 23:22:04), with the diff:
  ```
  -  REPO_ROOT="$(cd "$SCRIPT_DIR/../../../../.." && pwd)"
  -  TOOL_SRC="$REPO_ROOT/.claude/scripts/typescript-verify.sh"
  +  REPO_ROOT="$(cd "$SCRIPT_DIR" 2>/dev/null && git rev-parse --show-toplevel 2>/dev/null)"
  +  TOOL_SRC="${REPO_ROOT:+$REPO_ROOT/.claude/scripts/typescript-verify.sh}"
  ```
  This commit's own message lists "typescript test-typescript-verify.sh: git-first repo-root
  resolution" as one of six items it addressed in that batch pass.
- Live run of `bash agent-system/extensions/core/scripts/lint/lint-test-root-resolution.sh`:
  `[PASS] lint-test-root-resolution: 0 violation(s) across 251 file(s)`.
- Live run of `bash .claude/scripts/verify-deploy.sh --only-gate 29`: `[PASS] test-suite
  root-resolution lint reports no unconditional fixed-depth repo-root/extensions-root walk`,
  overall `PASS -- 1 check(s), 0 failure(s)`.
- Live run of `bash agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh`:
  15/15 cases pass (standalone acceptance criterion satisfied).
- Live run of `bash agent-system/extensions/core/scripts/tests/test-gate-registry-resolution.sh`:
  44/44 cases pass. Its current `case32` ("`--only-gate 32` is accepted against an explicit
  source-store TARGET and selects gate 32") and `G1` ("verify-deploy.sh's own reported
  `--only-gate` bound (32) equals this suite's independently-derived REGISTRY_MAX (32)") show the
  live gate registry's max has grown to 32 gates since the task description was written, and
  neither assertion mentions or depends on gate 29 specifically — the cascade this task described
  (a `case32` that invokes `--only-gate 29`) does not match the current suite at all.
- The typescript extension is present only as a source-store directory
  (`agent-system/extensions/typescript/`); it is not currently registered in
  `.claude-extensions.json` (`jq '.extensions | keys[]'` lists `approvals, core, email, git, lean,
  literature, nix, nvim, sapience` — no `typescript` entry) and no `.claude/**` path contains
  `typescript` anywhere. This does not change the verdict (the fix and the lint both operate on
  the source-store file directly, and `test-typescript-verify.sh`'s own standalone run resolves
  its tool target via the source-store-relative path first, never needing the deployed
  fallback), but is worth noting for whoever next edits this extension: it is correctly sited
  here regardless (`agent-system/extensions/typescript/` exists on this filesystem), per
  `rules/source-store-deploy-boundary.md`'s Task Siting subsection.

### External Resources

None consulted — this is a purely mechanical, in-repository verification task with no external
dependency.

## Recommendations

- Close task 631 with no code change. Record in the task's own status/annotation that the
  description's defect was independently fixed by commit `a4e32ff9e` prior to this dispatch, and
  that both named acceptance criteria and the named cascade suite are currently green.
- No further research or implementation phase is warranted for this task.

## Decisions

- Treated the task's own `roadmap_annotation` ("gate 29 reports 0 violations and the fixed-depth
  walk is already replaced -- confirm before dispatch") as a hypothesis to verify, not a
  pre-settled fact — independently reran the lint, the standalone test, the gate, and the named
  cascade suite rather than trusting either the annotation or the dispatch description at face
  value.

## Risks & Mitigations

- None identified. No code was changed, so there is no new risk surface. The only residual risk
  is procedural: if this task is re-dispatched for implementation despite this finding, an
  implementation agent could attempt to "fix" an already-correct file. Mitigation: this report
  and the `claim_invalidations` entry in `.return-meta.json` give postflight and any future
  dispatch a machine-checkable basis to close the task instead.

## Context Extension Recommendations

none

## Appendix

- Commands run:
  - `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh "<task_dir>" 5 631` → `FRESH`
  - `bash agent-system/extensions/core/scripts/lint/lint-test-root-resolution.sh`
  - `bash .claude/scripts/verify-deploy.sh --only-gate 29`
  - `bash agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh`
  - `bash agent-system/extensions/core/scripts/tests/test-gate-registry-resolution.sh`
  - `git log --oneline -- agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh`
  - `git show a4e32ff9e -- agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh`
- References: `agent-system/extensions/core/scripts/lint/lint-test-root-resolution.sh` (gate 29
  implementation and its own header documentation of sanctioned guard shapes); commit `a4e32ff9e`.
