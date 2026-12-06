# Research Report: Loader project_dir Root Resolution

**Task**: 663 - Resolve the extension loader's project_dir to the git toplevel instead of vim.fn.getcwd(), and refuse a load whose cwd resolves under an agent-system source store.
**Started**: 2026-12-06T02:52:12Z
**Completed**: 2026-12-06T03:40:00Z
**Effort**: Medium (1-2 phases: shared resolver + four call sites + return-value propagation + new spec file)
**Dependencies**: None
**Sources/Inputs**:
- `lua/neotex/plugins/ai/shared/extensions/init.lua` (manager.load/unload/reload/resync_all)
- `lua/neotex/plugins/ai/shared/extensions/state.lua` (M.read/M.write, existing guard)
- `lua/neotex/plugins/ai/shared/extensions/loader.lua` (copy_category, check_conflicts)
- `lua/neotex/plugins/ai/shared/extensions/config.lua`
- `lua/neotex/plugins/ai/shared/extensions/state_spec.lua` (existing guard test, only coverage that exists today)
- `lua/neotex/plugins/ai/claude/commands/picker/init.lua`, `.../display/entries.lua` (real callers)
- `.claude/context/standards/working-tree-residue-disposition.md` (Class 4's own design rationale)
- `git log` on `state.lua` (task 618 phase 4, completed 2026-11-26 — after this task's own 2026-11-19 description was recorded)
**Artifacts**: specs/663_loader_project_dir_root_resolution/reports/01_project-dir-root-resolution.md (this report)
**Standards**: report-format.md, artifact-formats.md
**Landing Target**: `lua/neotex/plugins/ai/shared/extensions/init.lua`'s four `manager.load`/`manager.unload`/`manager.reload`/`manager.resync_all` entry points (new shared resolver + universal refusal check, replacing each function's own `opts.project_dir or vim.fn.getcwd()` line), plus the two unchecked `state_mod.write` return values at `init.lua:1120` and `init.lua:1337`, plus a new `init_spec.lua` (no spec file for this module exists today).

## Executive Summary

- **The dispatch's premise is partly stale**: `state.lua`'s `M.write` already gained a
  source-store-nesting refusal (`git log` shows `task 618 phase 4`, completed 2026-11-26 — one
  week *after* this task's own description was recorded on 2026-11-19). The write-side guard the
  description asks "research" to decide on already exists and is tested
  (`state_spec.lua`). Re-deriving this live, rather than trusting the dispatch's own age-flagged
  description, changes the shape of the remaining work.
- **The existing guard is real but late, and its failure is silently swallowed.** In
  `manager.load`, every real file copy (`loader_mod.copy_category`, 11 categories) and
  `helpers.ensure_directory(target_dir)` run *before* `state_mod.write` is ever reached. Both of
  `init.lua`'s `state_mod.write(...)` call sites (`:1120` in `load`, `:1337` in `unload`) discard
  the return value entirely. So today, a load whose `project_dir` resolves inside the source
  store still copies real files into `agent-system/extensions/<ext>/.claude/...` *and still
  reports success* to the caller — only the final ledger write is refused (logged via
  `vim.notify`, easily missed on a `confirm=false` call such as a dependency load, `reload`, or
  `resync_all`). This is the live gap task 663 should close; it is not merely "untidy," it is
  undetected by the current test suite (no spec exists for `init.lua`'s four entry points at
  all).
- **`git rev-parse --show-toplevel` (with a non-git fallback to the current `vim.fn.getcwd()`
  behavior) is the correct general resolution**, not an unconditional refusal: this repository's
  own `agent-system/extensions/` is a plain subdirectory of the same git repo (no
  `.gitmodules`/nested `.git`), so toplevel-from-any-subdirectory already resolves to the correct
  project root (`/home/benjamin/.config/nvim`) for the exact incident class described. It also
  answers the dispatch's open question (b): a legitimately non-git target directory must keep
  working, and `git rev-parse --show-toplevel` fails cleanly (non-zero exit) in that case, so the
  resolver's fallback preserves today's behavior exactly.
- **The guard belongs at all four `init.lua` entry points, not solely inside `state.lua`'s path
  construction** (answers (c)): `state.lua` is reached too late to prevent the file-copy side
  effect. The existing `state.lua` guard should be *kept* as a defense-in-depth backstop (it is
  already committed and tested), not removed.
- **The resolver must not key off "was `opts.project_dir` explicit or defaulted."** The picker UI
  (the primary real-world caller) never leaves `project_dir` nil — `picker/init.lua:127`
  (`exts.wipe`) and `:328` (`exts.resync_all`) both pass an explicit `project_dir` computed by the
  caller (`vim.fn.getcwd()` or a multi-project registry's `row.project_dir`). A fix gated on "only
  resolve when `opts.project_dir` is nil" would never fire for the picker's own call shape. The
  cheap source-store-segment refusal check must run on whatever `project_dir` value is about to
  be used, every time, regardless of where it came from; only the git-toplevel *redirection*
  (not the refusal) should be skipped when the caller supplied an explicit value, since an
  explicit value (e.g. a multi-project registry entry) is sometimes deliberately a different,
  already-correct root.
- **`unload`, `reload`, and `resync_all` need the fix too, but not independently**: `reload` and
  `resync_all` each compute their own `project_dir` once at entry and pass it down explicitly to
  the `load`/`unload` calls they make, so fixing all four entry points' own
  `opts.project_dir or vim.fn.getcwd()` line (the same one-line change, four times) is both
  necessary and sufficient — no fifth call site exists. `unload` matters independently because it
  calls `loader_mod.remove_installed_files` against `project_dir`-derived paths before its own
  `state_mod.write`; a mis-rooted unload would attempt deletions against the wrong tree, the
  dispatch's own concern (d).

## Context & Scope

Scope: `lua/neotex/plugins/ai/shared/extensions/` only (per the dispatch's own EDIT TARGET). Two
bash consumers named in the dispatch description (`scripts/validate-artifact.sh`'s
`_cgs_find_repo_root`, `scripts/skill-base.sh`'s `skill_get_extension_dir`) are explicitly out of
scope for this task's edit target and are not analyzed further here beyond what the dispatch
already states.

This research re-derived the dispatch's claims against live code and git history rather than
treating the 2026-11-19-recorded description as current, per the dispatch's own "Recorded
Starting Position" instruction. One material fact changed since that recording: `state.lua`'s
write-side guard (below) did not exist when the description was written and does now.

## Findings

### 1. `state.lua` already has a write-chokepoint guard (task 618 phase 4, 2026-11-26)

`M.write` (state.lua:97-124) refuses, loudly, when the resolved `project_dir` contains the
literal substring `"agent-system/extensions/"`:

```lua
if project_dir:find("agent-system/extensions/", 1, true) then
  local err = "state.lua M.write: refused to write extensions.json into a source-store " ...
  vim.notify(err, vim.log.levels.ERROR)
  return false, err
end
```

This is covered by `state_spec.lua` (both directions: refusal for a `.../agent-system/extensions/core`
temp path, and continued success for an ordinary temp project root). The design rationale is
recorded in `.claude/context/standards/working-tree-residue-disposition.md`'s Class 4 row and
"Structural Ruling" §3: it deliberately chose "narrow the write at its single chokepoint" over
"guarding all thirteen read/resolve sites that could theoretically produce the same bad
`project_dir`" — i.e. task 618 knowingly left `init.lua`'s own four `project_dir`-defaulting call
sites untouched, treating the write-chokepoint fix as sufficient closure for the observed
incident shape (a stray ledger file).

### 2. The write guard is reached too late and its refusal is silently discarded

Tracing `manager.load` (init.lua:607-1130) in call order:

1. `local project_dir = opts.project_dir or vim.fn.getcwd()` (line 610) — unguarded.
2. `target_dir = project_dir .. "/" .. config.base_dir` (line 611).
3. `state_mod.read(project_dir, config)` (line 636) — `M.read` has no guard at all; it silently
   returns an empty default state when nothing exists at the (possibly wrong) path.
4. `helpers.ensure_directory(target_dir)` (line ~771) — creates the directory tree
   unconditionally.
5. Eleven `loader_mod.copy_category(...)` calls (lines ~805-1049) — copy real files into
   `target_dir` unconditionally. This is where real `.claude/**` content would land inside
   `agent-system/extensions/<ext>/` if `project_dir` is mis-rooted.
6. `state_mod.mark_loaded(...)` then `state_mod.write(project_dir, state, config)` (line 1120) —
   **only here** does the existing guard fire, and:

```lua
state_mod.write(project_dir, state, config)   -- return value discarded
...
return true, nil                               -- manager.load reports success regardless
```

The same pattern repeats in `manager.unload` (`state_mod.write(project_dir, state, config)` at
line 1337, also unchecked) after `loader_mod.remove_installed_files` has already run against
`project_dir`-derived absolute paths.

**Consequence**: with today's code (guard included), a load whose `project_dir` resolves inside
`agent-system/extensions/<name>/` still physically copies a full `.claude/**` (or `.opencode/**`)
tree into that source-store subdirectory, still reports `true, nil` (success) to the caller, and
only fails to write the ledger — a `vim.notify` ERROR that is easy to miss on any `confirm=false`
call path (a recursive dependency load, `reload`'s internal `unload`+`load`, or `resync_all`'s
loop over every active extension, none of which show an interactive dialog). This is a worse
failure mode than the originally observed incident: no ledger record exists to show what was
installed, yet real files are present, undetected, with the caller believing the operation
succeeded.

No spec file exists for `init.lua`'s `manager.load`/`unload`/`reload`/`resync_all` at all (only
`manifest_spec.lua`, `repo_registry_spec.lua`, `state_spec.lua`, `merge_spec.lua` exist under this
directory), so this gap is currently untested.

### 3. `git rev-parse --show-toplevel` resolves the exact incident class correctly, with a safe fallback

`agent-system/extensions/` is a plain subdirectory of this same git repository — confirmed live:
`git rev-parse --show-toplevel` from the repo root returns `/home/benjamin/.config/nvim`, and
`agent-system/extensions/` contains no `.git` or `.gitmodules` of its own. So for any cwd inside
`agent-system/extensions/<name>/...`, `git -C <cwd> rev-parse --show-toplevel` already resolves to
the correct project root (`/home/benjamin/.config/nvim`), matching the described incident's own
repository layout.

This pattern (shelling out to `git ... rev-parse --show-toplevel`, swallowing any failure and
returning `nil`/falling through) is already established *in this exact module family* —
`state.lua`'s `M.resolve_source_git_head` and `M.resolve_source_content_digest` both use
`git -C <dir> rev-parse --show-toplevel 2>/dev/null` plus a `vim.v.shell_error ~= 0` check as their
own failure path. A new project_dir resolver can reuse the identical idiom rather than inventing
a new one.

For a directory with no enclosing git repository at all, `git rev-parse --show-toplevel` exits
non-zero; the resolver must fall back to the caller-supplied value unchanged in that case. This is
required to preserve `state_spec.lua`'s existing "ordinary project root" test (a plain, non-git
`vim.fn.tempname()` directory, which must keep writing successfully) and to satisfy the
dispatch's open question (b): the dispatch does not state, and nothing in
`.claude/context/guides/loader-reference.md` or `.claude/docs/architecture/extension-system.md`
states, that every deploy target must be a git repository — deploying into a non-git scratch/test
directory is an existing, unrestricted use case that must keep working unconditionally.

### 4. The real-world caller (the picker) always passes an explicit `project_dir` — never nil

`lua/neotex/plugins/ai/claude/commands/picker/init.lua:127` (`exts.wipe({ project_dir =
vim.fn.getcwd() })`) and `:328` (`exts.resync_all({ project_dir = row.project_dir })`) are the
mutating picker call sites. Neither ever omits `project_dir`: the first computes it directly from
`vim.fn.getcwd()`, the second reads it from a multi-project registry row (a legitimate,
deliberately-different-from-cwd root, used by a bulk "resync every discovered project" feature).

This matters structurally: a fix shaped as "only resolve via git-toplevel when `opts.project_dir`
is nil" protects only headless/programmatic callers that omit the option (tests, `:lua` one-liners,
direct require() calls) — it would never fire for the picker's own invocation shape, since the
picker always supplies a concrete value. The cheap source-store-segment refusal check (the same
substring test `state.lua` already uses) must therefore run unconditionally on whatever
`project_dir` value a call is about to act on, regardless of whether that value was explicit or
defaulted — while the git-toplevel *redirection* step is correctly skipped for an explicit value
(trusting a caller like the multi-project registry that may legitimately already know a different,
correct root; redirecting it via git-toplevel would be wrong when that explicit root is itself a
subdirectory a caller intentionally chose, e.g. a repo-in-a-monorepo). Re-running the check
redundantly on an already-resolved, internally-passed `project_dir` (e.g. `reload`'s call into its
own `unload`/`load`) is idempotent and harmless.

### 5. `unload`/`reload`/`resync_all` do not need independent fixes beyond their own entry line

`reload` (init.lua:1389) and `resync_all` (init.lua:1504) each default `project_dir` once, at
their own entry (`opts.project_dir or vim.fn.getcwd()`), then pass that single resolved value
down explicitly to every `manager.load`/`manager.unload` call they make. So fixing each of the
four functions' own one-line default expression is both necessary (each is an independent public
entry point reachable directly, not only through another manager function) and sufficient (no
fifth, nested call site re-defaults from `vim.fn.getcwd()` on its own). `unload`'s own copy of the
problem is independently dangerous per the dispatch's concern (d): `loader_mod.remove_installed_files`
runs against `project_dir`-derived absolute paths (built from the state's own recorded relative
paths) before `unload`'s `state_mod.write` call — a mis-rooted unload would attempt file deletion
against whatever tree a wrong `project_dir` happens to produce, not merely fail to write a ledger.

## Decisions

- Treat the dispatch's open question (a) as settled: resolve via `git rev-parse --show-toplevel`
  from the effective cwd, falling back to the caller-supplied/`vim.fn.getcwd()` value unchanged
  on any git failure (non-zero exit, empty output, or `git` unavailable) — never an unconditional
  refusal, and never a hard requirement that the target be a git repository.
- Treat (b) as settled: a legitimately non-git target directory must keep working exactly as
  today; this is what the fallback branch above guarantees, and it is what `state_spec.lua`'s
  existing "ordinary project root" test already exercises.
- Treat (c) as settled: the guard/resolver belongs at each of the four `init.lua` entry points
  (replacing each one's own `opts.project_dir or vim.fn.getcwd()` line), not solely inside
  `state.lua`. `state.lua`'s existing guard is kept as-is, as a defense-in-depth backstop for any
  path that still reaches it with a bad value (e.g. an explicit `project_dir` a future caller sets
  incorrectly) — it is already committed, already tested, and removing it would only reduce
  coverage for no benefit.
- Treat (d) as settled: `unload` and `resync_all` (and `reload`, which composes both) need the
  same one-line fix at their own entry point; no additional call sites exist beyond the four
  already named in the dispatch description.
- The refusal/redirection logic must run on every `project_dir` value a call is about to act on —
  not conditioned on whether `opts.project_dir` was supplied or defaulted — because the picker,
  the dominant real-world caller, always supplies an explicit value.
- The two unchecked `state_mod.write` return values (`init.lua:1120`, `:1337`) are in scope for
  the fix: a caller must not report success when the ledger write was refused, independent of
  whichever `project_dir` the call ultimately used.

## Recommendations

1. Add one new shared resolver (e.g. `M.resolve_project_dir(explicit)` in `state.lua`, reusing the
   existing `"agent-system/extensions/"` substring check as a library function rather than
   duplicating it) that: (a) if `explicit` is given, runs the source-store refusal check against
   it and returns it unchanged otherwise (no git-toplevel redirection for an explicit value); (b)
   if `explicit` is nil, shells out to `git -C <vim.fn.getcwd()> rev-parse --show-toplevel`
   (mirroring `M.resolve_source_git_head`'s existing idiom), falls back to `vim.fn.getcwd()`
   unchanged on any git failure, then runs the same source-store refusal check against the
   resolved value. Returns `project_dir, nil` or `nil, err`.
2. Replace each of the four `opts.project_dir or vim.fn.getcwd()` lines in `init.lua`
   (`manager.load:610`, `manager.unload:1183`, `manager.reload:1391`, `manager.resync_all:1506`)
   with a call to this resolver, propagating a refusal as `false, err` (or, for `resync_all`,
   recording the single refusal as the whole operation's error) *before* `target_dir` is computed
   and before `helpers.ensure_directory`/any `loader_mod.copy_category`/`remove_installed_files`
   call runs — closing the file-copy-before-refusal gap found in Finding 2.
3. Check the return value of both existing `state_mod.write(...)` calls (`init.lua:1120`,
   `:1337`) and propagate failure as `false, err` from `manager.load`/`manager.unload` instead of
   the current unconditional `return true, nil` — this closes the "reports success despite a
   refused write" gap even for whatever edge case still reaches that chokepoint after fix #2
   lands (e.g. a future caller passing an explicit `project_dir` that itself contains the source-
   store segment, which fix #2 deliberately does not redirect, only refuses).
4. Add `init_spec.lua` under `lua/neotex/plugins/ai/shared/extensions/` (none exists today) with
   at minimum: (a) a load into a temp dir nested under a fabricated `agent-system/extensions/`
   path refuses outright with no files copied (the dispatch's own VERIFICATION requirement,
   asserted against the filesystem, not just a return value); (b) a load from a temp dir that is
   itself a subdirectory of a temp git repo resolves to that repo's root and deploys there, not
   into the subdirectory (exercises the git-toplevel redirection); (c) a load into an ordinary
   non-git temp directory behaves exactly as before (the dispatch's required negative control);
   (d) `unload`/`resync_all` each get at least one analogous case given finding 5's "no
   independent call site, but still an independent public entry point" distinction.
5. Leave `state.lua`'s existing guard and test untouched; leave the two named bash consumers
   (`validate-artifact.sh`, `skill-base.sh`) untouched — both are explicitly out of this task's
   edit target.

## Risks & Mitigations

- **Risk**: shelling out to `git rev-parse --show-toplevel` on every load/unload/reload/resync
  adds a small latency cost. **Mitigation**: negligible relative to the file-copy work the same
  call already performs; `state.lua` already pays an equivalent cost for `source_git_head`
  resolution on every `mark_loaded`.
- **Risk**: redirecting an explicit `project_dir` via git-toplevel could break the picker's
  multi-project `resync_all` feature if a registered project is intentionally a subdirectory of a
  larger git repo (e.g. a monorepo package). **Mitigation**: per Finding 4/Decision, the resolver
  must NOT redirect an explicit value — only validate it against the refusal check — so this risk
  does not arise under the recommended design.
- **Risk**: a future test fixture that happens to place a temp sandbox path under a directory
  literally named `agent-system/extensions/...` (unlikely, but `state_spec.lua`'s own fixture
  already deliberately constructs exactly this shape for its *positive* test) would now also be
  refused when passed as an explicit value through `init.lua`, not only through `state.lua`
  directly. **Mitigation**: this is the intended behavior, and no existing test relies on the
  opposite.

## Appendix

- `git log --oneline -- lua/neotex/plugins/ai/shared/extensions/state.lua` — shows `task 618
  phase 4: refuse a stray extension-state write at its single chokepoint` as the commit that
  introduced the existing guard (`git show -s --format="%H %ad %s" e4e4edb3e` →
  `Thu Nov 26 15:20:41 2026 -0800`).
- `git rev-parse --show-toplevel` run from the repo root, plus `find . -maxdepth 3 -name
  ".gitmodules"` (no result) and `ls agent-system` (plain `extensions/` subdirectory, no `.git`) —
  confirms `agent-system/extensions/` is an ordinary subdirectory of this same repository.
- `grep -n "project_dir" lua/neotex/plugins/ai/shared/extensions/init.lua` — full call-site
  inventory supporting Findings 2 and 5.
- `grep -n "project_dir\s*=" lua/.../picker/init.lua lua/.../picker/display/entries.lua` —
  supporting Finding 4 (the picker's own explicit-`project_dir` call shape).
- The dispatch's own carried figures (68KB ledger size, 691 installed-file entries, the exact
  2026-11-12 01:03 timestamp) are **CARRIED-UNVERIFIED** from the dispatch description: the
  phantom file was already deleted before this research round (per the dispatch's own text), so
  these specific numbers could not be re-derived against the filesystem and are not restated
  above as independently confirmed facts — only the mechanism (file-copy-before-write-refusal)
  was re-derived live against current code.
