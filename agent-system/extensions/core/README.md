# Core Extension

Foundational system payload providing the base agent infrastructure for Claude Code. Unlike domain extensions (nix, neovim, formal), core is always active and requires no installation or loading. It supplies all commands, agents, rules, skills, scripts, hooks, context, and templates that power the task management and agent orchestration workflow.

## Overview

| Category | Count | Description |
|----------|-------|-------------|
| Commands | 17 | Full task lifecycle from creation through archival |
| Agents | 8 | Research, implementation, planning, review, meta, revision, spawn |
| Skills | 16 | Orchestration, team mode, utilities, and domain routing |
| Rules | 6 | Auto-applied rules for state, git, artifacts, workflows, errors |
| Scripts | 202 | Validation, memory, extension management, hooks, linting |
| Hooks | 26 | Session logging, notifications, validation |
| Context | 15+ dirs | Architecture, patterns, guides, schemas, workflows, reference |
| Docs | 23+ files | Standards documentation, architecture guides, templates |
| Templates | 3 | CLAUDE.md header, extension README template, settings.json |

## Always Active

Core is not a domain extension and is never loaded via the extension picker. It is the foundational layer that the extension loader itself depends on. All other extensions build upon core's commands, agents, and orchestration infrastructure. There is no `enable`/`disable` toggle -- core is always present.

## Commands

All 21 commands use checkpoint-based execution: GATE IN (preflight) -> DELEGATE (skill/agent) -> GATE OUT (postflight) -> COMMIT. (`/please` is the one exception: it is a direct-execution, user-only confirmation surface with no GATE IN/OUT lifecycle of its own — see its own doc.)

| Command | Usage | Description |
|---------|-------|-------------|
| `/task` | `/task "Description"` | Create, recover, expand, sync, or abandon tasks |
| `/please` | `/please push origin feature-x` | Authorize one otherwise-blocked git push or destructive action for this invocation (user-only) |
| research phase | `/orchestrate N --research [focus]` | Research task(s), route by task type |
| plan phase | `/orchestrate N --plan` | Create phased implementation plan(s) |
| implement phase | `/orchestrate N --implement` | Execute plan(s) with phase resume support |
| `/todo` | `/todo` | Archive completed/abandoned tasks, sync metrics |
| `/meta` | `/meta` | Interactive system builder for .claude/ changes |
| `/review` | `/review` | Analyze codebase and create analysis reports |
| `/revise` | `/revise N` | Create new plan version or update description |
| `/fix-it` | `/fix-it [PATH...]` | Scan for FIX:/NOTE:/TODO:/QUESTION: tags |
| `/fix` | `/fix [free-text filter]` | Fix a run's still-open items directly, filing a task for anything that needs research first (see `/fix-it` for source comment tags instead) |
| `/refresh` | `/refresh` | Clean orphaned processes and old files |
| `/spawn` | `/spawn N` | Spawn new tasks to unblock a blocked task |
| `/next` | `/next [goal]` | Suggest the next admissible batch from a cold start, optionally scoped to a goal, ending in at most one approval gate that lands a proposed dependency edge |
| `/roadmap` | `/roadmap [instruction]` | Maintain the goal, milestone and batch entries specs/ROADMAP.md renders from |
| `/telemetry` | `/telemetry --meta\|--review "<question>"\|--dream\|--causes` | Cross-repo improvement proposals, ad hoc telemetry inquiry, prompt-history theme surfacing, and a read-only per-cause report over the issue ledger |
| `/slice` | `/slice [description]` | Propose, build, and track a stack of reviewable slices cut from the current work ref against a chosen target (user-only) |
| `/project-overview` | `/project-overview` | Interactive repo scan and project-overview.md generation |
| `/tag` | `/tag` | Create semantic version tag (user-only) |
| `/recap` | `/recap` | Speak the latest `/orchestrate` run's recap through piper, or print it (user-only) |
| `/scribe` | `/scribe N` / `/scribe` | Run the per-task postflight documentation pass for task N, or report read-only which declared layers are stale against the working tree |
| `/zulip` | `/zulip` | Fetch a Zulip thread via API and write formatted JSON to a file |

Multi-task syntax: the research, plan, and implement phases (dispatched via `/orchestrate`) accept comma-separated and range task numbers (e.g., `/orchestrate 7,22-24 --research`). Flags like `--force`, `--fast`, `--hard` modify behavior.

## Agents

| Agent | Purpose |
|-------|---------|
| general-research-agent | General web/codebase research |
| general-implementation-agent | General file implementation |
| planner-agent | Implementation plan creation |
| meta-builder-agent | System building and meta tasks |
| code-reviewer-agent | Code quality assessment and review |
| reviser-agent | Plan revision with research synthesis |
| spawn-agent | Blocker analysis and task decomposition |
| scout-agent | Read-only strategic orientation brief, dispatched on demand from `/review --brief` |
| scribe-agent | Per-task postflight documentation pass: reconciles due layers, runs their lint, commits, and drafts PR-body/comment prose |

Agent definitions include an `agents/README.md` documenting the shared agent frontmatter standard.

## Architecture

```
core/
├── manifest.json              # Extension configuration
├── merge-sources/claudemd.md  # CLAUDE.md merge content (core has no EXTENSION.md -- see
│                               #   merge_targets.claudemd.source in manifest.json)
├── index-entries.json         # Context discovery entries
├── README.md                  # This file
│
├── agents/                    # 9 agent definitions
│   ├── general-research-agent.md
│   ├── general-implementation-agent.md
│   ├── planner-agent.md
│   ├── meta-builder-agent.md
│   ├── code-reviewer-agent.md
│   ├── reviser-agent.md
│   ├── spawn-agent.md
│   ├── scout-agent.md
│   ├── scribe-agent.md
│   └── README.md
│
├── commands/                  # 20 slash command definitions
│   ├── task.md, orchestrate.md, revise.md, review.md
│   ├── todo.md, meta.md, roadmap.md, telemetry.md, next.md
│   ├── fix-it.md, fix.md, refresh.md, zulip.md, recap.md
│   ├── spawn.md, slice.md, please.md, project-overview.md, tag.md
│   ├── scribe.md
│   └── (each defines preflight, delegation, postflight)
│
├── skills/                    # 17 skill wrappers
│   ├── skill-orchestrate/     # Autonomous lifecycle state machine (/orchestrate command)
│   ├── skill-next/            # Next-batch suggestion + one-gate edge write (/next command)
│   ├── skill-meta/            # System building
│   ├── skill-status-sync/     # Atomic status updates
│   ├── skill-tag/             # Version tagging (user-only)
│   ├── skill-refresh/         # Process cleanup
│   ├── skill-reviser/         # Plan revision
│   ├── skill-spawn/           # Blocker decomposition
│   ├── skill-git-workflow/    # Scoped git commits
│   ├── skill-fix-it/          # Tag scanning
│   ├── skill-fix/             # Run-issue disposition
│   ├── skill-roadmap/         # Milestone entry maintenance
│   ├── skill-scribe/          # Per-task postflight documentation pass (/scribe command)
│   ├── skill-telemetry/       # Cross-repo improvement proposals
│   ├── skill-project-overview/ # Repository analysis
│   ├── skill-recap/           # Spoken run recap (user-only)
│   └── skill-zulip/           # Zulip thread fetch
│
├── rules/                     # 11 auto-applied rules
│   ├── artifact-formats.md
│   ├── error-handling.md
│   ├── git-workflow.md
│   ├── no-record-versioning-in-deliverables.md
│   ├── no-task-references-in-deliverables.md
│   ├── plan-format-enforcement.md
│   ├── project-overview-detection.md
│   ├── pr-prohibition.md
│   ├── source-store-deploy-boundary.md
│   ├── state-management.md
│   └── workflows.md
│
├── scripts/                   # 200 utility scripts
│   ├── check-extension-docs.sh, export-to-markdown.sh
│   ├── install-extension.sh, uninstall-extension.sh
│   ├── events-query.sh, validate-*.sh
│   └── lint/
│
├── hooks/                     # 26 lifecycle hooks
│   ├── log-session.sh, post-command.sh
│   ├── subagent-postflight.sh
│   ├── validate-plan-write.sh, validate-state-sync.sh
│   ├── tts-notify.sh
│   └── wezterm-*.sh
│
├── context/                   # 15+ context directories
│   ├── architecture/, patterns/, guides/
│   ├── formats/, schemas/, standards/
│   ├── workflows/, processes/, templates/
│   ├── meta/, orchestration/, reference/
│   ├── repo/, troubleshooting/, checkpoints/
│   └── routing.md, validation.md, index.schema.json
│
├── docs/                      # Standards documentation
│   ├── README.md, architecture/, examples/
│   ├── guides/, reference/, templates/
│   └── docs-README.md
│
├── templates/                 # Scaffolding templates
│   ├── claudemd-header.md
│   ├── extension-readme-template.md
│   └── settings.json
│
├── systemd/                   # Systemd units
│   ├── claude-refresh.service
│   └── claude-refresh.timer
│
├── merge-sources/             # CLAUDE.md merge content
│   └── claudemd.md
│
└── root-files/                # Root-level config files
    ├── settings.json
    ├── settings.local.json
    └── .gitignore
```

## No Task-Type Routing

Core provides no task-type routing block in its manifest. This is intentional: core is not a domain extension and does not handle specific task types. The three core task types (`general`, `meta`, `markdown`) are hardcoded in the orchestrator's routing logic rather than declared via manifest routing entries. Domain extensions (nix, neovim, formal, etc.) declare their own routing blocks to register additional task types.

## Intentionally Omitted Sections

The following sections common to domain extension READMEs are omitted because they do not apply to core:

- **Installation**: Core is always active; no installation step exists.
- **MCP Tool Setup**: Core uses no MCP tools directly.
- **Language Routing**: Core has no domain-specific language routing.
- **Workflow**: Core defines the workflow infrastructure itself; individual command workflows are documented in each command definition.
- **Skill-Agent Mapping**: The full mapping table is in `.claude/CLAUDE.md` and would be redundant here.
- **Output Artifacts**: Artifacts are task-specific, not core-specific.
- **Key Patterns**: Patterns are documented in `context/patterns/` and `docs/`.

## Related Documentation

- `.claude/CLAUDE.md` - Agent system configuration and command reference (core's claudemd merge
  source is `agent-system/extensions/core/merge-sources/claudemd.md`, not an `EXTENSION.md` --
  core has none; see `docs/reference/standards/extension-slim-standard.md`'s "Resource-Only /
  Non-EXTENSION.md-Source Extensions" note)
- `.claude/docs/docs-README.md` - Standards documentation index
- `.claude/context/index.json` - Context discovery index
- `.claude-extensions.json` (project root) - Extension registry
