# Research Report: A Trustworthy Repo Registry for the Dashboard

**Task**: 762 - Trustworthy repo registry for dashboard
**Started**: 2026-12-05T08:30:00Z
**Completed**: 2026-12-05T09:17:00Z
**Effort**: research only, ~45 minutes
**Dependencies**: None
**Sources/Inputs**:
- `lua/neotex/plugins/ai/shared/extensions/repo_registry.lua` (full file read)
- `lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua` (full file read)
- `lua/neotex/plugins/ai/shared/extensions/init.lua` (write-call site, lines ~1159-1172)
- `lua/neotex/plugins/ai/claude/commands/picker/init.lua` (read-call site, `Global Update`)
- `lua/neotex/plugins/ai/claude/commands/picker/display/entries.lua` (read-call site, resync menu)
- `lua/neotex/plugins/ai/shared/README.md` (candidate contract-doc location, "Shared Extensions
  System" section)
- `.claude/scripts/deploy-headless.sh` (second writer path: `manager.load`/`manager.resync_all`
  invoked via `nvim --headless`)
- Live registry file `~/.local/share/nvim/neotex-ai/extension-repo-registry.json`, read fresh
  this session
- `specs/archive/563_extension_repo_registry_deploy_enumeration/reports/01_registry-fixture-pollution-and-prune-trigger.md`
  (prior closed ruling that built the write-time fixture filter and the session-gated prune)
- Live filesystem: `find /home/benjamin/Projects /home/benjamin/.config/nvim -maxdepth 4 -name
  state.json -path "*/specs/state.json"`, plus targeted `ls`/`test -f` checks against every
  candidate directory named in the task description
- `specs/state.json` (task 762's own description, and the sibling/dependent task 763's
  description, for scope boundary against the dashboard's own design)
- `specs/ROADMAP.md` (batch rationale naming 762 as the dashboard's blocking dependency)
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md
**Landing Target**: resolved — plan phase for task 762 (implementation lands in
`lua/neotex/plugins/ai/shared/extensions/repo_registry.lua`,
`lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua`, and a contract subsection
added to `lua/neotex/plugins/ai/shared/README.md`)

## Executive Summary

- `file_scope` is confirmed correct as already narrowed in the task description: the only
  writer and reader of this registry is `lua/neotex/plugins/ai/shared/extensions/repo_registry.lua`,
  written from exactly two call sites — the interactive `<leader>al` extension-load path
  (`shared/extensions/init.lua:1170`) and `deploy-headless.sh`'s `nvim --headless` invocation of
  the same `manager.load`/`manager.resync_all` functions — and read from exactly two sites, both
  inside `lua/neotex/plugins/ai/claude/commands/picker/` (`Global Update`'s own resync action).
  No reader or writer exists outside `lua/neotex/plugins/ai/`.
- The prior closed ruling (task 563) already solved the write-time `/tmp`/scratchpad pollution
  (`M.is_test_fixture`) and added a session-gated `M.prune_unreachable()`. Both are live and
  working: the current registry has **zero** `/tmp`-anchored or scratchpad rows. That problem is
  closed; task 762's four defects are a different, independent failure class.
- Re-derived this session, independent of every figure carried in the task description: the live
  registry holds exactly 15 rows; the true population (directories under
  `/home/benjamin/Projects` and `/home/benjamin/.config/nvim`, `find -maxdepth 4`, holding
  `specs/state.json`) is exactly 23, of which 4 are OpenCode trees (identified by a `.opencode/`
  path segment immediately preceding `specs/state.json`, and independently by an OpenCode-only
  `schema_info`/`_schema_version` key pair in `state.json` that no Claude-Code `state.json` in
  this corpus carries) — leaving 19 Claude-Code repositories. All of these numbers match the
  dispatch's own re-measured figures exactly.
- **The root cause is a definitional mismatch, not a filtering gap alone.** The registry's
  existing write path (`M.upsert`) answers "has `<leader>al`/`deploy-headless.sh` ever loaded an
  extension here" — a legitimate, currently-exercised population for `Global Update` (confirmed
  live: `/home/benjamin/.dotfiles`, `/home/benjamin/Documents/Personal/Wedding`, and
  `/home/benjamin/Philosophy/Papers/PossibleWorlds` are all real, currently-used repositories
  with genuine `specs/state.json` of their own, last touched 2026-11-29 through 2026-12-01 — they
  are not junk, just out of the dashboard's declared territory). The dashboard instead needs "is
  this a task-tracked Claude-Code repository under the declared roots" — a *different* population
  the write path was never designed to answer. Two independently-confirmed examples prove
  `.claude-extensions.json` presence is NOT an adequate proxy for "is a repo" either:
  `/home/benjamin/Projects/Literature` and `/home/benjamin/Projects/protocol` both hold genuine
  `specs/{NNN}_{SLUG}/` task directories and `.claude/` deploys but no `.claude-extensions.json`
  at all. `specs/state.json` presence is the only criterion confirmed to hold for every true
  population member and no non-member.
- Recommendation: do not touch the write path (`M.upsert`) and do not add a cross-repo
  self-announcement mechanism. Add one new, additive read-side function implementing a bounded
  filesystem scan (`find`-equivalent, measured at **16ms** for both declared roots at depth 4)
  gated by three independent predicates — in-root, holds `specs/state.json`, not an OpenCode tree
  — and make that scan the dashboard's registry, written down in prose in
  `lua/neotex/plugins/ai/shared/README.md` where a reader who has not opened the Lua file can
  find it.

## Context & Scope

Scope is the registry mechanism only — deciding and implementing what makes a repo entry
trustworthy, covering, and correctly scoped for a consumer that walks it. This report does not
decide what the dashboard itself renders per repository, or whether it reads `specs/state.json`
directly or a prepared SF-1 export; the sibling/dependent task's own description states that
question is still open and explicitly scoped to itself, not to this task. This report also does
not touch `.claude/**` — every file in `file_scope` is under `lua/**`, which is this repository's
own deliverable tree, not a deploy artifact.

## Findings

### 1. Writer and reader paths, confirmed by code read (not assumed)

**Writers** — both route through `manager.load` → `pcall(repo_registry.upsert, project_dir,
extension_name)`:
- `lua/neotex/plugins/ai/shared/extensions/init.lua:1170`, fired on every successful `<leader>al`
  extension load in any Neovim session, interactive or headless.
- `.claude/scripts/deploy-headless.sh` (and its mirror,
  `agent-system/extensions/core/scripts/deploy-headless.sh`), which shells `nvim --headless` and
  calls `manager.load('core', {force=true, project_dir=TARGET})` then `manager.resync_all`,
  landing in the same `upsert` call. This is the second, previously-undocumented writer: any
  repository's deploy-headless run — not only an interactive nvim session — mutates the shared
  registry file at `~/.local/share/nvim/neotex-ai/extension-repo-registry.json`.

**Readers** — both inside `lua/neotex/plugins/ai/claude/commands/picker/`:
- `picker/init.lua`'s `Global Update` action (`repo_registry.list()`, then
  `repo_registry.prune_unreachable()` if any row proved unreachable).
- `picker/display/entries.lua`'s resync-all menu entry, which documents the same `list()`-driven
  iteration in its own help text.

No file outside `lua/neotex/plugins/ai/` references `repo_registry` or
`extension-repo-registry.json` anywhere in this repository (confirmed by a repo-wide grep). The
"reader outside this repository" language in the task description refers to the not-yet-built
dashboard module (`lua/neotex/plugins/ai/sapience/dashboard.lua`, named in the dependent task's
own description) consuming data about *other* repositories on disk — not a process outside this
Neovim configuration.

### 2. The 563 ruling's fixes are live and working; this is a distinct failure class

`M.is_test_fixture` (write-time refusal for `mktemp -d`, agent-scratchpad, and `nvim.<user>`
shaped paths) and the session-gated `M.prune_unreachable()` trigger inside `M.list()` are both
present in the current file and confirmed live: the registry read fresh this session contains
**zero** `/tmp`-anchored or scratchpad-shaped rows among its 15 entries. The 311-`/tmp`-of-313
and 26,320-`/tmp`-of-26,335 figures the task description carries from 2026-11-08 and the 563
ruling are historical and already resolved — re-stated here only because the task description
itself flags them as superseded, not because they bear on this task's remaining work.

### 3. Re-derived population figures (independent of every carried figure in the task description)

```
$ find /home/benjamin/Projects /home/benjamin/.config/nvim -maxdepth 4 -name state.json \
    -path "*/specs/state.json" | wc -l
23
```
Every one of the 23 paths was checked individually. Four carry a `.opencode/` segment
immediately before `specs/state.json` (`Frame/.opencode`, `ModelBuilder/.opencode`,
`OpenAgents/.opencode`, `.opencode_OLD`) — leaving 19. Independently, every one of those four
`state.json` files carries `_schema_version`/`_comment`/`schema_info` keys that no Claude-Code
`state.json` in this corpus carries (spot-checked against `Literature/specs/state.json`, which
has the plain `active_projects`/`next_project_number`/`repository_health` shape). Either
discriminator alone correctly separates the four; the path-segment check is cheaper (no file
read needed) and is the one recommended below.

These 23/19/4 figures match the task description's own re-measured figures exactly — this report
treats them as independently re-derived, not carried, since they were produced by this session's
own command run and verified file-by-file, not copied from the description.

### 4. Every live-registry anomaly the task names was individually reproduced

- **Under-coverage**: `BimodalHarness`, `cslib`, `Literature`, `Logos/Hardware`,
  `Logos/ModelChecker`, `ModelChecker`, `PersonalWebsite`, `protocol`, `SPSDemo` — all nine hold
  `specs/state.json` and are absent from the 15-row live registry. Confirmed.
- **Non-repository entry**: `/home/benjamin/.config/nvim/agent-system/extensions/core` has no
  `specs/state.json` (`ls` on `.../core/specs/` fails) yet is a registered row, because the
  directory genuinely exists (`vim.fn.isdirectory` returns true) so `prune_unreachable()`'s own
  `isdirectory`-only liveness check never removes it. Confirmed; this is the "is-a-repository"
  gap the task names as load-bearing independent of `/tmp` filtering.
- **Host-repo absence**: `/home/benjamin/.config/nvim` itself is absent from the registry, but
  this is `M.is_host_repo`'s documented, deliberate exclusion (lines 23-29 of the module),
  written to keep `Global Update` from recursing into the repo it is already running in — not a
  bug for that consumer. It becomes a real gap only for the dashboard, which legitimately wants
  this repository included (per the task's own two named roots). This is a second case of the
  same root cause as Finding 5 below: one shared exclusion rule serving two consumers with
  opposite needs.
- **Parent-and-child double registration**: `/home/benjamin/Projects/Sapience` is registered
  alongside `sapience-app`, `sapience-pitch`, `sf1-engine`. Checked directly:
  `/home/benjamin/Projects/Sapience/specs/` does not exist — the parent is not itself a
  task-tracked repository; it was registered only because `<leader>al` was once run directly
  inside it. The three children each independently hold their own `specs/state.json` and
  `.claude-extensions.json` and are correctly separate registry members in their own right — no
  special-cased "nested repo" handling is needed; the plain `specs/state.json` predicate already
  separates the non-member parent from its three legitimate-member children with zero extra
  logic.
- **Out-of-root entries**: `/home/benjamin/.dotfiles`, `/home/benjamin/Documents/Personal/Wedding`,
  `/home/benjamin/Philosophy/Papers/PossibleWorlds` all hold genuine `specs/state.json` (checked
  directly) and are live, actively-used repositories (`last_seen` timestamps between
  2026-11-29 and 2026-12-01) — they are correct, intentional registrations for `Global Update`'s
  purpose and must not be treated as pollution to filter out of the write path. They are simply
  outside the two roots (`~/Projects`, `~/.config/nvim`) the dashboard's own territory is scoped
  to.

### 5. The real root cause: one registry, two consumers, two different membership rules

`Global Update`'s population is "any repository where `<leader>al`/`deploy-headless.sh` has ever
loaded a Claude-Code extension" — genuinely unrestricted by location, and `M.upsert` is correct
for that job today (modulo the fixtures the 563 ruling already closed). The dashboard's
population is "a task-tracked Claude-Code repository under `~/Projects` or `~/.config/nvim`" — a
narrower, differently-scoped set that the write-time accumulation of past `<leader>al`/deploy
events can never reliably produce, because: (a) a repo can be a legitimate dashboard member
without ever having had an extension loaded interactively (all nine under-coverage examples), and
(b) a repo can have had an extension loaded without being a dashboard member at all (the three
out-of-root examples, plus the host-repo's own deliberate exclusion working backwards). No amount
of additional write-time filtering on the *existing* accumulation mechanism can produce full,
correctly-scoped coverage for a population defined by a property (`specs/state.json` presence
under two specific roots) that is independent of whether `<leader>al` was ever run there.

### 6. A bounded filesystem scan is cheap and eliminates all four defects as a side effect

```
$ time (find /home/benjamin/Projects /home/benjamin/.config/nvim -maxdepth 4 -name state.json \
    -path "*/specs/state.json" | wc -l)
23
real  0m0.016s
```
16ms for both declared roots at depth 4, measured fresh this session (the task description cites
a prior "closed ruling" measurement of a comparable `find $HOME` scan as a point of comparison,
but that citation could not be located anywhere in this repository — searched
`specs/archive/563_.../`, `specs/central-errors.jsonl`, and a repo-wide grep for `find $HOME`
and `bounded filesystem scan`; the only occurrences found are this task's own description and its
`TODO.md` mirror. This report relies on its own fresh measurement instead of that
unlocated citation). At this cost there is no practical reason to avoid running the scan on every
dashboard-facing read; no cache-staleness window is needed.

A scan gated on three independent, cheap, path-only predicates — (i) resolved path is under one
of the two declared roots, (ii) `specs/state.json` is readable at that path, (iii) no
`.opencode/` segment immediately precedes `specs/state.json` — reproduces exactly the correct
19-member population with no special-casing for parents, source-store subdirectories, or
out-of-root repos: each is already excluded by one of the three predicates on its own.

A bounded recursive directory walker already exists twice in this same subsystem
(`scan_directory_recursive` in both `shared/extensions/loader.lua:87` and
`shared/extensions/verify.lua:74`, both built on `vim.fn.readdir`) — a depth-bounded variant of
that same house pattern is directly reusable rather than shelling out to `find`.

## Decisions

- **The write path (`M.upsert`, `M.is_host_repo`, `M.is_test_fixture`) is correct as-is and
  should not change.** It serves `Global Update`'s real, currently-active, broader population
  (including the three out-of-root repos) and narrowing it would silently regress a working
  feature for the operator's own live use of those three repos.
- **"Repositories self-announcing on orchestration" is rejected.** It would require new write
  code in every *other* repository's orchestrate lifecycle (out of this repository's edit scope
  and of every other repo's own territory), would not reach full coverage until each of those
  repos next runs an affected cycle, and solves nothing the bounded scan does not already solve
  for free, at negligible cost, entirely from inside this repository.
- **The dashboard's registry is a new, additive read path, not a mutation of `M.list()`.**
  `M.list()` stays `Global Update`'s own function, unfiltered by the three new predicates.
  Narrowing its existing semantics risks silently dropping `Global Update` coverage for the
  source-store subdirectory and the `Sapience` parent directory, either of which could plausibly
  still have a reason to be reloadable even though neither qualifies as a dashboard-facing repo.
- **`specs/state.json` presence is the correct is-a-repository predicate; `.claude-extensions.json`
  presence is not.** Confirmed by two live counterexamples (`Literature`, `protocol`) that are
  genuine, independently task-tracked Claude-Code repositories without that manifest file.
- **The host repo (`~/.config/nvim`) must be included in the dashboard's population despite
  `M.is_host_repo`'s exclusion from `M.upsert`.** The exclusion's own stated rationale (avoid
  `Global Update` recursing into itself) does not apply to a read-only dashboard scan; the new
  function must not reuse `is_host_repo` as a filter.
- **The contract belongs in prose (`lua/neotex/plugins/ai/shared/README.md`'s "Shared Extensions
  System" section), not solely in the existing Lua header comments.** The task's own instruction
  that the contract must not be "left implicit in Lua" is a direct statement that the current
  convention (narrative top-of-file comments, e.g. `STORAGE LOCATION`, `SCHEMA`, `HOST-REPO
  EXCLUSION`) is insufficient for a reader who has not opened `repo_registry.lua` — a future
  dashboard-module author should be able to find the contract from the directory's own README.

## Recommendations

1. **Add `M.list_tracked_repos(opts)`** (name decided at plan phase) to `repo_registry.lua`,
   implementing the bounded scan described in Finding 6, over a small hardcoded default root
   list (`{vim.fn.stdpath("config"), vim.fn.expand("~/Projects")}`, matching `host_dir()`'s
   existing resolution style) at a bounded depth (4, matching the measured and verified depth).
   Depth and roots should be named constants, not magic literals, so the plan/implementation
   phase can adjust them without re-deriving the measurement.
2. **Keep this scan independent of the on-disk JSON registry file** rather than trying to reuse
   or reconcile it with `M.read()`/`M.upsert()`'s accumulated rows — the scan is strictly more
   complete and more correctly scoped, and merging it with stale accumulated rows would
   reintroduce exactly the staleness/coverage problems this report found. If a cache is wanted
   for cost reasons, the 16ms measurement above shows there is no cost problem to solve; recommend
   skipping a cache rather than adding one unneeded by the numbers.
3. **Write the contract into `lua/neotex/plugins/ai/shared/README.md`'s "Shared Extensions
   System" section**: the on-disk registry's existing schema (unchanged, still serves
   `Global Update`), the new scan-based dashboard function's schema (`project_dir`, and whatever
   per-repo fields the dashboard module needs — none beyond `project_dir` are evidenced as
   required by this report; the dependent task's own research should confirm), the three
   membership predicates, the declared roots and depth, and an explicit staleness statement: the
   scan is always fresh at call time (no caching), so there is no staleness window to document
   beyond "a repository created or deleted since the last call is reflected on the next call."
4. **Plan-phase test coverage**, extending `repo_registry_spec.lua`'s existing house style
   (isolated `XDG_DATA_HOME`/temp-root fixtures, no live-registry pollution):
   - a fixture tree reproducing the live 15-entry drifted shape (the non-repository source-store
     entry, the registered parent with real children, an out-of-root entry, and several
     under-coverage gaps as directories that simply exist with `specs/state.json` but no
     registry row) and asserting the new function returns exactly the correct reduced set;
   - a minimal fixture pinning the 2026-11-08 313-entry (311 `/tmp`) shape for historical
     regression coverage, per the task's own "a fixture pins a known-bad population... and shows
     each reduced correctly" requirement, reduced via the *existing* `is_test_fixture`/
     `prune_unreachable` path (not the new function, since that pollution was never real
     `specs/state.json`-holding directories to begin with);
   - a case asserting an OpenCode tree (`.opencode/specs/state.json`) is excluded even when it
     physically sits under one of the two declared roots;
   - a case asserting the host repo IS included by the new function despite being excluded from
     `M.upsert`.
5. **Do not change `M.list()`, `M.upsert()`, `M.is_host_repo()`, `M.is_test_fixture()`, or
   `M.prune_unreachable()`'s existing contracts** — all are correct for `Global Update`'s own,
   unrelated purpose and are out of this task's actual defect.

## Risks & Mitigations

- **Risk**: a hardcoded two-root default list is specific to this operator's machine layout and
  not portable. **Mitigation**: this registry and its sole consumer (an SF-1 dashboard the
  operator personally uses) are already machine-specific by construction (`stdpath("data")`,
  `stdpath("config")`); no portability requirement was stated or is evidenced, and the existing
  `host_dir()` helper already hardcodes an equivalent machine-specific resolution.
- **Risk**: `maxdepth 4` could miss a real repository nested deeper than any example found this
  session. **Mitigation**: depth 4 was sufficient to find every nested case evidenced in this
  task (`Sapience/sf1-engine` at depth 2 under `Projects`, `Logos/Theory` at depth 2,
  `Frame/.opencode/specs/state.json` at depth 3); document the bound explicitly in the new
  contract section so a future deeper repository's absence is diagnosable rather than silent.
- **Risk**: the unlocated "closed ruling... bounded `find $HOME` scan" citation in the task
  description may refer to a real measurement this session could not find (e.g. in a since-vaulted
  task number, or a different repository's archive). **Mitigation**: this report's own
  independently-measured 16ms figure for the actually-declared two roots is sufficient grounds for
  the recommendation regardless; if the missing citation surfaces later and contradicts this
  figure, it should be reconciled at implementation time, not assumed now.

## Context Extension Recommendations

None — this is implementation-specific Lua/registry mechanism work, not a documented pattern
general enough to warrant new project context.

## Appendix

- Search queries used: `grep -rn "repo_registry" lua/neotex/`, `grep -rln "manager.load\|repo_registry"
  .claude/scripts/ agent-system/`, `grep -n "manager\." .claude/scripts/deploy-headless.sh`,
  `find /home/benjamin/Projects /home/benjamin/.config/nvim -maxdepth 4 -name state.json -path
  "*/specs/state.json"`, `jq 'keys' .../state.json` (OpenCode vs. Claude-Code shape comparison),
  `grep -rl "extension_repo_registry_deploy_enumeration" specs/`, `grep -rln "find \$HOME" specs/
  agent-system/ .claude/`.
- Live registry file read in full this session: 15 rows, 2298 bytes, zero `/tmp`/scratchpad rows,
  matching the task description's re-measured figures exactly.
- `specs/archive/563_extension_repo_registry_deploy_enumeration/reports/01_registry-fixture-pollution-and-prune-trigger.md`
  is the prior closed ruling; its own recommendations 1 and 2 (write-time fixture predicate,
  session-gated prune) are both implemented and confirmed live in the current `repo_registry.lua`.
