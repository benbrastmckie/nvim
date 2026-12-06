-- neotex.plugins.ai.shared.extensions
-- Shared extension management public API (parameterized)

local M = {}

-- Dependencies
local manifest_mod = require("neotex.plugins.ai.shared.extensions.manifest")
local state_mod = require("neotex.plugins.ai.shared.extensions.state")
local loader_mod = require("neotex.plugins.ai.shared.extensions.loader")
local merge_mod = require("neotex.plugins.ai.shared.extensions.merge")
local verify_mod = require("neotex.plugins.ai.shared.extensions.verify")
local repo_registry = require("neotex.plugins.ai.shared.extensions.repo_registry")
local settings_backup = require("neotex.plugins.ai.shared.extensions.settings_backup")
local helpers = require("neotex.plugins.ai.claude.commands.picker.utils.helpers")

--- Convert absolute path to relative (from project_dir)
--- @param abs_path string Absolute file path
--- @param project_dir string Project directory
--- @return string rel_path Relative path
local function to_relative_path(abs_path, project_dir)
  if abs_path:sub(1, #project_dir) == project_dir then
    local rel = abs_path:sub(#project_dir + 2)  -- +2 to skip trailing /
    return rel
  end
  return abs_path
end

--- Convert array of absolute paths to relative paths
--- @param abs_paths table Array of absolute paths
--- @param project_dir string Project directory
--- @return table rel_paths Array of relative paths
local function paths_to_relative(abs_paths, project_dir)
  local rel_paths = {}
  for _, abs_path in ipairs(abs_paths) do
    table.insert(rel_paths, to_relative_path(abs_path, project_dir))
  end
  return rel_paths
end

--- Read file contents as string
--- @param filepath string Path to file
--- @return string|nil content File contents or nil
local function read_file_string(filepath)
  local file = io.open(filepath, "r")
  if not file then
    return nil
  end
  local content = file:read("*all")
  file:close()
  return content
end

--- Read JSON file
--- @param filepath string Path to JSON file
--- @return table|nil data Parsed JSON or nil
local function read_json(filepath)
  local content = read_file_string(filepath)
  if not content then
    return nil
  end
  local ok, result = pcall(vim.json.decode, content)
  if not ok then
    return nil
  end
  return result
end

--- Union every hook registration in `settings` (a settings.json-shaped table) into
--- `valid_set`, keyed via `merge_mod.hook_valid_set_key(event, matcher, identity)`. A hook
--- whose command is not identity-eligible (`merge_mod.hook_identity` returns nil) is skipped --
--- it has no business being a valid_set member, since the sweep's own carve-out already lets
--- it survive unconditionally regardless of valid_set membership.
--- @param valid_set table Set table, modified in place
--- @param settings table Settings-shaped table (reads `settings.hooks`, if present)
local function union_hook_registrations_into_valid_set(valid_set, settings)
  if not settings or type(settings.hooks) ~= "table" then
    return
  end
  for event, event_array in pairs(settings.hooks) do
    if type(event_array) == "table" and vim.isarray(event_array) then
      for _, block in ipairs(event_array) do
        if type(block) == "table" and type(block.hooks) == "table" then
          for _, hook in ipairs(block.hooks) do
            local identity = merge_mod.hook_identity(hook)
            if identity then
              valid_set[merge_mod.hook_valid_set_key(event, block.matcher, identity)] = true
            end
          end
        end
      end
    end
  end
end

--- Build the orphan sweep's valid_set for ONE settings merge target (`target`, e.g.
--- ".claude/settings.json" or ".claude/settings.local.json"), unioning every OTHER currently
--- loaded extension's declared settings fragment whose OWN merge target is this SAME file,
--- plus any loaded extension's root-files/<basename-of-target> hooks (the install-once seed
--- content, which is just as authoritative as a resync-reachable fragment for "did the source
--- declare this"). `extension_name` (the extension currently being loaded/resynced) is always
--- excluded, mirroring the index-entry sweep's "valid set excluding self, re-added by the very
--- next line" pattern -- this is what lets the sweep also collapse a cross-matcher/cross-event
--- drift in the CURRENTLY LOADING extension's own past registration, not only another
--- extension's.
---
--- FAIL-SAFE: returns `nil, false` (skip the sweep entirely for this load) when ANY loaded
--- extension's manifest is unreadable or its declared settings-fragment/root-files JSON fails
--- to parse. An INCOMPLETE valid set must never be swept against -- that would silently treat
--- a legitimate, currently-undeclared-only-because-unreadable registration as an orphan.
--- @param target string The settings merge target path (manifest's `merge_targets.settings.target`)
--- @param extension_name string The extension currently being loaded -- excluded from the union
--- @param loaded_names table Array of currently-loaded extension names
--- @param config table Extension system configuration
--- @return table|nil valid_set, boolean ok
local function build_hook_valid_set(target, extension_name, loaded_names, config)
  local valid_set = {}
  local target_basename = target:match("([^/]+)$")

  for _, ext_name in ipairs(loaded_names) do
    if ext_name ~= extension_name then
      local ext = manifest_mod.get_extension(ext_name, config)
      if not ext or not ext.manifest then
        return nil, false
      end
      local manifest = ext.manifest

      if
        manifest.merge_targets
        and manifest.merge_targets.settings
        and manifest.merge_targets.settings.target == target
      then
        local source_path = ext.path .. "/" .. manifest.merge_targets.settings.source
        local fragment = read_json(source_path)
        if not fragment then
          return nil, false
        end
        union_hook_registrations_into_valid_set(valid_set, fragment)
      end

      if manifest.provides and manifest.provides.root_files then
        for _, rf in ipairs(manifest.provides.root_files) do
          if rf == target_basename then
            local root_path = ext.path .. "/root-files/" .. rf
            if vim.fn.filereadable(root_path) == 1 then
              local root_settings = read_json(root_path)
              if not root_settings then
                return nil, false
              end
              union_hook_registrations_into_valid_set(valid_set, root_settings)
            end
          end
        end
      end
    end
  end

  return valid_set, true
end

--- Build the array of decoded settings fragments belonging to every OTHER currently loaded
--- extension that declares the SAME settings merge target as `target` -- the data
--- `M.unmerge_settings`'s `opts.retained_fragments` guard (merge.lua) needs so that unloading
--- one extension never strips an array item (e.g. a `permissions.allow` grant) a sibling
--- extension's own fragment still declares.
---
--- FAIL-SAFE, INVERTED from `build_hook_valid_set` above: that function returns `nil, false`
--- (skip the orphan sweep entirely) on an unreadable manifest/fragment, because an INCOMPLETE
--- valid set there would wrongly treat a legitimate registration as an orphan. Here the failure
--- direction is the opposite: an INCOMPLETE retained set would UNDER-protect a sibling's grant,
--- so an unreadable manifest or unparseable fragment makes this function return
--- `skip_removal = true` instead of a partial list -- the caller must then suppress ALL
--- array-item removal for this unload (via `opts.skip_array_removal`) rather than remove
--- against an uncertain retained set.
--- @param target string The settings merge target path (manifest's `merge_targets.settings.target`)
--- @param extension_name string The extension currently being unloaded -- excluded from the union
--- @param loaded_names table Array of currently-loaded extension names
--- @param config table Extension system configuration
--- @return table retained_fragments, boolean skip_removal
local function build_retained_fragments(target, extension_name, loaded_names, config)
  local retained_fragments = {}

  for _, ext_name in ipairs(loaded_names) do
    if ext_name ~= extension_name then
      local ext = manifest_mod.get_extension(ext_name, config)
      if not ext or not ext.manifest then
        return {}, true
      end
      local manifest = ext.manifest

      if
        manifest.merge_targets
        and manifest.merge_targets.settings
        and manifest.merge_targets.settings.target == target
      then
        local source_path = ext.path .. "/" .. manifest.merge_targets.settings.source
        local fragment = read_json(source_path)
        if not fragment then
          return {}, true
        end
        table.insert(retained_fragments, fragment)
      end
    end
  end

  return retained_fragments, false
end

--- Build the valid set and watched-prefix set for `merge_mod.remove_orphaned_mcp_permission_grants`
--- -- the MCP-tool-grant orphan sweep's orchestration-layer counterpart, modeled structurally on
--- `build_hook_valid_set` above (same loop shape, same fail-safe direction: an unreadable
--- sibling manifest/fragment makes the valid set INCOMPLETE, which would wrongly treat a
--- legitimate grant as an orphan, so this returns `ok = false` and the caller must skip the
--- sweep entirely rather than act on uncertain data).
---
--- WHY THIS SWEEP EXISTS ALONGSIDE THE TRACKED-record RETRACTION the forced-reload branch below
--- also performs (not instead of it): a tracked `merged_sections` record is OVERWRITTEN
--- wholesale by every load/reload (`state_mod.mark_loaded`), so once an extension's fragment has
--- been narrowed and THEN force-reloaded even once under the pre-this-fix engine (additive-only,
--- no retraction call), the wide historical tracked record is gone for good -- confirmed against
--- this very repository's own git history, where a routine redeploy already reset the sapience
--- tracked record to the narrow 7-item set while the deployed grant list stayed at 11. The
--- tracked-record retraction alone cannot recover from that already-happened case: there is
--- nothing left on disk recording that the four removed grants were ever this extension's own.
--- This sweep instead reasons from what the CURRENTLY LOADED extensions' CURRENT fragments
--- declare, never from historical tracked state, so it converges correctly regardless of how
--- many additive-only reloads already ran before this fix existed.
--- @param target string The settings merge target path
--- @param extension_name string The extension currently loading -- EXCLUDED from the loop,
---   since its own current fragment's grants are re-added immediately after the sweep by the
---   ordinary merge that follows (mirrors `build_hook_valid_set`'s exclusion)
--- @param loaded_names table Every currently loaded extension's name
--- @param current_fragment table|nil This extension's own current fragment, unioned in too --
---   LOAD-BEARING, not cosmetic: this extension's own fragment is the primary (usually ONLY)
---   source of its "mcp__<server>__" watched prefix, since no sibling extension typically
---   declares anything under the same namespace. Omitting this leaves `watched_prefixes` empty
---   and the sweep a permanent no-op, confirmed empirically against a scratch fixture during
---   this task's implementation (the very first version of this call omitted it and silently
---   swept nothing).
--- @param config table
--- @return table valid_set grant string -> true
--- @return table watched_prefixes prefix string -> true (only a prefix some loaded extension's
---   CURRENT fragment actually declares at least one item under is ever swept)
--- @return boolean ok False on any unreadable manifest/fragment -- caller must skip the sweep
local function build_permission_valid_set(target, extension_name, loaded_names, current_fragment, config)
  local valid_set = {}
  local watched_prefixes = {}

  local function union_fragment(fragment)
    if type(fragment) ~= "table" or type(fragment.permissions) ~= "table" then
      return
    end
    local allow = fragment.permissions.allow
    if type(allow) ~= "table" then
      return
    end
    for _, item in ipairs(allow) do
      local prefix = merge_mod.extract_mcp_prefix(item)
      if prefix then
        watched_prefixes[prefix] = true
        valid_set[item] = true
      end
    end
  end

  union_fragment(current_fragment)

  for _, ext_name in ipairs(loaded_names) do
    if ext_name ~= extension_name then
      local ext = manifest_mod.get_extension(ext_name, config)
      if not ext or not ext.manifest then
        return {}, {}, false
      end
      local manifest = ext.manifest
      if
        manifest.merge_targets
        and manifest.merge_targets.settings
        and manifest.merge_targets.settings.target == target
      then
        local source_path = ext.path .. "/" .. manifest.merge_targets.settings.source
        local fragment = read_json(source_path)
        if not fragment then
          return {}, {}, false
        end
        union_fragment(fragment)
      end
    end
  end

  return valid_set, watched_prefixes, true
end

--- Process merge targets for an extension
--- @param ext_manifest table Extension manifest
--- @param source_dir string Extension source directory
--- @param project_dir string Target project directory
--- @param config table Extension system configuration
--- @param hook_valid_set table|nil Pre-built valid_set for the orphan sweep (see
---   build_hook_valid_set above), or nil to skip the sweep entirely for this load (either
---   fail-safe gate fired, or the merge target has no settings fragment at all).
--- @return table merged_sections Tracking data for unmerge
--- @param permission_sweep table|nil `{valid_set=, watched_prefixes=}` from
---   `build_permission_valid_set`, or nil to skip the MCP-permission-grant orphan sweep
---   entirely for this load (either fail-safe gate fired, or the merge target has no settings
---   fragment at all) -- mirrors `hook_valid_set`'s own nil-skip convention exactly.
local function process_merge_targets(ext_manifest, source_dir, project_dir, config, hook_valid_set, permission_sweep)
  local merged_sections = {}

  if not ext_manifest.merge_targets then
    return merged_sections
  end

  local target_dir = project_dir .. "/" .. config.base_dir

  -- Config markdown (CLAUDE.md or OPENCODE.md) is now a computed artifact.
  -- Section injection is skipped here; generate_claudemd() regenerates the file
  -- from all loaded extensions after each load/unload operation.
  -- The merge_key entry in merged_sections is intentionally left empty so that
  -- reverse_merge_targets has nothing to remove (generation handles removal by
  -- regenerating without the unloaded extension's content).

  -- Process settings merge
  if ext_manifest.merge_targets.settings then
    local mt_config = ext_manifest.merge_targets.settings
    local source_path = source_dir .. "/" .. mt_config.source
    local target_path = project_dir .. "/" .. mt_config.target

    -- Read the current extension's own fragment BEFORE invoking the sweep (not after): if this
    -- read fails, the sweep must not run at all, since there would then be no fragment to
    -- re-merge afterward and the target could be left swept-but-not-replenished. Orphan sweep
    -- itself is sited immediately before the merge below, inside the same pcall-guarded block
    -- manager.load already runs the index-entry sweep in. A nil hook_valid_set means a
    -- fail-safe gate fired upstream (empty loaded-extension list, or an unreadable
    -- manifest/fragment) -- skip the sweep entirely rather than act on an incomplete set.
    local fragment = read_json(source_path)

    if hook_valid_set and fragment then
      local sweep_ok, removed_count, removed_entries =
        merge_mod.remove_orphaned_hook_registrations(target_path, hook_valid_set)
      if sweep_ok and removed_count > 0 then
        merged_sections.settings_swept = removed_entries
      end
    end

    -- MCP-permission-grant orphan sweep: removes a grant (e.g. a sapience write tool) left
    -- behind by a now-narrowed-or-removed fragment declaration. Sited here, immediately before
    -- the merge below, for the same reason the hook sweep is: the merge that follows re-adds
    -- this extension's own CURRENT grants regardless, so running the sweep first and the merge
    -- second never leaves the target swept-but-not-replenished.
    if permission_sweep and fragment then
      local perm_sweep_ok, perm_removed_count, perm_removed_items = merge_mod.remove_orphaned_mcp_permission_grants(
        target_path, permission_sweep.valid_set, permission_sweep.watched_prefixes
      )
      if perm_sweep_ok and perm_removed_count > 0 then
        merged_sections.permissions_swept = perm_removed_items
      end
    end

    if fragment then
      local success, tracked = merge_mod.merge_settings(target_path, fragment)
      if success then
        merged_sections.settings = tracked
      end
    end
  end

  -- Process MCP server registration (merge_targets.mcp): mirrors the settings branch
  -- above exactly, reusing merge_mod.merge_settings's additive deep-merge so a
  -- project-scoped .mcp.json gets the same add-on-load / tracked-retract-on-unload /
  -- idempotent-redeploy / hand-written-survival properties the settings path already has.
  if ext_manifest.merge_targets.mcp then
    local mt_config = ext_manifest.merge_targets.mcp
    local source_path = source_dir .. "/" .. mt_config.source
    local target_path = project_dir .. "/" .. mt_config.target

    local fragment = read_json(source_path)
    if fragment then
      -- sort_keys = true: a second deploy must be byte-identical under `cmp` (requirement c).
      -- jq's default `.` is order-preserving, not sorting, so two decode/re-encode round
      -- trips of semantically-identical data are not guaranteed byte-stable without this.
      -- Passed only from this branch (merge.lua's other callers keep today's behavior).
      local success, tracked = merge_mod.merge_settings(target_path, fragment, { sort_keys = true })
      if success then
        merged_sections.mcp = tracked
      end
    end
  end

  -- Process index.json entries
  if ext_manifest.merge_targets.index then
    local mt_config = ext_manifest.merge_targets.index
    local source_path = source_dir .. "/" .. mt_config.source
    local target_path = project_dir .. "/" .. mt_config.target

    local entries_data = read_json(source_path)
    if entries_data then
      -- Handle both {entries: [...]} object format and bare [...] array format
      local entries = entries_data.entries or (vim.isarray(entries_data) and entries_data) or nil
      if entries then
        local success, tracked = merge_mod.append_index_entries(target_path, entries)
        if success then
          merged_sections.index = tracked
        end
      end
    end
  end

  -- opencode.json is now a computed artifact regenerated after state update.
  -- generate_opencode_json() rebuilds the file from the base template + all
  -- loaded extension fragments. Per-extension merge/unmerge is no longer used.

  return merged_sections
end

--- Reverse merge operations for an extension
--- @param ext_manifest table Extension manifest
--- @param merged_sections table Tracking data from process_merge_targets
--- @param project_dir string Target project directory
--- @param config table Extension system configuration
--- @param opts table|nil Forwarded verbatim to both `merge_mod.unmerge_settings` calls below
---   (the settings target and the mcp target), so the two paths stay uniform. See
---   `build_retained_fragments` above and `M.unmerge_settings`'s own doc comment in merge.lua
---   for `opts.retained_fragments` / `opts.skip_array_removal`. Omitting `opts` behaves exactly
---   as it did before this parameter existed. The mcp target is object-keyed and therefore
---   unaffected by the array-tracking guard in practice, but forwarding keeps both call sites
---   identical rather than special-casing one of them.
--- @return table removed `{settings=, mcp=}`, each either the `pre_removal_snapshot`
---   `merge_mod.unmerge_settings` returned for that target, or nil if that target had nothing to
---   reverse. Existing call sites (manager.unload, manager.load's own failed-load rollback) call
---   this as a bare statement and so ignore the return value, exactly as before this return value
---   existed -- only the new forced-reload retraction block in `manager.load` captures it, to
---   restore a pre-merge retraction if the subsequent re-merge then fails.
local function reverse_merge_targets(ext_manifest, merged_sections, project_dir, config, opts)
  local removed = { settings = nil, mcp = nil }
  if not ext_manifest or not merged_sections then
    return removed
  end

  local merge_key = config.merge_target_key

  -- Config markdown section removal is skipped: CLAUDE.md is now a computed artifact.
  -- generate_claudemd() is called after state is updated (extension removed from state)
  -- so regeneration naturally excludes the unloaded extension's content.

  -- Reverse settings merge
  if merged_sections.settings and ext_manifest.merge_targets and ext_manifest.merge_targets.settings then
    local mt_config = ext_manifest.merge_targets.settings
    local target_path = project_dir .. "/" .. mt_config.target
    local ok, snapshot = merge_mod.unmerge_settings(target_path, merged_sections.settings, opts)
    if ok then
      removed.settings = snapshot
    end
  end

  -- Reverse MCP server registration
  if merged_sections.mcp and ext_manifest.merge_targets and ext_manifest.merge_targets.mcp then
    local mt_config = ext_manifest.merge_targets.mcp
    local target_path = project_dir .. "/" .. mt_config.target
    local mcp_ok, mcp_snapshot = merge_mod.unmerge_settings(target_path, merged_sections.mcp, opts)
    if mcp_ok then
      removed.mcp = mcp_snapshot
    end

    -- Decision 6: unmerge_settings rewrites its target even when the result is {},
    -- which would leave a residual empty .mcp.json at the project root after the
    -- last extension unloads. Clean that up here (not in merge.lua) so the shared
    -- `settings` path stays untouched. Guarded with pcall so a missing/unreadable
    -- file is a harmless no-op.
    local ok, remaining = pcall(read_json, target_path)
    if ok and remaining ~= nil then
      local is_empty = vim.tbl_isempty(remaining)
      local only_empty_servers = not is_empty
        and remaining.mcpServers ~= nil
        and vim.tbl_isempty(remaining.mcpServers)
        and vim.tbl_count(remaining) == 1
      if is_empty or only_empty_servers then
        pcall(vim.fn.delete, target_path)
      end
    end
  end

  -- Reverse index entries
  if merged_sections.index and ext_manifest.merge_targets and ext_manifest.merge_targets.index then
    local mt_config = ext_manifest.merge_targets.index
    local target_path = project_dir .. "/" .. mt_config.target
    merge_mod.remove_index_entries_tracked(target_path, merged_sections.index)
  end

  -- opencode.json is now a computed artifact regenerated after state update.
  -- generate_opencode_json() rebuilds the file without the unloaded extension's
  -- content. Per-extension unmerge is no longer used.

  return removed
end

--- Detect whether a project has legacy core files without extensions.json entry.
--- A "legacy core" repo is one where core agent files exist directly under .claude/
--- (e.g., .claude/agents/ contains .md files) but extensions.json does not list
--- core as loaded. This indicates a pre-migration repo that has not yet been updated
--- to the real-extension model.
--- @param project_dir string Project root directory
--- @param config table Extension system configuration
--- @param core_manifest table|nil Core extension manifest (used to filter out extension-managed agents)
--- @return boolean is_legacy True when legacy core files are detected
--- @return string|nil detail Human-readable description of what was found
local function detect_legacy_core(project_dir, config, core_manifest)
  local target_dir = project_dir .. "/" .. config.base_dir

  -- Check whether core is already tracked in extensions.json
  local state = state_mod.read(project_dir, config)
  if state_mod.is_loaded(state, "core") then
    -- Core is already managed by the extension system; no legacy detection needed
    return false, nil
  end

  -- Build a set of agent filenames declared by the core manifest.
  -- Only files in this set are considered "legacy core" indicators.
  -- Extension-managed agents (nvim, nix, etc.) live in the same agents/ dir
  -- and must not be flagged as legacy.
  local core_agents = {}
  if core_manifest
    and core_manifest.provides
    and core_manifest.provides.agents
  then
    for _, agent_file in ipairs(core_manifest.provides.agents) do
      -- agent_file is a basename like "general-research-agent.md"
      core_agents[agent_file] = true
    end
  end

  -- Check for the most reliable indicator: agent files in the base .claude/agents/ dir.
  -- In the new architecture these live in extensions/core/ and are installed by the loader.
  -- Their presence in the root agents/ dir without an extensions.json entry is the telltale.
  local agents_dir = target_dir .. "/agents"
  if vim.fn.isdirectory(agents_dir) == 1 then
    local handle = vim.loop.fs_scandir(agents_dir)
    if handle then
      while true do
        local name, type = vim.loop.fs_scandir_next(handle)
        if not name then
          break
        end
        if type == "file" and name:match("%.md$") and name ~= ".gitkeep" and core_agents[name] then
          return true, string.format(
            "Legacy core detected: '%s/%s' exists without extensions.json entry",
            agents_dir, name
          )
        end
      end
    end
  end

  return false, nil
end

--- Auto-seed a default `.syncprotect` at the project root the first time `core` loads into a
--- repo that has none, so `context/repo/project-overview.md` (a `provides.context` entry that is
--- explicitly meant to be repo-specific -- see `/project-overview` and the "New repository setup"
--- guidance) is protected from being overwritten by the generic source-store template on a later
--- resync/regenerate. This is a deliberate carry-over of the retired glob+allow-list sync
--- engine's own auto-seed step (which every consuming repo's first bulk sync used to go through),
--- discovered missing from the manifest-driven engine during a from-scratch scratch-tree
--- verification pass: a target repo that has NEVER been deployed before and only ever uses this
--- engine would otherwise never get a `.syncprotect` at all, silently losing the protection a
--- customized `project-overview.md` needs across every future regenerate. No-op if a
--- `.syncprotect` already exists at the project root (never overwrites one, even a legacy-located
--- or otherwise customized one) -- this only fires on a genuinely first-ever deploy.
--- @param project_dir string Project directory
local function ensure_default_syncprotect(project_dir)
  local syncprotect_path = project_dir .. "/.syncprotect"
  if vim.fn.filereadable(syncprotect_path) == 1 then
    return
  end

  local seed_content = "# Protected files - not overwritten during sync\n"
    .. "# Add relative paths (one per line) to protect local customizations\n"
    .. "# Paths are relative to the base directory (e.g., rules/my-rule.md)\n"
    .. "#\n"
    .. "# Note: this file lives at project root, outside the sync base directory,\n"
    .. "# so it is inherently safe from sync operations.\n"
    .. "\n"
    .. "# Repository-specific context (regenerated per repo via /project-overview; must never be\n"
    .. "# overwritten by the generic source-store template)\n"
    .. "context/repo/project-overview.md\n"

  helpers.write_file(syncprotect_path, seed_content)
end

--- Create an extension manager instance with the given configuration
--- @param config table Extension system configuration from config.lua
--- @return table manager Extension manager with load, unload, reload, etc.
function M.create(config)
  local manager = {}

  --- Load an extension into the current project
  --- @param extension_name string Extension name
  --- @param opts table|nil Options {confirm = true, project_dir = nil, force = false,
  ---   notify_skips = false}. `notify_skips` forwards to `generate_opencode_json`'s own
  ---   `opts.notify_skips`: when true, restores the full per-extension "skipped agent key(s)"
  ---   WARN notification; when false (default), the detail is silent here and only available via
  ---   this function's 3rd return value (see below) or a bulk caller's aggregate summary.
  --- @return boolean success True if load succeeded (false, with an error naming the offending
  ---   directory, when `opts.project_dir` resolves inside a source-store extensions tree --
  ---   see `state_mod.resolve_project_dir`)
  --- @return string|nil error Error message if load failed
  --- @return table opencode_skips Skip report from `generate_opencode_json` (extension_name ->
  ---   list of {key, missing}); empty table when nothing was skipped or opencode.json was not
  ---   regenerated on this call path. Existing two-return-value call sites are unaffected -- Lua
  ---   silently discards extra return values at call sites that destructure fewer locals.
  function manager.load(extension_name, opts)
    opts = opts or {}
    local confirm = opts.confirm ~= false  -- Default to true
    local project_dir, project_dir_err = state_mod.resolve_project_dir(opts.project_dir)
    if not project_dir then
      vim.notify(project_dir_err, vim.log.levels.ERROR)
      return false, project_dir_err
    end
    local target_dir = project_dir .. "/" .. config.base_dir

    -- Find extension
    local extension = manifest_mod.get_extension(extension_name, config)
    if not extension then
      return false, "Extension not found: " .. extension_name
    end

    local ext_manifest = extension.manifest
    local source_dir = extension.path

    -- Check if already loaded. `opts.force` bypasses ONLY this abort -- everything downstream
    -- (the copy sequence, merge-target processing, state update) is already idempotent/
    -- overwrite-safe given the install-once root-files guard, with one deliberate exception:
    -- the forced-reload retraction block below (inside the load pcall, just before
    -- `process_merge_targets` runs) retracts whatever this extension's own prior
    -- `merged_sections` recorded that its current fragment no longer declares, so a narrowed
    -- fragment actually propagates to an already-loaded repository rather than only ever
    -- adding. See that block's own comment for the ordering requirement and the rollback
    -- restore this pairs with.
    --
    -- Dual effect of `opts.force`, deliberate rather than an accidental name collision: this
    -- same field is also threaded to recursive dependency loads below ("Resolve dependencies"),
    -- so forcing a resync of an extension also force-resyncs any of its dependencies that are
    -- already loaded, rather than short-circuiting them as already-satisfied. This is the
    -- desired effect for `manager.resync_all` (every active extension gets fresh files,
    -- transitively) and is harmless for a plain single-extension force-load (dependencies that
    -- were not already active are loaded normally regardless of `force`).
    local state = state_mod.read(project_dir, config)
    if state_mod.is_loaded(state, extension_name) and not opts.force then
      return false, "Extension already loaded: " .. extension_name
    end

    -- Migration detection: when loading core into a repo that has legacy-style core
    -- files (pre-migration repos with files directly under .claude/ without an
    -- extensions.json entry), notify the user. The loader will still proceed and
    -- overwrite conflicts as usual -- the conflict count in the confirmation dialog
    -- communicates this to the user. This is not an error condition.
    if extension_name == "core" then
      local is_legacy, legacy_detail = detect_legacy_core(project_dir, config, ext_manifest)
      if is_legacy then
        vim.schedule(function()
          vim.notify(
            "Migration notice: This repo has legacy core files (pre-extension-system).\n"
              .. "Loading core will migrate them to extension-managed files.\n"
              .. (legacy_detail or ""),
            vim.log.levels.INFO
          )
        end)
      end
    end

    -- Dependency resolution: auto-load declared dependencies before proceeding
    local loading_stack = opts._loading_stack or {}
    local max_depth = 5

    -- Circular dependency detection
    for _, stack_name in ipairs(loading_stack) do
      if stack_name == extension_name then
        local cycle = table.concat(loading_stack, " -> ") .. " -> " .. extension_name
        return false, "Circular dependency detected: " .. cycle
      end
    end

    -- Depth limit check
    if #loading_stack >= max_depth then
      return false, string.format(
        "Dependency depth limit (%d) exceeded while loading '%s'",
        max_depth, extension_name
      )
    end

    -- Resolve dependencies
    local deps = ext_manifest.dependencies or {}
    local deps_to_load = {}
    for _, dep_name in ipairs(deps) do
      -- Re-read state each iteration (previous dep may have changed it)
      state = state_mod.read(project_dir, config)
      if not state_mod.is_loaded(state, dep_name) then
        table.insert(deps_to_load, dep_name)
      end
    end

    -- Load unloaded dependencies recursively
    if #deps_to_load > 0 then
      local child_stack = vim.list_extend({}, loading_stack)
      table.insert(child_stack, extension_name)

      for _, dep_name in ipairs(deps_to_load) do
        local dep_ok, dep_err = manager.load(dep_name, {
          confirm = false,  -- dependencies load silently
          project_dir = project_dir,
          force = opts.force,
          notify_skips = opts.notify_skips,
          _loading_stack = child_stack,
        })
        if not dep_ok then
          return false, string.format(
            "Failed to load dependency '%s' for '%s': %s",
            dep_name, extension_name, dep_err or "unknown error"
          )
        end
      end
    end

    -- Check for conflicts (used in confirmation dialog)
    local conflicts = loader_mod.check_conflicts(ext_manifest, target_dir, project_dir)

    -- Single merged confirmation dialog
    if confirm then
      local provides_summary = ""
      if ext_manifest.provides then
        for category, files in pairs(ext_manifest.provides) do
          if type(files) == "table" and #files > 0 then
            provides_summary = provides_summary .. "  " .. category .. ": " .. #files .. "\n"
          end
        end
      end

      -- Include conflict info in the message if conflicts exist
      local conflict_note = ""
      local overwrite_count = 0
      local merge_count = 0
      for _, conflict in ipairs(conflicts) do
        if conflict.merge then
          merge_count = merge_count + 1
        else
          overwrite_count = overwrite_count + 1
        end
      end
      if overwrite_count > 0 then
        conflict_note = string.format("\n\nNote: %d existing file(s) will be overwritten.", overwrite_count)
      end
      if merge_count > 0 then
        conflict_note = conflict_note .. string.format("\n%d data director%s will be merged (existing files preserved).",
          merge_count, merge_count > 1 and "ies" or "y")
      end

      -- Include dependency info in message
      local dep_note = ""
      if #deps_to_load > 0 then
        dep_note = "\nDependencies loaded: " .. table.concat(deps_to_load, ", ")
      elseif #deps > 0 then
        dep_note = "\nDependencies (already loaded): " .. table.concat(deps, ", ")
      end

      local message = string.format(
        "Load extension '%s' v%s?\n\n%s\n%s%s%s",
        extension_name,
        ext_manifest.version,
        ext_manifest.description,
        provides_summary ~= "" and "\nFiles to install:\n" .. provides_summary or "",
        dep_note,
        conflict_note
      )

      local choice = vim.fn.confirm(message, "&Load\n&Cancel", 2)
      if choice ~= 1 then
        helpers.notify("Extension load cancelled", "INFO")
        return false, "Cancelled by user"
      end
    end

    -- Ensure base directory exists
    helpers.ensure_directory(target_dir)

    -- Auto-seed a default .syncprotect on core's first-ever load into this project (no-op if one
    -- already exists) -- see ensure_default_syncprotect's own doc comment for why this matters.
    -- Deliberately BEFORE load_syncprotect below, so a freshly-seeded entry is honored by this
    -- very load's own copy pass, not just future ones.
    if extension_name == "core" then
      ensure_default_syncprotect(project_dir)
    end

    -- Load .syncprotect to skip protected files during copy operations
    local protected_paths = loader_mod.load_syncprotect(project_dir, config.base_dir)

    -- Track all installed files, directories, merged sections, and data skeleton files
    -- Declared before pcall so rollback can access them
    local all_files = {}
    local all_dirs = {}
    local merged_sections = {}
    local data_skeleton_files = {}
    local total_skipped = 0
    local total_symlink_skipped = 0
    -- Declared before pcall, same as the above, so a failed forced-reload's rollback can see
    -- what the pre-merge retraction block (inside the pcall below) removed and restore it.
    -- Stays nil for a first-time load (no retraction ever ran) or when the retraction block's
    -- `prior_merged_sections` was empty.
    local retraction_removed = nil

    -- Wrap copy+merge in pcall for atomic rollback on failure
    local load_ok, load_err = pcall(function()
      local skipped, symlink_skipped
      -- Shared opts for every category copy this load performs: project_dir/extension_name are
      -- needed by the `data`/`manifest` special-cased categories respectively; agents_subdir
      -- resolves the one category (agents) whose target directory name varies by config.
      local copy_opts = {
        project_dir = project_dir,
        extension_name = extension_name,
        agents_subdir = config.agents_subdir,
      }

      local files, dirs
      -- Copy agents (use configured agents_subdir for target path)
      files, dirs, skipped, symlink_skipped = loader_mod.copy_category("agents", ext_manifest, source_dir, target_dir, protected_paths, copy_opts)
      vim.list_extend(all_files, files)
      vim.list_extend(all_dirs, dirs)
      total_skipped = total_skipped + skipped
      total_symlink_skipped = total_symlink_skipped + symlink_skipped

      -- Copy commands
      files, dirs, skipped, symlink_skipped = loader_mod.copy_category("commands", ext_manifest, source_dir, target_dir, protected_paths, copy_opts)
      vim.list_extend(all_files, files)
      vim.list_extend(all_dirs, dirs)
      total_skipped = total_skipped + skipped
      total_symlink_skipped = total_symlink_skipped + symlink_skipped

      -- Copy rules
      files, dirs, skipped, symlink_skipped = loader_mod.copy_category("rules", ext_manifest, source_dir, target_dir, protected_paths, copy_opts)
      vim.list_extend(all_files, files)
      vim.list_extend(all_dirs, dirs)
      total_skipped = total_skipped + skipped
      total_symlink_skipped = total_symlink_skipped + symlink_skipped

      -- Copy skills
      files, dirs, skipped, symlink_skipped = loader_mod.copy_category("skills", ext_manifest, source_dir, target_dir, protected_paths, copy_opts)
      vim.list_extend(all_files, files)
      vim.list_extend(all_dirs, dirs)
      total_skipped = total_skipped + skipped
      total_symlink_skipped = total_symlink_skipped + symlink_skipped

      -- Copy context
      files, dirs, skipped, symlink_skipped = loader_mod.copy_category("context", ext_manifest, source_dir, target_dir, protected_paths, copy_opts)
      vim.list_extend(all_files, files)
      vim.list_extend(all_dirs, dirs)
      total_skipped = total_skipped + skipped
      total_symlink_skipped = total_symlink_skipped + symlink_skipped

      -- Copy scripts
      files, dirs, skipped, symlink_skipped = loader_mod.copy_category("scripts", ext_manifest, source_dir, target_dir, protected_paths, copy_opts)
      vim.list_extend(all_files, files)
      vim.list_extend(all_dirs, dirs)
      total_skipped = total_skipped + skipped
      total_symlink_skipped = total_symlink_skipped + symlink_skipped

      -- Copy hooks (flat .sh files with execute permissions)
      files, dirs, skipped, symlink_skipped = loader_mod.copy_category("hooks", ext_manifest, source_dir, target_dir, protected_paths, copy_opts)
      vim.list_extend(all_files, files)
      vim.list_extend(all_dirs, dirs)
      total_skipped = total_skipped + skipped
      total_symlink_skipped = total_symlink_skipped + symlink_skipped

      -- Copy docs
      files, dirs, skipped, symlink_skipped = loader_mod.copy_category("docs", ext_manifest, source_dir, target_dir, protected_paths, copy_opts)
      vim.list_extend(all_files, files)
      vim.list_extend(all_dirs, dirs)
      total_skipped = total_skipped + skipped
      total_symlink_skipped = total_symlink_skipped + symlink_skipped

      -- Copy templates
      files, dirs, skipped, symlink_skipped = loader_mod.copy_category("templates", ext_manifest, source_dir, target_dir, protected_paths, copy_opts)
      vim.list_extend(all_files, files)
      vim.list_extend(all_dirs, dirs)
      total_skipped = total_skipped + skipped
      total_symlink_skipped = total_symlink_skipped + symlink_skipped

      -- Copy systemd unit files
      files, dirs, skipped, symlink_skipped = loader_mod.copy_category("systemd", ext_manifest, source_dir, target_dir, protected_paths, copy_opts)
      vim.list_extend(all_files, files)
      vim.list_extend(all_dirs, dirs)
      total_skipped = total_skipped + skipped
      total_symlink_skipped = total_symlink_skipped + symlink_skipped

      -- Copy root files (settings.json, .gitignore, etc.)
      files, dirs, skipped, symlink_skipped = loader_mod.copy_category("root_files", ext_manifest, source_dir, target_dir, protected_paths, copy_opts)
      vim.list_extend(all_files, files)
      vim.list_extend(all_dirs, dirs)
      total_skipped = total_skipped + skipped
      total_symlink_skipped = total_symlink_skipped + symlink_skipped

      -- Copy manifest.json to extensions/{name}/
      files, dirs, skipped, symlink_skipped = loader_mod.copy_category("manifest", ext_manifest, source_dir, target_dir, protected_paths, copy_opts)
      vim.list_extend(all_files, files)
      vim.list_extend(all_dirs, dirs)
      total_skipped = total_skipped + skipped
      total_symlink_skipped = total_symlink_skipped + symlink_skipped

      -- Copy data directories (merge-copy semantics - preserves existing files)
      -- Data skeleton files are tracked separately for safe unload
      local data_files, data_dirs
      data_files, data_dirs, skipped, symlink_skipped = loader_mod.copy_category("data", ext_manifest, source_dir, target_dir, protected_paths, copy_opts)
      vim.list_extend(all_dirs, data_dirs)
      total_skipped = total_skipped + skipped
      total_symlink_skipped = total_symlink_skipped + symlink_skipped
      -- Track data files separately - they go into data_skeleton_files, not all_files
      -- This allows unload to only remove skeleton files, not user-created data
      for _, f in ipairs(data_files) do
        table.insert(data_skeleton_files, f)
      end

      -- updated_state/loaded_names are read ONCE here and shared by both the pre-load index
      -- cleanup below and the hook-registration orphan sweep's valid-set builder (inside
      -- process_merge_targets, called just below) -- both need "every other loaded
      -- extension's name", and re-reading state.json twice for the same load would be
      -- redundant.
      local updated_state = state_mod.read(project_dir, config)
      local loaded_names = state_mod.list_loaded(updated_state)

      -- Forced-reload retraction: when this is a forced re-load of an ALREADY-loaded extension
      -- (opts.force, checked against `state`, not `updated_state`, above at the "already
      -- loaded" guard), retract whatever the extension's own PRIOR `merged_sections` recorded
      -- before `process_merge_targets` below re-merges its CURRENT fragment. Without this, a
      -- fragment narrowed since the last load (e.g. a permission grant removed) never
      -- propagates to an already-loaded repository, because `deep_merge` is additive-only and
      -- a forced reload otherwise only ever adds. A first-time load has no prior record
      -- (`state_mod.is_loaded` false) and is correctly untouched.
      --
      -- Must run BEFORE `process_merge_targets` (below) and therefore before
      -- `state_mod.mark_loaded`/`state_mod.write` (after this pcall closure) overwrite the
      -- state's `merged_sections` entry for this extension -- `updated_state`, read just above,
      -- is this load's only chance to see the prior record.
      if state_mod.is_loaded(state, extension_name) and opts.force then
        local prior_merged_sections = state_mod.get_merged_sections(updated_state, extension_name)
        if prior_merged_sections and not vim.tbl_isempty(prior_merged_sections) then
          local retraction_retained_fragments, retraction_skip_array_removal = {}, false
          if ext_manifest.merge_targets and ext_manifest.merge_targets.settings then
            retraction_retained_fragments, retraction_skip_array_removal = build_retained_fragments(
              ext_manifest.merge_targets.settings.target,
              extension_name,
              loaded_names,
              config
            )
            if retraction_skip_array_removal then
              -- Fail-safe gate fired (unreadable sibling manifest/fragment): every candidate is
              -- treated as retained for this reload, so nothing is removed. Visible in deploy
              -- output rather than silently mistaken for a successful retraction, matching the
              -- hook-sweep skip notices' wording/guard style above.
              pcall(helpers.notify, string.format(
                "[%s] forced-reload retraction suppressed: an unreadable loaded-extension manifest or settings fragment made the retained set incomplete",
                extension_name
              ), "INFO")
            end
          end
          retraction_removed = reverse_merge_targets(ext_manifest, prior_merged_sections, project_dir, config, {
            retained_fragments = retraction_retained_fragments,
            skip_array_removal = retraction_skip_array_removal,
          })
        end
      end

      -- Pre-load cleanup: remove stale index entries before appending fresh ones.
      -- Excludes the current extension from valid prefixes so its stale entries
      -- are removed. Fresh entries are then added by process_merge_targets()
      -- and properly tracked for future unload.
      local index_path = target_dir .. "/context/index.json"
      if vim.fn.filereadable(index_path) == 1 then
        -- Do NOT include the current extension -- its stale entries must be
        -- removed so fresh entries from process_merge_targets() are added
        -- and tracked (append_index_entries deduplicates, so stale entries
        -- would prevent tracking and survive unload)
        local valid_prefixes = {}
        for _, ext_name in ipairs(loaded_names) do
          local ext = manifest_mod.get_extension(ext_name, config)
          if ext and ext.manifest and ext.manifest.provides and ext.manifest.provides.context then
            for _, prefix in ipairs(ext.manifest.provides.context) do
              table.insert(valid_prefixes, prefix)
            end
          end
        end
        -- Always run cleanup, even with empty valid_prefixes.
        -- When no extensions are loaded yet, all project/ entries are stale.
        local context_dir = target_dir .. "/context"
        merge_mod.remove_orphaned_index_entries(index_path, valid_prefixes, context_dir)
      end

      -- Hook-registration orphan sweep's valid_set (fail-safe gates: empty loaded-extension
      -- list, or any loaded extension's manifest/fragment unreadable, both skip the sweep
      -- entirely for this load -- see build_hook_valid_set's own doc comment).
      local hook_valid_set = nil
      if ext_manifest.merge_targets and ext_manifest.merge_targets.settings then
        -- Every notify below is pcall-guarded: this whole block runs INSIDE manager.load's own
        -- atomic-rollback pcall, and a benign skip-log must never be mistaken for a load
        -- failure (e.g. a headless context with no notification UI available).
        if #loaded_names == 0 then
          pcall(helpers.notify, string.format(
            "[%s] hook-registration orphan sweep skipped: no loaded extensions (empty valid set)",
            extension_name
          ), "INFO")
        else
          local built_set, built_ok =
            build_hook_valid_set(ext_manifest.merge_targets.settings.target, extension_name, loaded_names, config)
          if built_ok then
            hook_valid_set = built_set
          else
            pcall(helpers.notify, string.format(
              "[%s] hook-registration orphan sweep skipped: an unreadable loaded-extension manifest or settings fragment made the valid set incomplete",
              extension_name
            ), "INFO")
          end
        end
      end

      -- MCP-permission-grant orphan sweep's valid set (same fail-safe gates and reasoning as
      -- the hook sweep immediately above -- see build_permission_valid_set's own doc comment
      -- for why this sweep exists alongside the tracked-record retraction below rather than
      -- instead of it).
      local permission_sweep = nil
      if ext_manifest.merge_targets and ext_manifest.merge_targets.settings then
        if #loaded_names == 0 then
          pcall(helpers.notify, string.format(
            "[%s] MCP-permission-grant orphan sweep skipped: no loaded extensions (empty valid set)",
            extension_name
          ), "INFO")
        else
          -- This extension's OWN current fragment is the primary (usually ONLY) source of its
          -- "mcp__<server>__" watched prefix -- no sibling extension declares anything under
          -- it in the common case, so omitting this would leave watched_prefixes empty and the
          -- sweep a permanent no-op. Read directly from source_dir (available in this
          -- enclosing scope), not via source_mod/process_merge_targets's own later read of the
          -- same path -- a harmless second decode of a small JSON file, not a shared mutable
          -- read.
          local current_settings_fragment = read_json(source_dir .. "/" .. ext_manifest.merge_targets.settings.source)
          local perm_valid_set, perm_watched_prefixes, perm_built_ok = build_permission_valid_set(
            ext_manifest.merge_targets.settings.target, extension_name, loaded_names, current_settings_fragment, config
          )
          if perm_built_ok then
            permission_sweep = { valid_set = perm_valid_set, watched_prefixes = perm_watched_prefixes }
          else
            pcall(helpers.notify, string.format(
              "[%s] MCP-permission-grant orphan sweep skipped: an unreadable loaded-extension manifest or settings fragment made the valid set incomplete",
              extension_name
            ), "INFO")
          end
        end
      end

      -- Process merge targets
      merged_sections = process_merge_targets(ext_manifest, source_dir, project_dir, config, hook_valid_set, permission_sweep)
    end)

    -- Rollback on failure
    if not load_ok then
      -- Filter out any .syncprotect-protected path before rollback removal,
      -- symmetric with copy_file's own protection check (defense in depth:
      -- copy_file already excludes protected paths from all_files/all_dirs
      -- under normal operation, so this filter is a belt-and-suspenders
      -- guard rather than the primary protection mechanism here).
      local rollback_files = {}
      for _, path in ipairs(all_files) do
        local key = path:sub(#target_dir + 2)
        if not protected_paths[key] then
          table.insert(rollback_files, path)
        end
      end
      local rollback_dirs = {}
      for _, path in ipairs(all_dirs) do
        local key = path:sub(#target_dir + 2)
        if not protected_paths[key] then
          table.insert(rollback_dirs, path)
        end
      end
      loader_mod.remove_installed_files(rollback_files, rollback_dirs, { project_dir = project_dir })
      -- No retained-set opts here, deliberately: this rollback reverses THIS load's own merge
      -- against the state it just created, so there is no sibling grant for the guard to
      -- protect -- only the failed load's own just-added items exist to be removed.
      reverse_merge_targets(ext_manifest, merged_sections, project_dir, config)
      -- Restore any hook registrations the orphan sweep removed earlier in this same failed
      -- load, alongside the merge-target reversal above -- a failed load must leave the
      -- target settings file exactly as it found it, not missing entries a sweep already
      -- committed to disk before the failure occurred.
      if merged_sections.settings_swept and ext_manifest.merge_targets and ext_manifest.merge_targets.settings then
        local settings_target_path = project_dir .. "/" .. ext_manifest.merge_targets.settings.target
        merge_mod.restore_removed_hook_registrations(settings_target_path, merged_sections.settings_swept)
      end
      -- Restore any MCP permission grants the orphan sweep removed earlier in this same
      -- failed load, alongside the hook-sweep restore immediately above.
      if merged_sections.permissions_swept and ext_manifest.merge_targets and ext_manifest.merge_targets.settings then
        local settings_target_path = project_dir .. "/" .. ext_manifest.merge_targets.settings.target
        merge_mod.restore_removed_mcp_permission_grants(settings_target_path, merged_sections.permissions_swept)
      end
      -- Restore whatever the forced-reload retraction block removed earlier in this same
      -- failed load attempt, mirroring the hook-sweep restore immediately above: a failed
      -- forced load must leave the target settings/mcp files exactly as it found them, not
      -- missing entries the pre-merge retraction already committed to disk before the
      -- subsequent re-merge failed.
      if retraction_removed then
        if retraction_removed.settings and ext_manifest.merge_targets and ext_manifest.merge_targets.settings then
          local settings_target_path = project_dir .. "/" .. ext_manifest.merge_targets.settings.target
          merge_mod.restore_retracted_sections(settings_target_path, retraction_removed.settings)
        end
        if retraction_removed.mcp and ext_manifest.merge_targets and ext_manifest.merge_targets.mcp then
          local mcp_target_path = project_dir .. "/" .. ext_manifest.merge_targets.mcp.target
          merge_mod.restore_retracted_sections(mcp_target_path, retraction_removed.mcp)
        end
      end
      return false, "Extension load failed: " .. tostring(load_err)
    end

    -- Re-read state from disk to pick up changes from dependency loads
    -- (dependency loads write their own state entries; using stale in-memory
    -- state here would overwrite those entries)
    state = state_mod.read(project_dir, config)

    -- Update state (convert to relative paths for portability)
    local rel_files = paths_to_relative(all_files, project_dir)
    local rel_dirs = paths_to_relative(all_dirs, project_dir)
    local rel_data_files = paths_to_relative(data_skeleton_files, project_dir)
    state = state_mod.mark_loaded(state, extension_name, ext_manifest, rel_files, rel_dirs, merged_sections, rel_data_files)
    local write_ok, write_err = state_mod.write(project_dir, state, config)
    if not write_ok then
      return false, write_err
    end

    -- Regenerate CLAUDE.md (computed artifact) after state is updated so the
    -- newly loaded extension's content is included. Errors are non-fatal.
    local gen_ok, gen_err = merge_mod.generate_claudemd(project_dir, config)
    if not gen_ok then
      vim.schedule(function()
        vim.notify("Warning: CLAUDE.md regeneration failed: " .. tostring(gen_err), vim.log.levels.WARN)
      end)
    end

    -- Regenerate opencode.json (computed artifact) after state is updated.
    -- This rebuilds the file from base template + all loaded extension fragments.
    -- `opts.notify_skips` forwards the caller's verbose opt-in (default false, silent) through
    -- to the per-extension skip WARN inside generate_opencode_json; the returned skip report is
    -- passed through as manager.load's own 3rd return value so a bulk caller
    -- (manager.resync_all) can aggregate it into a single summary instead of per-extension spam.
    local json_ok, json_err, json_skips = merge_mod.generate_opencode_json(
      project_dir, config, { notify_skips = opts.notify_skips }
    )
    if not json_ok then
      vim.schedule(function()
        vim.notify("Warning: opencode.json regeneration failed: " .. tostring(json_err), vim.log.levels.WARN)
      end)
    end

    local load_skip_parts = {}
    if total_skipped > 0 then
      table.insert(load_skip_parts, string.format("%d skipped (.syncprotect)", total_skipped))
    end
    if total_symlink_skipped > 0 then
      table.insert(load_skip_parts, string.format("%d skipped (symlinked, preserved)", total_symlink_skipped))
    end
    local load_skip_note = #load_skip_parts > 0 and (", " .. table.concat(load_skip_parts, ", ")) or ""
    helpers.notify(
      string.format("Loaded extension '%s' (%d files%s)", extension_name, #all_files, load_skip_note),
      "INFO"
    )

    -- Run post-load verification
    local verification = verify_mod.verify_extension(extension_name, source_dir, target_dir, config, protected_paths)
    if verification.status ~= "passed" then
      verify_mod.notify_results(verification)
    end

    -- Register this repo + extension in the cross-repo registry so `Global Update` can later
    -- reload it (repo_registry.lua). Wrapped in pcall so a registry failure can never fail an
    -- otherwise-successful load -- repo_registry.upsert already handles its own errors
    -- non-fatally internally, but this pcall also guards against it erroring outright (e.g. a
    -- bad argument), matching the "never raise" contract the rest of this load path keeps.
    pcall(repo_registry.upsert, project_dir, extension_name)

    return true, nil, json_skips or {}
  end

  --- Unload an extension from the current project
  --- @param extension_name string Extension name
  --- @param opts table|nil Options {confirm = true, project_dir = nil}
  --- @return boolean success True if unload succeeded (false, with an error naming the
  ---   offending directory, when `opts.project_dir` resolves inside a source-store extensions
  ---   tree -- see `state_mod.resolve_project_dir`)
  --- @return string|nil error Error message if unload failed
  function manager.unload(extension_name, opts)
    opts = opts or {}
    local confirm = opts.confirm ~= false
    local project_dir, project_dir_err = state_mod.resolve_project_dir(opts.project_dir)
    if not project_dir then
      vim.notify(project_dir_err, vim.log.levels.ERROR)
      return false, project_dir_err
    end

    -- Check if loaded
    local state = state_mod.read(project_dir, config)
    if not state_mod.is_loaded(state, extension_name) then
      return false, "Extension not loaded: " .. extension_name
    end

    -- Get installed files, data skeleton files, and merged sections
    local installed_files = state_mod.get_installed_files(state, extension_name)
    local installed_dirs = state_mod.get_installed_dirs(state, extension_name)
    local merged_sections = state_mod.get_merged_sections(state, extension_name)
    local data_skeleton_files = state_mod.get_data_skeleton_files(state, extension_name)

    -- Get extension manifest for reverse merge
    local extension = manifest_mod.get_extension(extension_name, config)

    -- Check if any loaded extensions depend on this one
    local dependents = {}
    local loaded_names = state_mod.list_loaded(state)
    for _, loaded_name in ipairs(loaded_names) do
      if loaded_name ~= extension_name then
        local loaded_ext = manifest_mod.get_extension(loaded_name, config)
        if loaded_ext and loaded_ext.manifest and loaded_ext.manifest.dependencies then
          for _, dep in ipairs(loaded_ext.manifest.dependencies) do
            if dep == extension_name then
              table.insert(dependents, loaded_name)
            end
          end
        end
      end
    end

    -- Hard block: prevent unloading core (or any extension) when dependents are loaded.
    -- This is a hard error, not just a warning, to prevent orphaned dependent extensions.
    if #dependents > 0 then
      local dep_list = table.concat(dependents, ", ")
      local msg = string.format(
        "Cannot unload extension '%s': required by loaded extension(s): %s\n"
          .. "Unload dependent extension(s) first.",
        extension_name,
        dep_list
      )
      helpers.notify(msg, "ERROR")
      return false, msg
    end

    -- Confirmation dialog
    if confirm then
      local total_files = #installed_files + #data_skeleton_files
      local data_note = ""
      if #data_skeleton_files > 0 then
        data_note = "\n(User-created data files will be preserved)"
      end

      local message = string.format(
        "Unload extension '%s'?\n\nThis will remove %d files.%s",
        extension_name,
        total_files,
        data_note
      )

      local choice = vim.fn.confirm(message, "&Unload\n&Cancel", 2)
      if choice ~= 1 then
        helpers.notify("Extension unload cancelled", "INFO")
        return false, "Cancelled by user"
      end
    end

    -- Build the retained set: every OTHER currently loaded extension's own settings fragment,
    -- when it declares the SAME settings merge target this extension does. Forwarded to
    -- reverse_merge_targets so this unload never strips an array item (e.g. a
    -- permissions.allow grant) a sibling extension's fragment still declares. See
    -- build_retained_fragments's doc comment for the inverted fail-safe direction.
    local retained_fragments, skip_array_removal = {}, false
    if
      extension
      and extension.manifest
      and extension.manifest.merge_targets
      and extension.manifest.merge_targets.settings
    then
      retained_fragments, skip_array_removal = build_retained_fragments(
        extension.manifest.merge_targets.settings.target,
        extension_name,
        loaded_names,
        config
      )
    end

    -- Reverse merge operations
    if extension and extension.manifest then
      reverse_merge_targets(extension.manifest, merged_sections, project_dir, config, {
        retained_fragments = retained_fragments,
        skip_array_removal = skip_array_removal,
      })
    end

    -- Load .syncprotect so removal honors the same protection as copy
    -- (manager.load does this at load time; unload never did until now).
    local protected_paths = loader_mod.load_syncprotect(project_dir, config.base_dir)
    local protected_skip_count = 0
    local install_once_skip_count = 0

    -- Convert relative paths back to absolute for file removal, filtering
    -- out any path protected by .syncprotect. installed_files/installed_dirs
    -- are project-root-relative (e.g. ".claude/agents/foo.md"), while
    -- .syncprotect keys are base-dir-relative (e.g. "agents/foo.md"), so the
    -- base_dir prefix is stripped before checking protected_paths.
    local abs_files = {}
    for _, rel_path in ipairs(installed_files) do
      local syncprotect_key = rel_path:sub(#config.base_dir + 2)
      if protected_paths[syncprotect_key] then
        protected_skip_count = protected_skip_count + 1
      elseif loader_mod.INSTALL_ONCE_ROOT_FILES[syncprotect_key] then
        -- Never remove settings.json/settings.local.json on unload: without
        -- this, a subsequent load (e.g. manager.reload's unload-then-load)
        -- would find the target absent and copy fresh regardless of
        -- copy_root_files' install-once guard, silently clobbering any
        -- in-place edits on every unload+load cycle.
        install_once_skip_count = install_once_skip_count + 1
      else
        table.insert(abs_files, project_dir .. "/" .. rel_path)
      end
    end
    -- Also add data skeleton files (these are safe to remove - they're extension-provided)
    for _, rel_path in ipairs(data_skeleton_files) do
      local syncprotect_key = rel_path:sub(#config.base_dir + 2)
      if protected_paths[syncprotect_key] then
        protected_skip_count = protected_skip_count + 1
      else
        table.insert(abs_files, project_dir .. "/" .. rel_path)
      end
    end
    local abs_dirs = {}
    for _, rel_path in ipairs(installed_dirs) do
      local syncprotect_key = rel_path:sub(#config.base_dir + 2)
      if protected_paths[syncprotect_key] then
        protected_skip_count = protected_skip_count + 1
      else
        table.insert(abs_dirs, project_dir .. "/" .. rel_path)
      end
    end

    -- Remove files (includes both regular files and data skeleton files)
    -- User-created files in data directories are NOT in the abs_files list,
    -- so they will be preserved. The remove_installed_files function only
    -- removes empty directories, so user data directories will also be preserved.
    -- project_dir bounds the symlink-ancestor walk (see loader.lua).
    local removed_count, symlink_skip_count = loader_mod.remove_installed_files(
      abs_files, abs_dirs, { project_dir = project_dir }
    )

    -- Update state
    state = state_mod.mark_unloaded(state, extension_name)
    local write_ok, write_err = state_mod.write(project_dir, state, config)
    if not write_ok then
      return false, write_err
    end

    -- Regenerate CLAUDE.md (computed artifact) after state is updated so the
    -- unloaded extension's content is excluded from the output. Errors are non-fatal.
    local gen_ok, gen_err = merge_mod.generate_claudemd(project_dir, config)
    if not gen_ok then
      vim.schedule(function()
        vim.notify("Warning: CLAUDE.md regeneration failed: " .. tostring(gen_err), vim.log.levels.WARN)
      end)
    end

    -- Regenerate opencode.json (computed artifact) after state is updated.
    -- This rebuilds the file without the unloaded extension's agents. The skip report (3rd
    -- return value) is captured here to mirror the load path's shape, but manager.unload has no
    -- consumer for it today, so its own 2-return-value contract is left unchanged.
    local json_ok, json_err, _unload_json_skips = merge_mod.generate_opencode_json(project_dir, config)
    if not json_ok then
      vim.schedule(function()
        vim.notify("Warning: opencode.json regeneration failed: " .. tostring(json_err), vim.log.levels.WARN)
      end)
    end

    local skip_notes = {}
    if protected_skip_count > 0 then
      table.insert(skip_notes, string.format("%d protected (.syncprotect)", protected_skip_count))
    end
    if install_once_skip_count > 0 then
      table.insert(skip_notes, string.format(
        "%d preserved (settings install-once)", install_once_skip_count
      ))
    end
    if symlink_skip_count and symlink_skip_count > 0 then
      table.insert(skip_notes, string.format(
        "%d symlinked (left in place; use uninstall-extension.sh to remove)",
        symlink_skip_count
      ))
    end
    local skip_note = #skip_notes > 0 and (" (" .. table.concat(skip_notes, ", ") .. " skipped)") or ""

    helpers.notify(
      string.format("Unloaded extension '%s' (%d files removed%s)", extension_name, removed_count, skip_note),
      "INFO"
    )

    return true, nil
  end

  --- Reload an extension (unload then load)
  --- @param extension_name string Extension name
  --- @param opts table|nil Options {confirm = true, project_dir = nil}
  --- @return boolean success True if reload succeeded (false, with an error naming the
  ---   offending directory, when `opts.project_dir` resolves inside a source-store extensions
  ---   tree -- see `state_mod.resolve_project_dir`)
  --- @return string|nil error Error message if reload failed
  function manager.reload(extension_name, opts)
    opts = opts or {}
    local project_dir, project_dir_err = state_mod.resolve_project_dir(opts.project_dir)
    if not project_dir then
      vim.notify(project_dir_err, vim.log.levels.ERROR)
      return false, project_dir_err
    end

    -- Check if loaded
    local state = state_mod.read(project_dir, config)
    if not state_mod.is_loaded(state, extension_name) then
      return false, "Extension not loaded: " .. extension_name
    end

    -- Unload without confirmation
    local success, err = manager.unload(extension_name, { confirm = false, project_dir = project_dir })
    if not success then
      return false, "Failed to unload: " .. (err or "unknown error")
    end

    -- Load without confirmation
    success, err = manager.load(extension_name, { confirm = false, project_dir = project_dir })
    if not success then
      return false, "Failed to load: " .. (err or "unknown error")
    end

    helpers.notify(string.format("Reloaded extension '%s'", extension_name), "INFO")
    return true, nil
  end

  --- Dependency-topological order over a loaded-extension set (Kahn's algorithm): the returned
  --- array has roots first (e.g. core, which nothing else depends on being loaded before) and
  --- dependents last. This is the single ordering implementation shared by `manager.resync_all`
  --- below (its original and, until this extraction, only caller) and by gate-5 cross-extension
  --- path-ownership resolution (`verify.lua`'s `M.build_ownership_map`, consumed via
  --- `manager.verify_all`): when two active extensions declare the same deployed path, the
  --- extension LATER in this same order is the one `loader.copy_file`'s unconditional overwrite
  --- actually leaves on disk, so it is also the correct hash-comparison owner for that path.
  ---
  --- Pure with respect to deploy state: reads only the passed `loaded` array and each name's
  --- `manifest.dependencies` (via `manifest_mod.get_extension(name, config)`), with edges
  --- restricted to the loaded set exactly as `resync_all` always did -- a dependency outside the
  --- loaded set is already satisfied and does not participate in the ordering.
  --- @param loaded table Array of currently-loaded extension names
  --- @return table order Array of extension names, dependency-topologically ordered
  function manager.compute_deploy_order(loaded)
    local loaded_set = {}
    for _, name in ipairs(loaded) do
      loaded_set[name] = true
    end
    local deps_of = {}
    for _, name in ipairs(loaded) do
      local extension = manifest_mod.get_extension(name, config)
      local deps = {}
      if extension and extension.manifest and extension.manifest.dependencies then
        for _, dep in ipairs(extension.manifest.dependencies) do
          if loaded_set[dep] then
            table.insert(deps, dep)
          end
        end
      end
      deps_of[name] = deps
    end

    local in_degree = {}
    for _, name in ipairs(loaded) do
      in_degree[name] = 0
    end
    for _, name in ipairs(loaded) do
      for _ in ipairs(deps_of[name]) do
        in_degree[name] = in_degree[name] + 1
      end
    end
    local order = {}
    local queue = {}
    for _, name in ipairs(loaded) do
      if in_degree[name] == 0 then
        table.insert(queue, name)
      end
    end
    while #queue > 0 do
      local name = table.remove(queue, 1)
      table.insert(order, name)
      for _, other in ipairs(loaded) do
        for _, dep in ipairs(deps_of[other]) do
          if dep == name then
            in_degree[other] = in_degree[other] - 1
            if in_degree[other] == 0 then
              table.insert(queue, other)
            end
          end
        end
      end
    end

    return order
  end

  --- Non-destructive force-resync of every currently active extension, in dependency order.
  ---
  --- This is the single `manager`-level bulk-resync entry point shared by the picker's
  --- "Reload All" and (via `deploy-headless.sh`'s default invocation) headless callers. The
  --- dependency-topological ordering (Kahn's algorithm) formerly duplicated in the picker's
  --- "Reload All" handler (`picker/init.lua`) now lives in `manager.compute_deploy_order` above
  --- -- this is its first caller, with no behavior change -- rather than writing a third ordering
  --- implementation. That ordering is also the cross-extension path-ownership order gate-5
  --- verification resolves against (see `compute_deploy_order`'s own doc comment).
  ---
  --- Never unloads: each extension is re-loaded in place via `manager.load(..., {force = true})`,
  --- so there is no destructive intermediate "everything unloaded" state -- unlike the former
  --- picker-local unload-all/load-all reimplementation this function replaces.
  --- @param opts table|nil Options: { project_dir = string|nil, notify_skips = boolean|nil }.
  ---   `notify_skips` (default false): forwarded to every `manager.load` call this makes, which
  ---   forwards it to `generate_opencode_json`. When false, no per-extension "skipped agent
  ---   key(s)" WARN is emitted during the resync; instead, every call's opencode-skip report is
  ---   accumulated across the whole loop and, after it finishes, surfaced as AT MOST ONE
  ---   aggregate INFO notification (nothing is emitted when the aggregate is empty). Set
  ---   `notify_skips = true` to restore the old per-extension WARN behavior instead.
  --- @return table result { succeeded = {name, ...}, failed = {{name=, error=}, ...}, total = N }.
  ---   `failed` carries a single `{name = "<project_dir>", error = ...}` entry (with `total = 0`
  ---   and `succeeded = {}`) when `opts.project_dir` resolves inside a source-store extensions
  ---   tree -- see `state_mod.resolve_project_dir`.
  function manager.resync_all(opts)
    opts = opts or {}
    local project_dir, project_dir_err = state_mod.resolve_project_dir(opts.project_dir)
    if not project_dir then
      vim.notify(project_dir_err, vim.log.levels.ERROR)
      return { succeeded = {}, failed = { { name = tostring(opts.project_dir), error = project_dir_err } }, total = 0 }
    end
    local notify_skips = opts.notify_skips or false

    local loaded = manager.list_loaded(project_dir)
    local result = { succeeded = {}, failed = {}, total = #loaded }

    if #loaded == 0 then
      return result
    end

    local resync_order = manager.compute_deploy_order(loaded)

    -- Aggregated across the whole bulk reload: extension_name -> skipped-key count, so a single
    -- INFO summary can be emitted after the loop instead of one WARN per extension per
    -- manager.load call (see generate_opencode_json's own doc comment for why per-call silence
    -- alone is not enough -- resync_all calls manager.load once per loaded extension).
    local aggregate_skip_count = 0
    local aggregate_ext_count = 0

    for _, name in ipairs(resync_order) do
      local ok, err, opencode_skips = manager.load(name, {
        confirm = false, project_dir = project_dir, force = true, notify_skips = notify_skips,
      })
      if ok then
        table.insert(result.succeeded, name)
      else
        table.insert(result.failed, { name = name, error = err })
      end
      if opencode_skips and next(opencode_skips) ~= nil then
        aggregate_ext_count = aggregate_ext_count + 1
        for _, entries in pairs(opencode_skips) do
          aggregate_skip_count = aggregate_skip_count + #entries
        end
      end
    end

    if aggregate_skip_count > 0 then
      vim.schedule(function()
        vim.notify(
          string.format(
            "opencode.json: %d agent key(s) skipped across %d extension(s) due to unresolved "
              .. "{file:...} references (expected under the frozen .opencode/ policy; see "
              .. ".opencode/README.md). Pass notify_skips=true to resync_all for per-extension "
              .. "detail.",
            aggregate_skip_count, aggregate_ext_count
          ),
          vim.log.levels.INFO
        )
      end)
    end

    return result
  end

  --- Get extension status
  --- @param extension_name string Extension name
  --- @param project_dir string|nil Project directory
  --- @return string status "active", "inactive", or "update-available"
  function manager.get_status(extension_name, project_dir)
    project_dir = project_dir or vim.fn.getcwd()
    local state = state_mod.read(project_dir, config)

    if not state_mod.is_loaded(state, extension_name) then
      return "inactive"
    end

    -- Check for updates
    local extension = manifest_mod.get_extension(extension_name, config)
    if extension then
      if state_mod.needs_update(state, extension_name, extension.manifest.version) then
        return "update-available"
      end
    end

    return "active"
  end

  --- List all available extensions
  --- @return table extensions Array of {name, version, description, status}
  function manager.list_available()
    local project_dir = vim.fn.getcwd()
    local state = state_mod.read(project_dir, config)
    local extensions = manifest_mod.list_extensions(config)

    local result = {}
    for _, ext in ipairs(extensions) do
      local status = "inactive"
      if state_mod.is_loaded(state, ext.name) then
        if state_mod.needs_update(state, ext.name, ext.manifest.version) then
          status = "update-available"
        else
          status = "active"
        end
      end

      table.insert(result, {
        name = ext.name,
        version = ext.manifest.version,
        description = ext.manifest.description,
        language = ext.manifest.language,
        status = status,
        path = ext.path,
      })
    end

    return result
  end

  --- List extensions loaded in current project
  --- @param project_dir string|nil Project directory
  --- @return table extensions Array of extension names
  function manager.list_loaded(project_dir)
    project_dir = project_dir or vim.fn.getcwd()
    local state = state_mod.read(project_dir, config)
    return state_mod.list_loaded(state)
  end

  --- Get extension details
  --- @param extension_name string Extension name
  --- @return table|nil details Extension details or nil if not found
  function manager.get_details(extension_name)
    local extension = manifest_mod.get_extension(extension_name, config)
    if not extension then
      return nil
    end

    local project_dir = vim.fn.getcwd()
    local state = state_mod.read(project_dir, config)
    local ext_info = state_mod.get_extension_info(state, extension_name)

    return {
      name = extension.name,
      version = extension.manifest.version,
      description = extension.manifest.description,
      language = extension.manifest.language,
      dependencies = extension.manifest.dependencies or {},
      provides = extension.manifest.provides,
      merge_targets = extension.manifest.merge_targets,
      mcp_servers = extension.manifest.mcp_servers,
      status = manager.get_status(extension_name, project_dir),
      loaded_at = ext_info and ext_info.loaded_at or nil,
      installed_files = ext_info and ext_info.installed_files or {},
    }
  end

  --- Assemble the deploy-ordered `{name, source_dir, manifest}` array for the currently-active
  --- extension set in `project_dir` -- `manager.list_loaded` -> `manager.compute_deploy_order`
  --- (Phase 1) -> `manifest_mod.get_extension` per name, mirroring `manager.find_orphans`'s
  --- existing assembly pattern rather than inventing a new shape. Shared by `manager.verify` and
  --- `manager.verify_all` below so cross-extension path ownership (`verify_mod.build_ownership_map`)
  --- is always resolved against the same deploy-order view `resync_all` itself deploys with.
  --- @param project_dir string
  --- @return table extensions Array of { name, source_dir, manifest }, in deploy order
  local function assemble_ordered_extensions(project_dir)
    local loaded = manager.list_loaded(project_dir)
    local order = manager.compute_deploy_order(loaded)
    local extensions = {}
    for _, name in ipairs(order) do
      local extension = manifest_mod.get_extension(name, config)
      if extension then
        table.insert(extensions, {
          name = extension.name,
          source_dir = extension.path,
          manifest = extension.manifest,
        })
      end
    end
    return extensions
  end

  --- Verify a loaded extension. Content-hash equality is resolved against each deployed path's
  --- deploy-order owner (see `verify_mod.build_ownership_map`): a non-owner's declaration of an
  --- overlapping path is reported as `overridden` on the relevant category, never as an error.
  --- @param extension_name string Extension name
  --- @param project_dir string|nil Project directory
  --- @param ownership_map table|nil Prebuilt ownership map from `manager.verify_all`; when
  ---   omitted, this call assembles the active set and builds its own map, so a standalone
  ---   single-extension verify is correct on its own.
  --- @return table verification Verification report
  function manager.verify(extension_name, project_dir, ownership_map)
    project_dir = project_dir or vim.fn.getcwd()
    local target_dir = project_dir .. "/" .. config.base_dir

    -- Get extension source directory
    local extension = manifest_mod.get_extension(extension_name, config)
    if not extension then
      return {
        extension = extension_name,
        status = "failed",
        errors = { "Extension not found: " .. extension_name },
      }
    end

    if not ownership_map then
      local extensions = assemble_ordered_extensions(project_dir)
      ownership_map = verify_mod.build_ownership_map(extensions, target_dir, { agents_subdir = config.agents_subdir })
    end

    local protected_paths = loader_mod.load_syncprotect(project_dir, config.base_dir)
    return verify_mod.verify_extension(
      extension_name, extension.path, target_dir, config, protected_paths,
      { ownership = ownership_map }
    )
  end

  --- Verify all loaded extensions. Builds the deploy-ordered active set and the cross-extension
  --- ownership map ONCE (not once per extension), then passes the same map into every
  --- per-extension `manager.verify` call -- see `verify_mod.build_ownership_map`'s own doc
  --- comment for the ownership-resolution contract this implements.
  --- @param project_dir string|nil Project directory
  --- @return table results Array of verification reports
  function manager.verify_all(project_dir)
    project_dir = project_dir or vim.fn.getcwd()
    local target_dir = project_dir .. "/" .. config.base_dir
    local extensions = assemble_ordered_extensions(project_dir)
    local ownership_map = verify_mod.build_ownership_map(extensions, target_dir, { agents_subdir = config.agents_subdir })

    -- Iterate `list_loaded` directly (not `extensions`, which silently drops any loaded name
    -- `manifest_mod.get_extension` could not resolve): every previously-loaded extension still
    -- gets its own report -- including the pre-existing "Extension not found" failure shape for
    -- an unresolvable one -- exactly as before this phase, only now sharing one prebuilt map.
    local loaded = manager.list_loaded(project_dir)
    local results = {}
    for _, ext_name in ipairs(loaded) do
      local verification = manager.verify(ext_name, project_dir, ownership_map)
      table.insert(results, verification)
    end

    return results
  end

  --- Whole-tree, all-active-extensions orphan detection: files present in the deploy tree that
  --- no active extension declares, plus ghost `context/index.json` rows. Reverse direction from
  --- verify_all above (which only checks declared -> deployed). Resolves every active
  --- extension's source directory and manifest, loads `.syncprotect` once for the whole tree
  --- (matching manager.verify's own resolution), and delegates the actual set-subtraction to
  --- verify_mod.find_orphans. Detection only -- see
  --- context/patterns/deploy-orphan-detection.md for the full exclusion contract.
  --- @param project_dir string|nil Project directory
  --- @return table result { orphans, ghost_index_entries, checked, excluded }
  function manager.find_orphans(project_dir)
    project_dir = project_dir or vim.fn.getcwd()
    local target_dir = project_dir .. "/" .. config.base_dir
    local loaded = manager.list_loaded(project_dir)

    local extensions = {}
    for _, ext_name in ipairs(loaded) do
      local extension = manifest_mod.get_extension(ext_name, config)
      if extension then
        table.insert(extensions, {
          name = extension.name,
          source_dir = extension.path,
          manifest = extension.manifest,
        })
      end
    end

    local protected_paths = loader_mod.load_syncprotect(project_dir, config.base_dir)
    return verify_mod.find_orphans(target_dir, extensions, protected_paths, {
      agents_subdir = config.agents_subdir,
    })
  end

  --- Regenerate `base_dir` (`.claude/`/`.opencode/`) from the surviving project-root
  --- extension manifest, without re-picking any extensions.
  ---
  --- This is the crux of "one-keystroke regenerable": the manifest written by
  --- `state_mod.write` lives at the project root (`config.root_state_file`), outside
  --- `base_dir`, so it survives a `rm -rf base_dir` wipe. Calling this after such a
  --- wipe re-reads that surviving manifest's `status == "active"` extensions and
  --- reloads each one, reconstructing an identical `base_dir`.
  ---
  --- Ordering fix (the bug this function used to have): settings.json/settings.local.json and
  --- every `.syncprotect`-listed protected path are restored from the staged backup (Phase 4)
  --- BEFORE the load loop runs, not after. Restoring after the loop -- the historical
  --- ordering -- clobbered any settings-fragment merge the loop's own extension loads had just
  --- performed, silently losing newly registered merge-source hook registrations across every
  --- wipe+regenerate cycle. Restoring first means the loop's merges land on top of the restored
  --- base and survive.
  ---
  --- Load-loop simplification: this now delegates directly to `manager.resync_all`, which
  --- force-resyncs (`opts.force = true`, Phase 3) every currently-active extension in
  --- dependency order. Because `force` bypasses `manager.load`'s already-loaded abort, the
  --- historical "reset state to empty, then reload one at a time, re-checking state each
  --- iteration to avoid a spurious already-loaded failure" dance is no longer needed --
  --- `state_mod.mark_loaded` (called by `manager.load` for every extension `resync_all`
  --- processes) unconditionally overwrites `state.extensions[name]`, so no stale entry survives
  --- a force-resync regardless of what the surviving root manifest said going in. `resync_all`
  --- also gives this load loop dependency-order correctness (Kahn's algorithm) that the former
  --- per-extension loop did not have.
  ---
  --- No-op-safe: a missing or empty manifest yields `{ loaded = {}, failed = {} }` with no
  --- error. Each individual extension load is guarded by `manager.load`'s own error return
  --- (surfaced via `resync_all`'s `failed` list), so one failure does not abort the rest.
  --- A single `{ name = "<manifest>", error = ... }` failed entry is returned, before any read,
  --- when `opts.project_dir` resolves inside a source-store extensions tree -- see
  --- `state_mod.resolve_project_dir`.
  --- @param opts table|nil Options: { project_dir = string|nil }
  --- @return table result { loaded = {name, ...}, failed = {{name=, error=}, ...},
  ---   settings_restored = {filename, ...} } -- settings_restored lists which of
  ---   settings.json/settings.local.json/protected-paths were restored from a staged backup
  function manager.regenerate(opts)
    opts = opts or {}
    local result = { loaded = {}, failed = {} }

    local project_dir, project_dir_err = state_mod.resolve_project_dir(opts.project_dir)
    if not project_dir then
      vim.notify(project_dir_err, vim.log.levels.ERROR)
      table.insert(result.failed, { name = "<manifest>", error = project_dir_err })
      return result
    end

    local ok, surviving_state = pcall(state_mod.read, project_dir, config)
    if not ok then
      table.insert(result.failed, { name = "<manifest>", error = tostring(surviving_state) })
      return result
    end

    local active_names = state_mod.list_loaded(surviving_state)
    if #active_names == 0 then
      return result
    end

    -- Restore settings + protected paths BEFORE the load loop (see ordering-fix note above).
    -- No-op-safe when no backup was staged (e.g. regenerate called outside a wipe sequence).
    -- A restore failure is surfaced but does not abort the load loop: base_dir may already be
    -- gone (post-wipe), so refusing to reload the surviving extensions would leave the repo in
    -- a strictly worse state (no base_dir at all) than proceeding without the restored settings.
    local restore_ok, restored = settings_backup.restore(project_dir, config)
    result.settings_restored = restored
    if not restore_ok then
      table.insert(result.failed, {
        name = "<settings-restore>",
        error = "Failed to restore settings backup before regenerate load loop",
      })
    end

    local resync_result = manager.resync_all({ project_dir = project_dir })
    for _, extension_name in ipairs(resync_result.succeeded) do
      table.insert(result.loaded, extension_name)
    end
    for _, failure in ipairs(resync_result.failed) do
      table.insert(result.failed, failure)
    end

    return result
  end

  --- Full destructive wipe+regenerate sequence: snapshot -> `rm -rf base_dir` -> regenerate
  --- (which itself restores the snapshot as the merge base BEFORE re-applying every surviving
  --- extension's settings fragments on top, then clears staging on success -- see
  --- `manager.regenerate`'s ordering-fix note). This is the one place the full six-step sequence
  --- named in the plan's Overview (snapshot -> wipe -> regenerate -> restore-as-merge-base ->
  --- re-apply settings fragments -> clear staging) is wired end to end; `deploy-headless.sh
  --- --wipe` and the picker's `[Regenerate]` entry both call this rather than reimplementing it.
  ---
  --- Refuses to run when the snapshot step reports failure: the refusal is returned to the
  --- caller (never a silent fall-through into the destructive `rm -rf`), so a snapshot failure
  --- leaves `base_dir` completely untouched.
  --- @param opts table|nil Options: { project_dir = string|nil }
  --- @return boolean success False only when the pre-wipe snapshot failed (base_dir untouched
  ---   in that case); true once the wipe has proceeded, even if some extensions subsequently
  ---   failed to reload (see the second return value's `failed` list for those).
  --- @return table|string result The `manager.regenerate` result table on success, or a string
  ---   explaining the refusal when `success` is false (including when `opts.project_dir`
  ---   resolves inside a source-store extensions tree -- see `state_mod.resolve_project_dir` --
  ---   in which case `target_dir` is never computed and no `rm -rf` runs).
  function manager.wipe(opts)
    opts = opts or {}
    local project_dir, project_dir_err = state_mod.resolve_project_dir(opts.project_dir)
    if not project_dir then
      vim.notify(project_dir_err, vim.log.levels.ERROR)
      return false, project_dir_err
    end
    local target_dir = project_dir .. "/" .. config.base_dir

    local protected_paths = loader_mod.load_syncprotect(project_dir, config.base_dir)
    -- pcall-wrapped: settings_backup.backup's underlying helpers (e.g. vim.fn.mkdir via
    -- ensure_directory) can throw rather than return false on some failures (e.g. a path
    -- collision at the staging directory location). Without this wrapper such a failure would
    -- propagate as an uncaught Lua error instead of the clean refusal this function promises --
    -- confirmed empirically by staging a file at the would-be staging directory path and
    -- observing an uncaught `mkdir` error prior to this fix.
    local backup_call_ok, backup_ok = pcall(settings_backup.backup, project_dir, config, protected_paths)
    if not backup_call_ok or not backup_ok then
      local detail = (not backup_call_ok) and (" (" .. tostring(backup_ok) .. ")") or ""
      return false, string.format(
        "Wipe refused: settings/.syncprotect snapshot failed before removing %s -- %s left untouched.%s",
        config.base_dir, config.base_dir, detail
      )
    end

    vim.fn.delete(target_dir, "rf")

    local regen_result = manager.regenerate({ project_dir = project_dir })
    return true, regen_result
  end

  return manager
end

return M
