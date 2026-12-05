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

  describe("M.list_tracked_repos", function()
    -- Every case below passes an explicit `opts.roots` pointing at `temp_projects_root` (the
    -- outer `before_each`'s fresh, non-`tempname()`-derived root) or a dedicated root built on
    -- the same convention, so no case ever scans the operator's real `~/Projects` or
    -- `~/.config/nvim`.

    local function write_state_json(dir)
      vim.fn.mkdir(dir .. "/specs", "p")
      vim.fn.writefile({ "{}" }, dir .. "/specs/state.json")
    end

    describe("Fixture A: 2026-12-05 drifted-shape membership", function()
      it("returns exactly the intended members and excludes each non-member class", function()
        local root = temp_projects_root

        local plain_repo = root .. "/plain-repo"
        vim.fn.mkdir(plain_repo, "p")
        write_state_json(plain_repo)

        local source_store = root .. "/source-store-shaped"
        vim.fn.mkdir(source_store, "p")
        -- deliberately no `specs/` directory at all -- mirrors
        -- `agent-system/extensions/core`, a source-store subdirectory that holds no
        -- `specs/state.json` and is not a repository.

        local container = root .. "/pure-container"
        vim.fn.mkdir(container, "p")
        local container_child_a = container .. "/child-a"
        vim.fn.mkdir(container_child_a, "p")
        write_state_json(container_child_a)
        local container_child_b = container .. "/child-b"
        vim.fn.mkdir(container_child_b, "p")
        write_state_json(container_child_b)
        -- `container` itself carries no `specs/state.json` -- a PURE CONTAINER, the
        -- `/home/benjamin/Projects/Logos` shape.

        local tracked_parent = root .. "/tracked-parent"
        vim.fn.mkdir(tracked_parent, "p")
        write_state_json(tracked_parent)
        local parent_child_a = tracked_parent .. "/child-a"
        vim.fn.mkdir(parent_child_a, "p")
        write_state_json(parent_child_a)
        local parent_child_b = tracked_parent .. "/child-b"
        vim.fn.mkdir(parent_child_b, "p")
        write_state_json(parent_child_b)
        -- `tracked_parent` DOES carry `specs/state.json` -- a TRACKED PARENT, the
        -- `/home/benjamin/Projects/Sapience` shape: it and both children are all members.

        local opencode_nested_repo = root .. "/some-repo"
        vim.fn.mkdir(opencode_nested_repo .. "/.opencode", "p")
        write_state_json(opencode_nested_repo .. "/.opencode")

        local opencode_old = root .. "/.opencode_OLD"
        vim.fn.mkdir(opencode_old, "p")
        write_state_json(opencode_old)

        local too_deep = root .. "/too-deep-a/too-deep-b/too-deep-c"
        vim.fn.mkdir(too_deep, "p")
        write_state_json(too_deep)
        -- Three intermediate directories below `root` -- one level deeper than
        -- `TRACKED_ROOT_MAX_DEPTH`'s default two-intermediate-directory bound allows.

        local outside_root = "/tmp/repo-registry-spec-outside-" .. tostring(os.time())
          .. "-" .. tostring(math.random(100000, 999999))
        vim.fn.mkdir(outside_root, "p")
        write_state_json(outside_root)

        local rows = repo_registry.list_tracked_repos({ roots = { root } })
        local present = {}
        for _, row in ipairs(rows) do
          present[row.project_dir] = true
        end

        assert.is_true(present[vim.fn.resolve(plain_repo)])
        assert.is_true(present[vim.fn.resolve(tracked_parent)])
        assert.is_true(present[vim.fn.resolve(parent_child_a)])
        assert.is_true(present[vim.fn.resolve(parent_child_b)])
        assert.is_true(present[vim.fn.resolve(container_child_a)])
        assert.is_true(present[vim.fn.resolve(container_child_b)])

        assert.is_nil(present[vim.fn.resolve(source_store)])
        assert.is_nil(present[vim.fn.resolve(container)])
        assert.is_nil(present[vim.fn.resolve(opencode_nested_repo .. "/.opencode")])
        assert.is_nil(present[vim.fn.resolve(opencode_old)])
        assert.is_nil(present[vim.fn.resolve(too_deep)])
        assert.is_nil(present[vim.fn.resolve(outside_root)])

        vim.fn.delete(outside_root, "rf")
      end)
    end)

    describe("Fixture A: hidden-but-real directory", function()
      it("a dotted directory that is not an OpenCode tree is returned "
        .. "(pins readdir's dotfile visibility over glob's)", function()
        local root = temp_projects_root
        local hidden = root .. "/.hidden-repo"
        write_state_json(hidden)

        local rows = repo_registry.list_tracked_repos({ roots = { root } })
        local present = false
        for _, row in ipairs(rows) do
          if row.project_dir == vim.fn.resolve(hidden) then
            present = true
          end
        end
        assert.is_true(present)
      end)
    end)

    describe("Fixture B: 2026-11-08 313-row /tmp shape", function()
      -- Historical figures (311 fixture-shaped + 2 real rows) are carried from the closed
      -- prior ruling, not re-measured -- the live registry today holds no `/tmp` row at all.
      -- What is confirmed at spec-authoring time is that the three generator patterns below are
      -- exactly the three `M.is_test_fixture` implements (read above): pattern (a) `tmp.` plus
      -- exactly 10 alphanumeric characters, pattern (b) a `claude-<digits>` segment, pattern
      -- (c) an `nvim.<anything>` segment.
      local function fixture_suffix(i)
        return tostring(100000000000 + i):sub(-10)
      end

      local function build_poisoned_registry()
        local registry = { repos = {} }
        local fixture_paths = {}

        for i = 1, 200 do
          local path = "/tmp/tmp." .. fixture_suffix(i) .. "/deployed"
          registry.repos[path] = { extensions = { "core" }, last_seen = "2026-11-08T00:00:00Z" }
          table.insert(fixture_paths, path)
        end
        for i = 1, 100 do
          local path = "/tmp/claude-" .. tostring(1000 + i)
            .. "/-home-benjamin--config-nvim/session/scratchpad/project"
          registry.repos[path] = { extensions = { "core" }, last_seen = "2026-11-08T00:00:00Z" }
          table.insert(fixture_paths, path)
        end
        for i = 1, 11 do
          local path = "/tmp/nvim.benjamin" .. tostring(i) .. "/abc123/project"
          registry.repos[path] = { extensions = { "core" }, last_seen = "2026-11-08T00:00:00Z" }
          table.insert(fixture_paths, path)
        end

        local real_paths = {
          "/home/benjamin/Projects/BimodalLogic",
          "/home/benjamin/Projects/Logos/Theory",
        }
        for _, path in ipairs(real_paths) do
          registry.repos[path] = { extensions = { "core" }, last_seen = "2026-11-08T00:00:00Z" }
        end

        return registry, fixture_paths, real_paths
      end

      it("M.is_test_fixture refuses all 311 fixture-shaped rows and accepts both real rows",
        function()
          local _, fixture_paths, real_paths = build_poisoned_registry()
          assert.equals(311, #fixture_paths)
          for _, path in ipairs(fixture_paths) do
            assert.is_true(repo_registry.is_test_fixture(path), path)
          end
          for _, path in ipairs(real_paths) do
            assert.is_false(repo_registry.is_test_fixture(path), path)
          end
        end)

      it("M.list_tracked_repos is structurally immune: byte-identical with the poisoned "
        .. "file present and with it absent", function()
          local root = temp_projects_root
          local legit = root .. "/legit-project"
          write_state_json(legit)

          local registry, _, _ = build_poisoned_registry()
          local registry_dir = temp_data_home .. "/neotex-ai"
          vim.fn.mkdir(registry_dir, "p")
          local registry_file = registry_dir .. "/extension-repo-registry.json"
          vim.fn.writefile({ vim.json.encode(registry) }, registry_file)

          local rows_with_poison = repo_registry.list_tracked_repos({ roots = { root } })
          vim.fn.delete(registry_file)
          local rows_without_poison = repo_registry.list_tracked_repos({ roots = { root } })

          assert.same(rows_with_poison, rows_without_poison)
        end)
    end)

    describe("Fixture B: 2026-12-05 drifted 15-row shape, immunity", function()
      it("M.list_tracked_repos output is unchanged by the drifted shape's presence", function()
        local root = temp_projects_root
        local legit = root .. "/legit-project-drifted"
        write_state_json(legit)

        local registry = { repos = {} }
        local drifted_paths = {
          "/home/benjamin/.config/nvim/agent-system/extensions/core", -- source-store subdirectory
          "/home/benjamin/Projects/Sapience", -- tracked-parent-shaped row
          "/home/benjamin/.dotfiles", -- out-of-root
          "/home/benjamin/Documents/Personal/Wedding", -- out-of-root
          "/home/benjamin/Philosophy/Papers/PossibleWorlds", -- out-of-root
        }
        for _, path in ipairs(drifted_paths) do
          registry.repos[path] = { extensions = { "core" }, last_seen = "2026-12-05T08:10:38Z" }
        end
        for i = 1, 10 do
          local path = "/home/benjamin/Projects/fake-drifted-repo-" .. tostring(i)
          registry.repos[path] = { extensions = { "core" }, last_seen = "2026-12-05T08:10:38Z" }
        end
        assert.equals(15, vim.tbl_count(registry.repos))

        local registry_dir = temp_data_home .. "/neotex-ai"
        vim.fn.mkdir(registry_dir, "p")
        local registry_file = registry_dir .. "/extension-repo-registry.json"
        vim.fn.writefile({ vim.json.encode(registry) }, registry_file)

        local rows_with_drift = repo_registry.list_tracked_repos({ roots = { root } })
        vim.fn.delete(registry_file)
        local rows_without_drift = repo_registry.list_tracked_repos({ roots = { root } })

        assert.same(rows_with_drift, rows_without_drift)
      end)
    end)

    describe("liveness", function()
      it("a path that has gone away is absent from the next call, with no registry write",
        function()
          local root = temp_projects_root
          local live_repo = root .. "/live-repo"
          vim.fn.mkdir(live_repo, "p")
          write_state_json(live_repo)
          local gone_repo = root .. "/gone-repo"
          vim.fn.mkdir(gone_repo, "p")
          write_state_json(gone_repo)

          local registry_file = temp_data_home .. "/neotex-ai/extension-repo-registry.json"
          local file_existed_before = vim.fn.filereadable(registry_file) == 1

          local rows_before = repo_registry.list_tracked_repos({ roots = { root } })
          local present_before = {}
          for _, row in ipairs(rows_before) do
            present_before[row.project_dir] = true
          end
          assert.is_true(present_before[vim.fn.resolve(gone_repo)])

          vim.fn.delete(gone_repo, "rf")

          local rows_after = repo_registry.list_tracked_repos({ roots = { root } })
          local present_after = {}
          for _, row in ipairs(rows_after) do
            present_after[row.project_dir] = true
          end
          assert.is_nil(present_after[vim.fn.resolve(gone_repo)])
          assert.is_true(present_after[vim.fn.resolve(live_repo)])

          local file_exists_after = vim.fn.filereadable(registry_file) == 1
          assert.equals(file_existed_before, file_exists_after)
        end)
    end)

    describe("depth bound", function()
      it("a repo at exactly max_depth is returned, one level deeper is not, "
        .. "and a smaller max_depth narrows the result correspondingly", function()
        local root = temp_projects_root

        local at_bound = root .. "/depth-a/depth-b"
        vim.fn.mkdir(at_bound, "p")
        write_state_json(at_bound)

        local one_deeper = root .. "/depth-a/depth-b/depth-c"
        vim.fn.mkdir(one_deeper, "p")
        write_state_json(one_deeper)

        local rows_default = repo_registry.list_tracked_repos({ roots = { root } })
        local present_default = {}
        for _, row in ipairs(rows_default) do
          present_default[row.project_dir] = true
        end
        assert.is_true(present_default[vim.fn.resolve(at_bound)])
        assert.is_nil(present_default[vim.fn.resolve(one_deeper)])

        local rows_narrow = repo_registry.list_tracked_repos({ roots = { root }, max_depth = 3 })
        local present_narrow = {}
        for _, row in ipairs(rows_narrow) do
          present_narrow[row.project_dir] = true
        end
        assert.is_nil(present_narrow[vim.fn.resolve(at_bound)])
      end)
    end)

    describe("non-interference", function()
      it("creates no registry file write, and M.list()'s own result is unaffected", function()
        local root = temp_projects_root
        local project = root .. "/non-interference-project"
        vim.fn.mkdir(project, "p")
        write_state_json(project)

        local upserted_dir = root .. "/upserted-project"
        vim.fn.mkdir(upserted_dir, "p")
        repo_registry.upsert(upserted_dir, "core")

        local registry_file = temp_data_home .. "/neotex-ai/extension-repo-registry.json"
        local existed_before = vim.fn.filereadable(registry_file) == 1
        local mtime_before = existed_before and vim.fn.getftime(registry_file) or nil

        local list_before = repo_registry.list()

        repo_registry.list_tracked_repos({ roots = { root } })

        local existed_after = vim.fn.filereadable(registry_file) == 1
        local mtime_after = existed_after and vim.fn.getftime(registry_file) or nil
        assert.equals(existed_before, existed_after)
        assert.equals(mtime_before, mtime_after)

        local list_after = repo_registry.list()
        assert.same(list_before, list_after)
      end)
    end)
  end)
end)
