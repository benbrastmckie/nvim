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

  describe("M.resolve_source_content_digest / M.mark_loaded", function()
    local temp_dir

    -- The live deploy-freshness-lib.sh, resolved relative to this spec file (never a hand-typed
    -- absolute path into the repo), used to populate the fixture's deployed-fallback candidate
    -- (<repo_toplevel>/.claude/scripts/lib/deploy-freshness-lib.sh) so the resolver has a real
    -- algorithm home to shell out to without ever touching the live
    -- agent-system/extensions/core tree as a write target.
    local lib_source = vim.fn.getcwd() .. "/agent-system/extensions/core/scripts/lib/deploy-freshness-lib.sh"

    before_each(function()
      temp_dir = vim.fn.tempname()
      vim.fn.mkdir(temp_dir, "p")
    end)

    after_each(function()
      if temp_dir and vim.fn.isdirectory(temp_dir) == 1 then
        vim.fn.delete(temp_dir, "rf")
      end
    end)

    local function git(args, cwd)
      vim.fn.system("git -C " .. vim.fn.shellescape(cwd) .. " " .. args)
    end

    it("returns a non-empty v1:-tagged digest for a real git-backed temp source dir", function()
      local ext_dir = temp_dir .. "/ext"
      vim.fn.mkdir(ext_dir, "p")
      git("init -q", temp_dir)
      git("config user.email test@example.com", temp_dir)
      git("config user.name Test", temp_dir)
      vim.fn.writefile({ "v1" }, ext_dir .. "/file.txt")
      git("add ext/file.txt", temp_dir)
      git("commit -q -m initial", temp_dir)

      -- Deployed-fallback candidate: <repo_toplevel>/.claude/scripts/lib/deploy-freshness-lib.sh.
      -- No sibling "../core/scripts/lib/..." exists in this throwaway fixture, so the resolver
      -- must fall through to this second candidate.
      local fallback_dir = temp_dir .. "/.claude/scripts/lib"
      vim.fn.mkdir(fallback_dir, "p")
      vim.fn.system(
        "cp " .. vim.fn.shellescape(lib_source) .. " " .. vim.fn.shellescape(fallback_dir .. "/deploy-freshness-lib.sh")
      )

      local digest = state_mod.resolve_source_content_digest(ext_dir)

      assert.is_string(digest)
      assert.is_true(digest ~= "")
      assert.equals("v1:", digest:sub(1, 3))
    end)

    it("returns nil for a non-git directory", function()
      local nongit_dir = temp_dir .. "/not-a-git-dir"
      vim.fn.mkdir(nongit_dir, "p")

      local digest = state_mod.resolve_source_content_digest(nongit_dir)

      assert.is_nil(digest)
    end)

    it("returns nil for a nonexistent directory", function()
      local digest = state_mod.resolve_source_content_digest(temp_dir .. "/does-not-exist-xyz")

      assert.is_nil(digest)
    end)

    it("mark_loaded omits source_content_digest entirely when the resolver returns nil", function()
      local state = { extensions = {} }
      local manifest = { version = "1.0.0", _source_dir = temp_dir .. "/does-not-exist-xyz" }

      local result = state_mod.mark_loaded(state, "some_ext", manifest, {}, {}, {}, {})

      assert.is_nil(result.extensions.some_ext.source_content_digest)
      local encoded = vim.json.encode(result.extensions.some_ext)
      assert.is_nil(encoded:find("source_content_digest", 1, true))
    end)
  end)
end)
