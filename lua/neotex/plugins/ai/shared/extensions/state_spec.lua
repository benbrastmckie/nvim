-- Tests for neotex.plugins.ai.shared.extensions.state: M.write's source-store-nesting guard.
-- Run with: nvim --headless -c "PlenaryBustedFile %"
--
-- Isolated from live on-disk extension state (never reads agent-system/extensions/ as a write
-- target): uses the vim.fn.tempname()/mkdir/after_each(delete) pattern from
-- manifest_spec.lua/merge_spec.lua. Both directions are asserted: a project_dir resolving
-- inside a source-store extension tree is refused with no file written, and an ordinary
-- project root still writes successfully.

local state_mod = require("neotex.plugins.ai.shared.extensions.state")

describe("shared.extensions.state", function()
  describe("M.write source-store-nesting guard", function()
    local temp_dir
    local config

    before_each(function()
      temp_dir = vim.fn.tempname()
      vim.fn.mkdir(temp_dir, "p")
      config = { root_state_file = ".claude-extensions.json" }
    end)

    after_each(function()
      if temp_dir and vim.fn.isdirectory(temp_dir) == 1 then
        vim.fn.delete(temp_dir, "rf")
      end
    end)

    it("refuses a project_dir under agent-system/extensions/, writing no file", function()
      local rejected_dir = temp_dir .. "/agent-system/extensions/core"
      vim.fn.mkdir(rejected_dir, "p")

      local notify_msgs = {}
      local orig_notify = vim.notify
      vim.notify = function(msg, level)
        table.insert(notify_msgs, { msg = msg, level = level })
      end

      local ok, err = state_mod.write(rejected_dir, { version = "1.0.0", extensions = {} }, config)

      vim.notify = orig_notify

      assert.is_false(ok)
      assert.is_string(err)
      local names_rejected_dir = err:find(rejected_dir, 1, true) ~= nil
      assert.truthy(names_rejected_dir)
      assert.equals(0, vim.fn.filereadable(rejected_dir .. "/.claude-extensions.json"))
      assert.equals(1, #notify_msgs)
      assert.equals(vim.log.levels.ERROR, notify_msgs[1].level)
    end)

    it("still writes successfully for an ordinary project root", function()
      local ordinary_dir = temp_dir .. "/some_real_project"
      vim.fn.mkdir(ordinary_dir, "p")

      local ok = state_mod.write(ordinary_dir, { version = "1.0.0", extensions = {} }, config)

      assert.is_true(ok)
      assert.equals(1, vim.fn.filereadable(ordinary_dir .. "/.claude-extensions.json"))
    end)
  end)
end)
