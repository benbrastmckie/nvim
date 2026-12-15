# Research Report: Neovim terminal-mode keymap that plays the latest orchestration recap

- **Task**: 843 - Add a Neovim terminal-mode keymap that plays the latest orchestration recap on
  demand, with no involvement from the Claude Code session it is pressed inside.
- **Started**: 2026-12-14T00:00:00Z
- **Completed**: 2026-12-14T01:00:00Z
- **Effort**: small (2 files: `lua/neotex/config/keymaps.lua`, `lua/neotex/util/tts.lua`; 1
  which-key registration; 1 source-store doc fix)
- **Dependencies**: None
- **Sources/Inputs**:
  - `lua/neotex/config/keymaps.lua` (classify_terminal, set_terminal_keymaps, global `map()`
    calls, module docstring)
  - `lua/neotex/config/keymaps_spec.lua` (existing test shape for `classify_terminal`)
  - `lua/neotex/util/tts.lua` (full read)
  - `lua/neotex/plugins/editor/which-key.lua` (voice group, `<leader>vl`)
  - `.claude/scripts/orchestrate-recap.sh` / `agent-system/extensions/core/scripts/orchestrate-recap.sh`
    (byte-identical; full read)
  - `.claude/skills/skill-recap/SKILL.md`, `agent-system/extensions/core/commands/recap.md`
  - `.claude/scripts/deploy-root-guard.sh` (script invocation-location constraint)
  - `lua/neotex/plugins/ai/sapience/init.lua` (`capture_repo_root` — buffer-path, not-cwd
    resolution precedent)
  - `lua/neotex/plugins/ai/shared/picker/ai-tool-picker.lua`,
    `lua/neotex/config/autocmds.lua` (`is_claude_terminal`) — confirms the Claude terminal is a
    plain `:terminal`-shaped buffer (`claudecode.nvim`), named by Neovim's own `term://` scheme
  - `.claude-extensions.json` (`extensions.nvim.source_dir` ->
    `agent-system/extensions/nvim`; confirms `.claude/rules/neovim-lua.md` etc. are deploy
    mirrors, but `agent-system/extensions/core/scripts/orchestrate-recap.sh` is the source-store
    file for the script header edit, per the dispatch's own CONSTRAINTS)
  - Web: `code.claude.com/docs/en/interactive-mode` and `code.claude.com/docs/en/keybindings`
    (Claude Code CLI's own Ctrl/Alt keybinding table, fetched live — see Findings 3)
- **Artifacts**: this report
- **Standards**: report-format.md, neovim-lua.md
- **Landing Target**: a plan for this task (small, single-round implementation; no further
  research round needed — see Recommendations/route verdict).

## Executive Summary

- Chosen key: **`<M-r>`** (Alt+r) in terminal mode (`t`), scoped to the `"claude"` label only
  inside `set_terminal_keymaps` (a new `elseif label == "claude"` branch, not the shared `else`
  it currently falls into). Verified free of both this config's own terminal-mode bindings and
  Claude Code CLI's own default keybindings (see Findings 1 and 3).
- Repository resolution: parse the **terminal buffer's own `term://<cwd>//<pid>:<cmd>` name**
  for `<cwd>` — never `vim.fn.getcwd()` and never a `.git`-root walk. The buffer's embedded cwd
  is the directory `claudecode.nvim` launched the session in, which is the correct target even
  when it differs from Neovim's own (possibly since-`:tcd`'d) cwd.
- Text source: shell out once, synchronously (`vim.fn.system`, matching this codebase's own
  convention for git/session calls), to `<resolved_cwd>/.claude/scripts/orchestrate-recap.sh`
  with `TTS_ENABLED=0`, and feed the captured stdout into a new text-accepting seam on
  `tts.lua`. The two alternatives the dispatch asks to be costed are both worse (Findings 4).
- `tts.lua` seam: widen `M.start`/`M.toggle` to take an optional `opts.text`, defaulting to the
  existing `get_text()` buffer read when omitted — one pipeline, `<leader>vl`'s call site
  (`M.toggle()`, no args) is byte-for-byte unchanged.
- Missing-script path: `vim.fn.filereadable()` check before shelling out; a named `vim.notify`
  (ERROR) when absent. No recap file is already handled inside the script itself (prints the
  generic sentence, exit 0) and needs no Lua-side handling.
- The script's own header BINDING CONSTRAINT ("nothing on the orchestration path ever reaches
  the speak branch... [only two callers]") becomes literally false once this keymap exists as a
  third caller of the same `cmd_speak()` function (even with audio suppressed via
  `TTS_ENABLED=0`, it is still the speak branch, just non-audible) — amend it in the source
  store. Two further documentation claims with the identical "only thing that calls into the
  speak path" wording were found in `skill-recap/SKILL.md` and `commands/recap.md`; the dispatch
  scopes the required edit to the script header only, so these are surfaced as a
  recommendation, not a requirement (see Recommendations).

## Context & Scope

Scope is exactly the dispatch's five WORK items: (1) choose and scope the keymap; (2) choose and
justify the text-source mechanism against two named alternatives; (3) give `tts.lua` an
arbitrary-text entry point; (4) settle repository resolution and the missing-script failure
mode; (5) amend the script's now-false BINDING CONSTRAINT header. Everything is additive per the
CONSTRAINTS: no change to the script's ladder/exit codes/`--write` mode, no change to `/recap`,
`<leader>vl` unchanged, no new TTS engine, no second player-resolution ladder, leader form (if
any) in `which-key.lua`, tests in `keymaps_spec.lua`.

Out of scope (left to the plan/implementation phase as pure execution of the decisions below):
exact Lua diff hunks, the final which-key icon/description text, whether to add defensive
`vim.v.shell_error` handling beyond what DONE WHEN requires.

## Findings

### 1. The key: `<M-r>`, scoped to the `"claude"` label

**This config's own live terminal-mode population** (read from `keymaps.lua`, not asserted):

| Scope | Keys already bound in mode `t` |
|---|---|
| Global (`map("t", ...)`, line ~352) | `<C-t>` (ToggleTerm), `<C-CR>` (AI tool picker) |
| Buffer, unconditional (lines 253-256, outside the label if/elseif) | `<M-Right>`, `<M-Left>`, `<M-l>`, `<M-h>` (resize) |
| Buffer, per label — `opencode` | `<C-j>`, `<C-k>`, `<C-h>`, `<C-l>`, `<C-g>` |
| Buffer, per label — `sf1_dev` | `<C-j>`, `<C-k>`, `<C-h>`, `<C-l>`, `<C-u>`, `<C-d>` |
| Buffer, per label — `sf1` | `<C-h>` |
| Buffer, per label — `aerc` | (none; all `<C-h/j/k/l>` deliberately left to aerc) |
| Buffer, per label — **else (includes `claude` and `generic` today)** | `<C-h>`, `<C-j>`, `<C-k>`, `<C-l>` |
| Buffer, all labels except `claude`/`aerc` | `<Esc>` (exit terminal mode) |

So, concretely, for a `"claude"`-labelled terminal buffer today: `<Esc>` is deliberately **not**
remapped (passed to Claude Code for its own normal-mode/rewind handling), `<C-h/j/k/l>` are
window-nav (shared `else` branch), the four `<M-*>` resize keys are global, and `<C-t>`/`<C-CR>`
are global. Every other Ctrl/Alt combination is free in this config.

**Claude Code CLI's own bindings** (fetched live from `code.claude.com/docs/en/interactive-mode`
and `.../keybindings` — current as of this research; Claude Code can rebind these per-user via
`~/.claude/keybindings.json`, so this is the *default* surface, not an absolute guarantee):
almost every Ctrl-letter is bound in the Chat context (A/B/C/D/E/G/J/K/L/N/O/P/R/S/T/U/V/W/Y/Z,
plus the `Ctrl+X` chord prefix and several reserved/unrebindable keys: C, D, M, [, I, H). The
only Ctrl-letters the docs list as **not** bound in the Chat context are `Ctrl+F` (agent-view
only) and `Ctrl+Q` (unbound by default, but is the classic terminal flow-control XOFF key on
some stty configurations — a real collision risk independent of Claude Code). Alt/Meta letters
are far sparser: only `Alt+B/F/D/Y/P/T/O/M/V` are bound; `Alt+G/Z/Q/X/E/R/S/U/W/H` (among others)
are listed as unbound in the Chat context.

Intersecting "free in this config's terminal-mode population" with "free in Claude Code's own
Chat-context bindings" and excluding the flow-control-risky `Ctrl+Q`: the Alt-letter set
(`Alt+G/Z/Q/X/E/R/S/U/W`, excluding `h`/`l` already taken for resize) is free on both sides, and
this config already proves Alt-letter terminal-mode bindings work in this terminal/protocol
setup (the four `<M-*>` resize maps are live and working). **`<M-r>`** ("r" for "recap") is
chosen: free in both populations, mnemonic, and `grep -rn "M-r\b\|<M-r>\|A-r\b\|<A-r>" lua/`
returns zero hits anywhere else in this config (normal, insert, visual, or terminal mode), so it
collides with nothing config-wide either.

**Scoping decision — per-label, not global like `<C-t>`.** The dispatch's own framing asks this
directly, and the description text names the deciding fact: "the existing label branch already
expresses" the "inside Claude Code" requirement. A global `map("t", "<M-r>", ...)` would also
fire inside `opencode`, `sf1`, `sf1_dev`, and `aerc` terminals, none of which have any
relationship to the recap feature and some of which (`sf1`'s readline emacs keymap) reserve
Alt-letter combinations for their own editing (`Alt+B`/`Alt+F`/`Alt+D` move/delete by word — not
`Alt+r`, but the general pattern of "this terminal's own app claims Alt-letters" argues for
scoping down, not up). The correct mechanism is a **new `elseif label == "claude"` branch**
inside `set_terminal_keymaps`'s label chain (currently `opencode` / `sf1_dev` / `sf1` / `aerc` /
else), carrying forward the same `<C-h/j/k/l>` window-nav the `else` branch gives it today (so
`claude` no longer silently rides the `generic` branch) plus the new `<M-r>` buf_map. This also
gives the `claude` label a point of specialization for any future Claude-Code-specific keymap,
matching the file's own existing per-label pattern rather than growing the catch-all `else`.

### 2. Text source: shell out to the script with `TTS_ENABLED=0`, not the two alternatives

**Chosen approach.** `vim.fn.system(("TTS_ENABLED=0 %s"):format(vim.fn.shellescape(script_path)))`,
synchronous. This matches the codebase's own established convention: every existing
shell-out-for-a-short-answer call in this config (`git.lua`'s branch/toplevel/git-dir lookups,
`sapience/init.lua`'s `git rev-parse --show-toplevel`, `session.lua`/`worktree.lua`'s various
git calls) uses `vim.fn.system` with a plain string command, not `vim.system()` (not used
anywhere in `lua/neotex/`) and not an async `jobstart`+callback round-trip for a value needed
immediately. The script itself is fast in this mode (file-existence checks and a couple of `jq`
reads; no `piper`/`paplay` invocation reached at all, since `TTS_ENABLED=0` returns before any of
that) so a synchronous blocking call is proportionate, consistent with every other
`vim.fn.system` git call already blocking Neovim's main loop in this same file tree.

**Alternative costed #1 — invoke the script in its ordinary speaking form (no `TTS_ENABLED=0`).**
Rejected. This hands audio to a *second*, nvim-untracked process tree: the script's own speak
branch backgrounds `piper ... | paplay` with `disown`, outside `tts.lua`'s `job_id` bookkeeping.
Consequences, each a direct violation of a stated CONSTRAINT or DONE-WHEN criterion: pressing the
key again cannot stop it (`tts.lua`'s `M.stop()` only knows its own `job_id`), the `VimLeavePre`
cleanup never reaches it (orphaned `piper`/`paplay` possible on Neovim exit, the exact class of
bug that cleanup exists to prevent), and a second player stack (`paplay`) runs alongside
`tts.lua`'s own `play`/`pw-play` resolution — if `<leader>vl` and the recap key are both pressed
in the same session, two independent audio backends could be mid-playback simultaneously with no
shared coordination.

**Alternative costed #2 — resolve the recap JSON directly in Lua.** Rejected. This means
re-implementing, in Lua, the exact three-branch ladder `cmd_speak()` already owns: find the
newest `.recap-*.json` by mtime under `specs/.orchestration/`, else the newest
`.return-meta-multi-*.json` and compose a sentence from `.metadata.tasks_completed`/
`.tasks_failed`, else the fixed generic sentence — plus the file-glob-by-mtime helper
(`find_newest`) and the recap-path-shape knowledge currently encapsulated in
`lib/runtime-file-patterns.sh`'s `runtime_recap_path`. Every future change to that ladder (a
path convention change, a new fallback tier, the already-present `RECAP_WORD_BOUND` constant)
would need to land in two places and could silently drift — exactly the risk the dispatch's own
WORK item (2) names as the reason to reject this path. Shelling out keeps the ladder
single-sourced in the one script that already owns it.

### 3. `tts.lua`'s arbitrary-text entry point

Minimal, additive widening of the existing public surface (`M.start`, `M.toggle`;
`M.is_playing`/`M.stop`/`M.health` untouched):

```lua
--- @param opts {text: string|nil}|nil  opts.text, when given, is spoken instead of reading
---   the current buffer from the cursor; omitted or nil preserves today's buffer-read behavior.
function M.start(opts)
  opts = opts or {}
  ... (dependency checks: piper, model, player -- unchanged) ...
  local text = opts.text or get_text()
  if text:match("^%s*$") then
    notify("Nothing to read", vim.log.levels.WARN)
    return
  end
  ... (spawn job, chansend(text), chanclose -- unchanged) ...
end

function M.toggle(opts)
  if M.is_playing() then
    M.stop()
  else
    M.start(opts)
  end
end
```

`<leader>vl`'s call site in `which-key.lua` (`require('neotex.util.tts').toggle()`, zero
arguments) is untouched text and untouched behavior: `opts` defaults to `{}`, `opts.text` is
`nil`, so `get_text()` still runs exactly as it does today. This is "one pipeline instead of
two" literally: `piper | play`/`pw-play` job spawn, `chansend`/`chanclose` framing,
`is_playing()`/`stop()`/`VimLeavePre` cleanup all stay single-instance code that both the
existing buffer-read caller and the new recap caller route through, differing only in where the
`text` local comes from before that point.

One consequence worth stating explicitly, not a defect: `is_playing()`/`job_id` state is shared
across both callers. Pressing `<M-r>` while `<leader>vl` is mid-read stops the buffer read (not
an additive new recap playback on top of it), and vice versa — a single shared toggle station,
which is the natural reading of "one pipeline" and was not prohibited by any CONSTRAINT.

### 4. Repository resolution and the missing-script failure mode

**Chosen: the terminal buffer's own cwd, parsed from its `term://` name — not
`vim.fn.getcwd()`, not a `.git`-root walk.**

The buffer-name shape is already a measured, cited fact in this config's own docstring
(`keymaps.lua:102-108`): `term://<cwd>//<pid>:<cmd>`. `claudecode.nvim` opens a plain
`:terminal`-shaped buffer (confirmed by `autocmds.lua`'s `is_claude_terminal`, which matches the
buffer *name* for `claude`/`ClaudeCode` — the same mechanism `classify_terminal` itself uses —
rather than any snacks-specific API), so this is Neovim's own universal terminal-buffer naming,
not a snacks-only convention, and applies to the Claude terminal exactly as it does to every
other terminal label already handled in this file.

A Lua pattern anchored at the start, `"^term://(.-)//%d+:"`, extracts the `<cwd>` segment
non-greedily up to the first `//<pid>:` boundary. This is a **repository root resolved directly
from the one signal that is guaranteed correct for this specific use** — the directory
`claudecode.nvim` actually launched the session in — and purposely not:
- `vim.fn.getcwd()`: can diverge from the terminal's launch cwd after any `:cd`/`:tcd`/`:lcd` run
  in the interim, and the dispatch's own description explicitly names this as the thing not to
  rely on ("not necessarily nvim's cwd").
- A `.git`-root walk (the pattern this codebase already uses elsewhere, e.g.
  `sapience/init.lua`'s `capture_repo_root` via `vim.fs.root(bufnr, {".git"})`): that precedent
  resolves from a *file* buffer's real filesystem path, where walking upward to find a `.git`
  marker is exactly right. A terminal buffer's name is not a filesystem path — `vim.fs.dirname`
  walking a `term://<cwd>//<pid>:<cmd>` string would strip path *components* of that whole
  string (including pieces of the embedded cmd), not ascend the real filesystem, so this
  precedent does not transfer. Nor is a *git*-root walk starting from the extracted cwd itself
  warranted: `claudecode.nvim` sessions are launched at a project's own root (confirmed by this
  codebase's own convention of passing `cwd = vim.fn.getcwd()` when spawning AI-tool terminals,
  e.g. `ai-tool-picker.lua:703`, and by the worktree machinery in
  `claude/core/worktree.lua`, which gives each Claude session its own self-contained worktree
  directory — itself a full repo root, not a subdirectory requiring upward search). Adding a
  second resolution layer on top of the one signal that is already correct would be an
  unrequested third ladder, which CONSTRAINTS explicitly guards against ("no second
  player-resolution ladder" generalizes to: do not multiply resolution ladders beyond the one
  the script already owns for recap text, and the one new, minimal one this item needs for the
  repo path).

**Missing-script failure mode.** `vim.fn.filereadable(cwd .. "/.claude/scripts/orchestrate-recap.sh") ~= 1`
is the exact, cheap check; on failure, `vim.notify("[recap] no orchestrate-recap.sh found at " ..
path .. " -- is this a deployed agent-system repo?", vim.log.levels.ERROR)` (or equivalent named
message) satisfies DONE WHEN's "a named vim.notify, never silence." No recap-file-absent handling
is needed on the Lua side at all: the script's own `cmd_speak()` already resolves that case to
the generic sentence and exits 0, which is precisely why the dispatch's description calls this
script "already usable as a pure text source with playback suppressed" — confirmed live in this
session by this same ground-truth claim (`TTS_ENABLED=0 bash .claude/scripts/orchestrate-recap.sh`
prints text and exits 0; re-verified structurally by reading `cmd_speak()` in full above).

`deploy-root-guard.sh`'s own constraint (the script's repo-root computation,
`"${SCRIPT_DIR}/../.."`, is only correct two levels under a deploy root, i.e. at
`<repo>/.claude/scripts/`) is automatically satisfied by this design: the Lua side builds the
*exact* `<cwd>/.claude/scripts/orchestrate-recap.sh` path and invokes it directly by absolute
path — no `cd` needed, no risk of invoking a copy sitting elsewhere (e.g. the
`agent-system/extensions/core/scripts/` source-store copy, which the guard would correctly
refuse).

### 5. The script's BINDING CONSTRAINT header is now false, and so are two sibling doc claims

`agent-system/extensions/core/scripts/orchestrate-recap.sh`'s header currently reads (and is
byte-identical in the deployed `.claude/scripts/orchestrate-recap.sh` mirror, confirmed by
`diff`):

> "BINDING CONSTRAINT: this script is never invoked except by (a) the conclusion stage's
> `--write` call ... and (b) the user-only `/recap` command's default speak-mode call. Nothing
> on the orchestration path ever reaches the speak branch below..."

The orchestration-path clause stays true (an autonomous `/orchestrate` run still never reaches
the speak branch; this keymap is a user-pressed action, not anything on the orchestration path).
The enumeration-of-callers clause is what the dispatch's own WORK item (5) identifies as now
false: this keymap is a third caller of the default (no-args) mode, i.e. of `cmd_speak()`
itself, invoked with `TTS_ENABLED=0` so it is text-only and never reaches the audio sub-branch,
but it still *is* the speak branch — `cmd_speak()` has no other entry point. The CONSTRAINTS
section scopes this specific edit to the source-store script header only
(`agent-system/extensions/core/scripts/orchestrate-recap.sh`, per
`source-store-deploy-boundary.md`), never the `.claude/scripts/` deploy mirror directly.

Two sibling files carry the identical "only thing that ever calls into the speak path" claim,
not named in the dispatch's WORK item (5) and therefore not required by it, but falsified by the
same new caller and flagged here as a planning-phase decision:
- `.claude/skills/skill-recap/SKILL.md` ("## Never Autonomous": "...this skill is the only thing
  that ever calls into the speak path.")
- `agent-system/extensions/core/commands/recap.md` ("## Never Autonomous": "`/recap` is the only
  thing that ever calls into the speak path.")

Both still convey a true and important thing — autonomous `/orchestrate` runs never speak audio
— but the literal "only thing" / "the only thing that ever calls" wording is no longer accurate
once a nvim keymap also calls the same code path (text-only). CONSTRAINTS says "no change to
`/recap`'s behaviour," which these two doc edits would not touch; whether to word-smith them in
the same pass is left to the plan (see Recommendations).

## Decisions

- Key: `<M-r>` in terminal mode, scoped to a new `elseif label == "claude"` branch in
  `set_terminal_keymaps` (not global, not the shared `else`).
- No matching `n`-mode/`<leader>` mirror is added in this task. The dispatch poses the question
  but does not require a mirror, and a leader-key equivalent only fires from Neovim normal mode —
  reachable from a `claude` terminal buffer only via `<C-\><C-n>` (since `<Esc>` is deliberately
  unmapped there) or by switching windows, which is a materially different, slower gesture than
  "press one key while inside the terminal," the dispatch's stated need. A plan may still choose
  to add one as a convenience (e.g. `<leader>vp` in the existing voice group), but it is not
  required to satisfy DONE WHEN, which tests only the terminal-mode path. (Not forced — see
  Recommendations.)
- Text source: shell out once per press to `<resolved_cwd>/.claude/scripts/orchestrate-recap.sh`
  with `TTS_ENABLED=0` via `vim.fn.system`, synchronous, matching this file tree's own
  `vim.fn.system`-for-short-git-calls convention.
- Repository resolution: parse the owning terminal buffer's own `term://<cwd>//<pid>:<cmd>`
  name for `<cwd>`. Do not fall back to `vim.fn.getcwd()` or a `.git`-root walk.
- `tts.lua`: widen `M.start(opts)`/`M.toggle(opts)` to accept `opts.text`, defaulting to the
  existing `get_text()` buffer read. `<leader>vl`'s call site is untouched.
- Missing-script case: `vim.fn.filereadable` check, named `vim.notify` at ERROR level on
  failure. Missing-recap-file case needs no Lua-side branch (the script already handles it).
- Amend `agent-system/extensions/core/scripts/orchestrate-recap.sh`'s header BINDING CONSTRAINT
  to name the new third caller (this keymap, text-only via `TTS_ENABLED=0`) rather than
  asserting an exhaustive two-caller enumeration that the new caller falsifies. Do not touch the
  deployed `.claude/scripts/` mirror directly (source-store-deploy-boundary.md).

## Recommendations

1. **(Required by WORK item 5)** Amend the source-store script header's BINDING CONSTRAINT
   comment in `agent-system/extensions/core/scripts/orchestrate-recap.sh` to add the new keymap
   as a named third caller of the default/speak-mode invocation (text-only,
   `TTS_ENABLED=0`), while keeping the orchestration-path clause ("nothing on the orchestration
   path reaches the speak branch") intact and true.
2. **(Not required, flagged for the plan to decide)** Consider the same one-line wording fix in
   `.claude/skills/skill-recap/SKILL.md`'s and
   `agent-system/extensions/core/commands/recap.md`'s "Never Autonomous" sections — both
   currently say `/recap`/skill-recap is "the only thing that ever calls into the speak path,"
   which the new keymap also falsifies in the same literal sense as the script header. Low
   effort (two one-line doc edits), outside this dispatch's named scope, and not a behavior
   change, so safe to batch into the same implementation round if the plan chooses to; equally
   safe to leave for a follow-up if the plan prefers to stay strictly within WORK item (5)'s
   named file.
3. Add `classify_terminal`/`set_terminal_keymaps`-adjacent unit coverage in
   `keymaps_spec.lua` for the new pure extraction helper (cwd-from-`term://`-name), following
   the file's existing pattern of testing pure string-in/string-out predicates headlessly rather
   than driving a real terminal buffer — e.g. a case for a normal absolute-path cwd, and a case
   documenting the known limitation that a cwd containing a literal `//` would be mis-split (edge
   case, not expected in practice, worth one comment rather than defensive code).
4. When implementing the `set_terminal_keymaps` label-branch split (moving `claude` out of the
   shared `else`), keep the `<C-h/j/k/l>` window-nav buf_map calls byte-identical to what the
   `else` branch already issues for `claude` today, so the only observable behavior change for
   existing Claude Code terminal users is the new `<M-r>` binding — nothing else about the
   `claude` label's existing keymap surface should shift.

**Research Route Verdict**: `light_plan` — the decisions above (key choice with full populated-
key tables from two independent sources, text-source mechanism with both named alternatives
costed, the tts.lua seam shape, repository resolution with the rejected alternatives explained,
and the exact doc-edit scope) leave a plan with execution only: no open design question remains
that would benefit from a second research round or heavier phase-by-phase planning scrutiny.
Evidence: single small Lua diff plus one bash-comment edit; no unresolved alternative; no
cross-task dependency; DONE WHEN criteria map directly onto the five Decisions above with no
gap.

## Risks & Mitigations

- **Risk**: Claude Code CLI's keybindings are user-rebindable (`~/.claude/keybindings.json`), so
  "free by default" is not "free forever" for any given user. **Mitigation**: none needed inside
  this repo — the binding lives in *this* Neovim config, consumed only at the terminal-emulator
  layer before a keystroke ever reaches the Claude Code process, so even a user who rebinds
  `Alt+r` inside Claude Code would never see that binding fire for a `claude`-labelled terminal
  in this config (Neovim's buffer-local `t`-mode map always wins first). Documented here so a
  future reader understands why "Claude Code's default bindings" was the right thing to check
  (whether Neovim ever forwards the key) even though it is not the only possible future state of
  Claude Code's own config.
- **Risk**: if a user's terminal/multiplexer does not forward `Alt+letter` as a distinguishable
  Meta-prefixed sequence (a known general Alt-key caveat, not specific to this config). **
  Mitigation**: none required by this task — this config already relies on `<M-h>`/`<M-l>`/
  `<M-Left>`/`<M-Right>` working in terminal mode for window resize, so the same terminal/
  multiplexer environment already proves Alt-letter forwarding works for this config's users;
  no new environmental dependency is introduced.
- **Risk**: the synchronous `vim.fn.system` call blocks Neovim's main loop for the duration of
  the script run. **Mitigation**: bounded by the script's own fast path under `TTS_ENABLED=0`
  (file-stat + `jq` reads only, no `piper`/`paplay` spawn reached); consistent with every other
  blocking `vim.fn.system` git call already in this file tree, so this introduces no new class of
  risk, only an instance of an already-accepted one.

## Appendix

- Live measurement already performed by the dispatch's own description and re-confirmed by this
  session's full read of `cmd_speak()`: `TTS_ENABLED=0 bash .claude/scripts/orchestrate-recap.sh`
  prints the resolved recap text and exits 0 with no audio.
- `diff` between `agent-system/extensions/core/scripts/orchestrate-recap.sh` and
  `.claude/scripts/orchestrate-recap.sh` (headers): empty — byte-identical, confirming the
  source-store file named in CONSTRAINTS is the one to edit for WORK item (5).
- `grep -rn "M-r\b\|<M-r>\|A-r\b\|<A-r>" lua/`: zero hits, confirming `<M-r>` is unused anywhere
  in this config today (not just in terminal mode).
- Claude Code CLI keybinding tables fetched live from `code.claude.com/docs/en/interactive-mode`
  and `code.claude.com/docs/en/keybindings` (see Findings 1 for the derived candidate set); not
  re-quoted verbatim here per report-format.md's "omit code blocks that restate content cited by
  path" guidance — the derived candidate set in Findings 1 is the load-bearing extract.
