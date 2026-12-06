# Implementation Plan: Task #731

- **Task**: 731 - Add a which-key keymap under the `<leader>a` Sapience group that toggles the
  current repository's Sapience capture on or off.
- **Status**: [IMPLEMENTING]
- **Effort**: 4.5 hours
- **Dependencies**: 730 (seed-if-absent for the capture/activation coupling) -- status
  `completed`, verified in `specs/state.json` at plan-authoring time
- **Research Inputs**: specs/731_sapience_capture_toggle_keymap/reports/01_sapience-capture-toggle-keymap.md
- **Artifacts**: plans/01_sapience-capture-toggle-keymap.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md,
  neovim-lua.md
- **Type**: neovim
- **Lean Intent**: false
- **Starting commit**: d5f9583122a4390f507d6b4d028cb3e60d3cdad0 (`master`)

## Overview

Add a `<leader>aP` which-key entry that reports the current repository's Sapience capture state
and toggles it through the vendor `sapience projects on|off` CLI. The work splits along the
portability boundary `lua/neotex/plugins/ai/sapience/init.lua` already declares in its own
header: the `vim.*`-only primitives (buffer-rooted repo-root resolution, exact-path
`capture.projects` status read, `.run.lock` liveness advisory, async CLI shell-out) go into that
module; the Telescope-dropdown confirmation UI goes into the shared picker layer
(`lua/neotex/plugins/ai/shared/picker/ai-tool-picker.lua`), and the keymap registration into
`lua/neotex/plugins/editor/which-key.lua`. Lua never writes `~/.sapience/config.json`; the
vendor CLI stays the sole writer.

### Premise Re-Validation (Carried-Figure Discipline)

Every trigger-class figure the dispatch description carried was re-derived at plan-authoring
time against live state on this machine at commit `d5f958312`:

| Carried claim | Verdict |
|---|---|
| `ai-tool-picker.smart_toggle()` at `lua/neotex/config/keymaps.lua:294-316` | **STALE -- corrected.** The four `<C-CR>` maps calling `picker.smart_toggle()` live at `lua/neotex/config/keymaps.lua:371-392`. The research report cites the same corrected range. The owner decision the citation carries (build on the shared picker layer; leave `<C-CR>` unchanged) is unaffected. |
| `init_spec.lua` exists in `lua/neotex/plugins/ai/sapience/` | CONFIRMED (329 lines). |
| `vim.fs.root` available as a root-resolution option | CONFIRMED. `nvim --version` reports NVIM v0.12.3; `type(vim.fs.root)` is `function`. No call site for it exists in `lua/` today. |
| `sapience projects on|off <root>` is an invocable CLI | CONFIRMED. `command -v sapience` resolves to `/home/benjamin/.nix-profile/bin/sapience`. |
| `~/.sapience/config.json`'s `capture.projects` carries the per-repo entries | CONFIRMED. 16 entries present; `/home/benjamin/.config/nvim` has an exact `path_prefix` entry with `"enabled": true`, so a same-session dry run of the read path classifies this repo **enabled**, not absent. |
| The command "must not run while an extraction holds `.run.lock`" | CONFIRMED AS A HAZARD, with a correction that changes the design. `~/.sapience/.run.lock` **exists right now** and is **not held**: its recorded pid (`2779478`) fails `kill -0`. The lock file persists after `flock` release, so an existence-only check would report "extraction running" permanently. The advisory MUST test pid liveness, never mere existence. |
| A which-key letter free of collision is available | CONFIRMED for `<leader>aP`: zero occurrences of `<leader>aP` anywhere under `lua/` or `after/`. Active `<leader>a` letters today: `l c i d s S r y k`. |
| "Lua must never edit `~/.sapience/config.json` directly" (hard `never`) | PRESERVED as a design constraint, grounded in the research report's end-to-end read of `upload.py:projects_cli` -> `_persist_capture` -> `capture_sync()`: the CLI rewrites the whole `capture` key and then runs an unconditional two-leg HTTP round-trip that can itself overwrite the file. |
| Dependency on task 730 | CONFIRMED `completed` in `specs/state.json`. |

### Research Integration

Five research findings drive the structure directly:

- **Exact-path vs. longest-prefix** (Finding 3): `set_project` -- what `sapience projects on|off`
  itself calls -- matches on exact string equality of a `realpath`'d `path_prefix` and
  seeds-if-absent otherwise; `match_project` (longest prefix) is the read-side reporting rule.
  The status read must replicate the WRITE key, or a child repo with no entry of its own would
  display a parent repo's `enabled` value.
- **The `.run.lock` mechanism** (Finding 5): `sapience projects` never reaches `_run_lock()` in
  the installed client, so the hazard is a side-channel one (a live `extract_local.py` may touch
  the same file independently), not a direct lock collision. "Surface, don't work around" is
  therefore satisfied by a pre-flight advisory only -- never a wait, a retry loop, or a lock
  removal.
- **Portability boundary** (Finding 2): `init.lua`'s header forbids any `neotex.*` require but
  the backend line. Everything added there uses bare `vim.notify`, matching
  `_warn_styling_unavailable`; `neotex.util.notifications` is used only in the two files that
  already depend on it.
- **Telescope-dropdown idiom** (Finding 1): `M.show_opencode_session_picker`
  (`ai-tool-picker.lua:313-410`) already renders current state inline in an option label -- the
  exact absent/disabled/enabled distinction requirement (2) asks for. Owner decision (a)'s "not
  a bare `vim.ui.select`" points here; no existing exported entry point in that layer fits a
  generic confirm/toggle, so a new sibling function is the right entry point.
- **Async idiom** (Finding 7): `vim.fn.jobstart` is the established repo-wide pattern (14+ call
  sites, two of them in this same picker directory's `config.lua`); `vim.system` has zero call
  sites under `lua/neotex/`. This plan uses `vim.fn.jobstart` for consistency.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

`specs/ROADMAP.md` places this task in **M2: Sapience linked projects, capture activation and
collaborator access**, Batch 1 ("Collaborator setup, then seed capture once and give it a
which-key toggle"), dispatch wave 2. M2's gate reads in part: "...extension activation seeds a
repo capture once, never re-asserting it, **with a which-key toggle to turn it back on**." This
plan's final phase is the deliverable that closes that clause. The sibling clause (collaborator
setup) is a separate task and is not advanced here.

## Goals & Non-Goals

**Goals**:
- A `<leader>aP` which-key entry that reports the current repository's exact-path capture state
  (absent / disabled / enabled) before prompting, and offers the opposite action.
- Buffer-rooted repository-root resolution; a buffer outside any repository reports plainly and
  changes nothing.
- The state change performed asynchronously via `sapience projects on|off <root>`, with exit
  status and output surfaced through the existing notification paths.
- A pre-flight, non-blocking `.run.lock` advisory that surfaces the hazard without working
  around it.
- Test coverage in `init_spec.lua`'s existing plenary/`fresh_init()` shape, reading no real
  `~/.sapience/config.json`.
- The two maintained keymap-documentation tables (`docs/MAPPINGS.md`, `docs/AI_TOOLING.md`) gain
  the new row, per this repository's Documentation Policy.

**Non-Goals**:
- No change to `<C-CR>` or to `lua/neotex/config/keymaps.lua` (owner decision (b)); the task's
  anticipated `file_scope` names that file, and this plan deliberately declares a different,
  verified edit set (see Risks).
- No direct Lua write to `~/.sapience/config.json` under any circumstance.
- No change to the seed-if-absent mechanics in `.claude/scripts/setup-sapience-mcp.sh` (task 730,
  completed) and no interference with the SessionStart hook.
- No `README.md` keymap-table repair. Its `<leader>a` table is already stale against live code
  (it lists `<leader>am`, `<leader>ao`, `<leader>ab`, `<leader>ah`, none of which are registered
  today). That drift predates this task and fixing it is out of scope.
- No UI test coverage for the Telescope dropdown itself.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Tests read or mutate the real `~/.sapience/config.json` (user's live, 0600, two-way-synced file) | H | M | Make the config path and the parsed table injectable in the portable module (same shape as `backend` substitution in `init_spec.lua`); every assertion runs against a fixture table. Phase 2 asserts explicitly that no test touches `$HOME/.sapience`. |
| `.run.lock` advisory fires permanently because the lock file persists after release | M | H (confirmed: the live lock file's pid is dead right now) | Pid-liveness check, never existence alone. Phase 1 carries a test for the dead-pid case. |
| Declared `file_scope` in `specs/state.json` omits the two files the owner decisions actually point at (`which-key.lua`, `ai-tool-picker.lua`) and names one this plan will not touch (`keymaps.lua`) | M | H (already observed) | `file_scope` is documented as anticipated/descriptive, not validated (`rules/state-management.md`). This plan's per-phase `Files to modify` blocks are the authoritative edit set; the implementer reports the discrepancy in its summary rather than silently editing `keymaps.lua` to match. |
| Concurrent sibling task 663 is dispatched this same cycle on this shared working tree | M | M | 663's declared scope is `lua/neotex/plugins/ai/shared/extensions/{init,state}.lua` -- disjoint from this plan's `shared/picker/` and `ai/sapience/` paths. Still: re-read each file immediately before editing, stage only this task's own files by explicit path, never `git-snapshot.sh` in reverting mode, and stop and report any foreign commit or modification. |
| `capture_sync()`'s unconditional two-leg HTTP round-trip (8s timeout each) makes a successful toggle appear to hang | M | M | Emit an immediate "toggling..." notification before the async call resolves; report the final exit status and CLI stdout when the job exits. |
| `sapience` absent from PATH on another machine | L | M | `vim.fn.executable("sapience")` guard before any jobstart, with a plain report and no state change. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2, 3 |

Phases within the same wave can execute in parallel.

### Phase 1: Capture primitives in the portable Sapience module [COMPLETED]

**Goal**: Add the four `vim.*`-only primitives the UI layer will call, inside
`lua/neotex/plugins/ai/sapience/init.lua`, honoring that file's no-`neotex.*`-require header.

**Tasks**:
- [x] Add `M.capture_repo_root(bufnr)`: resolve the repository root from the given buffer
      (default `0`) via `vim.fs.root(bufnr, { ".git" })`, NOT from `vim.fn.getcwd()`. Return
      `nil` when the buffer lies outside any repository. Normalize the result the way the
      writer's key does (`vim.uv.fs_realpath`, falling back to `vim.fn.resolve`) so it can be
      compared against a `realpath`'d `path_prefix`.
- [x] Add `M.capture_status(root, opts)`: read `~/.sapience/config.json`
      (`opts.config_path` overrides, for tests), decode with `vim.json.decode` under `pcall`,
      and classify `root` against `capture.projects` by **exact** `path_prefix` equality ->
      `"absent" | "disabled" | "enabled"`. Return a second value naming a read problem
      (missing file, unreadable, undecodable) so the caller can report it rather than guess.
      Accept `opts.capture` as a pre-parsed table so tests never read a real file.
      Do NOT implement longest-prefix matching here.
- [x] Add `M.capture_extraction_active(opts)`: return `true` only when
      `~/.sapience/.run.lock` (`opts.lock_path` overrides) exists AND its sole contents parse as
      a pid that is still alive. Never wait on, remove, re-try against, or `flock` the file.
- [x] Add `M.capture_set(root, enabled, cb)`: guard on `vim.fn.executable("sapience") == 1` and
      report plainly when absent; otherwise `vim.fn.jobstart({ "sapience", "projects",
      enabled and "on" or "off", root }, { stdout_buffered = true, stderr_buffered = true,
      on_stdout/on_stderr capture, on_exit = function(_, code) vim.schedule(...) end })`,
      invoking `cb(ok, code, output)` on the main loop. Treat a non-zero exit, OR stdout
      matching the vendor's own `no project named` refusal, as failure. Never block the UI and
      never write `~/.sapience/config.json` from Lua.
- [x] Emit every message from these four functions via bare `vim.notify(msg, vim.log.levels.X)`,
      matching `_warn_styling_unavailable`'s existing convention in this file -- no
      `neotex.util.notifications` require, no `print()`.
- [x] Add LuaDoc `---@param`/`---@return` annotations on all four, per `neovim-lua.md`.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/sapience/init.lua`
covers this phase's single declared path (suites `test-deploy-orphans.sh`,
`test-deploy-verify-overlap.sh`, `test-mcp-merge-target.sh` -- the selector's own output over
this path at plan time, with no `__FULL_SWEEP__` member), and no externally visible signature in
this module changes, so no dependent-module build is owed.

**Scope Hypothesis**: four new exported functions and roughly 90-120 lines added to a single
441-line file, with no existing function or signature modified. Confirm at implementation time
with `git diff --stat lua/neotex/plugins/ai/sapience/init.lua` and
`git diff lua/neotex/plugins/ai/sapience/init.lua` read through for any touched pre-existing
hunk; if an existing signature does need to change, re-declare this phase's tier as `interface`
and enumerate the dependents before proceeding.

**Files to modify**:
- `lua/neotex/plugins/ai/sapience/init.lua` - add the four capture primitives and their LuaDoc

**Verification**:
- `nvim --headless -c "lua require('neotex.plugins.ai.sapience.init')" -c "qa!"` exits 0 with no
  error output (the `local` row's single-module load check).
- `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/sapience/init.lua` reports a
  green narrowed pass over the three suites named above.
- `nvim --headless -c "lua local s=require('neotex.plugins.ai.sapience.init');
  print(s.capture_status('/home/benjamin/.config/nvim'))" -c "qa!"` prints `enabled`, matching
  the live `~/.sapience/config.json` exact entry measured at plan time.
- A buffer outside any repository: `M.capture_repo_root` returns `nil` (exercised in Phase 2).

---

### Phase 2: Test coverage for the capture primitives [COMPLETED]

**Goal**: Cover the four primitives in `init_spec.lua`'s existing plenary/`fresh_init()` shape,
with no read of the real `~/.sapience/config.json` and no real `sapience` invocation.

**Tasks**:
- [x] Add a `describe("capture_status() exact-path classification", ...)` block asserting all
      three classifications against an injected fixture `capture.projects` table: an exact
      `path_prefix` match with `enabled = true` -> `"enabled"`; exact match with
      `enabled = false` -> `"disabled"`; no exact match -> `"absent"`.
- [x] Add the discriminating case the exact-vs-prefix requirement exists for: a fixture
      containing only a PARENT path entry (`enabled = true`) and a child root with no entry of
      its own classifies as `"absent"`, never `"enabled"` -- i.e. the longest-prefix rule is NOT
      in play.
- [x] Add a `describe("capture_extraction_active()", ...)` block: a lock file whose pid is dead
      returns `false` (the live-machine condition measured at plan time); a lock file whose
      contents are the test process's own pid returns `true`; an absent lock path returns
      `false`.
- [x] Add a `describe("capture_set()", ...)` block monkey-patching `vim.fn.jobstart` in the
      existing save-original / substitute / call / restore-original shape: assert the exact argv
      list is `{ "sapience", "projects", "on", root }` for `enabled = true` and `"off"` for
      `enabled = false`, and that the function returns without blocking. Also patch
      `vim.fn.executable` to `0` and assert no jobstart call is made and a failure is reported.
- [x] Assert the no-live-file invariant explicitly: no test in the file passes a `config_path`
      or `lock_path` under `$HOME/.sapience`, and every status assertion uses `opts.capture`
      or a tmpfile fixture.
- [x] Keep the existing 14 tests untouched.

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/sapience/init_spec.lua`
returns `__FULL_SWEEP__` as its entire selector output for this phase's single declared path (no
shell suite covers it), so the covering check is the unmappable criterion run directly -- the
plenary spec run itself, named in Verification below -- with the unmapped path recorded
OWED-NOT-PAID and picked up by the once-per-invocation orchestration close.

**Scope Hypothesis**: approximately 6-8 new `it(...)` cases added to the 329-line
`init_spec.lua`, on top of a measured baseline of exactly 14 Success / 0 Failed / 0 Errors --
re-derived at plan-authoring time, not carried: the full run at commit `d5f958312` printed
`Success: 14`, `Failed: 0`, `Errors: 0`. Confirm at implementation time by re-running the spec
before and after; the post-change run must show `14 + <new>` Success with Failed and Errors
still `0`.

**Files to modify**:
- `lua/neotex/plugins/ai/sapience/init_spec.lua` - add the capture-primitive describe blocks

**Verification**:
- `nvim --headless -c "lua require('plenary.test_harness').test_file('lua/neotex/plugins/ai/sapience/init_spec.lua')" -c "qa!"`
  reports `Failed: 0` and `Errors: 0`, with Success count equal to 14 plus the number of cases
  added (absolute, not baseline-relative: the gate was measured green at the starting commit).
- `grep -n 'HOME\|~/.sapience' lua/neotex/plugins/ai/sapience/init_spec.lua` returns nothing
  pointing at the live config or lock file.
- `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/sapience/init_spec.lua` records
  the path as OWED, deferred to the orchestration close.

---

### Phase 3: Telescope-dropdown capture confirmation in the shared picker layer [COMPLETED]

**Goal**: Add the confirmation UI to `ai-tool-picker.lua`, modeled on
`M.show_opencode_session_picker`'s options-array-with-inline-state idiom, not a bare
`vim.ui.select`.

**Tasks**:
- [x] Add `M.show_sapience_capture_picker()` to
      `lua/neotex/plugins/ai/shared/picker/ai-tool-picker.lua`, using the same five-require
      Telescope preamble (`actions`, `action_state`, `pickers`, `finders`,
      `require("telescope.config").values`) and `get_dropdown` theme block that
      `show_opencode_session_picker` already uses. `telescope.nvim` is already a dependency of
      this file; no new dependency is introduced.
- [x] Resolve the root with `sapience.capture_repo_root(0)` (buffer, not cwd). On `nil`, report
      "not inside a repository -- no change made" via `neotex.util.notifications` and return
      before opening any picker.
- [x] Read state with `sapience.capture_status(root)`. On a read problem, report the named
      problem and return. Render the state in the `prompt_title` and inline in the single
      action option's label, mirroring the research-recommended wording: absent -> "Add + enable
      capture for this repo"; `disabled` -> "Enable capture for this repo"; `enabled` ->
      "Disable capture for this repo". Include a second, explicit "Cancel -- no change" option
      so dismissal is a visible choice.
- [x] Before the picker opens, call `sapience.capture_extraction_active()`; when true, emit a
      WARNING-category advisory naming the live extraction pid and stating that the config write
      may interleave -- then still open the picker. Do not wait, retry, remove the lock, or
      refuse.
- [x] On confirmation: emit an immediate "toggling capture for <root>..." notification, then
      call `sapience.capture_set(root, <opposite of current>, cb)`. In `cb`, report success with
      the resulting state and the CLI's own stdout, or failure with the exit code and stderr --
      all via `neotex.util.notifications` (`notify.ai(msg, notify.categories.USER_ACTION, ctx)`
      on success, `notify.categories.ERROR` on failure). Never `print()`.
- [x] Require the Sapience module lazily inside the function (`require("neotex.plugins.ai.sapience.init")`),
      so the picker module's load order is unchanged.

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/shared/picker/ai-tool-picker.lua`
returns `__FULL_SWEEP__` as its entire selector output for this phase's single declared path, so
the covering check is the unmappable criterion run directly -- the single-module headless load
plus the interactive dry run named in Verification -- and this phase adds a new exported symbol
without changing any existing signature, so no dependent-module build is owed.

**Scope Hypothesis**: one new exported function of roughly 70-100 lines added to the 581-line
`ai-tool-picker.lua`, with `M.smart_toggle`, `M.show_tool_picker`, `M.show_commands_picker`,
`M.show_claude_session_picker` and `M.show_opencode_session_picker` all left byte-identical.
Confirm with `git diff lua/neotex/plugins/ai/shared/picker/ai-tool-picker.lua` read through for
any hunk inside a pre-existing function; a needed change to one of those five promotes this
phase to `interface` and requires enumerating its call sites (`lua/neotex/config/keymaps.lua`
and `lua/neotex/plugins/editor/which-key.lua`) first.

**Files to modify**:
- `lua/neotex/plugins/ai/shared/picker/ai-tool-picker.lua` - add `M.show_sapience_capture_picker`

**Verification**:
- `nvim --headless -c "lua require('neotex.plugins.ai.shared.picker.ai-tool-picker')" -c "qa!"`
  exits 0 with no error output.
- `nvim --headless -c "lua assert(type(require('neotex.plugins.ai.shared.picker.ai-tool-picker').show_sapience_capture_picker) == 'function')" -c "qa!"`
  exits 0.
- Interactive dry run from a buffer inside this repository: the dropdown opens with
  prompt/label text reflecting `enabled` (the live state measured at plan time) and offers
  "Disable capture for this repo" plus "Cancel -- no change"; selecting Cancel leaves
  `~/.sapience/config.json` byte-identical (confirm with `sha256sum` before and after).
- Interactive dry run from a scratch buffer with no file and `cwd` outside any repository: the
  "not inside a repository" report fires and no picker opens.
- `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/shared/picker/ai-tool-picker.lua`
  records the path as OWED, deferred to the orchestration close.

---

### Phase 4: Register `<leader>aP`, document it, and verify end to end [COMPLETED]

**Goal**: Wire the picker to `<leader>aP` in the which-key `<leader>a` group, update the two
maintained keymap-documentation tables, and verify the whole path including that it does not
fight the SessionStart hook.

**Tasks**:
- [x] Re-confirm the letter is still free immediately before editing:
      `grep -rn '<leader>aP' lua/ after/` returns nothing.
- [x] Add, adjacent to the existing Sapience cluster (`<leader>ad` / `<leader>as` /
      `<leader>aS`) in `lua/neotex/plugins/editor/which-key.lua`, an entry of the form
      `{ "<leader>aP", function() require("neotex.plugins.ai.shared.picker.ai-tool-picker").show_sapience_capture_picker() end, desc = "sapience capture: toggle for this repo", icon = "<icon>" }`.
      Keep `mode` at the group default (normal), and do not touch `<C-CR>` or
      `lua/neotex/config/keymaps.lua`.
- [x] Add the matching row to the `### AI/ASSISTANT (<leader>a>)` table in `docs/MAPPINGS.md`,
      beside the existing `<leader>as` / `<leader>aS` / `<leader>ad` rows.
- [x] Add the matching row to the `<leader>a` table in `docs/AI_TOOLING.md` (the table beginning
      at its `<leader>al` row), and extend its `**Keybindings**:` summary line.
- [x] Verify non-interference with the SessionStart hook *(deviation: altered -- see below)*:
      ran the end-to-end toggle twice (enabled -> disabled -> enabled) through the real
      `<leader>aP` keymap; each transition's `enabled` field held the toggled value with no
      duplicate entry, and the repository was restored to `enabled: true` (its measured state
      at the starting commit). While reproducing the "does not re-assert" check, direct
      invocation of the SessionStart hook's own exact call
      (`setup-sapience-mcp.sh --capture-set on --project <path> --quiet`) against the repo-local
      deployed copy confirmed seed-if-absent behaves as task 730 intended; the SAME call against
      the separately-installed, user-level `$HOME/.claude/scripts/setup-sapience-mcp.sh` DID
      re-enable a deliberately-disabled entry -- that global copy is stale (pre-task-730,
      symmetric on/off idempotence), an install/deploy-propagation gap outside this task's Lua
      edit target and explicitly outside its Non-Goals. Logged via `issue-record.sh`
      (`infrastructure/transport unavailable`, severity costly); not fixed here.
- [x] Record the `specs/state.json` `file_scope` discrepancy *(deviation: altered -- narrower
      than described)* in the implementation summary: live re-check at implementation time
      shows `file_scope` names `lua/neotex/config/keymaps.lua` (not touched by this plan, as
      declared) but ALREADY INCLUDES `which-key.lua` and `ai-tool-picker.lua` -- it does not
      omit them as this plan's own text claimed. The only actual discrepancy is `keymaps.lua`.
      `keymaps.lua` was not edited to make the declaration true.

**Timing**: 0.75 hours

**Depends on**: 2, 3

**Verification Tier**: full

**Scope Hypothesis**: one new which-key entry plus exactly two documentation rows (one in
`docs/MAPPINGS.md`, one in `docs/AI_TOOLING.md`) and one summary-line extension in
`docs/AI_TOOLING.md`; `README.md`'s `<leader>a` table is deliberately excluded as pre-existing
drift (it lists `<leader>am`/`<leader>ao`/`<leader>ab`/`<leader>ah`, none registered today) and
no task in this phase requires editing it. Confirm with
`git diff --stat lua/neotex/plugins/editor/which-key.lua docs/MAPPINGS.md docs/AI_TOOLING.md`
and by re-running the free-letter grep above.

**Files to modify**:
- `lua/neotex/plugins/editor/which-key.lua` - register `<leader>aP` in the `<leader>a` group
- `docs/MAPPINGS.md` - add the `<leader>aP` row to the AI/ASSISTANT table
- `docs/AI_TOOLING.md` - add the `<leader>aP` row and extend the keybindings summary line

**Verification**:
- `nvim --headless -c "lua require('neotex.plugins.editor.which-key')" -c "qa!"` exits 0.
- `nvim --headless -c 'lua local m=vim.fn.maparg("<leader>aP","n",false,true); assert(m and next(m))' -c "qa!"`
  exits 0 (the mapping is live), run after a full normal startup so which-key has registered.
- Interactive end-to-end: `<leader>aP` from a buffer in this repository reports `enabled`,
  toggles to disabled on confirmation, reports the CLI's exit status and output, and a second
  `<leader>aP` reports `disabled` and toggles back to enabled. Confirm each transition with
  `python3 -c "import json,os;print([p for p in json.load(open(os.path.expanduser('~/.sapience/config.json')))['capture']['projects'] if p['path_prefix']=='/home/benjamin/.config/nvim'])"`.
- Full `init_spec.lua` plenary run still reports `Failed: 0` / `Errors: 0`.
- **In-dispatch scoped obligation for this `full` tier**:
  `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/sapience/init.lua lua/neotex/plugins/ai/sapience/init_spec.lua lua/neotex/plugins/ai/shared/picker/ai-tool-picker.lua lua/neotex/plugins/editor/which-key.lua docs/MAPPINGS.md docs/AI_TOOLING.md`
  reports green over every suite it resolves, with any unmapped path recorded OWED.
- **Deferral**: under `/orchestrate`, the complete gate set
  (`bash .claude/scripts/verify-deploy.sh`) is NOT run independently in this dispatch; it is
  deferred, in full and unforgiven, to the once-per-invocation orchestration close
  (`context/contracts/batch-gate-stage.md`). Record that deferral in this phase's closure notes.
  A standalone, non-orchestrated run of this phase instead runs
  `bash .claude/scripts/verify-deploy.sh` directly.

---

## Testing & Validation

- [x] `init_spec.lua` passes with `Failed: 0` / `Errors: 0` and a Success count of 14 plus the
      cases added in Phase 2. (24 Success / 0 Failed / 0 Errors.)
- [x] No test reads or writes `~/.sapience/config.json` or `~/.sapience/.run.lock`.
- [x] All three exact-path classifications (`absent`, `disabled`, `enabled`) are covered,
      including the parent-entry-only case that discriminates exact matching from
      longest-prefix matching.
- [x] `capture_extraction_active()` returns `false` for a dead-pid lock file (the live condition
      on this machine) and `true` only for a live pid.
- [x] Each of the four touched Lua modules loads cleanly under
      `nvim --headless -c "lua require(...)" -c "qa!"`.
- [x] `<leader>aP` resolves to a live normal-mode mapping after full startup. (Required manually
      firing the `User VeryLazy` autocmd in headless mode first -- which-key.nvim's own lazy
      trigger needs a UI client, which a plain `--headless` session never attaches; confirmed
      this is not specific to the new mapping -- every pre-existing `<leader>a*` entry shows the
      same `maparg()` emptiness in headless mode until `VeryLazy` is fired.)
- [x] End-to-end toggle round trip leaves `~/.sapience/config.json`'s
      `/home/benjamin/.config/nvim` entry at `enabled: true` with no duplicate entry.
- [x] No `print()` call is introduced on any new code path
      (`git diff | grep -n '^+.*print('` returns nothing).
- [x] No Lua write path to `~/.sapience/config.json` exists
      (`grep -rn 'sapience/config.json' lua/` shows only read paths).

## Artifacts & Outputs

- `lua/neotex/plugins/ai/sapience/init.lua` - four new capture primitives
- `lua/neotex/plugins/ai/sapience/init_spec.lua` - capture-primitive test coverage
- `lua/neotex/plugins/ai/shared/picker/ai-tool-picker.lua` - `M.show_sapience_capture_picker`
- `lua/neotex/plugins/editor/which-key.lua` - `<leader>aP` registration
- `docs/MAPPINGS.md`, `docs/AI_TOOLING.md` - documentation rows
- `specs/731_sapience_capture_toggle_keymap/summaries/01_sapience-capture-toggle-keymap-summary.md`
  - implementation summary, including the `file_scope` discrepancy report

## Rollback/Contingency

Every change is additive and confined to six files in this repository's working tree; no
migration, no generated artifact, and no out-of-repo state is created. To revert, drop the
per-phase commits with `git revert <sha>` (one per phase, per the commit-per-green-substep
mandate) -- never `git reset --hard` on a shared tree carrying sibling task 663's concurrent
work.

If the end-to-end verification in Phase 4 leaves `~/.sapience/config.json` in the wrong state,
restore it with the vendor CLI only -- `sapience projects on /home/benjamin/.config/nvim`
(its measured state at the starting commit) -- never by editing the file.

If Phase 1's `vim.fs.root` approach proves unworkable on a buffer type that reports no
resolvable directory (an unnamed scratch buffer), the contingency is the requirement's own
second option: `git rev-parse --show-toplevel` executed with `cwd` set to the buffer's own
directory -- still buffer-rooted, never `vim.fn.getcwd()`-rooted. This is a fallback within
Phase 1, not a new phase.
