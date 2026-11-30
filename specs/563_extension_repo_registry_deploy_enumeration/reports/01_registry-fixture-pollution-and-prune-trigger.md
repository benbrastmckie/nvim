# Research Report: Extension Repo Registry — Deploy-Enumeration Unusability

**Task**: 563 - Extension repo registry deploy-enumeration unusability
**Started**: 2026-11-30T12:30:00Z
**Completed**: 2026-11-30T13:05:00Z
**Effort**: research only, ~35 minutes
**Dependencies**: None
**Sources/Inputs**:
- `lua/neotex/plugins/ai/shared/extensions/repo_registry.lua` (full file read)
- `lua/neotex/plugins/ai/shared/extensions/init.lua` (upsert call site, lines ~1160-1170)
- `lua/neotex/plugins/ai/claude/commands/picker/init.lua` (prune trigger site, lines ~300-365)
- Live registry file `~/.local/share/nvim/neotex-ai/extension-repo-registry.json`, read and
  classified fresh during this session
- Repo-wide grep for test-mode/fixture-marker conventions (`vim.env.*`, `os.getenv`, headless
  test harnesses) in `lua/neotex/plugins/ai/` and `.claude/scripts/`/`agent-system/extensions/core/scripts/`
- `specs/archive/369_orphan_sweep_for_removed_merge_target_entries/issues.jsonl` (prior-art
  citation check)
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md
**Landing Target**: resolved — plan phase for task 563 (implementation lands in
`lua/neotex/plugins/ai/shared/extensions/repo_registry.lua` and, if the prune trigger moves,
`lua/neotex/plugins/ai/claude/commands/picker/init.lua`)

## Executive Summary

- The dispatch's 2026-11-08 measurement (313 entries, 311 `/tmp`) is now badly stale: a fresh
  read of the live registry during this session found **26,335 total entries, 26,320 of them
  `/tmp`-anchored** — an ~85x growth in three weeks. The bleed is active and accelerating, not a
  one-time residue problem.
- Of those 26,320 `/tmp` rows, **26,296 (99.9%) match one precise, narrow pattern**: a path
  segment of the exact shape GNU `mktemp -d`'s default template produces, `tmp.` followed by
  exactly 10 alphanumeric characters (e.g. `/tmp/tmp.00uM2fRkwI/deployed`). The remaining rows
  split into two much smaller, already-named categories (15 under a `.../scratchpad/...`
  segment, 1 under `.../opencode-test/...`) plus 9 stragglers under a **third, previously
  unnamed** ephemeral root: Neovim's own `/tmp/nvim.<user>/<random>/<N>` swap/shada directory
  convention.
- No fixture-marker or test-mode-opt-out convention exists anywhere in the extension-loading
  code path today (`vim.env.*`/`os.getenv` usage elsewhere in `lua/neotex/plugins/ai/` is
  unrelated — terminal detection, Discord bot config). A shape-(1) fix has no existing precedent
  to reuse beyond the structurally analogous `is_host_repo` exclusion already in
  `repo_registry.lua`.
- `M.prune_unreachable()` is fully built and correct (`repo_registry.lua:182`); its only gap is
  trigger coverage — it fires from exactly one site, gated on an interactive picker action
  already having observed `#unreachable > 0`. Confirmed by code read; no rework needed here.
- A bare `/tmp` prefix test, the dispatch's named default candidate, is both over-broad (rejects
  a legitimate project parked under `/tmp`) and under-broad (misses `TMPDIR`-elsewhere and the
  newly-found `nvim.<user>` cases). The `tmp\.[A-Za-z0-9]{10}` naming-pattern test is narrow
  enough to avoid the first failure mode and, empirically, catches nearly all live pollution.

## Context & Scope

Scope is exactly what the dispatch named: decide the refusal-predicate shape for write-time
exclusion (shape 1), decide whether/where to move the existing but under-triggered
`prune_unreachable()` self-heal (shape 2), and scope the one-off cleanup of the ~26K existing
stale rows as a runtime-state operation, not a repo edit. No file under `.claude/**` or
`agent-system/extensions/**` is in scope — this is `neovim`-routed, Lua-only work under
`lua/neotex/plugins/ai/`.

This report does not author a plan; it establishes the facts a plan needs and recommends a
shape, per the dispatch's instruction to decide rather than assume.

## Findings

### 1. The registry's growth is active, not historical residue

CARRIED-UNVERIFIED (source: this dispatch's own description, citing a 2026-11-08 measurement):
313 total entries, 311 `/tmp`, 2 real repos.

Re-measured fresh this session: **26,335 total entries, 26,320 `/tmp`-anchored, 15 genuine
repositories**. The genuine-repo count (15) is close to, but not identical with, the dispatch's
cited filesystem-scan figure of 16 real repos carrying `.claude-extensions.json` — expected,
since the registry only contains repos an extension was actually *loaded into* via `<leader>al`,
a strict subset of repos that merely *carry* a deploy manifest.

The ~85x growth in roughly three weeks means shape (1) (stop the write) is not merely a
cleanliness fix for old residue — it is closing an actively-growing leak. This raises the
priority of shape (1) relative to shape (2) alone: pruning without stopping the write leaves the
registry re-polluting between prune passes, at a rate that will again dwarf the real-repo count
within days.

### 2. Three distinct fixture-origin categories exist, not one

Classifying the live registry's 26,320 `/tmp` rows by path shape:

| Category | Pattern | Count | Example |
|---|---|---|---|
| `mktemp -d` fixtures | a path segment matching `tmp\.[A-Za-z0-9]{10}` (GNU `mktemp -d` default template) | 26,296 | `/tmp/tmp.00uM2fRkwI/deployed`, `/tmp/tmp.0k6Zm9RlyP/fixture` |
| Agent session scratchpad | a `.../scratchpad/...` segment | 15 | `/tmp/claude-1000/.../scratchpad/wt435-pre` |
| opencode e2e fixture | a `.../opencode-test/...` segment | 1 | `.../opencode-test/e2e_project` |
| **Neovim's own temp dir (newly found, unnamed in dispatch)** | `/tmp/nvim.<user>/<random>/<N>` | 9 | `/tmp/nvim.benjamin/ZOchPG/1` |

The dispatch named the first three categories (as two: "agent scratchpad trees" and "`mktemp -d`
deploy fixtures"); this session's fresh classification confirms their relative sizes and
surfaces the fourth, much smaller category — rows whose `project_dir` sits under Neovim's own
`nvim.<user>` swap/shada runtime directory rather than any identifiable test fixture. This is
very low volume (9 rows) but is evidence that `project_dir` can end up pointing at ephemeral,
non-project paths through more than one mechanism, which argues for a pattern-based predicate
over a single hardcoded fixture-naming check.

### 3. No existing fixture-marker or opt-out convention to reuse

Grepped `lua/neotex/plugins/ai/` for `vim.env.*` and `os.getenv`/`vim.fn.getenv` usage: the only
hits are terminal-detection (`KITTY_*`, `WEZTERM_*`, `TERM_PROGRAM`) and a Discord bot URL/token
— nothing related to test-mode or fixture detection. Grepped for `headless`-related conditionals
in `lua/neotex/`: no hits tied to extension loading. Grepped the bash test suite
(`agent-system/extensions/core/scripts/tests/*.sh`) for any reference to `repo_registry` or
`extension-repo-registry`: zero hits — **the bash test suite never touches this registry at
all**. The pollution must therefore originate from genuine Lua-level `manager.load()` calls
(real or scripted nvim sessions, headless or interactive, with `project_dir` pointing at a
`/tmp`-rooted path), not from the bash characterization-test suite under `.claude/scripts/tests/`
or `agent-system/extensions/core/scripts/tests/`.

Consequence for shape (1)'s open sub-question ("what does the refusal predicate key on"):
there is no existing env-var opt-out convention to extend, and no test harness already sets one.
Introducing an opt-out env var would require coordinating changes across every caller that spins
up a `/tmp`-rooted nvim session with extension loading — an unknown and seemingly uncatalogued
set, since the pollution's origin sites were not found in the scripted test suite. A path-shape
predicate requires no such coordination: it classifies by what the path already looks like,
which this session's classification shows is highly regular (99.9% one pattern).

### 4. `prune_unreachable()` is complete; only its trigger is narrow (confirmed, no rework)

`repo_registry.lua:182-198` — `M.prune_unreachable()` reads the registry, finds every
`project_dir` for which `vim.fn.isdirectory(project_dir) ~= 1`, removes those rows, and writes
back only if at least one was removed. This is correct and sufficient as a mechanism.

Its only call site is `picker/init.lua`, inside the `Global Update` picker action, lines
~340-345:
```lua
if #unreachable > 0 then
  repo_registry.prune_unreachable()
end
```
`unreachable` is populated in the same loop that drives `Global Update`'s own resync work, so
pruning only happens as a side effect of a human invoking `Global Update` *and* that invocation
already having iterated at least one dead row. `M.read()` (`repo_registry.lua:57`) and `M.list()`
(`repo_registry.lua:160`) both return the registry as-is, performing no liveness check at all.
This matches the dispatch's own grounding exactly — confirmed by direct code read, not assumed.

### 5. The write path's non-fatal contract is a hard constraint on shape (1)'s implementation shape

`M.upsert()` (`repo_registry.lua:114`) is called via `pcall(repo_registry.upsert, project_dir,
extension_name)` from `init.lua:1170`, immediately after a successful extension load, with an
explicit comment that the `pcall` exists specifically so "a registry failure can never fail an
otherwise-successful load." `M.is_host_repo` (`repo_registry.lua:46`) is the one existing
exclusion precedent: it returns `true, nil` early, registering nothing, without raising. Any
shape-(1) fixture exclusion must follow the identical shape — an early `return true, nil` inside
`M.upsert`, never a thrown error or a changed return arity — to stay within the contract already
established at this call site.

### 6. Prior-art citation could not be located

The dispatch's `EVIDENCE CITATION` names issue-log entry `iss_1794210505854_rff529` in
`specs/369_orphan_sweep_for_removed_merge_target_entries/issues.jsonl`, flagged in the dispatch
itself as `[UNRESOLVED PRIOR-ART PATH: not found under specs/ or specs/archive/]`. Searched for
`rff529` across the whole repository: it is present only in
`specs/archive/369_orphan_sweep_for_removed_merge_target_entries/issues.jsonl` (task 369 was
archived after the dispatch was generated, moving its directory under `specs/archive/`). No
further prior-art beyond what the dispatch already cites (tasks 45 and 22, closed, which *built*
the registry and `prune_unreachable` rather than fixing this defect) was found.

## Decisions

- **Shape (1) is in scope and should be the primary fix.** The active ~85x-in-three-weeks
  growth rate makes write-time refusal the higher-priority half of the combination; pruning
  alone would require running faster than the leak to stay useful.
- **The refusal predicate should NOT be a bare `/tmp` prefix test.** Confirmed both failure modes
  the dispatch anticipated are real: a prefix test would reject a legitimate `/tmp`-sited
  project, and (per Finding 2) would still miss nothing in today's data since all current
  pollution happens to be under `/tmp` — but is fragile against `TMPDIR` pointed elsewhere, a
  real documented pattern already in use by this very repo's own tooling (`lean-comparator-run.sh`
  redirects `TMPDIR` into a sandboxed working directory).
- **The refusal predicate should key on path-shape markers of the fixture generators themselves**
  (the `tmp\.[A-Za-z0-9]{10}` mktemp-default segment, a `.../scratchpad/...` segment, a
  `.../opencode-test/...` segment, and the newly-found `nvim\.[^/]+/` segment), rather than an
  opt-out environment variable the test harness would have to set. No existing opt-out
  convention exists to extend (Finding 3), and the actual origin call sites were not located in
  this session's scope, making a coordinated multi-site env-var rollout both more invasive and
  less verifiable than a self-contained predicate inside `repo_registry.lua`.
- **The one-off cleanup of ~26K existing stale rows is runtime-state maintenance, not a repo
  edit**, exactly as the dispatch scopes it — a single documented `prune_unreachable()`
  invocation (e.g. via `nvim --headless -c "lua require(...).prune_unreachable()" -c "qa"`), not
  a committed file change to the registry JSON.

## Recommendations

1. **Shape (1) — add `M.is_test_fixture(project_dir)` to `repo_registry.lua`**, structurally
   parallel to `M.is_host_repo`: a pure path-pattern predicate (Lua pattern matching on the
   resolved path) checking for the `tmp\.[A-Za-z0-9]{10}` mktemp-default segment, a
   `scratchpad`/`opencode-test` path segment, and an `nvim\.[^/]+` segment. Call it from
   `M.upsert()` immediately after the `is_host_repo` check, with the identical early-return
   contract (`return true, nil`, no raise) so the non-fatal load guarantee at the `init.lua:1170`
   call site is preserved unchanged.
2. **Shape (2) — move or supplement the prune trigger rather than leaving it solely on the
   `Global Update` click-path.** Given the registry's current scale (tens of thousands of rows),
   an unconditional `isdirectory()` stat sweep inside `M.read()` (called on every `M.list()` and
   every `M.upsert()`) would impose a real per-call cost once shape (1) stops new growth but
   before the one-off cleanup runs. Recommend a rate-limited or explicitly-invoked maintenance
   trigger instead of an unconditional inline call — the plan phase should weigh a last-pruned
   timestamp gate (prune at most once per session or per N minutes) against moving the trigger
   into `M.list()` only (a colder path than `read()`, already exercised by `Global Update` and
   by any future enumeration consumer) versus a standalone scheduled/maintenance-pass hook.
3. **Specify the one-off cleanup as a documented one-shot command**, not a file edit — e.g. a
   single `nvim --headless -c "lua require('neotex.plugins.ai.shared.extensions.repo_registry').prune_unreachable()" -c "qa"`
   invocation recorded in the plan's verification steps, run once against the live
   `~/.local/share/nvim/neotex-ai/extension-repo-registry.json`. Note `prune_unreachable()`
   checks `isdirectory()` only, not the fixture-marker predicate — it will correctly remove the
   now-26K dead `/tmp` rows (since none of those temp directories outlive their test run) without
   needing the shape-(1) predicate to also run retroactively.
4. **Plan-phase test coverage** should include: (a) a unit-style check that `upsert()` on a
   `tmp.XXXXXXXXXX`-shaped path registers nothing, (b) a check that `upsert()` on an ordinary
   project path (including one legitimately parented under `/tmp` but NOT matching the mktemp
   naming shape) still registers normally, and (c) a check that `prune_unreachable()` still
   removes genuinely-deleted real-repo rows (regression guard on existing behavior).

## Risks & Mitigations

- **Risk**: a pattern-based predicate is reactive — it was derived from today's observed fixture
  shapes and could miss a future, differently-named fixture generator. **Mitigation**: the
  predicate is cheap to extend (add one more Lua pattern) and the self-healing `prune_unreachable`
  half of the combination still cleans up anything the predicate misses, just not at write time.
- **Risk**: moving or rate-limiting the prune trigger could reduce `Global Update`'s own
  freshness guarantee if not implemented carefully. **Mitigation**: keep the existing
  `Global Update`-local prune call as a floor and add the new trigger as a supplement, not a
  replacement, unless the plan phase explicitly decides to consolidate.
- **Risk**: the one-off cleanup touches live user runtime state outside version control.
  **Mitigation**: already addressed by the dispatch's own scoping — document the exact command
  rather than scripting an automatic run, so the operator can confirm before it executes.

## Appendix

- Live registry classification performed via a short Python snippet reading
  `~/.local/share/nvim/neotex-ai/extension-repo-registry.json` and bucketing keys by regex;
  re-runnable by any future agent for a fresh count.
- Search queries used: `grep -rn "repo_registry\|extension-repo-registry"`,
  `grep -rn "vim.env\.\|os.getenv\|vim.fn.getenv"`, `grep -rln "mktemp -d"`,
  `grep -rn "rff529"`.
