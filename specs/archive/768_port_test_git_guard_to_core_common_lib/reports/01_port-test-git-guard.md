# Research Report: Task #768

**Task**: 768 - Port test git guard to core common lib
**Started**: 2026-12-15T00:00:00Z
**Completed**: 2026-12-15T00:00:00Z
**Effort**: medium (two source edits, large verification sweep, one redeploy)
**Dependencies**: None
**Sources/Inputs**: - Codebase exploration (this repository), reference implementation in
  `/home/benjamin/Projects/Sapience/sf1-engine` (commit `13521526`), git history of both
  repositories
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The reference fix already exists and is verified working: sf1-engine commit `13521526`
  (`core tests: refuse fixture identity writes outside the temp root`) adds
  `_common_test_git_guard`, a `test-*.sh`-only `git()` shell-function shadow, plus an 8-case
  regression suite `test-common-git-guard.sh`. Both read cleanly and the mechanism matches the
  task description exactly (refuses an empty `-C` path, and a repo-local `user.name`/
  `user.email` write — including `--unset`/`--replace-all`/`--add` — whose target git dir
  resolves outside `$TMPDIR` else `/tmp`; reads and non-identity commands pass through).
- This is a **port with adaptation, not a byte-for-byte copy**: `agent-system/extensions/core/
  scripts/lib/common.sh` (621 lines, this repo) has diverged structurally from sf1-engine's
  copy — different `common_repo_root` fallback depth (5 vs 4), a third `common_test_ext_root`
  resolution branch sf1-engine lacks, and a staleness-warning block in
  `common_test_resolve_subject` (~lines 443-456) that sf1-engine does not have. None of this
  overlaps the append point: both files currently END at `common_shared_corpus_files`
  (confirmed: `tail -5` of this repo's copy matches sf1-engine's pre-guard copy exactly), so the
  guard function and the activation `case` statement append cleanly at end-of-file in both. Only
  the guard function body, its header comment, and the 8-case test suite need to move; nothing
  else in sf1-engine's copy should be imported.
- The guard's activation mechanism (`case "$(basename -- "${BASH_SOURCE[...]}")" in test-*.sh)
  git() { ... } ;; esac`) only protects a shell that actually **sources** `common.sh`. A
  corpus-wide check found 69 `scripts/tests/*.sh` files across `agent-system/extensions/*` that
  write a fixture `user.name`/`user.email`; **64 source `common.sh`** (will be protected once
  this lands) and **5 do not** (`approvals/scripts/tests/test-approve-refusals.sh`,
  `test-approve-paths.sh`, `books/scripts/tests/test-books-observe.sh`,
  `lean/scripts/tests/test-lean-comparator-run.sh`, `test-lean-challenge-snapshot.sh`) and
  remain structurally unguarded by this port — see Risks.
- Deploy mirrors are currently byte-identical to the source-store copy in this repo
  (`diff .claude/scripts/lib/common.sh agent-system/extensions/core/scripts/lib/common.sh`
  reports no differences), so "redeploy" here means this repo's own `deploy-headless.sh` /
  reload path, not sf1-engine (sf1-engine is the already-fixed reference source, not a target of
  this task's edits).
- A new `scripts/tests/test-*.sh` file requires a corresponding hand-maintained
  `provides.scripts` entry in `agent-system/extensions/core/manifest.json` — NOT something
  `run-all.sh` needs (it glob-discovers suites) but something `check-extension-docs.sh`'s
  undeclared-scripts rule polices. The sanctioned way to add the entry is
  `agent-system/extensions/core/scripts/sync-manifest-scripts.sh --write`, not a hand-edit — see
  Recommendations.
- No currently-live defect: this repository's own `.git/config` already carries the correct
  user identity (no residual fixture identity), confirming the historical incident described in
  the task (commit `505fbe03f`, author `Test Suite <test@example.com>`, 2026-11-28) was already
  cleaned up and is not an open corruption to repair — this task is purely about installing the
  guard against recurrence.

## Context & Scope

Researched: (1) the exact shape of the reference fix in sf1-engine and how it differs from this
repo's current `common.sh`; (2) which test suites in this repo's `agent-system/extensions/*`
tree set a fixture git identity and would be covered (or not) by the ported guard; (3) deploy/
manifest mechanics the implementation must satisfy when adding a new test file; (4) whether any
live fixture-identity corruption currently exists in this repo that the task would also need to
clean up (it does not).

Not researched in depth (left for the plan/implementation phase, per the task description's own
staged instructions): actually editing `common.sh`, running the full `agent-system/extensions/*/
scripts/tests` regression sweep (the task description itself flags `test-git-commit-scoped.sh`
alone exceeds 300s; running all 64 common.sh-sourcing suites plus spot-checking the 5
non-sourcing ones is an implementation-phase verification step, not a research-phase one).

## Findings

### Codebase Patterns

- **Append point is safe and unambiguous.** This repo's `agent-system/extensions/core/scripts/
  lib/common.sh` ends (line 621) with the closing brace of `common_shared_corpus_files`,
  identical in content and position to sf1-engine's copy immediately before its own guard was
  appended. The guard function, its header comment block, and the activation `case` statement
  can be appended verbatim-in-spirit (adapted only for this repo's own header/footer
  conventions already present in the file, e.g. the existing FORBID-LOCAL-REDEFINITION list at
  the top of the file, which should gain the new function names
  `_common_test_git_guard`/the activation `case`, matching the existing convention of naming
  every exported helper there).
- **No structural collision with this repo's own divergence.** The differences between this
  repo's `common.sh` and sf1-engine's (fallback depth 5 vs 4, the extra `common_test_ext_root`
  resolution branch, and the staleness-warning block inside `common_test_resolve_subject`) are
  all located well before the append point and are untouched by the port. The plan should port
  only the two new units (guard function + its activation case; the regression suite file) and
  explicitly NOT reconcile any of this repo's own pre-existing divergence from sf1-engine — that
  divergence is deliberate, independent prior work, not drift to fix here.
- **Deploy mirror is already in sync.** `.claude/scripts/lib/common.sh` in this repo is
  byte-identical to `agent-system/extensions/core/scripts/lib/common.sh` today, so once the
  source-store edit lands, a plain redeploy/reload (no special-casing) carries it through.
- **Manifest registration for the new test file is a separate, easy-to-miss step.** Individual
  `scripts/tests/test-*.sh` files are each listed by name in `agent-system/extensions/core/
  manifest.json`'s `provides.scripts` array (confirmed: `tests/test-common-lib.sh` is listed
  there today). `run-all.sh` discovers suites by glob and needs no such entry, but
  `check-extension-docs.sh`'s undeclared-scripts rule does check for it, and manual hand-editing
  risks drifting from the array's derived/sorted shape. `agent-system/extensions/core/scripts/
  sync-manifest-scripts.sh` exists specifically to re-derive this array from disk
  (`--check`/`--write` pair, documented as "re-derived at authoring time... safe" across all 9
  extensions with a `scripts/` tree) — the implementation phase should run
  `sync-manifest-scripts.sh --write` after adding `tests/test-common-git-guard.sh` rather than
  hand-editing `manifest.json`.
- **No roster-lint interaction.** `lint-source-store-suite-roster.sh` only flags a suite that
  calls `common_test_resolve_subject` in literal `"source-store"` mode without a
  `run-all.sh` roster entry. The new `test-common-git-guard.sh` (mirroring sf1-engine's version)
  sources `common.sh` directly by relative path and never calls `common_test_resolve_subject` at
  all (it is testing the lib itself, the same shape as the existing `test-common-lib.sh`), so this
  lint does not apply and no `run-all.sh` roster entry is needed.
- **Coverage gap: suites that never source `common.sh`.** Grepping every
  `agent-system/extensions/*/scripts/tests/*.sh` file for `config user\.(name|email)` found 69
  matches. Cross-checking each against `source.*common\.sh` (or the `COMMON_SH=` resolve-and-
  source idiom some suites use) found 64 source `common.sh` and so will gain the guard
  automatically once it lands, and exactly 5 do not and will remain unguarded by this port:
  - `agent-system/extensions/approvals/scripts/tests/test-approve-refusals.sh`
  - `agent-system/extensions/approvals/scripts/tests/test-approve-paths.sh`
  - `agent-system/extensions/books/scripts/tests/test-books-observe.sh`
  - `agent-system/extensions/lean/scripts/tests/test-lean-comparator-run.sh`
  - `agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh`
  All five set the fixture identity via a `(cd "$dir" && git init -q && git config ...)`
  subshell chained with `&&` after a `cd` into a path that is guaranteed to exist by the time the
  chain reaches `git config` (a failed `cd` short-circuits the chain before any `git config`
  call), which is structurally safer than the `git -C "$repo" config ...` form the task's root-
  cause paragraph describes (no `&&`-chain gate between `-C`'s argument and the mutating
  command) — but they are still not mechanically guarded the way a `common.sh`-sourcing suite
  will be after this port lands, since the `git()` shadow is only ever installed into a shell
  that sources `common.sh`.
- **No live incident to clean up.** `git config --local --get-regexp '^user\.'` in this
  repository currently returns the real user identity (`Benjamin Brast-McKie
  <benbrastmckie@gmail.com>`), not a fixture identity — the historical leak (commit `505fbe03f`,
  `Test Suite <test@example.com>`, 2026-11-28) left no residual corruption in the current
  `.git/config`. This task is prevention-only; it does not also need a config-repair step.

### External Resources

- None consulted; this is a self-contained internal port between two repositories the operator
  controls, not a question needing external documentation.

### Generated/Derived Companion Surfaces

- `.claude/scripts/lib/common.sh` (this repo's deployed mirror) is generated verbatim from
  `agent-system/extensions/core/scripts/lib/common.sh` by the existing deploy/reload mechanism
  (`deploy-headless.sh` or the loader's per-extension sync); it is a whole-file copy with no
  hand-authored sub-region, so the port's "then redeploy" step is a plain regeneration with
  nothing to preserve across the copy.
- `agent-system/extensions/core/manifest.json`'s `provides.scripts` array is a derived surface
  (see Codebase Patterns above): its correct update mechanism is
  `sync-manifest-scripts.sh --write`, not a hand-edit of the JSON array.
- No other generated/derived surface (context index, roster file, known-failures.txt) requires a
  companion update for this specific change.

## Recommendations

- Port exactly two units from sf1-engine commit `13521526` into
  `agent-system/extensions/core/scripts/lib/common.sh`, appended after the current
  `common_shared_corpus_files` function (current end of file, line 621): the
  `_common_test_git_guard` function with its full header comment, and the activation
  `case "$(basename -- "${BASH_SOURCE[${#BASH_SOURCE[@]}-1]}")" in test-*.sh) git() { ... } ;;
  esac` block. Copy the function body and test suite verbatim from sf1-engine (they are
  self-contained and reference no sf1-engine-specific path or variable); do not port any of
  sf1-engine's other divergent content (the different fallback depths, the extra resolution
  branch, or anything else earlier in the file).
- Add the new file names (`_common_test_git_guard`, implicitly covered by the function-name
  list already in the file's "FORBID LOCAL REDEFINITION" header comment) to that existing list
  so the no-local-redefinition contract covers the new function the same way it covers every
  other exported helper.
- Add `agent-system/extensions/core/scripts/tests/test-common-git-guard.sh`, ported verbatim
  from sf1-engine's `extensions/core/scripts/tests/test-common-git-guard.sh` (8 cases: guard
  installed for a `test-*.sh` suite; the original empty-`-C`-from-failed-`mktemp` shape refused;
  a no-`-C` identity write judged by target rather than by presence of `-C`; `--unset` treated as
  a write; a read outside the temp root passed through; a write under the temp root allowed; an
  ordinary non-identity command passed through; the guard not installed for a non-test script).
  No adaptation needed — the suite only depends on `common.sh`'s public contract, which is
  unchanged by this port.
- Prove red-then-green exactly as the task description specifies: run
  `test-common-git-guard.sh` against the pre-change `common.sh` first (expect failures — the
  guard does not exist yet) before applying the edit, then re-run after the edit (expect all 8
  cases to pass).
- After the edit, run every suite identified above that sets a fixture git identity to confirm
  zero false refusals: the 64 suites that source `common.sh` are the suites actually exercising
  the new guard; the 5 that do not source `common.sh` should also be run as a plain regression
  check (they cannot be affected either way, since the guard is never installed in their shell),
  not because the guard could misfire there. Budget `test-git-commit-scoped.sh` specifically as
  exceeding 300 seconds, per the task description's own note.
- Run `agent-system/extensions/core/scripts/sync-manifest-scripts.sh --write` after adding the
  new test file, rather than hand-editing `manifest.json`'s `provides.scripts` array — this
  re-derives the array from disk and keeps it in the same curated, sorted shape every other
  extension's array is already in.
- Redeploy this repository's own `.claude/` tree afterward (the deployed `.claude/scripts/lib/
  common.sh` mirror) so the guard is live locally; this task's landing target is this
  repository's source store and its own deploy mirror only — sf1-engine already has the fix and
  is not a target of any edit here, only the source the port is copied from.
- Treat the 5-suite coverage gap (Findings, "Coverage gap" above) as an explicit, named
  out-of-scope note in the plan/summary rather than a silent omission: either leave it for a
  follow-up task (these 5 suites would need their own `source common.sh` adoption, which is a
  larger structural change touching suites that currently have no dependency on the shared lib
  at all) or note in the implementation summary that the port's protection is scoped to
  `common.sh` consumers by construction, matching the reference implementation exactly, and that
  the 5 non-consuming suites were inspected and found to use a `cd`-then-`&&`-chained form that
  is not vulnerable to the exact `git -C "$repo" ...` failure shape this guard targets (lower
  severity, but not zero — a future refactor of any of those 5 suites to the `git -C "$var"`
  form without re-adding the `cd`-chain guard would reopen the original class of bug with no
  guard in place).

## Decisions

- The port adapts, rather than copies wholesale, sf1-engine's `common.sh`: only the guard
  function, its header comment, and the activation case are taken; this repo's own prior
  divergence (fallback depths, the extra resolution branch, the staleness-warning block) is left
  untouched, since none of it conflicts with or needs reconciling against the ported content.
- "Redeploy" in the task description is read as this repository's own deploy/reload path (its
  `.claude/scripts/lib/common.sh` mirror), not sf1-engine, which already carries the fix and is
  purely the reference source for this port.

## Risks & Mitigations

- **Risk**: the guard's activation mechanism only protects suites that source `common.sh`; 5
  identified suites (`approvals` x2, `books` x1, `lean` x2) do not and remain structurally
  unguarded. **Mitigation**: name this gap explicitly in the plan/summary (see Recommendations);
  do not claim the port closes the defect class for every suite in the repository, only for
  `common.sh` consumers, matching the reference implementation's own documented scope exactly.
- **Risk**: `common.sh` is sourced by a very large number of scripts (test and production
  alike); a mistake in the guard's `git()` shadow logic could misclassify an ordinary git call in
  a widely-used suite and cause spurious `97` failures across the corpus. **Mitigation**: the
  guard activates only inside a `test-*.sh`-named top-level script (verified by `basename` on
  the outermost `BASH_SOURCE` entry), so production scripts sourcing `common.sh` are provably
  unaffected (sf1-engine's case 8 tests exactly this); the red-then-green proof plus the full
  64-suite sweep is the direct mitigation for the test-suite side.
- **Risk**: `test-git-commit-scoped.sh` alone exceeds 300 seconds (per the task description), so
  the full verification sweep has a real wall-clock cost that could tempt skipping it or running
  it unbounded/backgrounded in a way that violates this codebase's local-wait discipline.
  **Mitigation**: run it as a bounded, foregrounded `timeout N` invocation (or the captured-PID/
  `kill -0` idiom for anything run detached), budgeting for it explicitly in the implementation
  phase's time allowance rather than treating it as a surprise.
- **Risk**: hand-editing `manifest.json`'s `provides.scripts` array (rather than using
  `sync-manifest-scripts.sh --write`) could introduce an ordering/formatting drift that a later
  lint run flags as unrelated noise. **Mitigation**: use the sync script, not a manual edit (see
  Recommendations).

## Context Extension Recommendations

- **Topic**: shell-script-testing.md has no section documenting the test-suite git guard or the
  fixture-identity hazard it exists to close.
- **Gap**: a future author of a new `scripts/tests/*.sh` fixture that builds a scratch git repo
  has no single documented pointer explaining why `git -C "$repo" config user.*` is dangerous
  when `$repo` can come back empty, nor that sourcing `common.sh` automatically protects them
  against it.
- **Recommendation**: after this port lands, add a short subsection to
  `agent-system/extensions/core/context/standards/shell-script-testing.md` (or wherever the
  "Required structural model for a new suite" guidance already lives) naming the guard, its
  activation condition (source `common.sh` from a `test-*.sh`-named top-level script), and the 5
  known suites that remain outside its protection today. This was not done in sf1-engine's own
  commit either (it touched only `common.sh` and the new test file), so there is no existing doc
  section to simply copy — this would be new documentation, not a port.

## Appendix

- Search queries / commands used: `diff` between this repo's and sf1-engine's `common.sh` at the
  pre-guard commit; `git show --stat 13521526`; `git show 13521526:extensions/core/scripts/lib/
  common.sh` / `...tests/test-common-git-guard.sh` (full file reads); `grep -rl "config
  user\.\(name\|email\)" agent-system/extensions/*/scripts/tests/`; per-file cross-check against
  `source.*common\.sh|COMMON_SH=.*common\.sh`; `find agent-system/extensions -name common.sh`;
  `diff .claude/scripts/lib/common.sh agent-system/extensions/core/scripts/lib/common.sh`;
  manifest.json / sync-manifest-scripts.sh / lint-source-store-suite-roster.sh inspection; local
  `.git/config` identity check; `git show --stat 505fbe03f`.
- References: sf1-engine commit `13521526` (reference implementation); this repo's
  `agent-system/extensions/git/scripts/tests/test-slice-greenness.sh` `make_repo` (the existing
  narrow, single-helper fix the task description cites as insufficient on its own).
