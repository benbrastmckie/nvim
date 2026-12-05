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

  -- Every scenario below comes from a shape MEASURED in another repository, not
  -- from invention. This repository is the single structured-goal outlier with
  -- near-complete `title` coverage -- the least representative sample
  -- available -- so a renderer written against it alone silently breaks on the
  -- others.
  describe("measured cross-repository divergences", function()
    it("renders a primary_goals that is a flat array of prose strings", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/prose"),
        read_state = state_source({
          ["/r/prose"] = {
            primary_goals = {
              "Ship the thing that matters",
              "Delete the surfaces nobody uses",
            },
            roadmap_milestones = {
              { id = "M1", title = "Sibling milestone", batches = { { task_ids = { 3 } } } },
            },
            active_projects = { { project_number = 3, title = "Prose-repo task", status = "planned" } },
          },
        }),
      })
      local repo = model.repos[1]
      local lines = dashboard.build_lines(model)

      assert.equals(2, #repo.goals)
      assert.is_true(repo.goals[1].prose)
      assert.equals("Ship the thing that matters", repo.goals[1].title)
      -- No milestone nesting is attempted under a prose goal: the milestone
      -- stays a sibling.
      assert.equals(0, #repo.goals[1].milestones)
      assert.equals(1, #repo.unlinked_milestones)
      assert.is_true(has_line(lines, "Ship the thing that matters"))
      assert.is_true(has_line(lines, "Delete the surfaces nobody uses"))
      assert.is_true(has_line(lines, "Sibling milestone"))
    end)

    it("falls back to project_name when a task has no title", function()
      -- The MAJORITY path outside this repository, not an edge case: `title` is
      -- absent for every measured entry in some repositories.
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/notitle"),
        read_state = state_source({
          ["/r/notitle"] = {
            active_projects = {
              { project_number = 12, project_name = "fix_the_parser_bug", status = "completed" },
            },
          },
        }),
      })
      local lines = dashboard.build_lines(model)

      assert.equals("fix_the_parser_bug", model.repos[1].tasks[1].label)
      assert.is_true(has_line(lines, "fix_the_parser_bug"))
    end)

    it("falls back to the bare number when neither title nor project_name exists", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/bare"),
        read_state = state_source({
          ["/r/bare"] = { active_projects = { { project_number = 99, status = "planned" } } },
        }),
      })

      assert.equals("99", model.repos[1].tasks[1].label)
    end)

    it("renders a dangling milestone member as its bare id", function()
      -- The sibling `specs/archive/state.json` is the only resolver for a
      -- member absent from `active_projects`, and it is read lazily on expand
      -- (never at open), so the unresolved member renders as its id.
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/dangle"),
        read_state = state_source({
          ["/r/dangle"] = {
            primary_goals = { { id = "G1", title = "A goal", milestone_ids = { "M1" } } },
            roadmap_milestones = {
              { id = "M1", title = "Has a dangling member", batches = { { task_ids = { 404, 7 } } } },
            },
            active_projects = { { project_number = 7, title = "Live member", status = "planned" } },
          },
        }),
      })
      local lines = dashboard.build_lines(model)

      assert.is_true(has_line(lines, "Live member"))
      assert.is_true(has_line(lines, "#404"))
      -- Rendered, not dropped, and nothing errored.
      local dangling_line = nil
      for _, line in ipairs(lines) do
        if line:find("#404", 1, true) then
          dangling_line = line
        end
      end
      assert.is_not_nil(dangling_line)
    end)

    it("renders a milestone whose goal reference names no existing milestone", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/ghost"),
        read_state = state_source({
          ["/r/ghost"] = {
            primary_goals = { { id = "G1", title = "Claims a ghost", milestone_ids = { "M99" } } },
            roadmap_milestones = {},
            active_projects = {},
          },
        }),
      })
      local lines = dashboard.build_lines(model)

      assert.equals(1, #model.repos[1].goals[1].milestones)
      assert.is_true(model.repos[1].goals[1].milestones[1].dangling)
      assert.is_true(has_line(lines, "M99"))
    end)

    it("treats a JSON null primary_goals correctly in both halves", function()
      local dashboard = fresh_dashboard()

      -- Half one: the decode contract. `luanil = { object = true }` turns the
      -- null into a real absent key. WITHOUT it the value is `vim.NIL`
      -- userdata, for which `if x then` is TRUE -- which is exactly the trap
      -- the module's `type(x) == "table"` guard exists to avoid.
      local raw = '{"primary_goals":null,"active_projects":[]}'
      local guarded = vim.json.decode(raw, { luanil = { object = true } })
      assert.is_nil(guarded.primary_goals)

      local unguarded = vim.json.decode(raw)
      assert.is_not_nil(unguarded.primary_goals)
      assert.equals(vim.NIL, unguarded.primary_goals)
      assert.is_true(unguarded.primary_goals and true or false)

      -- Half two: a model built from a raw table whose `primary_goals` is
      -- `vim.NIL` still renders. Truthiness would have passed the userdata
      -- straight into `ipairs`; the type guard is what protects it.
      local model = dashboard.collect({
        list_repos = repos("/r/null"),
        read_state = state_source({
          ["/r/null"] = {
            primary_goals = vim.NIL,
            roadmap_milestones = vim.NIL,
            active_projects = { { project_number = 1, title = "Still here", status = "planned" } },
          },
        }),
      })
      local lines = dashboard.build_lines(model)

      assert.equals(0, #model.repos[1].goals)
      assert.equals(0, #model.repos[1].milestones)
      assert.is_true(has_line(lines, "Still here"))
    end)

    it("tolerates a vim.NIL dependencies list on a task", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/nildeps"),
        read_state = state_source({
          ["/r/nildeps"] = {
            active_projects = {
              { project_number = 5, title = "Null deps", status = "planned", dependencies = vim.NIL },
            },
          },
        }),
      })

      assert.equals(0, #model.repos[1].tasks[1].dependencies)
      assert.is_true(has_line(dashboard.build_lines(model), "Null deps"))
    end)

    it("passes an unknown status value through verbatim", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/status"),
        read_state = state_source({
          ["/r/status"] = {
            active_projects = {
              { project_number = 1, title = "Odd one", status = "awaiting_vibes" },
              { project_number = 2, title = "No status at all" },
            },
          },
        }),
      })
      local lines = dashboard.build_lines(model)

      assert.equals("awaiting_vibes", model.repos[1].tasks[1].status)
      assert.is_true(has_line(lines, "awaiting_vibes"))
      -- An absent status is labelled rather than rendered as an empty bracket.
      assert.equals("unknown", model.repos[1].tasks[2].status)
    end)

    it("makes no M<digits> assumption about milestone ids and applies no numeric sort", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/ids"),
        read_state = state_source({
          ["/r/ids"] = {
            primary_goals = {
              { id = "goal-one", title = "Arbitrary ids", milestone_ids = { "zeta", "alpha", "3" } },
            },
            roadmap_milestones = {
              { id = "zeta", title = "Zeta milestone" },
              { id = "alpha", title = "Alpha milestone" },
              { id = "3", title = "Numeric-looking milestone" },
            },
            active_projects = {},
          },
        }),
      })

      local nested = model.repos[1].goals[1].milestones
      assert.equals(3, #nested)
      -- Declaration order is preserved exactly; no sort of any kind is applied.
      assert.equals("zeta", nested[1].id)
      assert.equals("alpha", nested[2].id)
      assert.equals("3", nested[3].id)
    end)

    it("ignores a non-table entry inside any container rather than erroring", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/junk"),
        read_state = state_source({
          ["/r/junk"] = {
            primary_goals = { 42, true },
            roadmap_milestones = { 7 },
            active_projects = { "not a task", { project_number = 1, title = "Real", status = "planned" } },
          },
        }),
      })

      assert.equals(0, #model.repos[1].goals)
      assert.equals(0, #model.repos[1].milestones)
      assert.equals(1, #model.repos[1].tasks)
      assert.equals("Real", model.repos[1].tasks[1].label)
    end)

    it("renders a goal's maturity when present and omits the line when absent", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/mat"),
        read_state = state_source({
          ["/r/mat"] = {
            primary_goals = {
              { id = "G1", title = "With maturity", maturity = "emerging" },
              { id = "G2", title = "Without maturity" },
            },
            active_projects = {},
          },
        }),
      })
      local lines = dashboard.build_lines(model)

      assert.equals("emerging", model.repos[1].goals[1].maturity)
      assert.is_nil(model.repos[1].goals[2].maturity)
      assert.is_true(has_line(lines, "maturity: emerging"))
      local maturity_lines = 0
      for _, line in ipairs(lines) do
        if line:find("maturity:", 1, true) then
          maturity_lines = maturity_lines + 1
        end
      end
      assert.equals(1, maturity_lines)
    end)
  end)

  describe("the no-write property, proven mechanically", function()
    --- Absolute path of `dashboard.lua`, taken from the loaded chunk itself so
    --- the assertion does not depend on the working directory.
    local function dashboard_source_path()
      local dashboard = fresh_dashboard()
      local info = debug.getinfo(dashboard.collect, "S")
      local source = info and info.source or ""
      return (source:gsub("^@", ""))
    end

    it("contains no write call anywhere in its source", function()
      local path = dashboard_source_path()
      assert.equals(1, vim.fn.filereadable(path))
      local source = table.concat(vim.fn.readfile(path), "\n")

      -- Plain-substring search, so a mention inside a comment counts as a hit
      -- too. The module is written so none of these strings appears at all.
      for _, forbidden in ipairs({
        "writefile",
        "mkdir",
        "rename",
        "delete",
        "io.open",
        "os.remove",
        "os.rename",
        -- Dispatch is forbidden too, not only filesystem mutation: the
        -- dashboard must not run anything. Rendering into its own scratch
        -- buffer is not a write in this sense and is therefore not listed.
        "system(",
        "jobstart",
        "termopen",
      }) do
        assert.is_nil(
          source:find(forbidden, 1, true),
          "dashboard.lua must contain no " .. forbidden .. " call"
        )
      end
    end)

    it("leaves a state file's mtime untouched across a full collect + build_lines pass", function()
      -- Uses the module's own DEFAULT `read_state` against a fixture the spec
      -- itself writes, so the real read path -- not an injected stub -- is the
      -- thing under test.
      local dashboard = fresh_dashboard()
      local root = vim.fn.tempname()
      vim.fn.mkdir(root .. "/specs", "p")
      local state_path = root .. "/specs/state.json"
      vim.fn.writefile({
        vim.json.encode({
          primary_goals = { { id = "G1", title = "Fixture goal", milestone_ids = { "M1" } } },
          roadmap_milestones = { { id = "M1", title = "Fixture milestone", batches = { { task_ids = { 1 } } } } },
          active_projects = { { project_number = 1, title = "Fixture task", status = "planned" } },
        }),
      }, state_path)

      local before = vim.fn.getftime(state_path)
      local before_size = vim.fn.getfsize(state_path)

      local model = dashboard.collect({ list_repos = repos(root) })
      local lines = dashboard.build_lines(model)

      assert.is_true(model.repos[1].readable)
      assert.is_true(has_line(lines, "Fixture task"))
      assert.equals(before, vim.fn.getftime(state_path))
      assert.equals(before_size, vim.fn.getfsize(state_path))

      vim.fn.delete(root, "rf")
    end)

    it("returns nil from the default read_state for an unreadable directory", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({ list_repos = repos(vim.fn.tempname() .. "/nope") })

      assert.equals(1, #model.repos)
      assert.is_false(model.repos[1].readable)
    end)

    it("returns nil from the default read_state for undecodable JSON", function()
      local dashboard = fresh_dashboard()
      local root = vim.fn.tempname()
      vim.fn.mkdir(root .. "/specs", "p")
      vim.fn.writefile({ "{ this is not json" }, root .. "/specs/state.json")

      local model = dashboard.collect({ list_repos = repos(root) })

      assert.is_false(model.repos[1].readable)
      vim.fn.delete(root, "rf")
    end)
  end)

  describe("the directory's extraction constraint, proven mechanically", function()
    it("contains no neotex require, so the directory stays liftable", function()
      local dashboard = fresh_dashboard()
      local info = debug.getinfo(dashboard.collect, "S")
      local path = ((info and info.source or ""):gsub("^@", ""))
      local source = table.concat(vim.fn.readfile(path), "\n")

      assert.is_nil(source:find('require("neotex', 1, true))
      assert.is_nil(source:find("require('neotex", 1, true))
      assert.is_nil(source:find("require(\"neotex", 1, true))
      -- No `luanil.array`: it would collapse a null array element and silently
      -- shorten arrays.
      assert.is_not_nil(source:find("object = true", 1, true))
      assert.is_nil(source:find("array = true", 1, true))
    end)
  end)

  describe("collapse policy and the header line map", function()
    local function three_repo_model(dashboard)
      return dashboard.collect({
        list_repos = repos("/r/one", "/r/two", "/r/three"),
        read_state = state_source({
          ["/r/one"] = {
            primary_goals = { { id = "G1", title = "One goal", milestone_ids = { "M1" } } },
            roadmap_milestones = { { id = "M1", title = "One milestone", batches = { { task_ids = { 1 } } } } },
            active_projects = { { project_number = 1, title = "One task", status = "planned" } },
          },
          ["/r/two"] = {
            primary_goals = { "Two prose goal" },
            active_projects = { { project_number = 2, title = "Two task", status = "planned" } },
          },
          ["/r/three"] = {
            active_projects = { { project_number = 3, title = "Three task", status = "planned" } },
          },
        }),
      })
    end

    it("produces strictly fewer lines collapsed than expanded", function()
      local dashboard = fresh_dashboard()
      local model = three_repo_model(dashboard)

      local expanded = dashboard.build_lines(model)
      dashboard.apply_default_collapse(model, "/nowhere")
      local collapsed = dashboard.build_lines(model)

      assert.is_true(#collapsed < #expanded)
      -- Every repository is still present as a header line.
      assert.is_true(has_line(collapsed, "one"))
      assert.is_true(has_line(collapsed, "two"))
      assert.is_true(has_line(collapsed, "three"))
      -- No body line survives a full collapse.
      assert.is_false(has_line(collapsed, "One task"))
      assert.is_false(has_line(collapsed, "Two prose goal"))
      assert.is_true(has_line(expanded, "One task"))
    end)

    it("expands exactly the repository containing the working directory", function()
      local dashboard = fresh_dashboard()
      local model = three_repo_model(dashboard)

      local index = dashboard.apply_default_collapse(model, "/r/two/lua/deep/inside")

      assert.equals(2, index)
      assert.is_true(model.repos[1].collapsed)
      assert.is_false(model.repos[2].collapsed)
      assert.is_true(model.repos[3].collapsed)

      local lines = dashboard.build_lines(model)
      assert.is_true(has_line(lines, "Two task"))
      assert.is_false(has_line(lines, "One task"))
    end)

    it("collapses everything when the working directory matches no repository", function()
      local dashboard = fresh_dashboard()
      local model = three_repo_model(dashboard)

      local index = dashboard.apply_default_collapse(model, "/somewhere/else")

      assert.is_nil(index)
      for _, repo in ipairs(model.repos) do
        assert.is_true(repo.collapsed)
      end
    end)

    it("does not match a sibling directory sharing a path prefix", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/one"),
        read_state = state_source({ ["/r/one"] = { active_projects = {} } }),
      })

      -- `/r/onetwo` must not match `/r/one`: the boundary is a path separator,
      -- not a bare string prefix.
      assert.is_nil(dashboard.apply_default_collapse(model, "/r/onetwo"))
      assert.equals(1, dashboard.apply_default_collapse(model, "/r/one"))
    end)

    it("maps each header line to its repository index", function()
      local dashboard = fresh_dashboard()
      local model = three_repo_model(dashboard)
      dashboard.apply_default_collapse(model, "/r/two")

      local lines, header_lines = dashboard.build_lines(model)

      local count = 0
      for lnum, index in pairs(header_lines) do
        count = count + 1
        -- Every mapped line really is that repository's header line.
        assert.is_true(lines[lnum]:find(model.repos[index].label, 1, true) ~= nil)
      end
      assert.equals(3, count)
    end)
  end)

  describe("lazy archive resolution", function()
    local function dangling_model(dashboard)
      return dashboard.collect({
        list_repos = repos("/r/arch"),
        read_state = state_source({
          ["/r/arch"] = {
            primary_goals = { { id = "G1", title = "A goal", milestone_ids = { "M1" } } },
            roadmap_milestones = {
              { id = "M1", title = "Mixed members", batches = { { task_ids = { 11, 12 } } } },
            },
            active_projects = { { project_number = 11, title = "Live member", status = "planned" } },
          },
        }),
      })
    end

    it("is not performed at collect time", function()
      local dashboard = fresh_dashboard()
      local model = dangling_model(dashboard)

      -- The archive is the whole cost of the read path, so nothing may consult
      -- it until a section is expanded.
      assert.is_nil(model.repos[1].resolved_members)
      local lines = dashboard.build_lines(model)
      assert.is_true(has_line(lines, "#12"))
      assert.is_false(has_line(lines, "Archived member"))
    end)

    it("resolves a dangling member through the injected archive reader", function()
      local dashboard = fresh_dashboard()
      local model = dangling_model(dashboard)
      local calls = 0

      dashboard.resolve_archive(model.repos[1], function(project_dir)
        calls = calls + 1
        assert.equals("/r/arch", project_dir)
        return {
          completed_projects = {
            { project_number = 12, title = "Archived member", status = "completed" },
          },
        }
      end)

      assert.equals(1, calls)
      local lines = dashboard.build_lines(model)
      assert.is_true(has_line(lines, "Archived member"))
      assert.is_true(has_line(lines, "completed"))
    end)

    it("caches the resolution for the caller's lifetime", function()
      local dashboard = fresh_dashboard()
      local model = dangling_model(dashboard)
      local calls = 0
      local reader = function()
        calls = calls + 1
        return { completed_projects = { { project_number = 12, title = "Archived member" } } }
      end

      dashboard.resolve_archive(model.repos[1], reader)
      dashboard.resolve_archive(model.repos[1], reader)
      dashboard.resolve_archive(model.repos[1], reader)

      assert.equals(1, calls)
    end)

    it("does not touch the archive when nothing is unresolved", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/clean"),
        read_state = state_source({
          ["/r/clean"] = {
            roadmap_milestones = { { id = "M1", title = "All live", batches = { { task_ids = { 1 } } } } },
            active_projects = { { project_number = 1, title = "Live", status = "planned" } },
          },
        }),
      })
      local calls = 0

      dashboard.resolve_archive(model.repos[1], function()
        calls = calls + 1
        return {}
      end)

      assert.equals(0, calls)
    end)

    it("treats an unreadable archive as no resolution, never an error", function()
      local dashboard = fresh_dashboard()
      local model = dangling_model(dashboard)

      dashboard.resolve_archive(model.repos[1], function()
        return nil
      end)
      local lines = dashboard.build_lines(model)
      assert.is_true(has_line(lines, "#12"))

      -- A reader that throws is the same outcome.
      local other = dangling_model(dashboard)
      dashboard.resolve_archive(other.repos[1], function()
        error("archive exploded")
      end)
      assert.is_true(has_line(dashboard.build_lines(other), "#12"))
    end)

    it("leaves a member the archive does not carry as its bare id", function()
      local dashboard = fresh_dashboard()
      local model = dangling_model(dashboard)

      dashboard.resolve_archive(model.repos[1], function()
        return { completed_projects = { { project_number = 999, title = "Someone else" } } }
      end)

      local lines = dashboard.build_lines(model)
      assert.is_true(has_line(lines, "#12"))
      assert.is_false(has_line(lines, "Someone else"))
    end)

    it("skips the archive entirely for an unreadable repository", function()
      local dashboard = fresh_dashboard()
      local model = dashboard.collect({
        list_repos = repos("/r/gone"),
        read_state = state_source({}),
      })
      local calls = 0

      dashboard.resolve_archive(model.repos[1], function()
        calls = calls + 1
        return {}
      end)

      assert.equals(0, calls)
    end)
  end)
end)
