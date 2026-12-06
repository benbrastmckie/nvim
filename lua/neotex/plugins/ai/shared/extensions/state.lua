-- neotex.plugins.ai.shared.extensions.state
-- Extension state tracking via extensions.json (parameterized)

local M = {}

--- Default empty state structure
local function default_state()
  return {
    version = "1.0.0",
    extensions = {},
  }
end

--- Read JSON file
--- @param filepath string Path to JSON file
--- @return table|nil data Parsed JSON or nil on error
local function read_json(filepath)
  local file = io.open(filepath, "r")
  if not file then
    return nil
  end

  local content = file:read("*all")
  file:close()

  if not content or content == "" then
    return nil
  end

  local ok, result = pcall(vim.json.decode, content)
  if not ok then
    return nil
  end

  return result
end

--- Write JSON file
--- @param filepath string Path to JSON file
--- @param data table Data to write
--- @return boolean success True if write succeeded
local function write_json(filepath, data)
  local ok, encoded = pcall(vim.json.encode, data)
  if not ok then
    return false
  end

  -- Pretty print the JSON
  local formatted = vim.fn.system('echo ' .. vim.fn.shellescape(encoded) .. ' | jq .', '')
  if vim.v.shell_error ~= 0 then
    -- Fallback to raw JSON if jq not available
    formatted = encoded
  end

  local file = io.open(filepath, "w")
  if not file then
    return false
  end

  file:write(formatted)
  file:close()

  return true
end

--- Get path to the extension selection manifest in a project.
--- Lives at the PROJECT ROOT (not inside base_dir) so it survives a
--- `.claude`/`.opencode` wipe -- this is the single Lua choke point for the
--- manifest's location; all shell readers and deployed copies mirror it.
--- @param project_dir string Project directory path
--- @param config table Extension system configuration
--- @return string path Path to the root-level extension state manifest
local function get_state_path(project_dir, config)
  return project_dir .. "/" .. config.root_state_file
end

--- Read extensions.json from target project
--- @param project_dir string|nil Project directory (defaults to cwd)
--- @param config table Extension system configuration
--- @return table state Extension state (empty if file doesn't exist)
function M.read(project_dir, config)
  project_dir = project_dir or vim.fn.getcwd()
  local state_path = get_state_path(project_dir, config)

  local state = read_json(state_path)
  if not state then
    return default_state()
  end

  -- Ensure extensions table exists
  if not state.extensions then
    state.extensions = {}
  end

  return state
end

--- Check whether a project_dir falls inside an extension's own source tree (any path
--- containing an `agent-system/extensions/` segment). No real project root ever lives inside
--- the source store's `extensions/` tree, so this predicate can only ever reject a genuinely
--- stray write/mutation target, never a legitimate one. Extracted as the single home for this
--- literal so both `M.write`'s own guard and `M.resolve_project_dir`'s entry-point guard share
--- one definition rather than duplicating the security-shaped match string.
--- @param project_dir string Project directory path to check
--- @return boolean nested True if project_dir is nested inside a source-store extensions tree
function M.is_source_store_nested(project_dir)
  return project_dir:find("agent-system/extensions/", 1, true) ~= nil
end

--- Resolve the `project_dir` an `init.lua` entry point (load/unload/reload/resync_all/
--- regenerate/wipe) is about to act against, before any filesystem mutation runs.
---
--- Two independent behaviours:
--- 1. REFUSAL runs on every value, regardless of whether it was explicit or defaulted: if the
---    resulting directory is nested inside a source-store extensions tree
---    (`M.is_source_store_nested`), resolution refuses loudly rather than redirecting or
---    silently proceeding -- a silent fallback write/mutation is exactly what produced the
---    stray `.claude-extensions.json` this guard exists to prevent from recurring. See
---    context/standards/working-tree-residue-disposition.md's Class 4 row.
--- 2. REDIRECTION runs only when `explicit` was omitted (nil or empty): the cwd is resolved to
---    its git toplevel via `git -C <cwd> rev-parse --show-toplevel`, mirroring
---    `M.resolve_source_git_head`'s existing idiom. On any git failure (not a repo, git
---    missing, non-zero exit) the resolution falls back to `vim.fn.getcwd()` unchanged -- a
---    legitimately non-git target directory must keep working. An EXPLICIT value is never
---    redirected, only validated: a caller-supplied project_dir is honoured as-is (e.g. the
---    picker's multi-project resync_all registry rows, which may legitimately be a subdirectory
---    of a larger repo).
--- @param explicit string|nil Caller-supplied project_dir, or nil/empty to resolve from cwd
--- @return string|nil project_dir Resolved directory, or nil on refusal
--- @return string|nil err Error string (only set when the return above is nil)
function M.resolve_project_dir(explicit)
  local project_dir

  if explicit ~= nil and explicit ~= "" then
    project_dir = explicit
  else
    local cwd = vim.fn.getcwd()
    local root_cmd = "git -C " .. vim.fn.shellescape(cwd) .. " rev-parse --show-toplevel 2>/dev/null"
    local root = vim.fn.system(root_cmd)
    if vim.v.shell_error ~= 0 then
      project_dir = cwd
    else
      root = root:gsub("%s+$", "")
      project_dir = root ~= "" and root or cwd
    end
  end

  if M.is_source_store_nested(project_dir) then
    local err = "state.lua M.resolve_project_dir: refused to act against a source-store "
      .. "extension directory (project_dir=" .. project_dir .. "). Pass an explicit, real "
      .. "project_dir instead of relying on the cwd default."
    return nil, err
  end

  return project_dir, nil
end

--- Write extensions.json to target project
---
--- SOURCE-STORE-NESTING GUARD: refuses, loudly, when the resolved `project_dir` falls inside an
--- extension's own source tree (via `M.is_source_store_nested`). No real project root ever
--- lives inside the source store's `extensions/` tree, so this predicate can only ever reject a
--- genuinely stray write, never a legitimate target -- the defect it closes is every one of
--- this module's ~13 call sites defaulting an omitted `project_dir` to `vim.fn.getcwd()`, which
--- silently resolves to a source-store subdirectory whenever the caller's own cwd happens to be
--- set there (an interactive exploration, a test run, or any other command invoked from inside
--- `agent-system/extensions/<name>/`). Refusing loudly here, rather than warning-and-writing, is
--- deliberate: a silent fallback write is exactly what produced the stray
--- `.claude-extensions.json` this guard exists to prevent from recurring. Kept as a
--- defense-in-depth backstop even though `init.lua`'s entry points now also guard via
--- `M.resolve_project_dir` upstream of this write. See
--- context/standards/working-tree-residue-disposition.md's Class 4 row.
--- @param project_dir string|nil Project directory (defaults to cwd)
--- @param state table Extension state to write
--- @param config table Extension system configuration
--- @return boolean success True if write succeeded (false, with an error string as the second
---   return value, when the source-store-nesting guard refuses)
function M.write(project_dir, state, config)
  project_dir = project_dir or vim.fn.getcwd()

  if M.is_source_store_nested(project_dir) then
    local err = "state.lua M.write: refused to write extensions.json into a source-store "
      .. "extension directory (project_dir=" .. project_dir .. "). Pass an explicit, real "
      .. "project_dir instead of relying on the cwd default."
    vim.notify(err, vim.log.levels.ERROR)
    return false, err
  end

  local state_path = get_state_path(project_dir, config)

  -- The manifest now lives at project_dir root, which always exists by the
  -- time this is called; no base_dir mkdir is needed here.
  return write_json(state_path, state)
end

--- Resolve the path-scoped source-store git revision for an extension's source directory.
--- Used to stamp `source_git_head` alongside `source_dir` in `mark_loaded` so a consuming repo
--- can later detect that its deployed tree has drifted from the source store (see
--- `check-deploy-freshness.sh`, the bash read side of this stamp).
---
--- Every failure mode (missing `git` binary, `source_dir` outside any git repository, an
--- unreadable or nonexistent `source_dir`, or a non-zero exit from either git invocation) is
--- swallowed and returns `nil` rather than raising -- loading an extension must never fail
--- because this resolver could not compute a revision.
--- @param source_dir string|nil Absolute path to the extension's source directory
--- @return string|nil head 40-character git revision, or nil if it cannot be resolved
function M.resolve_source_git_head(source_dir)
  if not source_dir or source_dir == "" then
    return nil
  end

  local root_cmd = "git -C " .. vim.fn.shellescape(source_dir) .. " rev-parse --show-toplevel 2>/dev/null"
  local root = vim.fn.system(root_cmd)
  if vim.v.shell_error ~= 0 then
    return nil
  end
  root = root:gsub("%s+$", "")
  if root == "" then
    return nil
  end

  local head_cmd = "git -C " .. vim.fn.shellescape(root) .. " log -1 --format=%H -- "
      .. vim.fn.shellescape(source_dir) .. " 2>/dev/null"
  local head = vim.fn.system(head_cmd)
  if vim.v.shell_error ~= 0 then
    return nil
  end
  head = head:gsub("%s+$", "")
  if head == "" then
    return nil
  end

  return head
end

--- Resolve the write-side git-tracked content digest for an extension's source directory, by
--- shelling out to the single bash home of the algorithm (`deploy_content_digest` in
--- `deploy-freshness-lib.sh`) rather than reimplementing it in Lua -- see that function's own
--- header comment for why the algorithm must have exactly one home. Resolution order is
--- deliberately SOURCE-STORE-FIRST, the inverse of the bash read side's own deployed-tree-first
--- order: this write side is stamping on behalf of content about to be deployed, so it must use
--- the version being deployed, not the older one currently installed. Candidates, in order:
---   1. <source_dir>/../core/scripts/lib/deploy-freshness-lib.sh -- the sibling-extension
---      layout; also resolves correctly when source_dir IS core itself.
---   2. <repo_toplevel>/.claude/scripts/lib/deploy-freshness-lib.sh -- the deployed fallback.
--- Every failure mode (neither candidate readable, `git` missing, source_dir outside any git
--- repository, or the sourced call yielding an empty value) is swallowed and returns `nil`,
--- matching `M.resolve_source_git_head`'s own never-raise contract.
--- @param source_dir string|nil Absolute path to the extension's source directory
--- @return string|nil digest `v1:`-prefixed digest, or nil if it cannot be resolved
function M.resolve_source_content_digest(source_dir)
  if not source_dir or source_dir == "" then
    return nil
  end

  local root_cmd = "git -C " .. vim.fn.shellescape(source_dir) .. " rev-parse --show-toplevel 2>/dev/null"
  local root = vim.fn.system(root_cmd)
  if vim.v.shell_error ~= 0 then
    return nil
  end
  root = root:gsub("%s+$", "")
  if root == "" then
    return nil
  end

  local candidates = {
    source_dir .. "/../core/scripts/lib/deploy-freshness-lib.sh",
    root .. "/.claude/scripts/lib/deploy-freshness-lib.sh",
  }

  local lib_path = nil
  for _, candidate in ipairs(candidates) do
    if vim.fn.filereadable(candidate) == 1 then
      lib_path = candidate
      break
    end
  end
  if not lib_path then
    return nil
  end

  local digest_cmd = ". " .. vim.fn.shellescape(lib_path) .. " && deploy_content_digest "
      .. vim.fn.shellescape(source_dir) .. " 2>/dev/null"
  local digest = vim.fn.system(digest_cmd)
  if vim.v.shell_error ~= 0 then
    return nil
  end
  digest = digest:gsub("%s+$", "")
  if digest == "" then
    return nil
  end

  return digest
end

--- Mark an extension as loaded in state
--- @param state table Current state
--- @param extension_name string Extension name
--- @param manifest table Extension manifest
--- @param installed_files table Array of installed file paths
--- @param installed_dirs table Array of created directories
--- @param merged_sections table|nil Map of merge operations performed
--- @param data_skeleton_files table|nil Array of data skeleton file paths (for safe unload)
--- @return table state Updated state
function M.mark_loaded(state, extension_name, manifest, installed_files, installed_dirs, merged_sections, data_skeleton_files)
  state.extensions[extension_name] = {
    version = manifest.version,
    loaded_at = os.date("!%Y-%m-%dT%H:%M:%SZ"),
    source_dir = manifest._source_dir,
    source_git_head = M.resolve_source_git_head(manifest._source_dir),
    source_content_digest = M.resolve_source_content_digest(manifest._source_dir),
    installed_files = installed_files or {},
    installed_dirs = installed_dirs or {},
    merged_sections = merged_sections or {},
    data_skeleton_files = data_skeleton_files or {},
    status = "active",
  }
  -- Lua's vim.json.encode omits a table key whose value is `nil` (unset/absent, not the
  -- vim.NIL sentinel), so a resolver miss above already yields the "omit the field entirely"
  -- behavior the write contract requires -- no separate strip step needed here.
  return state
end

--- Mark an extension as unloaded in state
--- @param state table Current state
--- @param extension_name string Extension name
--- @return table state Updated state
function M.mark_unloaded(state, extension_name)
  if state.extensions[extension_name] then
    state.extensions[extension_name] = nil
  end
  return state
end

--- Check if an extension is loaded
--- @param state table Current state
--- @param extension_name string Extension name
--- @return boolean loaded True if extension is loaded
function M.is_loaded(state, extension_name)
  return state.extensions[extension_name] ~= nil
      and state.extensions[extension_name].status == "active"
end

--- Get loaded extension info
--- @param state table Current state
--- @param extension_name string Extension name
--- @return table|nil info Extension info or nil if not loaded
function M.get_extension_info(state, extension_name)
  return state.extensions[extension_name]
end

--- Get installed files for an extension
--- @param state table Current state
--- @param extension_name string Extension name
--- @return table files Array of installed file paths
function M.get_installed_files(state, extension_name)
  local ext_info = state.extensions[extension_name]
  if not ext_info then
    return {}
  end
  return ext_info.installed_files or {}
end

--- Get installed directories for an extension
--- @param state table Current state
--- @param extension_name string Extension name
--- @return table dirs Array of installed directory paths
function M.get_installed_dirs(state, extension_name)
  local ext_info = state.extensions[extension_name]
  if not ext_info then
    return {}
  end
  return ext_info.installed_dirs or {}
end

--- Get merged sections for an extension
--- @param state table Current state
--- @param extension_name string Extension name
--- @return table sections Map of merged sections
function M.get_merged_sections(state, extension_name)
  local ext_info = state.extensions[extension_name]
  if not ext_info then
    return {}
  end
  return ext_info.merged_sections or {}
end

--- Get data skeleton files for an extension
--- @param state table Current state
--- @param extension_name string Extension name
--- @return table files Array of data skeleton file paths
function M.get_data_skeleton_files(state, extension_name)
  local ext_info = state.extensions[extension_name]
  if not ext_info then
    return {}
  end
  return ext_info.data_skeleton_files or {}
end

--- Check if extension needs update (version comparison)
--- @param state table Current state
--- @param extension_name string Extension name
--- @param current_version string Current manifest version
--- @return boolean needs_update True if extension needs update
function M.needs_update(state, extension_name, current_version)
  local ext_info = state.extensions[extension_name]
  if not ext_info then
    return false
  end
  return ext_info.version ~= current_version
end

--- List all loaded extensions
--- @param state table Current state
--- @return table extensions Array of extension names
function M.list_loaded(state)
  local extensions = {}
  for name, info in pairs(state.extensions) do
    if info.status == "active" then
      table.insert(extensions, name)
    end
  end
  table.sort(extensions)
  return extensions
end

return M
