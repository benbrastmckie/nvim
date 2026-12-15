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
