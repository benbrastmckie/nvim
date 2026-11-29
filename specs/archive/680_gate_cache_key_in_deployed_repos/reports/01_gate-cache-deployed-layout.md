# Research Report: Gate cache key in deployed repos

**Task**: 680 - Gate cache key in deployed repos
**Started**: 2026-11-26
**Completed**: 2026-11-26
**Effort**: medium (reproduction required building two throwaway scratch repos)
**Dependencies**: None
**Sources/Inputs**: Codebase (`agent-system/extensions/core/scripts/lib/gate-cache-lib.sh`,
`verify-deploy.sh`, `scripts/tests/test-deploy-baseline-lib.sh`,
`scripts/tests/test-gate-cache-lib.sh`, `gate-registry.data`), `git log`/`git show`, and two live
reproductions against constructed scratch repositories (one genuinely deployed-only consumer
repo with no `agent-system/` directory at all, one minimally-patched copy of the failing test).
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The "layout fallback in gate-cache-lib.sh" that dispatch item (1) asks for **already exists**
  and is already correct. It was added by task 416 (commits `95b8dfab5`, `713d54675`, both
  predating task 680's creation) at all three of the `$_root/agent-system/extensions` lookups
  named in the dispatch: `gate_cache_resolve_verify_deploy` (lines 457-464), `gate_cache_resolve_ref`
  (lines 515-531), and `gate_cache_libdir_digest` (lines 541-578), each of which already falls
  back to the corresponding `<root>/.claude/scripts/...` path when the source-store subtree is
  absent. A fourth occurrence, `gate_cache_target_mode` (lines 466-473), is a pure
  source-store-vs-deployed discriminator, not a lookup that needs a fallback.
- **Verified live**: in a constructed, genuinely deployed-only consumer repo (a fresh git repo
  containing only a copy of this repo's deployed `.claude/` tree -- no `agent-system/` directory
  anywhere on disk), `bash .claude/scripts/verify-deploy.sh --skip-unchanged --only-gate 1 <target>`
  computed a real (non-sentinel) composite key and wrote `specs/.gate-cache/gate1.json` on the
  first run, then printed `[SKIP-CACHED] gate1 ... inputs unchanged` on the second run. This is
  exactly the dispatch's stated acceptance criterion, and it already holds today with **zero**
  code change to `gate-cache-lib.sh`.
- The observed test failure ("control: ... was expected to skip gate 1 but did not", followed by
  `chmod: cannot access .../gate1.json`) is a **test-harness defect only**, in
  `test-deploy-baseline-lib.sh`'s scratch setup -- not a production defect. Reproduced exactly
  (29 passed, 1 failed, byte-identical failure text) by running the unmodified suite from a
  constructed deployed-only consumer repo.
- A minimal, verified patch to `test-deploy-baseline-lib.sh`'s scratch setup (detect which layout
  the executing repo has and link the matching real inputs into the scratch target) resolves the
  failure: 30/0 passed when run from the constructed deployed-only consumer repo, and still 30/0
  (no regression) when run from the source store.
- `test-gate-cache-lib.sh` already passes (28/0) when run from a deployed-only consumer repo
  today, but it has **no dedicated case** that pins the deployed-layout fallback as its own
  regression target -- the existing cases happen to exercise it only incidentally depending on
  which repo the suite is invoked from.

## Context & Scope

Task 680 describes `gate-cache-lib.sh` as resolving its implementation-digest inputs only under
`<root>/agent-system/extensions/core/...`, causing `gate_cache_composite_key` to return the
`CANNOT_COMPUTE` sentinel in a deployed (consumer) repo, which in turn makes
`verify-deploy.sh --skip-unchanged` silently degrade to a full run on every invocation there. The
dispatch asks for three deliverables: (1) a `.claude/scripts/...` layout fallback in
`gate-cache-lib.sh`; (2) a `test-deploy-baseline-lib.sh` scratch-setup fix so its control case and
three corruption-class cases exercise the deployed layout correctly; (3) a new
`test-gate-cache-lib.sh` case covering the deployed layout. Acceptance: both suites pass from the
source store and from a deployed copy, and a second
`verify-deploy.sh --skip-unchanged --only-gate 1` in a deployed repo prints `SKIP-CACHED`.

This research scoped itself to establishing, with direct reproduction rather than static reading
alone, which of the three deliverables reflect a real, currently-broken code path versus which
are already satisfied -- because a static read of `gate-cache-lib.sh` alone strongly suggested
item (1) might already be done, and that claim is exactly the kind of thing that must be
mechanically checked, not asserted, before being handed to an implementation phase.

## Findings

### Codebase Patterns

- `gate-cache-lib.sh` has exactly four `$_root/agent-system/extensions` occurrences (confirmed by
  `grep -n "agent-system/extensions" gate-cache-lib.sh`):
  1. `gate_cache_resolve_verify_deploy` (line 459) -- tries the source-store path, falls back to
     `$_root/.claude/scripts/verify-deploy.sh` (line 461-462).
  2. `gate_cache_target_mode` (line 468) -- `[ -d "$_root/agent-system/extensions" ]` is the
     entire function; it is a discriminator string ("source-store"/"deployed"), not a resource
     lookup, so it has no "fallback" to add -- reporting "deployed" when the directory is absent
     is already the correct and only sensible behavior.
  3. `gate_cache_resolve_ref` (line 520, the `sh:` case) -- tries the source-store path, falls
     back to `$_root/.claude/$_val` (line 522-523).
  4. `gate_cache_libdir_digest` (line 551) -- tries the source-store `scripts/lib` directory,
     falls back to `$_root/.claude/scripts/lib` (line 552).
  All three genuine lookups (1, 3, 4) already have the `.claude/scripts/...` fallback the
  dispatch asks for. `git log --oneline -- gate-cache-lib.sh` shows only three commits, all under
  task 416 (`918a9db2e`, `95b8dfab5`, `713d54675`), the last dated well before task 680 was
  created -- this is pre-existing, already-shipped code, not something task 680 needs to author.
- `gate-registry.data`'s gate 1 row (`Event-store files`) declares a literal, comma-separated
  `input_corpus` of six `.claude/...` paths -- resolved by `gate_cache_resolve_corpus`'s generic
  literal-path branch against the filesystem directly (`[ -f "$_root/$_e" ]`), which is layout-
  agnostic by construction and was never the broken half.
- `gate1_run`'s function body (in `verify-deploy.sh`) contains the literal strings
  `scripts/events-append.sh` and `scripts/events-query.sh` as part of a `for rel in ...` list,
  which `gate_cache_discover_invoked_scripts`'s textual scan picks up as `sh:` references (a
  deliberate, documented over-approximation -- see the library's own header). This sets
  `_found_sh=true`, which is what pulls `gate_cache_libdir_digest` into gate 1's implementation
  digest even though gate 1 does not really invoke an external script.
- `.claude/scripts/{gate-cache-lib.sh, verify-deploy.sh}` and
  `.claude/scripts/tests/{test-deploy-baseline-lib.sh, test-gate-cache-lib.sh}` are byte-identical
  to their source-store originals in this repository (confirmed via `diff -q`), so the
  deploy-freshness warning for the "core" extension noted in this dispatch's context does not
  affect any of the files this investigation touches.

### Root Cause of the Reported Test Failure

`test-deploy-baseline-lib.sh` (around its own line ~492-498) builds an isolated scratch target
(`VD_SCRATCH`) and, to give `gate_cache_implementation_digest` something real to resolve
`verify-deploy.sh`/`gate-registry.data`/`scripts/lib` against, does:

```bash
VD_REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"
...
ln -s "$VD_REPO_ROOT/agent-system" "$VD_SCRATCH/agent-system"
mkdir -p "$VD_SCRATCH/specs/.gate-cache"
```

`VD_REPO_ROOT` is the root of whichever repo the **suite itself** is currently executing from
(via `git rev-parse --show-toplevel`), not a property of `VD_SCRATCH`. This single `ln -s` is the
**only** mechanism the test uses to supply the implementation-digest inputs. It works only when
`$VD_REPO_ROOT/agent-system` exists -- i.e., only when the suite happens to be run from a
repository that itself still has the source-store tree. When the suite instead runs from a
genuinely deployed-only consumer repo (no `agent-system/` directory anywhere on disk, which is
exactly the scenario this task is about), the symlink target does not exist, so
`$VD_SCRATCH/agent-system` is a dangling symlink. `gate_cache_target_mode` correctly reports
"deployed" (the dangling symlink is simply not a directory), but the scratch target's
`.claude/scripts/` directory was populated by this same test with **only** the six synthetic
gate-1 corpus files (`events-append.sh`, `events-query.sh`, etc.) -- never a copy or symlink of a
real `verify-deploy.sh` or `scripts/lib/`. So `gate_cache_resolve_verify_deploy`'s `.claude/`
fallback also finds nothing, `gate_cache_implementation_digest` returns `CANNOT_COMPUTE`, no
`specs/.gate-cache/gate1.json` is ever written by the "warm the cache" priming call, the
"control" assertion that the second run prints `SKIP-CACHED` fails, and the subsequent
`chmod 000 "$VD_CACHE_FILE"` (Class 1) fails with "cannot access" because that file was never
created. This is a **test-fixture gap**, not a production defect: the fixture never arranged for
the deployed-layout fallback to have anything to find, in the one scenario (deployed-only
executing repo) where that fallback is the only path available.

### Live Reproduction (two independent constructions)

1. **Production behavior, direct**: built `$SCRATCH` containing only a copy of this repo's
   deployed `.claude/` tree plus `git init` (no `agent-system/` anywhere). Ran
   `bash .claude/scripts/verify-deploy.sh --skip-unchanged --only-gate 1 "$SCRATCH"` twice.
   - Run 1 (cold): full 6/6 `[PASS]`, and `specs/.gate-cache/gate1.json` was written with a real
     40-character key (`"key": "0bcfde663fc24c3acbd8eca173bf97e28949fa18"`).
   - Run 2 (warm): `[SKIP-CACHED] gate1 (Event-store files) -- inputs unchanged since ...`.
   - This directly satisfies the dispatch's acceptance criterion today, confirming item (1) needs
     no code change.
2. **Test-harness failure, direct**: built a second, separate genuinely deployed-only consumer
   repo (fresh `git init`, a copy of the deployed `.claude/` tree, no `agent-system/`) and ran the
   **unmodified** `.claude/scripts/tests/test-deploy-baseline-lib.sh` from inside it:
   `Results: 29 passed, 1 failed`, with the exact failure text
   `control: a genuinely matching warm-cache entry was expected to skip gate 1 but did not` and the
   exact `chmod: cannot access '.../specs/.gate-cache/gate1.json': No such file or directory`
   noise the dispatch quotes. This is a byte-for-byte match to the task description's observed
   symptom, confirming the diagnosis.
3. **Verified minimal fix**: patched only the scratch-setup block in a copy of
   `test-deploy-baseline-lib.sh` to branch on whether `$VD_REPO_ROOT/agent-system/extensions`
   exists:
   ```bash
   if [ -d "$VD_REPO_ROOT/agent-system/extensions" ]; then
     ln -s "$VD_REPO_ROOT/agent-system" "$VD_SCRATCH/agent-system"
   else
     ln -s "$VD_REPO_ROOT/.claude/scripts/verify-deploy.sh" "$VD_SCRATCH/.claude/scripts/verify-deploy.sh"
     ln -s "$VD_REPO_ROOT/.claude/scripts/lib" "$VD_SCRATCH/.claude/scripts/lib"
   fi
   mkdir -p "$VD_SCRATCH/specs/.gate-cache"
   ```
   Running this patched suite from the deployed-only consumer repo: `Results: 30 passed, 0 failed`.
   Running the SAME patched suite from the source store (temporarily swapped in, then restored
   byte-for-byte, confirmed via `diff`/`git status --porcelain` showing no residual change):
   also `Results: 30 passed, 0 failed` -- no regression on the already-working path.
4. **`test-gate-cache-lib.sh` from the deployed-only consumer repo** (unmodified): `Results: 28
   passed, 0 failed`. Every existing case passes today when run from a deployed-only repo,
   because `ROOT` there resolves to the deployed-only repo itself and every case that uses the
   real `ROOT` incidentally forces the `.claude/scripts/...` fallback paths this task cares about.
   However, Case 12 (component-1 invoke-body-change detection) and Case 13 (target-mode
   discrimination) both build their own synthetic fixtures, and **both of those synthetic
   fixtures carry an `agent-system/extensions` subtree** (`synth_vd_dir` is rooted at
   `$WORKDIR/synth-vd/agent-system/extensions/core/scripts`; Case 13's `mkdir -p
   "$synth_root/agent-system/extensions"`). Nothing in the suite builds a synthetic fixture with
   **no** `agent-system/` directory at all and then asserts a real (non-sentinel) implementation
   digest via the `.claude/scripts/...` fallback alone -- so there is no standing regression pin
   for the deployed-layout fallback independent of which repo happens to run the suite.

## Recommendations

- **Do not modify `gate-cache-lib.sh`.** Its `.claude/scripts/...` fallback (dispatch item 1) is
  already complete and independently re-verified in this research pass (see Live Reproduction #1
  above). A plan phase that tries to "add" this fallback would either produce a true no-op diff
  or, worse, risk introducing an unnecessary second implementation of already-correct logic. The
  plan should record this item as **verified-already-satisfied**, not drop it silently, so a
  future reader does not wonder why it was never touched.
- **Fix `test-deploy-baseline-lib.sh`'s scratch setup** (dispatch item 2) at the `VD_REPO_ROOT`
  / `ln -s "$VD_REPO_ROOT/agent-system" ...` / `mkdir -p "$VD_SCRATCH/specs/.gate-cache"` block
  (currently around lines 492-498): branch on whether `$VD_REPO_ROOT/agent-system/extensions`
  exists, keeping the current whole-directory `agent-system` symlink for the source-store case,
  and adding two new symlinks (`.claude/scripts/verify-deploy.sh`, `.claude/scripts/lib`) into the
  corresponding free paths under `$VD_SCRATCH/.claude/scripts/` for the deployed case. This exact
  patch was built and verified in this research pass (Live Reproduction #3): 30/0 from a
  constructed deployed-only consumer repo, 30/0 (unchanged) from the source store.
  - Interpretation note for the plan: the dispatch phrase "so the control and the three
    corruption classes run in both layouts" is best read as "the suite correctly supports being
    invoked from either layout" (source-store repo or deployed-only repo), not as "one single
    invocation must materialize both layouts simultaneously and assert both" -- a running repo is
    only ever in one layout at a time, and the verified fix above satisfies the former reading
    exactly, which is also the only reading consistent with the stated acceptance criterion
    ("both suites pass from the source store and from a deployed copy").
- **Add a dedicated deployed-layout case to `test-gate-cache-lib.sh`** (dispatch item 3),
  independent of Case 12/13's source-store-flavored synthetic fixtures: build a fresh synthetic
  root (its own `$WORKDIR` subdirectory, never reusing `synth_root` from Case 12/13 -- see Risks
  below) containing a synthetic `.claude/scripts/verify-deploy.sh` (mirroring Case 12's
  single-function synthetic-gate pattern) and a `.claude/scripts/lib/*.sh` file, but **no**
  `agent-system` directory anywhere under that root. Assert: (a) `gate_cache_target_mode` reports
  `"deployed"` for that root; (b) `gate_cache_implementation_digest` for the synthetic gate
  returns a real, non-sentinel digest; (c) changing the synthetic function body changes that
  digest (mirroring Case 12's own before/after assertion), proving the `.claude/scripts/...`
  fallback is what is actually being hashed, not an accidental pass-through.
- No other production file needs a change. The acceptance criterion
  (`verify-deploy.sh --skip-unchanged --only-gate 1` prints `SKIP-CACHED` on a second run in a
  deployed repo) already holds today and was independently re-confirmed in this research pass.

## Decisions

- Dispatch item (1) (the `gate-cache-lib.sh` layout fallback) is treated as **already satisfied**
  by existing code from task 416 (commits `95b8dfab5`, `713d54675`), not as new work for this
  task's plan. The plan should scope its phases to dispatch items (2) and (3) only, plus a
  verification step that re-confirms item (1)'s existing correctness (e.g., by re-running the
  Live Reproduction #1 steps above, or simply by both suites passing from a deployed copy once
  (2) and (3) land).
- The concrete edit site for item (2) is
  `agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh`, the scratch-setup
  block immediately preceding the `vd_full_run_check` function definition (currently around
  lines 492-498) -- edit the source store only, then redeploy, per this task's own description.

## Risks & Mitigations

- **Risk**: a reader who takes the dispatch's framing of item (1) at face value might attempt to
  rewrite already-correct `gate-cache-lib.sh` logic. **Mitigation**: this report cites the exact
  existing fallback line ranges (457-464, 515-531, 541-578) and the commits that added them, so a
  plan/implementation phase can verify directly rather than re-deriving from scratch.
- **Risk**: a new `test-gate-cache-lib.sh` deployed-layout case could accidentally reuse Case
  12/13's `synth_root` (which Case 13 deliberately populates with `agent-system/extensions`),
  producing a fixture that is not actually "no agent-system directory at all" and so silently
  fails to pin the thing it is meant to pin. **Mitigation**: give the new case its own, separate
  scratch directory (e.g. `$WORKDIR/synth-deployed`), never `synth_root`.
- **Risk**: over-reading "run in both layouts" as requiring simultaneous dual-layout fixtures in
  one process, producing unnecessarily complex test code. **Mitigation**: the verified
  layout-detect branch (single branch, chosen once per actual executing environment) is the
  simpler construction and was directly confirmed to satisfy the real acceptance criterion in
  both real-world invocation contexts (Live Reproduction #3).

## Context Extension Recommendations

- **Topic**: shell-script-testing / scratch-target fixture construction for gate-cache-aware
  suites.
- **Gap**: no existing context file documents that "symlink `agent-system` into a scratch target"
  is a layout-fragile pattern specific to whichever repo the suite is invoked from, and that a new
  test suite exercising `gate_cache_implementation_digest`/`gate_cache_composite_key` against an
  isolated scratch root must branch on `-d "$REPO_ROOT/agent-system/extensions"` the same way
  `gate-cache-lib.sh` itself does, rather than assuming a single symlink works everywhere.
- **Recommendation**: optionally add a short note to
  `context/standards/shell-script-testing.md` (or a new pattern file) capturing this fixture
  shape, so a future gate's test suite does not reintroduce the same class of layout-dependent
  false failure this task fixes.

## Appendix

- Search queries / commands used:
  - `grep -n "agent-system/extensions" gate-cache-lib.sh` (located all four occurrences)
  - `git log --oneline -- agent-system/extensions/core/scripts/lib/gate-cache-lib.sh` /
    `git show 713d54675 --stat` (established the fallback's prior-task provenance)
  - `awk -F'\t' '$1==1 {print}' gate-registry.data` (gate 1's declared `input_corpus`)
  - `awk '/^gate1_run\(\) \{/{...}' verify-deploy.sh` (gate 1's invoke body, explaining the
    textual `sh:` false-positive discovery)
  - `diff -q` between each source-store file and its `.claude/` mirror (ruled out deploy
    staleness as a factor)
  - Manual two-scratch-repo reproduction: a deployed-only consumer repo built from a copy of this
    repo's deployed `.claude/` tree plus `git init`, used to (a) directly exercise
    `verify-deploy.sh --skip-unchanged` end to end, and (b) run the unmodified and then a
    minimally-patched `test-deploy-baseline-lib.sh` from inside it.
  - `bash .claude/scripts/tests/test-gate-cache-lib.sh` run both from the source store and from
    the constructed deployed-only consumer repo.
