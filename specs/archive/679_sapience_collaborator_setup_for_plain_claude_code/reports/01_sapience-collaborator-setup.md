# Research Report: Task #679

**Task**: 679 - Sapience collaborator setup for plain Claude Code
**Started**: 2026-12-06T02:50:00Z
**Completed**: 2026-12-06T03:40:00Z
**Effort**: Medium (documentation + small portable config artifacts; no code behavior change)
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/sapience/**` (source store), `~/.dotfiles/docs/sapience.md`,
  `~/.dotfiles/modules/home/services/sapience.nix`
- Local tool probe: `claude mcp --help`, `claude mcp add --help`, `claude mcp add-json --help`
  (Claude Code 2.1.337, this machine)
- WebSearch/WebFetch: `code.claude.com/docs/en/mcp-configuration` (MCP scopes, `${VAR}`
  expansion, `${CLAUDE_PROJECT_DIR}`, project-scoped-server approval behavior)
**Artifacts**:
- `specs/679_sapience_collaborator_setup_for_plain_claude_code/reports/01_sapience-collaborator-setup.md` (this report)
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Every mechanism this task's six numbered requirements need already exists in the Sapience
  extension's source store or in Claude Code itself — nothing here requires new server-side or
  vendor behavior. What is genuinely missing is a single page that assembles them for a reader
  who has **no `agent-system` extension loader at all** (a collaborator in some other repository,
  cloning it with plain Claude Code).
- The repo-level artifact a collaborator needs to see is narrow and already specified:
  `.sapience/project.json` (three keys: `project` cid, `name`, `repo`), written **once** by
  whoever creates or binds the link (`sapience-project-bind.sh`, run from a machine that has this
  extension loaded) and then simply present in the clone every later collaborator checks out.
  Nothing else needs to be committed — MCP registration, hooks, and the token are all per-person.
- `claude mcp add` (verified locally: Claude Code 2.1.337 supports `-s local|user|project`,
  `-e KEY=value`, and a trailing `-- command args`) and a project-scoped `.mcp.json` are both
  viable registration paths. A committed `.mcp.json` can avoid every machine-specific value the
  task description worries about (no `/nix/store` path, no secret) by using Claude Code's
  documented `${VAR}` / `${VAR:-default}` expansion (confirmed via `code.claude.com`'s MCP
  configuration doc) for `command`/`args`/`env` — e.g. `command: "python3"` (PATH-resolved) and
  `args: ["${HOME}/.sapience/mcp.py"]`, with no token in `env` at all (the pattern this
  extension's own `setup-sapience-mcp.sh` already follows for the per-project entry it writes).
  Per the task's own point (4), however, the actual recommendation is **not** to commit this —
  `claude mcp add -s local` (or `-s user`), run once by each collaborator, keeps the repo's only
  committed Sapience artifact at `.sapience/project.json`, matching "and nothing else."
- The five hooks (`SessionStart` briefing, `UserPromptSubmit`/`PreToolUse` per-prompt context,
  `SessionEnd`, `Stop`) are exactly `settings-fragment.json`'s `hooks` block, byte-for-byte
  portable (every command is `$HOME`-relative, no repo-specific or machine-specific path) — it
  can be handed to a plain-Claude-Code collaborator as a drop-in snippet for their own
  `~/.claude/settings.json` (user scope, every repo) or that one repo's `.claude/settings.local.json`
  (personal, gitignored, this repo only). With the MCP server registered and no hooks, a
  collaborator still gets the seven read-shaped tools on demand (each triggers Claude Code's
  normal per-tool approval prompt the first time, since no permission grant ships without the
  extension) — they simply get no automatic session-start briefing or per-turn context injection.
- **The one premise in the task description that does not currently hold, confirmed from this
  extension's own prior measurement**: "a search returns project notes" (point 5) depends on the
  server honoring `project_cid` as a read-side pre-filter on `/v1/search`, which
  `per-repo-scoping.md` already records as gated behind `REPO_LINK_FOR`, "deployed `\"\"` for this
  account" — i.e. **not live today**, "confirmed stub-verified only." A write carrying a plain
  `project` key (not `project_cid`) does land and is attributable to the project server-side, but
  a `source=`-filtered or `project_cid`-filtered *search* proving that programmatically is not
  reachable with this account's current feature-flag state. The verify step this task wants
  therefore needs either a different observable (e.g. `GET /v1/people/projects/suggestions`
  showing the new note as a pending suggestion for a non-creator member — `linked-repo-write-policy.md`
  Ruling 5, already wired into `sapience-vault-read.sh`) or an explicit flag on this finding that
  the hosted-search half of the verify step is blocked on a vendor-side feature flag, not on
  anything this repository can fix.
- Recommend scoping the plan phase around one new page under
  `agent-system/extensions/sapience/context/project/sapience/domain/` (plus its
  `index-entries.json` entry, `README.md` row, and `EXTENSION.md`/`README.md` pointer-list
  addition — the four touch points every existing domain file already has), two new, genuinely
  portable committed artifacts (a hooks-snippet file and a one-line `claude mcp add` recipe, not
  a committed `.mcp.json`), and one manual test pass on a fresh `$HOME` / fresh clone before
  calling the page done, per the task's own "done when" bar.

## Context & Scope

Task 679 asks for a documented, minimal, and **tested** path for a collaborator who does not
load this repository's `agent-system` extension picker (i.e. someone in some *other* repository,
using plain Claude Code with no `.claude-extensions.json`-driven deploy at all) to contribute to a
Sapience project that is already linked via `.sapience/project.json`. The task names six
numbered sub-requirements (prerequisites, MCP registration, hooks, what's committed vs.
per-person, a verify step, and the same path for a collaborator who *does* load the extension)
and a "done when" bar: a second person follows the page from a fresh clone to a verified project
note, unaided.

This is a **research** dispatch (phase=research) for a `task_type: meta` task. Its job is to
establish what the plan/implement phases need to know — not to author the page itself, and not to
run the "test the path on a clean profile" step the description asks for (that is an
implementation-phase action against a real account, requiring credentials and a second machine
state this research dispatch does not have and should not improvise).

**Territory**: `agent-system/extensions/sapience/` docs, plus whatever in-repo files the path
needs. No sibling task in this cycle's concurrent-siblings list touches this extension's tree, so
there is no cross-task collision to flag.

**Out of scope for this report**: vendor-side packaging of the Sapience client itself for a
non-Nix machine (the vendor's own public onboarding/install flow is outside this repository's
ownership, exactly as `~/.dotfiles/docs/sapience.md` already states for this machine's own
Nix-specific replacement of it), and any change to server-side behavior (the `REPO_LINK_FOR`
flag, `/v1/cli/context`'s `project` field) — both are vendor-owned and already recorded as such.

## Findings

### Codebase Patterns

**The repo-link file is already fully specified and is the one committed artifact.**
`per-repo-scoping.md`'s "The Repo-Link Mechanism" section and `sapience-project-bind.sh`'s own
header establish: `.sapience/project.json` holds exactly three string keys, in order `project`
(channel cid), `name` (display name), `repo` (this repo's short name) — two-space indent, one
trailing newline, no fourth key, written by `write_link_file()` on every path (create,
bind-success, bind-404). Critically, **this file is written once, by whoever creates or binds the
link**, from a machine that has the `sapience` extension loaded (since `sapience-project-bind.sh`
only exists once the extension is deployed there). A later collaborator cloning the repo with
plain Claude Code never runs this script themselves — they just inherit the already-committed
file. This directly resolves the task's point (4): the file a collaborator *sees* committed is
this one, and the mechanism by which it got there does not require the collaborator to have the
extension at all.

**`setup-sapience-mcp.sh`'s `generate_sapience_config()` is the canonical token-free MCP entry
shape, and it is already machine-portable in form.** The entry this script writes to
`~/.claude.json` is:

```json
{
  "type": "stdio",
  "command": "<resolved interpreter>",
  "args": ["$HOME/.sapience/mcp.py"],
  "env": { "SAPIENCE_HOST": "<host>" }
}
```

`resolve_interpreter()` prefers an inherited nix-store-pinned path only when one already exists
and still resolves to an executable; absent that, it falls back to `command -v python3` — i.e. on
any machine with no pre-existing nix-pinned entry (every plain-Claude-Code collaborator's
machine), the interpreter it resolves to is already just `python3` off `$PATH`, with no
machine-specific store path. The entry **never carries a token environment variable at all**
(`mcp.py` resolves the bearer token itself from `~/.sapience/config.json`, mode 0600, before any
CLI-flag or stdio dispatch) — this is the existing, already-verified "no secret in the
registration entry" pattern the task's point (2) asks for.

**The five Sapience hooks are byte-for-byte portable.** `settings-fragment.json`'s `hooks` block
(`SessionStart` → `mcp.py --briefing-text`; `UserPromptSubmit` → `sapience_cli.py hook prompt`;
`PreToolUse` on `Edit|Write|MultiEdit` → `sapience_cli.py hook tool`; `SessionEnd` →
`mcp.py --receipt`; `Stop` → `mcp.py --effect-line`) references nothing but `$HOME` — no
repository path, no nix store path, no secret. It can be copied verbatim into a plain
collaborator's own settings file. What that grants beyond MCP registration alone: an
automatic session-start "Your Sapience remembers…" briefing, per-prompt vault context, and
per-edit/write context — all read-path injection, no write. `subagent-orientation.md` and
`vault-model.md` corroborate that these are the *only* three hook-driven injection sites this
system has; there is no fourth mechanism a plain collaborator would be missing by omitting hooks.

**Permission grant and MCP registration are two independently-gated surfaces, and a plain
collaborator gets neither automatically.** `settings-fragment.json`'s seven-tool
`permissions.allow` grant and the per-project `~/.claude.json` registration are both merged/written
only while this extension is loaded in a repo (`review-gate-boundary.md`'s "scope-matched"
section). A collaborator with no extension gets the MCP server reachable (once registered by
`claude mcp add`/`.mcp.json`) but **no standing permission grant** — each `mcp__sapience__*` tool
call triggers Claude Code's ordinary interactive approval prompt the first time, exactly as any
unapproved tool would. This is the accurate answer to the task's "what they get with the MCP
server alone and no hooks" sub-question: on-demand, approve-each-time tool access, no ambient
injection.

**The standing write-path rule constrains what the collaborator-setup page may ever recommend as
a write mechanism.** `rules/sapience-write-path.md` prohibits any instruction surface under
`agent-system/extensions/sapience/**` (which almost certainly includes wherever this new page
lands) from naming an MCP write tool (`sapience_remember`, `sapience_wrapup`, `sapience_handoff`,
`sapience_adddoc`) as the write path a write *should* take — discussion is fine, prescription is
not. The sanctioned write path (`sapience-remember.sh`'s direct `POST /ingest-kos` call) is itself
part of the deployed extension and **not available to a plain collaborator with no extension
loaded**. This is a load-bearing tension the plan phase must resolve explicitly (see
Recommendations and Risks below) rather than silently defaulting to "tell them to call
`sapience_remember`," which the rule forbids as a prescription.

**`project` (write-side KO field) and `project_cid` (read-side search filter) are two different,
asymmetrically-live mechanisms.** `sapience-remember.sh` resolves the link file's cid to a `key`
via `GET /v1/people/projects` and adds a plain `project: "<key>"` field to the KO body — this is
live and does not depend on any feature flag. `sapience-retrieve.sh`'s `project_cid` query
parameter, by contrast, is explicitly recorded as "gated on `repo_link.enabled(tok)` (the
`REPO_LINK_FOR` feature flag, deployed `\"\"` for this account) ... unexercisable live today and
... confirmed stub-verified only." A write that tags a KO with the project key therefore lands
correctly server-side; a *search* that proves it landed by filtering on that project is not
something this account can exercise today through the `project_cid` channel. See Executive
Summary and Risks for the consequence for the task's point (5).

**Non-creator membership changes what a write "landing" looks like, not whether it lands.**
`linked-repo-write-policy.md` Ruling 5: as a non-creator member (`auto:false`), a tagged note
lands as a **suggestion** only that member sees (`cross = doors & (sent | added | ...)` is empty),
reachable via `GET /v1/people/projects/suggestions` — already wired into
`sapience-vault-read.sh`'s `vault.suggestions` field and the `/sapience` command's draft
assembly. A collaborator who is the project's *owner*/creator (`follow:true`) sees notes flow
without a per-note confirm. The verify step the page documents should account for this asymmetry
explicitly rather than assuming one universal "search and see it" outcome for every collaborator
role.

**Four touch points every existing domain doc in this extension has, that a new page must also
get.** Cross-referencing `README.md`'s File Inventory table, `EXTENSION.md`'s Context Pointers
list, and `index-entries.json`'s nine existing entries shows a consistent pattern: every domain
note under `context/project/sapience/domain/` has (1) a row in `README.md`'s inventory table,
(2) a bullet in `EXTENSION.md`'s "Context Pointers" list (which is what the deployed
`.claude/CLAUDE.md`'s own Sapience section renders), (3) an `index-entries.json` entry with
`topics`/`keywords`/`summary`/`line_count`, and (4) `on_demand: true`, `load_when: {}` (nothing in
this extension is eager-loaded). A new collaborator-setup page should follow the identical
four-touch-point pattern rather than being added as an orphan file.

### External Resources

**`claude mcp add` (verified locally, Claude Code 2.1.337)**: `claude mcp add <name>
<commandOrUrl> [args...]` with `-s/--scope <local|user|project>` (default `local`),
`-e/--env <KEY=value>` (repeatable), `-t/--transport <stdio|sse|http>` (default `stdio`), and a
trailing `-- <command> [args...]` form for stdio servers with their own flags (the CLI's own
example: `claude mcp add my-server -e API_KEY=xxx -- node ./my-server.js`). `claude mcp add-json
<name> <json>` is the JSON-string equivalent, same scopes.

**MCP config scopes (confirmed via `code.claude.com/docs/en/mcp-configuration`)**:

| Scope | Shared with team | Stored in |
|---|---|---|
| Local (default) | No | `~/.claude.json`, keyed by that project's path |
| Project | Yes, via version control | `.mcp.json` at the project root |
| User | No, but every project on the account | `~/.claude.json` |

Precedence on a name collision: local, then project, then user, then plugin, then claude.ai
connectors — fields are not merged across scopes.

**`${VAR}` / `${VAR:-default}` expansion is real and documented, and it reaches exactly the
fields this task needs.** Per the same doc: both forms are supported in a server's `command`,
`args`, `env`, `url`, and `headers` (not only `env`). An unset variable with no default still
loads the config (shows a warning in `claude mcp list`/`/mcp`, uses the literal `${VAR}` text).
This confirms a committed, project-scoped `.mcp.json` entry naming no machine-specific path is
achievable:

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

(`${HOME}` is a generic, already-set POSIX environment variable — not one of the handful of
credential-named variables the doc says are read as empty on `url`/`headers`, which only applies
to specific provider-credential names like `ANTHROPIC_API_KEY`, `NPM_TOKEN`, etc., and only on
remote-transport `url`/`headers`, not on a stdio server's `command`/`args`/`env`.)

**`${CLAUDE_PROJECT_DIR}` is a different, narrower mechanism and not needed here.** It resolves to
the project root and is set in the *spawned server's* environment, not Claude Code's own, so
referencing it in a project-scoped `.mcp.json`'s `command`/`args` requires an explicit default
(`${CLAUDE_PROJECT_DIR:-.}/servers/my-server`). Irrelevant to this task since the Sapience MCP
server lives at a fixed `$HOME`-relative path, never inside the repository itself.

**Project-scoped-server approval in headless/autonomous runs is a real, separate hazard worth one
line in the page, not a blocker.** Per the same doc: in `claude -p`, Agent SDK, and cloud
sessions, a committed `.mcp.json` server loads **without** the interactive approval prompt
(there is no TTY to prompt); in a genuinely untrusted/unapproved folder, the server shows
"⏸ Pending approval (run `claude` to approve)" and does not connect. Neither case changes this
task's own recommendation (don't commit `.mcp.json` at all; each collaborator registers locally
via `claude mcp add`), but it is worth naming for a reader who might otherwise wonder why a
teammate's headless run behaves differently from their own interactive one.

**No source found or needed for a non-Nix vendor-client install procedure.** The eleven pure
Python 3 files Nix seeds into `~/.sapience/` on this machine are fetched with plain
`curl -fsSL "https://app.spnc.ai/<name>.py" -o <path>` (per `sapience.nix`'s own comments) — a
mechanism this repository's module replicates, not originates. A plain-Claude-Code collaborator's
own account-setup/client-install flow is the vendor's to document (their own macOS installer, or
equivalent manual steps); this extension's page should point at the vendor's own onboarding for
that step and focus its own content on the Claude Code-side wiring, exactly as
`~/.dotfiles/docs/sapience.md` already draws that line for this machine.

### Generated/Derived Companion Surfaces

None identified. `.claude-extensions.json` declares no `coupled_generated_surfaces` entry (the
Stage 3 advisory consult is a no-op here), and this task's anticipated edits — a new markdown
page, an `index-entries.json` entry, a `README.md`/`EXTENSION.md` pointer-list row, and possibly a
small portable hooks-snippet file — are all hand-authored source-store files with no generator
that regenerates or derives them from something else. The deployed `.claude/` mirror of whichever
files are touched is the one downstream regeneration this task's edits force (via the normal
deploy/merge mechanism, not a bespoke generator), and that is already covered by the standing
`source-store-deploy-boundary.md` rule rather than being a distinct companion-surface risk.

## Recommendations

- **Site the new page as a domain note, not a top-level file.** Add
  `agent-system/extensions/sapience/context/project/sapience/domain/collaborator-setup.md` (or
  similarly named), following the four-touch-point pattern identified above: a `README.md`
  inventory row, an `EXTENSION.md`/`README.md` Context Pointers bullet, and an
  `index-entries.json` entry with `on_demand: true`, `load_when: {}`.
- **Structure the page around the task's six numbered requirements directly**, since they are
  already a coherent table of contents: (1) prerequisites, (2) MCP registration, (3) hooks
  snippet and MCP-alone-vs-with-hooks contrast, (4) committed vs. per-person, (5) verify step,
  (6) the same path for an extension-loading collaborator (which is nearly free to write: point at
  "Adding a repository" in `~/.dotfiles/docs/sapience.md` and this extension's own existing
  `README.md`/`per-repo-scoping.md`, since that path is already fully documented).
- **Recommend `claude mcp add -s local` (or `-s user`) as the primary registration instruction**,
  not a committed `.mcp.json`, to keep point (4)'s "nothing else committed" true. Document the
  committed-`.mcp.json` form as an explicitly-named alternative for a team that wants it shared
  (with the portable `${HOME}`/`python3`/no-secret shape demonstrated above), rather than silently
  picking one and hiding the other option the task description named.
- **Ship the hooks snippet as a small, separately-named file collaborators copy by hand**, e.g.
  `agent-system/extensions/sapience/context/project/sapience/domain/collaborator-hooks-snippet.json`
  (or inlined as a fenced code block in the new page) — not as a second committed settings file
  in the target repo, since hooks are explicitly per-person in this design.
- **Resolve the write-path tension explicitly in the plan, rather than leaving it implicit.**
  `rules/sapience-write-path.md` forbids this page from prescribing an MCP write tool, yet a plain
  collaborator has no `sapience-remember.sh`. Two directions the plan should choose between
  (not something this research dispatch should decide unilaterally): (a) scope the collaborator's
  "write" step in the verify flow to something that is not a *prescribed* write path at all — e.g.
  document that they may interactively approve one `sapience_remember` call as a one-off,
  manually-invoked action for the purposes of the verify test, framed as discussion/demonstration
  rather than a standing instruction, matching the "Discussing a Tool vs. Prescribing It as a
  Write Path" carve-out; or (b) hand the collaborator a tiny, standalone, portable shell recipe
  (a curl one-liner against `POST /ingest-kos` with the project `key` field, mirroring
  `sapience-remember.sh`'s body shape) that is *not* the deployed extension script but satisfies
  the same tagging contract, kept out of the governed `rules/sapience-write-path.md` path set by
  living in the new page as a worked example rather than as reusable extension tooling.
- **Resolve the verify-step gap on `project_cid` search explicitly in the page**, rather than
  asserting it works: either (a) use `GET /v1/people/projects/suggestions` as the observable for a
  non-creator member (already a live mechanism per Ruling 5), (b) direct an owner/creator
  collaborator to confirm via the hosted web app at `app.spnc.ai` (always available, flag-independent),
  or (c) explicitly flag the `source=`/`project_cid` search-side verification as blocked on
  `REPO_LINK_FOR` for accounts where that flag is off, with a one-line pointer to
  `per-repo-scoping.md`'s existing record of that gate so a reader does not file it as a bug in
  this page's instructions.
- **Treat "run the path once on a clean Claude Code profile" as an implementation-phase action**,
  requiring a real second Sapience account (or a throwaway/test one) with accepted project
  membership, a genuinely separate `$HOME` (or at minimum a scratch git worktree with no inherited
  `.claude.json` entry), and a human in the loop to accept the Sapience web-app invite — none of
  which this research dispatch can responsibly manufacture. Flag this explicitly to the plan phase
  so the implementation plan allocates a phase for it rather than treating "write the page" as the
  whole task.

## Decisions

- Scoped this report to the Claude-Code-side wiring only; the vendor's own account/client-install
  flow is explicitly out of scope and should be pointed at, not re-documented, consistent with how
  `~/.dotfiles/docs/sapience.md` already draws that same line for the Nix-specific replacement of
  the vendor's macOS installer.
- Treated the task description's framing of point (2) ("`claude mcp add` **or** a committed
  `.mcp.json`") as presenting two documentable options, and point (4)'s "`.sapience/project.json`
  and nothing else" as the actual repo-commit decision — i.e. both registration mechanisms should
  be documented, but the one actually recommended (and the only one consistent with "nothing else
  committed") is the local/per-person `claude mcp add` form, with the committed-`.mcp.json` form
  named as an alternative a team could choose instead.
- Did not attempt to resolve the write-path-tool tension (MCP write tools being prohibited as a
  prescribed path for any instruction surface in this extension's tree vs. a plain collaborator
  having no `sapience-remember.sh`) myself; recorded it as a planning decision point with two
  named candidate resolutions, since choosing between them is a design call for the plan phase,
  not a fact this research phase can derive.
- Did not independently re-probe `REPO_LINK_FOR`'s live account-level state (whether it is still
  `""` for this account) — relied on `per-repo-scoping.md`'s own existing, explicitly-dated
  measurement rather than re-deriving it, since re-probing a vendor feature flag is outside this
  report's territory and the existing record already states it as a live, checkable claim with its
  own verifier (`scripts/verify-sapience-context-scoping.sh` covers the sibling `project=`
  foreclosure, not this one directly — no existing script re-probes `project_cid` specifically,
  which is itself worth noting to the plan phase as a possible small addition if the verify step
  ends up depending on it).

## Risks & Mitigations

- **Risk**: the plan/implementation phase prescribes an MCP write tool (`sapience_remember`) as
  the collaborator's write step, violating `rules/sapience-write-path.md`'s standing prohibition
  for any instruction surface under this extension's tree.
  **Mitigation**: resolve explicitly per the Recommendations section above (discussion-only framing,
  or a non-extension-tooling curl recipe in the page itself) before the page is written, and grep
  the finished page for the four governed tool names against the rule's own sanctioned-discussion
  criteria before considering the page done.
- **Risk**: the verify step (point 5) is documented as "search and confirm," and a future reader
  (or the test pass itself) discovers it silently fails because `REPO_LINK_FOR` is off for their
  account, reading as a defect in the page's instructions rather than a known, pre-existing vendor
  gate.
  **Mitigation**: state the `project_cid`/`REPO_LINK_FOR` gating explicitly in the page (as
  recommended above) rather than presenting search-based verification as unconditionally
  reliable.
- **Risk**: a committed `.mcp.json`, if chosen over the `claude mcp add` recommendation, is written
  carelessly (e.g. inheriting a nix-store-pinned interpreter path from this machine's own
  `~/.claude.json`, or hand-copying a token into `env`), silently violating the task's own "names
  no machine path and no secret" requirement.
  **Mitigation**: the implementation phase should test any committed `.mcp.json` by `cat`-ing it
  and confirming no `/nix/store/`, no `/home/<user>/`, and no token-shaped string appears
  literally in the file — a cheap, mechanical check given the shape is already specified above.
- **Risk**: "run the path once on a clean Claude Code profile" is attempted with an insufficiently
  clean profile (e.g. the same machine, same `~/.claude.json`, same already-registered
  `mcpServers.sapience` entry from this repository's own extension), producing a false-positive
  "it works" result that does not actually validate the documented path for a genuinely new
  collaborator.
  **Mitigation**: the implementation phase should use either a fresh scratch `$HOME` (e.g. a
  throwaway container or a `HOME=/tmp/clean-profile claude` invocation) or, at minimum, explicitly
  `claude mcp remove sapience` from every scope before starting the test pass, and should record
  which approach was used in the eventual summary artifact.

## Context Extension Recommendations

- None beyond what Recommendations already names (the new domain page itself is the context
  extension this task produces). No gap was found in existing `.claude/context/` documentation
  that this report needed to flag separately — the relevant per-repo-scoping, write-path, and
  linked-repo-policy context already exists and is directly reusable by the plan phase via the
  pointers cited throughout Findings above.

## Appendix

**Search queries / commands used**:
- `grep -rli "collaborator"` / `"claude mcp add"` / `"plain claude code"` across
  `agent-system/extensions/sapience/` and `~/.dotfiles` — confirmed no existing draft of this page.
- `python3 -c '...'` against `.claude-extensions.json` — confirmed `source_dir`, installed files,
  and the absence of a `coupled_generated_surfaces` declaration.
- Local: `claude --version`, `claude mcp --help`, `claude mcp add --help`,
  `claude mcp add-json --help` (Claude Code 2.1.337, this machine) — ground truth for the CLI
  surface documented under External Resources.
- WebSearch: `"Claude Code .mcp.json environment variable expansion ${HOME} command path"`;
  `"Claude Code MCP configuration scope project user local .mcp.json committed repository"`.
- WebFetch: `https://code.claude.com/docs/en/mcp-configuration` (first 100,000 of ~188,873
  characters; scopes, `${VAR}` expansion, `${CLAUDE_PROJECT_DIR}`, approval-in-untrusted-folder
  behavior — the remainder of the page was not needed for this report's scope).

**Files read in full or in substantial part**: `agent-system/extensions/sapience/README.md`,
`EXTENSION.md`, `manifest.json`, `settings-fragment.json`, `index-entries.json`,
`scripts/setup-sapience-mcp.sh`, `scripts/sapience-remember.sh` (header),
`scripts/sapience-retrieve.sh` (header), `scripts/sapience-project-bind.sh` (header),
`context/project/sapience/domain/{per-repo-scoping.md, linked-repo-write-policy.md,
vault-model.md, review-gate-boundary.md, injection-site-scoping.md, subagent-orientation.md}`,
`.claude/rules/sapience-write-path.md`, `~/.dotfiles/docs/sapience.md` (in full),
`~/.dotfiles/modules/home/services/sapience.nix` (lines 1-70).
