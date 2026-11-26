# Research Report: Task #708

**Task**: 708 - CI absolute source_dir breaks deploy
**Started**: 2026-11-25T00:00:00Z
**Completed**: 2026-11-25T00:00:00Z
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**: - Codebase exploration (agent-system/ source store, lua/neotex/plugins/ai/shared/extensions/*.lua), live reproduction in a scratch git worktree, .github/workflows/check-extension-docs.yml
**Artifacts**: - specs/708_ci_absolute_source_dir_breaks_deploy/reports/01_ci-deploy-source-dir-resolution.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Re-measured and CONFIRMED the dispatch's narrow factual claim: the committed
  `.claude-extensions.json` declares all eight extensions' `source_dir` as an absolute path
  rooted at `/home/benjamin/.config/nvim/agent-system/extensions/<name>`.
- However, mechanical reproduction shows this field is **not the cause** of the observed CI
  failure. The "Extension not found: core" error is reproducible in full by overriding `HOME`
  alone, with `.claude-extensions.json` completely untouched, and is fixed by passing an
  explicit `global_dir` argument to `ext_config.claude()`, again with `.claude-extensions.json`
  completely untouched. The field plays no causal role in this specific failure.
- The true cause: `neotex.plugins.ai.shared.extensions.config`'s `M.claude()`/`M.opencode()`
  default their `global_dir` parameter to `vim.fn.expand("~/.config/nvim")` when no argument is
  given. `deploy-headless.sh` (2 call sites) and `verify-deploy.sh` (2 call sites) call
  `ext_config.claude()` with **no argument**, even though both scripts already parse and hold a
  `MINIMAL_INIT_DIR` variable carrying exactly the checkout path that should be used instead. On
  the authoring machine, `HOME=/home/benjamin` happens to make the hardcoded default coincide
  with the real checkout path, masking the bug locally; on a GitHub Actions runner (`HOME=
  /home/runner`, checkout at `$GITHUB_WORKSPACE=/home/runner/work/<repo>/<repo>`), the default
  resolves to a directory that does not exist, so the extension-discovery scan
  (`manifest.list_extensions`) finds nothing and `manifest.get_extension('core', ...)` returns
  `nil`, producing exactly the observed `DEPLOY_ERROR bootstrap: Extension not found: core`.
- Recommended approach: fix is scoped to `deploy-headless.sh` and `verify-deploy.sh` — thread
  `MINIMAL_INIT_DIR` through to `ext_config.claude(...)` at all 4 call sites when
  `--minimal-init` is active, leaving the no-arg default path (ordinary interactive/local
  redeploy) byte-for-byte unchanged. This does **not** require choosing between the dispatch's
  shape (a) and shape (b) for `.claude-extensions.json`'s own `source_dir` field, because that
  field is not in the causal chain for this failure. A genuinely separate, lower-severity
  portability gap in that field IS real (see Findings) and is left to the plan's discretion as
  optional/deferred scope, not required to satisfy this record's VERIFY BY criterion.

## Context & Scope

Researched why `full-gate-suite`'s "Deploy .claude/ from the source store" step
(`.github/workflows/check-extension-docs.yml`, job `full-gate-suite`) fails in under 12 seconds
on every run with `DEPLOY_ERROR bootstrap: Extension not found: core`. The dispatch asserted a
specific root cause (the committed `.claude-extensions.json`'s absolute `source_dir` fields) and
asked for (1) re-measurement of that factual claim and (2) a mechanical enumeration of every
`source_dir` consumer in the source store, to choose between two resolution shapes. This research
re-measured the claim, built the consumer list, and — critically — tested the claimed causal
mechanism directly via reproduction, which falsified it and surfaced the actual mechanism.

Out of scope (per dispatch): fixing the uncommitted `.claude-extensions.json`'s 1748/1747-line
reflow churn — a real, separate problem, noted below for a future record, not touched here.

## Findings

### Codebase Patterns

**Confirmed, re-measured fact**: every one of the eight declared extensions in the committed
`.claude-extensions.json` carries an absolute `source_dir` of the form
`/home/benjamin/.config/nvim/agent-system/extensions/<name>`:

```
lean: /home/benjamin/.config/nvim/agent-system/extensions/lean
sapience: /home/benjamin/.config/nvim/agent-system/extensions/sapience
nix: /home/benjamin/.config/nvim/agent-system/extensions/nix
email: /home/benjamin/.config/nvim/agent-system/extensions/email
approvals: /home/benjamin/.config/nvim/agent-system/extensions/approvals
literature: /home/benjamin/.config/nvim/agent-system/extensions/literature
core: /home/benjamin/.config/nvim/agent-system/extensions/core
nvim: /home/benjamin/.config/nvim/agent-system/extensions/nvim
```

**The actual deploy/discovery pipeline never reads this field as an input.** Traced the full
call chain `deploy-headless.sh` → inline `nvim --headless -c "lua ... manager.load('core', ...)
... manager.resync_all(...)"` → `lua/neotex/plugins/ai/shared/extensions/init.lua`'s
`manager.load` → `manifest_mod.get_extension(name, config)` →
`lua/neotex/plugins/ai/shared/extensions/manifest.lua`'s `M.list_extensions(config)`. That
function does a **fresh directory scan** of `config.global_extensions_dir` every time
(`vim.fn.readdir(extensions_dir, ...)`, `extension_path = extensions_dir .. "/" .. entry`) — it
never reads `.claude-extensions.json` at all for this purpose. `resync_all` likewise only reads
the state file to get the **list of loaded extension names** (`manager.list_loaded`), then calls
`manager.load` per name, which re-derives `source_dir` fresh via the same disk scan every time.
The `source_dir` value recorded into `.claude-extensions.json` (`state.lua`'s `mark_loaded`,
`source_dir = manifest._source_dir`) is write-only telemetry for human/agent reference and for a
handful of fail-soft freshness/attribution helpers (see below) — it is never read back in by the
deploy engine to resolve where to copy files from.

**`config.global_extensions_dir` is the actual single point of failure.**
`lua/neotex/plugins/ai/shared/extensions/config.lua`:

```lua
function M.claude(global_dir)
  global_dir = global_dir or vim.fn.expand("~/.config/nvim")
  return M.create({
    ...
    global_extensions_dir = global_dir .. "/agent-system/extensions",
    ...
  })
end
```

`deploy-headless.sh` calls `ext_init.create(ext_config.claude())` with **no argument** at both
its call sites (default-mode bootstrap/resync and `--wipe` mode). `verify-deploy.sh` does the
same at both of its call sites (`manager.verify_all`, `manager.find_orphans`). All four already
have `MINIMAL_INIT_DIR` in scope at the point of the call (used immediately above to build
`NVIM_ARGS+=(--clean --cmd "set rtp+=${MINIMAL_INIT_DIR}")`), but none of them pass it through to
`ext_config.claude()`.

**This exact gap is independently documented elsewhere in the codebase**, corroborating the
finding from a different angle: `agent-system/extensions/core/scripts/tests/
test-deploy-propagation.sh`'s header comment states plainly: *"deploy-headless.sh always reads
extension SOURCE content from the real `~/.config/nvim` checkout (global_source_dir has no
override plumbed through `sync.load_all_globally`'s `config` argument -- see manager.load's
counterpart, which DOES accept a source override via extensions/config.lua's `global_dir`
parameter)."* This was written before this task and already names the identical architectural
gap (the parameter exists on `manager.load`'s path via `config.lua`, but nothing plumbs a real
override into it from `deploy-headless.sh`).

**Live reproduction (mechanical, not reasoning-only).** In a scratch `git worktree` at an
unrelated path with `.claude-extensions.json` left completely unmodified (`source_dir` fields
still absolute, still pointing at `/home/benjamin/...`):

1. Running `deploy-headless.sh --minimal-init <worktree> <worktree>` with `HOME` overridden to an
   empty fake-home directory reproduced the exact failure:
   ```
   ERROR: headless deploy failed.
   DEPLOY_ERROR bootstrap: Extension not found: core
   [deploy-headless] RESULT=not_landed
   ```
2. Calling the Lua layer directly with the same `HOME` override but passing the worktree path
   explicitly — `ext_config.claude('<worktree>')` instead of `ext_config.claude()` — succeeded
   (`manager.load('core', ...)` returned `ok=true succ=true err=nil`), with
   `.claude-extensions.json`'s `source_dir` fields verified unchanged and still absolute
   immediately afterward.

This is conclusive: the absolute, machine-specific `source_dir` value recorded in
`.claude-extensions.json` is neither necessary nor sufficient to explain the CI failure. The
failure is 100% attributable to the unplumbed `global_dir` default in `config.lua`, triggered
only because `HOME` differs from the checkout path (true on every GitHub Actions runner, true on
any second clone whose owner's `$HOME` differs from the authoring machine's).

### Consumer Enumeration (mechanical: `grep -rl "source_dir"` over `agent-system/`, excluding the
deployed `.claude/` mirror and excluding `agent-system/extensions/filetypes/**`'s unrelated local
variable of the same name meaning "the directory a converted file's source lives in")

51 files reference the string `source_dir`. Classified into three groups:

**Group 1 — the actual CI-breaking call sites (not field consumers at all; `config.lua`'s
parameter, never `.claude-extensions.json`'s field)**:
- `agent-system/extensions/core/scripts/deploy-headless.sh` — 2 call sites (`ext_config.claude()`
  in default-mode bootstrap and in `--wipe` mode)
- `agent-system/extensions/core/scripts/verify-deploy.sh` — 2 call sites (`manager.verify_all`,
  `manager.find_orphans`)

**Group 2 — genuine `.claude-extensions.json` `source_dir`-FIELD consumers, all independently
fail-soft on a nonexistent/foreign `source_dir`** (none of these abort a build; each degrades a
specific feature):
- `scripts/lib/common.sh` — repo-root fallback resolution via `.extensions.core.source_dir`'s
  parent; skips the fallback if the directory does not exist.
- `scripts/lib/central-log-lib.sh` — resolves a source-store repo's toplevel for log-path
  purposes; falls through if no extension's `source_dir` resolves.
- `scripts/lib/deploy-freshness-lib.sh` / `scripts/check-deploy-freshness.sh` — per-extension
  staleness check (`source_dir` + `source_git_head` vs. recomputed git log); prints
  `CANNOTVERIFY` on a missing/foreign `source_dir`. `check-deploy-freshness.sh`'s own header
  states it "ALWAYS EXITS 0 ... this is not a preflight gate."
- `scripts/check-consumer-freshness.sh` — cross-repo fleet staleness audit; prints `?` per
  unreachable `source_dir`. Not run in this repo's CI (opt-in, whole-fleet, explicitly excluded
  by the workflow's own header comment).
- `scripts/deploy-root-guard.sh` — refuses direct execution of certain scripts from the source
  store when a deployed copy's resolution via `.extensions.core.source_dir` is unavailable;
  degrades gracefully, does not crash.
- `scripts/system-defect-record.sh` — resolves an agent `.md` file's true source-store path via
  each extension's `source_dir` for defect-record attribution; skips entries whose `source_dir`
  is not a directory.
- `scripts/sync-manifest-scripts.sh`, `scripts/lint/lint-dead-command-recommendations.sh` —
  prose/logic referencing the same `core.source_dir` indirection pattern as a fallback path.
- `scripts/lib/source-store-path-lib.sh` — commit-time `file_scope` classification
  (SOURCE_STORE vs. IN_REPO vs. OUT_OF_REPO); explicitly documented "FAIL-SOFT POSTURE": a
  missing/nonexistent `source_dir` resolves to `IN_REPO`, "reproducing today's (pre-existing)
  behavior exactly."
- `hooks/validate-meta-write.sh` — advisory-only hook message instructing an agent to resolve
  `.extensions.<name>.source_dir`; the instruction's *content* is correct on any machine, but
  the *literal path value* an agent would read from a foreign checkout's `.claude-extensions.json`
  would be wrong (points at the authoring machine).
- `scripts/git-commit-phase.sh` — one explanatory comment referencing the same indirection; no
  direct read.
- `rules/source-store-deploy-boundary.md` and its narrative doc
  (`context/standards/source-store-deploy-boundary-narrative.md`) — the prose procedure agents
  follow ("read `.extensions.<name>.source_dir`... and edit under that entry's `source_dir`
  instead") is the human/agent-facing analogue of the same gap: on a checkout whose
  `.claude-extensions.json` was authored elsewhere, the named path does not exist locally.
- Remaining prose/doc references (`docs/architecture/extension-system.md`,
  `docs/architecture/handoff-schema.md`, `context/formats/issue-log.md`,
  `context/formats/plan-format.md`, `context/guides/loader-reference.md`,
  `context/patterns/regeneration-is-manual-only.md`,
  `context/patterns/system-defect-discrimination.md`, `context/repo/project-overview.md`,
  `context/standards/git-staging-scope.md`, `context/standards/shell-script-testing.md`,
  `agents/planner-agent.md`, `commands/meta.md`, `merge-sources/claudemd.md`,
  `agent-system/extensions/lean/context/project/lean4/patterns/plan-authoring-gate-collisions.md`)
  — documentary references to the same resolution procedure; no independent logic.

**Group 3 — test coverage** (not production consumers): 19 files under
`scripts/tests/*.sh` reference `source_dir`, exercising the Group 1/2 scripts above (notably
`test-source-store-path-lib.sh`, `test-deploy-propagation.sh`, `test-consumer-freshness.sh`,
`test-deploy-freshness.sh`). None of these tests currently exercises `--minimal-init` under a
`HOME` that differs from the checkout path, which is why the Group-1 gap was never caught by the
existing suite.

### External Resources

Not applicable — this is a self-contained Lua/shell architecture question internal to this
repository; no external library or API research was needed.

## Recommendations

- **Primary fix (required to satisfy this record's VERIFY BY criterion)**: in
  `agent-system/extensions/core/scripts/deploy-headless.sh` (both `ext_config.claude()` call
  sites, default-mode and `--wipe`) and `agent-system/extensions/core/scripts/verify-deploy.sh`
  (both call sites, `verify_all` and `find_orphans`), pass `MINIMAL_INIT_DIR` through as the
  `global_dir` argument to `ext_config.claude(...)` whenever `--minimal-init` is active, leaving
  the call exactly as-is (no argument, preserving today's `~/.config/nvim` default) when
  `--minimal-init` is not passed. Because `global_dir = global_dir or vim.fn.expand(...)` in
  `config.lua` treats an empty string as truthy (not falsy), the shell-side construction must
  conditionally omit the argument entirely rather than pass an empty-string literal — e.g. build
  a `GLOBAL_DIR_LUA_ARG` shell variable that is either empty or a quoted Lua string literal, and
  splice it into the inline `lua` command only when `MINIMAL_INIT_DIR` is non-empty. This is a
  change to 2 files already in the source store, with no change to `.claude-extensions.json`'s
  schema and no change to any of its consumers in Group 2 above.
- **Do not frame the fix as a choice between the dispatch's shape (a) and shape (b)** for
  `.claude-extensions.json`'s `source_dir` field — that field is not in the causal chain for the
  CI failure this record owns, as demonstrated by reproduction. Re-scope the plan's "WHAT THIS
  RECORD OWNS" language accordingly: the record's own goal ("a fresh checkout at an arbitrary
  path deploys cleanly") is fully achieved by the primary fix above, independent of
  `.claude-extensions.json`'s field shape.
- **Secondary, optional scope** (addresses the dispatch's literally-posed question, for the
  Group 2 consumers only, none of which gates CI today): if the plan author judges the degraded
  functionality worth fixing now (staleness detection permanently `CANNOTVERIFY`/`?` on any
  second clone or CI run; the `source-store-deploy-boundary.md` resolution procedure naming a
  path that does not exist on a non-authoring machine), shape (b) — resolver-side acceptance of
  a relative `source_dir` with the existing absolute form still honored as a legacy input when it
  exists — is the smaller, additive change across the ~9 Group-2 script consumers, matching the
  dispatch's own suggested starting point. This can be deferred to a separate record without
  blocking the primary fix, since every Group 2 consumer is already fail-soft by design.
- **Add regression coverage** mirroring the reproduction performed here: a test invoking
  `deploy-headless.sh --minimal-init <scratch-dir> <scratch-dir>` under an overridden `HOME` that
  does not contain `agent-system/extensions`, asserting a landed deploy (`RESULT=
  landed_verify_clean` or at least not `not_landed`/"Extension not found"). This closes the gap
  `test-deploy-propagation.sh`'s own header already flagged as a known limitation
  ("global_source_dir has no override plumbed through").
- **Do not fold the `.claude-extensions.json` reflow-churn problem into this record** — confirmed
  present (1748/1747-line diff on a 3495-line file in the uncommitted working tree vs. the
  committed copy) but explicitly out of scope per the dispatch; worth a dedicated future record on
  generation-order stability.

## Decisions

- Treated the dispatch's "ROOT CAUSE, VERIFIED" section as a hypothesis to re-test, not as a
  given, per its own instruction to "re-measure... not carry" the absolute-`source_dir`
  observation — and per the general research obligation to report what mechanical investigation
  actually shows rather than accept an unverified causal claim. The hypothesis was tested via
  direct reproduction and falsified for the specific CI-failure mechanism; the plan should treat
  the primary fix target as `config.lua`'s `global_dir` plumbing through `deploy-headless.sh`/
  `verify-deploy.sh`, not `.claude-extensions.json`'s schema.
- Excluded `agent-system/extensions/filetypes/**`'s uses of `source_dir` from the consumer
  enumeration after confirming by direct read that they are unrelated local shell variables
  (`source_dir=$(dirname "$source_path")`, meaning "the directory a file being converted lives
  in"), not the extension manifest's `source_dir` field.
- Did not propose or draft the shape (a)/(b) schema change for `.claude-extensions.json` itself,
  since it is not required to close this record's own VERIFY BY criterion; left that choice,
  scoped as optional secondary work, to the plan.

## Risks & Mitigations

- **Risk**: fixing only `deploy-headless.sh` without also fixing `verify-deploy.sh` would leave
  the CI workflow's second step ("Run the full gate suite (verify-deploy.sh, no --skip-slow)")
  failing the same way, since it also calls `ext_config.claude()` with no argument at two call
  sites. **Mitigation**: the plan must cover all 4 call sites (2 + 2), not just
  `deploy-headless.sh`'s.
- **Risk**: naively passing `"${MINIMAL_INIT_DIR}"` unconditionally (even when empty) into the
  Lua call would silently change default-mode (no `--minimal-init`) behavior, since
  `config.lua`'s `global_dir or vim.fn.expand(...)` treats an empty string as truthy, not nil.
  **Mitigation**: construct the Lua argument conditionally in bash (empty vs. a quoted literal),
  verified against both code paths before landing.
- **Risk**: the `--wipe` mode call site in `deploy-headless.sh` is easy to miss since it is a
  separate `output=$(...)` block from the default-mode bootstrap call. **Mitigation**: the
  consumer enumeration above explicitly lists it as a second, distinct call site requiring the
  same fix.
- **Risk**: relying solely on reasoning (not reproduction) to validate the eventual fix would
  repeat the exact failure mode this research report corrects for the dispatch's original claim.
  **Mitigation**: the dispatch's own VERIFY BY criterion already requires deploying into a
  temporary clone/worktree at an unrelated path, not merely reasoning about it — the
  implementation phase should reuse the same scratch-worktree + `HOME`-override reproduction
  technique demonstrated in this report's Findings section.

## Context Extension Recommendations

- **Topic**: `deploy-headless.sh`/`verify-deploy.sh`'s `--minimal-init` contract and
  `config.lua`'s `global_dir` parameter.
- **Gap**: no existing context file documents that `--minimal-init DIR` controls only the nvim
  runtime path (`rtp+=DIR`) and does **not** automatically become the extension-discovery
  `global_dir` — a reader of `deploy-headless.sh`'s own header comment could reasonably assume
  the two are the same, which is exactly the assumption this record's dispatch made.
  `test-deploy-propagation.sh`'s header comment is the only place that currently states the real
  contract, and it is phrased as a limitation note for its own harness, not as general
  documentation.
  `context/patterns/ci-deploy-tree-bootstrap.md` (referenced by the workflow's own comments) is
  the natural home for this clarification once the fix lands.
- **Recommendation**: after the fix lands, update
  `agent-system/extensions/core/context/patterns/ci-deploy-tree-bootstrap.md` (or create it, if
  it does not yet exist under that exact name) to state explicitly that `--minimal-init DIR`
  threads `DIR` through to both the nvim runtime path and the extension-manager `global_dir`,
  and that `.claude-extensions.json`'s recorded `source_dir` field is write-only telemetry never
  consumed by the deploy engine itself — the single fact this entire research report had to
  establish mechanically because it was not written down anywhere.

## Appendix

- Search queries used: `jq -r '.extensions | to_entries[] | "\(.key): \(.value.source_dir)"' .claude-extensions.json`; `grep -rln "source_dir" agent-system/ .claude/`; `grep -rn "ext_init\.create\|ext_config\." agent-system/`; targeted `grep -n` passes over `config.lua`, `manifest.lua`, `init.lua`, `state.lua`, `deploy-headless.sh`, `verify-deploy.sh`.
- Reproduction commands (full transcript retained in this session; summarized in Findings):
  `git worktree add --detach <scratch> HEAD`; `env HOME=<fake-empty-home> bash
  agent-system/extensions/core/scripts/deploy-headless.sh --minimal-init <scratch> <scratch>`
  (reproduces failure); direct `nvim --headless --clean --cmd "set rtp+=<scratch>"` invocation
  calling `ext_config.claude('<scratch>')` explicitly under the same `HOME` override (confirms
  fix), with `.claude-extensions.json`'s `source_dir` fields read and confirmed unchanged
  immediately before and after each run.
- References: `.github/workflows/check-extension-docs.yml` (job `full-gate-suite`);
  `lua/neotex/plugins/ai/shared/extensions/{config,manifest,init,state}.lua`;
  `agent-system/extensions/core/scripts/{deploy-headless.sh,verify-deploy.sh}`;
  `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh`.
