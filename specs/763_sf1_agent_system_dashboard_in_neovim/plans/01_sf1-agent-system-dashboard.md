# Implementation Plan: Task #763

- **Task**: 763 - SF-1 agent system dashboard in Neovim on `<leader>ad`
- **Status**: [IMPLEMENTING]
- **Effort**: 6.5 hours
- **Dependencies**: None blocking (task 762 repo-registry read path and task 758 SF-1 variant picker both landed)
- **Research Inputs**: specs/763_sf1_agent_system_dashboard_in_neovim/reports/01_sf1-agent-system-dashboard.md
- **Artifacts**: plans/01_sf1-agent-system-dashboard.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: neovim
- **Lean Intent**: false
- **Starting Commit**: f3ba57394

## Overview

A new `lua/neotex/plugins/ai/sapience/dashboard.lua` renders the agent system's per-repository
goal/milestone/task model as a read-only float on `<leader>ad`, replacing the Discord sessions
binding, which is commented out and kept. The module is built in three layers — a normalization
`collect`, a pure `build_lines`, and a separate `open` window layer — with its two data sources
(`list_repos`, `read_state`) injected from `sapience-plugin.lua` so the `sapience/` directory
keeps its zero-`neotex.*` liftability and so every required spec scenario is a pure in-memory
test. The key swap lands in one atomic phase, after the module is complete and specced, so
`<leader>ad` is never dead.

### Research Integration

The research report settled the dispatch's open source question and reshaped the work:

- **No prepared SF-1 export exists**, so reading each repository's `specs/state.json` directly is
  forced rather than chosen (`sf1-v2/kernel/src/commands/paths.ts:47` resolves state per
  `repoRoot`; `~/.sapience/sf1_state.json` is 42 bytes holding `{project, at}`). The direct read
  costs 33-46 ms for all 20 repositories and 4.98 MB — no cache, no async, no derived
  intermediate.
- **Cross-repository schema variance is the largest risk, not the renderer.** `primary_goals` is
  absent in 15 of 20 repositories, flat prose strings in 4, and the structured shape in exactly 1
  (this one). `active_projects[].title` is *usually absent* outside this repository (36 of 36 in
  `sapience-app`), so `project_name` is the majority-path label fallback. The status vocabulary is
  12 values wide cross-repo; `dependencies` is absent on some entries, distinct from empty.
  Normalization, not rendering, absorbs all of this — hence a dedicated hardening phase whose
  scenarios come from measured shapes in other repositories rather than invention.
- **`specs/ROADMAP.md` was considered and rejected** on three measured grounds (prose not data;
  stale in every repository measured; hand-written rather than generator output in `cslib`).
- **The archive is deferred, not read at open.** The sibling `specs/archive/state.json` is the
  only resolver for dangling milestone `task_ids`, and it is the whole cost (22.9 MB, +184 ms), so
  the opening render stays at ~33 ms and an unresolved member renders as its bare id.
- **`vim.json.decode` maps JSON `null` to `vim.NIL` userdata**, so `if x then` is true for a JSON
  null. Decode with `{ luanil = { object = true } }` and guard with `type(x) == "table"`; do not
  add `luanil.array`.
- **Derived goal maturity is deliberately not computed.** `milestone-maturity-lib.sh` is that
  rule's one home; the dashboard renders a `maturity` field when it finds one and omits the line
  when it does not.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch's delegation context, and `roadmap_flag` is not
set, so no roadmap consultation was performed and no roadmap phases are included.

## Premise Re-Validation

The dispatch flagged one line for Carried-Figure re-validation and the description carries
several file/line citations. Each was re-checked against live code in this dispatch, and the
result is stated even where it only confirms the description unchanged:

| Claim | Verdict |
|---|---|
| `<leader>ad` bound to `<cmd>DiscordSessions<CR>` at `which-key.lua:299` | **Confirmed**, line 299 exactly, `desc = "discord sessions"`. The icon renders as the nerd-font glyph `󰙯` (the dispatch's `icon = ""` is the same glyph in a font-less rendering) |
| Second live binding at `opencode.lua:100` inside the lazy.nvim `keys` table | **Confirmed**, line 100 exactly |
| Command registered at `opencode.lua:94` via `nvim_create_user_command("DiscordSessions")` | **Confirmed**, dispatching to `discord-session-picker.lua` |
| `<leader>ar` / `OpenCodeLinkDiscord` adjacent and out of scope | **Confirmed** live at `which-key.lua:303` and `opencode.lua:99`; untouched by this plan |
| Third reference at `worktree.lua:1323` already commented | **Confirmed**, needs nothing |
| Repository-wide grep returns exactly these three sites | **Confirmed**: `grep -rn "DiscordSessions\|<leader>ad" --include=*.lua lua/` returns the two live sites, the two `opencode.lua` registration lines, and the commented `worktree.lua:1323` |
| Established commented-sibling style surrounds line 299 | **Confirmed**: lines 297, 298, 304, 305 are already-commented single-line entries at the same indentation with a `-- ` prefix |
| `sapience/` contains init.lua, init_spec.lua, README.md, terminal.lua, sf1_proxy.py, sf1_proxy_test.py | **Confirmed** (plus a `__pycache__/` directory, which is incidental and untouched) |
| The dashboard "must not mutate state.json, must not create or transition a task, must not dispatch anything" (the flagged line) | **Carried forward unchanged, and adopted as a verifiable criterion rather than a stated intent.** Phase 2 makes it mechanical: a spec asserting the module's source contains no write call, plus a headless mtime comparison across every `specs/state.json` the registry returns, before and after an open |
| Extraction Constraint forbids a `neotex.*` require inside `sapience/` | **Confirmed** in `README.md`'s `## Extraction Constraint` section and restated in `init.lua`'s header |

Two further live-state facts were established in this dispatch and are not in the description:

- **`docs/MAPPINGS.md` is hand-maintained, not generated** (no `generated by` header; no generator
  references it). No coupled-generated-surface regeneration is therefore owed anywhere in this
  plan.
- **`lua/neotex/config/keymaps_spec.lua` tests only `classify_terminal`**, not the header comment
  block, so the `keymaps.lua` header addition is documentation-only and breaks no spec.

### Gate baseline at the starting commit

- **Measured green**: the sibling plenary suite `lua/neotex/plugins/ai/sapience/init_spec.lua` at
  `f3ba57394` reports 14 success / 0 failed / 0 errors. Phase criteria naming the plenary gate are
  therefore phrased absolutely.
- **Measured indeterminate**: `verify-touched.sh` over this plan's intended touched-path set was
  launched at `f3ba57394` and did not return a verdict within this dispatch's budget (>5 min,
  output fully buffered). It was stopped deliberately rather than left running a full bash battery
  on a tree shared with sibling task 760's concurrent dispatch. Consequence: Phase 5's criterion
  naming that gate is phrased **baseline-relative per check** — no check that passes at
  `f3ba57394` may fail afterwards — never as an absolute clean pass. Recorded in `issues.jsonl`.
  Note that this repository declares no `verification_scope` and holds no `lua/**` suite mapping,
  so `lua/**` paths are expected to classify as unmapped rather than resolve to a suite.

## Goals & Non-Goals

**Goals**:

- A read-only dashboard module rendering, per repository and separated by repository, each
  repository's goals, its milestones, and the tasks under each with their status and dependency
  edges.
- Tolerance of every measured cross-repository schema shape, including a `primary_goals` that is
  absent, a flat prose array, a structured object array, or JSON `null`.
- `<leader>ad` opening that dashboard, with both live Discord registrations commented and kept,
  and the Discord command and picker file intact and restorable by uncommenting.
- Headless specs covering the three required scenarios plus the measured divergences, and a
  mechanical no-write assertion.
- `sapience/` liftability preserved: no new `neotex.*` require inside the directory.
- The directory README, the keymap table, the which-key description and the reference surfaces
  brought up to date.

**Non-Goals**:

- Computing derived goal maturity. `milestone-maturity-lib.sh` is that rule's one home; a
  `maturity` field is rendered when found and its line omitted when absent.
- Reading `specs/ROADMAP.md` as a data source.
- Any write, task creation, task transition, or dispatch.
- Touching `<leader>ar` / `OpenCodeLinkDiscord`, `discord-session-picker.lua`,
  `discord-link.lua`, or `worktree.lua:1323`.
- Eagerly reading `specs/archive/state.json` at open.
- Depending mechanically on the separate structured-goals-with-maturity work.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `<leader>ad` dead between the comment-out and the new binding | H | L | Phase 4 is a single `atomic-batch` phase carrying all three wiring edits; the module is complete and specced in Phases 1-3 first. The plan never splits the swap |
| A renderer written against this repository silently breaks on the other 19 | H | H | This repository is the single structured-goal outlier with near-complete `title` coverage — the least representative sample available. Phase 2's scenarios are drawn from measured shapes elsewhere, not invented |
| `vim.NIL` treated as a present value, erroring on `#` or `ipairs` | M | M | Decode with `{ luanil = { object = true } }`; guard with `type(x) == "table"`, never `if x then` or `x ~= nil`. Phase 2 covers it with an explicit spec |
| A `neotex.*` require creeps into `dashboard.lua`, breaking liftability | M | M | Both data sources are injected; Phase 2 adds a spec asserting the module source contains no `neotex.` require, so the constraint is mechanical rather than a comment |
| The dashboard performs a write nobody notices | H | L | Phase 2 verifies it mechanically two ways: source-level absence of write calls, and an mtime comparison across every registry-returned `specs/state.json` around an open |
| The archive read makes the keypress feel slow | M | L | Deferred to on-expand. If ever made eager the measured cost is +184 ms for all 20 repositories |
| Over-1800-line render makes the opening view unusable | M | H | Dependency edges render inline as a suffix on the task's own line (collapsing 1045 edges onto 390 lines); repository sections default-collapse, expanding only the current working directory's repository — an opening view of roughly 20 lines |
| A future reader mistakes `dashboard.lua` for liftable with no work | L | M | Phase 5's amended `## Extraction Constraint` says explicitly that `dashboard.lua` is dependency-free *because* its two data sources are injected, naming `sapience-plugin.lua` as the injector |
| Confusion with the unrelated `lua/neotex/plugins/tools/snacks/dashboard.lua` | L | M | Different namespace; the module header names the distinction so a future grep for "dashboard.lua" is not misleading |
| A sibling task's concurrent edit is mistaken for a regression | L | M | Declared concurrency with task 760, whose `file_scope` is entirely `agent-system/extensions/core/**` — disjoint from this plan's `lua/**` and `docs/**`. Re-read before editing; stage only this task's own hunks; never `git-snapshot.sh` in reverting mode |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |

Every phase after the first edits `dashboard.lua` or depends on its completed public surface, so
the chain is deliberately serial — no two phases may run in parallel. Phases within the same wave
could execute in parallel, but here each wave holds exactly one phase.

---

### Phase 1: Data layer and pure renderer in `dashboard.lua` [COMPLETED]

**Goal**: A new module exposing `M.collect(opts)` and `M.build_lines(model)` that turns injected
data sources into a normalized per-repository model and then into a string array, with the three
required spec scenarios passing. No binding, command, or window work.

**Tasks**:

- [x] Create `lua/neotex/plugins/ai/sapience/dashboard.lua` with a header stating: the module is a
      reader that performs no write; its two data sources are injected so the directory keeps its
      zero-`neotex.*` liftability; and it is unrelated to the snacks startup dashboard at
      `lua/neotex/plugins/tools/snacks/dashboard.lua`.
- [x] Implement the injected-dependency contract with local defaults: `opts.list_repos()`
      returning `{ { project_dir = <abs path> }, ... }`, and `opts.read_state(project_dir)`
      returning a decoded table or `nil`. The in-module default `read_state` reads
      `<project_dir>/specs/state.json` and decodes with `vim.json.decode(raw, { luanil = { object = true } })`
      inside `pcall`, returning `nil` on unreadable or undecodable input. Do **not** pass
      `luanil.array`.
- [x] Implement `M.collect(opts)`: walk `list_repos()`, call `read_state()` per repository, and
      build a normalized model — a repository entry per returned `project_dir`, each carrying its
      goals, milestones, and tasks. A repository whose `read_state` returns `nil` becomes an entry
      flagged unreadable, not a dropped or erroring one.
- [x] Absorb every measured schema divergence in normalization, not in rendering: `type(x) == "table"`
      guards on all four containers (`primary_goals`, `roadmap_milestones`, `active_projects`,
      `dependencies`); `title or project_name` as the task label with `project_number` available;
      goals admitted as either prose strings or structured objects
      (`id`/`title`/`aim`/`gate`/`milestone_ids`); milestone ids treated as arbitrary strings with
      no `M<digits>` assumption and no numeric sort; unknown status values passed through
      verbatim; absent `dependencies` and empty `dependencies` both normalizing to "no edges".
- [x] Nest milestones under goals only where `milestone_ids` links them (the structured shape);
      in the prose-goal and no-goal cases render goals as a flat list and milestones as a sibling
      list.
- [x] Implement `M.build_lines(model)` as a pure function returning a string array: a header per
      repository, then goals, then milestones, then tasks with status; each task's dependency
      edges as an inline suffix on its own line, never as separate lines. Render a goal's
      `maturity` when present and omit the line when absent. No `vim.api` call, no window, no
      filesystem access.
- [x] Create `lua/neotex/plugins/ai/sapience/dashboard_spec.lua` covering the three required
      scenarios against injected data: a registry returning several repositories; one repository
      absent (`read_state` returns `nil` for one `project_dir`); and a repository holding no
      goals. Follow `init_spec.lua`'s established pattern (a `fresh_*` loader clearing
      `package.loaded`, `describe`/`it`, `assert.*`) and carry the same run-command header comment.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: Every edit is confined to two new files in `sapience/` that nothing else
requires yet, so `nvim --headless -c "lua require('plenary.test_harness').test_file('lua/neotex/plugins/ai/sapience/dashboard_spec.lua')"` covers the whole phase's blast radius.

**Files to modify**:
- `lua/neotex/plugins/ai/sapience/dashboard.lua` - new; injected-dependency contract plus the collect and build_lines layers
- `lua/neotex/plugins/ai/sapience/dashboard_spec.lua` - new; the three required scenarios

**Verification**:
- The plenary run of `dashboard_spec.lua` reports 0 failed and 0 errors, with at least the three
  required scenarios present as named tests.
- `grep -n "neotex\." lua/neotex/plugins/ai/sapience/dashboard.lua` returns no `require` line
  (comment-only mentions are fine).
- `grep -n "luanil" lua/neotex/plugins/ai/sapience/dashboard.lua` shows `object = true` and no
  `array` key.

---

### Phase 2: Divergence hardening and the mechanical no-write proof [COMPLETED]

**Goal**: Extend `dashboard_spec.lua` to the measured cross-repository divergences and to the
no-write property, fixing whatever normalization defects those specs expose.

**Tasks**:

- [x] Add a spec for a repository whose `primary_goals` is a flat array of prose strings (the
      majority of the goal-bearing population, 4 of 5 repositories): goals render, no milestone
      nesting is attempted, nothing errors.
- [x] Add a spec for a task with no `title`, asserting the label falls back to `project_name` —
      the majority path cross-repo, not an edge case.
- [x] Add a spec for a milestone batch `task_id` absent from `active_projects`, asserting it
      renders as its bare id rather than erroring or being dropped (archive resolution is Phase 3,
      on demand).
- [x] Add a spec for a `primary_goals` that is JSON `null`. Assert both halves: that
      `vim.json.decode` with `{ luanil = { object = true } }` yields a real `nil`, and that a
      model built from a raw table whose `primary_goals` is `vim.NIL` still renders — the
      `type(x) == "table"` guard, not truthiness, is what protects it.
- [x] Add a spec for an unknown status value, asserting it renders as itself.
- [x] Add the mechanical no-write assertion in two parts: a source-level spec reading
      `dashboard.lua` and asserting it contains no `writefile`, `mkdir`, `rename`, `delete`, or
      `io.open` write-mode call; and a headless check comparing the mtime of every
      `specs/state.json` the real registry returns, before and after a full `collect` +
      `build_lines` pass, asserting no mtime changed.
- [x] Add a source-level spec asserting `dashboard.lua` contains no `require("neotex`, so the
      Extraction Constraint is enforced mechanically rather than by comment.
- [x] Fix any normalization defect these specs expose in `dashboard.lua`, keeping `build_lines` *(deviation: no defect exposed — the Phase 1 normalization absorbed every divergence scenario unchanged; no edit to dashboard.lua was needed in this phase)*
      pure.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: The edits stay inside the same two `sapience/` files, still required by
nothing else, so the same `dashboard_spec.lua` plenary run covers them in full.

**Scope Hypothesis**: This phase assumes the five divergence scenarios above plus the two
source-level assertions are the complete set needed, and that the Phase 1 normalization needs only
minor correction rather than rework. Confirm by running the real registry path once headlessly
(`collect` with the default `list_repos`/`read_state` against all registry-returned repositories)
and checking that no repository errors and none renders an empty or obviously wrong section; if a
sixth divergence surfaces there, add its spec in this phase rather than deferring it.

**Files to modify**:
- `lua/neotex/plugins/ai/sapience/dashboard_spec.lua` - divergence scenarios, no-write proof, liftability assertion
- `lua/neotex/plugins/ai/sapience/dashboard.lua` - normalization fixes the new specs expose

**Verification**:
- The plenary run of `dashboard_spec.lua` reports 0 failed and 0 errors with every scenario above
  present as a named test.
- The headless mtime comparison reports zero changed `specs/state.json` mtimes across a full
  `collect` + `build_lines` pass.
- A headless `collect` against the real registry completes without error for every repository it
  returns.

---

### Phase 3: Window layer, collapse, and lazy archive resolution [COMPLETED]

**Goal**: `M.open(opts)` presenting `build_lines` output in a read-only scratch float, with
repository sections default-collapsed, the current working directory's repository expanded, and
milestone member ids resolved against the sibling archive only when a section is expanded.

**Tasks**:

- [x] Implement `M.open(opts)` imitating — never requiring — the `himalaya/ui/float.lua`
      precedent: `nvim_create_buf(false, true)`, `buftype = "nofile"`, non-modifiable, rounded
      centred float, `q` and `<Esc>` to close. Use `vim.bo[buf]` and `vim.wo[win]` throughout;
      do **not** use the deprecated `nvim_buf_set_option` / `nvim_win_set_option` forms the
      precedent still uses, which `rules/neovim-lua.md` forbids.
- [x] Default-collapse each repository section and expand the one whose `project_dir` matches the *(deviation: altered — the opening view measures 159 lines, not the plan's estimated ~20, because the expanded repository is this one, the 74-task goal-bearing outlier; collapse still reduces 923 lines to 159)*
      current working directory, so the opening view is roughly 20 lines rather than 1800.
- [x] Add an expand/collapse affordance on the repository header line, re-rendering through
      `build_lines` so the pure renderer stays the single source of layout.
- [x] On expand, lazily read that repository's sibling `specs/archive/state.json` to resolve
      milestone `task_ids` absent from `active_projects`, caching the result for the open window's
      lifetime. Never read it at open; an unresolved member keeps rendering as its bare id. Decode
      with the same `pcall` + `luanil.object` guard and treat an unreadable archive as "no
      resolution", never an error.
- [x] Keep every window call out of `build_lines` and `collect`, so the specs stay windowless.
- [x] Extend `dashboard_spec.lua` with what is testable without a window: that the collapsed model
      produces fewer lines than the expanded one, and that archive resolution is driven by an
      injected reader so it can be exercised in memory.

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: The edits remain inside `dashboard.lua` and `dashboard_spec.lua`, which no
other module requires until Phase 4 wires the command, so the `dashboard_spec.lua` plenary run
plus one headless `require(...).open()` smoke invocation cover the phase's whole blast radius.

**Files to modify**:
- `lua/neotex/plugins/ai/sapience/dashboard.lua` - `M.open`, collapse state, lazy archive resolver
- `lua/neotex/plugins/ai/sapience/dashboard_spec.lua` - collapse and archive-resolution coverage

**Verification**:
- The plenary run of `dashboard_spec.lua` reports 0 failed and 0 errors.
- A headless `nvim --headless -c "lua require('neotex.plugins.ai.sapience.dashboard').open({})" -c "qa!"`
  exits 0 with no error output, and the mtime check from Phase 2 still reports zero changes when
  re-run around that open.
- `grep -n "nvim_buf_set_option\|nvim_win_set_option" lua/neotex/plugins/ai/sapience/dashboard.lua`
  returns nothing.
- `grep -n "require(\"neotex" lua/neotex/plugins/ai/sapience/dashboard.lua` returns nothing.

---

### Phase 4: The atomic swap [COMPLETED]

**Goal**: `<leader>ad` opens the dashboard and both Discord registrations are commented and kept —
all in one indivisible change, so the key is never dead.

**Tasks**:

- [x] Register `:Sf1Dashboard` in `sapience-plugin.lua`'s `config` function alongside `:Sf1` and
      `:Sf1Pick`, injecting
      `require("neotex.plugins.ai.shared.extensions.repo_registry").list_tracked_repos` as
      `list_repos`. All host wiring lives here, never inside `sapience/`.
- [x] Comment out `which-key.lua:299` in place with a `-- ` prefix, matching the already-commented
      single-line entries at lines 297, 298, 304 and 305 exactly in form and indentation. Keep the
      line verbatim otherwise, so uncommenting restores it byte-for-byte.
- [x] Comment out `opencode.lua:100` in place with the same `-- ` prefix inside the lazy.nvim
      `keys` table. Leave the `DiscordSessions` command registration at `opencode.lua:93-96`
      untouched and the sibling `<leader>ar` entry live.
- [x] Add the new which-key entry beside `<leader>as` / `<leader>aS`:
      `{ "<leader>ad", "<cmd>Sf1Dashboard<CR>", desc = "sf1 agent system dashboard", icon = "󰓫" }`.
      It belongs in `which-key.lua` only — not in `opencode.lua`'s `keys`, since the dashboard is
      not an OpenCode feature.
- [x] Re-read each of the three files immediately before editing it (declared concurrency with
      sibling task 760) and stage only this task's own hunks.

**Timing**: 1 hour

**Depends on**: 3

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Tier Justification**: The swap changes the keymap surface three separate modules share — the
which-key table, the lazy.nvim `keys` trigger, and the command registration — so no single-file
check covers it; the interface check is a headless startup asserting `<leader>ad` resolves to
`Sf1Dashboard` while the `DiscordSessions` command still exists.

**Scope Hypothesis**: Exactly two live `<leader>ad` registrations exist, at `which-key.lua:299`
and `opencode.lua:100`, and no third live claimant exists in the `<leader>a` namespace. Re-verified
in this dispatch, but confirm again at implementation time before editing, since line numbers may
have shifted: `grep -rn "DiscordSessions\|<leader>ad" --include=*.lua lua/` must return exactly
those two live binding lines, the two `opencode.lua` command-registration lines, and the
already-commented `worktree.lua:1323`. If a fourth live site appears, handle it in this same phase
rather than leaving the key half-swapped.

**Files to modify**:
- `lua/neotex/plugins/ai/sapience-plugin.lua` - register `:Sf1Dashboard` with the injected registry
- `lua/neotex/plugins/editor/which-key.lua` - comment line 299; add the new `<leader>ad` entry
- `lua/neotex/plugins/ai/opencode.lua` - comment line 100 only

**Verification**:
- Headless startup shows `<leader>ad` mapped to `Sf1Dashboard`. *(deviation: altered
  instrument — neither `maparg` nor an `nvim_get_keymap` filter can answer this. Measured:
  `maparg('<leader>as')` is EMPTY for the shipped, working SF-1 binding, because this config
  registers `<leader>a` leaves through `wk.add()` into which-key's own tree rather than as vim
  keymaps, and which-key dispatches them itself. A tree query via `which-key.buf` hung without a
  UI. The decisive UI-free instrument used instead: stub the `which-key` module, run
  `which-key.lua`'s own `config` function, and capture every spec handed to `wk.add()`. Result:
  exactly ONE `<leader>ad` entry, `-> <cmd>Sf1Dashboard<CR>`, desc `sf1 agent system dashboard`,
  and ZERO entries mentioning `DiscordSessions`. Separately confirmed no normal-mode keymap
  anywhere resolves to `DiscordSessions`.)*
- `:DiscordSessions` still exists as a user command after startup, and
  `lua/neotex/plugins/ai/opencode/discord-session-picker.lua` is unmodified
  (`git status --short` shows it absent).
- Uncommenting the two commented lines restores the prior binding byte-for-byte —
  verify by diffing the commented lines against their `git show f3ba57394:<path>` originals with
  the `-- ` prefix stripped.
- `<leader>ar` remains mapped to `OpenCodeLinkDiscord`.
- The plenary run of `dashboard_spec.lua` still reports 0 failed and 0 errors.
- Exactly one commit carries all three files (the declared `atomic-batch`).

---

### Phase 5: Documentation and reference surfaces [COMPLETED]

**Goal**: Every surface naming `<leader>ad` or describing `sapience/` reflects the dashboard, and
the Extraction Constraint accounts for the new file.

**Tasks**:

- [x] `lua/neotex/plugins/ai/sapience/README.md`: add a `### dashboard.lua` entry under
      `## Modules`; add a `## Usage` line for `<leader>ad` / `:Sf1Dashboard`; amend
      `## Extraction Constraint` to name the third file and say explicitly that `dashboard.lua` is
      dependency-free *because* its `list_repos` and `read_state` sources are injected, naming
      `sapience-plugin.lua` as the injector; add a `## Dependencies` note that the dashboard needs
      no `snacks.nvim`.
- [x] `docs/MAPPINGS.md`: replace the `<leader>ad` row's description with the dashboard (the file
      is hand-maintained, so this is a direct edit with no regeneration owed).
- [x] `lua/neotex/plugins/ai/README.md`: update the `<leader>ad` bullet in the leader-based AI
      commands list.
- [x] `lua/neotex/config/keymaps.lua`: add a `<leader>ad` line to the AI header comment block
      beside the existing `<leader>al` / `<leader>as` / `<leader>aS` lines. This is an addition,
      not an edit — the block does not list `<leader>ad` today.
- [x] Check that no file landing under `lua/**` or `docs/**` carries a task-number reference or
      record-versioning language; cite durable anchors (filenames, section headings) instead.

**Timing**: 0.5 hours

**Depends on**: 4

**Verification Tier**: full

**Files to modify**:
- `lua/neotex/plugins/ai/sapience/README.md` - module entry, usage, amended Extraction Constraint, dependencies note
- `docs/MAPPINGS.md` - the `<leader>ad` row
- `lua/neotex/plugins/ai/README.md` - the `<leader>ad` bullet
- `lua/neotex/config/keymaps.lua` - AI header block addition

**Scope Hypothesis**: Four documentation surfaces need editing and `docs/AI_TOOLING.md` needs
nothing. Confirm before editing with
`grep -rn "discord sessions\|Discord sessions\|leader>ad" --include=*.md --include=*.lua lua/ docs/`;
if a fifth surface appears, update it in this phase.

**Verification**:
- `grep -rn "Discord sessions\|discord sessions" docs/MAPPINGS.md lua/neotex/plugins/ai/README.md`
  returns nothing for the `<leader>ad` entries, and each now names the dashboard.
- `lua/neotex/plugins/ai/sapience/README.md` contains a `### dashboard.lua` heading and an
  `## Extraction Constraint` section naming `dashboard.lua`, its two injected sources, and
  `sapience-plugin.lua`.
- `bash .claude/scripts/check-task-references.sh` (or a `grep -rniE "task [0-9]+" lua/ docs/`
  pass) shows no task-number reference introduced by this task.
#### Verification Notes (scoped discharge)

The complete gate set was **deferred to the orchestration close**, not independently run, per
this dispatch's batch-gate directive. The scoped discharge was the single narrowing invocation
`verify-touched.sh --task-dir <task_dir> <9 touched paths>`, which selected 19 suites and
recorded 7 unmapped `lua/**` + `docs/**` paths as OWED to this task's own
`records/full-sweep-owed.jsonl` — the expected classification, since this repository declares no
`verification_scope`. `lua/neotex/plugins/ai/README.md` and
`lua/neotex/plugins/ai/sapience/README.md` resolved to a SELECT suite rather than OWED. No
unmappable criterion arose, so the UNMAPPABLE CRITERION carve-out was not used and no full sweep
was run.

Result: 101 passed, 1 NEW failed (`test-lint-agent-contracts.sh`). Attributed to concurrent
sibling task 760, not to this task, on four independent measurements: `lint-agent-contracts.sh`
itself is green against the live tree (522 passed, 0 failed, exit 0) and only its fixture
self-test fails; the lint reads zero `lua/**` or `docs/**` paths while this task touched only
those; neither the lint nor its self-test changed since `f3ba57394`; and four sibling-760 commits
landed in that lint's own input corpus (`manifest.json`, `index-entries.json`) while the verify
run was executing. The baseline-relative per-check criterion is therefore met — no check this
task can affect regressed. Recorded in `issues.jsonl`.

- The scoped touched-path check over this task's own touched-path set —
  `bash .claude/scripts/verify-touched.sh --base f3ba57394 --task-dir <task_dir> <touched paths>` —
  reports no check that passes at `f3ba57394` failing afterwards. Phrased per check and
  baseline-relative deliberately: that gate's verdict could not be measured at the starting commit
  within the plan dispatch's budget (see "Gate baseline at the starting commit"), so an absolute
  clean pass is not assertable here. An OWED or unmapped classification for `lua/**` paths is the
  expected outcome, not a failure, since this repository declares no `verification_scope`.
- Under `/orchestrate`, the complete gate set is **explicitly deferred to the orchestration
  close** (Move 4) rather than invoked as this phase's own criterion. A standalone,
  non-orchestrated run of this phase runs the complete set directly instead.
- All plenary suites touched by this task still report 0 failed and 0 errors:
  `dashboard_spec.lua` and `init_spec.lua` (the latter green at 14/0/0 at `f3ba57394`).

---

## Testing & Validation

- [x] `dashboard_spec.lua` covers the three required scenarios: a registry returning several
      repositories, one repository absent, and a repository holding no goals.
- [x] `dashboard_spec.lua` additionally covers each measured divergence: flat prose goals, a task
      with no `title`, a dangling milestone batch id, a JSON-`null` `primary_goals`, and an unknown
      status value.
- [x] The no-write property is proven mechanically, not by inspection: source-level absence of
      write calls plus an mtime comparison across every registry-returned `specs/state.json`.
- [x] The liftability constraint is proven mechanically: no `require("neotex` in `dashboard.lua`.
- [x] `init_spec.lua` still reports 14 success / 0 failed / 0 errors.
- [x] `<leader>ad` opens the dashboard; `<leader>ar` still links Discord; `:DiscordSessions` still
      exists; `discord-session-picker.lua` is unmodified.
- [x] Both commented lines restore the prior binding byte-for-byte when uncommented.
- [x] No deprecated `nvim_buf_set_option` / `nvim_win_set_option` call in the new module.

## Artifacts & Outputs

- `lua/neotex/plugins/ai/sapience/dashboard.lua` (new)
- `lua/neotex/plugins/ai/sapience/dashboard_spec.lua` (new)
- Edits to `lua/neotex/plugins/ai/sapience-plugin.lua`,
  `lua/neotex/plugins/editor/which-key.lua`, `lua/neotex/plugins/ai/opencode.lua`,
  `lua/neotex/config/keymaps.lua`
- Edits to `lua/neotex/plugins/ai/sapience/README.md`, `lua/neotex/plugins/ai/README.md`,
  `docs/MAPPINGS.md`
- A `:Sf1Dashboard` user command and a `<leader>ad` which-key entry

## Rollback/Contingency

Phases 1-3 are additive — two new files nothing else requires — so abandoning before Phase 4
leaves the live configuration exactly as it was at `f3ba57394`; deleting the two new files is a
complete rollback.

Phase 4 is the only phase that changes live behavior, and it is a single `atomic-batch` commit, so
reverting that one commit restores both Discord registrations and removes the dashboard binding
together — never half of each. Because the comment-out keeps both lines verbatim behind a `-- `
prefix and leaves the command registration and `discord-session-picker.lua` untouched, the Discord
feature is also restorable without a revert, by uncommenting two lines.

Phase 5 is documentation only; reverting it affects no behavior.

If an intentional rollback of uncommitted work is ever needed, snapshot first with
`bash .claude/scripts/git-snapshot.sh 763`. For an ordinary defensive checkpoint before risky
work, use `bash .claude/scripts/git-snapshot.sh 763 --no-revert` instead — and never the reverting
default while sibling task 760 is live on this shared tree.
