-- Tests for neotex.config.keymaps's M.classify_terminal, the pure terminal-classification
-- predicate `_G.set_terminal_keymaps` branches on.
-- Run with: nvim --headless -c "lua require('plenary.test_harness').test_file('lua/neotex/config/keymaps_spec.lua')"

local function fresh_keymaps()
  package.loaded["neotex.config.keymaps"] = nil
  return require("neotex.config.keymaps")
end

describe("neotex.config.keymaps classify_terminal", function()
  it("is a module-level function, not closure-scoped inside setup()", function()
    local keymaps = fresh_keymaps()
    assert.equals("function", type(keymaps.classify_terminal))
  end)

  it("classifies the styled release command as 'sf1'", function()
    local keymaps = fresh_keymaps()
    local styled =
      "python3 '/home/user/.config/nvim/lua/neotex/plugins/ai/sapience/sf1_proxy.py'"
      .. " --separator blank -- sf1 --project 'x'"
    assert.equals("sf1", keymaps.classify_terminal(styled, "term://~//1:" .. styled))
  end)

  it("classifies the unstyled release command as 'sf1'", function()
    local keymaps = fresh_keymaps()
    assert.equals("sf1", keymaps.classify_terminal("sf1 --project 'x'", "term://~//1:sf1"))
  end)

  it("classifies the bare 'sf1' command as 'sf1'", function()
    local keymaps = fresh_keymaps()
    assert.equals("sf1", keymaps.classify_terminal("sf1", "term://~//1:sf1"))
  end)

  it("classifies 'sf1-dev' as 'sf1_dev'", function()
    local keymaps = fresh_keymaps()
    assert.equals("sf1_dev", keymaps.classify_terminal("sf1-dev", "term://~//1:sf1-dev"))
  end)

  it("classifies an opencode --port command as 'opencode'", function()
    local keymaps = fresh_keymaps()
    assert.equals(
      "opencode",
      keymaps.classify_terminal("opencode --port 1234", "term://~//1:opencode --port 1234")
    )
  end)

  it("classifies a nil command with a claude-bearing buffer name as 'claude'", function()
    local keymaps = fresh_keymaps()
    assert.equals("claude", keymaps.classify_terminal(nil, "term://~/.claude//1:some-shell"))
  end)

  it("classifies an aerc-bearing buffer name as 'aerc'", function()
    local keymaps = fresh_keymaps()
    assert.equals("aerc", keymaps.classify_terminal(nil, "term://~//1:aerc"))
  end)

  it("classifies an unrelated command as 'generic'", function()
    local keymaps = fresh_keymaps()
    assert.equals(
      "generic",
      keymaps.classify_terminal("sh -c 'sleep 5'", "term://~//1:sh -c 'sleep 5'")
    )
  end)

  it(
    "Decision 1: the styled release command inside a claude-bearing buffer name "
      .. "classifies as 'sf1', not 'claude' (command-string-first precedence)",
    function()
      local keymaps = fresh_keymaps()
      local styled =
        "python3 '/home/user/.config/nvim/lua/neotex/plugins/ai/sapience/sf1_proxy.py'"
        .. " --separator blank -- sf1 --project 'claude-project'"
      assert.equals(
        "sf1",
        keymaps.classify_terminal(styled, "term://~/claude-project//1:" .. styled)
      )
    end
  )
end)

describe("neotex.config.keymaps claude_buffer_dir", function()
  it("extracts the launch dir from a multi-instance claude-code.nvim buffer name", function()
    local keymaps = fresh_keymaps()
    assert.equals(
      "/home/benjamin/Projects/Sapience/sapience-app",
      keymaps.claude_buffer_dir(
        "/home/benjamin/Projects/Sapience/sapience-app/"
          .. "claude-code--home-benjamin-Projects-Sapience-sapience-app"
      )
    )
  end)

  it("extracts the launch dir from the single-instance bare name", function()
    local keymaps = fresh_keymaps()
    assert.equals(
      "/home/user/project",
      keymaps.claude_buffer_dir("/home/user/project/claude-code")
    )
  end)

  it("returns nil for a term:// name, a relative name, and nil", function()
    local keymaps = fresh_keymaps()
    assert.is_nil(keymaps.claude_buffer_dir("term:///home/user/project//12345:claude"))
    assert.is_nil(keymaps.claude_buffer_dir("claude-code-x"))
    assert.is_nil(keymaps.claude_buffer_dir(nil))
  end)
end)

describe("neotex.config.keymaps find_recap_script", function()
  it("returns nil for a nil or empty directory", function()
    local keymaps = fresh_keymaps()
    assert.is_nil(keymaps.find_recap_script(nil))
    assert.is_nil(keymaps.find_recap_script(""))
  end)

  it("finds the script from a subdirectory of a deployed repo", function()
    local keymaps = fresh_keymaps()
    local root = vim.fn.tempname()
    vim.fn.mkdir(root .. "/.claude/scripts", "p")
    vim.fn.writefile({ "#!/usr/bin/env bash" }, root .. "/.claude/scripts/orchestrate-recap.sh")
    vim.fn.mkdir(root .. "/lua/deep", "p")
    assert.equals(
      vim.fn.resolve(root) .. "/.claude/scripts/orchestrate-recap.sh",
      keymaps.find_recap_script(root .. "/lua/deep")
    )
    vim.fn.delete(root, "rf")
  end)

  it("returns nil when no ancestor carries the script", function()
    local keymaps = fresh_keymaps()
    local root = vim.fn.tempname()
    vim.fn.mkdir(root, "p")
    assert.is_nil(keymaps.find_recap_script(root))
    vim.fn.delete(root, "rf")
  end)
end)

describe("neotex.config.keymaps terminal_cwd", function()
  it("extracts the cwd from a normal absolute-path buffer name", function()
    local keymaps = fresh_keymaps()
    assert.equals(
      "/home/user/project",
      keymaps.terminal_cwd("term:///home/user/project//12345:claude")
    )
  end)

  it("returns nil for a non-term:// buffer name", function()
    local keymaps = fresh_keymaps()
    assert.is_nil(keymaps.terminal_cwd("some-shell"))
    assert.is_nil(keymaps.terminal_cwd(nil))
  end)

  it(
    "known limitation: a cwd containing a literal '//' is mis-split at the first '//', "
      .. "since the pattern is non-greedy up to the first `//<pid>:` boundary -- not expected "
      .. "in practice (no real filesystem path contains a literal '//' segment), documented "
      .. "here rather than guarded against in code",
    function()
      local keymaps = fresh_keymaps()
      assert.equals(
        "/home/user//weird",
        keymaps.terminal_cwd("term:///home/user//weird//12345:claude")
      )
    end
  )
end)
