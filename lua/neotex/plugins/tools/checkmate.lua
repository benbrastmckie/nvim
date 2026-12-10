-----------------------------------------------------------
-- Checkmate Plugin
--
-- This module configures checkmate.nvim, a markdown todo-list state
-- machine. It powers the floating todo checklist popup (<leader>tt,
-- wired in snacks/init.lua + which-key.lua) and nowhere else: the
-- `files` patterns below are deliberately left at their narrow stock
-- defaults rather than widened to `*.md` (see the comment at `files`
-- below for why).
--
-- The default `<leader>T*` keymap group is disabled (`keys = false`)
-- because `<leader>T` is already the TEMPLATES group (tex filetype
-- only) in this config; checkmate's own buffer-local bindings
-- (<C-n>/<A-n> cycling, the render-markdown checkbox-module toggle)
-- are wired below, scoped to the popup buffer only.
--
-- `M.popup_path` is this config's single source of truth for the
-- popup's fixed file path: `which-key.lua`'s <leader>tt entry and
-- `keymaps.lua`'s set_markdown_keymaps guard both read it from here
-- rather than each carrying their own copy of the literal.
-----------------------------------------------------------

-- Forward-declared (not `local M = { ... }` in one statement): the `config` closure
-- below reads `M.popup_path`, and a closure defined inside a single `local M = {...}`
-- statement captures the enclosing scope's `M` (a global, since the local isn't in
-- scope until the statement completes) rather than this table -- it would see `nil`.
local M
M = {
  "bngarren/checkmate.nvim",
  ft = "markdown", -- lazy-loads on markdown filetype; file-pattern match below gates activation
  keys = false,    -- suppress the stock <leader>T* group (mnemonic collision with TEMPLATES group)
  opts = {
    -- `files` is intentionally left unset so checkmate's stock narrow defaults govern
    -- (`todo`, `TODO`, `todo.md`, `TODO.md`, `*.todo`, `*.todo.md`). Widening this to `*.md`
    -- was considered and rejected empirically -- see the research report's F2-F4 findings:
    -- checkmate's <CR> list-continuation only engages on lines that already carry a checkbox
    -- marker, and it neither renumbers ordered lists nor collapses empty bullets, so autolist's
    -- regex checkbox cycle and renumbering would still be required everywhere else. A future
    -- edit widening `files` to `*.md` would silently break plain-bullet continuation and
    -- ordered-list renumbering repository-wide -- re-read F2-F4 before touching this.
    todo_states = {
      unchecked = { marker = "□", order = 1 },
      checked = { marker = "✔", order = 2 },
      in_progress = {
        marker = "◐",
        markdown = ".",
        type = "incomplete", -- counts as "not done"
        order = 3,
      },
      on_hold = {
        marker = "⏸",
        markdown = ":",
        type = "inactive", -- excluded from completion counts
        order = 4,
      },
    },
  },
  config = function(_, opts)
    require("checkmate").setup(opts)

    local popup_path = M.popup_path
    local resolved_popup_path = vim.fn.fnamemodify(popup_path, ":p")

    -- Resolve the two popup overlaps that apply inside checkmate's own buffer-local
    -- scope (the <CR>/autolist overlap is resolved in keymaps.lua, which owns the
    -- install site for autolist's maps):
    --   1. <C-n>/<A-n> rebound to checkmate's own next/previous state cycling, so the
    --      existing autolist-era muscle memory still works inside the popup.
    --   2. render-markdown's rendering disabled for the popup buffer (tidiness, not a
    --      bug fix -- checkmate mutates buffer text rather than overlaying it, so there
    --      is no literal `[ ]` for render-markdown's checkbox module to double-render;
    --      this just avoids render-markdown drawing over a buffer checkmate already owns).
    local function setup_popup_overlaps(bufnr)
      local bufname = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":p")
      if bufname ~= resolved_popup_path then
        return
      end

      vim.keymap.set({ "n", "v" }, "<C-n>", function()
        require("checkmate").cycle()
      end, { buffer = bufnr, desc = "Cycle todo state forward" })

      vim.keymap.set({ "n", "v" }, "<A-n>", function()
        require("checkmate").cycle({ backward = true })
      end, { buffer = bufnr, desc = "Cycle todo state backward" })

      -- Deferred one tick: render-markdown's own FileType/BufRead attach may not have
      -- run yet when this fires, and its buffer-level toggle is a no-op on an
      -- unattached buffer.
      vim.schedule(function()
        if vim.api.nvim_buf_is_valid(bufnr) then
          pcall(function()
            require("render-markdown").buf_disable(bufnr)
          end)
        end
      end)
    end

    local group = vim.api.nvim_create_augroup("CheckmatePopupOverlaps", { clear = true })
    vim.api.nvim_create_autocmd("FileType", {
      group = group,
      pattern = "markdown",
      desc = "checkmate: popup-buffer-only overlap resolution",
      callback = function(ev)
        setup_popup_overlaps(ev.buf)
      end,
    })

    -- lazy's own `ft = "markdown"` trigger only loads this plugin (running this
    -- config function) in reaction to the FileType event firing on the buffer that
    -- triggered the load -- by the time this function runs, that buffer's FileType
    -- event has already dispatched, so an autocmd registered here never re-fires for
    -- it. Apply the same setup directly to any buffer that is already markdown.
    for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_is_loaded(bufnr) and vim.bo[bufnr].filetype == "markdown" then
        setup_popup_overlaps(bufnr)
      end
    end
  end,
}

M.popup_path = vim.fn.stdpath("data") .. "/neotex-todo/todo.md"

return M
