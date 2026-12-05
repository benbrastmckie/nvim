-- sf1 Sapience chat -- public API
--
-- Opts schema, validation, project-string resolution, command construction,
-- and the lifecycle functions (`setup`/`open`/`close`/`toggle`/`set_position`)
-- for the sf1 terminal-chat integration. Every window call is delegated to
-- the backend in `terminal.lua`.
--
-- This file MUST NOT require anything from the neotex namespace, with one
-- deliberate exception: the backend require immediately below. That is the
-- only line to edit if this directory is ever lifted into a standalone repo.

local M = {}

local backend = require("neotex.plugins.ai.sapience.terminal")

--- @class SapienceStyling
--- @field enabled boolean Proxy sf1 through sf1_proxy.py to insert turn separators
--- @field separator "blank"|"rule"|"none" Separator rendering passed to the proxy

--- @class SapienceDevConfig
--- @field cmd string Executable name used to launch the dev (sf1-dev) variant

--- @class SapienceConfig
--- @field cmd string Executable name used to launch sf1
--- @field position "bottom"|"right"|"left"|"float" Window placement
--- @field size number Fraction in (0, 1], meaningful for split positions only
--- @field project "cwd"|"git"|false|fun():string|nil Project-scoping strategy
--- @field on_open fun()|nil Called immediately before a hidden window is shown
--- @field on_close fun()|nil Called immediately after a visible window is hidden
--- @field styling SapienceStyling Pane-separator proxy configuration
--- @field dev SapienceDevConfig Dev (sf1-dev) variant configuration

---@type SapienceConfig
local config = {
  cmd = "sf1",
  position = "right",
  -- Matches the Claude Code sidebar's own `split_ratio`, so the two AI
  -- surfaces occupy the same screen region at the same width.
  size = 0.40,
  project = "cwd",
  on_open = nil,
  on_close = nil,
  styling = {
    enabled = true,
    separator = "blank",
  },
  dev = {
    cmd = "sf1-dev",
  },
}

local VALID_POSITIONS = { bottom = true, right = true, left = true, float = true }
local VALID_SEPARATORS = { blank = true, rule = true, none = true }

-- Latches the one-shot styling-unavailable warning so a repeated `toggle()` (or any other
-- lifecycle call) never spams the user more than once per session.
local _styling_warned = false

---@param v any
---@return boolean
local function _is_valid_position(v)
  return type(v) == "string" and VALID_POSITIONS[v] == true
end

---@param v any
---@return boolean
local function _is_valid_size(v)
  return type(v) == "number" and v > 0 and v <= 1
end

---@param v any
---@return boolean
local function _is_valid_hook(v)
  return v == nil or type(v) == "function"
end

---@param v any
---@return boolean
local function _is_valid_project(v)
  if v == false then
    return true
  end
  if type(v) == "function" then
    return true
  end
  return v == "cwd" or v == "git"
end

---@param v any
---@return boolean
local function _is_valid_styling(v)
  if type(v) ~= "table" then
    return false
  end
  if type(v.enabled) ~= "boolean" then
    return false
  end
  return type(v.separator) == "string" and VALID_SEPARATORS[v.separator] == true
end

---@param v any
---@return boolean
local function _is_valid_dev(v)
  return type(v) == "table" and type(v.cmd) == "string"
end

--- Derive `sf1_proxy.py`'s absolute path from this file's own source location, never from
--- `vim.fn.stdpath('config')`: a self-relative derivation is what keeps this directory
--- liftable into a standalone repository, the property the module header above and
--- `terminal.lua`'s own header both already state.
---@return string path
local function _proxy_path()
  local source = debug.getinfo(1, "S").source
  local dir = vim.fn.fnamemodify(source:gsub("^@", ""), ":h")
  return dir .. "/sf1_proxy.py"
end

--- Warn once per session that styling was requested but is unavailable, naming which
--- precondition failed. A no-op after the first call.
---@param reason string
local function _warn_styling_unavailable(reason)
  if _styling_warned then
    return
  end
  _styling_warned = true
  vim.notify(
    "sf1: styling requested but unavailable (" .. reason .. "); falling back to unstyled sf1",
    vim.log.levels.WARN
  )
end

--- Resolve the configured `project` strategy into a project-name string.
---@return string|nil project_name
local function _resolve_project()
  local project = config.project

  if project == false then
    return nil
  end

  if type(project) == "function" then
    local ok, result = pcall(project)
    if ok and type(result) == "string" and result ~= "" then
      return result
    end
    return nil
  end

  if project == "cwd" then
    return vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
  end

  if project == "git" then
    local root = vim.fn.system("git rev-parse --show-toplevel 2>/dev/null"):gsub("\n", "")
    if root == "" then
      -- Not inside a git repository; fall back to the cwd derivation.
      return vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
    end
    return vim.fn.fnamemodify(root, ":t")
  end

  return nil
end

--- Build the full command string for a variant.
---
--- The dev variant (`sf1-dev`, the OpenCode TUI) is returned bare: no
--- `--project` scoping (it resolves its project from the process's working
--- directory, per `sf1.ts`'s `process.cwd()` read) and never proxied (the
--- proxy inserts turn separators meaningful only to the release REPL's
--- line-based stdout, not to a full-screen TUI).
---@param variant "release"|"dev"|nil Defaults to "release"
---@return string command
local function _command(variant)
  if variant == "dev" then
    return config.dev.cmd
  end

  local name = _resolve_project()
  local sf1_cmd = config.cmd
  if name ~= nil then
    sf1_cmd = sf1_cmd .. " --project " .. vim.fn.shellescape(name)
  end

  if not config.styling.enabled then
    return sf1_cmd
  end

  local proxy_path = _proxy_path()
  if vim.fn.filereadable(proxy_path) == 0 then
    _warn_styling_unavailable("sf1_proxy.py not found at " .. proxy_path)
    return sf1_cmd
  end
  if vim.fn.executable("python3") == 0 then
    _warn_styling_unavailable("python3 not found on PATH")
    return sf1_cmd
  end

  return "python3 "
    .. vim.fn.shellescape(proxy_path)
    .. " --separator "
    .. config.styling.separator
    .. " -- "
    .. sf1_cmd
end

--- Ordered list of the two launchable variants, each carrying its picker
--- label, its identifying value, and its command -- the single source the
--- picker and the specs both read, rather than duplicating the label
--- strings at each call site.
---@return { label: string, value: "release"|"dev", command: string }[] variants
local function _variants()
  return {
    { label = "SF-1 release", value = "release", command = _command("release") },
    { label = "SF-1 dev", value = "dev", command = _command("dev") },
  }
end

--- Report whether a variant's terminal currently exists (running or hidden).
---@param variant "release"|"dev"
---@return boolean exists
local function _exists(variant)
  return backend.find(_command(variant)) ~= nil
end

--- Report whether a variant's terminal window is currently displayed.
---@param variant "release"|"dev"
---@return boolean shown
local function _shown(variant)
  return backend.visible(_command(variant))
end

--- Report whether the dev variant's executable is on PATH.
---@return boolean available
local function _dev_available()
  return vim.fn.executable(config.dev.cmd) == 1
end

--- The other variant, for mutual-exclusion purposes.
---@param variant "release"|"dev"
---@return "release"|"dev" sibling
local function _sibling(variant)
  if variant == "dev" then
    return "release"
  end
  return "dev"
end

--- Configure the sf1 integration. Safe to call with no arguments.
---@param opts SapienceConfig|table|nil
function M.setup(opts)
  opts = opts or {}
  config = vim.tbl_deep_extend("force", config, opts)

  vim.validate("cmd", config.cmd, "string")
  vim.validate(
    "position",
    config.position,
    _is_valid_position,
    'one of "bottom", "right", "left", "float"'
  )
  vim.validate("size", config.size, _is_valid_size, "a number in (0, 1]")
  vim.validate(
    "project",
    config.project,
    _is_valid_project,
    '"cwd", "git", false, or a function'
  )
  vim.validate("on_open", config.on_open, _is_valid_hook, "a function or nil")
  vim.validate("on_close", config.on_close, _is_valid_hook, "a function or nil")
  vim.validate(
    "styling",
    config.styling,
    _is_valid_styling,
    'a table with enabled:boolean and separator one of "blank", "rule", "none"'
  )
  vim.validate("dev", config.dev, _is_valid_dev, "a table with cmd:string")
end

--- Run one of the two lifecycle hooks, if configured. A hook that errors
--- warns rather than propagating: a misbehaving host-side callback must never
--- prevent the window itself from opening or closing.
---@param name "on_open"|"on_close"
local function _run_hook(name)
  local hook = config[name]
  if type(hook) ~= "function" then
    return
  end
  local ok, err = pcall(hook)
  if not ok then
    vim.notify("sf1: " .. name .. " hook failed: " .. tostring(err), vim.log.levels.WARN)
  end
end

--- Open (or re-focus) one variant's terminal window, enforcing mutual
--- exclusion and the `on_open` hook.
---
--- Hides the sibling variant first (via the job-preserving `backend.hide`)
--- if it is currently shown, then runs `on_open` only when this variant is
--- not already visible, then shows it. This is the single code path that
--- satisfies both "`on_open` applies to both variants" and "the two
--- variants never share the sidebar at once".
---@param variant "release"|"dev"
local function _open_variant(variant)
  local sibling = _sibling(variant)
  if _shown(sibling) then
    backend.hide(_command(sibling))
  end
  if not _shown(variant) then
    _run_hook("on_open")
  end
  backend.show(_command(variant), config.position, config.size)
end

--- Toggle one variant's terminal window, going through the job-preserving
--- hide path rather than a destructive close when it is already shown.
---@param variant "release"|"dev"
local function _toggle_variant(variant)
  if _shown(variant) then
    _run_hook("on_close")
    backend.hide(_command(variant))
  else
    _open_variant(variant)
  end
end

--- Report whether a variant's window is currently displayed.
---@param variant "release"|"dev"|nil Defaults to "release"
---@return boolean visible
function M.is_visible(variant)
  return backend.visible(_command(variant))
end

--- Open (or re-focus) a variant's terminal window, enforcing mutual
--- exclusion with its sibling (see `_open_variant`).
---@param variant "release"|"dev"|nil Defaults to "release"
function M.open(variant)
  _open_variant(variant or "release")
end

--- Close a variant's terminal window, if one is open.
---@param variant "release"|"dev"|nil Defaults to "release"
function M.close(variant)
  local cmd = _command(variant)
  local was_visible = backend.visible(cmd)
  backend.close(cmd)
  if was_visible then
    _run_hook("on_close")
  end
end

--- Show a picker between the two SF-1 variants, in the style of
--- `ai-tool-picker.lua`'s stage one `vim.ui.select` picker.
---
--- When the dev variant is unavailable (`sf1-dev` not executable), its entry
--- is kept rather than omitted, with the reason appended to its label;
--- selecting it warns and returns without spawning anything.
function M.show_picker()
  local dev_ok = _dev_available()
  local items = _variants()
  for _, item in ipairs(items) do
    if item.value == "dev" and not dev_ok then
      item.label = item.label .. " (unavailable: " .. config.dev.cmd .. " is not executable)"
    end
  end

  vim.ui.select(items, {
    prompt = "Select SF-1 variant:",
    format_item = function(item)
      return item.label
    end,
  }, function(choice)
    if not choice then
      return
    end
    if choice.value == "dev" and not dev_ok then
      vim.notify(
        "sf1: dev variant unavailable (" .. config.dev.cmd .. " is not executable)",
        vim.log.levels.WARN
      )
      return
    end
    _open_variant(choice.value)
  end)
end

--- Toggle SF-1 visibility, pickering only when which variant to act on is
--- not already implied by what currently exists.
---
--- Resolution order: exactly one variant has an existing terminal -> toggle
--- that one, no picker; neither variant has one -> show the picker; both
--- exist and one is shown -> hide it (job-preserving); both exist and
--- neither is shown -> show the picker so the user chooses which to
--- re-show.
function M.toggle()
  local release_exists = _exists("release")
  local dev_exists = _exists("dev")

  if release_exists ~= dev_exists then
    _toggle_variant(release_exists and "release" or "dev")
    return
  end

  if not release_exists then
    -- Neither variant has an existing terminal.
    M.show_picker()
    return
  end

  -- Both variants exist.
  if _shown("release") then
    _toggle_variant("release")
    return
  end
  if _shown("dev") then
    _toggle_variant("dev")
    return
  end
  M.show_picker()
end

--- Change the sf1 window's position, re-placing a live window immediately
--- without restarting its REPL.
---@param pos "bottom"|"right"|"left"|"float"
---@param variant "release"|"dev"|nil Defaults to "release"
function M.set_position(pos, variant)
  vim.validate(
    "pos",
    pos,
    _is_valid_position,
    'one of "bottom", "right", "left", "float"'
  )
  config.position = pos

  local cmd = _command(variant)
  if backend.find(cmd) then
    backend.reposition(cmd, config.position, config.size)
  end
end

return M
