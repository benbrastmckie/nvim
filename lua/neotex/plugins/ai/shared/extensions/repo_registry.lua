-- neotex.plugins.ai.shared.extensions.repo_registry
-- Cross-repo registry of which repositories `<leader>al` has loaded extensions into, and which
-- extensions each repo has loaded. Consumed by the `Global Update` picker entry so it can reload
-- every registered repo's own loaded-extension set without the operator having to visit each
-- repo individually.
--
-- INVESTIGATION NOTE (recorded before writing code, per this phase's task list): no
-- repo-registration mechanism exists anywhere in lua/neotex/plugins/ai/ prior to this module --
-- re-confirmed by grep at implementation time (`grep -rni "global update\|repo registration\|
-- register.*repo\|registered_repos" lua/neotex/plugins/ai/`), matching the research report's own
-- finding. This is a new module, not an extension of an interim one.
--
-- STORAGE LOCATION (decided and documented here): a single global JSON file under the
-- established `stdpath("data") .. "/neotex-ai"` shared-data convention (see
-- `lua/neotex/plugins/ai/shared/picker/ai-tool-picker.lua`'s `data_dir`), NOT a per-project file
-- -- the registry's whole purpose is to span projects, so it must live somewhere every project
-- can reach regardless of which repo nvim is currently running in.
--
-- SCHEMA: { repos = { [absolute_project_dir] = { extensions = {name1, name2, ...},
--   last_seen = "<ISO8601>" }, ... } }. `extensions` is kept as a sorted array (not a set) so the
-- on-disk file is diff-friendly and deterministic across repeated writes.
--
-- HOST-REPO EXCLUSION (decided and documented here): the host repo -- i.e. this very
-- `~/.config/nvim` tree, identified via `vim.fn.stdpath("config")` -- is deliberately NEVER
-- registered. Loading an extension into the host repo is the normal "local development on the
-- agent system itself" case, not a "deploy to another project" case, and registering it would
-- make `Global Update` (run FROM this same repo) recurse into itself -- resyncing the repo it is
-- already running in a second time, redundantly, as part of its own cross-repo loop. Any other
-- repo, including ones nested under the host repo's own working tree, is registered normally.
--
-- ONE-OFF CLEANUP (decided and documented here, run once by an operator against live runtime
-- state): the registry accumulated ~26K stale test-fixture rows before the TEST-FIXTURE
-- REFUSAL predicate (below) existed, because `M.prune_unreachable()` previously had no
-- enumeration-path trigger. `prune_unreachable()` keys purely on `isdirectory()`, never on
-- `M.is_test_fixture` -- which is exactly why it clears every historical fixture row (none of
-- those directories ever existed) without the predicate needing to run retroactively. The
-- one-shot invocation, run from this host repo against the operator's live
-- `stdpath("data")`-rooted file (never a committed artifact):
--   nvim --headless -c 'lua print(#require("neotex.plugins.ai.shared.extensions.repo_registry").prune_unreachable())' -c 'qa!'
-- Run 2026-11-30: printed 26339 (pre-run: 26353 total rows, 26338 `/tmp`-anchored, 15
-- real-repo rows of which 1 -- a genuinely-deleted real repo -- was also non-existent; 26338 +
-- 1 = 26339, matching the printed count exactly). Post-run: 14 rows remain, zero `/tmp`-
-- anchored, every remaining row's directory exists; the genuinely-deleted real-repo row was
-- also removed, confirming the prune reaches dead real repos and not only fixtures. This
-- invocation is run by an operator once, never scripted into an automatic startup path, and
-- never touches a version-controlled file.
--
-- TWO-CONSUMER HEADER (decided and documented here): this module serves two deliberately
-- different populations, never reconciled with each other. `M.list()` above answers "where has
-- an extension ever been loaded" for `Global Update`'s own population -- accumulated from past
-- `<leader>al` and `deploy-headless.sh` events, read from the stored JSON file at
-- `registry_file`. `M.list_tracked_repos()` below answers a different question for a dashboard
-- consumer -- "which task-tracked Claude-Code repositories exist under the declared roots right
-- now" -- derived from the filesystem at call time, with no stored state of its own.
-- `M.list_tracked_repos()` never reads or writes `registry_file`, and never calls `M.read`,
-- `M.upsert`, or `M.is_host_repo`, so no write to the stored file -- including the historical
-- test-fixture rows the TEST-FIXTURE REFUSAL predicate above exists to keep out of `M.list()`
-- -- can affect what `M.list_tracked_repos()` returns.

local M = {}

local data_dir = vim.fn.stdpath("data") .. "/neotex-ai"
local registry_file = data_dir .. "/extension-repo-registry.json"

--- Resolve the host repo's canonical directory (no trailing slash). Exposed as a local rather
--- than computed inline so `M.is_host_repo` and tests can agree on exactly one definition.
--- @return string host_dir
local function host_dir()
  return vim.fn.resolve(vim.fn.stdpath("config"))
end

--- Whether `project_dir` IS the host repo (see HOST-REPO EXCLUSION above).
--- @param project_dir string Absolute project directory
--- @return boolean
function M.is_host_repo(project_dir)
  if not project_dir or project_dir == "" then
    return false
  end
  return vim.fn.resolve(project_dir) == host_dir()
end

--- Split a resolved absolute path into its `/`-delimited segments (no empty leading/trailing
--- entries). Factored out so `M.is_test_fixture` can test each segment independently rather
--- than pattern-matching the whole path, which is what keeps the patterns below anchored on an
--- exact segment rather than an easily-false-positive substring.
--- @param path string
--- @return table segments Array of non-empty path segments
local function path_segments(path)
  local segments = {}
  for seg in path:gmatch("[^/]+") do
    table.insert(segments, seg)
  end
  return segments
end

--- TEST-FIXTURE REFUSAL (decided and documented here, measured at implementation time against
--- a 26,353-row live registry): a bare `/tmp` prefix test was considered and REJECTED -- it
--- would reject a legitimate project a user genuinely keeps under `/tmp`, and it would miss a
--- fixture rooted elsewhere via a redirected `TMPDIR`. Instead each pattern below keys on a
--- generator's own path-segment marker, which survives a `TMPDIR` redirect because the marker
--- segment travels with it. Three patterns, measured to partition all 26,338 `/tmp`-anchored
--- rows in the live registry with zero unclassified and zero matches among the 15 real-repo
--- rows (zero false positives):
---   (a) `mktemp -d`'s default template (`tmp.XXXXXXXXXX`, 14 chars: literal `tmp.` plus
---       exactly 10 alphanumerics) -- accounts for 26,315 rows. The exact-length check is what
---       keeps an 11-plus-character suffix (a real project named e.g. `tmp.my-notes-app`) from
---       matching the 10-character mktemp template.
---   (b) an agent session scratchpad tree, any segment matching `claude-<digits>` (e.g.
---       `claude-1000`) -- accounts for 15 rows.
---   (c) Neovim's own per-user temp directory, any segment matching `nvim.<anything>` (e.g.
---       `nvim.benjamin`) -- accounts for 8 rows.
--- @param project_dir string|nil Absolute project directory
--- @return boolean
function M.is_test_fixture(project_dir)
  if not project_dir or project_dir == "" then
    return false
  end
  local resolved = vim.fn.resolve(project_dir)
  for _, seg in ipairs(path_segments(resolved)) do
    if seg:match("^tmp%.%w+$") and #seg == 14 then
      return true
    end
    if seg:match("^claude%-%d+$") then
      return true
    end
    if seg:match("^nvim%..+$") then
      return true
    end
  end
  return false
end

--- Read the registry from disk. Never raises: a missing, unreadable, or corrupt file yields the
--- empty structure rather than an error, since the registry is best-effort bookkeeping, never a
--- load-blocking dependency.
--- @return table registry { repos = { [project_dir] = { extensions = {...}, last_seen = ... } } }
function M.read()
  local empty = { repos = {} }
  if vim.fn.filereadable(registry_file) ~= 1 then
    return empty
  end
  local ok_read, lines = pcall(vim.fn.readfile, registry_file)
  if not ok_read or not lines or #lines == 0 then
    return empty
  end
  local ok_decode, decoded = pcall(vim.json.decode, table.concat(lines, "\n"))
  if not ok_decode or type(decoded) ~= "table" or type(decoded.repos) ~= "table" then
    return empty
  end
  return decoded
end

--- Write the registry to disk atomically (temp file + rename, mirroring
--- `merge.lua`'s `generate_opencode_json` atomic-write pattern). Never raises.
--- @param registry table Registry table to persist
--- @return boolean success
--- @return string|nil error Error message on failure, nil on success
local function write(registry)
  local ok_mkdir = pcall(vim.fn.mkdir, data_dir, "p")
  if not ok_mkdir then
    return false, "repo_registry: failed to create data directory " .. data_dir
  end

  local ok_encode, encoded = pcall(vim.json.encode, registry)
  if not ok_encode then
    return false, "repo_registry: failed to encode registry JSON"
  end

  local temp_path = registry_file .. ".tmp." .. tostring(os.time())
  local ok_write = pcall(vim.fn.writefile, { encoded }, temp_path)
  if not ok_write then
    return false, "repo_registry: failed to write temporary file"
  end

  local rename_ok = os.rename(temp_path, registry_file)
  if not rename_ok then
    -- Fallback: direct write (mirrors generate_opencode_json's own fallback).
    local ok_direct = pcall(vim.fn.writefile, { encoded }, registry_file)
    if not ok_direct then
      return false, "repo_registry: failed to write registry file"
    end
  end

  return true, nil
end

--- Register (or update) one repo's loaded-extension set after an extension successfully loads.
--- Non-fatal by design: callers (manager.load) must never fail a load because a registry write
--- failed -- see the hook site's own comment for how this contract is honored.
--- @param project_dir string Absolute project directory that just had an extension loaded into it
--- @param extension_name string Name of the extension that was loaded
--- @return boolean success True if the registry was updated and persisted
--- @return string|nil error Error message on failure (structured, never raised)
function M.upsert(project_dir, extension_name)
  vim.validate({
    project_dir = { project_dir, "string" },
    extension_name = { extension_name, "string" },
  })

  if M.is_host_repo(project_dir) then
    -- Deliberately not registered -- see HOST-REPO EXCLUSION above.
    return true, nil
  end

  if M.is_test_fixture(project_dir) then
    -- Deliberately not registered -- see TEST-FIXTURE REFUSAL above. Same early-return shape
    -- as the host-repo exclusion: a refusal must be indistinguishable from success at the
    -- call site, so the pcall-wrapped hook at shared/extensions/init.lua never sees a load
    -- fail because of this check.
    return true, nil
  end

  local registry = M.read()
  local resolved = vim.fn.resolve(project_dir)
  local entry = registry.repos[resolved] or { extensions = {} }

  local already_present = false
  for _, name in ipairs(entry.extensions) do
    if name == extension_name then
      already_present = true
      break
    end
  end
  if not already_present then
    table.insert(entry.extensions, extension_name)
    table.sort(entry.extensions)
  end
  entry.last_seen = os.date("!%Y-%m-%dT%H:%M:%SZ")

  registry.repos[resolved] = entry

  local ok, err = write(registry)
  if not ok then
    vim.schedule(function()
      vim.notify(
        "Warning: extension repo registry write failed (non-fatal, load still succeeded): "
          .. tostring(err),
        vim.log.levels.WARN
      )
    end)
  end
  return ok, err
end

-- SESSION-GATED PRUNE TRIGGER (decided and documented here): `M.list()` -- not `M.read()` -- is
-- where dead rows get pruned, and only once per Neovim session. `M.read()` is the hot path
-- (every `M.upsert`, i.e. every extension load) and must stay pure: no stat sweep, no
-- conditional write. `M.list()` is the cold enumeration path with exactly one caller
-- (`picker/init.lua`'s `Global Update` action) and is the path any future enumeration consumer
-- must use anyway, so pruning there means enumeration is never served stale rows without
-- touching the hot path's cost. The module-local boolean below is the whole gate -- no
-- persisted timestamp file, no schema change.
local pruned_this_session = false

--- Run `M.prune_unreachable()` at most once per Neovim session (see SESSION-GATED PRUNE
--- TRIGGER above). Every call after the first returns an empty list without reading or
--- stat-ing anything.
--- @return table removed Array of project_dir strings pruned by THIS call (empty after the
---   first call of the session)
local function prune_once_per_session()
  if pruned_this_session then
    return {}
  end
  pruned_this_session = true
  return M.prune_unreachable()
end

--- List every registered repo, pruning unreachable rows at most once per session first (see
--- SESSION-GATED PRUNE TRIGGER above) so assembled rows never include a just-pruned directory.
--- @return table rows Array of { project_dir = string, extensions = {name, ...},
---   last_seen = string }
--- @return table pruned Array of project_dir strings pruned by THIS call (empty after the
---   first call of the session)
function M.list()
  local pruned = prune_once_per_session()

  local registry = M.read()
  local rows = {}
  local dirs = {}
  for project_dir, _ in pairs(registry.repos) do
    table.insert(dirs, project_dir)
  end
  table.sort(dirs)
  for _, project_dir in ipairs(dirs) do
    local entry = registry.repos[project_dir]
    table.insert(rows, {
      project_dir = project_dir,
      extensions = entry.extensions or {},
      last_seen = entry.last_seen,
    })
  end
  return rows, pruned
end

--- Remove every registered row whose directory no longer exists on disk. Reachable rows are
--- left untouched.
--- @return table removed Array of project_dir strings that were pruned
function M.prune_unreachable()
  local registry = M.read()
  local removed = {}
  for project_dir, _ in pairs(registry.repos) do
    if vim.fn.isdirectory(project_dir) ~= 1 then
      table.insert(removed, project_dir)
    end
  end
  if #removed > 0 then
    for _, project_dir in ipairs(removed) do
      registry.repos[project_dir] = nil
    end
    table.sort(removed)
    write(registry)
  end
  return removed
end

-- DASHBOARD READ PATH (see TWO-CONSUMER HEADER above): `TRACKED_ROOT_MAX_DEPTH` through
-- `M.list_tracked_repos` below derive membership from the filesystem at call time, never from
-- `registry_file`, and are additive -- no function above this point is modified by any of it.

--- Depth bound for `M.list_tracked_repos`'s walk, matching `find -maxdepth 4` semantics: a
--- member is `<root>/specs/state.json`, `<root>/*/specs/state.json`, or
--- `<root>/*/*/specs/state.json` -- zero, one, or two intermediate directories between a
--- declared root and `specs/state.json`. A repository nested deeper than this is absent by
--- design, not by accident.
local TRACKED_ROOT_MAX_DEPTH = 4

--- Default roots for `M.list_tracked_repos`, computed at CALL time (never cached at module
--- load, unlike `data_dir`/`registry_file` above) so a test that redirects the environment
--- before calling is picked up on a fresh call rather than a stale module-load-time value.
--- @return table roots Array of resolved absolute root directories
local function default_tracked_roots()
  return {
    vim.fn.resolve(vim.fn.stdpath("config")),
    vim.fn.resolve(vim.fn.expand("~/Projects")),
  }
end

--- Whether `path` is a task-tracked Claude-Code repository: true iff `path .. "/specs/
--- state.json"` is readable. `.claude-extensions.json` presence was considered as an
--- alternative discriminator and REJECTED -- `Literature` and `protocol` are genuine
--- task-tracked repositories that carry no `.claude-extensions.json` at all, so that file's
--- presence is not implied by, and must not stand in for, task-tracking.
--- @param path string|nil Absolute candidate directory
--- @return boolean
function M.is_tracked_repo(path)
  if not path or path == "" then
    return false
  end
  return vim.fn.filereadable(path .. "/specs/state.json") == 1
end

--- Whether `path` sits under an OpenCode tree reached while walking `root`: true iff any
--- `/`-delimited segment of `path` BELOW `root` matches the `^%.opencode` PREFIX (deliberate,
--- not an exact `.opencode` segment match -- see plan Decisions). Covers both measured shapes:
--- a nested `<repo>/.opencode/specs/state.json` tree, and a root-level
--- `.opencode_OLD/specs/state.json` tree that has no exact `.opencode` segment at all.
--- @param path string|nil Absolute candidate directory (must be `root` or nested under it)
--- @param root string|nil Absolute root directory `path` was found under
--- @return boolean
function M.is_opencode_tree(path, root)
  if not path or path == "" or not root or root == "" then
    return false
  end
  local resolved_path = vim.fn.resolve(path)
  local resolved_root = vim.fn.resolve(root)
  local relative = resolved_path:sub(#resolved_root + 1)
  for _, seg in ipairs(path_segments(relative)) do
    if seg:match("^%.opencode") then
      return true
    end
  end
  return false
end

--- Every directory entry directly under `dir`, as absolute paths, using `vim.fn.readdir` --
--- unlike `vim.fn.glob`'s default `*` expansion, `readdir` returns dotted entries, which is
--- what makes the OpenCode exclusion above an explicit, pinnable predicate instead of an
--- accident of `glob`'s dotfile-skipping behavior (see plan Decisions). Never raises: a
--- non-directory or unreadable `dir` yields an empty array.
--- @param dir string Absolute directory
--- @return table entries Array of absolute child directory paths
local function subdirs(dir)
  if vim.fn.isdirectory(dir) ~= 1 then
    return {}
  end
  local ok, names = pcall(vim.fn.readdir, dir)
  if not ok or not names then
    return {}
  end
  local entries = {}
  for _, name in ipairs(names) do
    local child = dir .. "/" .. name
    if vim.fn.isdirectory(child) == 1 then
      table.insert(entries, child)
    end
  end
  return entries
end

--- Enumerate every task-tracked Claude-Code repository under the declared roots, derived from
--- the filesystem at call time (see TWO-CONSUMER HEADER above and the DASHBOARD READ PATH
--- section). Walks each root breadth-first up to `opts.max_depth` (default
--- `TRACKED_ROOT_MAX_DEPTH`): the root itself, then each directory one level down, then each
--- directory two levels down for the default depth, admitting a candidate only when
--- `M.is_tracked_repo` holds and `M.is_opencode_tree` does not. There is no liveness cache and
--- no staleness window -- a repository created or deleted since the last call is reflected on
--- the very next one, because every call re-walks the filesystem rather than consulting any
--- stored list. Deduplicates by `vim.fn.resolve`d path, so a symlink or a root nested under
--- another root yields one row. Never reads or writes `registry_file`, and never calls
--- `M.read`, `M.upsert`, or `M.is_host_repo` as a filter -- the host repo is a legitimate
--- dashboard member here, unlike in `M.list()` (see HOST-REPO EXCLUSION above, which exists
--- only to stop `Global Update` recursing into itself).
--- @param opts table|nil { roots: table|nil Array of absolute root directories (default
---   `default_tracked_roots()`), max_depth: number|nil (default `TRACKED_ROOT_MAX_DEPTH`) }
--- @return table rows `project_dir`-sorted array of { project_dir = <resolved absolute path> }
function M.list_tracked_repos(opts)
  opts = opts or {}
  local roots = opts.roots or default_tracked_roots()
  local max_depth = opts.max_depth or TRACKED_ROOT_MAX_DEPTH
  -- `max_depth` is in `find -maxdepth` units (see TRACKED_ROOT_MAX_DEPTH above): a
  -- `specs/state.json` at the root itself is depth 2, so the walk's own intermediate-directory
  -- level count is `max_depth - 2`.
  local max_level = max_depth - 2

  local seen = {}
  local rows = {}

  for _, root in ipairs(roots) do
    local resolved_root = vim.fn.resolve(root)
    local level_dirs = { resolved_root }
    local level = 0
    while true do
      for _, candidate in ipairs(level_dirs) do
        if M.is_tracked_repo(candidate) and not M.is_opencode_tree(candidate, resolved_root) then
          local resolved_candidate = vim.fn.resolve(candidate)
          if not seen[resolved_candidate] then
            seen[resolved_candidate] = true
            table.insert(rows, { project_dir = resolved_candidate })
          end
        end
      end
      if level >= max_level then
        break
      end
      local next_level_dirs = {}
      for _, candidate in ipairs(level_dirs) do
        for _, child in ipairs(subdirs(candidate)) do
          table.insert(next_level_dirs, child)
        end
      end
      level_dirs = next_level_dirs
      level = level + 1
    end
  end

  table.sort(rows, function(a, b)
    return a.project_dir < b.project_dir
  end)
  return rows
end

return M
