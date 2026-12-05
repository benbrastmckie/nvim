# Implementation Summary: Task #763

**Completed**: 2026-12-05
**Duration**: ~1.5 hours (5 phases, single dispatch)

## Overview

`<leader>ad` now opens a read-only SF-1 agent system dashboard rendering each tracked
repository's goals, milestones, and tasks with their statuses and dependency edges, separated by
repository. The Discord sessions binding it replaces was commented out and kept in both of its
live registrations, with the `DiscordSessions` command and `discord-session-picker.lua` left
untouched and functional, so the feature restores by uncommenting two lines. The swap landed in
one atomic commit after the module was complete and specced, so `<leader>ad` was never dead.

## What Changed

- `lua/neotex/plugins/ai/sapience/dashboard.lua` — new. Three layers: `collect` (normalization,
  the only layer that reads), `build_lines` (pure), `open` (the only layer that touches a
  window). Plus `apply_default_collapse` and `resolve_archive`.
- `lua/neotex/plugins/ai/sapience/dashboard_spec.lua` — new. 39 headless specs.
- `lua/neotex/plugins/ai/sapience-plugin.lua` — registers `:Sf1Dashboard`, injecting
  `repo_registry.list_tracked_repos` as `list_repos`.
- `lua/neotex/plugins/editor/which-key.lua` — line 299 commented in place; new `<leader>ad`
  entry added beside the SF-1 group.
- `lua/neotex/plugins/ai/opencode.lua` — line 100 commented in place; command registration at
  93-96 untouched.
- `lua/neotex/plugins/ai/sapience/README.md` — `### dashboard.lua` module entry, usage lines,
  amended `## Extraction Constraint`, dependencies note.
- `docs/MAPPINGS.md`, `lua/neotex/plugins/ai/README.md`, `lua/neotex/config/keymaps.lua` — the
  `<leader>ad` description in each.

## Decisions

- **Both data sources injected, not required.** `dashboard.lua` takes no require at all. The
  repository registry lives in the `neotex` namespace, so reading it from inside the directory
  would break the Extraction Constraint; `sapience-plugin.lua` injects `list_repos` instead.
  `read_state` and `read_archive` fall back to the module's own `vim.*`-only defaults. This also
  makes every required spec scenario a pure in-memory test with no filesystem fixture.
- **`build_lines` returns the header-line map as a second value.** The window layer needs to know
  which repository the cursor sits on. Computing that in a separate function would duplicate the
  layout logic and drift from it; returning it beside the lines it describes keeps one source of
  layout while preserving the documented first return value.
- **Dependency edges render inline as a suffix.** Separate lines would multiply the expanded view
  several times over for no gain in legibility.
- **Collapse is a pure model mutation, not a window concern.** `apply_default_collapse` is
  therefore testable without a window, and the expanded/collapsed line-count relation is a spec.
- **The archive is read only on expand, and only when something is actually unresolved.** A
  pre-check means a repository with no dangling members never touches the archive at all.
- **Derived goal maturity is not computed.** A `maturity` field is rendered when found and its
  line omitted when absent; the derivation rule has one home elsewhere.
- **`type(x) == "table"` everywhere, never truthiness.** `vim.json.decode` maps JSON `null` to
  `vim.NIL` userdata, for which `if x then` is true. Decoding uses
  `{ luanil = { object = true } }` and never `luanil.array`.

## Plan Deviations

- **Task 2.8** altered: no normalization defect was exposed. The Phase 1 normalization absorbed
  every divergence scenario unchanged, so no edit to `dashboard.lua` was needed in Phase 2.
- **Task 3.2** altered: the opening view measures 159 lines, not the plan's estimated ~20,
  because the expanded repository is this one — the 74-task, goal-bearing outlier. Collapse still
  does its job, reducing 923 fully-expanded lines to 159.
- **Phase 4 verification instrument** altered: the plan's criterion named `vim.fn.maparg` (or an
  `nvim_get_keymap` filter). Neither can answer the question in this configuration. Measured:
  `maparg('<leader>as')` is empty for the shipped, working SF-1 binding, because `<leader>a`
  leaves are registered through `wk.add()` into which-key's own tree rather than as vim keymaps,
  and which-key dispatches them itself. A `which-key.buf` tree query hung with no UI attached.
  The instrument used instead stubs the `which-key` module, runs `which-key.lua`'s own `config`
  function, and captures every spec handed to `wk.add()`.
- **Phase 5 scope** extended in observation only: the Scope Hypothesis predicted four
  documentation surfaces, which was correct. The confirming grep additionally surfaced four
  pre-existing stale references to a `<leader>ad` *debug-mode toggle*
  (`lua/neotex/plugins/tools/himalaya/README.md`, two himalaya `docs/` files, and
  `docs/NOTIFICATIONS.md`). Verified that no such binding exists anywhere in `lua/**`, so this
  drift predates this work and its correct replacement value is not derivable from it. Left
  unchanged and recorded as a follow-up rather than guessed at.

## Verification

Measured, not asserted:

- `dashboard_spec.lua`: **39 success / 0 failed / 0 errors**.
- `init_spec.lua`: **14 success / 0 failed / 0 errors** — identical to the recorded baseline.
- Neovim startup: clean, exit 0.
- `nvim --headless -c "lua require('...dashboard').open({})"`: exit 0, no error output.
- Real-registry pass over all **20** tracked repositories: all 20 readable, 45-52 ms,
  923 fully-expanded lines, **0** changed `specs/state.json` mtimes before/after a full
  `collect` + `build_lines` + `open` + toggle cycle.
- No-write property, mechanical: source-level scan finds none of `writefile`, `mkdir`, `rename`,
  `delete`, `io.open`, `os.remove`, `os.rename`, `system(`, `jobstart`, `termopen` in
  `dashboard.lua`; plus the mtime comparison above and a fixture-based mtime+size assertion
  exercising the module's own default read path.
- Extraction Constraint, mechanical: no `require("neotex` in `dashboard.lua`;
  `object = true` present and `array = true` absent.
- No deprecated per-option API call in the new module; all buffer/window options set through
  `vim.bo` / `vim.wo`.
- which-key registration: exactly **one** `<leader>ad` entry, `-> <cmd>Sf1Dashboard<CR>`,
  desc `sf1 agent system dashboard`; **zero** entries mentioning `DiscordSessions`; no
  normal-mode keymap anywhere resolves to `DiscordSessions`. `<leader>ar` still
  `OpenCodeLinkDiscord`.
- Commands after startup: `Sf1Dashboard`, `DiscordSessions`, `OpenCodeLinkDiscord`, `Sf1`,
  `Sf1Pick` all present.
- Restorability: both commented lines are **byte-identical** to their originals at the starting
  commit once the `-- ` prefix is stripped. `discord-session-picker.lua`, `discord-link.lua` and
  `worktree.lua` are unmodified.
- Phase 4 landed as exactly one commit carrying all three wiring files (declared
  `atomic-batch`).
- `check-task-references.sh`: PASS, 0 unexempted occurrences.
- Scoped touched-path check: see Notes below.

## Notes

The complete gate set was **deferred to the orchestration close**, not independently run, per
this dispatch's batch-gate directive. The scoped discharge is the narrowing
`verify-touched.sh --task-dir <task_dir> <this task's own touched paths>` invocation over the
nine paths listed in What Changed. `lua/**` and `docs/**` paths are expected to classify as
unmapped-and-owed rather than resolve to a suite, since this repository declares no
`verification_scope` and holds no `lua/**` suite mapping; that OWED record is written to this
task's own `records/full-sweep-owed.jsonl` and is picked up by the once-per-batch close, never
forgiven. The criterion is phrased baseline-relative per check because that gate's verdict could
not be measured at the starting commit within the planning dispatch's budget.

Sibling task 760 ran concurrently on this shared tree throughout. Its commits and uncommitted
work were confined to `agent-system/extensions/core/**` and its own `specs/760_*` directory —
disjoint from this task's `lua/**` and `docs/**` territory. Every edited file was re-read
immediately before editing and every commit staged only this task's own paths. No foreign
modification appeared in this task's file scope.

## Impacts

- `<leader>ad` is now an SF-1 surface rather than an OpenCode one. The new which-key entry lives
  in `which-key.lua` only, deliberately not in `opencode.lua`'s lazy `keys` table, since the
  dashboard is not an OpenCode feature — so `opencode.nvim` no longer contributes a `<leader>ad`
  keymap at all.
- `repo_registry.list_tracked_repos` gains a second consumer. The dashboard reads it at every
  open with no cache, consistent with that function's documented no-staleness-window contract.
- `dashboard.lua` is a second file named `dashboard.lua` under `lua/neotex/plugins/`. Both its
  own header and the directory README name the distinction from the snacks startup dashboard, so
  a future grep is not misleading.

## Follow-ups

- Four pre-existing documentation references describe `<leader>ad` as a debug-notifications
  toggle (`lua/neotex/plugins/tools/himalaya/README.md`,
  `lua/neotex/plugins/tools/himalaya/docs/DRAFT_SYSTEM_V2.md`,
  `lua/neotex/plugins/tools/himalaya/docs/TEST_CHECKLIST.md`, `docs/NOTIFICATIONS.md`). No such
  binding exists in `lua/**`. Correcting them needs the current debug-toggle key, which this
  work did not establish.
- Milestone member resolution against the sibling archive is wired and specced through its
  injected reader, but the default on-disk archive reader has only been exercised through its
  unreadable-archive path in this repository. A repository with genuinely dangling members and a
  populated `specs/archive/state.json` would exercise the resolving path end to end.
- The dashboard renders a structured goal's `maturity` field but nothing currently writes one in
  this repository, so that line is unexercised against real data.

## References

- `specs/763_sf1_agent_system_dashboard_in_neovim/plans/01_sf1-agent-system-dashboard.md`
- `specs/763_sf1_agent_system_dashboard_in_neovim/reports/01_sf1-agent-system-dashboard.md`
- `specs/763_sf1_agent_system_dashboard_in_neovim/issues.jsonl`
- `lua/neotex/plugins/ai/sapience/README.md` (`## Extraction Constraint`)
