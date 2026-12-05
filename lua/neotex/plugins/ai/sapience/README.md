# sf1 Sapience Chat

In-config integration for SF-1, the Sapience terminal surface, as a lazy.nvim virtual plugin.
Two separate programs are launchable through it — the release chat client and the dev TUI (see
The Two Variants below) — and a picker chooses between them. Opening either hides whichever
coding agent (Claude Code, OpenCode) is currently visible, so the AI surfaces share one screen
region instead of competing for it; each agent is hidden by its own toggle, keeping its buffer
and running session intact for an unchanged re-show. The two SF-1 variants are likewise mutually
exclusive in that region: showing one hides the other through the same job-preserving path.

## Modules

### init.lua
The public API and configuration surface: the opts schema with `vim.validate`-backed
validation, project-string resolution, per-variant command-string construction, and the
lifecycle functions `setup`, `open`, `close`, `toggle`, `show_picker`, `set_position`, and
`is_visible`. The lifecycle functions take an optional variant argument defaulting to
`"release"`, so every pre-existing zero-argument call site keeps its behavior. Every window
operation is delegated to `terminal.lua`.

### terminal.lua
The window backend: `open`, `show`, `hide`, `close`, `find`, `visible`, and `reposition`, mapping
`position`/`size` onto
`snacks.terminal`. All `snacks` access is wrapped in `pcall`, so a missing `snacks.nvim`
degrades to a single warning rather than an error.

### dashboard.lua
A read-only view of the agent system's own per-repository model, opened with `:Sf1Dashboard`
(`<leader>ad`). It renders each tracked repository separately: its goals, the milestones each
goal claims, and the tasks under each milestone with their status and their dependency edges
(edges render inline as a suffix on the task's own line). Built in three layers — `collect`
normalizes, `build_lines` is pure, and `open` is the only layer that touches a window — so every
rendering scenario is a pure in-memory test.

It is a READER and performs no write of any kind: it never mutates a `specs/state.json`, never
creates or transitions a task, and never dispatches anything. That property is asserted
mechanically in `dashboard_spec.lua` rather than merely stated, by a source-level scan for every
write and dispatch call plus an mtime comparison across the state files it reads.

Both data sources are injected (`list_repos`, `read_state`), with the archive resolver
(`read_archive`) injected too. Repository sections open collapsed except the one containing the
working directory, and a milestone member absent from the live state is resolved against that
repository's sibling `specs/archive/state.json` only when its section is expanded — never at
open, because the archive is the whole cost of the read path. An unresolved member renders as
its bare id.

Cross-repository schema variance is absorbed in normalization, not in rendering: `primary_goals`
may be absent, a flat array of prose strings, or an array of structured objects; a task's label
falls back from `title` to `project_name` to its bare number; unknown status values pass through
verbatim; and every container is guarded with `type(x) == "table"` rather than truthiness,
because `vim.json.decode` maps a JSON `null` to `vim.NIL` userdata for which `if x then` is true.

Unrelated to `neotex/plugins/tools/snacks/dashboard.lua`, the startup dashboard, which lives in
a different namespace.

### sf1_proxy.py
A pty-proxying wrapper, invoked in place of the bare `sf1` command whenever `styling.enabled`
is true: it launches sf1 under its own pseudo-terminal and rewrites the merged output byte
stream to insert a separator (a blank line by default, or a dim horizontal rule) between
message parts, so the pane reads like Claude Code's turn-separated output instead of one
unbroken block of text. It is deliberately a pty, not a pipe — a plain shell pipe would turn
sf1's stdout into a non-tty, disabling both its color output and GNU readline's line editing.
The filter is pattern-matching, never patch-applying: it keys on a small set of sf1's own
literal output strings (documented in full in the module's own docblock), and degrades to
pass-through — "no dividers", never a crash or a corrupted pane — the moment any of that text
no longer matches. Its own `sf1_proxy_test.py` suite (stdlib `unittest`, no network, no vendor
dependency) covers the filter logic as a pure byte-chunk function and the pty harness itself
against a scripted stub child.

## Configuration

```lua
require("neotex.plugins.ai.sapience.init").setup({
  cmd = "sf1",        -- executable name
  position = "right", -- "bottom" | "right" | "left" | "float"
  size = 0.40,        -- fraction in (0, 1]; see Behavior Notes below
  project = "cwd",    -- "cwd" | "git" | false | function
  on_open = nil,      -- optional function, called just before a hidden window is shown
  on_close = nil,     -- optional function, called just after a visible window is hidden
  styling = {         -- see Modules > sf1_proxy.py above
    enabled = true,       -- proxy sf1 through sf1_proxy.py to insert turn separators
    separator = "blank",  -- "blank" | "rule" | "none"
  },
  dev = {             -- see The Two Variants below
    cmd = "sf1-dev",      -- executable launched for the dev variant
  },
})
```

| Option     | Type                              | Default    | Meaning |
|------------|------------------------------------|------------|---------|
| `cmd`      | `string`                           | `"sf1"`    | Executable launched in the terminal |
| `position` | `"bottom"\|"right"\|"left"\|"float"` | `"right"`  | Window placement |
| `size`     | `number` in `(0, 1]`                | `0.40`     | Split height/width fraction; ignored for `float` |
| `project`  | `"cwd"\|"git"\|false\|function`      | `"cwd"`    | `--project` scoping strategy |
| `on_open`  | `function\|nil`                     | `nil`      | Called before a hidden window is shown |
| `on_close` | `function\|nil`                     | `nil`      | Called after a visible window is hidden |
| `styling.enabled`   | `boolean`                 | `true`     | Proxy sf1 through `sf1_proxy.py` for turn separation |
| `styling.separator` | `"blank"\|"rule"\|"none"` | `"blank"`  | `"blank"`: one blank line; `"rule"`: a dim horizontal rule; `"none"`: identity pass-through (proxied, but unstyled) |
| `dev.cmd`  | `string`                           | `"sf1-dev"` | Executable launched for the dev variant; never proxied and never `--project`-scoped |

The `project` strategies:
- `"cwd"` — the current working directory's basename.
- `"git"` — the git repository root's basename, falling back to the `"cwd"` derivation
  outside a repository.
- `false` — no `--project` flag; sf1 resumes the last project from its own state file.
- a function — called with no arguments; its string return value is used, and anything else
  (including an empty string) falls back to no `--project` flag.

`project` and `styling` describe the release variant only. The dev variant takes neither.

## The Two Variants

Two different programs are reachable from the same key, and they share no command path:

| | release | dev |
|---|---|---|
| Executable | `cmd` (`sf1`) | `dev.cmd` (`sf1-dev`) |
| Wrapper | `sf1_proxy.py` when `styling.enabled` | none, ever |
| Project scoping | `--project <name>`, per the `project` strategy | the process's working directory |
| Surface | a readline chat REPL over the hosted vault | the OpenCode TUI with the SF-1 plugin and task engine |

**The dev variant is never proxied.** `sf1_proxy.py` inserts turn separators into a line-based
REPL's output stream; that has no meaning for a full-screen TUI, which paints its own frames.

**The dev variant takes no project argument.** `sf1-v2/bin/sf1.ts` resolves its project from
`process.cwd()`, and `snacks.terminal` passes no `cwd` option through to `jobstart`, so the dev
process simply inherits Neovim's working directory. That is the required behavior with no
plumbing.

**`sf1-dev` on `$PATH` is not a launch guarantee.** Its wrapper exits non-zero when its secret
file is absent. This is deliberately not special-cased: the terminal buffer surfaces the
wrapper's own stderr, so the failure is visible where it happened. The picker's availability
check is `executable()` only, which cannot see that far.

## Usage

```vim
:Sf1                        " toggle, or picker when neither variant is running
<leader>as                  " same, via which-key
:Sf1Pick                    " always the picker, whatever is running
<leader>aS                  " same, via which-key
:Sf1Dashboard               " open the read-only agent system dashboard
<leader>ad                  " same, via which-key
```

Inside the dashboard: `<CR>` or `<Tab>` expands or collapses the repository section under the
cursor, and `q` or `<Esc>` closes it. Nothing in it writes.

`:Sf1` resolves which variant to act on from what already exists rather than asking every time:

- exactly one variant has a terminal — toggle that one, no picker;
- neither has one — show the picker;
- both exist and one is shown — hide it;
- both exist and neither is shown — show the picker, so the choice of which to re-show is the
  user's.

`:Sf1Pick` (`<leader>aS`) is the stated way back to the picker: it is how the second variant gets
started while the first one is already running, where `:Sf1` would just toggle the running one.

In the picker, an unavailable dev entry is kept rather than hidden, with the reason appended to
its label; selecting it warns and starts nothing.

```lua
require("neotex.plugins.ai.sapience.init").set_position("right")
```

`set_position` re-places an already-open sf1 window immediately, without restarting its REPL,
and also updates the position used by the next `:Sf1` if no window is currently open. It acts on
the release variant unless a second `"dev"` argument names the other one.

The two hooks are the module's only extension point for host-side coordination, and are what
keep this directory free of any host dependency: the hook body lives with the host (for this
config, in `../sapience-plugin.lua`, where `on_open` hides a visible coding agent), never
here. A hook that raises is reported as a warning and never prevents the window from opening
or closing. Both variants go through the same open path, so `on_open` applies to each equally:
it fires whenever the variant being opened is not already visible, including when the other
variant is hidden to make room for it, and is skipped when that variant is merely being
re-focused.

## Behavior Notes

- **`size` only applies to split positions.** For `"bottom"`, `"left"`, and `"right"`, `size`
  sets both the window's height and width (a split's own layout only consumes the one
  dimension its orientation needs, so this is harmless). For `"float"`, `size` is ignored
  entirely and the snacks `"float"` style's own defaults apply — mapping a single fraction
  onto both dimensions of a float would produce an unintentionally square window.
- **The defaults match the Claude Code sidebar.** `position = "right"` with `size = 0.40`
  places sf1 in the same screen region, at the same width, as Claude Code's own
  `split_ratio = 0.40` vertical split. Since opening sf1 hides a visible coding agent, the two
  trade places in one sidebar rather than splitting the screen three ways.
- **Only `<C-h>` is taken from the REPL.** sf1 runs on GNU readline's default emacs
  keymap, where `<C-j>` is `accept-line` (it submits the line), `<C-k>` is `kill-line`, and
  `<C-l>` is `clear-screen` — the only screen clear sf1 has, since it ships no `/clear`
  command. All three are therefore left unmapped in terminal mode. `<C-h>` is mapped to
  `wincmd h` instead: it is readline's `backward-delete-char`, but the Backspace key sends
  `0x7f`, which readline binds separately, so backspace is unaffected — and since sf1 sits in
  the right sidebar, leftward is the only direction needed to leave it. Each unmapped key stays
  reachable as `<C-\><key>` (`:help terminal-input`). The branch lives in
  `../../../config/keymaps.lua`, in `classify_terminal`, which reads the snacks terminal `cmd`.
  The styled release command begins with `python3 '<path>/sf1_proxy.py'`, not with `sf1`, so that
  form is recognised by its proxy path rather than by a leading-`sf1` anchor.
- **The dev terminal takes a different set of keys.** Because `sf1-dev` runs the OpenCode TUI
  rather than a readline REPL, the readline reasoning above does not apply to it. It takes four
  maps instead of one — `<C-j>`/`<C-k>` as menu arrows `<Down>`/`<Up>`, and `<C-h>`/`<C-l>` as
  window navigation — matching the `opencode` branch. `<C-g>` is left unmapped there: on the
  `opencode` branch it toggles the embedded `opencode.nvim` terminal, which from inside this one
  would toggle a different terminal. `<Esc>` is remapped for the dev terminal, as it is for
  `opencode`; that is the one behavior confirmed by hand rather than headlessly.
- **Under `:lcd` a second dev terminal can appear.** `snacks.terminal` derives a terminal's
  identity partly from the window-local `getcwd(0)`, while the launched job inherits the global
  working directory. With a window-local directory set, the two can disagree, and a lookup for
  the existing dev terminal can miss it and create another. This is accepted rather than fixed:
  passing an explicit `cwd` would have to be threaded identically through all five backend
  functions or `find`/`visible` would silently miss the terminal they are looking for. The
  release variant already carries equivalent working-directory sensitivity through its
  `--project` resolution.
- **Project scoping changes sf1's answers.** The default `project = "cwd"` strategy means
  this integration's sf1 session is scoped to the current Neovim working directory, which
  will answer differently than an unscoped `sf1` launched from a GNOME launcher or a bare
  shell. This is expected, not a defect — set `project = false` to get the same unscoped
  behavior.
- **The separator styling is a dependency on sf1's own literal output text.** `sf1_proxy.py`
  keys on a handful of exact strings sf1 writes (the `picked up:` handoff line, the turn
  prompt, the transient status indicator) — see that file's own module docblock for the full
  marker contract and what happens to each boundary if the vendor changes its text. The vendor
  payload (`~/.sapience/sf1.py`) is untracked and can auto-update at any time; the failure mode
  for a text change is always "no dividers appear", never a crash or a corrupted pane.
- **A runtime `styling` change takes effect only for terminals opened after it.**
  `snacks.terminal`'s identity key is derived from the full command string passed to it, which
  now includes the proxy invocation when styling is enabled. Calling `setup()` again with a
  different `styling` value mid-session therefore does not retroactively restyle an
  already-open sf1 terminal — exactly the same "take effect for terminals opened after it"
  property `position`/`size` already have, documented above. The previously-open terminal
  remains fully usable and closable; nothing is broken by the change, it simply keyed a
  different underlying terminal object.

## Dependencies

- [`folke/snacks.nvim`](https://github.com/folke/snacks.nvim) — provides the terminal window
  backend (`snacks.terminal`).
- The `sf1` binary on `$PATH`, for the release variant.
- The `sf1-dev` binary on `$PATH`, for the dev variant. Optional: when it is not executable the
  picker still lists the entry, labelled with the reason, and selecting it warns instead of
  starting anything.
- `python3` on `$PATH`, for `sf1_proxy.py` (stdlib only, no pip dependency). Entirely optional:
  when `python3` is missing, `styling.enabled = true` degrades to the bare `sf1` command with a
  single WARN notification rather than failing to open.
- `dashboard.lua` needs none of the above. It requires no `snacks.nvim`, no `sf1` or `sf1-dev`
  binary and no `python3`: it opens a plain scratch float through the core Neovim API and reads
  only JSON it is pointed at.

## Extraction Constraint

`init.lua`, `terminal.lua` and `dashboard.lua` are dependency-free apart from a single require
of `neotex.plugins.ai.sapience.terminal` from `init.lua`. That is a deliberate design
constraint, not an oversight: it keeps this directory liftable into a standalone repository by
editing only that one require line, should the integration ever need to live outside this
configuration.

`dashboard.lua` takes no require at all, and that is not an accident of its scope — it is the
reason its two data sources are parameters. The repository registry it renders lives in the
`neotex` namespace, so reading it from inside this directory would break the constraint above;
instead `sapience-plugin.lua`, which sits outside the directory and owns all host wiring,
injects `list_repos` when it registers `:Sf1Dashboard`. `read_state` and `read_archive` fall
back to the module's own `vim.*`-only defaults, which need no host wiring at all.
`dashboard_spec.lua` asserts the absence of a `neotex` require mechanically, so the constraint
cannot quietly erode.

## Non-Goals

- No entry in the `<C-CR>` two-stage AI tool picker (`shared/picker/`). That picker enforces
  mutual exclusion between Claude Code and OpenCode over a shared screen region; sf1 is
  read-only and meant to be visible alongside either of them, not through the same picker.
- No `/state` or `/delegate` affordance. Both routes are unavailable for a typical Sapience
  account, and `/delegate` additionally requires a separate runner process.

## Navigation
- [← Parent Directory](../README.md)
