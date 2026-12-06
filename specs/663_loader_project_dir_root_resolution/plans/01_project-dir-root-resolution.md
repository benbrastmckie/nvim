# Implementation Plan: Loader project_dir Root Resolution

- **Task**: 663 - Resolve the extension loader's project_dir to the git toplevel instead of vim.fn.getcwd(), and refuse a load whose cwd resolves under an agent-system source store.
- **Status**: [IMPLEMENTING]
- **Effort**: 3.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/663_loader_project_dir_root_resolution/reports/01_project-dir-root-resolution.md
- **Artifacts**: plans/01_project-dir-root-resolution.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: neovim
- **Lean Intent**: false

## Overview

`lua/neotex/plugins/ai/shared/extensions/init.lua` resolves its deploy target as
`opts.project_dir or vim.fn.getcwd()` at six independent public entry points, with no git-root
resolution and no check that the resulting directory is a project root rather than a directory
inside an extension source store. The fix adds one shared resolver in `state.lua`
(git-toplevel redirection for an omitted value, unconditional source-store refusal for every
value), wires it into all six entry points *before* any filesystem mutation runs, and stops both
ledger-write call sites from discarding a refusal and reporting success anyway. Done when no
load, unload, reload, resync, regenerate or wipe path can act against a directory that is not the
root of the tree being deployed into, a mis-rooted invocation is visibly refused or correctly
redirected, and a normal root-cwd load is demonstrably unchanged.

### Research Integration

The research report settled all four of the dispatch's open questions, and this plan adopts each:
(a) resolve via `git rev-parse --show-toplevel`, falling back to the caller-supplied /
`vim.fn.getcwd()` value unchanged on any git failure — never an unconditional refusal; (b) a
legitimately non-git target directory must keep working, which the fallback branch guarantees;
(c) the resolver belongs at the `init.lua` entry points, because `state.lua`'s existing
write-chokepoint guard is reached only *after* every file copy has already happened — `state.lua`'s
guard is kept as a defense-in-depth backstop, not removed; (d) `unload`/`reload`/`resync_all` each
need the same treatment at their own entry line. The report's Finding 2 (the existing guard fires
too late and both `state_mod.write` returns are discarded, so a mis-rooted load copies real files
*and reports success*) is the substantive gap this plan closes, and it is carried forward in full.

**Two premise corrections re-derived live at plan time** (the report's own figures did not hold):

1. **Six defaulting entry points, not four.** Both the dispatch description and the research
   report state four. `grep -n "opts.project_dir or vim.fn.getcwd()"` against
   `lua/neotex/plugins/ai/shared/extensions/init.lua` at the starting commit returns **six**
   lines: `610` (`manager.load`), `1183` (`manager.unload`), `1391` (`manager.reload`), `1506`
   (`manager.resync_all`), `1806` (`manager.regenerate`), `1865` (`manager.wipe`). The report's
   claim that "no fifth call site exists" is false. The two missed sites are the most consequential
   of the six: `manager.wipe` computes `target_dir = project_dir .. "/" .. config.base_dir` and
   then runs `vim.fn.delete(target_dir, "rf")`, so a mis-rooted wipe is a destructive recursive
   delete aimed into the source store, not merely a stray ledger write. `manager.regenerate`
   reads and reloads against the same mis-rooted value. This plan covers all six.
2. **The picker does not always pass an explicit `project_dir`.** The report's Finding 4 asserts
   it "never omits" the option and builds its rationale on that. Live grep of
   `lua/neotex/plugins/ai/claude/commands/picker/init.lua` finds six call sites that **omit** it
   (`:243` `unload`, `:271` `resync_all`, `:496` `resync_all`, `:566` `unload`, `:568` `reload`,
   `:586` `load`) beside the two that pass it (`:127` `wipe`, `:328` `resync_all`). The report's
   *conclusion* — refusal unconditional, git-toplevel redirection only for an omitted value —
   survives unchanged and is in fact strengthened, since redirection now demonstrably reaches the
   picker's dominant paths; only its stated rationale rested on the incomplete census.

**Carried figures from the dispatch description, explicitly not re-derived**: the 68KB ledger
size, the 691 installed-file count, and the 2026-11-12 01:03 timestamp are **CARRIED-UNVERIFIED**
from the dispatch description via the research report's own Appendix. The phantom file was deleted
before either round, so these numbers cannot be re-derived against the filesystem. Nothing in this
plan depends on them; the mechanism (file-copy-and-report-success before a late write refusal) was
re-derived live and is what the phases act on.

**Re-verified unchanged at plan time**: `state.lua`'s `M.write` source-store guard exists at
`state.lua:116-132` with the literal `project_dir:find("agent-system/extensions/", 1, true)`
predicate; both `state_mod.write` call sites (`init.lua:1120`, `:1337`) discard their return
value; `state_spec.lua` exists and covers the guard in both directions; **no `init_spec.lua`
exists**. One report claim is stale in a harmless direction: `loader_spec.lua` now also exists
(added by an unrelated commit), which the report's spec-file inventory omits — it changes nothing
about this plan's work.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, so no roadmap consultation
was performed and no roadmap items are claimed.

## Goals & Non-Goals

**Goals**:
- One shared `project_dir` resolver, with a single home for the source-store predicate, reusing
  the `git -C ... rev-parse --show-toplevel` + `vim.v.shell_error` idiom already established in
  this same module (`state.lua`'s `M.resolve_source_git_head`).
- All six `init.lua` entry points resolve through it, with the check running strictly *before*
  any directory creation, file copy, file removal, settings snapshot, or recursive delete.
- Neither ledger-write call site can report success when the write was refused.
- A new `init_spec.lua` asserting the refusal and the redirection **against the filesystem**, plus
  the dispatch's required negative control.

**Non-Goals**:
- Removing or weakening `state.lua`'s existing `M.write` guard — it is kept as a backstop.
- Any change to `scripts/validate-artifact.sh`'s `_cgs_find_repo_root` or
  `scripts/skill-base.sh`'s `skill_get_extension_dir`. Both are named in the dispatch description
  as motivation and both are explicitly outside this task's EDIT TARGET.
- Any change to `lua/neotex/plugins/ai/claude/commands/picker/`. The picker is a consumer here,
  not an edit target; its two explicit-`project_dir` call sites will surface a refusal rather than
  a redirection, which is a sanctioned outcome (see Risks).
- Redirecting an explicitly supplied `project_dir` via git-toplevel. An explicit value is
  validated and otherwise honoured, never rewritten.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Picker `[Wipe]` (`:127`, explicit `project_dir = vim.fn.getcwd()`) invoked from inside the source store now refuses instead of redirecting | L | L | Intended and sanctioned: the dispatch's DONE WHEN accepts "visibly refused **or** correctly redirected". A refusal here is strictly better than today's `rm -rf` into the source store. The refusal string already names the remedy ("Pass an explicit, real project_dir"); Phase 2 keeps that wording. |
| Redirecting an explicit value would break the picker's multi-project `resync_all` (`:328`, a registry row that may legitimately be a subdirectory of a larger repo) | H | L | The resolver never redirects an explicit value — only validates it. This is a design constraint, not a mitigation applied afterward. |
| `manager.load`/`unload` returning `false` where they previously returned `true` changes a contract the picker consumes | M | M | Phase 2 enumerates the dependent call sites and Phase 2's verification confirms the picker module still loads; the new `false` return only ever replaces a case that was already broken (a refused ledger write misreported as success). |
| Shelling out to `git rev-parse` on every entry point adds latency | L | H | Negligible against the file-copy work the same call performs; `state.lua` already pays an equivalent cost per `mark_loaded`. Only the omitted-value branch shells out at all. |
| A future test fixture placing a temp sandbox literally under `agent-system/extensions/...` would now be refused through `init.lua` too, not only through `state.lua` | L | L | This is the intended behaviour. `state_spec.lua`'s existing positive fixture deliberately constructs that shape and asserts refusal; no existing test relies on the opposite. Phase 3's fixtures use the same convention. |
| `resync_all`/`regenerate` return a result table, not `(ok, err)`, so a refusal has no obvious channel | M | M | Phase 2 records the refusal as a `failed` entry, matching `regenerate`'s own existing `{ name = "<manifest>", error = ... }` idiom rather than inventing a new shape. |

## Decisions

- **The source-store refusal check runs on every `project_dir` value about to be acted on,
  regardless of whether it was explicit or defaulted; the git-toplevel redirection runs only when
  the value was omitted.** Adopted from the research report. The plan-time census correction above
  (picker call sites in both shapes) confirms both halves are load-bearing: six picker sites omit
  the value and benefit from redirection, two supply it and are covered only by the refusal.
- **The predicate gets one home.** Rather than duplicating the `"agent-system/extensions/"`
  literal into a second place, Phase 1 extracts it from `M.write` into a named exported helper
  that both `M.write` and the new resolver call. Two copies of a security-shaped literal is the
  kind of drift that makes the next change land in one place only.
- **The guard is placed at the entry points, not solely at the write chokepoint.** This
  deliberately departs from the structural ruling recorded in
  `.claude/context/standards/working-tree-residue-disposition.md`'s Class 4 "Structural Ruling" §3,
  which chose "narrow the write at its single chokepoint" over guarding the resolve sites. That
  ruling is correct for the failure it addressed (a stray ledger file) and insufficient for this
  one: the chokepoint is downstream of every file copy and of `manager.wipe`'s recursive delete, so
  a chokepoint-only guard cannot prevent filesystem mutation. The chokepoint guard is kept; this
  plan adds the earlier check rather than relocating it.
- **Verification criteria are phrased absolutely, not baseline-relative.** Measured at plan time
  against the starting commit `d5f9583122a4390f507d6b4d028cb3e60d3cdad0`:
  `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/shared/extensions/state.lua lua/neotex/plugins/ai/shared/extensions/init.lua`
  selected 4 suites and reported `4 passed, 0 failed (0 expected, 0 NEW), 0 skipped`, exit 0. The
  gate is green at the starting commit, so the absolute form is the correct and preferred one and
  no baseline-relative phrasing is owed.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel.

### Phase 1: Shared project_dir resolver in state.lua [COMPLETED]

**Goal**: One resolver and one source-store predicate, both in `state.lua`, unit-tested, with
`M.write`'s existing guard behaviour preserved exactly.

**Tasks**:
- [x] Re-read `lua/neotex/plugins/ai/shared/extensions/state.lua` immediately before editing (a
      sibling task is dispatched this same cycle; see the dispatch's Territory block).
- [x] Extract the `project_dir:find("agent-system/extensions/", 1, true)` predicate from
      `M.write` into a named exported helper (e.g. `M.is_source_store_nested(dir)`) returning a
      boolean, with a LuaDoc block. Rewrite `M.write`'s guard to call it, keeping the existing
      error string and `vim.notify(err, vim.log.levels.ERROR)` call verbatim so the two
      pre-existing `state_spec.lua` assertions continue to pass unchanged.
- [x] Add `M.resolve_project_dir(explicit)` with a LuaDoc block, returning
      `project_dir, nil` on success or `nil, err` on refusal:
      - when `explicit` is a non-empty string: run the predicate against it; refuse with a
        message naming the offending value, otherwise return it **unchanged** (no redirection).
      - when `explicit` is nil or empty: run
        `git -C <vim.fn.shellescape(vim.fn.getcwd())> rev-parse --show-toplevel 2>/dev/null`,
        mirroring `M.resolve_source_git_head`'s existing idiom (`vim.fn.system` +
        `vim.v.shell_error ~= 0` + trailing-whitespace strip + empty-string check); on any
        failure fall back to `vim.fn.getcwd()` unchanged; then run the predicate against whatever
        value resulted.
- [x] Add unit tests to `state_spec.lua` using the file's existing
      `vim.fn.tempname()`/`mkdir`/`after_each(delete)` fixture convention: the predicate in both
      directions; `M.resolve_project_dir` refusing a source-store-nested explicit value;
      `M.resolve_project_dir` returning an ordinary explicit value unchanged; and
      `M.resolve_project_dir(nil)` from a non-git temp directory falling back to the cwd rather
      than erroring. Follow `.claude/context/project/neovim/standards/lua-assertion-patterns.md`
      for `string:match()` assertion shape.
- [x] Run the spec and confirm green, including the two pre-existing `M.write` guard tests.

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/shared/extensions/state.lua lua/neotex/plugins/ai/shared/extensions/state_spec.lua` covers this phase's declared set, selecting `test-deploy-freshness.sh`; the edit is confined to one module plus its own spec and changes no existing function's signature.

**Files to modify**:
- `lua/neotex/plugins/ai/shared/extensions/state.lua` - extract the source-store predicate into an exported helper; add `M.resolve_project_dir`
- `lua/neotex/plugins/ai/shared/extensions/state_spec.lua` - add predicate and resolver unit tests

**Verification**:
- `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/shared/extensions/state_spec.lua" -c "q"` reports zero failures, with the two pre-existing `M.write` guard tests still passing.
- `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/shared/extensions/state.lua lua/neotex/plugins/ai/shared/extensions/state_spec.lua` exits 0 (absolute criterion; the gate was measured green at the starting commit — see Decisions).
- `grep -c "agent-system/extensions/" lua/neotex/plugins/ai/shared/extensions/state.lua` shows the literal appearing in exactly one executable predicate (occurrences inside comment/docstring text do not count), confirming the single-home decision.

---

### Phase 2: Wire the resolver into all six init.lua entry points and check both ledger-write returns [COMPLETED]

**Goal**: No `init.lua` entry point can mutate the filesystem against an unresolved or
source-store-nested `project_dir`, and no caller is told a refused ledger write succeeded.

**Tasks**:
- [x] Re-read `lua/neotex/plugins/ai/shared/extensions/init.lua` immediately before editing
      (concurrent sibling dispatch this cycle).
- [x] Replace each of the six `local project_dir = opts.project_dir or vim.fn.getcwd()` lines
      with a `state_mod.resolve_project_dir(opts.project_dir)` call, positioned **before**
      `target_dir` is computed and before any of: `helpers.ensure_directory`,
      `loader_mod.copy_category`, `loader_mod.remove_installed_files`,
      `loader_mod.load_syncprotect`, `settings_backup.backup`, `state_mod.read`, or
      `vim.fn.delete(target_dir, "rf")`. Propagate a refusal per each function's own documented
      return contract:
      - `manager.load`, `manager.unload`, `manager.reload`: `return false, err`.
      - `manager.wipe`: `return false, err`, matching its existing snapshot-failure refusal shape
        (its LuaDoc already documents `false` + a refusal string, so no contract change is needed).
      - `manager.resync_all`: insert `{ name = "<project_dir>", error = err }` into
        `result.failed` and return `result` early, before `manager.list_loaded` is called.
      - `manager.regenerate`: insert `{ name = "<project_dir>", error = err }` into
        `result.failed` and return `result` early, matching its existing `<manifest>` idiom.
- [x] Check the return value of `state_mod.write(project_dir, state, config)` at `init.lua:1120`
      (in `manager.load`) and `:1337` (in `manager.unload`), and `return false, err` instead of
      the current unconditional success return when the write was refused.
- [x] Update each affected function's LuaDoc `@return` block to state the new refusal outcome.
- [x] Confirm the picker's dependent call sites still behave: `lua/.../picker/init.lua` lines
      `127`, `243`, `271`, `328`, `496`, `566`, `568`, `586`. Read-only inspection plus a module
      load — the picker is **not** an edit target for this task.

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/shared/extensions/init.lua` covers this phase's declared set, selecting `test-deploy-orphans.sh`, `test-deploy-verify-overlap.sh` and `test-mcp-merge-target.sh`; the return-value contract change spans files, so the enumerated direct dependent (`lua/neotex/plugins/ai/claude/commands/picker/init.lua`) is checked alongside it.

**Scope Hypothesis**: six defaulting entry points (`init.lua` lines 610, 1183, 1391, 1506, 1806, 1865) and two unchecked `state_mod.write` call sites (lines 1120, 1337) — measured live at plan time against starting commit `d5f9583122a4390f507d6b4d028cb3e60d3cdad0`, correcting the research report's and the dispatch description's count of four. Confirm at implementation time with `grep -n "opts.project_dir or vim.fn.getcwd()" lua/neotex/plugins/ai/shared/extensions/init.lua` (expect zero remaining matches) and `grep -n "state_mod.write" lua/neotex/plugins/ai/shared/extensions/init.lua` (expect both executable call sites to bind their return value). Line numbers will have drifted by the time this phase runs; locate the sites by the grep, not by the numbers.

**Files to modify**:
- `lua/neotex/plugins/ai/shared/extensions/init.lua` - resolve `project_dir` through the new resolver at all six entry points before any filesystem mutation; bind and propagate both `state_mod.write` return values; update LuaDoc `@return` blocks

**Verification**:
- `grep -n "opts.project_dir or vim.fn.getcwd()" lua/neotex/plugins/ai/shared/extensions/init.lua` returns no matches.
- Every `state_mod.write(` executable call site in `init.lua` binds its return value (confirmed by reading each match of `grep -n "state_mod.write" lua/neotex/plugins/ai/shared/extensions/init.lua`).
- `nvim --headless -c "lua require('neotex.plugins.ai.shared.extensions')" -c "q"` and `nvim --headless -c "lua require('neotex.plugins.ai.claude.commands.picker')" -c "q"` both load without error.
- The four pre-existing specs in this directory (`state_spec.lua`, `manifest_spec.lua`, `merge_spec.lua`, `repo_registry_spec.lua`, `loader_spec.lua`) still report zero failures under `PlenaryBustedFile`. *(deviation: `manifest_spec.lua`, `repo_registry_spec.lua`, `loader_spec.lua`, and `state_spec.lua` all report zero failures; `merge_spec.lua` reports 2 pre-existing failures unrelated to this phase's edits — confirmed by git ancestry that commit `5a04fbf42` ("task 706 phase 3: retire memory-nudge.sh and deregister it everywhere") already landed on HEAD before this task's own creation commit, leaving `merge_spec.lua`'s fixture stale for a hook this phase never touches. `init.lua`/`state.lua`/`state_spec.lua` are the only files this task edited; `merge.lua`/`merge_spec.lua` are untouched and out of this task's EDIT TARGET scope. Recorded via `issue-record.sh`.)*
- `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/shared/extensions/init.lua` exits 0 (absolute criterion; gate measured green at the starting commit).

---

### Phase 3: Filesystem-asserted init_spec.lua and final verification [COMPLETED]

**Goal**: The dispatch's VERIFICATION requirement is discharged by tests that assert against the
filesystem rather than inferring from a return value, including the required negative control.

**Tasks**:
- [x] Create `lua/neotex/plugins/ai/shared/extensions/init_spec.lua` (none exists today — confirmed
      live at plan time), following the `vim.fn.tempname()`/`mkdir`/`after_each(delete)` fixture
      convention and the `-- Run with: nvim --headless -c "PlenaryBustedFile %"` header comment
      used by every other spec in this directory. No test may use a real
      `agent-system/extensions/` path as a write target; fabricate the shape under a temp root, as
      `state_spec.lua` already does.
- [x] Case (a) — **refusal, filesystem-asserted**: invoke `manager.load` with a `project_dir`
      under a fabricated `<temp>/agent-system/extensions/<name>/`. Assert the call returns
      `false` with a non-nil error, **and** that no `.claude/` directory and no
      `.claude-extensions.json` exist anywhere beneath that path afterward
      (`vim.fn.isdirectory` / `vim.fn.filereadable`), not merely that the return value was false.
- [x] Case (b) — **git-toplevel redirection**: create a temp directory, `git init` it, create a
      subdirectory inside it, set cwd to that subdirectory, invoke `manager.load` with
      `project_dir` **omitted**, and assert the ledger lands at the temp repo's root rather than
      in the subdirectory.
- [x] Case (c) — **negative control, required by the dispatch**: invoke `manager.load` against an
      ordinary non-git temp directory and assert it behaves exactly as before — the ledger lands
      at that root and records the same extension set. This case is mandatory, not optional.
- [x] Case (d) — the other five entry points: `manager.unload`, `manager.reload`,
      `manager.resync_all`, `manager.regenerate` and `manager.wipe` each refuse a
      source-store-nested explicit `project_dir` with **no filesystem mutation**. The
      `manager.wipe` case specifically asserts that the would-be `target_dir` still exists
      afterward, since wipe's unguarded path is a recursive delete.
- [x] Run the new spec and confirm green.

**Timing**: 1.25 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `lua/neotex/plugins/ai/shared/extensions/init_spec.lua` - new spec file covering the refusal, the redirection, the negative control, and the five non-`load` entry points

**Verification**:
- `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/shared/extensions/init_spec.lua" -c "q"` reports zero failures, with cases (a) through (d) all present and the negative control (c) passing.
- Scoped touched-path check, this phase's own in-dispatch obligation under `/orchestrate`:
  `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/shared/extensions/state.lua lua/neotex/plugins/ai/shared/extensions/state_spec.lua lua/neotex/plugins/ai/shared/extensions/init.lua lua/neotex/plugins/ai/shared/extensions/init_spec.lua` exits 0.
- The complete gate set (`bash .claude/scripts/verify-deploy.sh`) is **deferred to the orchestration close** (`context/contracts/batch-gate-stage.md`), not independently invoked by this phase. This phase's closure notes must record that deferral explicitly. *(Closure note: deferred as directed by this dispatch's Batch Gate Deferral section — the scoped `verify-touched.sh` invocation above ran instead, selecting `test-deploy-freshness.sh`, `test-deploy-orphans.sh`, `test-deploy-verify-overlap.sh`, `test-mcp-merge-target.sh` plus the OWED fallback set (102 suites total), all passing; the once-per-batch `verify-deploy.sh` close runs exactly once at the end of this `/orchestrate` invocation and is attributed back to this task via `modified_files`.)*

---

## Testing & Validation

- [x] `state_spec.lua` green, including both pre-existing `M.write` guard assertions, unchanged.
- [x] `init_spec.lua` green, with the refusal asserted against the filesystem (no `.claude/` tree
      and no ledger created under the fabricated source-store path) rather than against a return
      value.
- [x] The negative control passes: a normal non-git-root load writes its ledger at that root and
      records the same extension set as before the change.
- [x] The git-toplevel redirection case passes: a load from a subdirectory of a git repo, with
      `project_dir` omitted, lands at the repo root.
- [x] `manager.wipe` refuses a source-store-nested `project_dir` with its target directory still
      intact afterward.
- [x] Zero remaining `opts.project_dir or vim.fn.getcwd()` occurrences in `init.lua`.
- [x] Both `state_mod.write` call sites bind and propagate their return value.
- [x] `verify-touched.sh` exits 0 over the four touched paths.
- [ ] The complete gate set runs once at the orchestration close. *(deferred per this dispatch's Batch Gate Deferral section -- not yet run as of this phase's close)*

## Artifacts & Outputs

- `lua/neotex/plugins/ai/shared/extensions/state.lua` - exported source-store predicate and `M.resolve_project_dir`
- `lua/neotex/plugins/ai/shared/extensions/state_spec.lua` - extended with predicate and resolver unit tests
- `lua/neotex/plugins/ai/shared/extensions/init.lua` - six entry points resolving through the resolver; both ledger-write returns propagated
- `lua/neotex/plugins/ai/shared/extensions/init_spec.lua` - new; filesystem-asserted refusal, redirection, negative control, and five non-`load` entry-point cases
- `specs/663_loader_project_dir_root_resolution/plans/01_project-dir-root-resolution.md` - this plan

## Rollback/Contingency

All four files are Lua modules with no generated or derived surface, so reverting is a plain
source revert with nothing to regenerate afterward.

- **Per-phase**: each phase closes with its own commit, so a single phase is reverted with
  `git revert <sha>` of that commit — no working-tree discard, and therefore no snapshot needed.
- **Mid-phase, uncommitted**: if work must be abandoned with uncommitted changes present, take a
  durable non-reverting checkpoint first (`bash .claude/scripts/git-snapshot.sh 663 --no-revert`),
  then fix forward. A genuine rollback that discards uncommitted work follows
  `context/contracts/recovery.md`'s rollback rung for the exact invocation shape, including its
  out-of-scope override flag; never a bare precautionary `git-snapshot.sh 663`.
- **Partial landing is safe**: Phase 1 is additive (a new helper and a new resolver; `M.write`'s
  behaviour is unchanged), so Phase 1 landing without Phase 2 leaves the system exactly as capable
  as today, with dead-but-tested code. Phase 2 landing without Phase 3 leaves the fix in place but
  unverified by the dispatch's required filesystem assertions — acceptable as an interim state,
  not as a completion state.
- **Concurrency**: a sibling task is dispatched this same cycle against
  `lua/neotex/plugins/ai/sapience/` and `lua/neotex/config/keymaps.lua` — disjoint from this
  task's four files. Stage only this task's own files by explicit path; never a directory or glob
  add; never `git-snapshot.sh` in its reverting default mode.
