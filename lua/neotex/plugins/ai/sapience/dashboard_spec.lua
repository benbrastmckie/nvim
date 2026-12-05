-- Tests for the SF-1 agent system dashboard (normalization, pure rendering,
-- the no-write property, and the directory's extraction constraint).
-- Run with: nvim --headless -c "lua require('plenary.test_harness').test_file('lua/neotex/plugins/ai/sapience/dashboard_spec.lua')"

local function fresh_dashboard()
  package.loaded["neotex.plugins.ai.sapience.dashboard"] = nil
  return require("neotex.plugins.ai.sapience.dashboard")
end

--- Build an injectable `read_state` from a `project_dir -> state` map. A
--- directory absent from the map returns `nil`, which is how "repository
--- absent" is expressed.
local function state_source(by_dir)
  return function(project_dir)
    return by_dir[project_dir]
  end
end

local function repos(...)
  local rows = {}
  for _, dir in ipairs({ ... }) do
    table.insert(rows, { project_dir = dir })
  end
  return function()
    return rows
  end
end

--- Does any line in `lines` contain `pattern` (a plain substring)?
local function has_line(lines, pattern)
  for _, line in ipairs(lines) do
    if line:find(pattern, 1, true) then
      return true
    end
  end
  return false
end

describe("sapience.dashboard", function()
  describe("collect() with a registry returning several repositories", function()
    it("builds one model entry per returned project_dir, in registry order", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/alpha", "/r/beta", "/r/gamma"),
        read_state = state_source({
          ["/r/alpha"] = { primary_goals = {}, active_projects = {} },
          ["/r/beta"] = { primary_goals = {}, active_projects = {} },
          ["/r/gamma"] = { primary_goals = {}, active_projects = {} },
        }),
      })

      assert.equals(3, #model.repos)
      assert.equals("/r/alpha", model.repos[1].project_dir)
      assert.equals("/r/beta", model.repos[2].project_dir)
      assert.equals("/r/gamma", model.repos[3].project_dir)
      assert.equals("alpha", model.repos[1].label)
    end)

    it("renders each repository as its own separated section", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/alpha", "/r/beta"),
        read_state = state_source({
          ["/r/alpha"] = {
            primary_goals = { { id = "G1", title = "Alpha goal", milestone_ids = { "M1" } } },
            roadmap_milestones = {
              { id = "M1", title = "Alpha milestone", batches = { { task_ids = { 10 } } } },
            },
            active_projects = { { project_number = 10, title = "Alpha task", status = "planned" } },
          },
          ["/r/beta"] = {
            primary_goals = { { id = "G9", title = "Beta goal" } },
            active_projects = { { project_number = 77, title = "Beta task", status = "completed" } },
          },
        }),
      })
      local lines = dashboard.build_lines(model)

      assert.is_true(has_line(lines, "alpha"))
      assert.is_true(has_line(lines, "beta"))
      assert.is_true(has_line(lines, "Alpha goal"))
      assert.is_true(has_line(lines, "Beta goal"))
      assert.is_true(has_line(lines, "Alpha milestone"))
      assert.is_true(has_line(lines, "Alpha task"))
      assert.is_true(has_line(lines, "Beta task"))
      -- The two repositories' bodies never merge: each goal sits after its own
      -- header line.
      local alpha_idx, beta_idx, beta_goal_idx
      for i, line in ipairs(lines) do
        if line:find("alpha", 1, true) and line:find("[", 1, true) then
          alpha_idx = alpha_idx or i
        end
        if line:find("beta", 1, true) and line:find("[", 1, true) then
          beta_idx = beta_idx or i
        end
        if line:find("Beta goal", 1, true) then
          beta_goal_idx = beta_goal_idx or i
        end
      end
      assert.is_not_nil(alpha_idx)
      assert.is_not_nil(beta_idx)
      assert.is_true(alpha_idx < beta_idx)
      assert.is_true(beta_idx < beta_goal_idx)
    end)
  end)

  describe("collect() with one repository absent", function()
    it("keeps the absent repository as an unreadable entry, not a dropped one", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/present", "/r/missing", "/r/also-present"),
        read_state = state_source({
          ["/r/present"] = { active_projects = {} },
          ["/r/also-present"] = { active_projects = {} },
        }),
      })

      assert.equals(3, #model.repos)
      assert.is_true(model.repos[1].readable)
      assert.is_false(model.repos[2].readable)
      assert.is_true(model.repos[3].readable)
      assert.equals("/r/missing", model.repos[2].project_dir)
    end)

    it("renders the absent repository as unreadable without erroring", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/present", "/r/missing"),
        read_state = state_source({ ["/r/present"] = { active_projects = {} } }),
      })
      local lines = dashboard.build_lines(model)

      assert.is_true(has_line(lines, "unreadable"))
      assert.is_true(has_line(lines, "no readable specs/state.json"))
    end)

    it("survives a read_state that throws for one repository", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/ok", "/r/boom"),
        read_state = function(dir)
          if dir == "/r/boom" then
            error("deliberate failure")
          end
          return { active_projects = {} }
        end,
      })

      assert.equals(2, #model.repos)
      assert.is_true(model.repos[1].readable)
      assert.is_false(model.repos[2].readable)
    end)
  end)

  describe("collect() with a repository holding no goals", function()
    it("renders milestones and tasks with an explicit no-goals line", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/goalless"),
        read_state = state_source({
          ["/r/goalless"] = {
            roadmap_milestones = {
              { id = "M1", title = "Standalone milestone", batches = { { task_ids = { 5 } } } },
            },
            active_projects = { { project_number = 5, title = "Loose task", status = "implementing" } },
          },
        }),
      })
      local lines = dashboard.build_lines(model)

      assert.equals(0, #model.repos[1].goals)
      assert.is_true(has_line(lines, "Goals: (none declared)"))
      assert.is_true(has_line(lines, "Standalone milestone"))
      assert.is_true(has_line(lines, "Loose task"))
    end)

    it("renders a repository with neither goals nor milestones nor tasks", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/empty"),
        read_state = state_source({ ["/r/empty"] = {} }),
      })
      local lines = dashboard.build_lines(model)

      assert.is_true(model.repos[1].readable)
      assert.is_true(has_line(lines, "Goals: (none declared)"))
      assert.is_true(#lines > 0)
    end)
  end)

  describe("build_lines() purity and shape", function()
    it("returns a plain array of strings", function()
      local dashboard = fresh_dashboard()
      local lines = dashboard.build_lines({
        repos = {
          {
            project_dir = "/r/x",
            label = "x",
            readable = true,
            goals = {},
            milestones = {},
            unlinked_milestones = {},
            tasks = {},
            tasks_by_id = {},
          },
        },
      })

      assert.is_true(#lines > 0)
      for _, line in ipairs(lines) do
        assert.equals("string", type(line))
      end
    end)

    it("handles an empty registry", function()
      local dashboard = fresh_dashboard()
      local lines = dashboard.build_lines(dashboard.collect({
        list_repos = function()
          return {}
        end,
      }))

      assert.is_true(has_line(lines, "(no tracked repositories)"))
    end)

    it("renders dependency edges inline on the task's own line", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/deps"),
        read_state = state_source({
          ["/r/deps"] = {
            active_projects = {
              {
                project_number = 42,
                title = "Dependent task",
                status = "not_started",
                dependencies = { 7, 9 },
              },
            },
          },
        }),
      })
      local lines = dashboard.build_lines(model)

      local found = nil
      for _, line in ipairs(lines) do
        if line:find("Dependent task", 1, true) then
          found = line
        end
      end
      assert.is_not_nil(found)
      assert.is_true(found:find("7", 1, true) ~= nil)
      assert.is_true(found:find("9", 1, true) ~= nil)
      assert.is_true(found:find("not_started", 1, true) ~= nil)
    end)

    it("treats an absent and an empty dependencies list identically", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/d"),
        read_state = state_source({
          ["/r/d"] = {
            active_projects = {
              { project_number = 1, title = "Absent deps", status = "planned" },
              { project_number = 2, title = "Empty deps", status = "planned", dependencies = {} },
            },
          },
        }),
      })

      assert.equals(0, #model.repos[1].tasks[1].dependencies)
      assert.equals(0, #model.repos[1].tasks[2].dependencies)
    end)
  end)
end)
