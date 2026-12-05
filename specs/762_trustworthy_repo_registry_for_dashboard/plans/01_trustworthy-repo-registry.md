# Implementation Plan: Task #762

- **Task**: 762 - Trustworthy repo registry for dashboard
- **Status**: [IMPLEMENTING]
- **Effort**: 3.25 hours
- **Dependencies**: None
- **Research Inputs**: specs/762_trustworthy_repo_registry_for_dashboard/reports/01_registry-trust-mechanism.md
- **Artifacts**: plans/01_trustworthy-repo-registry.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: neovim
- **Lean Intent**: false
- **Starting Commit**: d0175d27e3dd7240dda156556a1c942a5cc5dfc7

## Overview

The dashboard needs a repository index it can walk. The existing cross-repo registry
(`~/.local/share/nvim/neotex-ai/extension-repo-registry.json`) cannot be that index, because it
answers a different question — "where has an extension ever been loaded" — accumulated from past
`<leader>al` and `deploy-headless.sh` events. This plan adds one additive read path to
`repo_registry.lua` that answers the dashboard's question instead — "which task-tracked
Claude-Code repositories exist under the declared roots right now" — by bounded filesystem scan
at call time, with three explicit membership predicates, structurally independent of the stored
JSON file. The existing write path and `M.list()` are left exactly as they are, because they are
correct for `Global Update`'s own, broader population. The scan's shape, predicates, bounds and
staleness semantics are then written into `lua/neotex/plugins/ai/shared/README.md` so a consumer
that has never opened the Lua file can read the contract.

### Research Integration

The research report's core verdict is adopted in full: the defect is a definitional mismatch
rather than a filtering gap, so the fix is a new read path and not a narrowing of the write path.
Four of its findings are load-bearing here and were re-confirmed at plan time: `specs/state.json`
presence is the only is-a-repository predicate that holds for every member and no non-member
(`.claude-extensions.json` fails on `Literature` and `protocol`); `M.is_host_repo` must NOT be
reused as a filter, because the dashboard legitimately wants `~/.config/nvim` included; the 2026-11-08
`/tmp` pollution is already closed by the live `M.is_test_fixture` predicate and is a different
failure class; and no cache is warranted.

Two research positions are corrected by plan-time measurement, and the corrections drive real
plan content rather than sitting as footnotes:

1. **The Sapience parent is now itself a task-tracked repository.** The report states
   `/home/benjamin/Projects/Sapience/specs/` "does not exist" and concludes the plain
   `specs/state.json` predicate separates the non-member parent from its three legitimate
   children "with zero extra logic". Measured at plan time, the population changed *during* this
   dispatch: a first enumeration returned 19 members without that parent; an enumeration ~90
   seconds later returned it, and `stat` dates
   `/home/benjamin/Projects/Sapience/specs/state.json` to 2026-12-05 01:28:11 PST — written by a
   concurrent process in that other repository between the two measurements. It holds a genuine
   Claude-Code `state.json` (`active_projects`/`active_topics`/`next_project_number`) plus
   `.claude-extensions.json` and `.claude/`. The predicate therefore now admits it. See
   `## Decisions` for how this plan resolves it.
2. **`scan_directory_recursive` is not reusable as the walker.** The report cites it in
   `shared/extensions/loader.lua` and `verify.lua` as "built on `vim.fn.readdir`" and
   "directly reusable" as a depth-bounded variant. Read at plan time, `loader.lua`'s version is
   `vim.fn.glob(dir .. "/**/*")`-based and unbounded-depth, with no `readdir` call and no depth
   parameter. Phase 1 therefore specifies its own bounded walker rather than adapting that one.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch's delegation context, so no roadmap phases are
added (the `roadmap_flag` path does not apply). `specs/ROADMAP.md` was nevertheless read for
alignment: this task is the first member of M6 Batch 2 ("One territory on the SF-1 Neovim
surface: a walkable registry, the dashboard, the launcher", `/orchestrate 762, 763, 758`), and
the milestone gate's closing clause — "leader-ad opens a read-only dashboard over a registry
returning only real repos" — is the half this task discharges. Task 763 (the dashboard itself)
is declared blocked on this one. This plan makes no roadmap edit of any kind.

## Goals & Non-Goals

**Goals**:
- A dashboard-facing enumeration that returns exactly the task-tracked Claude-Code repositories
  under the two declared roots, and none of the four non-member classes the task names
  (`/tmp`/scratchpad residue, a source-store subdirectory, a pure container directory, an
  out-of-root repository).
- Structural liveness: a path that has gone away is never returned, with no prune step and no
  registry write, because enumeration reads the filesystem rather than a stored list.
- Structural immunity to the existing test-fixture write path: no write to the stored JSON file,
  by any caller, can change what the dashboard sees.
- A fixture pinning each known-bad population and showing each reduced correctly.
- The contract — shape, predicates, bounds, liveness and staleness semantics — recorded in prose
  a consumer can read without opening the Lua module.

**Non-Goals**:
- Changing `M.upsert`, `M.list`, `M.read`, `M.is_host_repo`, `M.is_test_fixture` or
  `M.prune_unreachable` behavior, or the stored file's schema. `Global Update`'s population is
  genuinely broader and genuinely correct for its own purpose.
- Adding a self-announcement mechanism to any other repository's orchestrate lifecycle.
- Deciding what the dashboard renders per repository, or whether it reads `specs/state.json`
  directly or a prepared SF-1 export — the dependent task owns that.
- Adding a cache, a staleness timestamp, or a schema version to the stored file.
- Creating `lua/neotex/plugins/ai/shared/extensions/README.md`. The neovim documentation policy
  asks every subdirectory to carry one and that directory currently has none, but authoring a
  full module-by-module README for an 18-file directory is a separate unit of work; the contract
  lands in the existing parent README instead, as research decided.

## Decisions

- **A nesting repository that is itself task-tracked is a member; a pure container is not.**
  This is the resolution of the corrected Sapience finding above. The predicate stays
  `specs/state.json` presence, unchanged, and it already draws the right line in both
  directions: `/home/benjamin/Projects/Logos` holds no `specs/state.json` and is correctly
  excluded while its six children are included; `/home/benjamin/Projects/Sapience` now holds one
  and is correctly included alongside its three children. "Parent-and-child double registration"
  is therefore reclassified from a defect to two legitimately-nesting repositories. This choice
  is fully reversible with a one-line predicate change, so it is recorded here rather than
  raised as a user decision; Phase 2 pins both the container and the tracked-parent shapes so a
  future flip is a test edit plus one line, not a redesign.
- **Enumerate with `vim.fn.readdir`, not `vim.fn.glob`.** A depth-indexed `glob` scan was
  measured working at plan time (1.70 ms mean over 10 runs, an order of magnitude under the
  report's 16 ms `find` figure) and it returns the right answer today — but only because `glob`'s
  default `*` expansion silently skips dotted directories, which is what makes every OpenCode
  tree disappear without a predicate being written. That is an accident, not an intention: it
  leaves the exclusion untestable, and it would silently drop a hidden-but-real repository with
  no test noticing. `readdir` returns hidden entries, so the exclusion becomes an explicit,
  pinnable predicate. The cost difference is immaterial at this scale; Phase 1 re-measures it.
- **The OpenCode exclusion keys on a `.opencode` segment *prefix*, not an exact `.opencode`
  segment.** The report's phrasing ("no `.opencode/` segment immediately precedes
  `specs/state.json`") misses one of the four measured OpenCode trees:
  `/home/benjamin/Projects/.opencode_OLD/specs/state.json` sits directly under the root with no
  `.opencode` segment at all. A `^%.opencode` prefix match on any segment below the root covers
  both measured shapes.
- **No cache, and no reconciliation against the stored file.** At a re-measured sub-10 ms, a
  cache buys nothing and would reintroduce exactly the staleness this task exists to remove.
- **The return element is a table (`{ project_dir = ... }`), not a bare string.** Nothing beyond
  `project_dir` is evidenced as needed, but the dependent dashboard task will likely want more;
  a table lets it gain fields without a breaking change, and the contract says so explicitly.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The live population changes between plan and implementation (it demonstrably changed *during* planning) | M | H | No phase criterion is stated against a pinned count. Every count is a `**Scope Hypothesis**` requiring re-enumeration at implementation time; the spec's assertions run against injected fixture roots, never the operator's real `~/Projects` |
| `readdir` walk is slower than the measured `glob` scan on a cold cache | L | M | Phase 1 re-measures and records the figure; if it exceeds ~50 ms the depth constant is the single tuning knob, and the contract documents the bound so a miss is diagnosable |
| `maxdepth 4` misses a repository nested deeper | L | M | Depth 4 covers every case evidenced in this corpus (deepest member is at depth 2 under a root). The bound is a named constant and is documented in the contract, so an absence is diagnosable rather than silent |
| A test accidentally scans or mutates the operator's live registry or real `~/Projects` | H | L | Roots are injectable via `opts.roots`; every new spec case passes an explicit temp root. The file's existing `XDG_DATA_HOME` redirect and non-fixture-shaped `temp_projects_root` conventions are reused unchanged |
| Narrowing `M.list()` by reflex and regressing `Global Update` | H | L | Phase 1's task list forbids touching it; Phase 1 verification re-runs the existing 12-case spec, which pins `M.list`/`M.upsert`/`M.prune_unreachable` behavior and was measured green at the starting commit |
| A sibling task edits a shared file concurrently (758 and 759 dispatch the same cycle) | M | L | Neither sibling's declared `file_scope` intersects this task's three paths. Re-read each file immediately before editing; stage only this task's own hunks by explicit file list; never run `git-snapshot.sh` in its reverting default mode |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel.

### Phase 1: Scan-Based Tracked-Repo Enumeration [COMPLETED]

**Goal**: Add the dashboard's read path to `repo_registry.lua` as a new, additive function that
derives membership from the filesystem at call time under three explicit predicates, touching no
existing function's behavior.

**Tasks**:
- [x] Re-read `lua/neotex/plugins/ai/shared/extensions/repo_registry.lua` immediately before
      editing (a sibling task dispatches this same cycle; its `file_scope` does not include this
      file, but re-read rather than assume).
- [x] Re-enumerate the live population before writing any assertion or comment:
      `find /home/benjamin/Projects /home/benjamin/.config/nvim -maxdepth 4 -name state.json -path "*/specs/state.json" | sort`.
      Record the count and the OpenCode subset found THIS run. Do not carry this plan's figures
      into code comments or tests.
- [x] Add two named constants with a comment deriving one from the other:
      `TRACKED_ROOT_MAX_DEPTH = 4` (matching the `find -maxdepth 4` semantics the population was
      measured under: a member is `<root>/specs/state.json`, `<root>/*/specs/state.json`, or
      `<root>/*/*/specs/state.json`, i.e. zero, one or two intermediate directories) and a
      `default_tracked_roots()` local returning
      `{ vim.fn.resolve(vim.fn.stdpath("config")), vim.fn.resolve(vim.fn.expand("~/Projects")) }`.
      Compute roots in a function called at call time, never at module load, so a test
      redirecting the environment is picked up on a fresh call.
- [x] Add `M.is_tracked_repo(path)`: returns true iff `path .. "/specs/state.json"` is readable
      (`vim.fn.filereadable(...) == 1`). Exported, not local, so a test and the future dashboard
      can call the predicate directly. LuaDoc it with the reason
      `.claude-extensions.json` was rejected as the predicate (`Literature` and `protocol` are
      genuine task-tracked repositories without it).
- [x] Add `M.is_opencode_tree(path, root)`: returns true iff any `/`-delimited segment of
      `path` BELOW `root` matches `^%.opencode`. Reuse the existing `path_segments` local rather
      than adding a second segmentation idiom. LuaDoc both measured shapes it must cover
      (a nested `<repo>/.opencode/` tree and a root-level `.opencode_OLD/` tree) and state that
      a prefix match is deliberate, not sloppy.
- [x] Add `M.list_tracked_repos(opts)`, `opts` optional with `opts.roots` (array, default
      `default_tracked_roots()`) and `opts.max_depth` (default `TRACKED_ROOT_MAX_DEPTH`).
      Implement a bounded walk over each root using `vim.fn.readdir` (which, unlike
      `vim.fn.glob`'s `*`, returns dotted entries — see this plan's Decisions): test the root
      itself, then each directory one level down, then each directory two levels down; never
      recurse further. Admit a candidate only when `M.is_tracked_repo` holds and
      `M.is_opencode_tree` does not. Deduplicate by `vim.fn.resolve`d path so a symlink or a
      root nested under another root yields one row. Return a `project_dir`-sorted array of
      `{ project_dir = <resolved absolute path> }`.
- [x] Do NOT call `M.read`, `M.upsert`, or `write` from the new path, and do NOT use
      `M.is_host_repo` as a filter — the host repo is a legitimate dashboard member and its
      exclusion from `M.upsert` exists only to stop `Global Update` recursing into itself.
- [x] Do NOT modify `M.upsert`, `M.list`, `M.read`, `write`, `M.is_host_repo`,
      `M.is_test_fixture`, or `M.prune_unreachable`, or the stored file's schema.
- [x] Extend the module header with a TWO-CONSUMER section stating in prose that `M.list()`
      serves `Global Update` over "every repo an extension was ever loaded into" while
      `M.list_tracked_repos()` serves the dashboard over "every task-tracked Claude-Code repo
      under the declared roots", that the two populations are deliberately different and
      deliberately not reconciled, and that the second never reads or writes the stored file.
- [x] Confirm the two independent OpenCode discriminators agree on the live corpus (run once,
      record the result in the phase's own verification output, add no code for it): for every
      path the fresh `find` returned, check whether the `^%.opencode` segment predicate and the
      `state.json`-key-shape discriminator (`_schema_version`/`schema_info` keys present)
      partition the set identically. *(finding, no code change: they do NOT agree —
      `/home/benjamin/Projects/OpenAgents/.opencode/specs/state.json` matches the `^%.opencode`
      segment predicate but lacks both `_schema_version` and `schema_info` keys, unlike the
      other three measured OpenCode trees. The implemented predicate is the segment match, which
      correctly excludes all four; the key-shape discriminator alone would have missed one.)*
- [x] Keep every added line within the 100-character limit, 2-space indent, `snake_case`,
      LuaDoc on each new public function, per `rules/neovim-lua.md`.

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: This phase asserts the default-root enumeration returns the task-tracked
Claude-Code repositories under `~/.config/nvim` and `~/Projects` — measured at plan time as 20
paths out of 24 `specs/state.json` holders, the 4 excluded being OpenCode trees
(`Frame/.opencode`, `ModelBuilder/.opencode`, `OpenAgents/.opencode`, `.opencode_OLD`). Treat
both numbers as hypotheses, not facts: the population demonstrably moved during this plan
dispatch. Confirm by re-running the `find` command in the first task above and comparing it
against `M.list_tracked_repos()`'s own output in the same session; the difference must be exactly
the OpenCode subset that run found, whatever its size. If the sets differ by anything else, stop
and report rather than adjusting the expectation.

**Tier Justification**: `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua" -c "qa!"`
is the single module-scoped suite covering this file and was measured green at the starting
commit (12 success / 0 failed / 0 errors), which is exactly the `local` row's "build or lint of
that single module" for an additive edit that changes no existing exported signature;
`suite_selection_select` over this phase's whole declared path set returns `__FULL_SWEEP__`
(measured at plan time — no shell suite covers a `lua/**` path), so the deploy-consumer-tree
sub-case applies and `bash .claude/scripts/verify-deploy.sh --only-gate 4 /home/benjamin/.config/nvim`
is the gate subset that does cover it.

**Files to modify**:
- `lua/neotex/plugins/ai/shared/extensions/repo_registry.lua` - add the depth constant, the default-roots local, the two new predicates, the new list function, and the two-consumer header section; change nothing existing

**Verification**:
- Module loads clean: `nvim --headless -c 'lua require("neotex.plugins.ai.shared.extensions.repo_registry")' -c 'qa!'` exits 0 with no error output.
- `nvim --headless -c 'lua local r=require("neotex.plugins.ai.shared.extensions.repo_registry") for _,e in ipairs(r.list_tracked_repos()) do print(e.project_dir) end' -c 'qa!'`
  prints a sorted list that, compared against the fresh `find` run from this phase's first task,
  differs by exactly that run's OpenCode subset and nothing else.
- That same output INCLUDES `/home/benjamin/.config/nvim` (host repo is a member — the opposite
  of `M.upsert`'s exclusion) and EXCLUDES all four named non-member classes:
  `/home/benjamin/.config/nvim/agent-system/extensions/core` (source-store subdirectory, holds
  no `specs/state.json`), `/home/benjamin/Projects/Logos` (pure container, holds no
  `specs/state.json`), `/home/benjamin/.dotfiles` and
  `/home/benjamin/Documents/Personal/Wedding` and
  `/home/benjamin/Philosophy/Papers/PossibleWorlds` (out of root), and every `/tmp`-anchored or
  scratchpad path (structurally unreachable — the scan never reads the stored file).
- Existing spec unchanged and still green: `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua" -c "qa!"` reports 12 success, 0 failed, 0 errors.
- Scan cost re-measured and recorded (mean of 10 calls via `vim.loop.hrtime`); the plan-time
  `glob` comparison was 1.70 ms. A figure above ~50 ms is reported, not silently accepted.
- `bash .claude/scripts/verify-deploy.sh --only-gate 4 /home/benjamin/.config/nvim` PASSes
  (measured green at the starting commit, so an absolute pass is the correct criterion here).
- `bash .claude/scripts/check-record-versioning.sh` restricted to this phase's touched path
  reports no BLOCKING occurrence. The repo-wide sweep is NOT the criterion: it was measured at
  the starting commit as exit 1 with 3 BLOCKING / 955 ADVISORY (excluding `specs/`), so the
  baseline-relative criterion is "no increase above 3 BLOCKING / 955 ADVISORY" if the repo-wide
  form is run at all.

---

### Phase 2: Fixture-Pinned Spec Coverage [COMPLETED]

**Goal**: Pin every membership predicate, both known-bad populations, structural liveness, and
structural immunity to the write path, in `repo_registry_spec.lua`'s existing isolated-fixture
house style.

**Tasks**:
- [x] Re-read the spec file immediately before editing.
- [x] Add a `describe("M.list_tracked_repos", ...)` block. Every case passes an explicit
      `opts.roots` pointing at a fresh temp root built on the file's existing
      `temp_projects_root` convention (a non-`tempname()`-derived, non-fixture-shaped path), so
      no case ever scans the operator's real `~/Projects` or `~/.config/nvim`. Reuse the file's
      existing `XDG_DATA_HOME` redirect and `before_each`/`after_each` purge-and-re-require
      shape unchanged.
- [x] **Fixture A — the 2026-12-05 drifted shape.** Build one tree under the injected root
      containing, as directories: a plain tracked repo (`specs/state.json` present); a
      source-store-shaped subdirectory with no `specs/` at all; a PURE CONTAINER parent with no
      `specs/` whose two children each hold `specs/state.json`; a TRACKED PARENT that holds
      `specs/state.json` AND whose two children each hold one; an `.opencode/specs/state.json`
      nested tree; a root-level `.opencode_OLD/specs/state.json` tree; a repo nested one level
      deeper than `max_depth` allows; and a tracked repo outside the injected root entirely.
      Assert the returned set is exactly the intended members, and assert each non-member class
      absent by name. Assert the tracked parent IS returned alongside its children and the pure
      container is NOT — the two halves of this plan's nesting decision, pinned so a future flip
      is one predicate line plus these two assertions.
- [x] **Fixture A, hidden-but-real case.** Place a `.hidden-repo/specs/state.json` under the
      injected root and assert it IS returned. This is the case that fails under a `glob`-based
      implementation and passes under `readdir`, so it pins the OpenCode exclusion as keyed on
      the `.opencode` prefix rather than on "is a dotted directory".
- [x] **Fixture B — the 2026-11-08 313-entry `/tmp` shape.** Write a registry JSON file into the
      redirected data home holding 313 rows: 311 generated across the three measured generator
      patterns (`tmp.` + exactly 10 alphanumerics; a `claude-<digits>` scratchpad segment; an
      `nvim.<user>` segment) and 2 real-looking paths. Assert BOTH reductions the task asks for:
      (a) `M.is_test_fixture` returns true for every one of the 311 and false for both real
      rows — the existing write-path filter, pinned against the historical population; and
      (b) `M.list_tracked_repos(opts)` returns a byte-identical result with that poisoned file
      present and with it absent — the structural immunity that makes "the existing test-fixture
      write path can no longer poison it" true by construction rather than by filtering.
- [x] **Fixture B, drifted-shape immunity.** Write a registry file holding the 2026-12-05
      object-keyed 15-row drifted shape (a source-store subdirectory row, a parent row, three
      out-of-root rows) and assert `M.list_tracked_repos(opts)` output is unchanged by its
      presence — the same immunity assertion against the second known-bad population.
- [x] **Liveness case.** Call `M.list_tracked_repos(opts)`, delete one fixture repo's directory,
      call again, and assert that path is absent from the second result — with no
      `prune_unreachable` call and no mutation of the registry file (assert its mtime, or its
      absence, is unchanged across both calls).
- [x] **Depth-bound case.** Assert a repo at exactly `max_depth` is returned and one a level
      deeper is not, and that passing a smaller `opts.max_depth` narrows the result
      correspondingly — pinning the bound as a real parameter rather than an accident.
- [x] **Non-interference case.** Assert that calling `M.list_tracked_repos` neither creates nor
      modifies the registry file, and that the existing `M.list()` result over the same fixture
      state is unaffected by anything the new function does.
- [x] Add no task-number reference and no record-versioning language to any assertion,
      description string, or comment (`rules/no-task-references-in-deliverables.md`,
      `rules/no-record-versioning-in-deliverables.md`): cite the module, the function, or the
      measured shape, never a task number or a draft lineage. Dates naming a measured population
      shape are facts about the corpus, not record versions, and are fine.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: This phase asserts a 313-row Fixture B composed as 311 fixture-shaped plus
2 real rows, and the three generator patterns that partition the 311. Both the total and the
partition are carried historical figures from the closed prior ruling via this task's own
description, not plan-time measurements — the live registry today holds no `/tmp` row at all, so
they cannot be re-measured. Confirm instead that the three patterns the fixture generates are
exactly the three `M.is_test_fixture` implements (read the live predicate at implementation
time); if the fixture's row count has to shift to keep the three-way partition honest, say so in
the spec's own comment rather than forcing the 311/313 split.

**Tier Justification**: `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua" -c "qa!"`
is the covering check — this phase's only declared path IS that suite, so running it executes
every line the phase adds; `suite_selection_select` over this phase's declared path set returns
`__FULL_SWEEP__` (measured at plan time), so no shell suite covers it and the
deploy-consumer-tree gate subset `--only-gate 4` carries the lint half.

**Files to modify**:
- `lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua` - add the `M.list_tracked_repos` describe block, Fixtures A and B, and the liveness, depth-bound and non-interference cases

**Verification**:
- `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua" -c "qa!"` reports 0 failed, 0 errors, and a success count strictly greater than the starting commit's 12.
- Each of the four non-member classes the task names has at least one failing-if-regressed
  assertion: a `/tmp`/scratchpad path, a source-store-shaped subdirectory, a parent-of-repository
  with no `specs/` of its own, and an out-of-root path.
- The two known-bad populations each have their own fixture, and each fixture's assertions show
  the reduction (Fixture B through two independent mechanisms: predicate refusal and structural
  immunity).
- The operator's live registry is untouched: `~/.local/share/nvim/neotex-ai/extension-repo-registry.json`
  has the same mtime and byte size before and after the spec run.
- `bash .claude/scripts/verify-deploy.sh --only-gate 4 /home/benjamin/.config/nvim` PASSes.

---

### Phase 3: Record the Contract and Close Verification [COMPLETED]

**Goal**: Write the registry contract into `lua/neotex/plugins/ai/shared/README.md` where a
consumer that has not opened the Lua module can read it, then verify the whole deliverable
against every "DONE WHEN" clause.

**Tasks**:
- [x] Re-read `lua/neotex/plugins/ai/shared/README.md` immediately before editing.
- [x] Under the existing `## Shared Extensions System` section, add a `### Repository Registry`
      subsection, following the directory's own README style (prose plus a fenced `lua` example,
      matching the `### Using Extensions` and `### Extension Locations` shape already there).
      Keep it inside the existing section rather than adding a new top-level heading, so the
      file's `## Keymaps` ordering is undisturbed.
- [x] State, in that subsection, each of the following explicitly — this is the task's "the
      contract is part of the deliverable" clause, so a missing item is a missing deliverable:
      - The two consumers and their two deliberately different populations: the stored JSON file
        at `stdpath("data") .. "/neotex-ai/extension-repo-registry.json"` read by `M.list()` for
        `Global Update`, and the scan-derived `M.list_tracked_repos()` for a dashboard consumer.
      - The returned shape: a `project_dir`-sorted array of tables each carrying
        `project_dir` (resolved absolute path), and a note that it is a table precisely so a
        consumer-driven field can be added without breaking callers.
      - The three membership predicates, each with its own one-line reason: in-root (by
        construction, from the declared root list); holds `specs/state.json` (and why
        `.claude-extensions.json` was rejected as a proxy); not an OpenCode tree (segment
        matching `.opencode*` below the root, covering both the nested and root-level shapes).
      - The declared roots and the depth bound as the two tuning knobs, with the bound's meaning
        spelled out (zero, one or two intermediate directories between a root and
        `specs/state.json`) and a note that a repository nested deeper is absent by design and
        diagnosable from this sentence.
      - That the host repository IS a member here, unlike in the stored registry, and why.
      - The liveness guarantee: membership is derived from the filesystem on every call, so a
        path that has gone away is never returned and no prune step exists on this path.
      - The staleness semantics: there is no cache and no staleness window — a repository
        created or deleted since the last call is reflected on the next one — and the measured
        per-call cost that justifies having no cache (use Phase 1's re-measured figure, not this
        plan's).
      - That `M.list_tracked_repos()` never reads or writes the stored JSON file, so no write
        path — including the historical test-fixture write path — can affect what a dashboard
        consumer sees.
- [x] Add no task-number reference and no record-versioning language: describe the current
      design only, with no "previously", "no longer", "superseded", or draft-history framing, and
      cite the module and function names rather than any task number
      (`rules/no-task-references-in-deliverables.md`,
      `rules/no-record-versioning-in-deliverables.md`, and the neovim documentation policy's own
      closing bullet).
- [x] Walk the task's "DONE WHEN" clause by clause and record, in the phase's own output, which
      artifact discharges each: the correct returned set, zero paths of the four non-member
      classes, a gone-away path not returned, a fixture per known-bad population with its
      reduction shown, the contract recorded, and the write path unable to poison it.

**Timing**: 0.75 hours

**Depends on**: 2

**Verification Tier**: full

**Commit Mode**: per-substep

**Files to modify**:
- `lua/neotex/plugins/ai/shared/README.md` - add the `### Repository Registry` contract subsection under the existing `## Shared Extensions System` section

**Verification**:
- Every bullet in this phase's contract task list is present in the README subsection, checkable
  by reading it against that list; the subsection names no task number and carries no
  record-versioning language.
- The contract's stated return shape, predicates, roots, depth bound and cost figure each match
  the code as implemented in Phase 1 and the figure measured there — a mismatch between the
  prose and the module is a failure of this phase, not a documentation nit.
- `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua" -c "qa!"` reports 0 failed, 0 errors.
- Scoped touched-path check for this phase's own in-dispatch obligation, under `/orchestrate`:
  `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/shared/extensions/repo_registry.lua lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua lua/neotex/plugins/ai/shared/README.md`,
  plus `bash .claude/scripts/verify-deploy.sh --only-gate 4 /home/benjamin/.config/nvim` (PASS;
  measured green at the starting commit).
- The complete gate set is NOT invoked independently by this phase. Under `/orchestrate` it is
  deferred, by name, to the once-per-invocation batch gate stage at the orchestration close. If
  this plan is ever executed standalone, with no orchestration close to defer to, this phase runs
  `bash .claude/scripts/verify-deploy.sh` in full instead.
- Record-versioning lint over this phase's touched path reports no BLOCKING occurrence; if the
  repo-wide sweep is run, the criterion is baseline-relative — no increase above the starting
  commit's measured 3 BLOCKING / 955 ADVISORY (excluding `specs/`).

---

## Testing & Validation

- [x] `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua" -c "qa!"`: 0 failed, 0 errors, success count above the starting commit's 12.
- [x] `M.list_tracked_repos()` over default roots, compared in the same session against a fresh
      `find /home/benjamin/Projects /home/benjamin/.config/nvim -maxdepth 4 -name state.json -path "*/specs/state.json"`,
      differs by exactly that run's OpenCode subset.
- [x] `/home/benjamin/.config/nvim` present; `agent-system/extensions/core`,
      `/home/benjamin/Projects/Logos`, `/home/benjamin/.dotfiles`,
      `/home/benjamin/Documents/Personal/Wedding`,
      `/home/benjamin/Philosophy/Papers/PossibleWorlds` and every `/tmp` path absent.
- [x] A deleted fixture directory is absent from the next call, with no registry write.
- [x] A poisoned registry file (either known-bad shape) changes nothing about the returned set.
- [x] The operator's live registry file is byte-identical before and after the full spec run.
- [x] `bash .claude/scripts/verify-deploy.sh --only-gate 4 /home/benjamin/.config/nvim`: PASS.
- [x] Record-versioning: no new BLOCKING occurrence above the measured 3 BLOCKING / 955 ADVISORY baseline.
- [x] Complete gate set discharged once at the orchestration close (deferred, not forgiven) *(deviation: deferred — not independently run by this phase, per the dispatch Batch Gate Deferral directive; the scoped narrowing form was run instead and is recorded below)*.

## Phase 3 Verification Record

Measured in this dispatch, in the foreground, against the live tree. Every figure below comes
from this run's own output; no figure is carried over from an earlier dispatch.

**Spec**: `nvim --headless -c "PlenaryBustedFile .../repo_registry_spec.lua" -c "qa!"` --
**20 success / 0 failed / 0 errors** (above the starting commit's 12).

**Live enumeration vs. `find`**: `M.list_tracked_repos()` returned **20** rows; a fresh
`find /home/benjamin/Projects /home/benjamin/.config/nvim -maxdepth 4 -name state.json -path "*/specs/state.json"`
returned **24**. `comm` shows the difference is exactly the four OpenCode trees
(`Projects/Frame/.opencode`, `Projects/ModelBuilder/.opencode`, `Projects/OpenAgents/.opencode`,
`Projects/.opencode_OLD`) and nothing else -- zero rows present in the tracked set but absent
from `find`.

**Non-member classes, all absent from the returned set**:
`agent-system/extensions/core` (source-store subdirectory), `Projects/Logos` (pure container),
`/home/benjamin/.dotfiles`, `/home/benjamin/Documents/Personal/Wedding` and
`/home/benjamin/Philosophy/Papers/PossibleWorlds` (out-of-root). Zero `/tmp` or scratchpad paths.
`/home/benjamin/.config/nvim` (the host repository) is present, as the contract states.

**Per-call cost**: mean **2.276 ms** over 10 calls, re-measured this dispatch. The README cites
Phase 1's own 2.608 ms measurement; both sit inside the "low single-digit milliseconds" claim the
prose makes, so the no-cache justification holds.

**Live registry file untouched**: `~/.local/share/nvim/neotex-ai/extension-repo-registry.json`
remains size 2298, mtime 1796422608, md5 `f1e932ef9582de11545ebb25e38fbc2a` after the full spec
run -- byte-identical, confirming the non-interference guarantee.

**Lints on the touched path**: `check-record-versioning.sh` on
`lua/neotex/plugins/ai/shared/README.md` reports **0 BLOCKING, 1 ADVISORY**; that advisory is
pre-existing (present at `HEAD`, line 115 there, shifted to 177 by this phase's insertion), so
this phase introduces none. Criterion met, and well inside the baseline-relative bound the plan
sets (3 BLOCKING / 955 ADVISORY repo-wide). `check-task-references.sh`: **0 occurrences**.

**Gate 4**: `verify-deploy.sh --only-gate 4` -- **PASS**, 1 check, 0 failures.

**Scoped touched-path check**: `verify-touched.sh --task-dir <task_dir>` over this phase's three
own paths. It resolved 19 SELECT suites and classified the two `.lua` paths as OWED (recorded in
`records/full-sweep-owed.jsonl`). Results: SELECT **17 passed / 2 failed**; OWED fallback set
**101 passed / 1 failed**.

The two failures, and why neither is this task's:
- `test-gate-cache-equivalence.sh` -- flagged `(EXPECTED)` by `run-all.sh` itself, not a
  regression.
- `test-lint-agent-contracts.sh` -- `(NEW)`, and attributable to concurrent sibling task 759, not
  to this phase. Evidence: the suite's corpus is `agent-system/extensions/*/agents/*.md` fixtures
  and contains **zero** references to any of this task's three touched paths (the five
  `README.md` basename hits are the suite's own `core/agents/README.md` fixture, not
  `lua/neotex/plugins/ai/shared/README.md`, whose full path appears 0 times); every `[FAIL]` line
  names an agent `.md` fixture; and sibling 759 committed `fae5cb8f5` into
  `agent-system/extensions/core/agents/` at 02:06:48, during this dispatch. The same failure was
  independently observed and attributed the same way in Phases 1 and 2.

**Full gate set deferred, not run**: per the dispatch's Batch Gate Deferral directive, the
complete gate set was NOT independently invoked by this phase. It is deferred by name to the
once-per-invocation close at the end of this `/orchestrate` batch, where it is attributed back to
this task by its own `modified_files`. The two `.lua` paths classified OWED by `verify-touched.sh`
are owed to that same close -- recorded, never forgiven.

### DONE WHEN, clause by clause

| Clause | Discharged by |
|---|---|
| Registry returns exactly the real repositories as settled by research | Live run: 20 rows, equal to `find`'s 24 minus exactly the 4 OpenCode trees |
| Zero `/tmp`, scratchpad, source-store-subdirectory or parent-of-repository paths | Live run: all five named non-member paths absent, zero `/tmp` rows; Fixture A pins one assertion per class |
| A registered path that has gone away is not returned | Spec `liveness` case: a deleted fixture directory is absent from the next call, with no registry write |
| A fixture pins each known-bad population and shows it reduced | Fixture B pins the 313-row `/tmp` shape (predicate refuses all 311) and the drifted 15-row shape; both assert structural immunity |
| The contract is recorded | `lua/neotex/plugins/ai/shared/README.md`, `### Repository Registry` -- all eight required items present |
| The existing test-fixture write path can no longer poison it | `M.list_tracked_repos()` never reads or writes `registry_file`; spec `non-interference` case plus the measured byte-identical live file |

---
## Artifacts & Outputs

- `lua/neotex/plugins/ai/shared/extensions/repo_registry.lua` — `TRACKED_ROOT_MAX_DEPTH`,
  `default_tracked_roots()`, `M.is_tracked_repo`, `M.is_opencode_tree`, `M.list_tracked_repos`,
  and a two-consumer header section; every pre-existing function unchanged.
- `lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua` — a
  `M.list_tracked_repos` describe block with Fixtures A and B and the liveness, depth-bound,
  hidden-but-real and non-interference cases.
- `lua/neotex/plugins/ai/shared/README.md` — a `### Repository Registry` contract subsection
  recording shape, predicates, roots, bound, liveness and staleness semantics.
- One summary artifact at implementation completion.

## Rollback/Contingency

Every change is additive: three files, no existing function's behavior altered, no stored-file
schema change, no migration. Reverting is `git revert` of this task's phase commits, or deleting
the new function, the new describe block and the new README subsection — after which
`Global Update` and the stored registry behave exactly as they do at the starting commit, which
the existing 12-case spec pins.

If Phase 1's `readdir` walk measures unacceptably slow, the contingency is the depth-indexed
`vim.fn.glob` scan measured at plan time (1.70 ms mean), accepting that the OpenCode exclusion
then rests partly on `glob`'s implicit dotfile behavior — in which case the hidden-but-real case
in Phase 2 must be removed rather than left failing, and the README contract must state that a
hidden directory under a root is not enumerated. Do not take this branch without recording the
measurement that motivated it.

If the live population is found to have drifted again between phases, re-enumerate and report
the drift rather than editing a pinned expectation: no phase criterion depends on a fixed count,
precisely so this stays a reportable observation instead of a blocker.
