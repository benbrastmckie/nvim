---
description: Speak a short prose recap of the latest /orchestrate run through piper, or print it (user-only)
allowed-tools: Bash
---

# Command: /recap

**Purpose**: Hears (or reads) a short, speech-shaped prose recap of the most recent work in
this repository — what was accomplished, why it mattered, and the single most useful next
action, wasting no words. That is the latest `/orchestrate` run's own composed recap where one
is the most recent thing to have happened, and otherwise the recap an ordinary session filed at
the end of a turn that changed files.
**User Only**: YES - Agents MUST NOT invoke this command.
**Layer**: 1 (Direct execution)
**Delegates To**: skill-recap (Direct execution skill)

---

## Never Autonomous

Nothing plays audio by itself — not an orchestration, and not the Stop hook that files a
session recap for ordinary work. The conclusion stage only WRITES a recap file and
RECOMMENDS this command by name in its final written output; speaking is always a separate,
directly-invoked step — this command's own explicitly user-invoked call, or the Neovim `<C-q>`
terminal-mode keymap (scoped to Claude Code terminals; see `lua/neotex/config/keymaps.lua`),
which shells out to `orchestrate-recap.sh` with `TTS_ENABLED=0` and speaks the captured text
through Neovim's own `tts.lua` pipeline — never anything the orchestration itself triggers.

---

## Usage

```
/recap
```

No arguments. Reads the most recent recap only — there is no session-id argument and no
history-browsing mode.

## Behavior

1. The newer of two recap files is used: the orchestration recap `/orchestrate`'s conclusion
   stage composes, and the session recap `hooks/recap-session-stop.sh` files at the end of an
   ordinary turn that changed files. An exact tie resolves to the orchestration recap, and an
   unusable file falls through to the other rather than past both.
2. Otherwise, a recap is recomposed mechanically from the most recent run's durable metadata,
   rather than failing.
3. The resolved text is always printed.
4. The text is then spoken through piper, unless `TTS_ENABLED=0` is set, piper (or its voice
   model) is unavailable, or `paplay` is unavailable — in every one of those cases this command
   still prints the text and exits successfully. There is no second TTS engine on any path.

---

## Agent Restrictions

**Agents MUST NOT invoke /recap**. This is enforced by:
- `user-only: true` in skill frontmatter
- Explicit prohibition in this command file and in `skill-recap`
- No agent mapping in CLAUDE.md
