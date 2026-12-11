# Implementation Plan: Task #804

- **Task**: 804 - Add a popup to-do checklist with hold states via checkmate.nvim
- **Status**: [IMPLEMENTING]
- **Effort**: 6 hours
- **Dependencies**: None
- **Research Inputs**: specs/804_add_popup_todo_checklist_checkmate/reports/01_popup-todo-checklist-checkmate.md
- **Artifacts**: plans/01_popup-todo-checklist-checkmate.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md, neovim-lua.md
- **Type**: neovim
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting Commit**: 6b5cc65a0

## Overview

Add `bngarren/checkmate.nvim` as a narrowly-scoped markdown todo state machine, host it in a
`Snacks.scratch` floating window bound to `<leader>tt`, and resolve the three overlaps it creates
with the existing autolist layer — while cleaning up that layer's four global variables and two
pieces of dead code in the same pass. The research phase settled the key design fork empirically:
checkmate's `files` patterns stay narrow (a single dedicated popup todo file), because its
`<CR>` list-continuation handler engages only on lines that already carry a checkbox marker and
it neither renumbers ordered lists nor collapses empty bullets — so autolist's regex checkbox
cycle and renumbering stay required everywhere else. Done when the popup opens on `<leader>tt`
with all four markers (`[ ]`, `[.]`, `[:]`, `[x]`) rendering and round-tripping to disk
unchanged, autolist behaves exactly as before in every other markdown buffer, no `_G.*` globals
remain in the autolist layer, and the five documentation surfaces match the result.

### Research Integration

The report's F2–F4 empirical results are the plan's load-bearing input: they rule out widening
checkmate to `*.md` (which would have let autolist's ~140-line checkbox cycle be deleted) and
therefore fix the two-plugin split as the deliberate end state rather than a compromise. F5's
`todo_states` schema (`marker` + `markdown` + `type` + `order`) is adopted verbatim in Phase 1,
with `type = "incomplete"` for `[.]` and `type = "inactive"` for `[:]` supplying the task's
"excluded from completion counts" requirement at config level. F6 downgrades the
render-markdown question from a bug to a tidiness call (checkmate mutates buffer text rather
than overlaying it, so no literal `[ ]` ever sits in a checkmate buffer for render-markdown's
checkbox module to match). F7 supplies the direct cycling API
(`require("checkmate").cycle()` / `cycle({ backward = true })`) needed to preserve the
`<C-n>`/`<A-n>` muscle memory. F9 option 1 (explicit `Snacks.scratch` `file` path ending in a
name checkmate's stock `files` defaults already match) is adopted, so checkmate's `files` key
never has to be widened or tied to snacks' internal filename hashing. F10's cleanup audit
distinguishes the one dead global (`_G._prevent_cmp_menu`, written in four places and read
nowhere) from the three live ones that must become module-local rather than be deleted.

Two facts this plan adds that the report did not establish, because they change the work:

1. **`lua/neotex/plugins/tools/` is not auto-imported.** `lua/neotex/bootstrap.lua:138-139`
   explicitly disables `{ import = "neotex.plugins.tools" }`; tools specs are enumerated by hand
   in `lua/neotex/plugins/tools/init.lua` via `safe_require(...)` + `add_if_valid(...)`. A new
   `checkmate.lua` that is not registered there is silently never loaded — the file would exist
   and do nothing. Phase 1 carries the registration step explicitly.
2. **`lua/neotex/plugins/tools/autolist/init.lua:3` uses `filetype = { "markdown", "norg" }`,
   which is not a lazy.nvim spec key** (every other spec in the repo uses `ft =`). autolist is
   therefore not filetype-lazy-loaded, which bears directly on F8's `FileType`-autocmd ordering
   question. Phase 4 handles it alongside the buffer-scope guard so the ordering change and the
   ordering-independence land together.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context; no roadmap consultation was
performed and no roadmap phases are included.

## Goals & Non-Goals

**Goals**:
- A floating popup todo checklist on `<leader>tt`, persistent across sessions, hosting
  checkmate's state machine over a single dedicated file.
- Four todo states, including an "on hold" state excluded from completion counts, driven by
  config rather than a plugin fork.
- Existing files using the hand-rolled `[ ]`/`[.]`/`[:]`/`[x]` convention parse and round-trip
  unchanged.
- Deterministic resolution of the insert-mode `<CR>`, `<C-n>`/`<A-n>`, and render-markdown
  overlaps — not a reliance on plugin load order.
- Zero `_G.*` variables remaining in the autolist layer, per `.claude/rules/neovim-lua.md`'s
  no-global-variables rule; `DebugMappings` and the unreachable fallback branch removed.
- `docs/MAPPINGS.md` and the four affected README files match the shipped behavior.

**Non-Goals**:
- Widening checkmate's `files` patterns to `*.md`. Ruled out empirically (report F2–F4); the plan
  leaves an inline comment at the `files` key citing those findings by section name so a future
  edit does not silently re-open the question.
- Deleting or shrinking autolist's regex checkbox cycle (`toggle_checkbox` /
  `toggle_checkbox_reverse` in `list_operations.lua`). It remains the only checkbox mechanism for
  every markdown buffer outside the popup file.
- Removing autolist itself. It uniquely provides ordered-list renumbering (wired into `dd`,
  `v_d`, `>`, `<`), insert-mode `Tab`/`S-Tab`/`C-D` indent, `o`/`O` new-bullet, and
  `-`/`*`/`+`/`1.` marker cycling.
- Any `.claude/**` or `agent-system/**` change. This task's whole edit surface is the Neovim
  configuration tree (`lua/**`, `docs/**`, `lazy-lock.json`).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A future edit widens `files` to `*.md` without re-reading the empirical findings, silently killing plain-bullet continuation and renumbering across `specs/**`, `docs/**`, `.claude/context/**` | H | M | Phase 1 leaves an inline comment at the `files` key naming the report's F2–F4 findings by section name (durable anchor, not a task number); Phase 5 records the same decision in the autolist README |
| The popup file path is not finalized before Phase 4's guard condition is written, so the guard matches nothing and the `<CR>` conflict silently resolves by load order instead | H | M | Phase 4 `Depends on: 3`; Phase 3's own verification asserts the resolved absolute path and that checkmate attaches to a buffer opened at it |
| A new spec file is added but never registered in `tools/init.lua`, so checkmate appears installed and does nothing | H | M | Phase 1's verification asserts the spec is present in `require("neotex.plugins.tools")`' output and that `:Lazy` lists the plugin, not merely that the file exists |
| Removing `_G.IncrementCheckbox`/`_G.DecrementCheckbox` breaks the `set_markdown_keymaps` fallback branch that calls them | M | M | Phase 2 rewrites that branch's call sites in the same phase as the removal; tier is `interface` for exactly this cross-file symbol removal |
| Changing `filetype =` to `ft =` on the autolist spec alters startup load timing in a way that breaks an unrelated markdown behavior | M | L | Phase 4 pairs it with the buffer-scope guard (which removes ordering dependence) and verifies autolist's full markdown keymap set still installs in a non-popup markdown buffer headlessly |
| Deleting the `set_markdown_keymaps` `else` branch removes a safety net added for an unrecorded reason | L | L | The branch's own fallback maps call `AutolistNewBullet`, a user command registered by `commands.setup()` — which itself requires `list_operations.lua`. If the require that selects the branch fails, those commands do not exist either, so the branch cannot work. Decision and grounds recorded in `## Decisions` |
| `verify-touched.sh` over this repo's `lua/**` paths resolves 24 unrelated agent-system suites by basename collision, so a red suite unrelated to the edit blocks a phase | M | M | Baseline measured at the starting commit (see `## Decisions`); every phase's gate criterion is phrased baseline-relative against it |

## Decisions

- **Scope checkmate to one dedicated popup file via `Snacks.scratch`'s explicit `file` key**
  (report F9 option 1), with a filename checkmate's stock `files` defaults already match, so
  `files` needs no widening and no coupling to snacks' internal filename hashing. Grounds: F2–F4.
- **Delete the `else` fallback branch in `_G.set_markdown_keymaps`** rather than keep it as a
  commented safety net. Grounds: the branch is selected only when
  `pcall(require, "neotex.plugins.tools.autolist.util")` fails, and three of its five fallback
  maps invoke `AutolistNewBullet`/`AutolistNewBulletBefore` — user commands registered by
  `commands.setup()`, which itself `require`s `list_operations.lua` through the same chain. A
  failure that selects the branch therefore guarantees the branch's own commands are absent, so
  it degrades to broken maps rather than to reduced function. Replace it with an early return
  plus one `vim.notify(..., vim.log.levels.ERROR)` so the real failure surfaces instead of
  being masked. The report (F10) left this open as a plan-phase judgment call; this is the call.
- **`_G._prevent_cmp_menu` is deleted outright, not converted to a module-local.** Grounds: it
  is assigned in four files and read nowhere — the blink.cmp suppression actually in force is the
  adjacent direct `blink.hide()` / `blink.is_visible()` pcall calls. Converting dead state to
  module-local dead state would preserve the cruft under a different name.
- **`_G._last_tab_was_indent` becomes a `list_operations.lua` module-local**, not deleted:
  `list_operations.lua:37` reads it. Its initialization in `autolist/init.lua:57` is dropped
  because a module-local defaulting to `false` subsumes it.
- **`_G.IncrementCheckbox` / `_G.DecrementCheckbox` are deleted and their one pair of call sites
  rewritten** to call `operations.toggle_checkbox` / `operations.toggle_checkbox_reverse`
  directly. They exist solely to serve the fallback branch being deleted above.
- **Disable `render_markdown`'s checkbox module in checkmate-active buffers**, as tidiness
  rather than a bug fix. Grounds: F6 establishes there is no real double-render — checkmate
  mutates buffer text, and render-markdown's `render_modes = {'n', 'c'}` already excludes insert
  mode, the only window in which a raw marker is visible. The cost is one buffer-local toggle.
- **`verify-touched.sh` is the named narrowing command for every non-final phase**, measured once
  per phase over that phase's whole declared `Files to modify` set. Over this repository's
  `lua/**` and `docs/**` paths the selector returns a MIXED result — the `__FULL_SWEEP__`
  sentinel for the genuinely unmapped config paths, alongside real suite basenames resolved by
  basename collision with agent-system suites (`init.lua` and `README.md` entries). Per
  `plan-format.md`'s `## Verification Tiers`, each phase's justification therefore names the
  real suites and never reproduces the sentinel — every one of the five phases measured as a
  mixed result, so no phase makes a sentinel claim.
- **Measured gate baselines at the starting commit `6b5cc65a0`** (measured at plan time, against
  that commit, so no phase inherits a baseline from dispatch or hand-off prose):
  - `bash .claude/scripts/check-task-references.sh` — **GREEN**: exit 0,
    `0 unexempted task-reference occurrences` outside `specs/`. Phase 5's criterion naming it is
    therefore phrased absolutely rather than baseline-relative.
  - `bash .claude/scripts/verify-touched.sh <the 13 already-existing paths of this plan's
    declared set>` — **NOT GREEN** (exit non-zero). This is why every phase's `verify-touched.sh` criterion is phrased
    as a **subset** assertion rather than an absolute clean pass. See
    `### Recorded verify-touched Baseline` immediately below for the measured failing set. A
    suite in that set is not this task's to fix; a suite failing that is NOT in that set is.
- **The `<leader>T` mnemonic concern needs no `docs/MAPPINGS.md` correction.** The task
  description anticipated that MAPPINGS.md might imply `<leader>T` means templates everywhere;
  it already carries an explicit `**Availability**: Only available in .tex, .latex files` line
  under `### TEMPLATES (<leader>T)`. checkmate's defaults are still disabled via `keys = false`,
  for the mnemonic-consistency reason F7 gives rather than a technical clash.

### Recorded verify-touched Baseline

Measured at the starting commit `6b5cc65a0`, over the 13 paths of this plan's 17-path harvested
`file_scope` that already exist on disk. The four not passed to the measurement
(`lua/neotex/plugins/tools/checkmate.lua`, which this plan creates; `lazy-lock.json`;
`lua/neotex/plugins/text/render-markdown.lua`; `lua/neotex/plugins/tools/README.md`) do not
change the resolved suite set: the first three are unmapped, and the fourth shares the
`README.md` basename of three paths already in the measured set. State this limitation rather
than implying a 17-path measurement was taken.

`verify-touched.sh` ran two passes, because none of this repository's `lua/**` or `docs/**`
config paths resolve to a covering suite — they are classified `OWED (cost-class free)`, which
escalates to a second, broader pass:

| Pass | Suites | Result | Failing |
|------|--------|--------|---------|
| Selected (24, resolved by `init.lua` / `README.md` basename collision with agent-system suites) | 24 | 23 passed, 1 failed | `tests/test-gate-cache-equivalence.sh` — flagged `EXPECTED` by `run-all.sh` itself, 0 NEW |
| OWED fallback set (`--cost-class free`) | 102 | 100 passed, 2 failed | `tests/test-lint-state-writer-boundary.sh` (NEW); `test-state-write-spill-names.sh` (NEW) |

**Baseline failing set** — the three suite basenames a phase's subset criterion admits without
treating them as a regression: `test-gate-cache-equivalence.sh`,
`test-lint-state-writer-boundary.sh`, `test-state-write-spill-names.sh`.

Two qualifications the implementer must carry, because the raw verdict overstates the standing
breakage:

- `test-state-write-spill-names.sh`'s four substantive assertions all PASSED. Its only failure is
  its own concurrency guard: `real repo specs/state.json git status CHANGED during this suite --
  before='' after=' M specs/state.json'`. That is an artifact of concurrent sibling dispatches
  writing `specs/state.json` while the suite ran, not a defect in the suite's subject. It may
  pass cleanly when re-measured on a quiet tree — so its presence in the baseline set is an
  allowance, not a prediction.
- `test-lint-state-writer-boundary.sh` fails one real assertion (`--verbose did not report the
  exempt candidate line`); its other six pass. This is a standing defect in
  `scripts/lint/lint-state-writer-boundary.sh`'s verbose output, wholly unrelated to this task's
  `lua/**` and `docs/**` edit surface.

Neither failure touches any file this plan modifies. If a re-measurement at implementation time
shows a different set, record the new measurement and judge against it — never against this
table carried forward unexamined.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1 |
| 3 | 4 | 2, 3 |
| 4 | 5 | 4 |

Phases within the same wave can execute in parallel. Phases 1 and 2 are genuinely disjoint in
file territory (Phase 1 touches the new spec plus the tools registry; Phase 2 touches the
autolist layer plus `keymaps.lua`).

---

### Phase 1: Add and Register the checkmate.nvim Spec [COMPLETED]

**Goal**: checkmate.nvim is installed, loaded on markdown filetype, configured with the four
todo states, and verifiably present in the plugin list — with its default `<leader>T*` keymaps
disabled and its `files` patterns left at their narrow stock defaults.

**Tasks**:
- [x] Create `lua/neotex/plugins/tools/checkmate.lua` returning a lazy.nvim spec for
  `bngarren/checkmate.nvim`: `ft = "markdown"` (the real lazy key, not `filetype`), `keys = false`
  to suppress the stock `<leader>T*` group, and `opts`/`config` carrying the `todo_states` table.
- [x] Declare `todo_states` exactly as the research phase verified round-trip-safe:
  `unchecked = { marker = "□", order = 1 }`, `checked = { marker = "✔", order = 2 }`,
  `in_progress = { marker = "◐", markdown = ".", type = "incomplete", order = 3 }`,
  `on_hold = { marker = "⏸", markdown = ":", type = "inactive", order = 4 }`.
- [x] Leave `files` unset so checkmate's stock narrow defaults (`todo`, `TODO`, `todo.md`,
  `TODO.md`, `*.todo`, `*.todo.md`) govern, and add an inline comment at that key stating that
  widening to `*.md` is deliberately rejected, citing the research report's F2–F4 findings by
  section name (durable anchor; no task number, per
  `.claude/rules/no-task-references-in-deliverables.md`).
- [x] Follow the file-header and style conventions of `lua/neotex/plugins/tools/todo-comments.lua`
  (banner comment block, 2-space indent, `~100`-char lines) per `.claude/rules/neovim-lua.md`.
- [x] Register the spec in `lua/neotex/plugins/tools/init.lua`: add a
  `local checkmate_module = safe_require("neotex.plugins.tools.checkmate")` line beside the other
  `safe_require` calls and a matching `add_if_valid(checkmate_module)` call. Add `checkmate.lua`
  to that file's header comment inventory.
- [x] Let lazy.nvim install the plugin and write its pinned commit into `lazy-lock.json`; commit
  the resulting lockfile entry rather than reverting it.

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: the phase asserts exactly three edited paths plus one new file, and that
`tools/init.lua` is the sole registration point a new tools spec needs. Confirm at HEAD by
re-reading `lua/neotex/bootstrap.lua`'s `setup_lazy()` for any second enumeration of tools specs
and by checking `git status --short` after the lazy install for any lockfile or state file beyond
`lazy-lock.json`; if a second registration point or an extra written file appears, record it and
extend this phase's declared set rather than committing an undeclared path.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/tools/checkmate.lua lua/neotex/plugins/tools/init.lua lazy-lock.json` covers this set — measured once over the whole set, the selector resolves `test-deploy-orphans.sh`, `test-deploy-verify-overlap.sh`, and `test-mcp-merge-target.sh` and classifies the rest unmapped — and the edit is one new self-contained module plus two additive registry lines, with no externally visible signature changed.

**Files to modify**:
- `lua/neotex/plugins/tools/checkmate.lua` - NEW: the lazy.nvim spec carrying the todo_states table, keys = false, and the files-stays-narrow comment
- `lua/neotex/plugins/tools/init.lua` - add the `safe_require` + `add_if_valid` pair and the header inventory line
- `lazy-lock.json` - coupled generated surface: lazy.nvim writes checkmate.nvim's pinned commit here on install; regenerated by the install step in this same phase, not deferred

**Verification**:
- `nvim --headless -c "lua assert(require('neotex.plugins.tools.checkmate')[1] == 'bngarren/checkmate.nvim')" -c "q"` exits 0.
- `nvim --headless -c "lua local s = require('neotex.plugins.tools'); local hit = false; for _, p in ipairs(s) do if p[1] == 'bngarren/checkmate.nvim' then hit = true end end; assert(hit, 'checkmate not registered in tools list')" -c "q"` exits 0 — this is the check that would have caught a spec file left unregistered.
- `grep -q '"checkmate.nvim"' lazy-lock.json` succeeds.
- A headless round-trip test: write a temp file matching checkmate's `files` defaults containing `- [ ] a`, `- [.] b`, `- [:] c`, `- [x] d`; open it; assert `nvim_buf_get_lines` shows the four glyphs; write; assert the raw bytes on disk are the original four ASCII markers unchanged.
- `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/tools/checkmate.lua lua/neotex/plugins/tools/init.lua lazy-lock.json` introduces no suite failure beyond the baseline recorded in `## Decisions` for the starting commit `6b5cc65a0` (count-shape criterion: failing-suite set is a subset of the recorded baseline set).

---

### Phase 2: Retire the autolist Layer's Globals and Dead Code [COMPLETED]

**Goal**: no `_G.*` variable remains in the autolist layer, the dead `DebugMappings` command and
the unreachable `set_markdown_keymaps` fallback branch are gone, and the blink.cmp suppression
that is actually load-bearing is preserved and distinguished from the deferrals that only existed
to clear the dead flag.

**Tasks**:
- [x] Delete every `_G._prevent_cmp_menu` assignment: `autolist/init.lua:58`, `util/utils.lua:49`
  and `:53`, `util/integration.lua:20` and `:23`, `util/list_operations.lua:123`, `:134`, `:206`.
- [x] Audit the two `vim.defer_fn` wrappers that existed only to clear that flag
  (`util/utils.lua:52-54`, `util/integration.lua:22-24`) and delete them with the flag. Keep the
  separate `vim.defer_fn` at `util/utils.lua:57-64` that re-invokes `blink.hide()` — it has an
  effect independent of the flag. If a headless check against the current blink.cmp shows that
  deferral is also a no-op, delete it too and say so in the commit message; if the check is
  inconclusive, keep it with a one-line comment stating what it guards. Do not delete it on
  suspicion alone. *(kept per plan default: the `blink.hide()` re-invoke was not probed for
  no-op status against the current blink.cmp -- no finding contradicted keeping it, so it was
  kept with its existing comment rather than deleted on suspicion)*
- [x] Convert `_G._last_tab_was_indent` to a file-local `local last_tab_was_indent = false` in
  `util/list_operations.lua`, updating its read at line 37 and its writes at lines 38, 122, 133,
  and 138. Delete the now-redundant initialization at `autolist/init.lua:57`.
- [x] Delete the `_G.IncrementCheckbox` / `_G.DecrementCheckbox` assignments
  (`util/commands.lua:65-66`) and the trailing "backward compatibility" comment above them.
- [x] Delete the `DebugMappings` user command (`util/commands.lua:51-62`).
- [x] Replace the `else` fallback branch in `_G.set_markdown_keymaps`
  (`lua/neotex/config/keymaps.lua:316-321`) with an early return plus one
  `vim.notify(..., vim.log.levels.ERROR)` naming the module that failed to load, per this plan's
  `## Decisions`. This removes the only two call sites of the two globals deleted above.
- [x] Re-grep the whole `lua/` and `after/` tree for `_G._last_tab_was_indent`,
  `_G._prevent_cmp_menu`, `IncrementCheckbox`, `DecrementCheckbox`, and `DebugMappings` and
  confirm the only remaining hits are in the README files Phase 5 updates. *(also removed the
  now-dead `delay` parameter on `utils.close_completion_menu`, left unused by the defer_fn
  deletion above, and its two call sites that passed `1000` -- a direct, same-scope consequence
  of the defer_fn removal, not a separate task)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: the phase asserts that the four globals and two dead-code items occupy
exactly the 20 line locations enumerated in the tasks above, across six files, and that
`keymaps.lua:319-320` holds the only call sites of `IncrementCheckbox`/`DecrementCheckbox`
outside README prose. Confirm at HEAD with the re-grep task above before editing; if the grep
returns a hit outside the enumerated set, extend the task list rather than silently leaving it.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/tools/autolist/util/list_operations.lua lua/neotex/plugins/tools/autolist/util/utils.lua lua/neotex/plugins/tools/autolist/util/integration.lua lua/neotex/plugins/tools/autolist/util/commands.lua lua/neotex/plugins/tools/autolist/init.lua lua/neotex/config/keymaps.lua` covers this set — measured once over the whole six-path set, the selector resolves `test-deploy-orphans.sh`, `test-deploy-verify-overlap.sh`, and `test-mcp-merge-target.sh` and classifies the rest unmapped — and `interface` rather than `local` is the cheapest covering tier because the edit removes two symbols whose call sites live in a different file (`lua/neotex/config/keymaps.lua`) from their definition (`util/commands.lua`).

**Files to modify**:
- `lua/neotex/plugins/tools/autolist/util/list_operations.lua` - `_last_tab_was_indent` becomes a file-local; `_prevent_cmp_menu` assignments removed
- `lua/neotex/plugins/tools/autolist/util/utils.lua` - `_prevent_cmp_menu` assignment and its clearing deferral removed; the independent `blink.hide()` deferral audited and kept or removed with a stated reason
- `lua/neotex/plugins/tools/autolist/util/integration.lua` - `_prevent_cmp_menu` assignment and its clearing deferral removed
- `lua/neotex/plugins/tools/autolist/util/commands.lua` - `DebugMappings` command and the two global function assignments removed
- `lua/neotex/plugins/tools/autolist/init.lua` - the two global initializations removed
- `lua/neotex/config/keymaps.lua` - the `set_markdown_keymaps` `else` branch replaced with an early return plus an error notification

**Verification**:
- `grep -rn "_G\._last_tab_was_indent\|_G\._prevent_cmp_menu\|_G\.IncrementCheckbox\|_G\.DecrementCheckbox\|DebugMappings" lua after` returns no hit under `lua/neotex/plugins/tools/autolist/` or `lua/neotex/config/` (README hits are Phase 5's territory and are expected to remain until then).
- `nvim --headless -c "lua require('neotex.plugins.tools.autolist.util')" -c "lua require('neotex.plugins.tools.autolist.util.commands')" -c "q"` exits 0 with no error output.
- Headless behavioral check in a plain (non-popup) markdown buffer: `Tab` on `- item` still indents and recalculates; `Tab` on a non-list line still inserts a tab; `<C-n>` still cycles the checkbox via `AutolistIncrementCheckbox`; `o` still creates a bullet below. Each must behave as it does at the starting commit.
- `nvim --headless -c "lua assert(vim.fn.exists(':DebugMappings') == 0)" -c "q"` exits 0.
- `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/tools/autolist/util/list_operations.lua lua/neotex/plugins/tools/autolist/util/utils.lua lua/neotex/plugins/tools/autolist/util/integration.lua lua/neotex/plugins/tools/autolist/util/commands.lua lua/neotex/plugins/tools/autolist/init.lua lua/neotex/config/keymaps.lua` introduces no suite failure beyond the recorded starting-commit baseline (subset criterion, as Phase 1).

---

### Phase 3: Enable snacks scratch and Wire the `<leader>tt` Popup [COMPLETED]

**Goal**: `<leader>tt` opens a persistent floating markdown buffer at a fixed path that
checkmate's stock `files` patterns match, so the popup is a live checkmate buffer; and the exact
resolved path is recorded for Phase 4's guard.

**Tasks**:
- [x] Change `scratch = { enabled = false }` to `scratch = { enabled = true }` at
  `lua/neotex/plugins/tools/snacks/init.lua:146`, with any scratch-level defaults the popup needs
  (leave `autowrite` at its default `true` so the popup autosaves on hide).
- [x] Add a `{ "<leader>tt", ..., desc = "todo checklist popup", icon = "..." }` entry to the
  existing `<leader>t` TODO group block in `lua/neotex/plugins/editor/which-key.lua:805-812`,
  calling `Snacks.scratch({ file = <fixed path>, ft = "markdown", name = "Todo" })`.
  *(deviation: altered — empirical testing (headless hide/reopen round-trip) found that
  Snacks' own `autowrite` writes synchronously from inside its `BufHidden` callback, and
  checkmate's `BufWriteCmd` handler is not registered with `nested = true`, so Neovim's
  default non-nested autocmd execution silently skips it when `:write` fires from inside
  another autocmd -- the live Unicode display glyphs get persisted to disk verbatim
  instead of being serialized back to ASCII markdown. The call now passes
  `autowrite = false` and registers its own `BufHidden` autocmd that performs the same
  write deferred one tick via `vim.schedule`, which runs outside the triggering autocmd
  and lets checkmate's handler fire normally. Verified by reproducing the bug in
  isolation (a `:write` nested one level inside any autocmd skips `BufWriteCmd`,
  independent of event type) and confirming the scheduled form fixes it before adopting
  it here.)*
- [x] Settle the fixed path concretely and write it down in the commit message: an absolute path
  under `vim.fn.stdpath("data")` (or `stdpath("state")`) ending in a name checkmate's stock
  `files` defaults match — `todo.md` is the direct fit. Do not leave it as a placeholder; Phase 4's
  guard condition is written against this literal value. *(settled: `vim.fn.stdpath("data") ..
  "/neotex-todo/todo.md"`)*
- [x] Confirm `<leader>tt` is still vacant at HEAD before binding it (the only repo-wide hit is a
  historical example in `docs/MIGRATION_GUIDE.md`, not a live mapping).
- [x] Verify the popup's parent directory is created if absent, so a first invocation on a fresh
  machine does not fail.

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: the phase asserts that enabling snacks scratch and adding one which-key
entry are the only two edits needed, and that `lua/neotex/plugins/tools/checkmate.lua` needs no
change because the chosen filename already matches checkmate's stock `files` defaults. Confirm by
opening the popup and asserting checkmate has attached (below); if it has not, the contingency is
an explicit `files` entry in the checkmate spec — declared in this phase's `Files to modify` for
exactly that case.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/tools/snacks/init.lua lua/neotex/plugins/editor/which-key.lua lua/neotex/plugins/tools/checkmate.lua` covers this set — measured once over the whole set, the selector resolves `test-deploy-orphans.sh`, `test-deploy-verify-overlap.sh`, and `test-mcp-merge-target.sh` and classifies the rest unmapped — and both edits are config-value changes inside their own modules with no symbol signature touched.

**Files to modify**:
- `lua/neotex/plugins/tools/snacks/init.lua` - `scratch` enabled, replacing the current `enabled = false`
- `lua/neotex/plugins/editor/which-key.lua` - the `<leader>tt` entry added to the existing `<leader>t` TODO group
- `lua/neotex/plugins/tools/checkmate.lua` - CONTINGENCY, taken only if the chosen popup filename turns out not to match checkmate's stock `files` defaults: add an explicit `files` entry naming that path

**Verification**:
- Headless: call the `<leader>tt` right-hand side directly, then assert the resulting buffer's name equals the chosen fixed path and `vim.bo.filetype == "markdown"`.
- In that same buffer, assert checkmate has attached — insert `- [ ] x`, assert the buffer line renders with the `□` glyph rather than the raw `[ ]`.
- Hide and reopen the popup in a second headless session; assert the previously typed content is present (persistence through `autowrite`).
- `nvim --headless -c "lua assert(vim.fn.maparg('<leader>tt', 'n') ~= '')" -c "q"` exits 0, or the which-key-registered equivalent lookup.
- `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/tools/snacks/init.lua lua/neotex/plugins/editor/which-key.lua lua/neotex/plugins/tools/checkmate.lua` introduces no suite failure beyond the recorded starting-commit baseline (subset criterion, as Phase 1).

---

### Phase 4: Resolve the Three Overlaps Deterministically [COMPLETED]

**Goal**: the insert-mode `<CR>`, the `<C-n>`/`<A-n>` cycling pair, and render-markdown's
checkbox module each behave by explicit declaration inside the popup buffer and unchanged outside
it — with no dependence on which `FileType` autocmd happens to register last.

**Tasks**:
- [x] Add a guard at the top of `_G.set_markdown_keymaps`
  (`lua/neotex/config/keymaps.lua:260`) that returns early when the current buffer's name equals
  the popup path settled in Phase 3, so autolist never installs its
  `<CR>`/`<Tab>`/`<S-Tab>`/`<C-D>`/`<C-n>`/`<A-n>`/`o`/`O`/`>`/`<`/`dd`/`v_d` buffer-local maps
  there. Resolve both sides with `vim.fn.fnamemodify(..., ":p")` so a symlinked or
  relative-opened path still matches.
- [x] Source the popup path from one place rather than duplicating the literal in two files:
  expose it from the checkmate spec module (or a small shared module) and have both the which-key
  entry and the guard read it. *(exposed as `M.popup_path` on the table `checkmate.lua` already
  returns as its lazy spec)*
- [x] Rebind `<C-n>` and `<A-n>` buffer-locally inside checkmate buffers to
  `require("checkmate").cycle()` and `require("checkmate").cycle({ backward = true })`, in the
  checkmate spec's own config, preserving the existing muscle memory. *(deviation: altered —
  switched the spec from `opts` alone to a `config` function that calls
  `require("checkmate").setup(opts)` itself, since the rebind needs code to run after setup.
  Empirically, lazy's own `ft = "markdown"` trigger only invokes `config` in reaction to the
  very FileType event that caused the plugin to load, so a FileType autocmd registered inside
  `config` never re-fires for that triggering buffer -- `config` also applies the same setup
  directly to any buffer that is already `markdown` at the time it runs, not only to future
  ones. Also hit and fixed a real Lua scoping bug while wiring this: a closure defined inside a
  single `local M = { ..., config = function() ... M.popup_path ... end }` statement captures
  the enclosing (global, nil) `M`, not the table being built, because the local isn't in scope
  until that statement completes -- fixed by forward-declaring `local M` on its own line before
  assigning the table to it.)*
- [x] Disable `render_markdown`'s `checkbox` module for the popup buffer — a buffer-local
  `render-markdown` toggle or a `file_types`/buffer-level exclusion, whichever the installed
  version supports. This is the tidiness call recorded in `## Decisions`, not a bug fix.
  *(the installed version's only buffer-level knob is whole-buffer `buf_disable`/`buf_enable`,
  not a checkbox-only toggle, so the popup buffer has render-markdown's rendering off entirely
  rather than just its checkbox module -- acceptable for a single-file todo list with no
  headings/code blocks, and `render_markdown.lua` itself needed no edit. Deferred one event-loop
  tick via `vim.schedule` since render-markdown's own attach may not have run yet when this
  fires, and its toggle is a no-op on an unattached buffer.)*
- [x] Change `filetype = { "markdown", "norg" }` to `ft = { "markdown", "norg" }` at
  `lua/neotex/plugins/tools/autolist/init.lua:3`, so the spec uses the real lazy.nvim key and
  autolist actually lazy-loads on filetype. The guard above has already removed the ordering
  dependence this would otherwise perturb; land the two together in one commit. *(verified by a
  controlled before/after comparison on the working tree -- temporarily reverting to
  `filetype =` and re-running the same headless regression probe -- that a pre-existing
  `dd`-triggered ordered-list renumbering quirk reproduces identically either way, so it is not
  a regression introduced by this key correction)*
- [x] Confirm empirically, after the guard, that the popup buffer's insert-mode `<CR>` resolves to
  checkmate's `list_continuation` handler and a non-popup markdown buffer's resolves to
  autolist's `enter_handler`.

**Timing**: 1.5 hours

**Depends on**: 2, 3

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: the phase asserts five files (four certain, one contingent) and that
`_G.set_markdown_keymaps` is the only place autolist installs buffer-local markdown maps. Confirm at HEAD by grepping `lua/` and
`after/ftplugin/` for `vim.keymap.set` calls bound to `<CR>`, `<Tab>`, or `<C-n>` with
`buffer = true`/`buffer = 0` under a markdown-conditioned path; if a second installer exists, the
guard must cover it too and this phase's declared set extends accordingly.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh lua/neotex/config/keymaps.lua lua/neotex/plugins/tools/checkmate.lua lua/neotex/plugins/text/render-markdown.lua lua/neotex/plugins/tools/autolist/init.lua lua/neotex/plugins/editor/which-key.lua` covers this set — measured once over the whole five-path declared set, the selector resolves `test-deploy-orphans.sh`, `test-deploy-verify-overlap.sh`, and `test-mcp-merge-target.sh` and classifies the rest unmapped — and `interface` is the cheapest covering tier because the guard changes `_G.set_markdown_keymaps`'s behavior for a caller in a different file (`autolist/init.lua`'s `FileType` autocmd) through an unchanged signature.

**Files to modify**:
- `lua/neotex/config/keymaps.lua` - the popup-path early-return guard at the top of `_G.set_markdown_keymaps`
- `lua/neotex/plugins/tools/checkmate.lua` - the `<C-n>`/`<A-n>` buffer-local rebinds, the exported popup path, and the render-markdown buffer-local toggle hook
- `lua/neotex/plugins/text/render-markdown.lua` - the checkbox-module exclusion for the popup buffer, if the installed version requires a change here rather than a buffer-local toggle
- `lua/neotex/plugins/tools/autolist/init.lua` - `filetype =` corrected to the real lazy.nvim `ft =` key
- `lua/neotex/plugins/editor/which-key.lua` - CONTINGENCY, taken only if sourcing the popup path from one place requires changing how the `<leader>tt` entry obtains it. *(taken: the rhs now reads `require("neotex.plugins.tools.checkmate").popup_path` instead of its own literal)*

**Verification**:
- Headless, in the popup buffer: `vim.fn.maparg("<CR>", "i")` / `maparg("<Tab>", "i")` show no autolist handler, and `<CR>` at the end of `- [ ] a` produces a second checkbox line (checkmate's continuation), not an autolist bullet.
- Headless, in a plain `/tmp/<name>.md` markdown buffer: `<CR>` at the end of `- plain item` still produces `- ` (autolist's continuation), `1.`-list renumbering on `dd` still fires, and `<C-n>` still runs `AutolistIncrementCheckbox`. This is the regression that widening checkmate would have caused and that the narrow scope exists to prevent.
- Headless, in the popup buffer: `<C-n>` advances `[ ]` to the next state in `order` and `<A-n>` reverses it, both via `require("checkmate").cycle`.
- Headless: assert `require("lazy.core.config").plugins["autolist.nvim"]` carries a non-empty `ft` after the key correction, and that autolist's markdown maps still install in a plain markdown buffer.
- `bash .claude/scripts/verify-touched.sh lua/neotex/config/keymaps.lua lua/neotex/plugins/tools/checkmate.lua lua/neotex/plugins/text/render-markdown.lua lua/neotex/plugins/tools/autolist/init.lua lua/neotex/plugins/editor/which-key.lua` introduces no suite failure beyond the recorded starting-commit baseline (subset criterion, as Phase 1).

---

### Phase 5: Synchronize the Five Documentation Surfaces [COMPLETED]

**Goal**: `docs/MAPPINGS.md` and the four affected README files describe the shipped behavior —
the popup keymap, the checkmate buffer-local group, the narrow-scope decision and its grounds,
and the removal of the globals and `DebugMappings`.

**Tasks**:
- [x] `docs/MAPPINGS.md`: add `<leader>tt` to the `### TODO (<leader>t)` table (line 382); add a
  checkmate buffer-local subsection under `## Buffer-Specific Mappings` covering `<C-n>`/`<A-n>`
  cycling and the four states; correct the `### Markdown Buffers` table (line 470) to state that
  its mappings apply to markdown buffers *other than* the todo popup, and fix the mojibake in its
  `<C-n>` row (`[ ] � [x]`). *(verified: `<leader>tt` row present, "Todo Checklist Popup
  (checkmate.nvim)" subsection added, Markdown Buffers intro scoped, mojibake replaced with `->`)*
- [x] `lua/neotex/plugins/tools/autolist/README.md`: delete the `### Global State Variables`
  block (lines 195-199) and replace it with a statement that the module keeps this state
  file-local; remove the two `_G.IncrementCheckbox`/`_G.DecrementCheckbox` lines (101-102) and the
  `:DebugMappings` references (96, 220); add a short section recording the division of labor with
  checkmate and why checkmate is deliberately scoped narrowly, citing the research report's
  F2–F4 findings by section name rather than by task number. *(verified: block replaced by
  "Tab-Usage State" and "Division of Labor with checkmate.nvim" sections; both global-function
  lines and both `:DebugMappings` references removed; F2-F4 cited by section name only)*
- [x] `lua/neotex/plugins/tools/autolist/util/README.md`: update the `### commands.lua` and
  `### utils.lua` descriptions to match the post-cleanup content. *(verified: both sections
  rewritten to list the actual current commands/functions)*
- [x] `lua/neotex/plugins/tools/snacks/README.md`: change line 190's `- **scratch**: Scratch
  buffers (not used)` to reflect that scratch is enabled and hosts the todo popup. *(verified:
  "not used" line removed; new "Todo Checklist Popup" subsection added under Scratch Buffers)*
- [x] `lua/neotex/plugins/tools/README.md`: this file is the registration description for every
  spec the tools registry holds, and it mirrors that registry in four separate places — the
  directory tree (line ~20), the plugin table (lines ~58-60), the `### List & Document
  Management` category block (lines ~91-96), and the illustrative `return { ... }` module list
  (lines ~160-175). Add `checkmate.lua` to each of the four, and state the division of labor with
  autolist in the category block. Reach an explicit conclusion on each of the four rather than
  updating one and assuming the rest follow. *(verified: `checkmate.lua` added to the directory
  tree, the plugin table, the category block (with division-of-labor sentence), and the module
  list — all four confirmed by direct grep)*
- [x] Review the registration description of each of the other READMEs touched — the
  `tools/README.md` row that points at `autolist/` and `snacks/` (lines ~63-64) — against the
  rewritten content, and record a stated conclusion (changed, or unchanged and why) rather than
  assuming either is stable. *(conclusion: unchanged. The `autolist/` row ("Smart list handling
  for markdown and note-taking") and the `snacks/` row ("Collection of UI enhancements and
  utilities") remain accurate one-line summaries after the rewrites — neither README's rewritten
  content (global-state removal, checkmate division-of-labor note, scratch-buffer enablement)
  changes what either subdirectory IS at the one-sentence level these rows operate at, so no
  edit was made to either row.)*
- [x] Re-read every changed hunk to confirm it lies inside prose/markdown and introduces no task
  number (`.claude/rules/no-task-references-in-deliverables.md`) and no record-versioning language
  (`.claude/rules/no-record-versioning-in-deliverables.md`) — these are deliverable files outside
  `specs/**`, so both rules bind. *(verified: `git diff` over all five files grepped for
  task-number and record-versioning patterns — zero hits)*

**Timing**: 1 hour

**Depends on**: 4

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: the phase asserts five documentation files and the specific line anchors
above (`docs/MAPPINGS.md:382`, `:470`; `autolist/README.md:96`, `:101-102`, `:195-199`, `:220`;
`snacks/README.md:190`; `tools/README.md` ~20, ~58-60, ~91-96, ~160-175). Confirm each anchor by
re-grepping at HEAD before editing — the earlier phases do not touch these files, but line
numbers shift if any other writer has.

**Files to modify**:
- `docs/MAPPINGS.md` - `<leader>tt` added to the TODO table; a checkmate buffer-local subsection added; the Markdown Buffers table scoped and its mojibake fixed
- `lua/neotex/plugins/tools/autolist/README.md` - global-state block replaced, dead-command and global-function references removed, the narrow-scope division of labor recorded
- `lua/neotex/plugins/tools/autolist/util/README.md` - per-file descriptions updated to the post-cleanup content
- `lua/neotex/plugins/tools/snacks/README.md` - the scratch entry updated from "not used" to the todo popup's host
- `lua/neotex/plugins/tools/README.md` - the registration description for the tools registry: `checkmate.lua` added to its directory tree, plugin table, category block, and module list, and the autolist/snacks row descriptions reviewed against the rewritten content

**Verification**:
- `grep -rn "DebugMappings\|_G\._prevent_cmp_menu\|_G\._last_tab_was_indent\|_G\.IncrementCheckbox\|_G\.DecrementCheckbox" lua after docs` returns zero hits repository-wide — the final check that code and documentation agree.
- `grep -n "leader>tt" docs/MAPPINGS.md` finds the new entry; `grep -n "not used" lua/neotex/plugins/tools/snacks/README.md` no longer matches the scratch line.
- `bash .claude/scripts/check-task-references.sh` exits 0 with `0 unexempted task-reference occurrences`. This criterion is phrased absolutely rather than baseline-relative because the gate was measured GREEN at the starting commit `6b5cc65a0` (exit 0, 0 occurrences outside `specs/`) — see `## Decisions`. Judge by the command's exit status, not by diffing its stdout.
- Scoped touched-path check for this dispatch's own in-dispatch obligation: `bash .claude/scripts/verify-touched.sh docs/MAPPINGS.md lua/neotex/plugins/tools/autolist/README.md lua/neotex/plugins/tools/autolist/util/README.md lua/neotex/plugins/tools/snacks/README.md lua/neotex/plugins/tools/README.md` introduces no suite failure beyond the recorded starting-commit baseline (subset criterion).
- The complete gate set this `full` tier owes is **deferred to the orchestration close** under `/orchestrate` (the once-per-invocation batch gate stage), not run independently as this phase's own criterion. A standalone, non-orchestrated run of this plan instead runs `bash .claude/scripts/verify-deploy.sh` directly here.

---

## Testing & Validation

- [ ] `nvim --headless -c "q"` starts clean with no error or warning from any touched spec file.
- [ ] A headless four-marker round-trip over the popup file: `[ ]`, `[.]`, `[:]`, `[x]` render as
  their glyphs in-buffer and are written back to disk as the original ASCII markers, byte for
  byte.
- [ ] `[:]` is excluded from checkmate's completion count and `[.]` is counted as incomplete —
  the config-level assertion of the task's "on hold" requirement, checked through checkmate's
  `todo_count` indicator rather than inferred from the `type` string.
- [ ] A plain markdown buffer outside the popup retains all of: `<CR>` plain-bullet continuation,
  `<CR>` ordered-list continuation, empty-bullet deletion on `<CR>`, `dd`/`v_d`/`>`/`<`
  renumbering, insert-mode `Tab`/`S-Tab`/`C-D` indent, `o`/`O` new-bullet, and `<C-n>`/`<A-n>`
  checkbox cycling. Any regression here means the narrow-scope decision was not actually honored.
- [ ] `<leader>tt` opens the popup; `<leader>ts`, `<leader>tn`, `<leader>tp`, `<leader>tl`,
  `<leader>tq` still reach their todo-comments targets; no `<leader>T*` checkmate default is
  registered.
- [ ] Repository-wide grep for the four retired globals and `DebugMappings` returns nothing.
- [ ] A fresh-machine simulation: remove the popup file and its parent directory, then invoke
  `<leader>tt` and confirm the popup opens rather than erroring.

## Artifacts & Outputs

- `lua/neotex/plugins/tools/checkmate.lua` — new lazy.nvim spec with `todo_states`, `keys = false`,
  and the narrow-`files` rationale comment.
- Edits to `lua/neotex/plugins/tools/init.lua`, `lua/neotex/plugins/tools/snacks/init.lua`,
  `lua/neotex/plugins/editor/which-key.lua`, `lua/neotex/config/keymaps.lua`,
  `lua/neotex/plugins/text/render-markdown.lua`, `lua/neotex/plugins/tools/autolist/init.lua`,
  and the four files under `lua/neotex/plugins/tools/autolist/util/`.
- `lazy-lock.json` — checkmate.nvim's pinned commit.
- Documentation updates to `docs/MAPPINGS.md`,
  `lua/neotex/plugins/tools/autolist/README.md`,
  `lua/neotex/plugins/tools/autolist/util/README.md`,
  `lua/neotex/plugins/tools/snacks/README.md`, and
  `lua/neotex/plugins/tools/README.md`.
- `specs/804_add_popup_todo_checklist_checkmate/summaries/01_popup-todo-checklist-checkmate-summary.md`
  at implementation close.

## Rollback/Contingency

Each phase commits independently per sub-step, so the cheapest contingency is a forward fix or a
revert of the single offending phase commit. The two riskiest reversals, in order of likelihood:

- **Phase 4's guard or the `ft` key correction breaks markdown editing outside the popup.** Revert
  that phase's commit; Phases 1-3 remain coherent without it (the `<CR>` conflict reverts to
  load-order resolution inside the popup file only, which is the pre-change behavior, not a new
  regression).
- **Phase 2's global retirement breaks the `Tab` indent path.** The one live global is
  `_last_tab_was_indent`; revert `util/list_operations.lua` alone and re-derive the file-local
  conversion, rather than reverting the whole phase.

If a rollback must discard uncommitted work rather than revert a commit, follow
`.claude/context/contracts/recovery.md`'s rollback rung for the exact snapshot-then-rollback
invocation shape, including its out-of-scope override flag — never a bare precautionary
checkpoint. For an ordinary defensive checkpoint before the riskiest edit (Phase 4's guard), use
`bash .claude/scripts/git-snapshot.sh 804 --no-revert`, which is durable without reverting the
working tree.
