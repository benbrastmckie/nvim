-- Tests for neotex.plugins.ai.shared.extensions.repo_registry: M.is_test_fixture,
-- M.upsert's write-path refusal, and M.list()'s session-gated prune trigger.
-- Run with: nvim --headless -c "PlenaryBustedFile %"
--
-- Isolated from the operator's live registry (~/.local/share/nvim/neotex-ai/...): redirects
-- XDG_DATA_HOME to a fresh vim.fn.tempname() directory per test and purges+re-requires the
-- module, since repo_registry.lua's `data_dir` local is computed from `vim.fn.stdpath("data")`
-- at module-load time, not at call time. Verified at implementation time:
-- `vim.fn.stdpath("data")` reads `XDG_DATA_HOME` at CALL time, not at Neovim startup, so a
-- fresh require after the env change picks up the redirected path.
--
-- NOTE: `vim.fn.tempname()` itself returns a path shaped like `/tmp/nvim.<user>/XXXXXX/0` --
-- i.e. it is itself test-fixture-shaped under M.is_test_fixture's own pattern (c). That is fine
-- for the XDG_DATA_HOME redirect (never passed to is_test_fixture/upsert as a project_dir), but
-- it means the "ordinary project directory" case below deliberately does NOT nest under the
-- tempname()-derived data home -- it uses its own non-fixture-shaped path instead, so the
-- "false for an ordinary path" assertion is not accidentally defeated by nesting under Neovim's
-- own fixture-shaped temp root.

local MODULE_NAME = "neotex.plugins.ai.shared.extensions.repo_registry"

describe("shared.extensions.repo_registry", function()
  local saved_xdg_data_home
  local temp_data_home
  local temp_projects_root
  local repo_registry

  before_each(function()
    saved_xdg_data_home = vim.env.XDG_DATA_HOME
    temp_data_home = vim.fn.tempname()
    vim.fn.mkdir(temp_data_home, "p")
    vim.env.XDG_DATA_HOME = temp_data_home

    -- A SEPARATE, non-fixture-shaped root for project directories used as `upsert`/`list`
    -- test fixtures in this file. Deliberately NOT `vim.fn.tempname()`-derived -- see module
    -- header NOTE: tempname() itself returns a `nvim.<user>`-segmented path, so anything
    -- nested under temp_data_home is itself fixture-shaped and would be silently refused by
    -- M.upsert(), not registered at all.
    temp_projects_root = "/tmp/repo-registry-spec-projects-" .. tostring(os.time())
      .. "-" .. tostring(math.random(100000, 999999))
    vim.fn.mkdir(temp_projects_root, "p")

    package.loaded[MODULE_NAME] = nil
    repo_registry = require(MODULE_NAME)
  end)

  after_each(function()
    vim.env.XDG_DATA_HOME = saved_xdg_data_home
    package.loaded[MODULE_NAME] = nil
    if temp_data_home and vim.fn.isdirectory(temp_data_home) == 1 then
      vim.fn.delete(temp_data_home, "rf")
    end
    if temp_projects_root and vim.fn.isdirectory(temp_projects_root) == 1 then
      vim.fn.delete(temp_projects_root, "rf")
    end
  end)

  describe("M.is_test_fixture", function()
    it("returns true for a mktemp -d default-template path (pattern a)", function()
      assert.is_true(repo_registry.is_test_fixture("/tmp/tmp.AbCdEfGhIj/deployed"))
    end)

    it("returns true for an agent session scratchpad path (pattern b)", function()
      assert.is_true(repo_registry.is_test_fixture(
        "/tmp/claude-1000/-home-benjamin--config-nvim/some-session/scratchpad/wt435-pre"))
    end)

    it("returns true for a Neovim temp-directory path (pattern c)", function()
      assert.is_true(repo_registry.is_test_fixture("/tmp/nvim.benjamin/abc123/some_project"))
    end)

    it("returns false for an ordinary project path", function()
      assert.is_false(repo_registry.is_test_fixture("/home/benjamin/Projects/real-project"))
    end)

    it("returns false for a non-fixture-shaped path under /tmp", function()
      assert.is_false(repo_registry.is_test_fixture("/tmp/my-real-project"))
    end)

    it("returns false for nil and empty string", function()
      assert.is_false(repo_registry.is_test_fixture(nil))
      assert.is_false(repo_registry.is_test_fixture(""))
    end)
  end)

  describe("M.upsert write-path refusal", function()
    it("refuses a fixture-shaped path: returns true, nil, writes zero rows", function()
      local ok, err = repo_registry.upsert(temp_data_home .. "/tmp.AbCdEfGhIj/deployed", "core")
      assert.is_true(ok)
      assert.is_nil(err)
      assert.equals(0, #repo_registry.list())
    end)

    it("still registers an ordinary (non-fixture-shaped) project directory: one row", function()
      -- Deliberately NOT nested under temp_data_home -- see module header NOTE. Must actually
      -- exist on disk as of Phase 2: M.list() below now prunes unreachable rows on its first
      -- call per session, so a directory that was never created would be pruned immediately,
      -- defeating this case's own assertion.
      local ordinary_dir = "/tmp/repo-registry-spec-ordinary-" .. tostring(os.time())
        .. "-" .. tostring(math.random(100000, 999999))
      vim.fn.mkdir(ordinary_dir, "p")
      local ok, err = repo_registry.upsert(ordinary_dir, "core")
      assert.is_true(ok)
      assert.is_nil(err)
      assert.equals(1, #repo_registry.list())
      vim.fn.delete(ordinary_dir, "rf")
    end)
  end)

  describe("M.list() session-gated prune trigger", function()
    -- Each `it` block below gets a freshly-required module (before_each purges
    -- package.loaded), so `pruned_this_session` starts false in every test -- i.e. each `it`
    -- block IS its own "session" for this gate's purposes, matching the module-local boolean's
    -- actual lifetime (reset on require, not on any in-test action).

    it("first M.list() of a session prunes dead rows and reports them", function()
      local reachable_dir = temp_projects_root .. "/reachable-project"
      vim.fn.mkdir(reachable_dir, "p")
      local unreachable_dir = temp_projects_root .. "/to-be-removed-project"
      vim.fn.mkdir(unreachable_dir, "p")

      repo_registry.upsert(reachable_dir, "core")
      repo_registry.upsert(unreachable_dir, "core")
      vim.fn.delete(unreachable_dir, "rf")

      local rows, pruned = repo_registry.list()
      assert.equals(1, #rows)
      assert.equals(reachable_dir, rows[1].project_dir)
      assert.equals(1, #pruned)
      assert.equals(unreachable_dir, pruned[1])
    end)

    it("a second M.list() in the same session does not re-sweep", function()
      local reachable_dir = temp_projects_root .. "/reachable-project-2"
      vim.fn.mkdir(reachable_dir, "p")
      local unreachable_dir = temp_projects_root .. "/to-be-removed-project-2"
      vim.fn.mkdir(unreachable_dir, "p")
      repo_registry.upsert(reachable_dir, "core")
      repo_registry.upsert(unreachable_dir, "core")
      vim.fn.delete(unreachable_dir, "rf")

      local _, pruned_first = repo_registry.list()
      assert.equals(1, #pruned_first)

      -- A different row's directory disappears AFTER the session's one sweep already ran.
      local goes_dead_later = temp_projects_root .. "/reachable-project-3"
      vim.fn.mkdir(goes_dead_later, "p")
      repo_registry.upsert(goes_dead_later, "core")
      vim.fn.delete(goes_dead_later, "rf")

      local rows_second, pruned_second = repo_registry.list()
      assert.equals(0, #pruned_second) -- no re-sweep this session
      local still_listed = false
      for _, row in ipairs(rows_second) do
        if row.project_dir == goes_dead_later then
          still_listed = true
        end
      end
      assert.is_true(still_listed, "a dead row from after the one sweep is still listed, "
        .. "not silently dropped, until the next session's M.list() or a direct prune")
    end)

    it("M.prune_unreachable() directly still removes a genuinely-deleted row (regression guard)",
      function()
        local dir = temp_projects_root .. "/direct-prune-project"
        vim.fn.mkdir(dir, "p")
        repo_registry.upsert(dir, "core")
        vim.fn.delete(dir, "rf")

        local removed = repo_registry.prune_unreachable()
        assert.equals(1, #removed)
        assert.equals(dir, removed[1])
      end)

    it("M.read() performs no stat sweep and no write (mtime unchanged on a dead-row registry)",
      function()
        local dir = temp_projects_root .. "/read-no-sweep-project"
        vim.fn.mkdir(dir, "p")
        repo_registry.upsert(dir, "core")
        vim.fn.delete(dir, "rf")

        local registry_file = temp_data_home .. "/neotex-ai/extension-repo-registry.json"
        local mtime_before = vim.fn.getftime(registry_file)
        vim.wait(1100) -- ensure a differing mtime would be observable (1s filesystem granularity)
        repo_registry.read()
        local mtime_after = vim.fn.getftime(registry_file)
        assert.equals(mtime_before, mtime_after)
      end)
  end)
end)
