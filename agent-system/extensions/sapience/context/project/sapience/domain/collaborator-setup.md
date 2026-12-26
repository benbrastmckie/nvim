# Collaborator Setup for Plain Claude Code

A reader of this page is a collaborator on some *other* repository — cloning it with plain
Claude Code, no `agent-system` extension picker, no `.claude-extensions.json`, none of this
repository's deploy machinery. The clone they just made carries a committed
`.sapience/project.json` (someone with the extension already created or bound it) and nothing
else Sapience-shaped: the deployed `.claude/` tree that would otherwise carry the MCP
registration, the permission grants, and the hooks is a gitignored artifact of this loader and
never ships to a plain clone. Every mechanism below already exists, in this extension or in
Claude Code itself; this page only assembles them into one path. Section 6 covers the opposite
case — a collaborator who *does* load this extension — as its own direction, not a footnote.

## 1. Prerequisites

- Your own Sapience account and a bearer token for it. Get both through the vendor's own
  onboarding (Settings -> "Sign in on another device" in the web app at `app.spnc.ai` gives you
  the private link carrying the token). This page does not re-document account signup or
  client install — that is the vendor's surface, not this repository's.
- The vendor client (`~/.sapience/*.py`) installed at a version that can resolve the project
  link the repository already carries. Any client that can reach `app.spnc.ai`'s `/v1/*` API
  works; there is nothing Claude-Code-specific about the client itself.
- Accepted membership of the Sapience project this repository's `.sapience/project.json` names.
  Someone who already has the extension loaded invites you (`sapience-project-bind.sh`'s create
  path) or you join a project you were already invited to; either way, membership has to be
  *accepted*, not merely pending, before anything below will write or read against the project.

## 2. MCP Registration

**Recommended: `claude mcp add`, run once per machine, not committed.** Verified against Claude
Code 2.1.337:

```bash
claude mcp add sapience -s local -- python3 "$HOME/.sapience/mcp.py"
# or, to register once for every project on this account:
claude mcp add sapience -s user -- python3 "$HOME/.sapience/mcp.py"
```

`-s`/`--scope` takes `local` (default, this project only, not shared), `user` (every project on
this account, not shared), or `project` (shared via `.mcp.json`, see below); `-e`/`--env
KEY=value` is repeatable for an environment variable; the trailing `-- <command> [args...]` form
passes the server's own argv through unchanged. No `-e` flag is needed here — `mcp.py` resolves
its own bearer token from `~/.sapience/config.json` (mode `0600`), never from an environment
variable this registration would have to carry.

**Named alternative: a committed, portable `.mcp.json`.** Claude Code expands `${VAR}` and
`${VAR:-default}` in a server's `command`, `args`, and `env` (confirmed against
`code.claude.com/docs/en/mcp-configuration`), which makes a project-scoped entry that names no
machine path and no secret achievable:

```json
{
  "mcpServers": {
    "sapience": {
      "type": "stdio",
      "command": "python3",
      "args": ["${HOME}/.sapience/mcp.py"],
      "env": { "SAPIENCE_HOST": "${SAPIENCE_HOST:-https://app.spnc.ai}" }
    }
  }
}
```

This page does not recommend committing this file. Section 4 below keeps
`.sapience/project.json` the repository's only committed Sapience artifact; a team that
specifically wants a shared, version-controlled registration can choose this form instead, with
the shape above as the one to copy (never a nix-store-pinned interpreter path or a literal
token lifted from some machine's own `~/.claude.json`).

**Headless-run addendum.** A committed `.mcp.json` server loads without the interactive approval
prompt in `claude -p`, the Agent SDK, or a cloud session (there is no TTY to prompt) — it either
connects immediately or, in a genuinely untrusted/unapproved folder, shows "Pending approval (run
`claude` to approve)" and does not connect. An interactive session always prompts once, the first
time. Neither case changes the recommendation above; it is worth knowing so a teammate's headless
run connecting silently does not look like a different, unexplained path from your own
interactive one.

## 3. Hooks

The MCP registration above makes the vault reachable as tools. It injects nothing on its own.
The five hooks below (from `settings-fragment.json`, copied byte-for-byte — every command is
`$HOME`-relative, with no repository path, no machine-specific path, and no secret) add a
session-start briefing, per-prompt vault context, and per-edit/write context:

```json
{
  "hooks": {
    "SessionStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "[ -f \"$HOME/.sapience/mcp.py\" ] && python3 \"$HOME/.sapience/mcp.py\" --briefing-text 2>/dev/null || true"
          }
        ]
      }
    ],
    "UserPromptSubmit": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "[ -f \"$HOME/.sapience/sapience_cli.py\" ] && python3 \"$HOME/.sapience/sapience_cli.py\" hook prompt 2>/dev/null || true",
            "timeout": 3
          }
        ]
      }
    ],
    "PreToolUse": [
      {
        "matcher": "Edit|Write|MultiEdit",
        "hooks": [
          {
            "type": "command",
            "command": "[ -f \"$HOME/.sapience/sapience_cli.py\" ] && python3 \"$HOME/.sapience/sapience_cli.py\" hook tool 2>/dev/null || true",
            "timeout": 3
          }
        ]
      }
    ],
    "SessionEnd": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "[ -f \"$HOME/.sapience/mcp.py\" ] && python3 \"$HOME/.sapience/mcp.py\" --receipt 2>/dev/null || true",
            "async": true
          }
        ]
      }
    ],
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "[ -f \"$HOME/.sapience/mcp.py\" ] && OUT=$(timeout 8 python3 \"$HOME/.sapience/mcp.py\" --effect-line 2>/dev/null) && { printf '%s' \"$OUT\" | jq -e . >/dev/null 2>&1 && printf '%s\\n' \"$OUT\"; }; true",
            "timeout": 10
          }
        ]
      }
    ]
  }
}
```

Merge the `hooks` key above into one of two files, your choice, by scope: `~/.claude/settings.json`
(user scope — every repository on this machine gets these hooks) or this one repository's own
`.claude/settings.local.json` (personal, gitignored, this repository only). Merge, rather than
overwrite — if either file already has a `hooks` key with other entries, add these five
alongside them.

**What the MCP server gives you with no hooks at all.** The seven read-shaped tools
(`sapience`, `sapience_search`, `sapience_briefing`, `sapience_context`, `sapience_ask`,
`sapience_outstanding`, `sapience_papers`) stay reachable and callable — each simply raises
Claude Code's ordinary first-use approval prompt, exactly like any other unapproved tool, because
no permission grant ships without the extension loaded. What you do not get without the hooks:
no automatic "Your Sapience remembers…" session-start briefing, and no automatic per-prompt or
per-edit context injection. On-demand, approve-each-time tool access, with no ambient injection,
is the accurate description of the MCP server alone.

## 4. Committed vs. Per-Person

The one Sapience artifact a plain collaborator finds already committed in the clone is
`.sapience/project.json` — exactly three string keys, in this order:

```json
{
  "project": "<channel cid>",
  "name": "<project display name>",
  "repo": "<this repository's short name>"
}
```

This file is written once, by whoever created or bound the project link from a machine that had
this extension loaded (`sapience-project-bind.sh`). A later collaborator never runs that script
and never writes this file themselves — they inherit it already checked out. Everything else is
per-person and lives outside this repository entirely: the MCP registration (section 2), the
hooks (section 3), and the bearer token (`~/.sapience/config.json`, never committed anywhere).

## 5. Verify Step

Confirm the setup landed, in this order:

**a. Write a test note.** This recipe mirrors `sapience-remember.sh`'s own request shape — a
direct `POST /ingest-kos` call, not an MCP tool call — because the vendor's MCP write tools
(`sapience_remember` among them) cannot attach this repository's project tag at all: their
connector hardcodes a fixed `provenance` string with no field a caller can set to name a project
or a repo. This is a worked, one-off demonstration for verifying the setup, not a standing
instruction to script this call routinely.

```bash
HOST="https://app.spnc.ai"
TOKEN="<your bearer token>"
CID="$(jq -r .project .sapience/project.json)"

# Resolve the project cid to its write-side key. The listing endpoint returns
# {ok, candidates, shared, received, invites} -- never {projects: [...]} and never a bare
# array -- and the key lives under the row's nested `project.key`, not a top-level `key`.
KEY="$(curl -s "${HOST}/v1/people/projects?token=${TOKEN}" \
  | jq -r --arg cid "$CID" \
    '((.shared // []) + (.received // [])) | map(select(.accepted or .owner)) |
     map(select((.cid // .id // "") == $cid)) | .[0].project.key // empty')"

curl -s "${HOST}/ingest-kos?token=${TOKEN}" \
  -H 'content-type: application/json' \
  --data "$(jq -n --arg token "$TOKEN" --arg project "$KEY" '{
    token: $token,
    kos: [(
      {
        subject: "collaborator setup verification",
        predicate: "finding is",
        object_value: "Sapience collaborator path verified from a plain Claude Code clone.",
        ko_type: "insight",
        confidence: 0.8,
        provenance: "collaborator-setup verification",
        explicit: true
      } + (if $project != "" then {project: $project} else {} end)
    )],
    source: "collaborator-setup-verify"
  }')"
```

A response carrying `"written": 1` means it landed. A response carrying `gated` or a non-empty
`set_aside` means the server's noise filter or review queue caught it — try a more specific,
less generic `object_value` (the recipe's placeholder text above is deliberately generic and may
itself get caught; a real finding usually will not).

**b. Confirm in the web app.** Sign in at `app.spnc.ai` and look for the note under the project.
This is always available, flag-independent, and is the one observable every collaborator role
can use.

**c. If you are a non-creator member, confirm via your suggestions view.** A project's
creator/owner sees every member's tagged notes flow through automatically. A non-creator
member's own tagged note instead lands as a *suggestion* visible only to that member
(`GET /v1/people/projects/suggestions`) — never silently dropped, just not auto-promoted. Check
there if the web-app view in (b) does not show it under the main project feed.

**d. What a search will not show you, and why that is not a defect in this page.** The task
premise that "a search returns project notes" depends on the server honoring a `project_cid`
read-side filter on `GET /v1/search`, which is gated behind the `REPO_LINK_FOR` feature flag.
This repository's own measurement records that flag as deployed `""` (off) for this account —
see `per-repo-scoping.md`'s "The Mechanism, and Why It Is the Only One That Works" section. A
search-based verification is therefore not reachable today through that channel; (a) through (c)
above are the observables that actually work regardless of that flag's state.

**The creator/non-creator asymmetry, stated plainly.** There is no single universal "search and
see it" outcome for every role: an owner's writes flow through without a per-note confirmation
step, while a non-creator member's land as a suggestion that member must look for. Both outcomes
mean the write succeeded.

## 6. The Path for a Collaborator Who Does Load This Extension

A collaborator working in a repository that already has this `sapience` extension loaded gets
all of the above for free, automatically, with no manual registration or hooks step. This is a
genuinely different path, not a shortcut through sections 2-3 above — its own prerequisites, its
own mechanism, its own verify pointer.

**Prerequisites**: the same Sapience account, token, and client version as section 1; no
separate MCP-client install, since the extension's own installer places one.

**Mechanism**: loading the extension via the extension picker (see this repository's own
`README.md`) is the entire per-repository activation step. At the next session start, a
`SessionStart` hook (`hooks/sapience-mcp-register-project.sh`, installed at a stable user-level
path, outside any repository's own disposable `.claude/` tree) registers
`.projects["<abs project path>"].mcpServers.sapience` in `~/.claude.json` for you, and the
extension's `settings-fragment.json` is merged into `.claude/settings.local.json`, granting the
seven read-shaped tools and the five hooks from sections 2-3 above with no copy-paste step at
all. Binding this repository to a project (writing `.sapience/project.json` for the first time,
or picking up one someone else already wrote) goes through `sapience-project-bind.sh`, run from
a machine that has the extension loaded — see `per-repo-scoping.md`'s "The Repo-Link Mechanism"
for the file format and the bind/create/pick modes.

**Verify**: `scripts/verify-sapience-mcp.sh` checks extension activation, the per-project MCP
entry, the installed files, and the `SessionStart` registration directly, rather than the
manual write-and-check sequence in section 5 above.

## What Depends on Your Own Configuration

This page cannot promise a teammate's session behaves like yours. The MCP registration, the
decision to add hooks at all, and which of the two hook destinations (user-level vs.
per-repository) got used are each wired per person, by that person's own choice. A teammate with
the MCP server registered but no hooks gets on-demand tool access and nothing injected; a
teammate who skipped section 2 entirely gets neither. The one thing every collaborator shares
regardless of their own configuration is the committed `.sapience/project.json` (section 4) —
everything downstream of it is a per-person setup choice, not a repository-wide guarantee.
