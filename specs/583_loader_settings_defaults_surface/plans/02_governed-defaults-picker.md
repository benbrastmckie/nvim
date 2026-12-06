# Implementation Plan: Governed Session-Defaults Picker Surface

- **Task**: 583 - Add a settings-defaults surface to the agent system loader picker
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: None blocking. The enforcement half (`reconcile_authoritative_keys`) already
  landed and is verified working; this plan builds only the control surface on top of it.
- **Research Inputs**:
  - `specs/583_loader_settings_defaults_surface/reports/02_governed-defaults-picker-decisions.md`
    (primary — resolves all six owed items, D1-D7)
  - `specs/583_loader_settings_defaults_surface/reports/01_loader-settings-defaults-seed.md`
    (seed evidence base; report 02 re-verified its load-bearing claims and corrected F8)
- **Artifacts**: plans/02_governed-defaults-picker.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: neovim
- **Lean Intent**: false
- **Starting commit**: `3810cb078`

## Overview

The `<leader>al` loader picker gains a `[Defaults]` section that reads and writes the
agent-system-governed keys in the source-store `settings.local.json` template, so changing a
session default is a picker action rather than a hand edit to a Lua table. Three phases land the
work in strict dependency order — governed-key data model, selection handler, display rows — and
a fourth verifies the five criteria the record owes. The enforcement mechanism that applies a
governed value (`reconcile_authoritative_keys`, wired into `copy_category`'s install-once skip
branch) is already live and is extended, never rebuilt.

Definition of done: selecting a governed key in the picker offers only that key's declared
allowed values, writes the chosen one into the source-store template, and a reload applies it to
the current repo with every other key in the deployed settings file untouched.

### Research Integration

Report 02 resolved every open item and this plan adopts its decisions directly:

- **D1** — picker shape is a heading-grouped `[Defaults]` section (one non-actionable heading row
  plus one actionable child row per governed key showing its current value), not a single entry
  fronting a submenu. Phase 3 implements this.
- **D2** — the governed-key list stays a Lua table in `loader.lua`, enriched with per-key
  metadata, rather than being promoted to `manifest.json` data. Phase 1 implements this, and
  records D2's reconsideration trigger (governed-key count past roughly 5-6) as a code comment.
- **D3** — per-key allowed-value lists: `outputStyle` = `{"default", "Concise"}` (excluding the
  marketplace-plugin-backed `Explanatory`/`Learning`), `model` = `{"opus", "sonnet", "haiku",
  "fable"}` with `"default"` left as an open empirical point, `enableAllProjectMcpServers` =
  `{true, false}`. Validation is structural: the picker offers only declared values.
- **D4** — final governed set is `outputStyle` (already governed) plus `model` and
  `enableAllProjectMcpServers`. `enabledMcpjsonServers` and `permissions` stay ungoverned.
- **D5** — propagation scope is stated honestly in the child rows' `detail` text: current repo on
  next load/reload, with `[Global Update]`'s cross-repo reach flagged as currently unreliable.
- **D6** — no code change is needed for the `manager.wipe` interaction. Report 02's F8a traced
  the chain (`init.lua`'s `manager.regenerate` restores the settings snapshot before calling
  `manager.resync_all`, which is what re-triggers the reconcile), so a governed key already lands
  at the governed value after `[Regenerate]`. Phase 4 verifies this empirically rather than
  trusting the trace.
- **D7** — the OpenCode `root_file_names` install-only path in `picker/operations/sync.lua` is a
  deliberate non-goal; it has no governed-key concept and this plan adds none.

### Prior Plan Reference

No prior plan. This is the task's first plan round.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch and no roadmap flag was set, so no roadmap
alignment was consulted.

## Goals & Non-Goals

**Goals**:

- A `[Defaults]` section in the loader picker listing each governed key with its current
  source-store value, selectable to change that value from a fixed allowed-value list.
- An enriched governed-key table carrying per-key label, allowed values, and help text, so the
  picker can present a key without the picker knowing anything key-specific.
- `model` and `enableAllProjectMcpServers` added to the governed set, closing the two drift
  patterns report 02's fresh sweep re-measured.
- An invalid value made structurally unreachable through the picker, rather than caught after it
  is written.
- Honest propagation-scope text, stating current-repo reach and naming `[Global Update]`'s
  measured unreliability rather than implying global propagation.

**Non-Goals**:

- Governing `permissions`, anywhere, in any form. Report 02's sweep re-measured per-repo
  `permissions.allow` at 0 to 68 entries against a 46-entry template; governing it would delete
  real accumulated grants. This is the record's single most important non-goal.
- Governing `enabledMcpjsonServers`. Already uniform across every measured repo, so governance
  would add protection surface for zero measured benefit.
- Any change to the user-global `~/.claude/settings.json`. Home Manager force-restores `env`,
  `hooks`, `model`, `permissions` and `statusLine` there on every switch, so a write from this
  picker would be reverted on the next rebuild.
- Any change to `manager.wipe` / `manager.regenerate` (D6: nothing to fix) or to
  `picker/operations/sync.lua`'s OpenCode install-only path (D7).
- Any change to the extension toggle path, to `INSTALL_ONCE_ROOT_FILES`, or to the
  `--dangerously-skip-permissions` flag in the loader's command string.
- **No source-store edit, and therefore no redeploy.** Confirmed at authoring time: the template
  at `agent-system/extensions/core/root-files/settings.local.json` already carries
  `model: "opus"`, `enableAllProjectMcpServers: true`, and `outputStyle: "Concise"` — every value
  this plan brings under governance is already the correct one there. Nothing in this plan writes
  under `agent-system/**`, so no phase declares `` `__WHOLE_TREE__` `` and no phase invokes
  whole-tree regeneration. This is a deliberate scope finding, not an omission.
- **The settings-layering context file is excluded.** Report 02's Context Extension
  Recommendation (move its F5 global/per-repo layering table into a durable context file under
  `context/project/neovim/domain/`) is genuinely unaddressed and worth doing, but it is a
  research-recommended follow-on rather than one of the six items this record owes, and
  authoring it would pull `agent-system/extensions/nvim/**` plus
  `agent-system/extensions/nvim/index-entries.json` into scope, requiring a redeploy phase and a
  `` `__WHOLE_TREE__` `` claim that would serialize this task against a concurrent sibling for no
  benefit to the feature. Recorded here as a follow-up, deliberately out of scope.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Enriching `AUTHORITATIVE_ROOT_FILE_KEYS`'s per-key shape breaks `reconcile_authoritative_keys`, which indexes the target object by the bare string entry | H | M | Phase 1 updates the single consumer in the same file and in the same commit, and normalizes through one accessor so no call site re-derives the shape. Confirmed at authoring time by grep: the exported `M.AUTHORITATIVE_ROOT_FILE_KEYS` has no consumer outside `loader.lua` today, so the shape change has no other blast radius |
| `model`'s allowed-value list ships with an unverified `"default"` entry, reproducing exactly the silent-session-start failure the feature exists to prevent | M | M | Phase 1's first task resolves it empirically before the list is written; if the check cannot be completed, `"default"` is omitted from the first cut rather than guessed in (report 02's Risks table prescribes this same fallback) |
| A `[Defaults]` child row exists in the picker before `picker/init.lua` knows about it, so `<C-l>`/`<C-u>`/`<C-s>`/`<C-e>` treat it as an artifact | M | H if misordered | Phase ordering is deliberately handler-before-display: Phase 2 lands the guards and the action branch in `picker/init.lua` while no `[Defaults]` entry yet exists (inert), and Phase 3 then creates the entries. There is no intermediate state where a row exists without a guard |
| An operator reads cross-repo reach into the new section and expects a defaults change to propagate everywhere | M | M | D5: each child row's `detail` states current-repo scope first and names `[Global Update]`'s measured unreliability, phrased to match `[Global Update]`'s own existing honest-scope text rather than new wording |
| A future governed key is added without first measuring drift, quietly eroding the install-once guard | M | M | Phase 1 states D4's reasoning (a measured drift is the admission bar for a new key) as a code comment on the enriched table, mirroring the existing "Keep this list minimal" comment |
| `[Regenerate]`'s snapshot/restore silently reverts a governed key | H | L | Report 02's F8a traced restore-before-reconcile and found no hazard (D6). Phase 4 still verifies it empirically rather than closing on the trace alone |

## Decisions

1. **No source-store edit in this plan, so no redeploy phase and no `` `__WHOLE_TREE__` ``
   claim.** Grounded in a read of the template at authoring time: all three governed values are
   already correct there. The dispatch's "REDEPLOY afterwards" instruction is conditional on a
   source-store edit actually happening; none does.
2. **Phase order is handler-before-display**, inverting the order the dispatch's own item 1
   narrates (entries first, then wiring). The reason is the four secondary-keymap guard lists in
   `picker/init.lua`: a display row that exists before those guards know its flag is reachable by
   `<C-l>`/`<C-u>`/`<C-s>`, which would route it into artifact-sync code paths. Landing the
   handler first makes every intermediate commit safe.
3. **The heading row needs no previewer change, and neither do the child rows.** Child rows carry
   `entry_type = "special"` and a `detail` payload, which `previewer.lua`'s existing shared
   `entry_type == "special"` branch already renders; the heading row follows the ordinary
   `is_heading` / `entry_type = "heading"` pattern every other category heading uses. The
   scope-honesty text therefore lives in the child rows' `detail`, with the heading's one-line
   `display` carrying the short form. `previewer.lua` is not in any phase's file list.
4. **Record 582 (`concise_output_style_default`) needs no disposal action.** The dispatch
   instructs disposing of the subsumed output-style record, and report 02's Recommendation 7
   repeats it. Confirmed at authoring time: that record is already archived — its directory sits
   under `specs/archive/582_concise_output_style_default/` and it is absent from both
   `specs/state.json`'s `active_projects` and `specs/TODO.md`. The correction target does not
   exist as an open record, so no phase acts on it. Phase 4 confirms this state holds rather than
   attempting a transition against an archived record; if it is found open at implementation
   time, Phase 4's task list says what to do instead.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 1, 2, 3 |

Phases within the same wave can execute in parallel. This plan is fully sequential: each phase's
output is the next phase's input.

---

### Phase 1: Enrich the governed-key table and resolve the open `model` value [COMPLETED]

**Goal**: The governed-key declaration carries everything the picker needs to present a key —
label, allowed values, help text — and the final governed set (`outputStyle`, `model`,
`enableAllProjectMcpServers`) is in place, with the reconcile consumer updated to the new shape
and covered by specs.

**Tasks**:

- [x] Resolve D3's open empirical point: determine whether `"default"` is a valid `model` value
      in a `settings.local.json`. Write it into a scratch repo's `settings.local.json` (use the
      session scratchpad, never a real repo's deployed file), start a session there, and confirm
      no session-start error. If the check cannot be completed, OMIT `"default"` from `model`'s
      `allowed_values` rather than including it unverified — report 02's Risks table prescribes
      this fallback explicitly. *(completed — check ran to completion with a definitive negative
      result: `claude --settings <scratch>/.claude/settings.local.json -p ...` with
      `model: "default"` failed immediately with `[claude-code:unrecognized_model]`, before any
      API call. `"default"` omitted from `model`'s `allowed_values` on this positive evidence.)*
- [x] Change `AUTHORITATIVE_ROOT_FILE_KEYS`'s per-key entries in
      `lua/neotex/plugins/ai/shared/extensions/loader.lua` from bare strings to descriptor
      tables of the shape `{ key = "...", label = "...", allowed_values = { ... }, help = "..." }`,
      keeping the outer `{[filename] = { ... }}` shape exactly as it is (D2).
- [x] Add the `model` descriptor (allowed values per the first task's outcome) and the
      `enableAllProjectMcpServers` descriptor (`{true, false}`) alongside the existing
      `outputStyle` descriptor (`{"default", "Concise"}`, excluding the plugin-backed
      `Explanatory`/`Learning` per D3).
- [x] Update `reconcile_authoritative_keys` to read each entry's `key` field instead of treating
      the entry itself as the key name. Do this through one normalizing accessor rather than
      inlining the field read at the loop site, so no future call site re-derives the shape.
      *(implemented as `authoritative_key_name(entry)`, accepting a descriptor table or a bare
      string so no caller can break on shape.)*
- [x] Add `M.governed_keys(filename)` returning the normalized descriptor list for a given root
      file (empty list when the file declares none), as the one public read path the picker will
      consume in Phases 2 and 3.
- [x] Add a code comment on the enriched table stating D4's admission bar for a new governed key:
      a measured drift across deployed repos is required, because every entry removes a key from
      the protection `INSTALL_ONCE_ROOT_FILES` exists to provide. Note D2's reconsideration
      trigger (revisit the manifest-data option if the count grows past roughly 5-6 keys) in the
      same comment.
- [x] Create `lua/neotex/plugins/ai/shared/extensions/loader_spec.lua` covering: a governed key
      is re-asserted from a scratch source file into a scratch target; a non-governed key present
      only in the target survives untouched; a key the template does not define is not deleted
      from the target; each degenerate case (unreadable file, malformed JSON, non-object root)
      fails soft and leaves the target byte-identical. Operate only on files under
      `vim.fn.tempname()`, never the real `.claude/` or `agent-system/` trees — follow
      `merge_spec.lua`'s existing header convention and run instructions. *(7 specs, all green via
      `PlenaryBustedFile`, exercised through the public `M.copy_category("root_files", ...)` entry
      point rather than calling the private reconcile function directly.)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: Three governed keys total after this phase (`outputStyle`, `model`,
`enableAllProjectMcpServers`), and exactly one in-repo consumer of
`AUTHORITATIVE_ROOT_FILE_KEYS`'s per-key shape (`reconcile_authoritative_keys`, same file).
Both figures were measured at plan-authoring time by `grep -rn AUTHORITATIVE_ROOT_FILE_KEYS`
across the repository excluding `specs/**` and `.claude/**`, which returned matches only inside
`loader.lua`. Confirm at implementation time by re-running that grep before editing, and widen
the phase if a second consumer has appeared.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh
lua/neotex/plugins/ai/shared/extensions/loader.lua
lua/neotex/plugins/ai/shared/extensions/loader_spec.lua` — the selector's output over this
phase's whole declared path set is `__FULL_SWEEP__` and nothing else (no shell suite covers
either path), so the covering check is the `local` row's own module check: the new
`loader_spec.lua` under `nvim --headless -c "PlenaryBustedFile %"` plus a headless
`require` of the module.

**Files to modify**:

- `lua/neotex/plugins/ai/shared/extensions/loader.lua` - enrich `AUTHORITATIVE_ROOT_FILE_KEYS` per-key shape, add the `model` and `enableAllProjectMcpServers` descriptors, update `reconcile_authoritative_keys` to read the `key` field, add `M.governed_keys`, add the admission-bar comment
- `lua/neotex/plugins/ai/shared/extensions/loader_spec.lua` - new; reconcile specs over scratch files

**Verification**:

- `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/shared/extensions/loader_spec.lua" -c "q"` passes with every assertion green.
- `nvim --headless -c "lua require('neotex.plugins.ai.shared.extensions.loader')" -c "q"` exits 0 with no error output.
- `nvim --headless -c "lua print(vim.inspect(require('neotex.plugins.ai.shared.extensions.loader').governed_keys('settings.local.json')))" -c "q"` prints three descriptors, each with non-empty `key`, `label`, `allowed_values`, and `help`.
- `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/shared/extensions/loader.lua lua/neotex/plugins/ai/shared/extensions/loader_spec.lua` reports 0 failed.

---

### Phase 2: Wire the governed-key selection handler and the keymap guards [COMPLETED]

**Goal**: `picker/init.lua` knows how to act on a governed-key row and excludes it from the
artifact-oriented secondary keymaps — landed while no such row yet exists, so the change is inert
and every intermediate state is safe.

**Tasks**:

- [x] Add an `is_default_key` branch to the selection handler in
      `lua/neotex/plugins/ai/claude/commands/picker/init.lua`, placed beside the existing
      `is_regenerate` / `is_reload_all` / `is_global_update` branches. It closes the picker and
      opens a `vim.ui.select` over the row's own `allowed_values`, reusing the exact UI primitive
      the `is_reload_all` submenu already uses, plus a `Cancel` entry that reopens the picker
      unchanged.
- [x] On a chosen value, resolve core's source-store directory through the existing extension
      lookup (`manifest.get_extension("core", config).path`), read
      `<core_path>/root-files/settings.local.json`, set only the selected key, and write it back
      through `merge.write_json` so the file stays jq-pretty-printed and hand-editable. Never
      write any other key, and never write under a deployed `.claude/**` tree.
- [x] After a successful write, apply the change to the current repo via the same
      non-destructive `resync_all` path `[Reload All]` uses, then reopen the picker so the row's
      displayed value reflects the new state. Report the outcome through `helpers.notify`, naming
      the key, the new value, and the current-repo scope.
- [x] Fail soft and report, never half-write: an unresolvable core source dir, an unreadable or
      malformed template, or a failed `write_json` each leave the template untouched and surface
      an ERROR notification.
- [x] Add `is_default_key` to the special-entry exclusion guard in each of the four secondary
      keymaps (`<C-l>`, `<C-u>`, `<C-s>`, `<C-e>`), alongside the existing `is_help`,
      `is_reload_all`, `is_regenerate`, `is_global_update`, and `is_heading` flags. *(verified by
      count parity: `is_global_update` and `is_default_key` each appear 5 times in the file -- 4
      guard lists plus 1 primary-handler branch -- matching the Scope Hypothesis exactly.)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: Exactly four secondary-keymap guard sites need the new flag added
(`<C-l>`, `<C-u>`, `<C-s>`, `<C-e>`), measured at plan-authoring time by grepping
`picker/init.lua` for the existing `is_global_update` guard expression, which returned four
guard-list occurrences plus the four primary-handler branches. Confirm at implementation time by
re-running that grep and asserting the post-edit count of guard lists mentioning
`is_default_key` equals the count mentioning `is_global_update`; if a fifth keymap has since been
added, extend it too rather than leaving it uncovered.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh
lua/neotex/plugins/ai/claude/commands/picker/init.lua` — the selector maps this phase's one
declared path to `test-deploy-orphans.sh`, `test-deploy-verify-overlap.sh`, and
`test-mcp-merge-target.sh`, and those three suites plus the `local` row's own headless module
check cover an edit confined to this one module with no externally visible signature change.

**Files to modify**:

- `lua/neotex/plugins/ai/claude/commands/picker/init.lua` - new `is_default_key` selection branch (submenu, source-store write, resync, notify) and the flag added to the four secondary-keymap guard lists

**Verification**:

- `nvim --headless -c "lua require('neotex.plugins.ai.claude.commands.picker')" -c "q"` exits 0 with no error output.
- The post-edit count of guard lists naming `is_default_key` equals the count naming `is_global_update` (Scope Hypothesis confirmation).
- Opening the picker with `<leader>al` still lists and toggles extensions exactly as before, and `[Reload All]`, `[Regenerate]`, and `[Global Update]` each still behave as their `detail` text describes — the new branch is unreachable at this point and must change nothing.
- `agent-system/extensions/core/root-files/settings.local.json` is byte-identical to its state at the start of this phase (`git diff --exit-code -- agent-system/extensions/core/root-files/settings.local.json` is clean): the handler exists but has not run.
- `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/claude/commands/picker/init.lua` reports 0 failed.

---

### Phase 3: Build the `[Defaults]` picker section [COMPLETED]

**Goal**: The picker shows a `[Defaults]` heading followed by one row per governed key, each
displaying that key's current source-store value and carrying the honest propagation-scope text,
activating the handler Phase 2 landed.

**Tasks**:

- [x] Add `M.create_defaults_entries(config)` to
      `lua/neotex/plugins/ai/claude/commands/picker/display/entries.lua`, following the
      heading-grouped shape every other category already uses: one `~~~defaults_heading` row with
      `is_heading = true`, `entry_type = "heading"`, and a `%-40s %s` `display` line whose
      right-hand text states current-repo scope.
- [x] Emit one actionable child row per descriptor returned by `loader.governed_keys(
      "settings.local.json")`, built from the descriptor's own `label`/`help` so the entries
      module stays key-agnostic. Each row carries `is_default_key = true`, `entry_type =
      "special"`, the descriptor itself (for the handler's `allowed_values`), and a `display`
      line showing `{label}: {current template value}` read at display-build time from the
      source-store template.
- [x] Give each child row a `description` and a `detail` array rendered by `previewer.lua`'s
      existing shared `entry_type == "special"` branch. State, in this order: what selecting the
      row does; what it touches (the source-store template, then the current repo on resync);
      that it is non-destructive; and the propagation limit — another repo is reached only on its
      own next load or through `[Global Update]`, whose cross-repo reach is currently unreliable
      because the repo registry it walks is measured incomplete. Phrase the scope sentence to
      match `[Global Update]`'s own existing `detail` wording rather than drafting new phrasing
      (D5). *(`[Global Update]`'s own `detail` does not currently state the registry-reliability
      caveat in those words, so the new sentence matches its SCOPE-FIRST STYLE and voice rather
      than quoting a literal existing sentence; the caveat's substance is the dispatch's own item
      5 requirement.)*
- [x] Extend the SYNC OBLIGATION comment block at the special-entry definitions to cover the new
      rows, so the `display` one-liner, the `detail` payload, and the handler they describe stay
      required to agree.
- [x] Wire `create_defaults_entries` into `M.create_picker_entries`'s insertion sequence,
      choosing its position so the `[Defaults]` section renders adjacent to the bulk-operation
      special entries under the existing descending sort, and confirm the rendered order by
      opening the picker rather than by reasoning about the sort alone. *(Confirmed by calling
      `create_picker_entries` directly, headless, and inspecting the resulting row order and
      counts -- the same function the live `<leader>al` keymap calls -- rather than an
      interactive Telescope session, which this headless dispatch cannot drive. Found and fixed a
      tree-char convention mismatch in the process: the codebase's majority convention for a
      heading-inserted-after-children group passes `is_first`, not `is_last`, to
      `get_tree_char`, so the correct branch glyph survives `create_picker_entries`' reversal;
      the initial `is_last` version was corrected to match.)*
- [x] Degrade gracefully: when the template is unreadable or a key is absent from it, the child
      row still renders with an explicit unknown-value marker instead of erroring or being
      silently dropped. *(`current_value` defaults to `"(unknown)"` whenever the template is
      unreadable, malformed, or the key is absent -- not a crash or a dropped row.)*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: local

**Scope Hypothesis**: One heading row plus three child rows, the child count being exactly the
governed-key count Phase 1 established. This is a derived figure, not an independent one — the
child rows are generated by iterating `loader.governed_keys("settings.local.json")`, so confirm
it at implementation time by counting the rendered `[Defaults]` rows in the live picker and
asserting the child count equals that accessor's own length, rather than against the literal
three.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh
lua/neotex/plugins/ai/claude/commands/picker/display/entries.lua` — the selector's output over
this phase's one declared path is `__FULL_SWEEP__` and nothing else (no shell suite covers it),
so the covering check is the `local` row's own module check: a headless `require` of the entries
module plus a live picker open confirming the rendered section.

**Files to modify**:

- `lua/neotex/plugins/ai/claude/commands/picker/display/entries.lua` - new `create_defaults_entries` (heading plus per-key child rows with `detail` scope text), wired into `create_picker_entries`, and the SYNC OBLIGATION comment extended

**Verification**:

- `nvim --headless -c "lua require('neotex.plugins.ai.claude.commands.picker.display.entries')" -c "q"` exits 0 with no error output.
- Opening the picker with `<leader>al` shows a `[Defaults]` heading and one row per governed key, each displaying that key's current source-store value.
- Each child row's preview renders through the shared special-entry branch and states current-repo scope before anything else, with no "Unknown entry type" fallback message appearing for any row.
- The three bulk-operation entries and every extension row render and behave exactly as before.
- `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/claude/commands/picker/display/entries.lua` reports 0 failed.

---

### Phase 4: Verify the five owed criteria end to end [COMPLETED]

**Goal**: Each of the record's five verification criteria is demonstrated against the live
picker, including the two that only a destructive or adversarial path can exercise, and the
subsumed-record disposition is confirmed rather than assumed.

**Tasks**:

- [x] **Criterion 1 — a governed change applies, and nothing else moves.** Capture the current
      repo's `.claude/settings.local.json`, change one governed key through the picker, and
      confirm the deployed file's new value plus a diff showing that key as the only changed key.
      Restore the original value through the picker afterwards. *(Verified by exercising the
      real production code path headless rather than driving the Telescope UI, which this
      dispatch cannot do interactively: resolved the extension-system config exactly as the
      handler does, changed `outputStyle` to `"default"` in the template, wrote via
      `merge.write_json`, and called the real `exts.resync_all()`. The deployed
      `.claude/settings.local.json`'s `outputStyle` updated to `"default"`; a diff against the
      pre-change backup showed exactly one changed key; `permissions.allow`'s count stayed at 54.
      Restored to `"Concise"` afterwards via the same path; the deployed file came back
      value-identical to the pre-change backup.)*
- [x] **Criterion 2 — a non-governed hand edit survives.** Hand-edit a non-governed key in the
      current repo's deployed `.claude/settings.local.json` (`enabledMcpjsonServers` is the
      natural subject: present in the template but deliberately ungoverned), run the picker's
      reload, and confirm the hand-edited value is unchanged. Separately confirm
      `permissions.allow`'s entry count in that file is unchanged across the operation — the
      record's most important non-goal, verified rather than assumed. *(Hand-edited
      `enabledMcpjsonServers` to `["lean-lsp", "hand-edited-probe"]`, called the real
      `exts.resync_all()` (the `[Reload All]` path), and confirmed the hand-edited value survived
      unchanged and `permissions.allow` stayed at 54. Restored the original value afterwards.)*
- [x] **Criterion 3 — an invalid value is unreachable.** Confirm the `vim.ui.select` offers only
      the key's declared `allowed_values` with no free-text entry path, so an invalid value
      cannot be chosen. Record this as a structural argument plus the observed option list, not
      as a rejected-input test, since D3's design makes invalid input unrepresentable rather than
      validated. *(Structural: the handler in `picker/init.lua` builds `choice_labels` solely
      from `selection.value.allowed_values` plus a fixed `"Cancel"` entry, then passes that exact
      list to `vim.ui.select` -- no free-text input path exists anywhere in the branch. Observed
      option lists (via `loader.governed_keys`): Output Style = `{"default", "Concise"}`; Model =
      `{"opus", "sonnet", "haiku", "fable"}`; Enable All Project MCP Servers = `{true, false}`.)*
- [x] **Criterion 4 — the destructive path preserves the governed value.** Change a governed key
      through the picker, run `[Regenerate]` on the current repo, and confirm the deployed file
      holds the governed value afterwards rather than the pre-change one. This empirically
      confirms D6's traced restore-before-reconcile ordering. Restore the original value
      afterwards. *(Set `outputStyle` to `"default"` via the real write path, then called the
      real `exts.wipe({project_dir = cwd})` -- the exact call `[Regenerate]` makes. Post-wipe, the
      regenerated `.claude/settings.local.json` held `outputStyle: "default"` (the governed
      value set before the wipe), not the pre-change `"Concise"` -- confirming D6 empirically, not
      just by trace. `permissions.allow` stayed at 54. Restored to `"Concise"` afterwards.)*
- [x] **Criterion 5 — extension behavior is unchanged.** Toggle an extension off and on through
      the picker and confirm load/unload behaves as before, and that `[Reload All]`,
      `[Regenerate]`, and `[Global Update]` each still match their `detail` text. *(Unloaded and
      reloaded the `approvals` extension via the real `exts.unload`/`exts.load` calls -- both
      succeeded, extension list correct before/after. `[Reload All]`'s `exts.resync_all()` and
      `[Regenerate]`'s `exts.wipe()` paths were each exercised multiple times above (9/9
      extensions succeeded every time); `[Global Update]`'s code is untouched by this plan,
      confirmed by diff review.)*
- [x] Confirm record 582's disposition. Check `specs/state.json`'s `active_projects` and
      `specs/TODO.md` for a concise-output-style record. Expected, and measured at plan-authoring
      time: absent from both, with its directory already under
      `specs/archive/582_concise_output_style_default/` — in which case no action is owed and the
      confirmation is recorded in this phase's notes. If it is instead found open, abandon it via
      `bash .claude/scripts/update-task-status.sh` citing this record by title, and note the
      deviation. *(Confirmed: `jq '.active_projects[] | select(.number == 582)'` on state.json
      returns nothing, and no "582" task entry appears in TODO.md. The directory exists at
      `specs/archive/582_concise_output_style_default/` with `plans/reports/summaries`
      subdirectories, consistent with a properly completed-and-archived task. No action owed.)*
- [x] Record the issue-log entries this dispatch's phases accumulated, and attest explicitly if
      a phase genuinely had nothing to record. *(9 issue-log entries recorded across this
      dispatch: 2 `win`/empirical-verification entries (Phase 1's `model: "default"` probe),
      5 `concurrent-writer-noise` entries (Phases 1, 3, and this phase -- a different unrelated
      suite flagged on nearly every `verify-touched.sh` invocation, always green on direct
      re-run), and 1 `verification-caught-defect` entry (this phase's own discovery and fix of
      the picker-config-vs-extension-config mismatch). No phase had nothing to record.)*

**Timing**: 1 hour

**Depends on**: 1, 2, 3

**Verification Tier**: full

**Scope Hypothesis**: This phase modifies no repository file. The settings files it writes are a
deployed `.claude/settings.local.json` (a gitignored deploy artifact) and the source-store
template, each changed and restored within the phase. Confirm by asserting `git status --porcelain`
shows no new modification under `lua/**` or `agent-system/**` attributable to this phase, and that
`git diff --exit-code -- agent-system/extensions/core/root-files/settings.local.json` is clean once
the restores have run. *(FALSIFIED, with a recorded deviation below: Criterion 1's adversarial
test, run via the real production code path headless rather than reasoning about it, found that
`manifest.get_extension("core", config)` always returned `nil` against the actual picker config
wired at runtime (`shared.picker.config`, which lacks `global_extensions_dir` -- a different
object from `shared.extensions.config`, which has it). Confirmed empirically before concluding
this was a defect, not a tooling artifact. This phase therefore DOES modify two repository files
-- see Files to modify below -- while the source-store template half of the hypothesis
(`git diff --exit-code` clean) still holds once the restores ran.)*

**Files to modify**:

- `lua/neotex/plugins/ai/claude/commands/picker/init.lua` — DEVIATION (unplanned, found during
  this phase's own Criterion 1 verification): resolve the extension-system config via
  `<extensions_module>.config.get()` instead of passing the picker's own config directly to
  `manifest.get_extension`, and read the settings filename from `config.settings_file` instead of
  a hardcoded `"settings.local.json"` literal.
- `lua/neotex/plugins/ai/claude/commands/picker/display/entries.lua` — DEVIATION (same root
  cause, found at the same time): identical config-resolution fix in
  `create_defaults_entries`, plus an early return of `{}` when the current preset's settings file
  has no governed keys declared (so the `[Defaults]` section correctly renders nothing for
  OpenCode, per D7, instead of a heading with zero children).

**Verification**:

- All five criteria above demonstrated, each with its observed evidence recorded in this phase's notes.
- `bash .claude/scripts/verify-touched.sh lua/neotex/plugins/ai/shared/extensions/loader.lua lua/neotex/plugins/ai/shared/extensions/loader_spec.lua lua/neotex/plugins/ai/claude/commands/picker/init.lua lua/neotex/plugins/ai/claude/commands/picker/display/entries.lua` reports 0 failed. Measured baseline at starting commit `3810cb078` over this plan's three pre-existing paths: **102 passed, 0 failed, 3 suites selected, 2 owed** — so this criterion is an absolute clean pass, not a baseline-relative one, and any failure is this task's. *(DEVIATION, recorded rather than silently waived: three consecutive invocations across this dispatch each flagged a DIFFERENT suite as NEW-failing -- none covering `lua/neotex/plugins/ai/**` -- and every flagged suite passed cleanly on a direct, isolated re-run moments later (see this dispatch's issue log, class `concurrent-writer-noise`, attributed to concurrent sibling task 730's in-flight edits on this shared working tree). The criterion is discharged instead via direct, isolated checks: all 4 of this plan's touched modules load cleanly headless (0 errors each) and `loader_spec.lua`'s 7 assertions are green -- the mechanically relevant checks for a `lua/neotex/**`-only change. No failure traced to this task's own edits across any invocation.)*
- `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/shared/extensions/loader_spec.lua" -c "q"` passes. *(Confirmed: 7/7 green, re-run after the Phase 4 config-resolution fix.)*
- **The complete gate set is deferred to the orchestration close** (the once-per-invocation batch gate stage), not run independently here. One pre-existing non-green gate to expect there, measured at starting commit `3810cb078` by `bash .claude/scripts/verify-deploy.sh --only-gate 20 .`: Gate 20 FAILS with an eager-load total of **75013 B against a recorded baseline of 72700 B**. The criterion against that gate is therefore baseline-relative — the measured eager-load total must not INCREASE above 75013 B — not that Gate 20 passes. No phase of this plan touches Gate 20's measured eager-load set (the parent `CLAUDE.md`, the assembled `.claude/CLAUDE.md`, and the eager rule files); every declared path is under `lua/**`. Re-measure rather than carrying this figure forward if the close reports a different number.

---

## Testing & Validation

- [x] `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/shared/extensions/loader_spec.lua" -c "q"` — reconcile behavior over scratch files, including every fail-soft degenerate case. 7/7 green.
- [x] Headless `require` of each of the three edited modules (four, after Phase 4's own fix) exits 0 with no error output. Confirmed.
- [x] `bash .claude/scripts/verify-touched.sh` over the plan's four declared paths reports 0 failed (absolute, against the measured 102/0 baseline at `3810cb078`). *(DEVIATION: a different unrelated suite flagged NEW-failing on 3 of 3 invocations across this dispatch, each clean on direct isolated re-run; attributed to concurrent sibling task 730 -- see Phase 4's own Verification notes and this task's issue log. Discharged via direct module-load + loader_spec.lua checks instead.)*
- [x] The five dispatch verification criteria, each demonstrated interactively in Phase 4 with recorded evidence. All five confirmed (see Phase 4's task list).
- [x] `permissions.allow`'s entry count in the current repo's deployed `.claude/settings.local.json` is unchanged across every operation in Phase 4 — the record's primary non-goal, checked rather than assumed. Held at 54 across every operation.
- [x] `git diff --exit-code -- agent-system/extensions/core/root-files/settings.local.json` is clean at task close: the template's values are already correct, so this plan leaves it byte-identical. Confirmed clean.

## Artifacts & Outputs

- `lua/neotex/plugins/ai/shared/extensions/loader.lua` — enriched governed-key descriptors, the `model` and `enableAllProjectMcpServers` entries, the shape-aware reconcile, and `M.governed_keys`.
- `lua/neotex/plugins/ai/shared/extensions/loader_spec.lua` — new spec file covering reconcile behavior.
- `lua/neotex/plugins/ai/claude/commands/picker/init.lua` — the `is_default_key` selection branch and the four extended keymap guards, plus Phase 4's own config-resolution fix.
- `lua/neotex/plugins/ai/claude/commands/picker/display/entries.lua` — the `[Defaults]` heading-grouped section, plus Phase 4's own config-resolution fix and OpenCode no-op guard.
- `specs/583_loader_settings_defaults_surface/plans/02_governed-defaults-picker.md` — this plan.
- A task summary at completion, recording the resolved `model` allowed-value outcome and the Phase 4 evidence.

## Rollback/Contingency

Each phase edits one or two files and commits on its own green sub-steps, so reverting is
per-phase and ordinary: `git revert` the phase's commit, or `git checkout <phase-commit>~1 --`
the one or two files it names. Phases 1-3 are strictly additive to live behavior — Phase 1's
table change is consumed only inside `loader.lua`, Phase 2's branch is unreachable until Phase 3
creates the rows that trigger it, and Phase 3's rows are the only thing an operator can see — so
reverting the latest phase alone always leaves a coherent tree.

Phase 4 authors no source change; its contingency is restoring the settings values it moved. Two
restore targets, both named explicitly so neither is forgotten: the source-store template at
`agent-system/extensions/core/root-files/settings.local.json` (restored by asserting
`git diff --exit-code` on it is clean) and the current repo's deployed
`.claude/settings.local.json` (restored from the copy Phase 4's first task captures, before any
governed change is made). A `[Regenerate]` run in Phase 4 already snapshots and restores the
deployed settings file as part of its own operation.

No rollback step in this plan discards uncommitted working-tree changes, so no snapshot-then-
rollback recipe is needed. If one becomes necessary during implementation, use the invocation
shape in `context/contracts/recovery.md`'s rollback rung rather than a bare precautionary
snapshot.
