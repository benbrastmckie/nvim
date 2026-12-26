## Sapience Extension

Permission grants, per-repo activation surface, and orientation docs for Sapience, the hosted
vault at app.spnc.ai. See `~/.dotfiles/docs/sapience.md` for the machine configuration.

**Per-repo activation**: loading this extension into a repo is the ONLY thing that turns
Sapience on there; unloading it turns it off again. `settings-fragment.json` carries 7
permission grants (the read-shaped tools) and five hooks, merged only while loaded; a sixth,
user-level `SessionStart` hook registers this project's own `~/.claude.json` MCP entry, and four
scripts deploy to `.claude/scripts/`. See `domain/per-repo-scoping.md` for the hook surfaces,
the scripts' contracts and hazards, and the MCP-registration triad.

**Postflight wrapup**: mechanically anchored, not instruction-dependent. The completing
implementation agent emits 3-8 notes as the top-level `sapience_notes` array in
`.return-meta.json`; `scripts/postflight-sapience-notes.sh` performs one
`scripts/sapience-remember.sh` call per note at the `[IMPLEMENTING]` -> `[COMPLETED]` transition
on both completion paths, replacing the untagged `sapience_wrapup` call (full contract:
`domain/per-repo-scoping.md`, Tagged-Write Call Site). Do NOT call `sapience_remember`
proactively mid-run -- see `domain/review-gate-boundary.md`'s Write-Tool Disposition section.

**Superseding the vendor SessionStart nudge**: the Sapience SessionStart briefing's own standing
instruction to save a decision with `sapience_remember` as soon as it lands is superseded here
by a counter-instruction in this extension's own surfaces (the nudge text is vendor-authored and
cannot be edited directly). Nothing is lost -- the finding surfaces repo-tagged through the
bounded postflight pass above instead.

**Primary-session content-scoping residual, not closed.** The server ignores the repo
identifier `UserPromptSubmit` sends on `POST /v1/cli/context` and returns no per-item
attribution; no hook is suppressed or narrowed. See `domain/injection-site-scoping.md`.

**`/sapience`**: assembles a draft vault update from local and vault state, always ending in ONE approval picker before any write; review/sync/coverage/pending/stats stay the GNOME launchers.

**Mechanical gap**: an `mcp__sapience__*` tool failure cannot be intercepted mechanically
(vendor-owned `~/.sapience/mcp.py`); self-report it via `issue-record.sh`. See
`domain/per-repo-scoping.md`'s "Hazards" section.

### Context Pointers

Read-on-demand, not eager-loaded:

- `context/project/sapience/README.md`
- `context/project/sapience/domain/vault-model.md`
- `context/project/sapience/domain/review-gate-boundary.md`
- `context/project/sapience/domain/transcript-filter-ceiling.md`
- `context/project/sapience/domain/subagent-orientation.md`
- `context/project/sapience/domain/per-repo-scoping.md`
- `context/project/sapience/domain/injection-site-scoping.md`
- `context/project/sapience/domain/linked-repo-write-policy.md`
- `context/project/sapience/domain/collaborator-setup.md`
