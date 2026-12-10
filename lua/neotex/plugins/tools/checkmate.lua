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
-- only) in this config; checkmate's own buffer-local bindings are
-- wired separately where the popup overlaps are resolved.
-----------------------------------------------------------

return {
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
}
