-- Tests for the sf1 Sapience chat public API (command construction, styling fallback,
-- validation).
-- Run with: nvim --headless -c "lua require('plenary.test_harness').test_file('lua/neotex/plugins/ai/sapience/init_spec.lua')"

local function fresh_init()
  package.loaded["neotex.plugins.ai.sapience.init"] = nil
  package.loaded["neotex.plugins.ai.sapience.terminal"] = nil
  return require("neotex.plugins.ai.sapience.init")
end

describe("sapience.init", function()
  describe("_command() via open()/is_visible() (styling enabled, the default)", function()
    it("invokes the proxy with --separator blank and the -- terminator before sf1", function()
      local sapience = fresh_init()
      sapience.setup({ project = false })

      local backend = require("neotex.plugins.ai.sapience.terminal")
      local seen_cmd = nil
      local orig_visible = backend.visible
      backend.visible = function(cmd)
        seen_cmd = cmd
        return false
      end

      sapience.is_visible()
      backend.visible = orig_visible

      assert.is_not_nil(seen_cmd)
      assert.truthy(seen_cmd:match("sf1_proxy%.py"))
      assert.truthy(seen_cmd:match("%-%-separator blank"))
      -- The `--` terminator must precede the sf1 argv so `--project` lands on the child,
      -- never on the proxy's own argument parser.
      local term_idx = seen_cmd:find(" %-%- ")
      local sf1_idx = seen_cmd:find("sf1$") or seen_cmd:find("sf1 ")
      assert.is_not_nil(term_idx)
      assert.is_not_nil(sf1_idx)
      assert.is_true(term_idx < sf1_idx)
    end)
  end)

  describe("_command() with styling.enabled = false", function()
    it("returns the bare sf1 command string byte-for-byte, unchanged from today", function()
      local sapience = fresh_init()
      sapience.setup({ project = "cwd", styling = { enabled = false, separator = "blank" } })

      local backend = require("neotex.plugins.ai.sapience.terminal")
      local seen_cmd = nil
      local orig_visible = backend.visible
      backend.visible = function(cmd)
        seen_cmd = cmd
        return false
      end

      sapience.is_visible()
      backend.visible = orig_visible

      local expected_project = vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
      assert.equals("sf1 --project " .. vim.fn.shellescape(expected_project), seen_cmd)
    end)
  end)

  describe("setup() validation", function()
    it("rejects an invalid styling.separator value", function()
      local sapience = fresh_init()
      assert.has_error(function()
        sapience.setup({ styling = { enabled = true, separator = "not-a-real-value" } })
      end)
    end)

    it("rejects a non-boolean styling.enabled value", function()
      local sapience = fresh_init()
      assert.has_error(function()
        sapience.setup({ styling = { enabled = "yes", separator = "blank" } })
      end)
    end)

    it("accepts the default styling table unchanged", function()
      local sapience = fresh_init()
      assert.has_no.errors(function()
        sapience.setup({})
      end)
    end)

    it("rejects a non-string dev.cmd value", function()
      local sapience = fresh_init()
      assert.has_error(function()
        sapience.setup({ dev = { cmd = 123 } })
      end)
    end)
  end)

  describe("dev variant command (via is_visible('dev'))", function()
    it("is exactly 'sf1-dev', with no proxy and no --project", function()
      local sapience = fresh_init()
      sapience.setup({ project = "cwd" })

      local backend = require("neotex.plugins.ai.sapience.terminal")
      local seen_cmd = nil
      local orig_visible = backend.visible
      backend.visible = function(cmd)
        seen_cmd = cmd
        return false
      end

      sapience.is_visible("dev")
      backend.visible = orig_visible

      assert.equals("sf1-dev", seen_cmd)
      assert.is_nil(seen_cmd:match("sf1_proxy%.py"))
      assert.is_nil(seen_cmd:match("%-%-project"))
    end)

    it("respects a configured dev.cmd override", function()
      local sapience = fresh_init()
      sapience.setup({ dev = { cmd = "sf1-dev-custom" } })

      local backend = require("neotex.plugins.ai.sapience.terminal")
      local seen_cmd = nil
      local orig_visible = backend.visible
      backend.visible = function(cmd)
        seen_cmd = cmd
        return false
      end

      sapience.is_visible("dev")
      backend.visible = orig_visible

      assert.equals("sf1-dev-custom", seen_cmd)
    end)
  end)

  describe("release variant command (via is_visible()/is_visible('release')), unchanged", function()
    it("still proxies when styling is enabled (default), with no explicit variant", function()
      local sapience = fresh_init()
      sapience.setup({ project = false })

      local backend = require("neotex.plugins.ai.sapience.terminal")
      local seen_cmd = nil
      local orig_visible = backend.visible
      backend.visible = function(cmd)
        seen_cmd = cmd
        return false
      end

      sapience.is_visible()
      backend.visible = orig_visible

      assert.is_not_nil(seen_cmd)
      assert.truthy(seen_cmd:match("sf1_proxy%.py"))
    end)

    it("returns the bare sf1 command when styling is disabled, explicit 'release' variant", function()
      local sapience = fresh_init()
      sapience.setup({ project = "cwd", styling = { enabled = false, separator = "blank" } })

      local backend = require("neotex.plugins.ai.sapience.terminal")
      local seen_cmd = nil
      local orig_visible = backend.visible
      backend.visible = function(cmd)
        seen_cmd = cmd
        return false
      end

      sapience.is_visible("release")
      backend.visible = orig_visible

      local expected_project = vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
      assert.equals("sf1 --project " .. vim.fn.shellescape(expected_project), seen_cmd)
    end)
  end)

  describe("show_picker()", function()
    it("offers exactly two items with the expected labels when neither variant exists", function()
      local sapience = fresh_init()
      sapience.setup({ project = false })

      local backend = require("neotex.plugins.ai.sapience.terminal")
      local orig_find = backend.find
      backend.find = function()
        return nil
      end

      -- Force the dev entry's availability deterministically, independent of
      -- whether `sf1-dev` happens to be on PATH in the environment this spec
      -- runs in.
      local orig_executable = vim.fn.executable
      vim.fn.executable = function(name)
        if name == "sf1-dev" then
          return 1
        end
        return orig_executable(name)
      end

      local orig_select = vim.ui.select
      local seen_items = nil
      vim.ui.select = function(items, _opts, _on_choice)
        seen_items = items
      end

      sapience.show_picker()

      vim.ui.select = orig_select
      backend.find = orig_find
      vim.fn.executable = orig_executable

      assert.is_not_nil(seen_items)
      assert.equals(2, #seen_items)
      assert.equals("SF-1 release", seen_items[1].label)
      assert.equals("SF-1 dev", seen_items[2].label)
    end)

    it("suffixes the dev label with the reason and refuses to spawn when sf1-dev is not executable", function()
      local sapience = fresh_init()
      sapience.setup({ project = false })

      local backend = require("neotex.plugins.ai.sapience.terminal")
      local orig_find = backend.find
      backend.find = function()
        return nil
      end

      local orig_executable = vim.fn.executable
      vim.fn.executable = function(name)
        if name == "sf1-dev" then
          return 0
        end
        return orig_executable(name)
      end

      local orig_select = vim.ui.select
      local seen_items = nil
      local on_choice = nil
      vim.ui.select = function(items, _opts, cb)
        seen_items = items
        on_choice = cb
      end

      local show_called, hide_called = false, false
      local orig_show, orig_hide = backend.show, backend.hide
      backend.show = function(...)
        show_called = true
        return orig_show(...)
      end
      backend.hide = function(...)
        hide_called = true
        return orig_hide(...)
      end

      sapience.show_picker()
      assert.is_not_nil(seen_items)
      assert.truthy(seen_items[2].label:match("unavailable"))
      assert.truthy(seen_items[2].label:match("sf1%-dev"))

      on_choice(seen_items[2])

      vim.ui.select = orig_select
      backend.find = orig_find
      backend.show = orig_show
      backend.hide = orig_hide
      vim.fn.executable = orig_executable

      assert.is_false(show_called)
      assert.is_false(hide_called)
    end)
  end)

  describe("toggle() smart resolution", function()
    it("does not invoke vim.ui.select when exactly one variant already exists", function()
      local sapience = fresh_init()
      sapience.setup({ project = false, styling = { enabled = false, separator = "blank" } })

      local backend = require("neotex.plugins.ai.sapience.terminal")
      local orig_find = backend.find
      backend.find = function(cmd)
        if cmd == "sf1" then
          return { buf = nil }
        end
        return nil
      end
      local orig_visible = backend.visible
      backend.visible = function()
        return false
      end
      local orig_show = backend.show
      backend.show = function() end

      local orig_select = vim.ui.select
      local select_called = false
      vim.ui.select = function()
        select_called = true
      end

      sapience.toggle()

      vim.ui.select = orig_select
      backend.find = orig_find
      backend.visible = orig_visible
      backend.show = orig_show

      assert.is_false(select_called)
    end)

    it("hides the sibling variant via backend.hide when opening one while the other is visible", function()
      local sapience = fresh_init()
      sapience.setup({ project = false })

      local backend = require("neotex.plugins.ai.sapience.terminal")
      local orig_visible = backend.visible
      backend.visible = function(cmd)
        return cmd == "sf1-dev"
      end
      local orig_show = backend.show
      backend.show = function() end
      local orig_hide = backend.hide
      local hidden_cmd = nil
      backend.hide = function(cmd)
        hidden_cmd = cmd
      end

      sapience.open("release")

      backend.visible = orig_visible
      backend.show = orig_show
      backend.hide = orig_hide

      assert.equals("sf1-dev", hidden_cmd)
    end)
  end)

  describe("capture_status() exact-path classification", function()
    it("classifies an exact path_prefix match with enabled = true as 'enabled'", function()
      local sapience = fresh_init()
      local status, problem = sapience.capture_status("/tmp/repo-a", {
        capture = {
          projects = {
            { path_prefix = "/tmp/repo-a", enabled = true },
          },
        },
      })
      assert.equals("enabled", status)
      assert.is_nil(problem)
    end)

    it("classifies an exact path_prefix match with enabled = false as 'disabled'", function()
      local sapience = fresh_init()
      local status, problem = sapience.capture_status("/tmp/repo-a", {
        capture = {
          projects = {
            { path_prefix = "/tmp/repo-a", enabled = false },
          },
        },
      })
      assert.equals("disabled", status)
      assert.is_nil(problem)
    end)

    it("classifies no exact match as 'absent'", function()
      local sapience = fresh_init()
      local status, problem = sapience.capture_status("/tmp/repo-a", {
        capture = {
          projects = {
            { path_prefix = "/tmp/repo-b", enabled = true },
          },
        },
      })
      assert.equals("absent", status)
      assert.is_nil(problem)
    end)

    it("classifies a child root with only a PARENT entry as 'absent' -- exact match only, never longest-prefix", function()
      local sapience = fresh_init()
      local status, problem = sapience.capture_status("/tmp/repo-a/child", {
        capture = {
          projects = {
            { path_prefix = "/tmp/repo-a", enabled = true },
          },
        },
      })
      assert.equals("absent", status)
      assert.is_nil(problem)
    end)
  end)

  describe("capture_extraction_active()", function()
    it("returns false for a lock file whose pid is dead", function()
      local sapience = fresh_init()
      local lock_path = vim.fn.tempname()
      -- PID 99999999 is not a realistic live pid on any machine this test runs on.
      local f = io.open(lock_path, "w")
      f:write("99999999")
      f:close()

      local active = sapience.capture_extraction_active({ lock_path = lock_path })

      os.remove(lock_path)
      assert.is_false(active)
    end)

    it("returns true for a lock file whose pid is the test process's own (alive)", function()
      local sapience = fresh_init()
      local lock_path = vim.fn.tempname()
      local f = io.open(lock_path, "w")
      f:write(tostring(vim.fn.getpid()))
      f:close()

      local active, pid = sapience.capture_extraction_active({ lock_path = lock_path })

      os.remove(lock_path)
      assert.is_true(active)
      assert.equals(vim.fn.getpid(), pid)
    end)

    it("returns false when the lock path does not exist", function()
      local sapience = fresh_init()
      local active = sapience.capture_extraction_active({ lock_path = "/tmp/does-not-exist-sapience.lock" })
      assert.is_false(active)
    end)
  end)

  describe("capture_set()", function()
    it("invokes jobstart with argv {sapience, projects, on, root} when enabling", function()
      local sapience = fresh_init()
      local orig_executable = vim.fn.executable
      vim.fn.executable = function(name)
        if name == "sapience" then
          return 1
        end
        return orig_executable(name)
      end

      local orig_jobstart = vim.fn.jobstart
      local seen_argv = nil
      vim.fn.jobstart = function(argv, _opts)
        seen_argv = argv
        return 1
      end

      sapience.capture_set("/tmp/repo-a", true, function() end)

      vim.fn.jobstart = orig_jobstart
      vim.fn.executable = orig_executable

      assert.same({ "sapience", "projects", "on", "/tmp/repo-a" }, seen_argv)
    end)

    it("invokes jobstart with argv {sapience, projects, off, root} when disabling", function()
      local sapience = fresh_init()
      local orig_executable = vim.fn.executable
      vim.fn.executable = function(name)
        if name == "sapience" then
          return 1
        end
        return orig_executable(name)
      end

      local orig_jobstart = vim.fn.jobstart
      local seen_argv = nil
      vim.fn.jobstart = function(argv, _opts)
        seen_argv = argv
        return 1
      end

      sapience.capture_set("/tmp/repo-a", false, function() end)

      vim.fn.jobstart = orig_jobstart
      vim.fn.executable = orig_executable

      assert.same({ "sapience", "projects", "off", "/tmp/repo-a" }, seen_argv)
    end)

    it("returns without blocking (jobstart is never called) and reports failure when sapience is not executable", function()
      local sapience = fresh_init()
      local orig_executable = vim.fn.executable
      vim.fn.executable = function(name)
        if name == "sapience" then
          return 0
        end
        return orig_executable(name)
      end

      local orig_jobstart = vim.fn.jobstart
      local jobstart_called = false
      vim.fn.jobstart = function(...)
        jobstart_called = true
        return 1
      end

      local cb_ok, cb_code = nil, nil
      sapience.capture_set("/tmp/repo-a", true, function(ok, code, _output)
        cb_ok = ok
        cb_code = code
      end)
      vim.wait(50, function()
        return cb_ok ~= nil
      end)

      vim.fn.jobstart = orig_jobstart
      vim.fn.executable = orig_executable

      assert.is_false(jobstart_called)
      assert.is_false(cb_ok)
      assert.equals(-1, cb_code)
    end)
  end)

  -- No-live-file invariant: every assertion above passes `opts.capture` or a tmpfile fixture
  -- under the system temp directory, never a path under the real Sapience state directory.
end)
