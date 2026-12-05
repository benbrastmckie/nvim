# Research Report: SF-1 agent system dashboard in Neovim

- **Task**: 763 - SF-1 agent system dashboard in Neovim on `<leader>ad`
- **Started**: 2026-12-05T09:50:00Z
- **Completed**: 2026-12-05T10:35:00Z
- **Effort**: 5-7h implementation (5 phases)
- **Dependencies**: task 762 (repo registry read path, landed), task 758 (SF-1 variant picker, landed)
- **Sources/Inputs**:
  - Live code: `lua/neotex/plugins/editor/which-key.lua`, `lua/neotex/plugins/ai/opencode.lua`,
    `lua/neotex/plugins/ai/sapience/{init,terminal,init_spec}.lua`,
    `lua/neotex/plugins/ai/sapience-plugin.lua`, `lua/neotex/config/keymaps.lua`,
    `lua/neotex/plugins/ai/shared/extensions/{repo_registry,repo_registry_spec}.lua`
  - Live data: the 20 `specs/state.json` files `list_tracked_repos()` returns, their sibling
    `specs/archive/state.json` files, and `specs/ROADMAP.md` in 6 repositories
  - Agent system: `.claude/scripts/roadmap-integration.sh`,
    `.claude/scripts/lib/milestone-maturity-lib.sh`
  - SF-1 engine: `~/Projects/Sapience/sf1-engine/sf1-v2/kernel/src/commands/paths.ts`,
    `~/.sapience/` runtime directory
  - Documentation surfaces: `docs/MAPPINGS.md`, `lua/neotex/plugins/ai/README.md`,
    `lua/neotex/plugins/ai/sapience/README.md`
- **Artifacts**:
  - `specs/763_sf1_agent_system_dashboard_in_neovim/reports/01_sf1-agent-system-dashboard.md`
- **Standards**: status-markers.md, artifact-management.md, tasks.md, report-format.md
- **Landing Target**: `lua/neotex/plugins/ai/sapience/dashboard.lua` (new) and
  `dashboard_spec.lua` (new), with edits to `sapience-plugin.lua`, `which-key.lua`,
  `opencode.lua`, `keymaps.lua`, and four documentation surfaces. No obstruction located.

## Executive Summary

- **Every claim in the dispatch description re-verified exactly as written.** `<leader>ad` is
  bound to `<cmd>DiscordSessions<CR>` at `which-key.lua:299` (with `icon = ""`) and at
  `opencode.lua:100`; the command is registered at `opencode.lua:94`; `<leader>ar` is adjacent
  and separate; `worktree.lua:1323` is already commented. The commented-sibling style the
  dispatch asks the comment-out to follow sits immediately around line 299 (lines 297, 298, 304,
  305 are already-commented single-line entries at the same indentation).
- **No prepared SF-1 export exists; the dashboard must read `specs/state.json` directly.** The
  SF-1 kernel resolves `<repoRoot>/specs/state.json` live through one helper
  (`sf1-v2/kernel/src/commands/paths.ts:47`) and is scoped to a single `repoRoot` per
  invocation; `~/.sapience/sf1_state.json` is 42 bytes holding one `{project, at}` pair, not a
  task model. The "export shows only repositories SF-1 has prepared" consequence resolves to
  the degenerate case: an export would cover at most the one repository SF-1 last ran in.
- **Reading all 20 repositories directly is imperceptible: 33-46 ms** for 4.98 MB and 622 tasks,
  measured three times in headless Neovim. No cache, no async, and no derived intermediate is
  needed for performance. The expensive layer is the sibling archive (22.9 MB, +184 ms), needed
  only to resolve milestone member titles, and it should be lazy.
- **The goals/milestones/tasks tree the description describes is the minority shape, 5 of 20
  repositories.** `primary_goals` is absent in 15 repositories, a flat array of prose strings in
  4, and the structured object shape in exactly 1 (this one). `roadmap_milestones` is empty in
  the same 15. The dominant render case — 15 of 20 — is a repository with tasks and nothing
  above them.
- **Three further schema divergences will break a naive renderer**: `active_projects[].title` is
  absent in the majority of entries in every repository but this one (36 of 36 in `sapience-app`,
  87 of 104 in `BimodalLogic`), so `project_name` must be the label fallback; milestone batch
  `task_ids` dangle out of `active_projects` (76 of 110 in `sapience-app`) and `completed_projects`
  is empty in every repository, so the sibling `specs/archive/state.json` is the only resolver;
  and the status vocabulary spans 12 values cross-repo, 4 of which this repository does not
  exhibit at all.
- **The house-style constraint and the acceptance criteria jointly force dependency injection.**
  `sapience/`'s stated Extraction Constraint forbids `dashboard.lua` requiring
  `neotex...repo_registry` directly; the required spec scenarios ("a registry returning several
  repositories", "one repository absent") require the registry be substitutable. One seam
  satisfies both: `sapience-plugin.lua` injects `list_repos` and `read_state` functions.

## Context & Scope

Researched: how a read-only dashboard in Neovim should obtain and render the goal, milestone,
task, status and dependency model held per repository by the agent system; where `<leader>ad`'s
two live Discord registrations are and how to comment them in the established style; and what
the new module may depend on without breaking the `sapience/` directory's liftability.

Constraints taken as given from the dispatch: the swap is atomic (comment-out and new binding in
one phase); the Discord command registration and `discord-session-picker.lua` stay untouched and
restorable by uncommenting; the dashboard is a reader that performs no write of any kind; and
`lua/neotex/plugins/ai/sapience/` takes no `neotex.*` require beyond the one backend line.

Out of scope, confirmed: `<leader>ar` / `OpenCodeLinkDiscord` stays live;
`worktree.lua:1323` needs nothing; and the structured-goal work with derived maturity is a
separate record this one does not depend on mechanically.

## Findings

### 1. The two live `<leader>ad` registrations, re-verified

Both line numbers in the dispatch are accurate as written:

- `lua/neotex/plugins/editor/which-key.lua:299` —
  `{ "<leader>ad", "<cmd>DiscordSessions<CR>", desc = "discord sessions", icon = "" }`
- `lua/neotex/plugins/ai/opencode.lua:100` —
  `{ "<leader>ad", "<cmd>DiscordSessions<CR>", desc = "discord sessions" }` inside the lazy.nvim
  `keys` table

The command registration is at `opencode.lua:94` (`nvim_create_user_command("DiscordSessions")`
onto `discord-session-picker.lua`). A repository-wide grep for `DiscordSessions` and
`<leader>ad` returns exactly these two live sites plus the already-commented
`worktree.lua:1323`.

These are two independent mechanisms, which is why both must be handled: the which-key entry
binds the key and renders the menu label, while the lazy.nvim `keys` entry additionally serves as
a lazy-load trigger that creates the stub keymap before the plugin loads. Commenting the
`opencode.lua` entry does not strand the plugin — the sibling `<leader>ar` entry remains in the
same `keys` table and the spec also carries `event = "VeryLazy"`.

**Comment style is already established in place.** Lines 297, 298, 304 and 305 of
`which-key.lua` — immediately above and below line 299 — are already-commented single-line
entries using a `-- ` prefix at the same indentation. Commenting line 299 in place puts it among
its own commented siblings with no stylistic invention required. `opencode.lua`'s `keys` table
has no existing commented entry, so the same `-- ` prefix form applies there.

### 2. No prepared SF-1 export exists (the dispatch's open question, settled)

The dispatch required establishing whether the dashboard reads `state.json` directly or reads a
prepared export, and stating the consequence either way. Measured evidence:

- The SF-1 kernel reads state **live and per-repository**. `sf1-v2/kernel/src/commands/paths.ts`
  lines 44-47 define `<repoRoot>/specs/state.json` as "the one state-file path every command
  resolves through this helper rather than re-joining". Every path is `repoRoot`-relative; there
  is no cross-repo enumeration.
- `~/.sapience/sf1_state.json` is **42 bytes**, with exactly two keys: `project` (a string) and
  `at` (a number). It records the last-used project, not a task model.
- No `writeFileSync` in `sf1-v2/kernel/src/` writes a cross-repo digest. The writers are all
  repo-local artifacts: `todo-archive.ts`, `revise.ts`, `git/snapshot.ts`, `outcome/findings.ts`,
  `cycle-plan/run-state-io.ts`, `cycle-postflight/run-state.ts`.

**Consequence, stated as required.** The export branch is not merely less attractive, it is
unavailable: there is nothing to read. Had one existed, its coverage would have been one
repository (whichever SF-1 last ran in, per the single `project` string above), against the 20
the registry enumerates. The direct-read branch's stated cost — "duplicates derivation the
export already does" — is real but narrow, and is quantified in finding 6 below: the only
derivation at stake is the maturity fraction, and the dashboard can decline to compute it.

### 3. A third candidate source exists and is unsuitable: `specs/ROADMAP.md`

Not named in the dispatch, so worth recording: `specs/ROADMAP.md` is a **generated** rendering of
exactly the goal-milestone-task model this dashboard is asked to show, produced by
`.claude/scripts/roadmap-integration.sh` (661 lines) from `specs/state.json`, and it already
derives maturity (`- **Maturity**: 4/5 milestones closed, 6/11 tasks done`). It is present in 6
of the repositories checked.

It is nonetheless a poor source, on three measured grounds:

- **It is markdown prose, not data.** The generator's modes are `--print`, `--regenerate` and
  `--prune`; there is no JSON mode. Consuming it means parsing generated prose.
- **It is stale in every repository measured.** `nvim` roadmap 12-05 02:16 against state 12-05
  02:49 (33 minutes); `sapience-app` 01:50 against 02:50 (one hour); `cslib` 08-09 against 08-11
  (two days).
- **In at least one repository it is not generator output at all.** `cslib/specs/ROADMAP.md`
  is a hand-written document ("Project Roadmap: Porting BimodalLogic to CSLib") with no
  `generated by` header, while `cslib`'s `state.json` holds zero goals and zero milestones. A
  reader keying on the file's presence would render hand-written prose as derived state.

### 4. Measured read cost: direct reading is imperceptible

All figures measured in this session in headless Neovim via `vim.uv.hrtime()`, calling the real
`repo_registry.list_tracked_repos()`:

| Stage | Repositories | Bytes | Time |
|---|---|---|---|
| `list_tracked_repos()` walk | 20 returned | — | 2.8 ms |
| `specs/state.json` read + decode | 20 | 4.98 MB | 33.9 ms |
| Total, repeated three times | 20 | 4.98 MB | 36.8 / 45.6 / 34.7 ms |
| `specs/archive/state.json` read + decode | 20 | 22.91 MB | 184 ms |

Totals across the 20: 23 goals, 92 milestones, 622 tasks, 1045 dependency edges over 390 tasks,
and 4331 archived tasks.

Narrowing the archive read to only the 5 milestone-bearing repositories saves little — those 5
hold 19.1 of the 22.9 MB, costing 149 ms — so the archive's cost is not avoidable by filtering,
only by deferring.

### 5. Cross-repository schema variance (the largest finding)

Measured across the 20 repositories `list_tracked_repos()` returns:

- **`primary_goals` has three shapes, and the structured one is a minority of one.** Absent in
  15 repositories; a flat array of prose strings in 4 (`BimodalLogic`, `Logos/Verification`,
  `Sapience/sapience-app`, `Sapience/sf1-engine`); the structured object shape
  (`id`/`title`/`aim`/`gate`/`milestone_ids`) in 1, this repository. The dispatch's warning about
  the flat-prose shape is therefore not defensive — it is the majority of the goal-bearing
  population, 4 of 5.
- **Goal-to-milestone linkage exists only in the structured shape.** `milestone_ids` is the only
  linking field, and a prose string carries none. In the 4 prose-shape repositories the
  dashboard cannot nest milestones under goals at all; it must render goals as a flat list and
  milestones as a sibling list.
- **No goal carries a maturity field today.** All 4 goals in this repository lack `maturity`.
- **`roadmap_milestones` is schema-stable where present.** Identical key set
  (`id`, `title`, `aim`, `gate`, `progress`, `review`, `batches`) in every repository checked,
  with `progress.status` a stable 3-value enum (`active`/`closed`/`planned`) and `review.state`
  observed as `none`/`prepared`. No milestone lacks `batches`.
- **Milestone ids are arbitrary strings, not `M<digits>`.** Observed: `P1`, `O1`, `O5`, `SS1`,
  `SS2`, `DE1`, `K4`, `A1`, `C1`, `BD1`, `R1`, `S2`. No prefix assumption and no numeric sort.
- **`active_projects[].title` is usually absent.** Missing in 36 of 36 entries in
  `sapience-app`, 87 of 104 in `BimodalLogic`, 42 of 54 in `Logos/Verification`, 21 of 47 in
  `sf1-engine` — against 2 of 74 here. `project_name` must be the label fallback, and this is the
  majority path cross-repo, not an edge case.
- **The status vocabulary spans 12 values cross-repo**: `abandoned`, `blocked`, `completed`,
  `expanded`, `hold`, `implementing`, `not_started`, `partial`, `planned`, `planning`,
  `researched`, `researching`. This repository exhibits only 6 of them; `blocked`,
  `implementing`, `researched` and `planning` appear only elsewhere. No closed enum may be
  hard-coded for labelling or highlighting without a fallback branch.
- **`dependencies` is absent on some entries** (16 of 104 in `BimodalLogic`, 2 of 74 here), so
  absence is distinct from an empty array and both must render as "no edges".

### 6. Dangling milestone members, and the archive that resolves them

Milestone `batches[].task_ids` routinely name tasks absent from `active_projects`:

| Repository | batch ids | in `active_projects` | in archive | unresolved |
|---|---|---|---|---|
| `.config/nvim` | 75 | 62 | 13 | 0 |
| `Sapience/sapience-app` | 110 | 34 | 76 | 0 |
| `Sapience/sf1-engine` | 42 | 34 | 8 | 0 |

`completed_projects` inside `specs/state.json` is an **empty array in every repository
measured** (6 checked), so it is never the resolver. The resolver is the sibling
`specs/archive/state.json`, holding `archived_projects` and `completed_projects` — and it
resolves **every** dangling id, with zero unresolved in all three repositories measured.

This matches the agent system's own canonical rule, which is worth not re-deriving:
`.claude/scripts/lib/milestone-maturity-lib.sh` states the member done-ness rule once — "a member
counts as done when it is terminal in `active_projects`, or absent from `active_projects` and
present in the sibling archive" — with terminal statuses fixed at
`["completed","abandoned","expanded"]` (`roadmap-integration.sh:155`).

The archive is also the whole cost: 22.9 MB and 184 ms, against 4.98 MB and 34 ms for the
active state. This is the one place where the dashboard's read strategy genuinely matters.

### 7. Render volume forces a collapse strategy

A fully expanded flat render of everything measured is roughly 20 repository headers + 23 goals
+ 92 milestones + 622 task lines + 1045 dependency edges, i.e. **over 1800 lines**. Of the 622
tasks, 207 are terminal (204 `completed`, 2 `expanded`, 1 `abandoned`) and 415 are not.

Two cheap measures bring this into range without dropping information the description asks for:
rendering each task's dependency edges as an inline suffix on its own line rather than as
separate lines collapses 1045 edges onto 390 existing lines; and default-collapsing each
repository section (expanding only the current repository) puts the opening view at roughly 20
lines.

### 8. The liftability constraint forbids a direct registry require

`lua/neotex/plugins/ai/sapience/README.md`'s "Extraction Constraint" section states that
`init.lua` and `terminal.lua` "are dependency-free apart from a single require of
`neotex.plugins.ai.sapience.terminal` from `init.lua`", called "a deliberate design constraint,
not an oversight". Both file headers restate it.

`dashboard.lua` needs the registry, which lives at
`neotex.plugins.ai.shared.extensions.repo_registry` — squarely a `neotex.*` require. It cannot be
required from inside the directory without breaking the stated constraint.

The same applies to window helpers: the repository's closest precedent,
`lua/neotex/plugins/tools/himalaya/ui/float.lua`'s `M.show(title, lines)`, is a clean model
(scratch buffer via `nvim_create_buf(false, true)`, `nofile`, non-modifiable, rounded-border
centred float, `q`/`<Esc>` to close) but sits in the himalaya namespace, so it must be imitated
rather than required. Note it uses the deprecated `nvim_buf_set_option` /
`nvim_win_set_option` forms, which `rules/neovim-lua.md` forbids; the dashboard should use
`vim.bo[buf]` / `vim.wo[win]`.

### 9. The injection seam the acceptance criteria already require

The required spec coverage — "a registry returning several repositories", "one repository
absent", "a repository holding no goals" — only makes sense if the registry is substitutable.
That is the same seam liftability needs. Two injected functions cover both:

- `list_repos()` returning `{ { project_dir = ... }, ... }`, defaulting in
  `sapience-plugin.lua` to `repo_registry.list_tracked_repos`
- `read_state(project_dir)` returning a decoded table or `nil`, defaulting to a local
  read-and-decode of `<project_dir>/specs/state.json`

With both, all three required scenarios are pure in-memory tests: several repositories is a
3-element `list_repos`; one repository absent is `read_state` returning `nil` for one
`project_dir`; no goals is a state table with `primary_goals` absent.

Task 762's own `repo_registry.list_tracked_repos(opts)` independently accepts
`{ roots = ..., max_depth = ... }` and its spec file already builds real temp-directory
`specs/state.json` fixtures, so a filesystem-level test of the default path is available too if
wanted. Task 758's `init_spec.lua` establishes the complementary pattern — `require` the
dependency module, swap its functions, restore them — run under
`nvim --headless -c "PlenaryBustedFile %"`.

### 10. A JSON-null decode hazard, verified directly

`vim.json.decode` maps JSON `null` to `vim.NIL`, a **userdata**, not to `nil`. Verified in this
session: for `{"primary_goals": null}`, `type(d.primary_goals)` is `"userdata"`, `d.a == nil` is
`false`, and `d.a == vim.NIL` is `true`. A guard written `if d.primary_goals then` is therefore
**true** for a JSON null, and a `#` or `ipairs` on it errors.

None of the specific fields the dashboard reads decodes to `vim.NIL` in this repository today
(measured: zero occurrences across `title`, `status`, `project_name`, `project_number`,
`dependencies`, `task_type` in all 74 entries), but `null` does occur elsewhere in the file
(`audit_verdict.proposal.project_number`), so the shape is live in the corpus and another
repository may carry it on a read field.

A `type(x) == "table"` guard is safe (userdata fails it); `if x then` and `x ~= nil` are not.
Passing `{ luanil = { object = true } }` to `vim.json.decode` converts null object fields to real
`nil` and is the cleaner fix. `luanil.array = true` should **not** be added reflexively: it turns
a null inside an array into a hole, which breaks `ipairs` over `active_projects` in a different
way.

### 11. The surfaces that name `<leader>ad`

Beyond the two live registrations, four reference surfaces carry the Discord text:

- `docs/MAPPINGS.md:131` — `| <leader>ad | Normal | Browse linked Discord sessions |`
- `lua/neotex/plugins/ai/README.md:152` — `- <leader>ad - Discord sessions`
- `lua/neotex/config/keymaps.lua` header AI block — **does not list `<leader>ad`**, though it
  does list `<leader>al`, `<leader>as` and `<leader>aS`, so this is an addition rather than an
  edit
- `lua/neotex/plugins/ai/sapience/README.md` — needs a `dashboard.lua` entry under `## Modules`,
  a `## Usage` line, an amended `## Extraction Constraint` naming the third file and its
  injected dependencies, and a `## Dependencies` note that the dashboard needs no `snacks.nvim`

`docs/AI_TOOLING.md` carries no `sf1` or Discord reference and needs nothing.

The `<leader>a` namespace has no competing `ad` claimant, so freeing it and rebinding it is
collision-free. `:Sf1Dashboard` follows the established `:Sf1` / `:Sf1Pick` command naming and
`sapience-plugin.lua`'s `config` function is where both existing commands are registered.

## Decisions

1. **The dashboard reads each repository's `specs/state.json` directly.** Forced, not preferred:
   no prepared export exists (finding 2), and the direct read costs 33-46 ms for all 20
   repositories (finding 4).
2. **`specs/ROADMAP.md` is rejected as a source** on three measured grounds — prose not data,
   stale in every repository measured, and not generator output in at least one (finding 3).
3. **The archive is read lazily, not at open.** The 184 ms archive read buys only milestone
   member titles for ids absent from `active_projects`. The acceptance criteria do not require
   resolving them, so the opening render stays at 33 ms and an unresolved member renders as its
   bare id; resolution happens on demand when a section is expanded.
4. **The dashboard does not compute derived goal maturity.** The canonical rule lives in
   `milestone-maturity-lib.sh` and re-implementing it in Lua would create a second home for a
   rule that file states is "stated once here and nowhere else". The dashboard renders the
   `maturity` field when it finds one and omits the line when it does not — which is also what
   the dispatch's "render whatever shape it finds" requires.
5. **Dependencies are injected, not required.** `dashboard.lua` takes `list_repos` and
   `read_state` as injected functions; `sapience-plugin.lua` supplies the real registry. This is
   the one seam that satisfies both the Extraction Constraint and the required spec scenarios
   (findings 8, 9).
6. **Rendering is split into a pure line-builder and a separate window opener.** The specs
   target the line-builder with injected data and assert on returned lines, touching no window.
7. **`project_name` is the task label fallback when `title` is absent** — the majority path
   cross-repo (finding 5).
8. **No status enum is hard-coded without a fallback.** 12 values exist cross-repo; an unknown
   value renders as itself.

## Recommendations

Prioritized, with the atomicity constraint respected: the comment-out and the new binding must
land in the same phase.

1. **Build `dashboard.lua` first, before touching any binding** (highest priority). Three
   layers: `M.collect(opts)` walking `list_repos()` and `read_state()` into a normalized model;
   `M.build_lines(model)` as a pure function returning a string array; `M.open(opts)` creating
   the scratch-buffer float. Normalization is where every finding-5 divergence is absorbed:
   `type(x) == "table"` guards on all four containers, `title or project_name` fallback, prose
   strings and structured objects both admitted for goals, unknown statuses passed through.
2. **Write `dashboard_spec.lua` against `build_lines` and `collect` with injected
   dependencies.** Required scenarios: several repositories; one repository absent (`read_state`
   returns `nil`); a repository with no goals. Recommended additions, each covering a measured
   divergence: a repository whose `primary_goals` is a flat prose array; a task with no `title`;
   a milestone batch id absent from `active_projects`; a `primary_goals` that is JSON `null`
   decoded to `vim.NIL`; and an assertion that the whole render path performs no write.
3. **Land the atomic swap in one phase**: comment `which-key.lua:299` and `opencode.lua:100`
   with a `-- ` prefix in place, and add the new
   `{ "<leader>ad", "<cmd>Sf1Dashboard<CR>", desc = "...", icon = "..." }` entry to
   `which-key.lua` beside `<leader>as` / `<leader>aS`. The new entry belongs only in
   `which-key.lua` — not in `opencode.lua`'s `keys`, since the dashboard is not an OpenCode
   feature.
4. **Register `:Sf1Dashboard` in `sapience-plugin.lua`'s `config` function** alongside `:Sf1`
   and `:Sf1Pick`, injecting
   `require("neotex.plugins.ai.shared.extensions.repo_registry").list_tracked_repos` as
   `list_repos`.
5. **Default-collapse each repository section**, expanding the repository matching the current
   working directory, and render dependency edges inline on the task line (finding 7).
6. **Verify the no-write property mechanically**, not by inspection: a spec asserting the module
   contains no call to `writefile`, `mkdir` or `rename`, or a headless run comparing every
   `specs/state.json` mtime before and after an open.
7. **Update the five documentation surfaces named in finding 11**, including the `keymaps.lua`
   header block addition.
8. **Use `vim.bo[buf]` / `vim.wo[win]`, not the deprecated `nvim_buf_set_option` /
   `nvim_win_set_option`** that the float precedent uses (finding 8).

## Risks & Mitigations

- **Risk: `<leader>ad` dead between the comment-out and the new binding.** The dispatch already
  rules this out by requiring one atomic phase; the plan must not split recommendation 3 across
  phases, and the dashboard module must be complete and specced first.
- **Risk: a renderer written against this repository's state.json silently breaks on the other
  19.** This repository is the single structured-goal outlier and has near-complete `title`
  coverage, so it is the least representative sample available. Mitigation: the spec scenarios in
  recommendation 2 are drawn from measured shapes in other repositories, not invented.
- **Risk: `vim.NIL` treated as a present value.** Mitigation: decode with
  `{ luanil = { object = true } }` and guard with `type(x) == "table"`; never `if x then`
  (finding 10).
- **Risk: the archive read makes the keypress feel slow.** Mitigation: decision 3 defers it; if
  it is ever made eager, the measured cost is +184 ms for all 20 repositories.
- **Risk: a future reader mistakes `dashboard.lua` for liftable-with-no-work.** Mitigation: the
  amended Extraction Constraint section must say explicitly that `dashboard.lua` is dependency-
  free *because* its two data sources are injected, naming `sapience-plugin.lua` as the injector.
- **Risk: duplicating the done-ness rule.** Mitigation: decision 4 declines to compute maturity
  at all. If a later record wants it shown, `milestone-maturity-lib.sh` is the rule's one home
  and the terminal-status triple is `["completed","abandoned","expanded"]`.
- **Risk: the structured-goal shape arrives and the dashboard renders it wrongly.** Mitigation:
  the normalization layer admits both shapes from the start, and the `maturity` line is rendered
  when found and omitted when absent, so the separate goals work needs no change here.

## Context Extension Recommendations

- **Topic**: cross-repository `specs/state.json` schema variance
  - **Gap**: No context file records that `primary_goals` has three live shapes, that
    `active_projects[].title` is usually absent outside this repository, that milestone batch
    `task_ids` resolve only against `specs/archive/state.json`, or that the status vocabulary is
    12 values wide cross-repo. Any future consumer reading state across repositories will
    re-derive all of it.
  - **Recommendation**: add a cross-repo variance section to
    `.claude/context/reference/state-management-schema.md`, whose current scope is this
    repository's schema.
- **Topic**: `vim.json.decode` null handling
  - **Gap**: `.claude/context/project/neovim/domain/neovim-api.md` does not record that JSON
    `null` decodes to `vim.NIL` userdata, defeating a truthiness guard.
  - **Recommendation**: add it to that file's API-gotchas material.

## Appendix

### Verification commands used

- Binding sites: `grep -rn "DiscordSessions\|<leader>ad" --include=*.lua lua/`
- Schema variance and counts: `jq` over each repository's `specs/state.json` for key unions,
  `primary_goals[0] | type`, missing-`title` counts, status `group_by`, milestone id lists, and
  the `batch_ids - active - archive` set difference
- Latency: `nvim --headless -u NONE --cmd "set rtp+=..."` driving
  `repo_registry.list_tracked_repos()` and `vim.json.decode`, timed with `vim.uv.hrtime()`,
  repeated three times
- Null handling: `vim.json.decode` on `{"a": null}` with and without
  `luanil = { object = true }`, comparing against `vim.NIL` and checking `type()`
- Export search: `ls -la ~/.sapience/`, `jq -r 'keys|join(", ")' ~/.sapience/sf1_state.json`,
  `grep -rn "state.json" --include=*.ts sf1-v2/`,
  `grep -rn "writeFile" --include=*.ts sf1-v2/kernel/src/`

### Reference points

- Registry read function: `repo_registry.list_tracked_repos(opts)`, returning a
  `project_dir`-sorted array of `{ project_dir = <resolved absolute path> }`, gated on readable
  `specs/state.json` and a non-`.opencode`-prefixed path, with injectable `roots` / `max_depth`
  and no stored state
- Spec invocation: `nvim --headless -c "PlenaryBustedFile %"`, or
  `require('plenary.test_harness').test_file(<path>)`
- Terminal statuses: `["completed","abandoned","expanded"]`, `roadmap-integration.sh:155`
- Milestone `progress.status` enum: `active` / `closed` / `planned`
