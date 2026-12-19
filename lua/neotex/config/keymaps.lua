-- neotex.config.keymaps
-- Centralized non-leader keybinding configuration
-- This module contains ALL non-leader keybindings for consistent management

--[[ KEYBINDINGS - COMPLETE REFERENCE
-----------------------------------------------------------

COMPLETE DOCUMENTATION: See docs/MAPPINGS.md for comprehensive keybinding reference
Please maintain consistency between this file and docs/MAPPINGS.md when making changes.

This file is the SINGLE SOURCE OF TRUTH for all non-leader keybindings in the configuration.
Leader-key mappings are defined in plugins/editor/which-key.lua for which-key integration.

Organization:
- Global keymaps use the `map()` function with descriptions
- Buffer-specific maps use `buf_map()` in setup functions (e.g., `set_terminal_keymaps()`)
- Plugin files should have empty `keys = {}` tables to prevent conflicting mappings
- AI assistant toggles (Claude Code, OpenCode) are defined globally in this file

----------------------------------------------------------------------------------
AI/ASSISTANT GLOBAL KEYBINDINGS                | DESCRIPTION
----------------------------------------------------------------------------------
<C-CR>                                          | Unified AI tool picker
<leader>ad                                      | SF-1 agent system dashboard (read-only:
                                                | goals, milestones and tasks per repository)
<leader>al                                      | AI load commands/agents picker
<leader>as                                      | SF-1 Sapience chat toggle (pickers when
                                                | neither variant is running)
<leader>aS                                      | SF-1 variant picker (release/dev)

----------------------------------------------------------------------------------
TERMINAL MODE KEYBINDINGS                      | DESCRIPTION
----------------------------------------------------------------------------------
<Esc>                                          | Exit terminal mode to normal mode (not sent
                                                | for Claude Code or aerc, which handle it
                                                | internally)
<C-t>                                          | Toggle terminal window
<C-h>, <C-j>, <C-k>, <C-l>                     | Navigate between windows (generic/Claude Code
                                                | terminals); OpenCode and SF-1 dev use <C-j>/<C-k>
                                                | as menu up/down instead; SF-1 release takes only
                                                | <C-h> (readline owns the rest); aerc takes none
<C-u>, <C-d>                                   | SF-1 dev only: scroll the OpenCode message
                                                | output half a page, wherever the input
                                                | cursor is
<M-h>, <M-l>, <M-Left>, <M-Right>              | Resize terminal window horizontally
<C-q>                                          | Claude Code terminals only: play the latest
                                                | orchestration recap (press again to stop)

----------------------------------------------------------------------------------
GENERAL KEYBINDINGS                            | DESCRIPTION
----------------------------------------------------------------------------------
<Space>                                        | Leader key for command sequences
<C-z>                                          | Disabled (prevents accidental suspension)
<C-t>                                          | Toggle terminal window
<C-s>                                          | Show spelling suggestions with Telescope
<CR> (Enter)                                   | Clear search highlighting
<C-p>                                          | Find files with Telescope
<C-;>                                          | Toggle comments for current line/selection
<S-m>                                          | Show help for word under cursor
<C-m>                                          | Search man pages with Telescope

----------------------------------------------------------------------------------
NAVIGATION KEYBINDINGS                         | DESCRIPTION
----------------------------------------------------------------------------------
Y                                              | Yank (copy) from cursor to end of line
E                                              | Go to end of previous word
m                                              | Center cursor at top of screen
<C-h>, <C-j>, <C-k>, <C-l>                    | Navigate between windows
<A-Left>, <A-Right>, <A-h>, <A-l>             | Resize window horizontally
<Tab>                                          | Go to next buffer (by modified time)
<S-Tab>                                        | Go to previous buffer (by modified time)
<C-u>, <C-d>                                   | Scroll half-page up/down (with centering)
<S-h>, <S-l>                                   | Go to start/end of display line
J, K                                           | Navigate display lines (respects wrapping)

----------------------------------------------------------------------------------
TEXT MANIPULATION                              | DESCRIPTION
----------------------------------------------------------------------------------
<A-j>, <A-k>                                   | Move current line or selection up/down
<, >                                           | Decrease/increase indentation (preserves selection)

----------------------------------------------------------------------------------
MARKDOWN-SPECIFIC KEYBINDINGS                  | DESCRIPTION
----------------------------------------------------------------------------------
<CR> (Enter)                                   | Create new bullet point
o                                              | Create new bullet point below
O                                              | Create new bullet point above
<Tab>                                          | Indent bullet and recalculate numbers
<S-Tab>                                        | Unindent bullet and recalculate numbers
dd                                             | Delete line and recalculate list numbers
d (visual mode)                                | Delete selection and recalculate numbers
<C-n>                                          | Toggle checkbox status ([ ] ↔ [x])
<C-CR>                                          | Unified AI tool picker
<leader>al                                      | AI load commands/agents picker
--]]

local M = {}

--- Classify a terminal buffer for `set_terminal_keymaps`, returning one of six
--- labels. Pure: reads no buffer, window, or global state, so it can be
--- called directly from a headless spec with plain strings.
---
--- Checks the command string first, then the buffer name, per the measured
--- finding that a snacks terminal's buffer name has the shape
--- `term://<cwd>//<pid>:<cmd>` -- it embeds BOTH the working directory and
--- the entire command, so an unanchored buffer-name match (e.g. `claude`)
--- would also fire on a cwd or a command containing that substring. Claude
--- Code manages its own terminal (no `snacks_terminal` buffer variable), so
--- `cmd_str` is nil for it and it still falls through to the buffer-name
--- checks below -- this ordering changes nothing for Claude Code's own path.
---@param cmd_str string|nil The terminal's launch command (joined from
---  `vim.b.snacks_terminal.cmd`/`.args`), or nil when no `snacks_terminal`
---  buffer variable exists.
---@param bufname string The terminal buffer's name.
---@return "opencode"|"sf1_dev"|"sf1"|"claude"|"aerc"|"generic" label
function M.classify_terminal(cmd_str, bufname)
  bufname = bufname or ""

  if cmd_str then
    if cmd_str:match("opencode%s+%-%-port") then
      return "opencode"
    end
    -- Anchored at the start so a terminal whose cmd merely *contains*
    -- "sf1-dev" later does not capture this branch. Checked before "sf1"
    -- below so "sf1-dev" is never misclassified as the release variant.
    if cmd_str:match("^sf1%-dev") then
      return "sf1_dev"
    end
    -- The styled release command (`python3 '<path>/sf1_proxy.py' ... -- sf1
    -- ...`) does not begin with "sf1", so it is matched by the proxy-path
    -- substring; the unstyled forms are anchored at the start.
    if cmd_str:match("sf1_proxy%.py") or cmd_str:match("^sf1%s") or cmd_str == "sf1" then
      return "sf1"
    end
  end

  if bufname:match("claude") or bufname:match("ClaudeCode") then
    return "claude"
  end
  if bufname:match("aerc") then
    return "aerc"
  end

  return "generic"
end

--- Extract the working directory a terminal buffer was launched in, from the buffer's own
--- name. Pure: reads no buffer, window, or global state, so it can be called directly from a
--- headless spec with plain strings.
---
--- Neovim's own `:terminal` buffer naming convention is `term://<cwd>//<pid>:<cmd>` (see
--- `M.classify_terminal`'s doc comment above for the measured citation); this extracts the
--- `<cwd>` segment non-greedily up to the first `//<pid>:` boundary, so it is the exact
--- directory the terminal was launched in -- never `vim.fn.getcwd()` (which can diverge after
--- a `:cd`/`:tcd`/`:lcd`) and never a `.git`-root walk (a terminal buffer name is not a
--- filesystem path to walk upward from).
---@param bufname string The terminal buffer's name.
---@return string|nil cwd The launch directory, or nil if `bufname` does not match the
---  `term://<cwd>//<pid>:<cmd>` shape.
function M.terminal_cwd(bufname)
  return (bufname or ""):match("^term://(.-)//%d+:")
end

--- Extract the launch directory from a claude-code.nvim terminal buffer name.
---
--- claude-code.nvim does not use Neovim's own `term://` naming: it calls
--- `nvim_buf_set_name(bufnr, "claude-code-<instance_id>")` with every non-alphanumeric
--- character of `instance_id` rewritten to `-` (see the plugin's
--- `lua/claude-code/terminal.lua` `generate_buffer_name`), or the bare name `claude-code`
--- when `git.multi_instance` is off. Neovim expands that relative name against the cwd in
--- force when the name is set, so the resulting absolute buffer name is
--- `<launch dir>/claude-code[-<slug>]`. The slug itself is NOT invertible (both `/` and `.`
--- collapse to `-`), so this reads the directory prefix -- which is exact -- and discards it.
---@param bufname string The terminal buffer's name.
---@return string|nil dir The launch directory, or nil if `bufname` is not a claude-code.nvim
---  buffer name.
function M.claude_buffer_dir(bufname)
  return (bufname or ""):match("^(/.*)/claude%-code[%w%-_]*$")
end

--- Walk upward from `dir` looking for a deployed `.claude/scripts/orchestrate-recap.sh`.
--- A Claude Code terminal is frequently launched from a subdirectory of the repository that
--- owns the agent system, so the first readable script at or above `dir` is the right one.
--- Bounded by reaching the filesystem root; returns nil when no ancestor carries the script.
---@param dir string|nil Absolute directory to start from.
---@return string|nil script_path Absolute path to the script, or nil.
function M.find_recap_script(dir)
  if not dir or dir == "" then
    return nil
  end
  local current = vim.fn.fnamemodify(vim.fn.expand(dir), ":p"):gsub("/$", "")
  while current ~= "" do
    local candidate = current .. "/.claude/scripts/orchestrate-recap.sh"
    if vim.fn.filereadable(candidate) == 1 then
      return candidate
    end
    local parent = vim.fn.fnamemodify(current, ":h")
    if parent == current then
      return nil
    end
    current = parent
  end
  return nil
end

--- Resolve the directory the CURRENT terminal buffer was launched in, trying each naming
--- and runtime source in descending order of precision:
---   1. Neovim's own `term://<cwd>//<pid>:<cmd>` name (`M.terminal_cwd`) -- exact.
---   2. claude-code.nvim's `<launch dir>/claude-code[-<slug>]` name (`M.claude_buffer_dir`)
---      -- exact for the cwd at buffer-creation time.
---   3. `/proc/<terminal job pid>/cwd` -- the live working directory of the terminal's own
---      job, used when neither name shape matches (Linux only; a failed readlink falls
---      through).
---   4. `vim.fn.getcwd()` -- last resort, which can diverge from the terminal's repository
---      after a `:cd`/`:tcd`/`:lcd`.
---@return string|nil dir
function M.resolve_terminal_dir()
  local bufname = vim.api.nvim_buf_get_name(0)

  local dir = M.terminal_cwd(bufname) or M.claude_buffer_dir(bufname)
  if dir then
    return dir
  end

  local ok, pid = pcall(function()
    return vim.b.terminal_job_pid or vim.fn.jobpid(vim.b.terminal_job_id)
  end)
  if ok and pid and pid > 0 then
    local resolved = vim.loop.fs_realpath("/proc/" .. pid .. "/cwd")
    if resolved then
      return resolved
    end
  end

  return vim.fn.getcwd()
end

--- Play the latest orchestration recap through `tts.lua`'s text seam.
---
--- Resolves the CURRENT buffer's own repository via `M.resolve_terminal_dir` plus
--- `M.find_recap_script` (invoked from a buffer-local `t`-mode map, so buffer 0 is always the
--- terminal the key was pressed in), shells out synchronously to that repository's deployed
--- `.claude/scripts/orchestrate-recap.sh` with `TTS_ENABLED=0` (text-only: the script's own
--- three-branch resolution ladder, exit codes and `--write` mode are untouched -- this only
--- ever reaches its default speak-mode branch with audio suppressed), and speaks the captured
--- stdout via `require('neotex.util.tts').toggle({ text = ... })`. When no ancestor of the
--- resolved directory carries the script, a named `vim.notify` at ERROR level reports the
--- directory that was searched -- never silence. When the script resolves to no recap text at
--- all, a plain "[recap] No recap" INFO notice is issued and nothing is spoken.
---
--- The press-again-to-stop half of the binding is handled FIRST, before the script is run at
--- all: stopping must not depend on what the script returns, or an empty recap would leave an
--- in-progress playback unstoppable from the same key.
function M._play_recap()
  local tts = require("neotex.util.tts")
  if tts.is_playing() then
    tts.stop()
    return
  end

  local dir = M.resolve_terminal_dir()
  local script_path = M.find_recap_script(dir)
  if not script_path then
    vim.notify(
      "[recap] no .claude/scripts/orchestrate-recap.sh at or above " .. tostring(dir)
        .. " -- is this a deployed agent-system repo?",
      vim.log.levels.ERROR
    )
    return
  end

  local text = vim.fn.system(
    string.format("TTS_ENABLED=0 %s", vim.fn.shellescape(script_path))
  )
  if not text or text:gsub("%s+", "") == "" then
    vim.notify("[recap] No recap", vim.log.levels.INFO)
    return
  end

  tts.start({ text = text })
end

function M.setup()
  ------------------------------------------
  -- HELPER FUNCTIONS FOR KEYMAP SETUP   --
  ------------------------------------------
  local opts = { noremap = true, silent = true }

  -- Helper function for global keymap definitions with descriptions
  local function map(mode, key, cmd, options, description)
    local opts = vim.tbl_deep_extend("force",
      { noremap = true, silent = true, desc = description },
      options or {}
    )
    vim.keymap.set(mode, key, cmd, opts)
  end

  -- Helper function for buffer-local keymap definitions
  local function buf_map(bufnr, mode, key, cmd, description)
    vim.api.nvim_buf_set_keymap(
      bufnr or 0,
      mode,
      key,
      cmd,
      { noremap = true, silent = true, desc = description }
    )
  end

  ----------------------------------------
  -- BUFFER-SPECIFIC KEYMAP FUNCTIONS  --
  ----------------------------------------

  -- Terminal-specific keybindings (called by terminal filetype autocmd)
  function _G.set_terminal_keymaps()
    -- Lock terminal window to prevent buffer switching
    vim.wo.winfixbuf = true

    -- Check terminal type for specialized keybindings
    local bufname = vim.api.nvim_buf_get_name(0)
    local cmd_str = nil
    if vim.b.snacks_terminal then
      local cmd = vim.b.snacks_terminal.cmd or vim.b.snacks_terminal.args or {}
      cmd_str = type(cmd) == "table" and table.concat(cmd, " ") or tostring(cmd)
    end
    local label = M.classify_terminal(cmd_str, bufname)

    -- Terminal navigation
    -- Skip escape mapping for Claude Code to allow its internal normal mode
    -- Skip escape mapping for aerc to allow its own menu/mode handling
    if label ~= "claude" and label ~= "aerc" then
      buf_map(0, "t", "<Esc>", "<C-\\><C-n>", "Exit terminal mode")
      -- In normal mode, Esc sends escape to the terminal app (for closing menus)
      buf_map(0, "n", "<Esc>", "i<Esc><C-\\><C-n>", "Send Esc to terminal app")
    end

    -- OpenCode terminals: Ctrl+j/k send arrow keys for menu navigation
    -- Other terminals: Ctrl+hjkl for window navigation
    if label == "opencode" then
      buf_map(0, "t", "<C-j>", "<Down>", "Menu down")
      buf_map(0, "t", "<C-k>", "<Up>", "Menu up")
      buf_map(0, "t", "<C-h>", "<Cmd>wincmd h<CR>", "Navigate left")
      buf_map(0, "t", "<C-l>", "<Cmd>wincmd l<CR>", "Navigate right")
      buf_map(0, "t", "<C-g>", "<cmd>lua require('opencode').toggle()<CR>", "Toggle Opencode")
    elseif label == "sf1_dev" then
      -- sf1-dev runs the OpenCode TUI (the SF-1 plugin and task engine
      -- loaded into opencode's own TUI), so it gets the same four safe
      -- menu/navigation maps as the `opencode` branch above. <C-g> is
      -- deliberately left unmapped: the opencode branch's <C-g> toggles the
      -- EMBEDDED opencode.nvim terminal, which would toggle a different
      -- terminal from inside this one. The <Esc> remap above is NOT skipped
      -- for this label either, matching the `opencode` branch -- this is
      -- the one behavior confirmed by hand rather than headlessly.
      buf_map(0, "t", "<C-j>", "<Down>", "Menu down")
      buf_map(0, "t", "<C-k>", "<Up>", "Menu up")
      buf_map(0, "t", "<C-h>", "<Cmd>wincmd h<CR>", "Navigate left")
      buf_map(0, "t", "<C-l>", "<Cmd>wincmd l<CR>", "Navigate right")
      -- <C-u>/<C-d> scroll the message output by half a page wherever the
      -- input cursor is, as in the rest of this config. They are sent as
      -- ESC+<C-u>/<C-d>, i.e. ctrl+alt+u / ctrl+alt+d, OpenCode's own
      -- session.half.page.up/down defaults, so no OpenCode keybind changes.
      -- OpenCode never sees a bare ctrl+u / ctrl+d: delete-to-line-start,
      -- delete-char and the ctrl+d app.exit default are all unreachable here.
      -- Not applied to the `opencode` label: that config uses ctrl+d as its
      -- leader key, which this would swallow.
      buf_map(0, "t", "<C-u>", "<Esc><C-u>", "Scroll output up")
      buf_map(0, "t", "<C-d>", "<Esc><C-d>", "Scroll output down")
    elseif label == "sf1" then
      -- sf1 drives a readline REPL on its default emacs keymap (it imports
      -- readline but binds no keys of its own), so three of the four carry a
      -- real binding and stay unmapped: <C-j> is accept-line, which SUBMITS
      -- the line, <C-k> is kill-line, and <C-l> is clear-screen -- the only
      -- screen clear sf1 has, since it ships no /clear command.
      --
      -- <C-h> is the one safe exception. It is readline's
      -- backward-delete-char, but the Backspace KEY sends 0x7f, which
      -- readline binds separately, so backspace keeps working; and sf1 sits
      -- in the right sidebar, making leftward the only navigation direction
      -- needed to leave it. Each unmapped key above also stays reachable as
      -- <C-\><key> (see :help terminal-input).
      buf_map(0, "t", "<C-h>", "<Cmd>wincmd h<CR>", "Navigate left")
    elseif label == "aerc" then
      -- Leave <C-hjkl> unmapped so aerc receives them for its own navigation
    else
      buf_map(0, "t", "<C-h>", "<Cmd>wincmd h<CR>", "Navigate left")
      buf_map(0, "t", "<C-j>", "<Cmd>wincmd j<CR>", "Navigate down")
      buf_map(0, "t", "<C-k>", "<Cmd>wincmd k<CR>", "Navigate up")
      buf_map(0, "t", "<C-l>", "<Cmd>wincmd l<CR>", "Navigate right")
    end

    -- Terminal resizing
    buf_map(0, "t", "<M-Right>", "<Cmd>vertical resize -2<CR>", "Resize right")
    buf_map(0, "t", "<M-Left>", "<Cmd>vertical resize +2<CR>", "Resize left")
    buf_map(0, "t", "<M-l>", "<Cmd>vertical resize -2<CR>", "Resize right")
    buf_map(0, "t", "<M-h>", "<Cmd>vertical resize +2<CR>", "Resize left")

    -- Recap playback: scoped to the `claude` label only (not global like <C-t>/<M-*> above),
    -- since the feature's whole point is "inside a Claude Code terminal" -- a global map would
    -- also fire inside opencode/sf1/sf1_dev/aerc terminals, none of which relate to the recap
    -- feature and some of which reserve keys for their own app (e.g. sf1's readline emacs
    -- keymap, where <C-q> is not bound but neighbouring control keys carry real bindings).
    -- A separate `if` here, rather than folding into the <C-hjkl> label chain above, keeps that
    -- chain's one concern (window-nav vs. app passthrough) undisturbed.
    --
    -- <C-q> is the ONLY Ctrl-letter free on both sides. Claude Code's Chat context binds
    -- essentially every other one (a b c d e g j k l n o p r s t u v w y z, the <C-x> chord
    -- prefix, and the reserved c d m [ i h); <C-f> is free in Chat but bound in Claude Code's
    -- agent view, so taking it here would swallow that. <C-q> is unbound by Claude Code and
    -- unused in terminal mode anywhere in this config. Its one theoretical risk is XON/XOFF
    -- flow control, which does not apply: Neovim's own tty is in raw mode (IXON cleared), and
    -- this buffer-local map consumes the key before it reaches the terminal's line discipline.
    -- If a future terminal/protocol setup does swallow it, <M-u> is the vetted fallback --
    -- right-hand, and free in both this config and Claude Code's Chat context.
    if label == "claude" then
      buf_map(0, "t", "<C-q>", "<Cmd>lua require('neotex.config.keymaps')._play_recap()<CR>",
        "Play latest orchestration recap")
    end
  end

  -- Markdown-specific keybindings (called by markdown filetype autocmd)
  function _G.set_markdown_keymaps()
    -- The todo popup is a checkmate-owned buffer (see checkmate.lua's config function
    -- for its own buffer-local <C-n>/<A-n> and render-markdown handling): never install
    -- autolist's buffer-local maps there, so the two state machines never contend for
    -- the same keys in the same buffer. Resolve both sides with ":p" so a symlinked or
    -- relative-opened path still matches. The path is sourced from checkmate.lua -- the
    -- single place that value is defined -- rather than duplicated here.
    local checkmate_ok, checkmate_spec = pcall(require, "neotex.plugins.tools.checkmate")
    if checkmate_ok and checkmate_spec.popup_path then
      local current = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":p")
      local popup = vim.fn.fnamemodify(checkmate_spec.popup_path, ":p")
      if current == popup then
        return
      end
    end

    -- Attempt to load autolist module for intelligent list management
    local ok, autolist = pcall(require, "neotex.plugins.tools.autolist.util")

    -- Configure markdown-appropriate tab settings
    vim.opt.tabstop = 2
    vim.opt.shiftwidth = 2
    vim.opt.softtabstop = 2

    -- Configure keybindings with autolist integration if available
    if ok and autolist and autolist.operations then
      -- Smart list management through autolist handlers

      -- Intelligent Enter key handling for list continuation
      vim.keymap.set("i", "<CR>", autolist.operations.enter_handler,
        { expr = true, buffer = true, desc = "Smart list handling for Enter" })

      -- Smart tab handling for list indentation
      vim.keymap.set("i", "<Tab>", autolist.operations.tab_handler,
        { expr = true, buffer = true, desc = "Smart list indent" })

      vim.keymap.set("i", "<S-Tab>", autolist.operations.shift_tab_handler,
        { expr = true, buffer = true, desc = "Smart list unindent" })

      vim.keymap.set("i", "<C-D>", autolist.operations.shift_tab_handler,
        { expr = true, buffer = true, desc = "Smart list unindent (C-D)" })

      -- Normal mode list operations
      vim.keymap.set("n", "<C-n>", "<cmd>AutolistIncrementCheckbox<CR>",
        { buffer = true, desc = "Increment checkbox" })

      vim.keymap.set("n", "<A-n>", "<cmd>AutolistDecrementCheckbox<CR>",
        { buffer = true, desc = "Decrement checkbox" })

      vim.keymap.set("n", "o", "o<cmd>AutolistNewBullet<cr>",
        { buffer = true, desc = "New bullet below" })

      vim.keymap.set("n", "O", "O<cmd>AutolistNewBulletBefore<cr>",
        { buffer = true, desc = "New bullet above" })

      vim.keymap.set("n", ">", "><cmd>AutolistRecalculate<cr>",
        { buffer = true, desc = "Indent bullet" })

      vim.keymap.set("n", "<", "<<cmd>AutolistRecalculate<cr>",
        { buffer = true, desc = "Unindent bullet" })

      -- List recalculation is handled by <leader>rr in which-key

      -- Smart deletion that maintains list consistency
      vim.keymap.set("n", "dd", "dd<cmd>AutolistRecalculate<cr>",
        { buffer = true, desc = "Delete and recalculate" })

      vim.keymap.set("v", "d", "d<cmd>AutolistRecalculate<cr>",
        { buffer = true, desc = "Delete and recalculate" })
    else
      -- The autolist util module failed to load (the pcall above returned false), which means
      -- list_operations.lua -- and therefore the AutolistNewBullet/AutolistNewBulletBefore
      -- commands these fallback maps would have called -- are unavailable too. Surface the
      -- real failure instead of installing maps that would silently do nothing.
      vim.notify(
        "neotex.plugins.tools.autolist.util failed to load; markdown list keymaps not installed",
        vim.log.levels.ERROR
      )
      return
    end
  end

  ---------------------------------
  -- GLOBAL KEYBOARD MAPPINGS   --
  ---------------------------------

  -- Disable potentially problematic default mappings
  map("n", "<C-z>", "<nop>", {}, "Disable suspend")
  map("n", "gc", "<nop>", {}, "Disable gc mappings")
  map("n", "gcc", "<nop>", {}, "Disable gcc mappings")

  -- Terminal window management
  map("n", "<C-t>", "<cmd>ToggleTerm<CR>", { remap = true }, "Toggle terminal")
  map("t", "<C-t>", "<cmd>ToggleTerm<CR>", { remap = true }, "Toggle terminal")

  -- Telescope-based spelling suggestions
  map("n", "<C-s>", function()
    require("telescope.builtin").spell_suggest(require("telescope.themes").get_cursor({
      previewer = false,
      layout_config = { width = 50, height = 15 }
    }))
  end, { remap = true }, "Spelling suggestions")

  -- Search and file finding
  map("n", "<CR>", "<cmd>noh<CR>", {}, "Clear search highlights")
  map("n", "<C-p>", "<cmd>Telescope find_files<CR>", { remap = true }, "Find files")

  -- Code commenting with mini.comment plugin
  map("n", "<C-;>", function()
    local mini_comment = require('mini.comment')
    if mini_comment.toggle_lines then
      mini_comment.toggle_lines(vim.fn.line('.'), vim.fn.line('.'))
    else
      mini_comment.toggle()
    end
  end, {}, "Toggle comment on current line")

  -- Visual mode commenting (remaps to gc from mini.comment)
  map("v", "<C-;>", "gc", { remap = true }, "Toggle comment on selection")

  -- Documentation and help access
  map("n", "<S-m>", '<cmd>Telescope help_tags cword=true<cr>', {}, "Help for word under cursor")
  map("n", "<C-m>", '<cmd>Telescope man_pages<cr>', {}, "Search man pages")

  --------------------------------
  -- AI/ASSISTANT GLOBAL KEYS --
  --------------------------------

  -- Unified AI tool picker (two-stage: Claude Code vs OpenCode)
  map("n", "<C-CR>", function()
    local picker = require("neotex.plugins.ai.shared.picker.ai-tool-picker")
    if not picker._initialized then picker.setup() end
    picker.smart_toggle()
  end, {}, "Unified AI tool picker")

  map("i", "<C-CR>", function()
    local picker = require("neotex.plugins.ai.shared.picker.ai-tool-picker")
    if not picker._initialized then picker.setup() end
    picker.smart_toggle()
  end, {}, "Unified AI tool picker")

  map("v", "<C-CR>", function()
    local picker = require("neotex.plugins.ai.shared.picker.ai-tool-picker")
    if not picker._initialized then picker.setup() end
    picker.smart_toggle()
  end, {}, "Unified AI tool picker")

  map("t", "<C-CR>", function()
    local picker = require("neotex.plugins.ai.shared.picker.ai-tool-picker")
    if not picker._initialized then picker.setup() end
    picker.smart_toggle()
  end, {}, "Unified AI tool picker")

  -- OpenCode toggle: Use <leader>aoo via which-key (preserves <C-o> for jump list)

  ------------------------
  -- TEXT EDITING KEYS --
  ------------------------

  -- Improved default text manipulation behaviors
  map("n", "Y", "y$", {}, "Yank to end of line")
  map("n", "E", "ge", {}, "Go to end of previous word")
  map("v", "Y", "y$", {}, "Yank to end of line")

  -- Screen positioning and cursor centering
  map("n", "m", "zt", {}, "Center cursor at top")
  map("v", "m", "zt", {}, "Center cursor at top")

  -- Window navigation using Ctrl+hjkl
  map("n", "<C-h>", "<C-w>h", {}, "Navigate left")
  map("n", "<C-j>", "<C-w>j", {}, "Navigate down")
  map("n", "<C-k>", "<C-w>k", {}, "Navigate up")
  map("n", "<C-l>", "<C-w>l", {}, "Navigate right")

  -- Window resizing with Alt+arrows and Alt+hl
  map("n", "<A-Left>", ":vertical resize -2<CR>", {}, "Decrease width")
  map("n", "<A-Right>", ":vertical resize +2<CR>", {}, "Increase width")
  map("n", "<A-h>", ":vertical resize -2<CR>", {}, "Decrease width")
  map("n", "<A-l>", ":vertical resize +2<CR>", {}, "Increase width")

  -- Smart buffer navigation with fallback chain
  local buffer_utils_loaded = false

  -- Attempt to load advanced buffer utilities
  local ok, buffer_utils = pcall(require, "neotex.util.buffer")
  if ok and buffer_utils and buffer_utils.goto_buffer then
    buffer_utils_loaded = true

    -- Use intelligent buffer switching (sorted by modification time)
    map("n", "<TAB>", function() buffer_utils.goto_buffer(1, 1) end, {}, "Next buffer")
    map("n", "<S-TAB>", function() buffer_utils.goto_buffer(1, -1) end, {}, "Previous buffer")

    -- Restore <C-i> for jump-forward navigation (requires Kitty keyboard protocol)
    -- Note: <C-i> and <Tab> send identical keycodes in traditional terminals.
    -- Modern keyboard protocols (Kitty, CSI u) can distinguish them.
    -- This mapping ensures <C-i> jumps forward in jump list when protocol is enabled.
    map("n", "<C-i>", "<C-i>", { noremap = true }, "Jump forward in jump list")
  end

  -- Fallback chain if advanced utils are unavailable
  if not buffer_utils_loaded then
    -- Try global function if available
    if _G.GotoBuffer then
      map("n", "<TAB>", function() _G.GotoBuffer(1, 1) end, {}, "Next buffer")
      map("n", "<S-TAB>", function() _G.GotoBuffer(1, -1) end, {}, "Previous buffer")
      map("n", "<C-i>", "<C-i>", { noremap = true }, "Jump forward in jump list")
    else
      -- Safe buffer navigation that excludes terminal and unlisted buffers
      local function safe_buffer_next()
        local buffers = vim.fn.getbufinfo({ buflisted = 1 })
        local normal_buffers = {}
        
        for _, buf in ipairs(buffers) do
          -- Only include normal buffers (not terminals)
          if vim.api.nvim_buf_is_valid(buf.bufnr) and 
             vim.api.nvim_buf_get_option(buf.bufnr, 'buftype') == '' then
            table.insert(normal_buffers, buf)
          end
        end
        
        if #normal_buffers > 1 then
          local current = vim.fn.bufnr('%')
          local current_index = 1
          for i, buf in ipairs(normal_buffers) do
            if buf.bufnr == current then
              current_index = i
              break
            end
          end
          
          local next_index = current_index >= #normal_buffers and 1 or current_index + 1
          vim.cmd('buffer ' .. normal_buffers[next_index].bufnr)
        end
      end
      
      local function safe_buffer_prev()
        local buffers = vim.fn.getbufinfo({ buflisted = 1 })
        local normal_buffers = {}
        
        for _, buf in ipairs(buffers) do
          -- Only include normal buffers (not terminals)
          if vim.api.nvim_buf_is_valid(buf.bufnr) and 
             vim.api.nvim_buf_get_option(buf.bufnr, 'buftype') == '' then
            table.insert(normal_buffers, buf)
          end
        end
        
        if #normal_buffers > 1 then
          local current = vim.fn.bufnr('%')
          local current_index = 1
          for i, buf in ipairs(normal_buffers) do
            if buf.bufnr == current then
              current_index = i
              break
            end
          end
          
          local prev_index = current_index <= 1 and #normal_buffers or current_index - 1
          vim.cmd('buffer ' .. normal_buffers[prev_index].bufnr)
        end
      end
      
      map("n", "<TAB>", safe_buffer_next, {}, "Next buffer")
      map("n", "<S-TAB>", safe_buffer_prev, {}, "Previous buffer")
      map("n", "<C-i>", "<C-i>", { noremap = true }, "Jump forward in jump list")
    end
  end

  -- Line and selection movement with Alt+jk
  map("n", "<A-j>", "<Esc>:m .+1<CR>==", {}, "Move line down")
  map("n", "<A-k>", "<Esc>:m .-2<CR>==", {}, "Move line up")
  map("x", "<A-j>", ":move '>+1<CR>gv-gv", {}, "Move selection down")
  map("x", "<A-k>", ":move '<-2<CR>gv-gv", {}, "Move selection up")
  map("v", "<A-j>", ":m'>+<CR>gv", {}, "Move selection down")
  map("v", "<A-k>", ":m-2<CR>gv", {}, "Move selection up")

  -- Enhanced scrolling that keeps cursor centered
  map("n", "<c-u>", "<c-u>zz", {}, "Scroll up with centering")
  map("n", "<c-d>", "<c-d>zz", {}, "Scroll down with centering")

  -- Quickfix list navigation (centered cursor for visibility)
  map("n", "]q", "<cmd>cnext<cr>zz", {}, "Next quickfix item")
  map("n", "[q", "<cmd>cprev<cr>zz", {}, "Previous quickfix item")
  map("n", "]Q", "<cmd>clast<cr>zz", {}, "Last quickfix item")
  map("n", "[Q", "<cmd>cfirst<cr>zz", {}, "First quickfix item")

  -- Location list navigation (buffer-local quickfix)
  map("n", "]l", "<cmd>lnext<cr>zz", {}, "Next location list item")
  map("n", "[l", "<cmd>lprev<cr>zz", {}, "Previous location list item")
  map("n", "]L", "<cmd>llast<cr>zz", {}, "Last location list item")
  map("n", "[L", "<cmd>lfirst<cr>zz", {}, "First location list item")

  -- Display line navigation (respects word wrapping)
  map("v", "<S-h>", "g^", {}, "Go to start of display line")
  map("v", "<S-l>", "g$", {}, "Go to end of display line")
  map("n", "<S-h>", "g^", {}, "Go to start of display line")
  map("n", "<S-l>", "g$", {}, "Go to end of display line")

  -- Smart indentation that preserves selection
  map("v", "<", "<gv", {}, "Decrease indent and reselect")
  map("v", ">", ">gv", {}, "Increase indent and reselect")
  map("n", "<", "<S-v><<esc>", {}, "Decrease indent for line")
  map("n", ">", "<S-v>><esc>", {}, "Increase indent for line")

  -- Visual line navigation (J/K for wrapped lines)
  map("n", "J", "gj", {}, "Move down display line")
  map("n", "K", "gk", {}, "Move up display line")
  map("v", "J", "gj", {}, "Move down display line")
  map("v", "K", "gk", {}, "Move up display line")

  return true
end

return M
