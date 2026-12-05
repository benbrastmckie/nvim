# Implementation Plan: Task #758

- **Task**: 758 - Give the SF-1 launch in Neovim a picker between the release and the dev SF-1
- **Status**: [IMPLEMENTING]
- **Effort**: 5.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/758_sf1_picker_choose_release_or_dev_on_launch/reports/01_sf1-release-dev-picker.md
- **Artifacts**: plans/01_sf1-release-dev-picker.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md, neovim-lua.md
- **Type**: neovim
- **Lean Intent**: false
- **Starting Commit**: d0175d27e

## Overview

`sapience/init.lua` grows a two-variant model: the existing release command (proxied,
`--project`-scoped) and a new dev command (`sf1-dev`, bare, implicitly cwd-scoped), with
per-variant state re-derived from the backend on every call exactly as `M.is_visible()` already
does. A `vim.ui.select` picker in the style of `ai-tool-picker.lua`'s stage one chooses between
them when nothing is running; a live single variant toggles with no picker; a second key and user
command always reach the picker. Terminal keymap classification is refactored into a pure,
headless-testable predicate that fixes a measured misclassification of the release terminal and
adds a distinct dev branch. Host wiring and five documentation surfaces follow.

### Research Integration

The plan adopts all seven of the research report's recommendations. Load-bearing findings carried
forward: `sf1.ts:868` resolves the project from `process.cwd()` with no project flag on any
subcommand (so the dev command takes no arguments); the proxy's marker table is specific to the
release REPL's stdout (so the dev variant is never proxied); `vim.ui.select` and
`vim.fn.executable` are core APIs (so the picker can live inside the liftable directory); and
`<leader>ac` / `<C-CR>` is the already-shipped two-tier precedent for "a plain toggle that pickers
only when nothing runs, plus a second key that always pickers."

Two findings were extended by measurement at plan time (see Decisions): the terminal buffer name
contains both the cwd and the full command, which widens the classification defect beyond what the
report recorded; and `snacks.win:close()`'s own wipe predicate makes the preserve-the-job path
worth stating explicitly rather than inferring.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no roadmap phases are required.

## Premise Re-Validation

Every carried claim the dispatch flagged was re-derived live at plan time against the starting
commit `d0175d27e`. Results, stated explicitly even where they only confirm the description:

| Carried claim (dispatch line) | Verdict | Evidence measured at plan time |
|---|---|---|
| Dev variant must run `sf1-dev` unproxied, in the project's working directory; argument question settled by reading `sf1-v2/bin/sf1.ts` (line 9 / item 2) | **Confirmed, unchanged** | `~/Projects/Sapience/sf1-engine/sf1-v2/bin/sf1.ts:868` is `const project = process.cwd()`. A grep for `--project`/`"project"` across the file returns only `--projects` on the unrelated `bootstrap` subcommand (lines 1054, 1069). No project argument exists on the launch path: the dev command is the bare executable. |
| The dev entry is absent, or says why it cannot start, when `sf1-dev` is not executable (line 11 / item 4) | **Design requirement, not a measurement; precondition confirmed present today** | `command -v sf1-dev` resolves to `/home/benjamin/.nix-profile/bin/sf1-dev` and the file tests executable, so the availability branch is the non-default path today and must be exercised by a spec rather than by observation. |
| The `on_open` hook applies to both variants and the two never share the sidebar (line 12 / item 5) | **Design requirement; current wiring confirmed** | `sapience-plugin.lua:94` installs `hide_coding_agents` as the module's generic `on_open`; `init.lua` runs it via `_run_hook("on_open")` in `open()` and `toggle()` when not already visible. Both variant paths must route through that same hook. |
| `is_sf1` is `cmd_str:match("^sf1")` and would also match `sf1-dev` (item 3) | **Confirmed, and the defect is wider than recorded** | `keymaps.lua:131` is `is_sf1 = cmd_str:match("^sf1") ~= nil`. The default styled release command begins `python3 '<path>/sf1_proxy.py' ...`, so the anchor fails on it today. See Decisions for the additional, newly measured bufname dimension. |
| `init_spec.lua` is a usable, currently-passing spec harness | **Confirmed green at the starting commit** | `nvim --headless -c "lua require('plenary.test_harness').test_file('lua/neotex/plugins/ai/sapience/init_spec.lua')"` reports Success 5, Failed 0, Errors 0 at `d0175d27e`. Absolute (not baseline-relative) criteria are therefore correct for this gate. |

## Goals & Non-Goals

**Goals**:
- Launching SF-1 with neither variant alive shows a two-entry `vim.ui.select` picker.
- With exactly one variant's terminal alive, the same key toggles that terminal with no picker.
- A second, documented key and user command always reach the picker.
- The dev variant runs `sf1-dev` with no arguments and never through `sf1_proxy.py`.
- The dev terminal gets OpenCode-style terminal keymaps; the release terminal gets its intended
  readline-safe branch, which it does not get today.
- The dev entry states why it cannot start when `sf1-dev` is not executable.
- `on_open` runs for both variants; the two never occupy the sidebar simultaneously, and hiding
  one never restarts it.
- The directory `lua/neotex/plugins/ai/sapience/` acquires no new `neotex.*` require.
- Headless specs cover per-variant command construction and the classification of both terminals.

**Non-Goals**:
- SF-1 gains no entry in the `<C-CR>` Claude Code / OpenCode picker (the directory's README
  already states this as a standing non-goal; the new picker is a separate, SF-1-scoped one).
- No change to `sf1_proxy.py`, to the release variant's own proxied command shape, or to the
  vendor CLI.
- No new `cwd` plumbing through the backend (see Decisions).
- No fix for the residual generic-terminal bufname hazard beyond what the SF-1 branches need
  (see Decisions).

## Decisions

Three design choices settled at plan time rather than left to the implementer. Each is an ordinary
planning judgment call backed by a measurement, not an open question.

**1. The classifier checks the command string before the buffer name.** A snacks terminal's buffer
name was measured at plan time to be `term://<cwd>//<pid>:<cmd>` (observed directly:
`term://~/.config/nvim//2710547:sh -c 'sleep 5'`). It therefore contains both the working
directory and the entire command. Because `is_claude` is the unanchored `bufname:match("claude")`,
any terminal opened while the working directory contains `claude` — for instance anywhere under
`~/.config/nvim/.claude/` — is classified as Claude Code today, and so is a release SF-1 terminal
whose resolved project name contains `claude`. That hijacks both the `<Esc>` gate and the
navigation branch. Checking the three command-derived labels (`opencode`, `sf1_dev`, `sf1`) before
the two buffer-name-derived ones (`claude`, `aerc`) fixes it for the SF-1 branches without
touching Claude Code's own path: Claude Code manages its own terminal, so `vim.b.snacks_terminal`
is absent there, no command-derived label can match, and it still falls through to the buffer-name
check. The residual hazard for an unrelated generic snacks terminal in a `claude`-named directory
is pre-existing, outside this task's remit, and explicitly listed as a non-goal.

**2. The sibling variant is hidden through a new `backend.hide`, not through `backend.close`.**
`snacks.win:close()` decides whether to wipe the buffer with
`local wipe = opts.buf ~= false and self.buf == self.scratch_buf` (`snacks/win.lua:544`). For a
terminal, `self.buf` is the jobstart buffer and `self.scratch_buf` is a different buffer, so that
equality is false and a bare `close()` happens not to wipe. Relying on that incidental equality
for the acceptance criterion "toggling hides and re-shows a live session without restarting it"
would be fragile. `term:hide()` is `close({ buf = false })` (`snacks/win.lua:619-620`), which
states the intent directly and is the same call `terminal.lua`'s existing `_reposition` already
depends on for exactly this property. A six-line `M.hide(cmd)` is added to the backend; it adds no
dependency and keeps the directory liftable.

**3. No explicit `cwd` is passed for the dev variant.** `snacks.terminal` passes `cwd = opts.cwd`
straight to `jobstart` (`snacks/terminal.lua:163`), so with no `cwd` option the dev process
inherits Neovim's working directory, which is what `sf1.ts`'s `process.cwd()` reads — the required
behavior, with zero plumbing. Threading an explicit `cwd` would change the terminal id (the id is
computed from `cmd`, `cwd`, `env`, and `count` at `snacks/terminal.lua:173-185`) and would have to
be passed identically by all five backend functions or `find`/`visible` would silently miss the
terminal they are looking for. One nuance is accepted and documented rather than fixed: the id
falls back to the window-local `vim.fn.getcwd(0)` while the job inherits the global working
directory, so under `:lcd` the two can disagree and a second dev terminal could be created. The
release variant already carries equivalent working-directory sensitivity through `_resolve_project`.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `<Esc>` and general feel of the dev TUI cannot be verified headless | M | H | Phase 5 carries an explicit by-hand checklist; the dev branch follows the `is_opencode` precedent (included in the `<Esc>` remap) as the default, flagged for interactive confirmation. Headless green is stated as insufficient for this one behavior. |
| Refactoring classification into a pure predicate silently changes Claude Code or aerc terminal behavior | H | M | The new spec pins the pre-existing behavior of every label, not only the two new ones — including that a `claude` label still receives all four window-navigation maps (it falls to the generic branch today and must continue to). |
| Hiding the sibling variant kills its process, breaking "re-shows without restarting" | H | L | Decision 2: a dedicated `backend.hide` using the documented `close({ buf = false })` path, not bare `close()`. |
| `sf1-dev` is on PATH but fails at launch (its wrapper exits 1 when the sops-nix secret `/run/secrets/anthropic_api_key` is absent) | L | M | Not special-cased: the terminal buffer surfaces the wrapper's own stderr. Documented in the directory README so presence on PATH is not read as a launch guarantee. |
| An optional-argument addition to `open`/`toggle` breaks an existing zero-argument call site | M | L | Every new parameter is optional with the current behavior as its default; Phase 4 re-reads both host call sites rather than assuming them. |
| A sibling task edits a shared file mid-dispatch | M | L | Siblings 759 (`agent-system/**`) and 762 (`lua/neotex/plugins/ai/shared/extensions/**`, `specs/registry-contract.md`) have no path in common with this plan's file scope. `ai-tool-picker.lua` is read as a precedent only, never modified. Per-file re-read immediately before each edit, per-task hunk staging only. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2 |
| 4 | 5 | 3, 4 |

Phases within the same wave can execute in parallel.

Phase 5 is the final phase: it is the highest-numbered phase, no phase depends on it, and it
depends on 3 and 4, which transitively cover 1 and 2.

**Repository verification context.** This repository's `.claude-extensions.json` declares no
`verification_scope` entry, so no project-gate narrowing form exists here. The suite selector was
run once per phase over that phase's whole declared path set at plan time; its results appear in
each phase's `Tier Justification`. The checks that actually cover Lua behavior in this repository
are plenary headless spec runs, which neither narrowing invocation can express — an
unmappable-criterion case, so each phase names its spec run directly as its scoped discharge.

---

### Phase 1: Two-Variant Command Construction and State [COMPLETED]

**Goal**: `sapience/init.lua` can build and interrogate both variants' commands independently,
with the release variant's command byte-for-byte unchanged.

**Tasks**:
- [x] Re-read `lua/neotex/plugins/ai/sapience/init.lua` immediately before editing.
- [x] Add a `dev` sub-table to the config schema: `dev = { cmd = "sf1-dev" }`, with a
      `SapienceDevConfig` LuaDoc class and an `_is_valid_dev` predicate wired into `M.setup`'s
      `vim.validate` block alongside the existing `styling` validation.
- [x] Generalize `_command()` to `_command(variant)` where `variant` is `"release"` (the default
      when the argument is absent) or `"dev"`. The release branch keeps its current body
      unchanged. The dev branch returns `config.dev.cmd` alone: no proxy, no `--project`, no
      arguments, per the re-validated `sf1.ts:868` finding.
- [x] Add a module-local `_variants()` returning the ordered variant list with each one's label
      (`"SF-1 release"`, `"SF-1 dev"`), value, and command, so the picker and the specs read one
      source rather than duplicating the label strings.
- [x] Add module-local `_exists(variant)` (`backend.find(_command(variant)) ~= nil`) and
      `_shown(variant)` (`backend.visible(_command(variant))`). Re-derive state on every call via
      the backend; cache nothing, mirroring `M.is_visible()`'s existing approach.
- [x] Give `M.is_visible`, `M.open`, `M.close`, and `M.set_position` an optional `variant`
      parameter defaulting to `"release"`, leaving every existing zero-argument call behaving
      exactly as it does now. Do not change `M.toggle` in this phase.
- [x] Add `M.hide(cmd)` to `lua/neotex/plugins/ai/sapience/terminal.lua`, implemented as
      `local term = M.find(cmd); if term then term:hide() end`, with a header comment recording
      why `hide()` rather than `close()` is used here (Decision 2, citing the `wipe` predicate).
- [x] Extend `init_spec.lua`: assert the dev command equals `"sf1-dev"` exactly, contains no
      `sf1_proxy.py` substring and no `--project` substring; re-assert the release command's two
      existing shapes unchanged; assert `setup` rejects a non-string `dev.cmd`.
- [x] Confirm no new `neotex.*` require was introduced in either file.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Tier Justification**: The edit is confined to two files in one module whose entire behavior is
covered by the direct run `nvim --headless -c "lua require('plenary.test_harness').test_file('lua/neotex/plugins/ai/sapience/init_spec.lua')" -c "qa!"`; `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/sapience/init.lua lua/neotex/plugins/ai/sapience/terminal.lua lua/neotex/plugins/ai/sapience/init_spec.lua` maps these paths to `test-deploy-orphans.sh`, `test-deploy-verify-overlap.sh`, and `test-mcp-merge-target.sh`, none of which reach Lua behavior.

**Files to modify**:
- `lua/neotex/plugins/ai/sapience/init.lua` - dev config entry and validation, _command(variant), _variants, _exists/_shown, optional variant parameters
- `lua/neotex/plugins/ai/sapience/terminal.lua` - new M.hide(cmd) preserve-the-job path
- `lua/neotex/plugins/ai/sapience/init_spec.lua` - per-variant command-construction and dev-validation specs

**Verification**:
- The spec file above runs green headless, with the release variant's two pre-existing assertions
  still passing unmodified.
- `grep -n 'require(' lua/neotex/plugins/ai/sapience/init.lua lua/neotex/plugins/ai/sapience/terminal.lua`
  shows exactly the one pre-existing backend require in `init.lua` and none in `terminal.lua`.

---

### Phase 2: Picker, Smart Toggle, and Mutual Exclusion [COMPLETED]

**Goal**: The launch entry point pickers when nothing is running, toggles a lone live variant
without a picker, never lets both variants hold the sidebar, and explains a non-executable dev.

**Tasks**:
- [x] Re-read `lua/neotex/plugins/ai/sapience/init.lua` immediately before editing.
- [x] Add module-local `_dev_available()` returning `vim.fn.executable(config.dev.cmd) == 1`.
- [x] Add module-local `_open_variant(variant)`: hide the sibling variant's window via the new
      `backend.hide` when `_shown(sibling)`; run the `on_open` hook when this variant is not
      already visible; then `backend.show(_command(variant), config.position, config.size)`. This
      is the single code path that satisfies both "`on_open` applies to both variants" and "the
      two variants never share the sidebar at once".
- [x] Add `M.show_picker()`: a `vim.ui.select` over `_variants()` with
      `prompt = "Select SF-1 variant:"` and a `format_item` returning each entry's label, in the
      shape of `ai-tool-picker.lua`'s stage one. When `_dev_available()` is false the dev entry's
      label is suffixed with the reason (`"SF-1 dev (unavailable: sf1-dev is not executable)"`)
      and selecting it emits that reason through `vim.notify` at `WARN` and returns without
      spawning. The entry is kept rather than omitted so the reason is discoverable.
- [x] Rewrite `M.toggle()` as the smart toggle, resolving in this order: exactly one variant has
      an existing terminal, toggle that one with no picker; neither has one, call
      `M.show_picker()`; both exist and one is shown, hide the shown one; both exist and neither
      is shown, call `M.show_picker()` so the user chooses which to re-show. The toggle of a lone
      live variant must go through the job-preserving path, never through a destructive close.
- [x] Keep `M.open`/`M.close`/`M.is_visible`/`M.set_position` as the explicit per-variant API from
      Phase 1; route `M.open` through `_open_variant` so an explicit open also enforces mutual
      exclusion and the hook.
- [x] Extend `init_spec.lua`: with `backend.find` stubbed to report neither variant present,
      assert a stubbed `vim.ui.select` receives exactly two items whose labels are the two
      expected strings; with `vim.fn.executable` stubbed to 0 for the dev command, assert the dev
      item's label contains the reason text and that selecting it calls neither `backend.show`
      nor `backend.hide`; with exactly one variant stubbed present, assert `M.toggle()` does not
      invoke `vim.ui.select`; assert opening one variant while the other is stubbed visible calls
      `backend.hide` with the sibling's command string.
- [x] Confirm no new `neotex.*` require was introduced.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Tier Justification**: The edit stays inside the one module Phase 1 already established, and every
branch added here is asserted by the direct run `nvim --headless -c "lua require('plenary.test_harness').test_file('lua/neotex/plugins/ai/sapience/init_spec.lua')" -c "qa!"`; the selector over `lua/neotex/plugins/ai/sapience/init.lua lua/neotex/plugins/ai/sapience/init_spec.lua` maps to `test-deploy-orphans.sh`, `test-deploy-verify-overlap.sh`, and `test-mcp-merge-target.sh`, which do not reach Lua behavior.

**Files to modify**:
- `lua/neotex/plugins/ai/sapience/init.lua` - _dev_available, _open_variant, M.show_picker, smart M.toggle
- `lua/neotex/plugins/ai/sapience/init_spec.lua` - picker-entry, dev-unavailable, smart-toggle, and mutual-exclusion specs

**Verification**:
- The spec file runs green headless with all Phase 1 assertions still passing.
- `grep -c 'neotex' lua/neotex/plugins/ai/sapience/init.lua` accounts for only the one backend
  require line and the module's own header comments.

---

### Phase 3: Terminal Keymap Classification [COMPLETED]

**Goal**: A pure, headless-testable classifier replaces the inline predicates, the release
terminal reaches its intended readline-safe branch, and the dev terminal gets its own
OpenCode-style branch.

**Tasks**:
- [x] Re-read `lua/neotex/config/keymaps.lua` immediately before editing.
- [x] Add a module-level `M.classify_terminal(cmd_str, bufname)` returning one of
      `"opencode" | "sf1_dev" | "sf1" | "claude" | "aerc" | "generic"`. It must be pure: no
      buffer, window, or global state reads, so a spec can call it with plain strings. Place it
      outside `M.setup` so `require("neotex.config.keymaps")` alone exposes it (verified at plan
      time: a bare headless require succeeds and the module currently exports only `setup`).
- [x] Order the checks command-string-first per Decision 1: `opencode` via the existing
      `cmd_str:match("opencode%s+%-%-port")`; then `sf1_dev` via `cmd_str:match("^sf1%-dev")`;
      then `sf1` via `cmd_str:match("sf1_proxy%.py")` (the styled form) or
      `cmd_str:match("^sf1%s")` or `cmd_str == "sf1"` (the unstyled forms); then the buffer-name
      checks `claude` and `aerc`; then `generic`. The dev test must precede the release tests and
      the release tests must not match a string beginning `sf1-`.
- [x] Rewrite `_G.set_terminal_keymaps` to call the classifier once and branch on the label,
      preserving today's behavior for every existing label: the `<Esc>` pair is set unless the
      label is `claude` or `aerc`; `aerc` receives no navigation maps; `claude` and `generic`
      receive all four window-navigation maps; `sf1` receives `<C-h>` only, with its existing
      readline comment block kept verbatim.
- [x] Add the `sf1_dev` branch: `<C-j>` to `<Down>`, `<C-k>` to `<Up>`, `<C-h>` to `wincmd h`,
      `<C-l>` to `wincmd l` — the four safe lines from the `is_opencode` branch. Leave `<C-g>`
      unmapped, with a comment recording that the OpenCode branch's `<C-g>` toggles the embedded
      `opencode.nvim` terminal and would therefore toggle a different terminal from inside this
      one. Do not exclude `sf1_dev` from the `<Esc>` remap: it runs the same TUI as the
      `is_opencode` branch, which is not excluded either. Flag this as the one behavior Phase 5
      confirms by hand.
- [x] Create `lua/neotex/config/keymaps_spec.lua` asserting `M.classify_terminal` for, at minimum:
      the styled release command (`python3 '<path>/sf1_proxy.py' --separator blank -- sf1 --project 'x'`)
      to `sf1`; the unstyled release command (`sf1 --project 'x'`) to `sf1`; the bare `sf1` to
      `sf1`; `sf1-dev` to `sf1_dev`; an `opencode --port 1234` command to `opencode`; a nil
      command with a `claude`-bearing buffer name to `claude`; an `aerc` buffer name to `aerc`; an
      unrelated command to `generic`; and, pinning Decision 1, the styled release command inside a
      buffer name containing `claude` to `sf1` rather than `claude`.
- [x] Update the AI/ASSISTANT and TERMINAL MODE blocks of the file's own header reference table
      for the new and corrected bindings, keeping the existing column alignment and adding no
      emoji.

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: This phase assumes the classification logic is reachable at exactly one site,
`_G.set_terminal_keymaps` in `lua/neotex/config/keymaps.lua`. Confirm at implementation time with
`grep -rn 'is_sf1\|is_opencode\|is_claude\|is_aerc\|snacks_terminal' lua/ after/` and fold any
additional site into this phase rather than deferring it.

**Tier Justification**: The edit is confined to one file plus its new sibling spec, whose
classification behavior is fully covered by the direct run `nvim --headless -c "lua require('plenary.test_harness').test_file('lua/neotex/config/keymaps_spec.lua')" -c "qa!"`; `bash .claude/scripts/verify-touched.sh lua/neotex/config/keymaps.lua lua/neotex/config/keymaps_spec.lua` returns `__FULL_SWEEP__` only, so no shell suite covers either path.

**Files to modify**:
- `lua/neotex/config/keymaps.lua` - pure M.classify_terminal, label-based set_terminal_keymaps, new sf1_dev branch, header reference table
- `lua/neotex/config/keymaps_spec.lua` - new classification spec covering all six labels and the Decision 1 precedence case

**Verification**:
- `nvim --headless -c "lua require('plenary.test_harness').test_file('lua/neotex/config/keymaps_spec.lua')" -c "qa!"`
  reports zero failures and zero errors.
- `nvim --headless -c "lua assert(type(require('neotex.config.keymaps').classify_terminal) == 'function')" -c "qa!"`
  exits 0, confirming the predicate is module-level rather than closure-scoped.
- The release terminal's `<C-h>`-only readline comment block is still present verbatim.

---

### Phase 4: Host Wiring [COMPLETED]

**Goal**: The toggle key, a new always-picker key, and the matching user commands reach the new
entry points, with cross-tool coordination unchanged in kind.

**Tasks**:
- [x] Re-read `lua/neotex/plugins/ai/sapience-plugin.lua` and
      `lua/neotex/plugins/editor/which-key.lua` immediately before editing.
- [x] Leave `hide_coding_agents` and its installation as the module's `on_open`
      (`sapience-plugin.lua:94`) unchanged: Phase 2 routes both variants through the hook, so the
      host side needs no edit for requirement 5.
- [x] Keep the `Sf1` user command bound to `sapience.toggle()`, which is now the smart toggle, and
      update its `desc` to say it pickers when nothing is running.
- [x] Register a second user command, `Sf1Pick`, calling `sapience.show_picker()`, with a `desc`
      naming it as the always-picker entry point.
- [x] In `which-key.lua`, update the `<leader>as` entry's `desc` from `"sf1 sapience chat"` to
      wording that names the toggle-or-picker behavior, and add `<leader>aS` mapped to
      `<cmd>Sf1Pick<CR>` with a `desc` naming it the SF-1 variant picker, reusing the same icon.
      `<leader>aS` was confirmed free at plan time: no live `<leader>a` uppercase binding exists
      under `lua/` (the only occurrence, `<leader>aW`, is commented out).
- [x] Confirm both files still load: the sapience spec is a virtual lazy.nvim plugin pointing at
      the directory, so a syntax error surfaces only at load time.

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Commit Mode**: per-substep

**Tier Justification**: The edit spans two host-wiring files consumed only at startup, and the
covering check is the direct run `nvim --headless -c "lua assert(vim.fn.exists(':Sf1') == 2 and vim.fn.exists(':Sf1Pick') == 2)" -c "qa!"`, which loads both changed files and their direct dependents; `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/sapience-plugin.lua lua/neotex/plugins/editor/which-key.lua` returns `__FULL_SWEEP__` only, so no shell suite covers either path.

**Files to modify**:
- `lua/neotex/plugins/ai/sapience-plugin.lua` - Sf1 description update, new Sf1Pick user command
- `lua/neotex/plugins/editor/which-key.lua` - <leader>as description update, new <leader>aS picker binding

**Verification**:
- `nvim --headless -c "lua vim.defer_fn(function() print('Sf1='..vim.fn.exists(':Sf1')..' Sf1Pick='..vim.fn.exists(':Sf1Pick')) end, 500)" -c "sleep 1" -c "qa!"`
  reports `2` for both commands, confirming registration after the `VeryLazy` event.
  *(deviation: altered -- as literally written this command reports `0` for both in this
  harness: lazy.nvim's own `very_lazy()` gates `VeryLazy` on `UIEnter`, which a headless session
  with no `-c "doautocmd UIEnter"` never fires, so `VeryLazy` never runs regardless of either
  file's content; this is pre-existing lazy.nvim wiring, unrelated to this phase's edits, not
  something introduced here. Re-run with `-c "doautocmd UIEnter"` prepended:
  `nvim --headless -c "doautocmd UIEnter" -c "lua vim.defer_fn(function() print('Sf1='..vim.fn.exists(':Sf1')..' Sf1Pick='..vim.fn.exists(':Sf1Pick')) end, 500)" -c "sleep 1" -c "qa!"`
  reports `Sf1=2 Sf1Pick=2`, confirming registration after `VeryLazy` as intended.)*
- `grep -n '<leader>aS' lua/neotex/plugins/editor/which-key.lua` returns exactly one entry, and
  `grep -rn '<leader>aS' lua/` shows no other live binding on that key.
- `nvim --headless -c "qa!"` produces no startup errors.

---

### Phase 5: Documentation Sync and Acceptance Close [COMPLETED]

**Goal**: Every documentation surface describing the SF-1 launch matches the shipped behavior, and
the acceptance criteria that cannot be checked headless are recorded as an explicit by-hand
checklist.

**Tasks**:
- [x] Re-read each file below immediately before editing.
- [x] Update `lua/neotex/plugins/ai/sapience/README.md`: add `dev.cmd` to the configuration table;
      document the two variants and how they differ (proxied and `--project`-scoped versus bare
      and working-directory-scoped, citing `sf1.ts`'s `process.cwd()` resolution); document the
      picker, the toggle-versus-picker rule, and `:Sf1Pick` / `<leader>aS` as the stated way back
      to the picker; record that `sf1-dev` on PATH is not a launch guarantee because its wrapper
      exits non-zero when its secret file is absent, and that the terminal buffer surfaces that
      stderr; extend the existing "Only `<C-h>` is taken from the REPL" note to say that the
      dev terminal instead takes the four OpenCode-style maps and leaves `<C-g>` unmapped; add the
      accepted `:lcd` nuance from Decision 3. Follow the existing heading structure; add no emoji.
- [x] Update `lua/neotex/plugins/ai/README.md` around its `<leader>as` line to describe the
      toggle-or-picker behavior and name `<leader>aS`.
- [x] Update the `<leader>as` row of `docs/MAPPINGS.md` and add a `<leader>aS` row, matching the
      surrounding table format. `keymaps.lua`'s own header states the consistency obligation
      between the two files, so this is the same edit, not an extra scope.
- [x] Correct the two stale `<leader>as` descriptions in `docs/AI_TOOLING.md`, which label it the
      AI tool picker — wrong both before and after this change — and add `<leader>aS`.
- [x] Reference no task number in any file under `lua/` or `docs/`; cite durable anchors
      (filenames, headings, binding names) instead, per `no-task-references-in-deliverables.md`.
      State the current design only, with no supersession or draft-history language, per
      `no-record-versioning-in-deliverables.md`.
- [x] Record the by-hand acceptance checklist in the implementation summary, as items the agent
      cannot discharge: the picker appears with neither variant running; each variant opens in the
      40 percent right sidebar; toggling hides and re-shows a live session without restarting it;
      `<C-h>` leaves either terminal to the left; and `<Esc>` behaves acceptably in the dev TUI
      (the one behavior Phase 3 flagged as unverifiable headless).
- [x] Fold in the fifth surface the Scope Hypothesis grep turned up: the
      `AI/ASSISTANT GLOBAL KEYBINDINGS` table in `lua/neotex/config/keymaps.lua` still described
      `<leader>as` as the "AI tool session picker", the same staleness `docs/AI_TOOLING.md`
      carried. Corrected to name the SF-1 toggle-or-picker behavior. *(deviation: altered -- the
      Scope Hypothesis named four documentation files; the grep returned a fifth live surface,
      folded in here exactly as that hypothesis directs. `lua/neotex/plugins/ai/claude/README.md`
      was left alone as planned.)*

**Timing**: 0.75 hours

**Depends on**: 3, 4

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: Four documentation files are asserted to be the complete set describing the
SF-1 launch. Confirm at implementation time with
`grep -rn 'leader>as\|Sf1\|sf1 sapience' lua/ docs/ --include=*.lua --include=*.md` and fold any
further surface into this phase. The plan-time run of that grep returned these four files plus
`lua/neotex/plugins/ai/claude/README.md:178`, whose `<leader>as` line describes Claude session
browsing and belongs to a different, pre-existing staleness — leave it alone.

**Files to modify**:
- `lua/neotex/plugins/ai/sapience/README.md` - dev config entry, two-variant behavior, picker and re-entry key, launch-failure note, dev keymap note, :lcd nuance
- `lua/neotex/plugins/ai/README.md` - <leader>as behavior line and <leader>aS
- `docs/MAPPINGS.md` - <leader>as row correction and new <leader>aS row
- `docs/AI_TOOLING.md` - two stale <leader>as descriptions and new <leader>aS

**Verification**:
- Both spec files run green headless: `lua/neotex/plugins/ai/sapience/init_spec.lua` and
  `lua/neotex/config/keymaps_spec.lua`, each reporting zero failures and zero errors. The
  `init_spec.lua` baseline at the starting commit `d0175d27e` was measured at plan time as
  Success 5 / Failed 0 / Errors 0, so this is an absolute criterion: no pre-existing failure is
  being worked around.
- `nvim --headless -c "qa!"` produces no startup errors.
- `bash .claude/scripts/check-task-references.sh` (or the repository's equivalent lint) reports no
  task-number reference in any file this plan touched outside `specs/**`.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  `bash .claude/scripts/verify-touched.sh` over the paths this phase touched, plus an explicit
  deferral of the complete gate set to the orchestration close, which owes it once per
  invocation. This phase does not invoke the full battery independently. Run standalone with no
  orchestration close to defer to, the complete gate set runs directly instead.

**Verification Notes (measured in this dispatch, not inherited)**:
- `init_spec.lua`: Success 14 / Failed 0 / Errors 0. `keymaps_spec.lua`: Success 10 / Failed 0 /
  Errors 0. Both absolute, as the criterion requires.
- `nvim --headless -c "qa!"`: exit 0, no startup errors.
- Command registration after `UIEnter`: `Sf1=2 Sf1Pick=2`.
- `check-task-references.sh`: `PASS: 0 unexempted task-reference occurrences`, exit 0.
- Scoped discharge: `verify-touched.sh --task-dir ...` over this phase's five touched paths
  resolved 19 SELECT suites (17 passed) and fell `docs/MAPPINGS.md`, `docs/AI_TOOLING.md` and
  `lua/neotex/config/keymaps.lua` to the OWED fallback set (102 free suites, 101 passed), with
  the OWED classification recorded durably in this task's own `records/full-sweep-owed.jsonl`.
  `test-check-record-versioning.sh` and `test-check-task-references.sh` both passed in the
  SELECT set.
- Two failing suites, both established foreign to this task rather than waived:
  `test-gate-cache-equivalence.sh` (classified EXPECTED by the harness) and
  `test-lint-agent-contracts.sh`. Neither greps any path this plan touched (measured: zero hits
  for `lua/`, `sapience`, `which-key` in either suite). `test-lint-agent-contracts.sh`'s own
  failing-assertion count moved from 1 to 23 between two runs in this one dispatch, during which
  this task edited only four documentation files and one Lua header comment -- a count that moves
  without its inputs being touched is a concurrent writer's, not this task's. Independently,
  `test-stall-reprompt-wiring.sh` failed in the earlier run and passed in the later one with no
  action taken here, confirming the shared tree changed under sibling hands mid-dispatch.
- The complete gate set was DEFERRED to this /orchestrate invocation's once-per-batch close,
  per the dispatch's Batch Gate Deferral directive, and was not independently run here.

---

## Testing & Validation

- [ ] `lua/neotex/plugins/ai/sapience/init_spec.lua` green headless, covering: the release
      command's two existing shapes unchanged; the dev command equal to `"sf1-dev"` with no proxy
      and no `--project`; `dev.cmd` validation; the picker's two labels; the dev-unavailable label
      and its refusal to spawn; the no-picker single-live-variant toggle; and the sibling hide on
      open.
- [ ] `lua/neotex/config/keymaps_spec.lua` green headless, covering all six classification labels,
      the styled and unstyled release command forms, `sf1-dev`, and the command-before-buffer-name
      precedence case.
- [ ] `nvim --headless -c "qa!"` clean; `:Sf1` and `:Sf1Pick` both registered after `VeryLazy`.
- [ ] `lua/neotex/plugins/ai/sapience/` contains exactly one `neotex.*` require, the backend line.
- [ ] By hand (not agent-dischargeable): picker appears with nothing running; each variant opens in
      the 40 percent right sidebar; toggling hides and re-shows a live session without restarting
      it; `<C-h>` leaves either terminal to the left; `<Esc>` is acceptable in the dev TUI.

## Artifacts & Outputs

- Modified: `lua/neotex/plugins/ai/sapience/init.lua`,
  `lua/neotex/plugins/ai/sapience/terminal.lua`,
  `lua/neotex/plugins/ai/sapience/init_spec.lua`,
  `lua/neotex/plugins/ai/sapience/README.md`,
  `lua/neotex/plugins/ai/sapience-plugin.lua`,
  `lua/neotex/plugins/ai/README.md`,
  `lua/neotex/config/keymaps.lua`,
  `lua/neotex/plugins/editor/which-key.lua`,
  `docs/MAPPINGS.md`, `docs/AI_TOOLING.md`
- Created: `lua/neotex/config/keymaps_spec.lua`
- Implementation summary under `specs/758_sf1_picker_choose_release_or_dev_on_launch/summaries/`,
  carrying the by-hand acceptance checklist results.

## Rollback/Contingency

Each phase commits separately, so any phase can be reverted with `git revert` of its own commit
without disturbing the others. Phase 1 and Phase 3 are the only phases that change existing
behavior rather than adding to it; both are additive-with-defaults (optional parameters, a new
label-based branch preserving every current label's behavior), so reverting a later phase leaves a
coherent intermediate state. If the dev variant proves unusable interactively, Phases 1 through 4
can stand with the dev entry suppressed by setting `dev.cmd` to a non-executable value, which
drives the already-specified unavailable-entry path rather than requiring a code change. Before any
intentional rollback that a dirty tree would block, take a snapshot first with
`bash .claude/scripts/git-snapshot.sh 758`.
