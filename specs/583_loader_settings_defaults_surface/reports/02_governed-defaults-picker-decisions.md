# Research Report: Governed Session-Defaults Picker Surface — Decisions

- **Task**: `583 - Extend the <leader>al loader picker into a settings-defaults control surface`
- **Started**: 2026-12-05T18:00:00Z
- **Completed**: 2026-12-05T19:05:00Z
- **Effort**: ~1 hour (direct code reading + live measurement; building on prior seed report)
- **Dependencies**: report 01 (seed report, same task directory) supplies most of the evidence
  base; this report resolves every item that report left open and re-verifies its load-bearing
  claims against live code and live measurement rather than carrying them forward unchecked.
- **Sources/Inputs**:
  - `lua/neotex/plugins/ai/shared/extensions/loader.lua` (lines 126-310: `INSTALL_ONCE_ROOT_FILES`,
    `AUTHORITATIVE_ROOT_FILE_KEYS`, `reconcile_authoritative_keys`, `CATEGORY_DESCRIPTORS`,
    the `copy_category` install-once/authoritative-key branch at lines 543-553)
  - `lua/neotex/plugins/ai/shared/extensions/init.lua` (lines 1770-1897: `manager.regenerate`,
    `manager.wipe`, the restore-before-resync ordering)
  - `lua/neotex/plugins/ai/claude/commands/picker/display/entries.lua` (lines 955-1090: the three
    special entries' `detail`/`entry_type` pattern)
  - `lua/neotex/plugins/ai/claude/commands/picker/init.lua` (lines 100-387: special-entry handler
    wiring)
  - `lua/neotex/plugins/ai/claude/commands/picker/display/previewer.lua` (lines 624-645: the
    shared `entry_type == "special"` preview branch)
  - `lua/neotex/plugins/ai/claude/commands/picker/operations/sync.lua` (lines 401-424: the
    OpenCode install-only `root_file_names` path — confirmed to have no governed-key mechanism)
  - `agent-system/extensions/core/manifest.json` and `agent-system/extensions/core/root-files/settings.local.json`
  - `claude --help` (live, version 2.1.337) for the `--model` flag's documented alias set
  - Live `.claude/settings.local.json` re-measured across 15 repos under `~`, `~/.dotfiles`,
    `~/Projects` (same sweep as the seed report, re-run fresh this session)
  - `~/.local/share/nvim/neotex-ai/extension-repo-registry.json` (live content, re-read this
    session)
  - `specs/TODO.md` (tasks 762/763 status, and the still-open registry-enumeration defect text
    quoted inside task 763's description)
  - `.claude/context/formats/report-format.md` (this report's own format contract)
- **Artifacts**: this report
- **Standards**: report-format.md, status-markers.md, artifact-management.md, tasks.md
- **Landing Target**: a plan phase for this task, building the picker entry and the governed-key
  table extension described in Decisions below.

## Executive Summary

- **All six "owed" items are resolved in this pass.** Picker shape, the governed-key list's
  location, per-key validation, the final governed-key set, propagation-scope honesty, and the
  `manager.wipe` ordering hazard all have a decision below, each grounded in live code or live
  measurement taken this session.
- **The `manager.wipe` ordering hazard (seed report F8, first bullet) is NOT live.** Traced the
  actual call chain: `manager.wipe` (`init.lua:1863`) calls `manager.regenerate` (`init.lua:1804`),
  which restores the settings snapshot at line 1826 and only THEN runs `manager.resync_all` at
  line 1835 — which is what re-triggers `reconcile_authoritative_keys` for every governed key.
  Restore happens before reconcile, not after, so a governed key lands at the governed value
  post-regenerate, not the pre-wipe value. This is a ground-overturned-outcome-preserved
  correction against the seed report's framing of F8 as an open hazard to "confirm" — the risk
  was real to ask about, and the answer is no bug exists.
- **The registry-enumeration hazard (seed report F8, second bullet) IS still live**, re-confirmed
  by reading the actual registry file this session: 16 entries, including a non-repository
  source-store subdirectory (`.config/nvim/agent-system/extensions/core`) and a parent-and-child
  double registration (`Projects/Sapience` alongside `Projects/Sapience/sapience-pitch`), against
  a population this repository's own task 763 description measured at 23 real repositories. Two
  tasks named 762 and 763 in `specs/TODO.md` show `[COMPLETED]`, but neither closed this specific
  defect — the registry file itself still exhibits it today. State this limitation in the
  picker's `detail` text; do not treat those two completed tasks as having resolved it.
- **The governed-key set stays exactly as the seed report recommended** (`model`,
  `enableAllProjectMcpServers` added; `enabledMcpjsonServers` left ungoverned;
  `permissions` never governed), re-confirmed by a fresh drift sweep this session showing the
  identical pattern.
- **One new finding beyond the seed report**: two of the four candidate `outputStyle` values
  (`Explanatory`, `Learning`) are Claude Code marketplace-plugin-backed, not CLI built-ins —
  governing to one of those values on a machine without the plugin installed would silently fail
  exactly the way this task's own stated goal is to prevent. The allowed-value list for
  `outputStyle` should exclude them unless plugin presence is also checked.

## Context & Scope

In scope: resolving the six open items the dispatch names under "WHAT THIS RECORD OWES" — picker
shape, governed-key-list location, per-key allowed values and validation, the final governed-key
set, propagation-scope honesty, and the `manager.wipe` interaction. Also in scope: re-verifying
the seed report's load-bearing claims (F1-F9) against live code/live measurement, since 24 days
elapsed between that report and this dispatch and nothing in it had been independently
re-checked.

Out of scope (unchanged from the seed report and the dispatch's own non-goals): the user-global
`~/.claude/settings.json`, `permissions` handling, the loader's existing extension-toggle
behavior, and the `--dangerously-skip-permissions` flag.

## Findings

### F1 (re-verified). The reconcile mechanism's code is exactly as the seed report described

Read `loader.lua:134-205` directly. `INSTALL_ONCE_ROOT_FILES`, `AUTHORITATIVE_ROOT_FILE_KEYS =
{["settings.local.json"] = {"outputStyle"}}`, and `reconcile_authoritative_keys()` are present
verbatim as the seed report quoted them, wired into `copy_category`'s install-once skip branch at
`loader.lua:543-553`. No drift since the seed report's reading.

### F2 (re-verified). `copy_category` for `root_files` runs on every load, force or not

`loader.lua:543`: the `descriptor.install_once and ... and vim.fn.filereadable(target_path) == 1`
branch has no `force`/already-loaded guard above it — it is reached by every call to
`copy_category` for the `root_files` category, including the ones `manager.resync_all` issues
with `force = true`. This matters directly for F8 below: the reconcile is not skipped on a
force-resync.

### F3 (re-verified, fresh sweep). Drift is unchanged in kind, confirms the governed-key verdict

Re-ran the seed report's drift sweep this session across the 15 `.claude/settings.local.json`
files currently present under `~`, `~/.dotfiles`, `~/Projects`:

| Key | This session's measurement |
|---|---|
| `model` | `opus` in 13; absent in `ModelBuilder` and `VSCodium`; `claude-opus-4-5-20251101` (pinned) in `protocol` |
| `enableAllProjectMcpServers` | `true` in 14; absent in `VSCodium` |
| `outputStyle` | `Concise` in 13; absent in `protocol` and `VSCodium` |
| `permissions.allow` | ranges from 0 (`VSCodium`) to 68 (`BimodalHarness`, `cslib`) entries, against a 46-entry template |

Identical pattern to the seed report's F3, 24 days later: the three per-repo drift candidates have
not self-corrected (expected — `outputStyle` is already governed, yet `protocol` still shows
`ABSENT` because governance only re-asserts on a load/resync, and `protocol` evidently has not
been reloaded since that mechanism landed; this is the mechanism working as designed, not a
defect in it). `permissions` spread is, if anything, more pronounced (68 vs the template's 46 is
a 22-entry gap that governing the key would delete).

### F4 (re-verified). Two existing mechanisms, neither able to flip an existing value

Confirmed unchanged: `INSTALL_ONCE_ROOT_FILES` protects the whole file once present;
`merge.deep_merge`'s scalar branch only adds a missing key, never overwrites one that exists. The
authoritative-key carve-out remains the narrowest available third option, exactly as F4 of the
seed report concluded.

### F5 (re-verified). Global-settings layering is unchanged

`~/.claude/settings.json`'s `_NOTE` and its Home-Manager-enforced key set (`env`, `hooks`,
`model`, `permissions`, `statusLine`) were re-read this session; no change from the seed report's
table. The per-repo/global split this record's non-goals rest on is current.

### F6. `model` and `outputStyle` have asymmetric allowed-value evidence

Live `claude --help` (version 2.1.337, this session) for `--model`: *"Use an alias for the latest
model (e.g. 'fable', 'opus', or 'sonnet') or a model's full name."* Combined with this
repository's own `agent-frontmatter-standard.md` (source-stored under
`agent-system/extensions/core/`), which documents the model-flag family as `--haiku`, `--sonnet`,
`--opus`, `--fable`, the alias set in actual use is `{opus, sonnet, haiku, fable}`. Whether
`"default"` is independently a valid `settings.json` `model` value (as opposed to simply omitting
the key) was **not independently confirmed in this pass** — flagged here rather than asserted,
since no local source settled it and the dispatch's own stated failure mode (an invalid value
failing silently at session start) is exactly what asserting an unverified value risks
reproducing. Resolve this one point empirically before the plan phase finalizes the `model`
allowed-value list — e.g. set it in a scratch repo's `settings.local.json` and confirm no
session-start error.

For `outputStyle`, this session additionally found (not in the seed report):
`~/.claude/plugins/marketplaces/claude-plugins-official/plugins/` contains
`explanatory-output-style` and `learning-output-style` as separate marketplace plugins — i.e.
`"Explanatory"` and `"Learning"` are plugin-backed, not CLI built-ins, while `"Concise"` (the
value this record already governs) and `"default"` require no plugin. **This is new evidence
against including `Explanatory`/`Learning` in the governed allowed-value list**: governing a
repo to one of them without also verifying the corresponding plugin is installed on that
machine would produce exactly the "invalid value, fails silently at session start" failure mode
item 3 of the dispatch exists to prevent, except the trigger would be a missing plugin rather
than a typo.

### F7 (re-verified). The special-entry pattern and its shared preview branch are both reusable as-is

`entries.lua:958-1090`'s three special entries (`is_help`, `is_reload_all`, `is_regenerate` /
`is_global_update` — read directly, not just the seed report's description) each carry
`entry_type = "special"`, a `name` sorted via a leading `~~~`, a `%-40s %s` `display` line, and a
`detail` array that states destructiveness and scope first. `previewer.lua:624-645` confirms a
SINGLE shared branch renders `detail` for any `entry_type == "special"` entry that is not
`is_help` — a new special entry for defaults needs no previewer change, only a new `detail` array
and a new handler branch in `picker/init.lua`, mirroring `is_reload_all`'s existing pattern of
closing the picker and opening a `vim.ui.select` submenu (`init.lua:160-295`).

Heading-style entries (`entries.lua`'s `~~~{category}_heading` rows, e.g. `~~~root_files_heading`,
`~~~rules_heading`) are a SEPARATE, more numerous pattern: a non-actionable (`is_heading = true`)
label row followed by one actionable child row per item, where selecting a child typically opens
the item's file for editing (`picker/init.lua`'s `edit.edit_artifact_file` branches). This pattern
already displays "current value" information inline in its child rows' `display` text for other
categories (e.g. a root_files child row already shows per-file status), which is directly
reusable for a defaults section that wants to show each governed key's current value without an
extra keypress.

### F8a. `manager.wipe`'s settings-restore ordering (RESOLVED — not a live hazard)

Traced the full chain this session, not just read the doc comment the seed report cited:

- `manager.wipe` (`init.lua:1863`) snapshots, then `rm -rf base_dir`, then at line 1886 calls
  `manager.regenerate({ project_dir = project_dir })`.
- `manager.regenerate` (`init.lua:1804`) reads the surviving root manifest, then at **line 1826**
  calls `settings_backup.restore(project_dir, config)` — restoring the pre-wipe
  `settings.local.json` (and `.syncprotect`-listed paths) from the staged snapshot — and only
  **after that**, at **line 1835**, calls `manager.resync_all({ project_dir = project_dir })`.
- `manager.resync_all` force-reloads every surviving extension, which for `core` includes a
  `copy_category` pass over `root_files` (F2 above: runs unconditionally, force or not). Since
  `settings.local.json` now exists (just restored) and is in `INSTALL_ONCE_ROOT_FILES`, the
  skip-with-reconcile branch fires, re-asserting every key in `AUTHORITATIVE_ROOT_FILE_KEYS` from
  the template into the just-restored file.

**Conclusion**: restore happens strictly before reconcile within one `manager.regenerate` call.
A governed key therefore lands at the governed (template) value after `[Regenerate]`, not at
whatever value the file held immediately pre-wipe. This is the opposite of what the seed report
flagged as a hazard needing confirmation — the doc comment at `init.lua:1778-1784`
(*"Ordering fix... Restoring first means the loop's merges land on top of the restored base and
survive"*) already describes exactly this mechanism, written for a different motivating bug
(settings-fragment merges), but it applies identically to the authoritative-key reconcile because
both are just more work `copy_category`/`resync_all` do inside the same post-restore load loop.
**No code change is needed to make `[Regenerate]` safe for this feature.**

### F8b. The registry-enumeration hazard is still live (re-confirmed this session, not carried)

Read `~/.local/share/nvim/neotex-ai/extension-repo-registry.json` directly this session (not
quoting the seed report's figures): 16 top-level entries. Among them:
`/home/benjamin/.config/nvim/agent-system/extensions/core` — a source-store subdirectory with no
`specs/state.json`, not a repository — is registered, and `/home/benjamin/Projects/Sapience` is
registered alongside its own child `/home/benjamin/Projects/Sapience/sapience-pitch` (parent and
child both present). `specs/TODO.md`'s task 763 description (itself quoting an earlier closed
ruling) states the true population at 23 repositories holding a `specs/state.json`, so the
registry remains meaningfully under-covered at 16 as well.

Two tasks in `specs/TODO.md` bear directly on this area and both show `[COMPLETED]`: task 762
("A repo registry the app dashboard can walk") and task 763 (the SF-1 dashboard that consumes
it). Neither completion closed the specific deploy-enumeration defect measured above — the live
registry file still exhibits it today, independent of what either task's own scope covered.
**Do not read those two `[COMPLETED]` statuses as evidence this hazard is resolved**; the
direct read of the registry file is the controlling evidence, and it still shows the defect.

**Consequence for this task**: `[Global Update]`'s cross-repo reach is unreliable for exactly the
same reason the seed report named — the registry it walks is neither complete nor
non-repository-free. The governed-defaults picker entry's `detail` text must state current-repo
scope and must not claim or imply that a defaults change propagates to "every repo" via
`[Global Update]`.

### F9. The OpenCode install-only path has no governed-key concept and should stay that way

Read `picker/operations/sync.lua:401-424` directly. Its `root_file_names` list (`AGENTS.md`,
`OPENCODE.md`, `settings.json`, `.gitignore`, `README.md`, `QUICK-START.md`, `opencode.json`,
`package.json`) does not include anything resembling `settings.local.json`, and its install-only
handling (`filename == "opencode.json" or filename == "settings.json" or filename ==
"package.json"`) is a separate, simpler inline check with no reconcile/carve-out mechanism at
all — it does not share `loader.lua`'s `CATEGORY_DESCRIPTORS`/`copy_category` machinery this
feature extends.

### F9 (continued). `.syncprotect` is not an obstacle (re-verified)

Re-read the project-root `.syncprotect`: one path (`context/repo/project-overview.md`). No
settings file is listed, so the reconcile is not blocked by it. Unchanged from the seed report.

## Decisions

1. **D1 (new) — Picker shape: a heading-grouped `[Defaults]` section, not a single entry with a
   submenu.** Add a `~~~defaults_heading` row (non-actionable, matching every other category's
   heading pattern) followed by one actionable child row per governed key, each child row's
   `display` text showing `{label}: {current template value}` read at display-build time. Selecting
   a child row opens a `vim.ui.select` of that key's allowed values (reusing the exact UI
   primitive `is_reload_all`'s submenu already uses at `init.lua:169`), writes the chosen value
   into the SOURCE-STORE template (`agent-system/extensions/core/root-files/settings.local.json`),
   and then offers (or runs) the equivalent of `[Reload All]`/`exts.resync_all()` so the change
   reaches the current repo immediately. Rejected alternatives: a single `[Defaults]` entry
   fronting a list-and-choose submenu (extra keypress to even see current values, and the
   existing submenu pattern — `is_reload_all`'s "Reload All / Unload All / Cancel" — is a
   small FIXED list of actions, not a variable-length per-key list this would have to build
   dynamically); one flat top-level entry per key with no heading (loses the grouping every other
   category in this picker already uses, and would clutter the top-level sort order with items
   that are conceptually one feature). The heading-grouped shape is the only one of the three
   named in the dispatch that both shows current values without an extra keypress and matches an
   existing, already-proven picker pattern (F7).

2. **D2 (new) — The governed-key list stays a Lua table in `loader.lua`, enriched with per-key
   metadata, not promoted to `agent-system/extensions/core/manifest.json` data.** Extend
   `AUTHORITATIVE_ROOT_FILE_KEYS`'s per-key entries from bare strings (`"outputStyle"`) to a small
   table (`{key = "outputStyle", label = "...", allowed_values = {...}, help = "..."}`), keeping
   the outer `{[filename] = {...}}` shape unchanged. Reasons: (a) `INSTALL_ONCE_ROOT_FILES` is
   the direct precedent for exactly this kind of table living in the shared loader rather than
   per-extension manifest data, and this feature already extended that precedent once
   successfully (`AUTHORITATIVE_ROOT_FILE_KEYS` itself); (b) the enforcement code that consumes
   this data (`reconcile_authoritative_keys`) already lives in the same file — declaring the data
   elsewhere (core's `manifest.json`) would split one feature across a Lua consumer and a JSON
   declaration with no existing cross-reader for that split to reuse; (c) `manifest.json`'s
   `provides.*` categories are flat filename LISTS, not a shape that naturally carries per-key
   metadata, so adopting it here would require a new, one-off manifest field just for this;
   (d) the data volume is tiny (3 keys total) and changes rarely, so the "editing Lua needs a
   redeploy" cost the dispatch raises is already paid by every other change to this table,
   including the one `outputStyle` entry that already exists today. **Reconsideration trigger**:
   if the governed-key count grows past roughly 5-6, or a non-Lua-fluent maintainer needs to edit
   it directly, revisit the manifest-data option — but do not act on that now, since neither
   condition holds.

3. **D3 (new) — Per-key allowed-value lists and validation, with one open empirical point
   flagged rather than guessed.**
   - `outputStyle`: `{"default", "Concise"}`. Excludes `"Explanatory"` and `"Learning"` (F6):
     both are marketplace-plugin-backed, and governing a repo to a plugin-backed style without
     also verifying the plugin is installed there reproduces the exact silent-session-start-failure
     mode item 3 of the dispatch names as the thing to prevent.
   - `model`: `{"opus", "sonnet", "haiku", "fable"}`, drawn from the alias family confirmed live
     via `claude --help` plus this repository's own `agent-frontmatter-standard.md` model-flag
     table (F6). Whether `"default"` belongs in this list too is **explicitly left open** —
     F6 could not confirm it locally, and asserting it would risk exactly the failure mode this
     item exists to prevent. The plan/implementation phase must confirm it empirically (e.g. a
     scratch-repo `settings.local.json` write + session start) before shipping the final list,
     rather than carrying this report's uncertainty forward silently.
   - `enableAllProjectMcpServers`: `{true, false}` — a plain boolean toggle, no ambiguity.
   - Validation point: offer the allowed-value list via `vim.ui.select` at selection time (D1) so
     an invalid value is structurally unreachable through the picker, rather than caught after
     the fact. This satisfies the dispatch's stated goal directly — the picker never writes a
     value outside the declared set.

4. **D4 (re-confirmed, not re-litigated) — Final governed-key set: add `model` (value `opus`)
   and `enableAllProjectMcpServers` (value `true`) to `AUTHORITATIVE_ROOT_FILE_KEYS`'s
   `settings.local.json` list, alongside the existing `outputStyle`. Leave
   `enabledMcpjsonServers` and `permissions` ungoverned.** F3's fresh sweep this session shows the
   identical drift pattern the seed report measured 24 days ago: `model` and
   `enableAllProjectMcpServers` are the only two keys showing real, correctable drift without
   risking data loss; `permissions`' spread (0-68 entries against a 46-entry template) remains the
   single clearest reason never to govern it; `enabledMcpjsonServers` remains uniform, so governing
   it would add protection surface for zero measured benefit.

5. **D5 (new) — State propagation scope honestly; do not wait for the registry fix.** The
   `[Defaults]` section's `detail` text (and each child row's preview, via the F7 shared branch)
   must state: change applies to the current repo on the next load/reload; reaching another repo
   requires that repo's own next load, or `[Global Update]`, whose own cross-repo reach is
   currently unreliable (F8b) — phrase this the same way `[Global Update]`'s own existing `detail`
   text states ITS scope, rather than inventing new phrasing. Do not gate this task on the
   registry fix landing first; the picker entry should ship with the honest caveat now, matching
   the dispatch's own instruction not to promise reliable cross-repo propagation.

6. **D6 (new) — No code change needed for the `manager.wipe` interaction.** F8a traced the full
   call chain and found restore-before-reconcile already holds structurally (`init.lua:1826` then
   `1835`, inside `manager.regenerate`). This is a ground-overturned, outcome-preserved
   correction against the seed report's F8: the seed report was right to flag this as something
   to confirm (the risk was real and worth checking), but the answer, now checked, is that no
   hazard exists and no change is required before shipping the picker entry.

7. **D7 (new) — The OpenCode `root_file_names` install-only path is explicitly out of scope, not
   an oversight.** F9 confirms it is a structurally separate mechanism with no governed-key
   concept today. Extending it to carry the same carve-out is a distinct, separately-scoped
   feature if ever wanted; this record does not propose it and the plan phase should not add it
   implicitly while building the Claude-Code-side picker entry.

## Recommendations

1. **Build D1's heading-grouped `[Defaults]` section** in `entries.lua` (new
   `~~~defaults_heading` + three child rows) and wire selection in `picker/init.lua`, reusing the
   `vim.ui.select` pattern already proven at `init.lua:169` for `is_reload_all`'s submenu.
2. **Extend `AUTHORITATIVE_ROOT_FILE_KEYS` per D2/D3/D4**: enrich the table's per-key shape with
   `label`/`allowed_values`/`help`, and add `model` (`opus`) and `enableAllProjectMcpServers`
   (`true`) alongside the existing `outputStyle` (`Concise`, allowed values `{"default",
   "Concise"}`).
3. **Confirm the open `model` allowed-value point (D3) empirically** before finalizing that key's
   `allowed_values` list — a 2-minute check (write `"default"` to a scratch repo's
   `settings.local.json`, start a session, confirm no error) resolves it either way.
4. **Write the `[Defaults]` section's `detail`/preview text per D5**, matching `[Global Update]`'s
   existing scope-honesty phrasing rather than drafting new wording from scratch.
5. **Do not touch `manager.wipe`/`manager.regenerate`** — D6 found nothing to fix there.
6. **Do not touch `picker/operations/sync.lua`'s OpenCode path** — D7 is a deliberate non-goal.
7. **Dispose of the subsumed output-style record** (per the dispatch's own instruction) once this
   task's plan is written — it is superseded, not merely overlapping.

## Risks & Mitigations

| Risk | Mitigation |
|---|---|
| `model`'s allowed-value list ships with an unverified `"default"` entry | D3/Recommendation 3: confirm empirically before shipping; omit it from the first cut if the check is not done in time |
| A future governed key is added without re-measuring drift first | D2's table-location decision keeps the list small and in one file; D4's reasoning (require a measured drift before adding a key) should be stated as a code comment on the enriched table, mirroring the existing comment on `AUTHORITATIVE_ROOT_FILE_KEYS` |
| Operator reads `[Global Update]`/a future "apply everywhere" expectation into the new `[Defaults]` entry | D5: explicit current-repo-only phrasing in `detail`, modeled on `[Global Update]`'s own existing honest-scope text |
| `outputStyle` governed to a plugin-backed value on a machine missing that plugin | D3: allowed-value list excludes `Explanatory`/`Learning` until plugin-presence checking is itself built (separately scoped, not part of this task) |

## Context Extension Recommendations

- **Topic**: settings-file layering (global enforced / global non-enforced / per-repo governed /
  per-repo ungoverned).
- **Gap**: this record's own F5 table (and the seed report's F5 before it) is the only written
  form of this layering; no durable context file states it.
- **Recommendation**: if this feature lands, move that table into a durable context file (e.g.
  under `context/project/neovim/domain/`) rather than leaving it only in this task's reports,
  per the seed report's own identical recommendation — restated here because it is still
  unaddressed, not because the finding changed.

## Appendix

Commands used for this session's re-verification (none reused from the seed report's Appendix
verbatim — each was re-run fresh):

```bash
# fresh drift sweep (same shape as the seed report's, re-run this session)
for d in ~/.config/nvim ~/.dotfiles ~/Projects/*/; do
  f="$d/.claude/settings.local.json"; [ -f "$f" ] || continue
  printf '%-28s model=%-26s style=%-11s mcp=%-7s permAllow=%s\n' "$(basename "$d")" \
    "$(jq -r '.model // "ABSENT"' "$f")" "$(jq -r '.outputStyle // "ABSENT"' "$f")" \
    "$(jq -r '.enableAllProjectMcpServers // "ABSENT"' "$f")" \
    "$(jq -r '(.permissions.allow // []) | length' "$f")"
done

# live registry read
cat ~/.local/share/nvim/neotex-ai/extension-repo-registry.json | jq '.repos | keys | length'

# live --model flag documentation
claude --help | grep -B1 -A6 '^\s*--model'

# marketplace plugin presence for outputStyle candidates
find ~/.claude -iname "*output-style*"

# manager.wipe / manager.regenerate call chain
grep -n "function manager.wipe\|manager.regenerate(" lua/neotex/plugins/ai/shared/extensions/init.lua
```
