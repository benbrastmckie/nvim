-- Tests for neotex.plugins.ai.shared.extensions.loader: authoritative-key reconcile and deployed script mode
-- Run with: nvim --headless -c "PlenaryBustedFile %"
--
-- Exercises the module's PUBLIC API only (M.copy_category over the "root_files" category,
-- which is the one real call site that reaches reconcile_authoritative_keys via the
-- install-once skip branch), via scratch source/target directories under vim.fn.tempname(),
-- never the real .claude/ or agent-system/ trees. The live AUTHORITATIVE_ROOT_FILE_KEYS table
-- governs "settings.local.json" by this same file's own three real descriptors (outputStyle,
-- model, enableAllProjectMcpServers) -- tests hold two of the three keys constant between
-- source and target to isolate the one key under test.

local loader = require("neotex.plugins.ai.shared.extensions.loader")

--- Read a JSON file back out for assertions.
local function read_json(path)
  local lines = vim.fn.readfile(path)
  return vim.json.decode(table.concat(lines, "\n"))
end

--- Write a lua table to `path` as JSON (test fixture helper).
local function write_json(path, tbl)
  vim.fn.writefile({ vim.json.encode(tbl) }, path)
end

--- Write a raw string to `path` (for malformed-JSON / non-object-root fixtures).
local function write_raw(path, str)
  vim.fn.writefile({ str }, path)
end

--- Invoke the one real call site that reaches reconcile_authoritative_keys: copy_category over
--- "root_files" with an existing target (so the install-once skip branch fires and the
--- authoritative-key reconcile runs instead of a fresh copy).
local function run_reconcile(source_dir, target_dir)
  local manifest = { provides = { root_files = { "settings.local.json" } } }
  return loader.copy_category("root_files", manifest, source_dir, target_dir, nil, {})
end

describe("shared.extensions.loader authoritative-key reconcile", function()
  local scratch_dir
  local source_dir
  local target_dir
  local source_path
  local target_path

  before_each(function()
    scratch_dir = vim.fn.tempname()
    vim.fn.mkdir(scratch_dir, "p")
    source_dir = scratch_dir .. "/source"
    target_dir = scratch_dir .. "/target"
    vim.fn.mkdir(source_dir .. "/root-files", "p")
    vim.fn.mkdir(target_dir, "p")
    source_path = source_dir .. "/root-files/settings.local.json"
    target_path = target_dir .. "/settings.local.json"
  end)

  after_each(function()
    if scratch_dir and vim.fn.isdirectory(scratch_dir) == 1 then
      vim.fn.delete(scratch_dir, "rf")
    end
  end)

  it("re-asserts a governed key from the scratch source into the scratch target", function()
    write_json(source_path, {
      outputStyle = "Concise",
      model = "opus",
      enableAllProjectMcpServers = true,
    })
    write_json(target_path, {
      outputStyle = "default",
      model = "opus",
      enableAllProjectMcpServers = true,
    })

    run_reconcile(source_dir, target_dir)

    local result = read_json(target_path)
    assert.equals("Concise", result.outputStyle)
  end)

  it("leaves a non-governed key present only in the target untouched", function()
    write_json(source_path, {
      outputStyle = "Concise",
      model = "opus",
      enableAllProjectMcpServers = true,
    })
    write_json(target_path, {
      outputStyle = "Concise",
      model = "opus",
      enableAllProjectMcpServers = true,
      permissions = { allow = { "Bash(echo:*)" } },
    })

    run_reconcile(source_dir, target_dir)

    local result = read_json(target_path)
    assert.same({ allow = { "Bash(echo:*)" } }, result.permissions)
  end)

  it("does not delete a target key the template does not define", function()
    write_json(source_path, {
      -- model deliberately absent: the template does not define it here.
      outputStyle = "Concise",
      enableAllProjectMcpServers = true,
    })
    write_json(target_path, {
      outputStyle = "Concise",
      model = "opus",
      enableAllProjectMcpServers = true,
    })

    run_reconcile(source_dir, target_dir)

    local result = read_json(target_path)
    assert.equals("opus", result.model)
  end)

  it("fails soft and leaves the target byte-identical when the source is unreadable", function()
    -- No source file written at all.
    write_json(target_path, {
      outputStyle = "default",
      model = "opus",
      enableAllProjectMcpServers = true,
    })
    local before = vim.fn.readfile(target_path)

    run_reconcile(source_dir, target_dir)

    assert.same(before, vim.fn.readfile(target_path))
  end)

  it("fails soft and leaves the target byte-identical when the source is malformed JSON", function()
    write_raw(source_path, "{ not valid json")
    write_json(target_path, {
      outputStyle = "default",
      model = "opus",
      enableAllProjectMcpServers = true,
    })
    local before = vim.fn.readfile(target_path)

    run_reconcile(source_dir, target_dir)

    assert.same(before, vim.fn.readfile(target_path))
  end)

  it("fails soft and leaves the target byte-identical when the source root is not an object", function()
    write_raw(source_path, '["not", "an", "object"]')
    write_json(target_path, {
      outputStyle = "default",
      model = "opus",
      enableAllProjectMcpServers = true,
    })
    local before = vim.fn.readfile(target_path)

    run_reconcile(source_dir, target_dir)

    assert.same(before, vim.fn.readfile(target_path))
  end)

  it("fails soft and leaves the target byte-identical when the target is malformed JSON", function()
    write_json(source_path, {
      outputStyle = "Concise",
      model = "opus",
      enableAllProjectMcpServers = true,
    })
    write_raw(target_path, "{ not valid json")
    local before = vim.fn.readfile(target_path)

    run_reconcile(source_dir, target_dir)

    assert.same(before, vim.fn.readfile(target_path))
  end)
end)

describe("shared.extensions.loader deployed script mode", function()
  local scratch_dir

  before_each(function()
    scratch_dir = vim.fn.tempname()
    vim.fn.mkdir(scratch_dir .. "/source/scripts", "p")
    vim.fn.mkdir(scratch_dir .. "/target", "p")
  end)

  after_each(function()
    if scratch_dir and vim.fn.isdirectory(scratch_dir) == 1 then
      vim.fn.delete(scratch_dir, "rf")
    end
  end)

  it("deploys a script executable when its source file has no execute bit", function()
    local source_path = scratch_dir .. "/source/scripts/probe.sh"
    write_raw(source_path, "#!/usr/bin/env bash")
    vim.fn.setfperm(source_path, "rw-r--r--")

    local manifest = { provides = { scripts = { "probe.sh" } } }
    loader.copy_category("scripts", manifest, scratch_dir .. "/source", scratch_dir .. "/target", nil, {})

    assert.equals("rwxr-xr-x", vim.fn.getfperm(scratch_dir .. "/target/scripts/probe.sh"))
  end)
end)
