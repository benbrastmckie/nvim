-- Tests for neotex.plugins.ai.shared.extensions.repo_registry: M.is_test_fixture and
-- M.upsert's write-path refusal (Phase 2 adds M.list()'s prune-trigger cases below).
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
  local repo_registry

  before_each(function()
    saved_xdg_data_home = vim.env.XDG_DATA_HOME
    temp_data_home = vim.fn.tempname()
    vim.fn.mkdir(temp_data_home, "p")
    vim.env.XDG_DATA_HOME = temp_data_home
    package.loaded[MODULE_NAME] = nil
    repo_registry = require(MODULE_NAME)
  end)

  after_each(function()
    vim.env.XDG_DATA_HOME = saved_xdg_data_home
    package.loaded[MODULE_NAME] = nil
    if temp_data_home and vim.fn.isdirectory(temp_data_home) == 1 then
      vim.fn.delete(temp_data_home, "rf")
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
      -- Deliberately NOT nested under temp_data_home -- see module header NOTE.
      local ordinary_dir = "/tmp/repo-registry-spec-ordinary-" .. tostring(os.time())
        .. "-" .. tostring(math.random(100000, 999999))
      local ok, err = repo_registry.upsert(ordinary_dir, "core")
      assert.is_true(ok)
      assert.is_nil(err)
      assert.equals(1, #repo_registry.list())
    end)
  end)
end)
