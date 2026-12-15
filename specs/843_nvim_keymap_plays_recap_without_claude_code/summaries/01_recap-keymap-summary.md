# Implementation Summary: Neovim terminal-mode keymap that plays the latest orchestration recap

- **Task**: 843 - Add a Neovim terminal-mode keymap that plays the latest orchestration recap on
  demand, with no involvement from the Claude Code session it is pressed inside.
- **Status**: [COMPLETED]
- **Started**: 2026-12-15T02:25:00Z
- **Completed**: 2026-12-15T04:15:00Z
- **Effort**: ~3 hours (matches plan estimate)
- **Dependencies**: None
- **Artifacts**: plans/01_recap-keymap-plan.md, reports/01_recap-keymap-research.md, this summary
- **Standards**: summary-format.md, status-markers.md, neovim-lua.md, source-store-deploy-boundary.md

## Overview

Gave `lua/neotex/util/tts.lua` an optional `opts.text` seam so it can speak arbitrary text through
its existing single `piper | play`/`pw-play` pipeline, then bound `<M-r>` in terminal mode inside
`claude`-labelled terminal buffers in `lua/neotex/config/keymaps.lua` to resolve the owning
repository from the buffer's own `term://<cwd>//<pid>:<cmd>` name, shell out to that repository's
deployed `.claude/scripts/orchestrate-recap.sh` with `TTS_ENABLED=0`, and speak the captured
stdout through that seam. Amended four source-store doc claims that asserted an exhaustive
caller set for the script's speak path, and redeployed.

## What Changed

- `lua/neotex/util/tts.lua` — `M.start`/`M.toggle` widened to accept an optional
  `opts.text`, defaulting to the existing cursor-forward `get_text()` buffer read when omitted;
  `<leader>vl`'s zero-argument call site is byte-for-byte unchanged.
- `lua/neotex/config/keymaps.lua` — added `M.terminal_cwd(bufname)` (pure, extracts `<cwd>` from
  a `term://<cwd>//<pid>:<cmd>` buffer name) and `M._play_recap()` (resolves the current buffer's
  cwd, named-`vim.notify`s on a nil cwd or missing script, otherwise shells out with
  `TTS_ENABLED=0` and speaks the result via `tts.lua`'s new seam); bound `<M-r>` in `t` mode
  inside a new `claude`-scoped `if` block in `set_terminal_keymaps`, placed after the existing
  resize maps so the `<C-hjkl>` label chain is untouched; added a terminal-mode docstring row.
- `lua/neotex/config/keymaps_spec.lua` — three new specs for `M.terminal_cwd` (normal absolute
  cwd, non-`term://` name, and a documented-not-guarded `//`-in-cwd edge case).
- `agent-system/extensions/core/scripts/orchestrate-recap.sh` — header BINDING CONSTRAINT now
  names the Neovim keymap as a third caller of the default speak-mode invocation.
- `agent-system/extensions/core/skills/skill-recap/SKILL.md`,
  `agent-system/extensions/core/commands/recap.md` — "Never Autonomous" wording no longer claims
  to be "the only thing that ever calls into the speak path."
- `agent-system/extensions/nvim/context/project/neovim/guides/tts-stt-integration.md` — the
  "Arbitrary-Text Speaking Path" section now names both callers (`/recap` and the keymap) and
  explains the keymap routes through `tts.lua`'s pipeline rather than the script's own piper
  invocation.
- `agent-system/extensions/nvim/index-entries.json` — `line_count` for the amended guide synced
  from 470 to 476 by `deploy-headless.sh`'s own standing `generate-context-line-counts.sh --write`
  step (automatic, not a manual regeneration decision).
- `.claude-extensions.json` — rewritten by `deploy-headless.sh` as a regeneration side effect.

## Decisions

- `<M-r>` scoped to a dedicated `if label == "claude" then ... end` block placed after the resize
  maps in `set_terminal_keymaps`, rather than folding into the existing `<C-hjkl>` label chain —
  keeps that chain's one concern (window-nav vs. app passthrough) undisturbed and gives zero risk
  of drifting the existing `else` branch's behavior for the `claude` label.
- No leader-key or normal-mode mirror added: a leader form is reachable from a `claude` terminal
  only via the slower `<C-\><C-n>` gesture, and DONE WHEN tests only the terminal-mode path.
- Repository resolution via the terminal buffer's own `term://<cwd>//<pid>:<cmd>` name, never
  `vim.fn.getcwd()` or a `.git`-root walk — the one signal guaranteed correct for the directory
  the terminal was actually launched in.
- `M._play_recap()` resolves its buffer name via `vim.api.nvim_buf_get_name(0)` internally rather
  than taking `bufname` as a parameter, because the `buf_map` call site's `<Cmd>lua ...<CR>`
  string rhs cannot close over a Lua local; buffer `0` always means the terminal the key was
  pressed in since the map is buffer-local.
- Four source-store doc claims amended, not one (script header plus three sibling "only thing
  that ever calls" / "speaking only happens when" claims), since all four are one-sentence edits
  covered by the same redeploy and leaving three known-false was worse than fixing one.
- `index-entries.json`'s `summary` field left unchanged (still accurate — it already spans
  Claude Code and Neovim without naming `/recap` specifically); its `line_count` needed no manual
  regeneration decision since `deploy-headless.sh` auto-syncs it unconditionally.
- `agent-system/extensions/nvim/README.md` confirmed (not assumed) to carry no `tts` row at
  implementation time — no edit needed there.

## Plan Deviations

- **Phase 2, Scope Hypothesis confirmation** — altered: a live `claudecode.nvim` terminal buffer
  could not be driven interactively from this headless implementation dispatch. Confirmed instead
  via two existing static citations: `keymaps.lua`'s own `M.classify_terminal` doc comment
  (measured `term://<cwd>//<pid>:<cmd>` shape) and `autocmds.lua:199-217`'s
  `is_claude_terminal`/`TermOpen` handler, which matches the identical buffer-name convention on
  pattern `term://*` for every terminal including Claude Code's.
- **Phase 2, play-function signature** — altered: implemented as `M._play_recap()` (no `bufname`
  parameter) rather than a function taking the buffer name, for the closure reason stated under
  Decisions above.
- No other deviations; all other tasks across all three phases were followed as planned.

## Impacts

- Pressing `<M-r>` inside any `claude`-labelled terminal buffer now shells out to that buffer's
  own resolved repository once per press; this is a new synchronous `vim.fn.system` call on the
  main loop, bounded by the script's own fast path under `TTS_ENABLED=0` (file-stat + `jq` only,
  no `piper`/`paplay` spawn reached) — consistent with every other blocking `vim.fn.system` git
  call already in this file tree.
- `tts.lua`'s `is_playing()`/`job_id` state is now shared between `<leader>vl`'s buffer-read path
  and `<M-r>`'s recap path: pressing one while the other is mid-playback stops the first rather
  than layering a second playback on top — a single shared toggle station, the natural reading of
  "one pipeline."
- `orchestrate-recap.sh`'s own resolution ladder, exit codes, and `--write` mode are completely
  untouched; `/recap` and `<leader>vl` behavior are unchanged and verified live.
- The script's header and its two sibling doc files no longer assert an exhaustive caller
  enumeration that a future reader could take literally and be misled by.

## Follow-ups

- None.

## References

- `specs/843_nvim_keymap_plays_recap_without_claude_code/reports/01_recap-keymap-research.md`
- `specs/843_nvim_keymap_plays_recap_without_claude_code/plans/01_recap-keymap-plan.md`
- `specs/843_nvim_keymap_plays_recap_without_claude_code/issues.jsonl`
- `specs/843_nvim_keymap_plays_recap_without_claude_code/records/full-sweep-owed.jsonl`
