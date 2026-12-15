# TTS/STT Integration for Claude Code and Neovim

This document describes the integration of text-to-speech (TTS) notifications for Claude Code and speech-to-text (STT) input for Neovim.

## Overview

The integration provides two independent features:

1. **TTS Notifications**: Claude Code announces events via piper neural TTS with WezTerm tab identification
2. **STT Input**: Neovim voice recording and transcription via Vosk for inserting text at cursor

Both features work completely offline with no cloud APIs required.

## Prerequisites

### System Requirements

- **NixOS** (tested) or Linux with PulseAudio/PipeWire
- **Audio hardware**: Working microphone for STT, speakers for TTS

### Required Packages

Add to your NixOS configuration:

```nix
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    # TTS
    piper            # Piper neural text-to-speech engine (prebuilt binary)
    pulseaudio       # For paplay

    # STT
    (python3.withPackages (ps: with ps; [
      vosk
    ]))
    pulseaudio       # For parecord (or pipewire-pulse)

    # Utilities
    jq               # For JSON parsing in hooks
    wezterm          # Terminal with tab detection
  ];

  # Ensure user is in audio group
  users.users.yourname.extraGroups = [ "audio" ];
}
```

### Software Dependencies Summary

| Package | NixOS Package | Purpose |
|---------|---------------|---------|
| piper | `piper` | Neural text-to-speech synthesis (requires a voice model) |
| paplay | `pulseaudio` | PulseAudio audio playback |
| jq | `jq` | JSON parsing in shell scripts |
| wezterm | `wezterm` | Terminal emulator with CLI for tab detection |
| Python 3 + Vosk | `python3.withPackages (ps: [ps.vosk])` | Offline speech recognition |

### Model Downloads

#### piper (TTS)

Piper requires an `.onnx` voice model plus its `.onnx.json` config. The hook defaults to
`~/.local/share/piper/en_US-lessac-medium.onnx` (override with the `PIPER_VOICE` env var).
Models are available from [rhasspy/piper-voices](https://huggingface.co/rhasspy/piper-voices);
this repo's NixOS config provisions the Lessac medium voice via `packages/piper-voices.nix`.

#### Vosk Speech Model (STT)

Download a model from [Vosk Models](https://alphacephei.com/vosk/models):

```bash
mkdir -p ~/.local/share/vosk
cd ~/.local/share/vosk

# Download small English model (~50MB, good accuracy)
wget https://alphacephei.com/vosk/models/vosk-model-small-en-us-0.15.zip
unzip vosk-model-small-en-us-0.15.zip
mv vosk-model-small-en-us-0.15 vosk-model-small-en-us
```

## TTS Notifications for Claude Code

### How It Works

TTS fires in three categories:

1. **Lifecycle transitions**: After a task status transition, a lifecycle skill's own postflight
   Stage 8a calls `skill_lifecycle_notify "$status"` (a shared function in `skill-base.sh`), which
   invokes `lifecycle-notify.sh STATUS`, which in turn calls `tts-notify.sh --lifecycle STATUS`,
   speaking "Tab N STATUS" (e.g., "Tab 3 researched"). `/orchestrate` calls `lifecycle-notify.sh`
   directly from `orchestrator-postflight.sh` instead of going through a skill's Stage 8a.
   `update-task-status.sh` itself does not invoke any TTS script; it only writes task status.

2. **Interactive prompts**: `permission_prompt`, `idle_prompt`, and `elicitation_dialog`
   Notification hook events trigger `tts-notify.sh` with no args, which speaks "Tab N" to alert
   the user that input is needed. `idle_prompt` fires once Claude has been waiting 60 seconds or
   more for user input — the actionable "a question needs answering" case.

3. **Stop-hook completion**: the Stop hook's no-workflow-marker branch (`claude-stop-notify.sh`,
   fired when no lifecycle workflow is mid-flight and the stop is not a subagent's own) calls
   `tts-notify.sh --stop`, speaking "Tab N done" — a distinct word from the bare "Tab N"
   interactive utterance above, so the two are distinguishable by ear. Mid-workflow orchestrator
   pauses stay silent not because the Stop hook declines to announce, but because of two
   existing guards this call sits behind: the workflow-active-marker suppression (any session's
   marker present means some workflow is mid-flight, so this branch never runs) and the
   subagent `agent_id` guard (a subagent's own Stop event is suppressed before either branch is
   reached).

Every mode above shares a pane-keyed cooldown gate (see "The --lifecycle Flag in tts-notify.sh"
below), so an `idle_prompt` re-fire, a coinciding Stop-plus-Notification pair, or any future
double hook registration collapses to a single utterance rather than a burst.

### Lifecycle Vocabulary

TTS uses only lifecycle state names (no artifact-type vocabulary):
- `researching` — "Tab N researching"
- `researched` — "Tab N researched"
- `planning` — "Tab N planning"
- `planned` — "Tab N planned"
- `implementing` — "Tab N implementing"
- `completed` — "Tab N completed"
- `blocked` — "Tab N blocked"

### Hook Configuration

The hooks are configured in `.claude/settings.json`:

```json
{
  "hooks": {
    "Notification": [
      {
        "matcher": "permission_prompt|idle_prompt|elicitation_dialog",
        "hooks": [
          {
            "type": "command",
            "command": "bash \"$CLAUDE_PROJECT_DIR\"/.claude/hooks/tts-notify.sh 2>/dev/null || echo '{}'"
          }
        ]
      }
    ]
  }
}
```

Lifecycle TTS is fired by each lifecycle skill's own postflight Stage 8a, via the shared
`skill_lifecycle_notify` function in `skill-base.sh`:

```bash
# Stage 8a of a lifecycle skill's Postflight section (e.g. skill-nix-research/SKILL.md),
# following @.claude/context/patterns/skill-postflight-flow.md's Stage 8a:
skill_lifecycle_notify "$status"
```

`skill_lifecycle_notify` (in `skill-base.sh`) backgrounds a call to `lifecycle-notify.sh STATUS`,
which updates the WezTerm tab color and then calls `tts-notify.sh --lifecycle STATUS`. `$status`
is the operation's success-variant string read from `.return-meta.json` at that skill's own
Stage 6 — not `update-task-status.sh`'s internal `$STATE_STATUS`, which is a separate,
correctly-scoped variable local to that one script's own status-vocabulary mapping.

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `TTS_ENABLED` | `1` | Set to `0` to disable notifications |
| `TTS_COOLDOWN` | `75` | Seconds a WezTerm pane must wait between actual utterances (any mode) |

### Examples

```bash
# Disable TTS temporarily
export TTS_ENABLED=0
```

### Notification Event Types

| Event | Trigger | Message |
|-------|---------|---------|
| Lifecycle (skill postflight Stage 8a / orchestrator-postflight.sh) | Task status transition completes | "Tab N researched/planned/completed" |
| permission_prompt | Claude needs tool permission | "Tab N" |
| idle_prompt | Claude has been waiting 60s+ for user input | "Tab N" |
| elicitation_dialog | Claude asks a clarifying question | "Tab N" |
| Stop hook (no-workflow-marker branch) | An `/orchestrate` run (or any non-lifecycle session) finishes with no workflow mid-flight | "Tab N done" |

### The Three Modes and the Cooldown in tts-notify.sh

`tts-notify.sh` supports three mutually exclusive modes, each with its own utterance:

| Mode | Invocation | Utterance |
|------|------------|-----------|
| Lifecycle | `--lifecycle STATUS` | "Tab N STATUS" (e.g., "Tab 3 researched") |
| Stop | `--stop` | "Tab N done" |
| Interactive | no args | "Tab N" |

All three are non-blocking background invocations, and all three share one pane-keyed cooldown
gate: a stamp at `${XDG_RUNTIME_DIR:-/tmp}/claude-tts-cooldown-${UID}-${WEZTERM_PANE:-nopane}`
records the last time an utterance actually fired (written only on a path that reaches `speak()`,
never on a suppressed invocation). Any invocation within `TTS_COOLDOWN` seconds (default 75,
env-overridable) of that stamp is suppressed — logged, but silent — so an `idle_prompt` re-fire,
a coinciding Stop-plus-Notification pair, or a future double hook registration collapses to one
utterance. The cooldown is keyed by `WEZTERM_PANE`, so concurrent panes never suppress each
other, and every file operation degrades to "cooldown never engages" on failure (announcing is
the fail-open direction, never silence).

### The Arbitrary-Text Speaking Path (/recap and the `<M-r>` keymap)

Alongside `tts-notify.sh`'s fixed-vocabulary lifecycle/Stop/interactive utterances above, a
second, arbitrary-text speaking path exists: `orchestrate-recap.sh`, which reads free-form prose
text (never a shell-quoted argument) and resolves the latest `/orchestrate` recap on demand. It
backs two direct callers: the user-only `/recap` command, which runs the script in its ordinary
speak mode and lets it speak the text itself through its own piper invocation (reusing the same
documented invocation shape and the same `TTS_ENABLED`/`PIPER_VOICE` environment-variable
conventions as `tts-notify.sh` above, subject to the same no-second-engine rule); and the Neovim
`<M-r>` terminal-mode keymap, scoped to Claude Code terminals (`lua/neotex/config/keymaps.lua`),
which instead runs the script with `TTS_ENABLED=0` so it only prints the resolved text and never
reaches piper itself, then speaks that captured text through Neovim's own `tts.lua` pipeline
(the same `piper | play`/`pw-play` job `<leader>vl` uses) — one pipeline, the script's own
resolution ladder untouched either way. Unlike `tts-notify.sh`, neither caller is ever invoked by
the orchestration itself: an orchestration only ever writes a recap file and recommends `/recap`
by name; speaking only happens when a person runs `/recap` or presses `<M-r>` inside a Claude
Code terminal.

### Troubleshooting

**No lifecycle TTS fires**:
- Verify the lifecycle skill's own postflight Stage 8a calls `skill_lifecycle_notify "$status"`
  (not a stale or misnamed variable — passing an empty argument logs a skipped no-op instead of
  speaking, both to stderr and to the log below)
- Check log: `cat specs/tmp/claude-tts-notify.log`

**No sound plays**:
- Check that `piper` is installed: `which piper`
- Check the voice model exists: `ls ~/.local/share/piper/*.onnx` (or set `PIPER_VOICE`)
- Test audio: `echo "Hello" | piper --model ~/.local/share/piper/en_US-lessac-medium.onnx --output_file - | paplay`

**WezTerm tab not detected**:
- Ensure WezTerm is the terminal emulator
- Check `WEZTERM_PANE` is set: `echo $WEZTERM_PANE`
- Test CLI: `wezterm cli list --format=json`

**View logs**:
```bash
cat specs/tmp/claude-tts-notify.log
```

## STT Input for Neovim

### How It Works

The Neovim STT plugin records audio via PulseAudio, transcribes it using Vosk, and inserts the text at the cursor position.

### Installation

The STT plugin is part of the neotex plugin collection. It is automatically loaded by lazy.nvim when placed in the tools directory.

**Plugin location**: `~/.config/nvim/lua/neotex/plugins/tools/stt/init.lua`

**Keybindings**: Configured via which-key in `~/.config/nvim/lua/neotex/plugins/editor/which-key.lua`

For standalone usage without neotex, you can load the plugin directly:

```lua
-- Load and setup STT plugin
require('neotex.plugins.tools.stt').setup({
  -- Optional: customize settings
  model_path = vim.fn.expand("~/.local/share/vosk/vosk-model-small-en-us"),
  record_timeout = 30,  -- Max recording time in seconds
  keymaps = true,  -- Enable built-in keymaps (default: false when using which-key)
})
```

### Keymappings

| Key | Action |
|-----|--------|
| `<leader>vr` | Start recording |
| `<leader>vs` | Stop recording and transcribe |
| `<leader>vv` | Toggle recording |
| `<leader>vh` | Health check (verify dependencies) |
| `<C-'>` | Dictation key: Claude Code push-to-talk in a Claude Code buffer, Vosk toggle elsewhere |

### Commands

| Command | Description |
|---------|-------------|
| `:STTStart` | Start recording |
| `:STTStop` | Stop recording and transcribe |
| `:STTToggle` | Toggle recording |
| `:STTHealth` | Check dependencies |
| `:STTClaudeVoice` | Toggle Claude Code's own voice mode (push-to-talk, bound to `<C-'>`) |

### Claude Code Voice Mode

Claude Code carries its own speech-to-text, and `<C-'>` inside a Claude Code buffer drives
that rather than Vosk. `<C-'>` is handled inside Neovim and never crosses the terminal
channel; what crosses is whichever keystroke `~/.claude/keybindings.json` binds to
`voice:pushToTalk`, written as the bytes a pty delivers for it.

That keystroke must have a control-byte encoding — `ctrl+<letter>` or `ctrl+<@ [ \ ] ^ _ ?>`.
Any other ctrl combination, `ctrl+'` included, exists only as a kitty-protocol CSI-u
sequence, and whether such a sequence written into a terminal channel is matched against a
binding depends on the embedded program's input layer rather than on a contract. Neovim
therefore refuses a keystroke it cannot encode and reports which link failed.

Claude Code reads the release from its 200ms timer expiring rather than from a release
event, and every key event re-arms that timer. Neovim exploits this to hold the key down on
the user's behalf: `<C-'>` toggles recording, repeating the keypress every 80ms while active
and stopping on the second press, which Claude Code reads as the release.

That indirection is what keeps the transcript editable. Claude Code's `tap` mode submits any
transcript of three or more words unconditionally and `voice.autoSubmit` applies only to
`hold`, so a tap gesture run through hold mode is the only combination that leaves the
transcript in the prompt.

Set `vim.g.stt_claude_ptt_style = "passthrough"` to forward each key event instead, which
requires holding the key physically. `vim.g.stt_claude_hold_timeout` caps a virtual hold in
seconds (default 120).

Claude Code configuration, which Neovim reads rather than duplicating:

```json
// ~/.claude/keybindings.json
{ "bindings": [ { "context": "Chat", "bindings": { "ctrl+k": "voice:pushToTalk" } } ] }

// ~/.claude/settings.json
{ "voice": { "enabled": true, "mode": "hold", "autoSubmit": false } }
```

`voice.enabled` persists, so voice mode stays on across sessions. When it is off, the first
`<C-'>` press sends `/voice <mode>` to enable it instead of forwarding a keypress.

`:STTHealth` reports every link of the chain — the bound keystroke and its context, the
bytes sent and where that choice came from, and the voice-mode state — and names the broken
one. `vim.g.stt_claude_ptt_key` overrides the keystroke for a session.

Terminal-mode mappings constrain the *physical* key only: `<C-h>`, `<C-j>`, `<C-k>` and
`<C-l>` are bound to window navigation in `lua/neotex/config/keymaps.lua`, so pressing them
in a Claude Code buffer moves between windows. `chansend` writes to the pty directly, so
those mappings place no restriction on which keystroke the wire encoding may name.

### Configuration Options

```lua
require('neotex.plugins.tools.stt').setup({
  -- Path to Vosk model directory
  model_path = "~/.local/share/vosk/vosk-model-small-en-us",

  -- Path to transcription script
  transcribe_script = "~/.local/bin/vosk-transcribe.py",

  -- Maximum recording time in seconds
  record_timeout = 30,

  -- Audio sample rate (16kHz optimal for Vosk)
  sample_rate = 16000,

  -- Enable built-in keymaps (default: false)
  -- Note: When using which-key, keymaps are managed centrally
  keymaps = true,
})
```

### Troubleshooting

**"parecord not found"**:
- Install PulseAudio utilities: `pulseaudio` or `pipewire-pulse` package

**"Vosk model not found"**:
- Download and extract model to `~/.local/share/vosk/vosk-model-small-en-us`

**"No speech detected"**:
- Check microphone is working: `parecord --channels=1 --rate=16000 test.wav` then `aplay test.wav`
- Speak clearly and close to the microphone
- Try increasing recording duration

**Transcription errors**:
- Check Python and vosk are installed: `python3 -c "import vosk; print(vosk.__version__)"`
- Test directly: `~/.local/bin/vosk-transcribe.py specs/tmp/test.wav`

**Run health check**:
```vim
:STTHealth
```

## Workflow Examples

### Using TTS with Multiple WezTerm Tabs

1. Open multiple WezTerm tabs with Claude Code sessions
2. Start a long-running task (e.g., an implement-phase dispatch or code review)
3. Switch to another tab to work
4. When the task completes, hear "Tab 2 completed"
5. Switch back to that tab to continue

### Using TTS for Permission Prompts

1. Run a command that triggers tool use (e.g., file writes)
2. Switch to another tab while Claude works
3. When Claude needs permission, hear "Tab 1"
4. Switch back to approve/deny the tool use

### Using STT for Dictation in Neovim

1. Position cursor where you want text inserted
2. Press `<leader>vr` to start recording
3. Speak your text clearly
4. Press `<leader>vs` to stop and transcribe
5. Text appears at cursor position

### Combining Both Features

1. In WezTerm Tab 1: Ask Claude to review code
2. Switch to WezTerm Tab 2: Open Neovim
3. Use STT to dictate documentation or comments
4. When you hear "Tab 1 researched", switch back
5. Continue working with Claude's response

## Technical Details

### Audio Format

Both features use:
- **Channels**: Mono (1 channel)
- **Sample rate**: 16000 Hz
- **Format**: WAV (PCM)

This format is optimal for speech recognition and keeps file sizes small.

### File Locations

| File | Purpose |
|------|---------|
| `.claude/hooks/tts-notify.sh` | Claude Code TTS hook (lifecycle + interactive) |
| `.claude/hooks/wezterm-notify.sh` | WezTerm tab color notification hook |
| `~/.config/nvim/lua/neotex/plugins/tools/stt/init.lua` | Neovim STT plugin |
| `~/.config/nvim/lua/neotex/plugins/tools/stt-plugin.lua` | Lazy.nvim plugin spec |
| `~/.config/nvim/lua/neotex/plugins/editor/which-key.lua` | Keybinding configuration |
| `~/.local/bin/vosk-transcribe.py` | Vosk transcription script |
| `specs/tmp/claude-tts-notify.log` | TTS notification log |
| `specs/tmp/nvim-stt-recording.wav` | Temporary recording file |

### Model Sizes

| Model | Size | Purpose |
|-------|------|---------|
| piper voice model (.onnx) | ~63 MB | TTS voice synthesis |
| Vosk small-en-us | ~50 MB | Speech recognition |

Total disk usage: ~113 MB for both features.

## Uninstallation

### Remove TTS Notifications

1. Edit `.claude/settings.json`, remove TTS hook entries from Notification hook
2. Delete `.claude/hooks/tts-notify.sh`

### Remove STT Plugin

1. Remove the STT entry from `~/.config/nvim/lua/neotex/plugins/tools/init.lua`
2. Remove the `<leader>v` voice group from `~/.config/nvim/lua/neotex/plugins/editor/which-key.lua`
3. Delete `~/.config/nvim/lua/neotex/plugins/tools/stt/` directory
4. Delete `~/.config/nvim/lua/neotex/plugins/tools/stt-plugin.lua`
5. Delete `~/.local/bin/vosk-transcribe.py`
6. Optionally delete `~/.local/share/vosk/` to remove speech models

## See Also

- [Piper](https://github.com/rhasspy/piper) - Fast, local neural TTS
- [piper-voices](https://huggingface.co/rhasspy/piper-voices) - Downloadable voice models
- [Vosk](https://alphacephei.com/vosk/) - Offline speech recognition
- [Claude Code Hooks](https://code.claude.com/docs/en/hooks) - Hook documentation
- [WezTerm CLI](https://wezterm.org/cli/cli/activate-tab.html) - Tab management
- [WezTerm Integration Guide](../hooks/wezterm-integration.md) - Tab coloring and user variables
- [Neovim Integration Guide](neovim-integration.md) - SessionStart hooks and sidebar readiness
