-- SF-1 agent system dashboard -- a read-only view of the per-repository
-- goal / milestone / task model.
--
-- THIS MODULE IS A READER. It performs no write of any kind: it never mutates
-- a `specs/state.json`, never creates or transitions a task, and never
-- dispatches anything. The property is asserted mechanically in
-- `dashboard_spec.lua` (source-level absence of every write call, plus an
-- mtime comparison across every registry-returned state file around a full
-- pass), not merely stated here.
--
-- Both data sources are INJECTED (`opts.list_repos`, `opts.read_state`) so
-- this file requires nothing from the `neotex` namespace and the directory
-- stays liftable into a standalone repository unchanged. The host wiring that
-- supplies the real registry lives in `sapience-plugin.lua`. The in-module
-- defaults below reach the filesystem through `vim.*` only.
--
-- NOT the startup dashboard. `lua/neotex/plugins/tools/snacks/dashboard.lua`
-- is an unrelated module in a different namespace; a grep for "dashboard.lua"
-- finds both.
--
-- Layering is deliberate and load-bearing for the specs:
--   `collect(opts)`      -- normalization; the only layer that reads anything
--   `build_lines(model)` -- pure; table in, string array out, no `vim.api`
--   `open(opts)`         -- the only layer that touches a window

local M = {}

-- Status values are passed through verbatim rather than mapped: the vocabulary
-- measured across repositories is wider than any local enum, and an unknown
-- value must render as itself rather than be dropped or normalized away.

--- Is `value` a real table? JSON `null` decodes to `vim.NIL` userdata, for
--- which `if value then` is TRUE and `value ~= nil` is TRUE, so neither is a
--- safe guard. Every container check in this module goes through here.
---@param value any
---@return boolean
local function is_table(value)
  return type(value) == "table"
end

--- Return `value` when it is a real table, otherwise an empty table. Lets a
--- caller `ipairs`/`pairs` an absent, null, or wrongly-typed container without
--- a branch at every use site.
---@param value any
---@return table
local function tbl(value)
  if is_table(value) then
    return value
  end
  return {}
end

--- Is `value` a non-empty string?
---@param value any
---@return boolean
local function is_str(value)
  return type(value) == "string" and value ~= ""
end

--- Coerce an id of unknown type to a display string. Milestone and batch ids
--- are arbitrary strings cross-repository -- no `M<digits>` shape is assumed
--- and no numeric sort is applied anywhere in this module.
---@param value any
---@return string|nil
local function id_str(value)
  if is_str(value) then
    return value
  end
  if type(value) == "number" then
    return tostring(value)
  end
  return nil
end

--- Default `read_state`: decode `<project_dir>/specs/state.json`.
---
--- `luanil = { object = true }` turns a JSON `null` OBJECT VALUE into a real
--- absent key rather than `vim.NIL`. `luanil.array` is deliberately NOT set:
--- it would collapse a null array element and silently shorten arrays.
--- Returns `nil` on anything unreadable or undecodable -- the caller renders
--- that repository as unreadable rather than erroring.
---@param project_dir string
---@return table|nil state
local function default_read_state(project_dir)
  local path = project_dir .. "/specs/state.json"
  if vim.fn.filereadable(path) ~= 1 then
    return nil
  end
  local ok, decoded = pcall(function()
    local raw = table.concat(vim.fn.readfile(path), "\n")
    return vim.json.decode(raw, { luanil = { object = true } })
  end)
  if not ok or not is_table(decoded) then
    return nil
  end
  return decoded
end

--- Default `list_repos`: just this repository, derived from the working
--- directory. The real multi-repository registry is injected by the host (see
--- the header): this default keeps the module runnable standalone.
---@return table rows
local function default_list_repos()
  return { { project_dir = vim.fn.getcwd() } }
end

--- Short display label for a repository directory.
---@param project_dir string
---@return string
local function repo_label(project_dir)
  local tail = project_dir:match("([^/]+)/?$")
  return tail or project_dir
end

--- Normalize one task entry from `active_projects`.
---
--- `title` is absent for the majority of entries outside this repository, so
--- `project_name` is the majority-path label fallback, not an edge case. An
--- ABSENT `dependencies` and an EMPTY `dependencies` both normalize to "no
--- edges" -- the distinction exists in the data but has no rendering
--- consequence here.
---@param entry table
---@return table task
local function normalize_task(entry)
  local deps = {}
  for _, dep in ipairs(tbl(entry.dependencies)) do
    local as_id = id_str(dep)
    if as_id then
      table.insert(deps, as_id)
    end
  end

  local number = entry.project_number
  local label = entry.title
  if not is_str(label) then
    label = entry.project_name
  end
  if not is_str(label) then
    label = id_str(number) or "(unnamed)"
  end

  return {
    number = number,
    id = id_str(number),
    label = label,
    status = is_str(entry.status) and entry.status or "unknown",
    dependencies = deps,
  }
end

--- Normalize one milestone entry from `roadmap_milestones`.
---
--- Member task ids are collected from every batch; a member absent from
--- `active_projects` is kept as its bare id rather than dropped (the sibling
--- archive is the only resolver and it is read lazily, on expand, never here).
---@param entry any
---@return table|nil milestone
local function normalize_milestone(entry)
  if is_str(entry) then
    return { id = nil, title = entry, members = {} }
  end
  if not is_table(entry) then
    return nil
  end

  local members = {}
  local seen = {}
  for _, batch in ipairs(tbl(entry.batches)) do
    for _, task_id in ipairs(tbl(is_table(batch) and batch.task_ids or nil)) do
      local as_id = id_str(task_id)
      if as_id and not seen[as_id] then
        seen[as_id] = true
        table.insert(members, as_id)
      end
    end
  end

  local progress = tbl(entry.progress)

  return {
    id = id_str(entry.id),
    title = is_str(entry.title) and entry.title or (id_str(entry.id) or "(untitled milestone)"),
    status = is_str(progress.status) and progress.status or nil,
    members = members,
  }
end

--- Normalize one goal entry from `primary_goals`.
---
--- Two measured shapes are admitted: a flat prose string (the majority of the
--- goal-bearing population) and a structured object carrying
--- `id`/`title`/`aim`/`gate`/`milestone_ids`. A prose goal links no milestones,
--- so milestones render as a sibling list rather than nested beneath it.
---
--- `maturity` is rendered when found and its line omitted when absent. This
--- module deliberately does not DERIVE maturity: `milestone-maturity-lib.sh`
--- is that rule's one home.
---@param entry any
---@return table|nil goal
local function normalize_goal(entry)
  if is_str(entry) then
    return { id = nil, title = entry, prose = true, milestone_ids = {} }
  end
  if not is_table(entry) then
    return nil
  end

  local milestone_ids = {}
  for _, mid in ipairs(tbl(entry.milestone_ids)) do
    local as_id = id_str(mid)
    if as_id then
      table.insert(milestone_ids, as_id)
    end
  end

  local title = entry.title
  if not is_str(title) then
    title = entry.aim
  end
  if not is_str(title) then
    title = id_str(entry.id) or "(untitled goal)"
  end

  return {
    id = id_str(entry.id),
    title = title,
    prose = false,
    gate = is_str(entry.gate) and entry.gate or nil,
    maturity = is_str(entry.maturity) and entry.maturity or id_str(entry.maturity),
    milestone_ids = milestone_ids,
  }
end

--- Normalize one repository's decoded state into the dashboard's model shape.
---@param project_dir string
---@param state table
---@return table repo
local function normalize_repo(project_dir, state)
  local goals = {}
  for _, entry in ipairs(tbl(state.primary_goals)) do
    local goal = normalize_goal(entry)
    if goal then
      table.insert(goals, goal)
    end
  end

  local milestones = {}
  local by_id = {}
  for _, entry in ipairs(tbl(state.roadmap_milestones)) do
    local milestone = normalize_milestone(entry)
    if milestone then
      table.insert(milestones, milestone)
      if milestone.id then
        by_id[milestone.id] = milestone
      end
    end
  end

  local tasks = {}
  local tasks_by_id = {}
  for _, entry in ipairs(tbl(state.active_projects)) do
    if is_table(entry) then
      local task = normalize_task(entry)
      table.insert(tasks, task)
      if task.id then
        tasks_by_id[task.id] = task
      end
    end
  end

  -- Nest milestones under goals ONLY where `milestone_ids` links them. A
  -- milestone claimed by no goal, and every milestone in the prose-goal and
  -- no-goal cases, stays in `unlinked_milestones` and renders as a sibling
  -- list.
  local claimed = {}
  for _, goal in ipairs(goals) do
    goal.milestones = {}
    for _, mid in ipairs(goal.milestone_ids) do
      local milestone = by_id[mid]
      if milestone then
        claimed[mid] = true
        table.insert(goal.milestones, milestone)
      else
        table.insert(goal.milestones, { id = mid, title = mid, members = {}, dangling = true })
      end
    end
  end

  local unlinked = {}
  for _, milestone in ipairs(milestones) do
    if not (milestone.id and claimed[milestone.id]) then
      table.insert(unlinked, milestone)
    end
  end

  return {
    project_dir = project_dir,
    label = repo_label(project_dir),
    readable = true,
    goals = goals,
    milestones = milestones,
    unlinked_milestones = unlinked,
    tasks = tasks,
    tasks_by_id = tasks_by_id,
  }
end

--- Build the normalized per-repository model.
---
--- One entry per `project_dir` the registry returns, in registry order. A
--- repository whose `read_state` returns `nil` becomes an entry flagged
--- `readable = false` -- never a dropped entry and never an error.
---@param opts table|nil { list_repos: fun():table, read_state: fun(string):table|nil }
---@return table model { repos = { ... } }
function M.collect(opts)
  opts = opts or {}
  local list_repos = opts.list_repos or default_list_repos
  local read_state = opts.read_state or default_read_state

  local repos = {}
  local ok_list, rows = pcall(list_repos)
  if not ok_list or not is_table(rows) then
    rows = {}
  end

  for _, row in ipairs(rows) do
    local project_dir = is_table(row) and row.project_dir or row
    if is_str(project_dir) then
      local ok_state, state = pcall(read_state, project_dir)
      if ok_state and is_table(state) then
        table.insert(repos, normalize_repo(project_dir, state))
      else
        table.insert(repos, {
          project_dir = project_dir,
          label = repo_label(project_dir),
          readable = false,
          goals = {},
          milestones = {},
          unlinked_milestones = {},
          tasks = {},
          tasks_by_id = {},
        })
      end
    end
  end

  return { repos = repos }
end

--- Render one task line, with its dependency edges as an INLINE suffix.
---
--- Edges are a suffix on the task's own line, never separate lines: the
--- measured edge count across this repository's tasks exceeds the task count
--- several times over, and separate lines make the expanded view unusable.
---@param task table
---@param indent string
---@return string
local function task_line(task, indent)
  local head = indent .. "- "
  if task.id then
    head = head .. "#" .. task.id .. " "
  end
  head = head .. task.label .. "  [" .. task.status .. "]"
  if #task.dependencies > 0 then
    head = head .. "  <- " .. table.concat(task.dependencies, ", ")
  end
  return head
end

--- Append each member of a milestone, resolved against the repository's tasks
--- where possible and rendered as its bare id where not.
---@param lines string[]
---@param milestone table
---@param repo table
---@param indent string
local function append_members(lines, milestone, repo, indent)
  for _, member in ipairs(milestone.members) do
    local task = repo.tasks_by_id[member]
    if task then
      table.insert(lines, task_line(task, indent))
    else
      local resolved = repo.resolved_members and repo.resolved_members[member]
      if resolved then
        table.insert(lines, task_line(resolved, indent))
      else
        table.insert(lines, indent .. "- #" .. member)
      end
    end
  end
end

--- Render one milestone and its members.
---@param lines string[]
---@param milestone table
---@param repo table
---@param indent string
local function append_milestone(lines, milestone, repo, indent)
  local head = indent .. "* "
  if milestone.id then
    head = head .. milestone.id .. ": "
  end
  head = head .. milestone.title
  if milestone.status then
    head = head .. "  [" .. milestone.status .. "]"
  end
  table.insert(lines, head)
  append_members(lines, milestone, repo, indent .. "  ")
end

--- Render one repository's expanded body.
---@param lines string[]
---@param repo table
local function append_repo_body(lines, repo)
  if not repo.readable then
    table.insert(lines, "  (no readable specs/state.json)")
    return
  end

  if #repo.goals > 0 then
    table.insert(lines, "  Goals:")
    for _, goal in ipairs(repo.goals) do
      local head = "  # "
      if goal.id then
        head = head .. goal.id .. ": "
      end
      table.insert(lines, head .. goal.title)
      if goal.maturity then
        table.insert(lines, "      maturity: " .. goal.maturity)
      end
      if goal.gate then
        table.insert(lines, "      gate: " .. goal.gate)
      end
      for _, milestone in ipairs(tbl(goal.milestones)) do
        append_milestone(lines, milestone, repo, "    ")
      end
    end
  else
    table.insert(lines, "  Goals: (none declared)")
  end

  local siblings = repo.unlinked_milestones
  if #siblings > 0 then
    table.insert(lines, "  Milestones:")
    for _, milestone in ipairs(siblings) do
      append_milestone(lines, milestone, repo, "    ")
    end
  end

  -- Tasks claimed by no milestone still belong to the repository and are
  -- listed so the view is complete rather than milestone-shaped only.
  local claimed = {}
  for _, milestone in ipairs(repo.milestones) do
    for _, member in ipairs(milestone.members) do
      claimed[member] = true
    end
  end
  for _, goal in ipairs(repo.goals) do
    for _, milestone in ipairs(tbl(goal.milestones)) do
      for _, member in ipairs(milestone.members) do
        claimed[member] = true
      end
    end
  end

  local loose = {}
  for _, task in ipairs(repo.tasks) do
    if not (task.id and claimed[task.id]) then
      table.insert(loose, task)
    end
  end
  if #loose > 0 then
    table.insert(lines, "  Tasks (no milestone):")
    for _, task in ipairs(loose) do
      table.insert(lines, task_line(task, "    "))
    end
  end
end

--- Render the model as a string array. PURE: no `vim.api` call, no window, no
--- filesystem access. A repository whose `collapsed` flag is set contributes
--- its header line only.
---@param model table
---@return string[] lines
function M.build_lines(model)
  local lines = { "SF-1 agent system dashboard", "" }
  local repos = tbl(is_table(model) and model.repos or nil)

  if #repos == 0 then
    table.insert(lines, "(no tracked repositories)")
    return lines
  end

  for index, repo in ipairs(repos) do
    local marker = repo.collapsed and "+" or "-"
    local counts = string.format(
      "%d goals, %d milestones, %d tasks",
      #tbl(repo.goals),
      #tbl(repo.milestones),
      #tbl(repo.tasks)
    )
    if not repo.readable then
      counts = "unreadable"
    end
    table.insert(lines, string.format("[%s] %s  (%s)", marker, repo.label, counts))
    if not repo.collapsed then
      append_repo_body(lines, repo)
    end
    if index < #repos then
      table.insert(lines, "")
    end
  end

  return lines
end

return M
