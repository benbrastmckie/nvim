# Research Report: Sapience Capture Toggle Keymap

- **Task**: Sapience capture toggle keymap - Add a which-key keymap under the `<leader>a`
  Sapience group that toggles the current repository's Sapience capture on or off.
- **Started**: 2026-12-05T00:00:00Z
- **Completed**: 2026-12-06T00:00:00Z
- **Effort**: small (1 new function + 1 keymap + tests, ~150-250 LOC)
- **Dependencies**: task 730 (seed-if-absent for the capture/activation coupling) — completed
- **Sources/Inputs**:
  - `lua/neotex/plugins/ai/sapience/init.lua`, `terminal.lua`, `init_spec.lua`
  - `lua/neotex/plugins/ai/shared/picker/ai-tool-picker.lua`, `config.lua`
  - `lua/neotex/plugins/editor/which-key.lua`, `lua/neotex/config/keymaps.lua`
  - `lua/neotex/plugins/ai/sapience-plugin.lua`
  - `lua/neotex/util/notifications.lua`
  - `.claude/scripts/setup-sapience-mcp.sh` (seed-if-absent writer, task 730's deliverable)
  - Vendor CLI source on disk: `~/.sapience/sapience_capture.py`, `~/.sapience/upload.py`
    (`projects_cli`), `~/.sapience/extract_local.py` (`.run.lock`), live `sapience --help` and
    `sapience projects` output, live `~/.sapience/config.json`
- **Artifacts**: this report
- **Standards**: report-format.md, neovim-lua.md, state-management.md
- **Landing Target**: implementation plan for task 731's own three-file edit (see File Scope
  Discrepancy finding below for the actual touched-file set)

## Executive Summary

- The vendor CLI's own `sapience projects on|off <path>` already seeds-if-absent when given a
  real filesystem path (`set_project()` auto-adds a disabled entry before applying
  `enabled=...`); task 730 added a second, independent seed-if-absent layer at the
  `setup-sapience-mcp.sh --capture-set` (SessionStart hook) call site. Both layers are now in
  place, so the toggle keymap can safely call `sapience projects on|off <root>` even for a
  repository never previously listed.
- `capture.projects[]` entries key on `path_prefix`. The READ-side state-reporting rule
  (`match_project`, used by the SessionStart hook's own reporting) is longest-prefix; the
  WRITE-side idempotence key (`set_project`, what `sapience projects on|off` itself uses) is
  exact string-equality on a `realpath`'d path. Requirement (2) is correct to insist on exact
  matching for the keymap's own status read, since it must predict what the write path will do.
  Nothing in `~/.sapience/config.json` is sanctioned for direct Lua edits — the sole writer is
  `sapience projects on|off`.
- `.run.lock` (`extract_local.py`'s `_run_lock()`) is acquired ONLY by `sapience sync` /
  `sapience backfill` (and their LaunchAgent/systemd timer invocations) via a non-blocking
  `flock`; `sapience projects on|off` does not call `_run_lock()` at all in the installed
  client. The hazard is therefore a side-channel one (`capture.projects[].enabled` and
  `~/.sapience/config.json` can in principle be touched by the panel-sync HTTP round-trip that
  `projects_cli()` runs unconditionally after every `sapience projects ...` call, which has an
  8s network timeout), not a direct lock collision — see Findings for the exact mechanism and a
  concrete "surface, don't work around" design.
- **File Scope Discrepancy (flag for planning)**: the task's declared `file_scope`
  (`lua/neotex/plugins/ai/sapience/init.lua`, `init_spec.lua`, `lua/neotex/config/keymaps.lua`)
  does not actually contain either the which-key `<leader>a` entries or the shared-picker layer
  owner decision (a) names. The live `<leader>a` bindings (including the existing Sapience
  entries `<leader>ad`/`<leader>as`/`<leader>aS`) are registered in
  `lua/neotex/plugins/editor/which-key.lua`, not `keymaps.lua` (which only carries the global
  `<C-CR>` maps owner decision (b) says to leave unchanged). The "shared picker layer" owner
  decision (a) names is `lua/neotex/plugins/ai/shared/picker/ai-tool-picker.lua`. `file_scope`
  is documented as anticipated/descriptive, not validated (`state-management.md`), so this is
  not a blocker, but the plan should declare the real edit set:
  `ai/sapience/init.lua`, `ai/sapience/init_spec.lua`, `ai/shared/picker/ai-tool-picker.lua`,
  and `editor/which-key.lua`.
- No which-key letter under `<leader>a` is free of any history, but several carry only stale
  comments referencing long-removed bindings. The cleanest, zero-history choice is
  `<leader>aP` ("Project capture toggle") — see Findings for the full collision survey.

## Context & Scope

Scope: design the integration points, data contract, and safety behavior for a new which-key
entry that reports and toggles whether this repository's Sapience transcript capture is
enabled, using the vendor `sapience` CLI as the sole writer of
`~/.sapience/config.json`. Out of scope: implementation itself (left to the plan/implement
phases), and any change to the seed-if-absent mechanics (task 730, already completed).

## Findings

### 1. The "shared picker layer" and the two UI idioms it already contains

`lua/neotex/plugins/ai/shared/picker/ai-tool-picker.lua` is the module `<C-CR>`
(`lua/neotex/config/keymaps.lua:371-392`) drives via `picker.smart_toggle()`. It contains two
distinct confirmation idioms, not one:

- A **bare `vim.ui.select`** (`M.show_tool_picker`, `M.show_commands_picker`): a flat
  label/value list with no current-state display beyond item ordering.
- A **Telescope dropdown** (`M.show_opencode_session_picker`): built from
  `require("telescope.pickers")`/`finders`/`require("telescope.themes").get_dropdown`, with
  `attach_mappings`/`actions.select_default:replace`. Critically, this idiom already renders
  *current state inline in the option label* (e.g. `"Restore last session (%s)" % age_text`
  vs. `"Restore last session (none yet)"` when no prior session exists) — exactly the
  absent/disabled/enabled distinction requirement (2) asks for.

Owner decision (a)'s "not a bare `vim.ui.select` — find the right entry point in that layer"
reads most naturally as: reuse the **Telescope-dropdown** idiom (option labels carrying current
state, as `show_opencode_session_picker` does), not the plainer `vim.ui.select` Stage-1 picker.
`neotex.plugins.ai.sapience.init.lua`'s own `M.show_picker` (SF-1 variant picker) is a bare
`vim.ui.select` and is *not* the layer owner decision (a) points at — it points at the
`shared/picker/` directory specifically.

Sapience's own `init.lua` has **no existing public function suited to a generic confirm/toggle
dialog** to delegate to directly; the "right entry point" is therefore a *new* function added
to `ai-tool-picker.lua` (or a Telescope-dropdown call site built in `which-key.lua` using the
same three-line theme/pickers/finders/attach_mappings pattern already proven there), not an
existing exported entry point waiting to be discovered. `telescope.nvim` is already a hard
dependency of that file, so no new dependency is introduced either way.

### 2. The Extraction Constraint: `init.lua` is deliberately `neotex.*`-free

`ai/sapience/init.lua`'s header states: *"This file MUST NOT require anything from the neotex
namespace, with one deliberate exception: the backend require immediately below. That is the
only line to edit if this directory is ever lifted into a standalone repo."* This is why
`lua/neotex/plugins/ai/sapience-plugin.lua` exists as a separate host-wiring file: it injects
neotex-namespace dependencies (coding-agent hide/show hooks, the repo registry for
`Sf1Dashboard`) into the portable module via parameters/opts rather than `require`-ing them
from inside `init.lua`. Consistently, every notification already inside `init.lua`/`terminal.lua`
uses bare `vim.notify(msg, vim.log.levels.X)`, never `neotex.util.notifications`.

Consequence for requirement (4) ("surface exit status... through the config's existing
notification path"): there are two different "existing notification paths" in play —
`neotex.util.notifications` (used by the `<leader>a` bindings in `which-key.lua`, e.g.
`notify.editor(...)` for the yolo-mode and sleep-inhibitor-kill actions) and bare `vim.notify`
(used throughout `ai/sapience/` itself). Given the file-scope implications above, the
consistent design is: keep the root-resolution/status-read/CLI-shelling primitives inside
`init.lua` using bare `vim.notify` (matching that file's own established, portability-motivated
convention — identical to `_warn_styling_unavailable`'s pattern), and let the which-key/picker
glue in `which-key.lua`/`ai-tool-picker.lua` (both already neotex-namespace) use
`neotex.util.notifications` if richer categorization is wanted for the confirmation result.
Both choices satisfy requirement (4) as literally stated ("not `print()`"); the portability
header is the deciding factor between them for anything added inside `init.lua` itself.

### 3. `capture.projects[]` matching: exact-path (write) vs. longest-prefix (read)

Confirmed directly from the installed vendor source (`~/.sapience/sapience_capture.py`):

- `match_project(cap, cwd)` (docstring: *"longest prefix wins"*) is the READ-side helper used
  for reporting/activation-detection purposes (mirrored in `setup-sapience-mcp.sh`'s own
  prefix-match reporting code, which explicitly cites this same longest-prefix rule).
- `set_project(cap, key, enabled=...)` (the function `sapience projects on|off <path>` itself
  calls, via `upload.py:projects_cli`) matches by **exact string equality**:
  `x['path_prefix'] == kp` where `kp = os.path.realpath(os.path.expanduser(key))`. If no entry
  matches, and `key` is a real, non-home, non-system-root directory, `set_project` silently
  **adds a new entry** (`enabled=False` initially, then immediately overridden by the caller's
  `enabled=` argument) rather than refusing.

This confirms requirement (2) is correctly specified: the keymap's own pre-prompt status read
must replicate `set_project`'s exact-match key (`os.path.realpath` of the resolved repo root),
never the longest-prefix rule, or its "current state" display could show a parent-repo's
`enabled` value for a child repo that has no exact entry of its own — precisely the bug
`setup-sapience-mcp.sh`'s own comments (lines ~44-51) call out as the reason it uses exact-match
too.

Live example from this machine's own `~/.sapience/config.json`: `/home/benjamin/.config/nvim`
has an exact entry today (`"name": "nvim", "enabled": true`) — so a same-session dry run of the
toggle's read-path would currently classify this repo as **enabled**, not absent.

### 4. The vendor CLI call, and what `sapience projects on|off` actually does end-to-end

`sapience projects on|off <path>` (shim: `sapience → extract_local.py --projects → upload.py:
projects_cli`) does the following, synchronously, from the caller's point of view:
1. Resolves/mutates the in-memory capture map via `set_project` (seed-if-absent, as above).
2. Persists it via `_persist_capture(cap)` → `save_capture()`, which rewrites the WHOLE
   `capture` key of `~/.sapience/config.json` (mode 0600), leaving all other top-level keys
   untouched.
3. Re-prints the full `cap['projects']` table (the `[x]`/`[ ]` listing seen in the live
   `sapience projects` output above) — i.e. its **stdout already contains a full status
   report**, not just the one line that changed.
4. Unconditionally calls `capture_sync()` — a **network round-trip** (GET then POST to
   `https://app.spnc.ai/v1/capture`, each with an 8s timeout) that can also overwrite
   `~/.sapience/config.json` a second time if the hosted panel has a newer edit pending. This
   confirms requirement (3)'s "never block the UI" is not a style preference: a synchronous
   call can legitimately take up to ~16s on a slow/offline network before the two timeouts
   elapse, all while the CLI process is still writing to the very file the keymap's own status
   read consults.

Exit code and stdout/stderr from this command are the only reliable signal of success — there
is no separate machine-readable form (no `--json` flag observed in the installed client). The
toggle implementation should treat a non-zero exit, or stdout matching the vendor's own
`"no project named %s"` refusal message, as a failure to surface, not a silent no-op.

### 5. `.run.lock` — what it actually gates (and does not)

From `~/.sapience/extract_local.py`: `_run_lock()` opens `~/.sapience/.run.lock` and takes a
**non-blocking `fcntl.flock(LOCK_EX | LOCK_NB)`**, called only when `(SYNC or BACKFILL)` is set
(`sapience sync`, `sapience backfill`, and their scheduled/LaunchAgent invocations) — see
`extract_local.py:2091`. The `--projects` dispatch (`sapience projects ...`) returns from
`main()` **before** that line is ever reached (`extract_local.py:1995-1997`), so the installed
client, as shipped today, does **not** itself acquire or check `.run.lock` for an `on|off` call.

This means the hazard requirement (5) names is not a direct lock collision in the current
client, but a narrower one: an extraction holding `.run.lock` is evidence that an
`extract_local.py` process is live and may, independently and at any moment during that run,
write `~/.sapience/config.json` (e.g. if its own code path ever calls `save_capture`/
`capture_sync`, or in a future client revision that does gate `--projects` on the lock too).
"Surface, rather than work around" (per the dispatch) is satisfied by: before shelling the
toggle command, check whether `~/.sapience/.run.lock` exists AND its recorded pid
(`str(os.getpid())`, written as the lock file's sole content) is still alive; if so, notify the
user that an extraction is currently running and may delay or interleave with the config write,
**without** attempting to wait for, remove, or otherwise bypass the lock file. Doing anything
else (deleting the lock, waiting on it, re-trying in a loop) would be "working around" the
hazard, which the requirement explicitly forbids; a plain advisory notification before
proceeding is the one behavior consistent with the wording.

### 6. Root resolution: buffer vs. cwd

`init.lua`'s existing `_resolve_project()` "git" strategy already does
`vim.fn.system("git rev-parse --show-toplevel ...")`, but rooted at `vim.fn.getcwd()`, not the
current buffer — exactly the behavior requirement (1) says NOT to reuse as-is. Neovim 0.12.3
(the version installed here) ships `vim.fs.root(bufnr_or_path, {".git"})`, which walks up from
a buffer's own directory and needs no subprocess; it returns `nil` when no match is found,
giving a direct, synchronous implementation of requirement (1)'s "a buffer outside any
repository is reported with no change made" (no existing call site for `vim.fs.root` exists
anywhere in this repo today — this would be the first).

### 7. Async CLI invocation: `vim.system` vs. the repo's established `vim.fn.jobstart` idiom

No call site in this repository uses `vim.system` today (zero matches for `vim%.system%(` under
`lua/neotex/`). `vim.fn.jobstart` is the established async-subprocess idiom repo-wide (14+ call
sites), including inside this exact picker layer's own `config.lua`
(`vim.fn.jobstart({"npm","install"}, {cwd=..., on_exit=function(_, code) ... vim.schedule(...)
end}})`. Both satisfy requirement (3) ("vim.system or equivalent; never block the UI"); given
Neovim 0.12.3 is confirmed installed, `vim.system` is available too and is arguably a cleaner
API (structured `{code, stdout, stderr}` result passed to its callback vs. jobstart's
multi-callback shape), but using `jobstart` keeps this one new call site consistent with every
other async shell-out in the codebase, including the two already living in this same picker
directory.

### 8. Which-key letter collision survey under `<leader>a`

Active (non-commented) bindings today: `a` (group), `l`, `c`, `i`, `d`, `s`, `S`, `r`, `y`, `k`.
Several letters carry only **stale comments** referencing bindings that no longer exist in
code (`b`, `h`, `m`, `o`, `p`, `t` are each commented out; `w`/`W` are referenced only in a
`vim.notify` message string inside dead/commented code in
`lua/neotex/plugins/ai/claude/core/worktree.lua`, with no live `keymap(...)` call backing it).
Fully history-free letters (zero occurrences of `<leader>a{letter}` anywhere in `lua/` or
`after/`, lower or upper case): `e`, `f`, `g`, `j`, `n`, `q`, `u`, `v`, `x`, `z`, and every
uppercase letter except `W`. `<leader>aP` ("Project capture toggle") is recommended: mnemonic,
zero history, and visually adjacent to the existing Sapience cluster (`ad`/`as`/`aS`) in the
`<leader>a` group.

### 9. Existing test pattern (`init_spec.lua`)

Plenary/busted-style (`describe`/`it`/`assert.*`), with a `fresh_init()` helper that clears
`package.loaded` for both `neotex.plugins.ai.sapience.init` and `...terminal` before each
`require`, and monkey-patches `backend.visible`/other backend functions in place
(save-original, substitute, call, restore-original) to intercept without a mocking framework.
Run via `nvim --headless -c "lua require('plenary.test_harness').test_file(...)"`. No existing
spec in this repo mocks `vim.system` or `vim.fn.jobstart`; a new test for the async toggle path
would need to introduce that monkey-patch (same save/substitute/restore shape as the existing
`backend.visible` patches) for the first time.

## Decisions

- Treat `set_project`'s exact-`path_prefix`-equality rule (confirmed from vendor source) as the
  authoritative idempotence key for the keymap's own pre-prompt status read, per requirement
  (2); do not use `match_project`'s longest-prefix rule for this purpose.
- Treat `.run.lock` as an advisory-only, non-blocking signal to surface (per Finding 5), never
  to wait on, remove, or bypass.
- Recommend `<leader>aP` as the which-key letter (Finding 8).

## Recommendations

1. **Resolve file scope before planning**: have the plan declare the actual edit set —
   `lua/neotex/plugins/ai/sapience/init.lua`, `init_spec.lua`,
   `lua/neotex/plugins/ai/shared/picker/ai-tool-picker.lua`, and
   `lua/neotex/plugins/editor/which-key.lua` — in place of the task's anticipated
   `file_scope`, which omits the two files owner decisions (a) and (b) actually point at.
2. **Split the implementation along the existing portability boundary** (Finding 2): put root
   resolution (`vim.fs.root`), the exact-path config.json read, the `.run.lock` liveness check,
   and the async `sapience projects on|off` shell-out inside `ai/sapience/init.lua` using only
   `vim.*` primitives and bare `vim.notify`, mirroring that file's existing
   `_warn_styling_unavailable` convention; put the Telescope-dropdown confirmation UI and the
   which-key registration in `ai-tool-picker.lua` / `which-key.lua`, which already depend on
   `telescope.nvim` and `neotex.util.notifications`.
3. **Reuse the Telescope-dropdown idiom**, not `vim.ui.select` (Finding 1): a new function
   modeled on `show_opencode_session_picker`'s options-array-with-inline-state pattern, with
   exactly two rendered options reflecting the current exact-match state (absent → "Add +
   enable capture for this repo"; enabled → "Disable capture for this repo"; disabled →
   "Enable capture for this repo"), confirmed by selecting it.
4. **Use `vim.fn.jobstart`** for the async shell-out (Finding 7) for consistency with every
   other async call site in this codebase, including the two already in this picker directory,
   unless the plan has a specific reason to prefer `vim.system`'s structured result shape.
5. **Surface `.run.lock` as a pre-flight advisory notification only** (Finding 5): check
   existence + pid liveness before shelling the command; notify and still allow the user to
   proceed (or decline) rather than blocking or auto-retrying.
6. **Follow `init_spec.lua`'s existing test shape** (Finding 9) for new coverage: `describe`/
   `it`, `fresh_init()`-style reload, and a save/substitute/restore monkey-patch of whichever
   async primitive (`vim.fn.jobstart` or `vim.system`) is chosen, plus direct unit coverage of
   the exact-path status classification (absent/disabled/enabled) against a fixture
   `capture.projects` table — no real `~/.sapience/config.json` read in tests.

## Risks & Mitigations

- **Live config.json dependency**: tests must never read the real
  `~/.sapience/config.json` (user's live, 0600, two-way-synced file). Mitigate by making the
  config-path and the parsed `capture` table injectable/mockable in the portable module, the
  same way `backend` is swapped in `init_spec.lua` today.
- **Network latency inside `capture_sync()`** (Finding 4) can make even a successful toggle
  take several seconds; surfacing a single immediate "toggling…" notification before the async
  call resolves avoids the appearance of a hang.
- **Stale which-key comments** (Finding 8) could tempt reuse of a letter like `p`/`o`/`w` that
  looks free but carries old intent; the recommended `P` has zero history in either direction.

## Appendix

- Live vendor CLI help/output and `~/.sapience/config.json` structure captured via
  `sapience --help`, `sapience projects`, and direct file read on this machine on 2026-12-05.
- `set_project`/`match_project`/`project_entry` definitions: `~/.sapience/sapience_capture.py`
  (lines ~184-234, ~461-480).
- `projects_cli`/`capture_sync`: `~/.sapience/upload.py` (lines ~1090-1120, ~1198-1245).
- `_run_lock`/main dispatch order: `~/.sapience/extract_local.py` (lines ~584-604, ~1995-1997,
  ~2091).
- Seed-if-absent writer (task 730's deliverable): `.claude/scripts/setup-sapience-mcp.sh`
  (`process_capture_set`, documented at lines ~345-367).
