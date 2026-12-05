# Shared AI Infrastructure

This directory contains shared infrastructure modules that power both Claude and OpenCode pickers.

## Directory Structure

```
shared/
├── extensions/              # Shared extension management system
│   ├── config.lua          # Extension system configuration (claude/opencode presets)
│   ├── init.lua            # Extension manager factory
│   ├── loader.lua          # File copy/remove operations
│   ├── manifest.lua        # Manifest parsing and discovery
│   ├── merge.lua           # Config file merge operations
│   └── state.lua           # Extension state tracking
└── picker/                 # Unified AI tool picker
    ├── ai-tool-picker.lua  # Two-stage picker with smart toggle and cycle logic
    ├── config.lua          # Picker configuration presets
    └── config_spec.lua     # Tests for picker config
```

## Unified AI Tool Picker (`ai-tool-picker.lua`)

The central coordination module for all AI tool interactions. Provides a two-stage picker, a smart toggle with cycle logic, and centralized active-tool state tracking.

### Entry Points

| Function | Description |
|----------|-------------|
| `M.smart_toggle()` | `<C-CR>` handler — toggle, cycle, or open picker depending on what is running |
| `M.show_tool_picker()` | `<leader>ac` handler — Stage 1 picker: choose ClaudeCode or OpenCode |
| `M.show_commands_picker()` | `<leader>al` handler — pick tool then load its commands/agents |
| `M.show_claude_session_picker()` | Stage 2 for Claude: new / restore / browse sessions |
| `M.show_opencode_session_picker()` | Stage 2 for OpenCode: new / restore / browse sessions |

### Smart Toggle Behavior (`<C-CR>`)

| State | Action |
|-------|--------|
| Neither running | Open Stage 1 picker |
| Only Claude running | Toggle Claude window (show/hide) |
| Only OpenCode running | Toggle OpenCode window (show/hide) |
| Both running — only OpenCode visible | Switch to only Claude |
| Both running — only Claude visible | Hide Claude (→ neither) |
| Both running — neither visible | Show only OpenCode (restart cycle) |
| Both running — both visible | Show only OpenCode (enter cycle) |

When both tools are open, repeated `<C-CR>` presses cycle: **just OpenCode → just Claude → neither → just OpenCode → …**

### Tool Picker Behavior (`<leader>ac`)

Opening a new tool via `<leader>ac` when another is already visible will first hide the visible tool before opening the newly selected one, so only one agent window is shown at a time.

### Active Tool State

`M._active_tool` (`"claude" | "opencode" | nil`) and `M._active_tool_bufnr` track the most recently launched tool. State is cleared automatically via `TermClose`/`BufWipeout` autocmds registered by `_register_tool_cleanup()`.

---

## Shared Picker Architecture

The `config.lua` module is parameterized to support both `.claude/` and `.opencode/` directory structures.

### Configuration Presets

```lua
local config = require("neotex.plugins.ai.shared.picker.config")

-- Claude configuration
local claude_config = config.claude()

-- OpenCode configuration
local opencode_config = config.opencode()
```

### Key Differences

| Aspect | Claude | OpenCode |
|--------|--------|----------|
| Base directory | `.claude` | `.opencode` |
| Agents location | `agents/` | `agent/subagents/` |
| Settings file | `settings.local.json` | `settings.json` |
| Config file | `CLAUDE.md` | `OPENCODE.md` |
| Hooks | Supported | Not used |

## Shared Extensions System

The extension system allows domain-specific capabilities (lean, latex, typst, etc.) to be loaded on-demand.

### Using Extensions

```lua
-- Claude extensions
local claude_ext = require("neotex.plugins.ai.claude.extensions")
claude_ext.load("lean", { confirm = true })

-- OpenCode extensions
local opencode_ext = require("neotex.plugins.ai.opencode.extensions")
opencode_ext.load("lean", { confirm = true })
```

### Extension Locations

- Claude: `~/.config/nvim/agent-system/extensions/`
- OpenCode: `~/.config/nvim/.opencode/extensions/`

### Repository Registry

`extensions/repo_registry.lua` serves two deliberately different populations, never
reconciled with each other.

```lua
local repo_registry = require("neotex.plugins.ai.shared.extensions.repo_registry")

-- Where has an extension ever been loaded? (Global Update's own population, read from the
-- stored JSON file at stdpath("data") .. "/neotex-ai/extension-repo-registry.json".)
local loaded_rows = repo_registry.list()

-- Which task-tracked Claude-Code repositories exist under the declared roots right now?
-- (a dashboard consumer's population, derived from the filesystem at call time.)
local tracked_rows = repo_registry.list_tracked_repos()
for _, row in ipairs(tracked_rows) do
  print(row.project_dir)
end
```

`M.list()` answers "where has an extension ever been loaded" for `Global Update`, accumulated
from past extension-load events in the stored file above. `M.list_tracked_repos()` answers a
different question for a dashboard consumer — "which task-tracked Claude-Code repositories
exist under the declared roots right now" — and never reads or writes that stored file, so no
write to it, by any caller including the historical test-fixture write path, can change what a
dashboard consumer sees.

**Returned shape**: `M.list_tracked_repos()` returns a `project_dir`-sorted array of tables,
each carrying `project_dir` (a resolved absolute path). It is a table, not a bare string,
precisely so a consumer-driven field can be added to a row later without a breaking change to
existing callers.

**Membership predicates**, all three required for a candidate directory to be returned:
- In-root — the candidate was reached by walking one of the declared roots (see below); nothing
  outside them is ever visited.
- Holds `specs/state.json` — the task-tracking predicate. `.claude-extensions.json` presence was
  considered and rejected as a proxy for this: some genuine task-tracked repositories carry no
  `.claude-extensions.json` at all, so its presence is not implied by task-tracking.
- Not an OpenCode tree — no `/`-delimited path segment below the root matches the `.opencode`
  prefix. This covers both a nested `<repo>/.opencode/` tree and a root-level `.opencode_OLD/`
  tree, neither of which is a Claude-Code repository.

**Roots and depth bound**: the two tuning knobs. The default roots are
`vim.fn.stdpath("config")` (this repository) and `~/Projects`. The depth bound
(`TRACKED_ROOT_MAX_DEPTH`, default 4) means a member may sit at the root itself, one
intermediate directory below it, or two intermediate directories below it — zero, one, or two
intermediate directories between a declared root and `specs/state.json`. A repository nested
deeper than that is absent by design, and that absence is diagnosable from this sentence rather
than silent.

**The host repository is a member here.** Unlike the stored registry's `M.list()`, which
deliberately excludes the host repo so `Global Update` does not recurse into itself,
`M.list_tracked_repos()` applies no such exclusion — a dashboard consumer legitimately wants
this repository included alongside every other tracked repository.

**Liveness and staleness**: membership is derived from the filesystem on every call, so a path
that has gone away is never returned and no prune step exists on this read path. There is no
cache and no staleness window — a repository created or deleted since the last call is
reflected on the very next one. This is deliberate: the walk itself measures in the low
single-digit milliseconds (mean 2.608 ms over 10 calls against this repository's own corpus),
which is cheap enough that caching would only reintroduce staleness for no benefit.

## Keymaps

| Keymap | Mode | Description |
|--------|------|-------------|
| `<C-CR>` | n/i/v/t | Smart toggle: picker if nothing open, toggle if one open, cycle if both open |
| `<leader>ac` | Normal | AI agent picker (Stage 1: choose ClaudeCode or OpenCode) |
| `<leader>al` | Normal/Visual | Load AI commands/agents picker |

**Note**: Extension pickers are available via commands (`:ClaudeExtensions`, `:OpencodeExtensions`) but no longer have dedicated keymaps.
