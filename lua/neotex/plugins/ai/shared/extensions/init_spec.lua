-- Tests for neotex.plugins.ai.shared.extensions (init.lua): the project_dir resolution/refusal
-- guard wired into all six public entry points (load/unload/reload/resync_all/regenerate/wipe).
-- Run with: nvim --headless -c "PlenaryBustedFile %"
--
-- Isolated from the real agent-system/extensions/ source store and from the real deployed
-- .claude/ tree: every extension this spec loads is a minimal fabricated manifest under a
-- vim.fn.tempname() temp root, following the vim.fn.tempname()/mkdir/after_each(delete) pattern
-- used by state_spec.lua/manifest_spec.lua/merge_spec.lua. No test uses a real
-- agent-system/extensions/ path as a write target -- the source-store shape is fabricated under
-- the temp root, exactly as state_spec.lua already does for M.write's own guard tests.
--
-- Cases (dispatch VERIFICATION requirement, filesystem-asserted rather than inferred from a
-- return value):
--   (a) refusal        -- a source-store-nested project_dir refuses load, no ledger/base_dir
--                          created anywhere beneath it.
--   (b) redirection     -- an omitted project_dir resolves to the git toplevel of a non-root cwd.
--   (c) negative control (REQUIRED) -- an ordinary non-git cwd load is unchanged: ledger lands
--                          at that root and records the loaded extension.
--   (d) the other five entry points -- unload/reload/resync_all/regenerate/wipe each refuse a
--                          source-store-nested explicit project_dir with NO filesystem mutation;
--                          wipe specifically asserts its target_dir survives untouched.

local ext_config = require("neotex.plugins.ai.shared.extensions.config")
local ext_init = require("neotex.plugins.ai.shared.extensions.init")
local state_mod = require("neotex.plugins.ai.shared.extensions.state")

--- Fabricate a minimal valid extension under <extensions_root>/<name>/manifest.json.
--- No `provides` section: every category copy is then a documented no-op (see
--- loader.lua's M.copy_category early-return when `manifest.provides[descriptor.list_key]` is
--- absent), so a load is fast and touches only the ledger + the (single-file, unconditional)
--- extensions/<name>/manifest.json copy.
--- @param extensions_root string Directory to hold the fabricated extension
--- @param name string Extension name
local function write_fake_extension(extensions_root, name)
  local ext_dir = extensions_root .. "/" .. name
  vim.fn.mkdir(ext_dir, "p")
  vim.fn.writefile(
    { vim.json.encode({ name = name, version = "1.0.0", description = "fixture extension for init_spec.lua" }) },
    ext_dir .. "/manifest.json"
  )
end

--- Build a throwaway extension-system config rooted at a fabricated global_extensions_dir,
--- using the same field shape as `ext_config.claude()` but never touching the real
--- ~/.config/nvim/agent-system/extensions/ source store.
--- @param global_extensions_dir string Directory containing fabricated extension subdirs
local function build_config(global_extensions_dir)
  return ext_config.create({
    base_dir = ".claude",
    config_file = "CLAUDE.md",
    section_prefix = "extension_",
    root_state_file = ".claude-extensions.json",
    settings_backup_dir = ".claude-settings-backup",
    global_extensions_dir = global_extensions_dir,
    merge_target_key = "claudemd",
    agents_subdir = "agents",
  })
end

local function git(args, cwd)
  vim.fn.system("git -C " .. vim.fn.shellescape(cwd) .. " " .. args)
end

describe("shared.extensions.init: project_dir resolution/refusal at all six entry points", function()
  local temp_dir
  local extensions_root
  local config
  local manager
  local orig_cwd

  before_each(function()
    temp_dir = vim.fn.tempname()
    vim.fn.mkdir(temp_dir, "p")
    extensions_root = temp_dir .. "/fake_extensions"
    vim.fn.mkdir(extensions_root, "p")
    write_fake_extension(extensions_root, "mini_ext")
    config = build_config(extensions_root)
    manager = ext_init.create(config)
    orig_cwd = vim.fn.getcwd()
  end)

  after_each(function()
    vim.fn.chdir(orig_cwd)
    if temp_dir and vim.fn.isdirectory(temp_dir) == 1 then
      vim.fn.delete(temp_dir, "rf")
    end
  end)

  describe("(a) refusal, filesystem-asserted", function()
    it("manager.load refuses a project_dir under agent-system/extensions/, writing nothing", function()
      local rejected_dir = temp_dir .. "/agent-system/extensions/core"
      vim.fn.mkdir(rejected_dir, "p")

      local ok, err = manager.load("mini_ext", { confirm = false, project_dir = rejected_dir })

      assert.is_false(ok)
      assert.is_string(err)
      assert.equals(0, vim.fn.isdirectory(rejected_dir .. "/.claude"))
      assert.equals(0, vim.fn.filereadable(rejected_dir .. "/.claude-extensions.json"))
    end)
  end)

  describe("(b) git-toplevel redirection", function()
    it("an omitted project_dir resolves to the repo root, not the cwd subdirectory", function()
      local repo_root = temp_dir .. "/repo"
      local sub_dir = repo_root .. "/sub"
      vim.fn.mkdir(sub_dir, "p")
      git("init -q", repo_root)
      git("config user.email test@example.com", repo_root)
      git("config user.name Test", repo_root)
      vim.fn.writefile({ "x" }, repo_root .. "/file.txt")
      git("add file.txt", repo_root)
      git("commit -q -m initial", repo_root)

      vim.fn.chdir(sub_dir)
      local ok, err = manager.load("mini_ext", { confirm = false })

      assert.is_true(ok, tostring(err))
      assert.equals(1, vim.fn.filereadable(repo_root .. "/.claude-extensions.json"))
      assert.equals(0, vim.fn.filereadable(sub_dir .. "/.claude-extensions.json"))
    end)
  end)

  describe("(c) negative control (required): an ordinary non-git root load is unchanged", function()
    it("ledger lands at the ordinary root and records the loaded extension set", function()
      local ordinary_dir = temp_dir .. "/ordinary_project"
      vim.fn.mkdir(ordinary_dir, "p")

      vim.fn.chdir(ordinary_dir)
      local ok, err = manager.load("mini_ext", { confirm = false })

      assert.is_true(ok, tostring(err))
      assert.equals(1, vim.fn.filereadable(ordinary_dir .. "/.claude-extensions.json"))
      local state = state_mod.read(ordinary_dir, config)
      assert.is_true(state_mod.is_loaded(state, "mini_ext"))
      local loaded = state_mod.list_loaded(state)
      assert.same({ "mini_ext" }, loaded)
    end)
  end)

  describe("(d) the other five entry points refuse a source-store-nested explicit project_dir", function()
    local rejected_dir

    before_each(function()
      rejected_dir = temp_dir .. "/agent-system/extensions/core"
      vim.fn.mkdir(rejected_dir, "p")
    end)

    it("manager.unload refuses, writing nothing", function()
      local ok, err = manager.unload("mini_ext", { confirm = false, project_dir = rejected_dir })

      assert.is_false(ok)
      assert.is_string(err)
      assert.equals(0, vim.fn.isdirectory(rejected_dir .. "/.claude"))
      assert.equals(0, vim.fn.filereadable(rejected_dir .. "/.claude-extensions.json"))
    end)

    it("manager.reload refuses, writing nothing", function()
      local ok, err = manager.reload("mini_ext", { project_dir = rejected_dir })

      assert.is_false(ok)
      assert.is_string(err)
      assert.equals(0, vim.fn.isdirectory(rejected_dir .. "/.claude"))
      assert.equals(0, vim.fn.filereadable(rejected_dir .. "/.claude-extensions.json"))
    end)

    it("manager.resync_all refuses via a single failed entry, writing nothing", function()
      local result = manager.resync_all({ project_dir = rejected_dir })

      assert.equals(0, result.total)
      assert.same({}, result.succeeded)
      assert.equals(1, #result.failed)
      assert.is_not_nil(result.failed[1].error:find(rejected_dir, 1, true))
      assert.equals(0, vim.fn.isdirectory(rejected_dir .. "/.claude"))
      assert.equals(0, vim.fn.filereadable(rejected_dir .. "/.claude-extensions.json"))
    end)

    it("manager.regenerate refuses via a single '<manifest>' failed entry, writing nothing", function()
      local result = manager.regenerate({ project_dir = rejected_dir })

      assert.same({}, result.loaded)
      assert.equals(1, #result.failed)
      assert.equals("<manifest>", result.failed[1].name)
      assert.is_not_nil(result.failed[1].error:find(rejected_dir, 1, true))
      assert.equals(0, vim.fn.isdirectory(rejected_dir .. "/.claude"))
      assert.equals(0, vim.fn.filereadable(rejected_dir .. "/.claude-extensions.json"))
    end)

    it("manager.wipe refuses and leaves its target_dir untouched (no rm -rf)", function()
      -- Pre-populate the would-be target_dir with a marker file: wipe's unguarded path is a
      -- recursive delete, so this proves the refusal runs BEFORE vim.fn.delete(target_dir, "rf").
      local target_dir = rejected_dir .. "/.claude"
      vim.fn.mkdir(target_dir, "p")
      vim.fn.writefile({ "marker" }, target_dir .. "/marker.txt")

      local ok, err = manager.wipe({ project_dir = rejected_dir })

      assert.is_false(ok)
      assert.is_string(err)
      assert.equals(1, vim.fn.isdirectory(target_dir))
      assert.equals(1, vim.fn.filereadable(target_dir .. "/marker.txt"))
    end)
  end)
end)
