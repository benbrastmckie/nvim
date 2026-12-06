# Research Report: SF-1 Launch Picker (Release vs Dev)

- **Task**: 758 - Give the SF-1 launch in Neovim a picker between the release and the dev SF-1
- **Started**: 2026-12-05T09:00:00Z
- **Completed**: 2026-12-05T09:15:59Z
- **Effort**: Medium (one new picker, one config/command-builder extension, one keymap-classification fix + extension, five doc/spec touch-ups)
- **Dependencies**: None
- **Sources/Inputs**:
  - `lua/neotex/plugins/ai/sapience-plugin.lua`, `lua/neotex/plugins/ai/sapience/init.lua`,
    `lua/neotex/plugins/ai/sapience/terminal.lua`, `lua/neotex/plugins/ai/sapience/init_spec.lua`,
    `lua/neotex/plugins/ai/sapience/README.md`, `lua/neotex/plugins/ai/sapience/sf1_proxy.py`
  - `lua/neotex/config/keymaps.lua` (`_G.set_terminal_keymaps`, header reference table)
  - `lua/neotex/plugins/editor/which-key.lua` (`<leader>a` group)
  - `lua/neotex/plugins/ai/shared/picker/ai-tool-picker.lua` (two-stage picker precedent)
  - `docs/MAPPINGS.md`
  - `~/.dotfiles/packages/sf1-dev.nix` (dev launcher wrapper, read live)
  - `~/Projects/Sapience/sf1-engine/sf1-v2/bin/sf1.ts` and `bin/sf1` (dev launcher source and
    shell shim, read live)
  - `~/.sapience/sf1.py` (vendor release CLI, read live, `--project`/`-p` argument parsing)
  - `/home/benjamin/.local/share/nvim/lazy/snacks.nvim/lua/snacks/terminal.lua` (terminal `cwd`
    default, read live)
  - `which sf1-dev`, `which sf1` (live executable checks)
- **Artifacts**: this report
- **Standards**: report-format.md, subagent-return.md
- **Landing Target**: implementation plan for task 758 (`specs/758_.../plans/`)

## Executive Summary

- `sf1-dev`'s launcher (`sf1-v2/bin/sf1.ts` line 868: `const project = process.cwd()`) takes its
  project **only** from the spawning process's working directory and accepts **no** project
  argument at all — confirmed by reading the launcher source, not assumed. Because
  `snacks.terminal`'s own default (`opts.cwd or vim.fn.getcwd(0)`, `snacks/terminal.lua:180`) is
  Neovim's cwd, launching the dev terminal through the existing backend with no extra arguments
  already lands it in the right project, with zero new cwd-plumbing needed.
- The current `is_sf1` classification in `keymaps.lua` (`cmd_str:match("^sf1")`) is a **live bug
  independent of this task**: with the default `styling.enabled = true`, the release command is
  `python3 '<path>/sf1_proxy.py' --separator blank -- sf1 --project '<name>'`, which does not
  start with `"sf1"` — so `is_sf1` is false today for the *default* configuration, and the
  release terminal silently falls through to the generic `<C-h/j/k/l>` window-nav branch instead
  of the intended single-`<C-h>` readline-safe branch. The same pattern also already matches
  `sf1-dev` (since `"sf1-dev"` starts with `"sf1"`), which is exactly the collision task item 3
  warns about.
- `vim.ui.select` and `vim.fn.executable` are core Neovim APIs, not `neotex.*` requires — so the
  release/dev picker and the dev-executable-presence check can legitimately live inside
  `lua/neotex/plugins/ai/sapience/init.lua` itself (keeping the directory liftable, per its own
  stated constraint), while only *cross-tool* coordination (hiding Claude Code/OpenCode) needs
  to stay in `sapience-plugin.lua` as it does today.
- `<leader>ac` already implements the exact "stated way to reach the picker again" pattern this
  task needs, for Claude Code vs OpenCode (`which-key.lua:286-294`, calls
  `picker.show_tool_picker()` unconditionally). The equivalent for SF-1 is a new, currently-free
  `<leader>a*` letter; candidates and the full occupied/free inventory are in Findings.
- The two acceptance-named spec categories (command construction, keymap classification) are
  both reachable without new infrastructure: `init_spec.lua` already tests command construction
  by mocking `backend.visible`/`backend.show` and inspecting the captured command string, and
  `_G.set_terminal_keymaps` is a plain global function callable headless once
  `neotex.config.keymaps` is `require`d and `.setup()` is run.

## Context & Scope

Scope: design the launch-time choice between the release `sf1` (line-REPL, proxied for turn
separators, `--project <cwd-basename>`-scoped) and the dev `sf1-dev` (OpenCode TUI with the SF-1
plugin and task engine, unproxied, implicitly cwd-scoped), per the task description's six
numbered requirements. This report gathers the facts needed to plan that work; it does not
change any file.

Out of scope (confirmed from the existing `README.md`'s own "Non-Goals" section, unchanged by
this task): SF-1 still has no entry in the `<C-CR>` two-stage Claude-Code/OpenCode picker — the
new release/dev picker is a second, independent `vim.ui.select` scoped to SF-1's own two
variants, reached through `<leader>as`/its sibling key, not through `<C-CR>`.

## Findings

### 1. The two variants, as they exist today

| | Release (`sf1`) | Dev (`sf1-dev`) |
|---|---|---|
| Binary | `sf1` on PATH (nix: `/home/benjamin/.nix-profile/bin/sf1`, confirmed executable) | `sf1-dev` on PATH (nix: `/home/benjamin/.nix-profile/bin/sf1-dev`, confirmed executable) |
| Nature | `~/.sapience/sf1.py`, a readline-driven line REPL | A `writeShellApplication` wrapper (`~/.dotfiles/packages/sf1-dev.nix`) that `exec bash`'s `sf1-v2/bin/sf1` (a one-line shim that `exec node`'s `sf1.ts`) from the mutable checkout `~/Projects/Sapience/sf1-engine` — the OpenCode v2.2.0 TUI plus the SF-1 plugin and task engine |
| Project scoping | `--project <name>`/`-p` CLI flag, parsed at `~/.sapience/sf1.py` lines 611-613; a bare `sf1` with no flag resumes the last project from `~/.sapience/sf1_state.json` | **No CLI argument at all.** `sf1.ts:868`: `const project = process.cwd()`. The comment block atop the file documents only `sf1 [--model M] [--new\|--main] [--roll]`/`sf1 install`/`doctor`/`nightly`/`status`/`smoke`/`connect-main` — no project flag exists on any subcommand. |
| Terminal cwd needed | N/A (name passed explicitly) | `snacks.terminal`'s own default (`snacks/terminal.lua:180`, `opts.cwd or vim.fn.getcwd(0)`) already spawns the job in Neovim's cwd, which is exactly what `process.cwd()` reads. No `cwd` override is needed in the window-options table `terminal.lua:_win_opts` builds. |
| Secrets/env | None of this config's concern — the vendor CLI reads its own state file | `sf1-dev.nix` reads the Anthropic key from `/run/secrets/anthropic_api_key` (sops-nix) and exports it, plus `SF1_PROVIDER=anthropic` and several `SF1_*` toggles, entirely inside the wrapper script — Neovim's integration needs to pass none of this; it is invisible to the terminal command string. |
| Proxy (`sf1_proxy.py`) | Used when `styling.enabled` (default true): wraps the REPL under a pty and rewrites specific literal output markers (`picked up:`, the `sf1 > ` / `sf1/{project} > ` prompt, a transient `\r\x1b[2K` status line — see the module's own docblock, re-verified against the live `~/.sapience/sf1.py`) to insert blank-line/rule separators between turns. | **Must never be used.** Confirmed by reading the marker table: every marker is a literal byte sequence specific to the release REPL's own stdout/stderr. A full-screen TUI's output (cursor positioning, alternate screen buffer, its own chrome) shares none of these markers, so wrapping it would at best no-op and at worst interact badly with the TUI's own screen control — consistent with the task description's framing. |

### 2. The `is_sf1` keymap-classification bug (pre-existing, independent of this task)

`lua/neotex/config/keymaps.lua:131`:
```lua
is_sf1 = cmd_str:match("^sf1") ~= nil
```
Two independent problems, both confirmed by reading the file and `init.lua`'s `_command()`
directly:

1. **It already fails to match the release terminal in the default configuration.** `_command()`
   (`sapience/init.lua`) returns, with the default `styling.enabled = true`:
   `python3 '<abs-path>/sf1_proxy.py' --separator blank -- sf1 --project '<name>'`
   — this string does not start with `"sf1"`, so `is_sf1` is `false` and the release terminal
   falls into the generic `else` branch (`<C-h/j/k/l>` all remapped to window navigation)
   instead of the intended single-`<C-h>`-only readline-safe branch the surrounding comment
   (lines 152-164) describes. Only with `styling.enabled = false` does `_command()` return the
   bare `"sf1 --project '<name>'"` that the regex was written for.
2. **It already also matches `"sf1-dev"`.** `"sf1-dev"` starts with the literal substring
   `"sf1"`, so `cmd_str:match("^sf1")` returns a truthy match for the dev terminal's cmd string
   today, before any new code is added — exactly the collision the task description's item 3
   names.

A corrected anchor needs to require either end-of-string or whitespace immediately after
`sf1` (to admit the bare/unproxied form) **and** a check for the proxy script's own path
component (to admit the proxied form), while explicitly excluding anything starting `sf1-`:
- Release match: `cmd_str:match("sf1_proxy%.py")` (proxied) `or cmd_str:match("^sf1%s") or cmd_str == "sf1"` (bare).
- Dev match: `cmd_str:match("^sf1%-dev")` (or whatever literal dev-cmd string the config ends up
  using) — deliberately checked as its own branch, not as a fallthrough of the release check.

### 3. OpenCode-style terminal handling already exists as a template, with one wrinkle

`keymaps.lua:146-151` (`is_opencode` branch) already implements exactly the "`<C-j>`/`<C-k>` as
menu arrows" behavior the task asks for the dev terminal to get:
```lua
buf_map(0, "t", "<C-j>", "<Down>", "Menu down")
buf_map(0, "t", "<C-k>", "<Up>", "Menu up")
buf_map(0, "t", "<C-h>", "<Cmd>wincmd h<CR>", "Navigate left")
buf_map(0, "t", "<C-l>", "<Cmd>wincmd l<CR>", "Navigate right")
buf_map(0, "t", "<C-g>", "<cmd>lua require('opencode').toggle()<CR>", "Toggle Opencode")
```
The `<C-g>` line is wired to the **embedded** `opencode.nvim` plugin's own toggle (the
`<C-CR>`-picker-managed OpenCode terminal, detected separately via
`cmd_str:match("opencode%s+%-%-port")`), not to anything SF-1-dev-specific — reusing this branch
verbatim for `sf1-dev` would bind `<C-g>` inside the dev terminal to toggle a *different*
terminal entirely. The `<C-j>`/`<C-k>`/`<C-h>`/`<C-l>` four lines are safe to mirror (sf1-dev is
literally the same OpenCode TUI, so its own menu-navigation expectations are identical); `<C-g>`
needs either a dev-specific binding (e.g. toggling the dev terminal itself) or to stay unmapped.

`<Esc>` handling is currently split: `is_claude` and `is_aerc` are excluded from the
`<Esc>`-remap lines (138-142) so each app keeps its own normal-mode handling; `is_opencode` is
**not** excluded, so it receives the same `<Esc>` → `<C-\><C-n>` / `i<Esc><C-\><C-n>` remap as a
plain terminal. Since `sf1-dev` runs the identical OpenCode TUI, the `is_opencode` precedent
(include it in the remap, don't special-case it like Claude/aerc) is the best-grounded default —
but this is a UI-feel claim about a live, interactive full-screen TUI that cannot be confirmed
headless; the task description's own phrasing ("checked against the TUI") already anticipates a
manual verification step here, not a headless one.

### 4. Only `vim.ui.select`/`vim.fn.executable` are involved — no `neotex.*` dependency required

`vim.ui.select` (used throughout `ai-tool-picker.lua`'s stage-1 picker) and `vim.fn.executable`
are both core Neovim APIs, never `neotex.*` requires. The directory-purity constraint in the task
description ("`lua/neotex/plugins/ai/sapience/` stays free of any `neotex.*` require beyond the
one backend line") is therefore **not violated** by placing the release/dev `vim.ui.select`
picker, the dev-executable presence check, and the mutual-exclusion-between-the-two-SF1-variants
logic inside `sapience/init.lua` itself — all of that is intrinsic to SF-1's own two-variant
behavior, independent of this host config. Only the **cross-tool** coordination — detecting and
hiding a visible Claude Code or OpenCode terminal — genuinely needs `require("claude-code")` /
`require("snacks.terminal")` lookups keyed to *this host's* other plugins, and that is exactly
what already stays in `sapience-plugin.lua`'s `hide_coding_agents` (which itself does not
`require("neotex.*")` either, but is host wiring by the stated intent, not by the letter of the
require-count rule). This gives a clean split for planning:
- Inside `sapience/init.lua` (liftable): config schema for the dev profile, the release/dev
  `vim.ui.select` picker, dev-executable detection, and closing the sibling variant's terminal
  before opening the other one (both variants' identities are derivable via the existing
  `backend.find`/`backend.visible` calls on their respective command strings — no new state
  needs to be cached, mirroring how `M.is_visible()` already re-derives state from
  `backend.visible(_command())` on every call).
- Inside `sapience-plugin.lua` (host wiring, unchanged in kind): `hide_coding_agents`, and
  registering whatever user command(s)/the `on_open` hook wire-up ends up looking like.

### 5. `<leader>a` namespace: what's occupied, what's free

Scanned every `"<leader>a<letter>"` occurrence under `lua/` (`which-key.lua`, `opencode.lua`,
`claude/core/worktree.lua`):

| Letter | Status | Bound to |
|---|---|---|
| `a` (group), `l`, `c`, `d`, `i`, `s`, `r`, `y`, `k` | Occupied (active) | group header; load-commands picker; `show_tool_picker()` (the forced Claude/OpenCode picker — direct precedent); Discord sessions; OpenCode diagnostics; `:Sf1` (today); link Discord; (other, line 337); (other, line 396) |
| `a`, `b`, `h`, `m`, `p`, `t` | Commented out (free in practice) | stale/disabled OpenCode and worktree bindings |
| `e`, `f`, `g`, `j`, `n`, `o`, `q`, `u`, `v`, `w`, `x`, `z`, `A`-`Z` variants (shift-case) | Free | — |

`<leader>ac` (`which-key.lua:286-294`) is the direct, already-shipped precedent for "a stated way
to reach the picker again": it unconditionally calls `picker.show_tool_picker()` regardless of
whether Claude or OpenCode is already running, alongside `<C-CR>`'s own smart-toggle
(`smart_toggle()`, `ai-tool-picker.lua`) which only shows the picker when *neither* tool is
running. The same two-tier shape (a plain toggle key that only pickers when nothing is running,
plus a second key that always pickers) is exactly what item 1 of the task description asks for.
Which free letter to use for SF-1's "always picker" key is left to planning; the inventory above
is the full set of currently-unused options.

### 6. `docs/MAPPINGS.md` is not named in the acceptance criteria but is already stale

`docs/MAPPINGS.md:128` documents `<leader>as` as "Toggle sf1 Sapience chat (hides a visible
coding agent)" and separately lists `<leader>at`/`<leader>av`/`<leader>aw` as active AI-group
bindings that are, per the `<leader>a[a-z]` grep above, commented out or absent from the live
`which-key.lua`/`worktree.lua` today — this file was already out of sync with the shipped
bindings before this task. `keymaps.lua`'s own header comment (line 25) independently mislabels
`<leader>as` as "AI tool session picker", which also does not match its current `:Sf1<CR>`
binding. Both are pre-existing staleness, not something this task introduced, but the task
description's item 6 ("the which-key description and the keymap table in `keymaps.lua` are
brought up to date") already requires touching the `keymaps.lua` header; bringing
`docs/MAPPINGS.md` into sync for the same entry at the same time is a low-cost consistency
follow-through given the file's own header note ("Please maintain consistency between this file
and `docs/MAPPINGS.md`").

### 7. Test-coverage reachability (acceptance: "headless specs cover the command built for each
variant ... and the keymap classification of both terminals")

- **Command construction**: `init_spec.lua` already demonstrates the exact pattern needed —
  stub `backend.visible`/`backend.show` to capture the command string `_command()` (or its
  future per-variant equivalent) produces, then assert on substrings (`sf1_proxy%.py`,
  `%-%-separator blank`, the `--`-terminator-before-argv ordering, or — for the dev variant — the
  *absence* of `sf1_proxy.py` anywhere in the string and the absence of any `--project` argument).
  No new test infrastructure is needed; this is an extension of the existing `describe` blocks.
- **Keymap classification**: `_G.set_terminal_keymaps` (`keymaps.lua:116`) is a plain global
  function, set once `neotex.config.keymaps`'s `M.setup()` runs (wired via
  `neotex.config.init`'s module list, confirmed by reading `init.lua:43`). A headless spec can
  `require("neotex.config.keymaps").setup()` once, then for each terminal-classification case
  set `vim.b.snacks_terminal = { cmd = "<the cmd string>" }` on a scratch buffer, call
  `_G.set_terminal_keymaps()`, and assert on the resulting buffer-local terminal-mode keymaps via
  `vim.api.nvim_buf_get_keymap(0, "t")` (e.g., dev terminal has a `<C-j>` mapped to `<Down>`;
  release terminal does not). Extracting the `is_claude`/`is_opencode`/`is_sf1`/`is_sf1_dev`
  boolean logic into a small pure helper (taking just the `cmd_str`/`bufname` and returning a
  classification label) would make this materially easier to assert against directly, without
  needing to inspect keymap side effects — a refactor worth considering at plan time, not
  required by the acceptance wording itself.

## Decisions

- None made by this research phase — the file-organization split in Finding 4 (variant/picker
  logic inside `sapience/init.lua`, cross-tool hiding inside `sapience-plugin.lua`) and the
  free-letter choice in Finding 5 are recommendations for the plan to adopt or override, not
  decisions already taken.

## Recommendations

1. Fix the `is_sf1` classification bug (Finding 2) as part of this task's keymap work, not as a
   separate task: the task description's own item 3 already asks "whether `^sf1` matches the
   styled release command at all ... and fix the classification if it does not," and the dev
   variant cannot be added correctly without touching the same anchor regardless.
2. Add the dev-variant classification as its own `is_sf1_dev` branch (not a fallthrough of
   `is_sf1`), reusing the `<C-j>`/`<C-k>`/`<C-h>`/`<C-l>` four lines from the existing
   `is_opencode` branch but giving `<C-g>` a dev-specific binding (or leaving it unmapped) rather
   than reusing the embedded-`opencode.nvim`-toggle line verbatim (Finding 3).
3. Keep the `<Esc>` behavior for the dev terminal on the `is_opencode` precedent (included in the
   remap, not excluded like Claude/aerc) as the default to implement, flagged for interactive
   confirmation against the running TUI before calling the acceptance criteria met — this one
   piece of Finding 3 is not independently checkable headless.
4. Place the release/dev `vim.ui.select` picker, the dev-executable-presence check
   (`vim.fn.executable`), and the sibling-variant mutual-exclusion logic inside
   `sapience/init.lua`'s own API surface rather than in `sapience-plugin.lua`, per Finding 4 —
   this keeps the directory's liftability intact while matching the task description's own
   framing of variant choice as intrinsic to SF-1, not host-specific. Keep
   `hide_coding_agents`/the `on_open` hook wiring in `sapience-plugin.lua` unchanged in kind.
5. For "a stated way to reach the picker again" (task item 1), follow the `<leader>ac` /
   `<C-CR>` two-tier precedent (Finding 5): the existing `<leader>as` becomes the
   smart-toggle/picker-when-nothing's-running key, and a new key from the free-letter inventory
   in Finding 5 becomes the always-picker key. Defer the exact letter choice to planning.
6. Extend `init_spec.lua` and add keymap-classification specs per Finding 7's reachability
   analysis; consider (not require) extracting the terminal-classification predicate into a pure
   helper to make the classification specs assert directly on a label rather than on keymap side
   effects.
7. While updating the `keymaps.lua` header table and which-key description (task item 6's
   explicit list), also correct `docs/MAPPINGS.md`'s matching `<leader>as` entry (Finding 6) —
   same information, same file-header obligation, low marginal cost at the same edit site.

## Risks & Mitigations

- **Risk**: the `<Esc>`/TUI-feel claims in Finding 3 cannot be verified by a headless spec.
  **Mitigation**: scope the acceptance's own "by hand" verification step (already present in the
  task description) to cover this explicitly; do not treat headless-green as sufficient for this
  one behavior.
- **Risk**: `sf1-dev`'s wrapper script (`sf1-dev.nix`) depends on a sops-nix secret file
  (`/run/secrets/anthropic_api_key`) that is outside this config's control; if absent, `sf1-dev`
  exits 1 with a message to stderr rather than failing silently (confirmed by reading the
  wrapper script), which the picker/terminal path should surface rather than swallow.
  **Mitigation**: no special handling is strictly required — `snacks.terminal`'s own terminal
  buffer will show the wrapper's stderr message directly, same as any other failed terminal
  command — but the plan should note this rather than assume `sf1-dev`'s mere presence on PATH
  guarantees a successful launch.
- **Risk**: the vendor release CLI (`~/.sapience/sf1.py`) is explicitly documented elsewhere in
  this codebase as untracked and auto-updating; the `is_sf1`-release regex fix in Finding 2
  depends only on the wrapper/proxy command shape this config constructs itself (not on the
  vendor file's internals), so it is not exposed to that volatility — no mitigation needed beyond
  what Finding 2 already accounts for.

## Appendix

- `is_sf1` bug location: `lua/neotex/config/keymaps.lua:131`.
- `sf1.ts` project-resolution citation: `~/Projects/Sapience/sf1-engine/sf1-v2/bin/sf1.ts:868`
  (`const project = process.cwd()`); usage comment block at file top (lines 6-16) enumerates
  every subcommand/flag and contains no project argument.
- `sf1-dev` wrapper citation: `~/.dotfiles/packages/sf1-dev.nix` (`writeShellApplication`,
  `exec bash "$launcher" "$@"` where `launcher="$checkout/sf1-v2/bin/sf1"`).
- `snacks.terminal` cwd default citation: `snacks.nvim/lua/snacks/terminal.lua:180`
  (`cwd = opts.cwd or vim.fn.getcwd(0)`).
- Release `--project` flag citation: `~/.sapience/sf1.py:611-613`.
- `<leader>ac` forced-picker precedent: `lua/neotex/plugins/editor/which-key.lua:286-294`.
- `is_opencode` keymap-branch precedent: `lua/neotex/config/keymaps.lua:146-151`.
- `neotex.config.keymaps` load-path citation: `lua/neotex/config/init.lua:43`.
