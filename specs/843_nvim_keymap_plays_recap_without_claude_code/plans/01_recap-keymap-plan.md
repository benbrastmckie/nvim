# Implementation Plan: Neovim terminal-mode keymap that plays the latest orchestration recap

- **Task**: 843 - Add a Neovim terminal-mode keymap that plays the latest orchestration recap on
  demand, with no involvement from the Claude Code session it is pressed inside.
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: None
- **Research Inputs**: specs/843_nvim_keymap_plays_recap_without_claude_code/reports/01_recap-keymap-research.md
- **Artifacts**: plans/01_recap-keymap-plan.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md,
  neovim-lua.md, source-store-deploy-boundary.md
- **Type**: neovim
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Give `lua/neotex/util/tts.lua` an optional `opts.text` seam, then bind `<M-r>` in terminal mode
inside `claude`-labelled terminal buffers to shell out to the owning repository's deployed
`.claude/scripts/orchestrate-recap.sh` with `TTS_ENABLED=0` and speak the captured stdout through
that seam. Finally, amend the four source-store doc claims that assert an exhaustive caller set
for the script's speak path, and redeploy. Strictly additive: the script's ladder, exit codes and
`--write` mode are untouched, `/recap` is untouched, and `<leader>vl` keeps reading the buffer
aloud through the same single pipeline. Done when the key speaks the recap inside a busy Claude
Code terminal, a second press stops it, a recap-less repo speaks the script's generic fallback, a
script-less directory produces a named notify, and no doc still names an exhaustive caller set.

### Research Integration and Premise Re-Validation

Every design decision is the research report's, adopted as-is except the three departures in
`## Decisions`: `<M-r>` is free in both this config's terminal-mode population and Claude Code's
default Chat-context bindings; the buffer's own `term://<cwd>//<pid>:<cmd>` name is the repository
signal (not `vim.fn.getcwd()`, not a `.git` walk); `TTS_ENABLED=0` shell-out beats both costed
alternatives (a second untracked player stack; a duplicate Lua ladder).

Every carried figure the dispatch flagged was re-checked at plan time and holds unchanged:
`orchestrate-recap.sh` is 11065 B and byte-identical across source store and mirror; `tts.lua` is
252 lines; `keymaps.lua:352-353` maps `<C-t>` in `n` and `t`; `M.classify_terminal` is at
`keymaps.lua:114` and `set_terminal_keymaps` spans 176-258, with `claude` in the shared `else` for
`<C-h/j/k/l>` and skipping the `<Esc>` remap; `which-key.lua:909` is `tts.lua`'s only caller;
`grep -rn "M-r" lua/` returns zero hits. Not re-measured by design (light tier): the live
`TTS_ENABLED=0` script run, already confirmed by the dispatch and the report's read of
`cmd_speak()`.

## Decisions

1. **`<M-r>` goes in a dedicated `claude`-only block, not a new `elseif` in the `<C-hjkl>`
   chain.** That chain exists for one concern — which terminals get window-nav versus app
   passthrough — and joining it would duplicate the `else` branch's four nav `buf_map` calls. A
   separate `if label == "claude" then ... end` after the resize maps gives identical scoping with
   zero risk of drifting the existing `else`, which is what the report's Recommendation 4 asks to
   preserve.
2. **No leader or normal-mode mirror** (adopted from the report): a leader form is reachable from
   a `claude` terminal only via `<C-\><C-n>`, a materially slower gesture than the stated need,
   and DONE WHEN tests only the terminal-mode path. `which-key.lua` is therefore not edited.
3. **Four doc claims are amended, not one.** WORK item 5 requires the script header; the report's
   Recommendation 2 flags two sibling "the only thing that ever calls into the speak path" claims;
   a fourth was found at plan time in the nvim TTS guide ("speaking only happens when a person
   runs `/recap`"). All four are one-sentence source-store edits covered by the one redeploy;
   fixing one and leaving three known-false is worse.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Buffer not named `term://<cwd>//<pid>:<cmd>` | H | L | Phase 2's Scope Hypothesis confirms against a live buffer first; the `filereadable` guard degrades a bad parse to a named notify, never silence |
| `vim.fn.system` blocks the main loop | L | H | Bounded by the `TTS_ENABLED=0` fast path (stat + `jq`, no player spawned); same class as every existing `vim.fn.system` git call here |
| `<M-r>` stops a `<leader>vl` read mid-way | L | M | Accepted: one pipeline is the requirement, and no CONSTRAINT forbids a shared toggle station |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

### Phase 1: Arbitrary-Text Seam on tts.lua [COMPLETED]

**Goal**: `tts.lua` speaks caller-supplied text through the existing single pipeline, with the
buffer-read path unchanged and routed through the same code.

**Tasks**:
- [x] Re-run the Scope Hypothesis grep below at HEAD before editing. *(confirmed: exactly one
      caller, `which-key.lua:909`, zero-argument `toggle()`)*
- [x] Widen `M.start` to `M.start(opts)`: `opts = opts or {}`, then
      `local text = opts.text or get_text()` where `get_text()` is called today. Leave the
      dependency checks, the empty-text WARN, the job spawn, `chansend` and `chanclose` untouched.
- [x] Widen `M.toggle` to `M.toggle(opts)`, forwarding `opts` to `M.start`. Leave `M.is_playing`,
      `M.stop`, `M.health` and the `VimLeavePre` cleanup untouched.
- [x] Add an LDoc `@param opts {text: string|nil}|nil` comment stating that an omitted or nil
      `opts.text` preserves today's buffer-read behaviour.

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `M.start`/`M.toggle` change arity with a call site in another file, so the
covering check is `nvim --headless -c "lua require('neotex.util.tts')" -c "qa!"` over the changed
module plus its one enumerated direct dependent `lua/neotex/plugins/editor/which-key.lua`; the
selector run over this phase's whole declared path set
(`suite_selection_select lua/neotex/util/tts.lua`) returns `__FULL_SWEEP__` only, so no shell
suite covers this path.

**Scope Hypothesis**: `tts.lua` has exactly one caller today, `which-key.lua:909`
(`require('neotex.util.tts').toggle()`, zero arguments). Confirm at HEAD with
`grep -rn "neotex.util.tts" lua/`; if a second caller appeared, check it passes no positional
argument the new `opts` parameter would swallow.

**Files to modify**:
- `lua/neotex/util/tts.lua` - optional `opts.text` on `M.start`/`M.toggle`, defaulting to the existing `get_text()` buffer read

**Verification**:
- `nvim --headless -c "lua require('neotex.util.tts')" -c "qa!"` loads clean.
- `<leader>vl` still reads the buffer aloud from the cursor: its call site text is unchanged and
  the zero-argument `toggle()` still reaches `get_text()`.
- `require('neotex.util.tts').toggle({ text = "test one two" })` speaks that text; a second call
  stops it.

---

### Phase 2: Claude-Scoped `<M-r>` Keymap and Repository Resolution [COMPLETED]

**Goal**: `<M-r>` inside a `claude`-labelled terminal resolves that terminal's own repository,
shells out with `TTS_ENABLED=0`, and speaks the result through Phase 1's seam — with a named
notify when the script or the cwd cannot be resolved.

**Tasks**:
- [x] Confirm the Scope Hypothesis against a live Claude Code terminal buffer before writing the
      parser. *(deviation: altered — a literal live `claudecode.nvim` terminal buffer could not
      be driven interactively from this headless implementation dispatch; confirmed instead via
      the two existing static citations already in this codebase: `keymaps.lua`'s own
      `M.classify_terminal` doc comment (measured `term://<cwd>//<pid>:<cmd>` shape) and
      `autocmds.lua:199-217`'s `is_claude_terminal`/`TermOpen` handler, which matches the same
      buffer-name convention on pattern `term://*` for every terminal including Claude Code's.
      This is the best available confirmation path given this dispatch's tool access; a future
      interactive session can re-confirm against a live buffer if ever in doubt.)*
- [x] Add a pure, public `M.terminal_cwd(bufname)` to `lua/neotex/config/keymaps.lua` returning
      the `<cwd>` segment via `"^term://(.-)//%d+:"`, and `nil` for a non-matching name.
- [x] Add a local play function: resolve `M.terminal_cwd` for the current buffer; build
      `<cwd>/.claude/scripts/orchestrate-recap.sh`; on a nil cwd or
      `vim.fn.filereadable(path) ~= 1`, emit a named `vim.notify(..., vim.log.levels.ERROR)`
      naming the attempted path and return; otherwise `vim.fn.system` with `TTS_ENABLED=0` and the
      absolute `shellescape`d path, passing stdout to
      `require('neotex.util.tts').toggle({ text = out })`. *(deviation: altered — implemented as
      `M._play_recap()` (public-but-underscored on the module table, not a file-local function),
      because `buf_map`'s `<Cmd>lua ...<CR>` string rhs needs a require()-reachable path. It
      resolves the owning buffer's name via `vim.api.nvim_buf_get_name(0)` internally rather than
      taking `bufname` as a parameter, since the `<Cmd>` string cannot close over a Lua local; `0`
      always means the terminal buffer the key was pressed in.)*
- [x] In `set_terminal_keymaps`, after the four `<M-*>` resize calls, add
      `if label == "claude" then buf_map(0, "t", "<M-r>", "<Cmd>lua ...<CR>", "Play latest orchestration recap") end`,
      with a comment stating why it is `claude`-scoped not global. Change nothing in the `<Esc>`
      guard or the `<C-hjkl>` label chain.
- [x] Extend `lua/neotex/config/keymaps_spec.lua` with `M.terminal_cwd` specs: a normal absolute
      cwd, a non-`term://` name returning nil, and one comment-documented case for a cwd
      containing a literal `//` (comment, not defensive code).
- [x] Update the module docstring keymap tables at `keymaps.lua:37`/`:52` if they enumerate
      terminal-mode bindings that would now omit `<M-r>`. *(the TERMINAL MODE table at the
      original `:32-45` range did; a row was added. The table at the original `:52` neighborhood
      is the GENERAL KEYBINDINGS table of normal-mode globals, not terminal-mode, and needed no
      edit.)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: edits are confined to `keymaps.lua` and its own spec and change no
existing symbol's signature (`M.terminal_cwd` is additive), so the covering check is
`nvim --headless -c "lua require('plenary.test_harness').test_file('lua/neotex/config/keymaps_spec.lua')" -c "qa!"`;
the selector run over this phase's whole declared path set
(`suite_selection_select lua/neotex/config/keymaps.lua lua/neotex/config/keymaps_spec.lua`)
returns `__FULL_SWEEP__` only, so no shell suite covers either path.

**Scope Hypothesis**: a `claudecode.nvim` terminal buffer is named `term://<cwd>//<pid>:<cmd>`, so
the cwd is parseable from the buffer name alone. Confirm by opening a Claude Code terminal and
reading `nvim_buf_get_name(0)`; if the shape differs, resolve from the live name shape and record
the divergence in the handoff rather than guessing.

**Files to modify**:
- `lua/neotex/config/keymaps.lua` - adds `M.terminal_cwd`, the recap play function, and the claude-scoped `<M-r>` buf_map
- `lua/neotex/config/keymaps_spec.lua` - specs pinning `M.terminal_cwd`'s pure extraction behaviour

**Verification**:
- `nvim --headless -c "lua require('plenary.test_harness').test_file('lua/neotex/config/keymaps_spec.lua')" -c "qa!"`
  reports zero failures and zero errors; `nvim --headless -c "qa!"` starts clean.
- `<M-r>` inside a Claude Code terminal **while a Claude Code session is busy** speaks the current
  recap; a second press stops playback.
- A repo with no `specs/.orchestration/.recap-*.json` speaks the script's own generic fallback (no
  Lua-side branch involved).
- A terminal opened where no `.claude/scripts/orchestrate-recap.sh` exists produces the named
  ERROR notify naming the attempted path.
- `<M-r>` does not fire in an `opencode`, `sf1`, `sf1_dev`, `aerc` or `generic` terminal.

---

### Phase 3: Amend the Falsified Caller Claims and Redeploy [NOT STARTED]

**Goal**: no source-store doc asserts a caller enumeration the new keymap falsifies, the deployed
tree matches the source store, and this task's scoped verification is discharged with the complete
gate set deferred to the orchestration close.

**Tasks**:
- [ ] Amend `agent-system/extensions/core/scripts/orchestrate-recap.sh`'s header BINDING
      CONSTRAINT to name the Neovim keymap as a third caller of default speak mode (text-only,
      `TTS_ENABLED=0`, audio suppressed), keeping the orchestration-path clause intact and true.
- [ ] Amend the "Never Autonomous" wording in
      `agent-system/extensions/core/skills/skill-recap/SKILL.md` and
      `agent-system/extensions/core/commands/recap.md` so neither claims to be "the only thing
      that ever calls into the speak path", preserving the true claim that an autonomous
      `/orchestrate` run never speaks.
- [ ] Amend the "The Arbitrary-Text Speaking Path (/recap)" section of
      `agent-system/extensions/nvim/context/project/neovim/guides/tts-stt-integration.md` so
      "speaking only happens when a person runs `/recap`" names the keymap too.
- [ ] Review that guide's two registration descriptions against the amended content and state a
      conclusion on each: its `index-entries.json` `summary` ("TTS/STT setup, configuration, and
      troubleshooting for Claude Code and Neovim") and its extension `README.md` row
      (`grep -n "tts" agent-system/extensions/nvim/README.md` returns no row at plan time —
      re-check and record "no row exists" explicitly rather than assuming).
- [ ] Decide per the Scope Hypothesis whether `index-entries.json`'s `line_count` needs
      `generate-context-line-counts.sh --write`, and record the decision either way.
- [ ] Confirm `.extensions.core.source_dir` and `.extensions.nvim.source_dir` still resolve into
      this repository, then run `bash .claude/scripts/deploy-headless.sh` under
      `context/patterns/bounded-build-waiter.md`'s bounded-wait idiom (hard timeout, writer
      liveness via `kill -0` on the captured PID, never `ps | grep` or `pgrep -f`, one waiter per
      log).
- [ ] Confirm each edited source-store file is byte-identical to its deployed copy (`diff -q`) and
      record which other `.claude/**` paths the regeneration changed, so extra deployment stays
      attributable.
- [ ] Run the scoped touched-path check over this task's own touched paths as explicit arguments.

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: full

**Scope Hypothesis**: exactly four source-store files carry a caller claim the new keymap
falsifies (the report's three plus the nvim TTS guide) and no fifth does — confirm with
`grep -rn "only thing that ever calls\|BINDING CONSTRAINT" agent-system/` before editing.
`.claude-extensions.json` is expected to be the only file `deploy-headless.sh` rewrites beyond the
deployed mirrors of those four edits. `agent-system/extensions/nvim/index-entries.json` is
declared below as a contingency only: the guide's `line_count` is 470 against a WARN-level check
with a `max(expected/10, 10)` = 47-line tolerance, so a one-sentence edit is expected not to trip
it; confirm the post-edit `wc -l` delta before deciding to regenerate. No new script or suite file
is created by this task, so `agent-system/extensions/core/manifest.json` needs no edit.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration, declared per plan-format.md's whole-tree-claim rule
- `agent-system/extensions/core/scripts/orchestrate-recap.sh` - header BINDING CONSTRAINT names the third caller
- `agent-system/extensions/core/skills/skill-recap/SKILL.md` - "Never Autonomous" wording
- `agent-system/extensions/core/commands/recap.md` - "Never Autonomous" wording
- `agent-system/extensions/nvim/context/project/neovim/guides/tts-stt-integration.md` - arbitrary-text-speaking-path section names the keymap
- `agent-system/extensions/nvim/index-entries.json` - contingency only per the Scope Hypothesis: the guide's line_count, and its summary if the registration review concludes it needs one
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a regeneration side effect

**Verification**:
- **In-dispatch obligation (scoped)**:
  `bash .claude/scripts/verify-touched.sh <this task's own touched paths, as explicit arguments>`
  passes — never the no-argument form, whose default derivation under a shared tree sweeps in
  concurrent siblings' edits.
- **Deployed-vs-source drift**: `deploy-headless.sh`'s own built-in `verify-deploy` pass reports
  zero failures, and each of the five edited source-store files is byte-identical to its deployed
  mirror.
- **Complete gate set**: DEFERRED to the orchestration close under `/orchestrate`
  (`context/contracts/batch-gate-stage.md`), discharged once per invocation, never forgiven and
  never independently re-run as this phase's own criterion.

## Testing & Validation

- [ ] `keymaps_spec.lua` green headless (zero failures, zero errors); `nvim --headless -c "qa!"`
      clean.
- [ ] `<M-r>` inside a Claude Code terminal speaks the current recap while that session is
      mid-dispatch; a second press stops it.
- [ ] A recap-less repository speaks the script's generic fallback; a script-less directory emits
      the named ERROR notify.
- [ ] `<leader>vl` still reads the buffer aloud.
- [ ] `grep -rn "only thing that ever calls" agent-system/` returns no hit the keymap falsifies.
- [ ] Scoped `verify-touched.sh` over this task's touched paths passes.

## Artifacts & Outputs

- `lua/neotex/util/tts.lua`, `lua/neotex/config/keymaps.lua`, `lua/neotex/config/keymaps_spec.lua`
- Four amended source-store docs plus the regenerated `.claude/` mirror
- `specs/843_nvim_keymap_plays_recap_without_claude_code/summaries/01_recap-keymap-summary.md`

## Rollback/Contingency

Every edit is additive across three Lua files plus four prose/comment edits; reverting is
`git revert` of the phase commits followed by `bash .claude/scripts/deploy-headless.sh` to restore
the mirror. If a revert must discard uncommitted work, take the snapshot first per
`context/contracts/recovery.md`'s rollback rung (which names the exact invocation shape, including
its out-of-scope override flag) rather than a bare destructive git command. Partial-landing
contingency: Phases 1 and 2 leave `/recap` and `<leader>vl` untouched, so a Phase 3 failure leaves
a working keymap beside four stale doc sentences, not a broken config.
