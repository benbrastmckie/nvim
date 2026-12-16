Task management and agent orchestration for project development. For comprehensive documentation, see `.claude/docs/docs-README.md`.

## Quick Reference

- **Task List**: `specs/TODO.md`
- **Machine State**: `specs/state.json`
- **Architecture**: `.claude/docs/docs-README.md`

## Project Structure

```
.                         # Repository root
├── specs/               # Task management artifacts
│   ├── TODO.md         # Task list
│   ├── state.json      # Task state
│   └── {NNN}_{SLUG}/   # Task directories
└── .claude/             # Claude Code configuration
    ├── commands/       # Slash commands
    ├── skills/         # Skill definitions
    ├── agents/         # Agent definitions
    ├── rules/          # Auto-applied rules
    └── context/        # Domain knowledge
```

**Project-specific structure**: See `.claude/context/repo/project-overview.md` for details about this repository's layout.

**New repository setup**: If project-overview.md doesn't exist or contains the generic template notice (`<!-- GENERIC TEMPLATE`), run `/project-overview` to interactively scan the repository and create a generation task. See `.claude/context/repo/update-project.md` for guidance.

## Task Management

### Status Markers
- `[NOT STARTED]` - Initial state
- `[RESEARCHING]` -> `[RESEARCHED]` - Research phase
- `[PLANNING]` -> `[PLANNED]` - Planning phase
- `[IMPLEMENTING]` -> `[COMPLETED]` - Standard implementation terminus (general, meta, markdown, cslib, and all other non-pr task types)
- `[IMPLEMENTING]` -> `[PR READY]` -> `[COMPLETED]` - type=pr only: implementation + PR submission phase
- `[PR READY]` -> `[IMPLEMENTING]` - type=pr only: if PR review finds issues (re-dispatch)
- `[ABANDONED]`, `[EXPANDED]` - Terminal states (no further transitions)
- `[BLOCKED]`, `[PARTIAL]` - Exception states (non-terminal; any command can resume from these)
- `[HOLD]` - Paused state (non-terminal, NOT resumable by any ordinary command). Resuming it
  costs at most one interactive acceptance via `/orchestrate`'s batched question ("Admit for one
  dispatch" / "Keep held") -- never a hand-run script; the hold is preserved afterward. An
  operator may still lift it via `update-task-status.sh preflight ... unhold`; `hold_until_condition`
  is the one auto-lift exception. See `docs/architecture/task-status-model.md`.

These are *resting* states. A status value passed to `update-task-status.sh` as a target argument
is not always the value that persists — see `.claude/context/standards/status-markers.md`'s
"Target Arguments vs. Resting States" subsection for the full rule and the concrete
`postflight:pr_ready -> completed` mapping it names.

### Artifact Paths
```
specs/{NNN}_{SLUG}/
├── reports/MM_{short-slug}.md
├── plans/MM_{short-slug}.md
└── summaries/MM_{short-slug}-summary.md
```
`{NNN}` = 3-digit zero-padded task directory numbers, `{DATE}` = YYYYMMDD.

**Naming Convention**: Artifacts use `MM_{short-slug}.md` format:
- `MM` = Zero-padded sequence number within task (01, 02, 03...)
- `{short-slug}` = 3-5 word kebab-case description extracted from task title
- Examples: `01_configure-lsp-python.md`, `02_implementation-plan.md`, `03_execution-summary.md`

**Note**: Task numbers remain unpadded (`{N}`) in TODO.md entries, state.json values, and commit messages. Only directory names and artifact sequence numbers use zero-padding for lexicographic sorting.

**System-Specific Naming**: Task directories use different prefixes by system:
- **Claude Code** (.claude/): `specs/{NNN}_{SLUG}/` (no prefix)
- **OpenCode** (.opencode/): `specs/OC_{NNN}_{SLUG}/` (OC_ prefix)

This distinction enables identification of which system created each task.

### Task-Type-Based Routing

**Core Task Types** (always available):

These task types route directly to agents via `skill-orchestrate`'s dispatch
(`command-route-agent.sh`), not through a dedicated research/plan/implement skill layer.

| Task Type | Research Agent | Plan Agent | Implementation Agent | Tools |
|-----------|-----------------|------------|-----------------------|-------|
| `general` | `general-research-agent` | `planner-agent` | `general-implementation-agent` | WebSearch, WebFetch, Read, Write, Edit, Bash |
| `meta` | `general-research-agent` | `planner-agent` | `general-implementation-agent` | Read, Grep, Glob, Write, Edit |
| `markdown` | `general-research-agent` | `planner-agent` | `general-implementation-agent` | Read, Write, Edit |

**Extension Task Types** (available when extensions are loaded via the extension picker):

Extensions provide additional task type support (lean4, latex, typst, python, nix, web, solver, epi, formal, founder, present, etc.). See `.claude/extensions/*/manifest.json` for available extensions and their capabilities.

When an extension is loaded, its routing entries are merged into the command tables and context index.

Extensions can declare dependencies on other extensions via the `dependencies` array in manifest.json. Dependencies are auto-loaded silently when the parent extension is loaded, with circular detection and a depth limit of 5. See `.claude/context/guides/extension-development.md` for details.

Extensions may also declare lifecycle hooks in a top-level `hooks` object in `manifest.json` (distinct from `provides.hooks` which are file-copy targets). Hook scripts run at skill lifecycle stages (preflight, context_injection, verification, postflight) via `skill-base.sh`. See `.claude/docs/guides/creating-extensions.md#lifecycle-hooks` for the hook schema and execution contract.

Extensions can register `keyword_overrides` in their manifest.json to automatically detect their task type from keywords in the task description during `/task` creation. See `.claude/context/guides/extension-development.md` for the keyword_overrides schema.

## Command Reference

All commands use checkpoint-based execution: GATE IN (preflight) -> DELEGATE (skill/agent) -> GATE OUT (postflight) -> COMMIT.

| Command | Usage | Description |
|---------|-------|-------------|
| `/task` | `/task "Description"` | Create task |
| `/task` | `/task --recover N`, `--expand N`, `--sync`, `--abandon N` | Manage tasks |
| `/revise` | `/revise N` | Create new plan version |
| `/review` | `/review` | Analyze codebase, or brief |
| `/project-overview` | `/project-overview` | Interactive repo scan and project-overview.md generation |
| `/todo` | `/todo` | Archive completed/abandoned tasks, sync repository metrics |
| `/meta` | `/meta` | System builder for .claude/ changes |
| `/fix-it` | `/fix-it [PATH...]` | Scan for FIX:/NOTE:/TODO:/QUESTION: tags |
| `/fix` | `/fix [filter]` | Fix a run's open items directly, filing a task for the rest (see `/fix-it` for source comment tags) |
| `/zulip` | `/zulip <zulip-url> [output-path]` | Fetch a Zulip thread via API and write formatted JSON to a file |
| `/refresh` | `/refresh [--dry-run] [--force]` | Clean orphaned processes and old files |
| `/orchestrate` | `/orchestrate N[,N-N] [--lit] [--research] [--plan] [--implement]` | Drive task(s) autonomously through full lifecycle (no confirmation gates). See `.claude/docs/architecture/orchestrate-state-machine.md` for forcing-flag and cycle-budget semantics. |
| `/next` | `/next [goal]` | Suggest the next admissible batch from a cold start, optionally scoped to one `active_topics` or `roadmap_milestones[].id` entry, ending in at most one approval gate that lands a proposed dependency edge via the existing `--write-edges` path |
| `/spawn` | `/spawn N [blocker description]` | Spawn new tasks to unblock a blocked task |
| `/telemetry` | `/telemetry --meta\|--review "<question>"\|--dream` | Cross-repo agent-system improvement proposals, read-only ad hoc telemetry inquiry, and speculative prompt-history theme surfacing |
| `/roadmap` | `/roadmap [instruction]` | Maintain the `roadmap_milestones`/`primary_goals`/`roadmap_context` entries `specs/ROADMAP.md` renders from -- full pass with no argument, scoped to a quoted instruction otherwise |
| `/recap` | `/recap` | Speak the latest `/orchestrate` run's recap through piper, or print it (user-only) |

### Batching

Batching is the default, not an optimization: shared file territory is a reason to batch, never
separate, even serialized to width 1. On an unordered overlap, add the edge
(`update-task-status.sh --depends-on-add`) and run as a sequence, not a bare exclusion. See
`.claude/context/patterns/multi-task-operations.md` for syntax/dispatch and
`.claude/context/patterns/batch-orchestration-guardrails.md`'s "Batching Is the Default" section.

### Utility Scripts

Standalone scripts not invoked as part of the normal research/plan/implement/postflight
lifecycle (repo-health probes, doc/contract lints, one-shot migrations, install helpers) are
catalogued, unabridged, in `.claude/docs/reference/utility-scripts-inventory.md` rather than
injected eagerly here.

## State Synchronization

See `.claude/rules/state-management.md` for the state.json schema, `default_task_type` precedence, completion workflow, and vault operation (task number reset) mechanics.

A returning agent's assertion about `specs/state.json` content is unverified until re-read, and
must never be relayed to a user or operator as settled fact — a `state_claim_reads` entry (or its
absence) is evidence of what the agent believed at read time, not a guarantee about current
state, whether or not the field is populated. See
`.claude/context/contracts/state-claim-freshness.md` for the full mechanism and rationale.

## Git Commit Conventions

Format: `task {N}: {action}` with session ID in body.
```
task {N}: complete research

Session: sess_1736700000_abc123
```

Standard actions: `create`, `complete research`, `create implementation plan`, `phase {P}: {name}`, `complete implementation`.

## Skill-to-Agent Mapping

Per-skill/per-agent purpose descriptions and model tiers are provided natively by the harness's
own Skill and Agent tool listings, injected free every session — they are not restated here. Each
agent's own file frontmatter (`description:`, `model:`) is the durable source. The table below
keeps only the Skill -> Agent pairing, which the harness does not provide.

| Skill | Agent |
|-------|-------|
| skill-meta | meta-builder-agent |
| skill-status-sync | (direct execution) |
| skill-refresh | (direct execution) |
| skill-reviser | reviser-agent |
| skill-spawn | spawn-agent |
| skill-roadmap | roadmap-agent |
| skill-orchestrate | (direct execution) |
| skill-next | (direct execution) |
| skill-git-workflow | (direct execution) |
| skill-fix-it | (direct execution) |
| skill-fix | (direct execution) |
| skill-zulip | (direct execution) |
| skill-project-overview | (direct execution) |
| skill-telemetry | (direct execution) |
| /review | (direct execution) — code-reviewer-agent; scout-agent (brief) |

**Model Enforcement**: Agents declare preferred models via `model:` frontmatter using a tiered policy (Opus for deep-reasoning agents, Sonnet for workers), overridable per-invocation by independent effort (`--fast`, `--hard`) and model (`--haiku`, `--sonnet`, `--opus`, `--fable`) flags. See `.claude/docs/reference/standards/agent-frontmatter-standard.md` for the full tier table and flag semantics.

**User-Only Skills**: Skills marked as "user-only" cannot be invoked by agents. These are for human-controlled operations like deployment.

**Extension Skills**: When extensions are loaded, additional skill-to-agent mappings are added (e.g., skill-{domain}-research -> {domain}-research-agent). Extension task types use bare values (e.g., `python`) or compound values (e.g., `present:grant`) for sub-routing.

## Hard Mode (`--hard`)

Hard mode activates 9 behavioral contracts (H2-H9: anti-analysis, reference grounding,
adversarial verification, divergence audit, convergence policing, territory contracts, phase
sizing, wrap-up discipline) distilled from high-complexity task orchestration, at roughly a
3-5x cost multiplier. Composable with model flags (`--hard --opus`, `--hard --fable`) and with
per-domain contract injection (`hard_contracts`); per-invocation only, no sticky state.
`--hard` dispatches the SAME agent as standard mode — there is no separate `-hard`-suffixed
agent any more — with domain-specific behavioral contracts injected into the dispatch prompt via
`orchestrate-build-dispatch.sh`'s Stage 3.5, resolved by `scripts/lib/manifest-routing-lib.sh`'s
`routing_lookup_flat()`. See `context/guides/hard-mode-routing.md` for the full technique list,
the "when to use" criteria, and the contract-injection detail, and
`context/guides/manifest-routing-schema.md` for the full routing model.

## Literature Mode (`--lit`) — Extension Pointer

Full `--lit` documentation lives in the literature extension's merge source
(`agent-system/extensions/literature/merge-sources/claudemd.md`); when that extension is loaded,
its own `## Literature Mode (--lit)` section is merged in below with the complete contract. See
`context/patterns/context-discovery.md` for the general context-loading model.

## Rules References

Core rules (auto-applied by file path):
- `.claude/rules/state-management.md` - Task state patterns (specs/**)
- `.claude/rules/git-workflow.md` - Commit conventions
- `.claude/rules/error-handling.md` - Error recovery (.claude/**)
- `.claude/rules/artifact-formats.md` - Report/plan formats (specs/**)
- `.claude/rules/workflows.md` - Command lifecycle (.claude/**)
- `.claude/rules/plan-format-enforcement.md` - Plan format checklist (specs/**)
- `.claude/rules/no-task-references-in-deliverables.md` - No task-number citations outside specs/**
- `.claude/rules/no-record-versioning-in-deliverables.md` - Deliverables state the current design only, never their own draft history
- `.claude/rules/source-store-deploy-boundary.md` - .claude/** is a disposable deploy artifact; resolve the source store via .claude-extensions.json's source_dir and edit there instead

**Extension Rules**: When extensions are loaded, additional rules are added (e.g., {domain}-rules.md for domain-specific development).

**This list is a curated subset, not the sole loading path**: `.claude/rules/*.md` files are
additionally auto-loaded natively by the Claude Code harness whenever a touched or referenced
path matches their own YAML `paths:` frontmatter glob — a mechanism completely independent of
this `@`-import list. A rule absent from the list above (e.g. `pr-prohibition.md`, whose
`paths: "**/*"` glob matches every path) is not thereby unwired; check its frontmatter before
concluding a rule file is dead.

## Context Discovery

See `.claude/context/patterns/context-discovery.md` for the full three-layer discovery model, the adaptive query pattern, and multi-layer discovery examples.

## Context Architecture

See `.claude/context/architecture/context-layers.md` for the full five-layer context model and the "Where to store new content" decision tree.

## Context Imports

Core context (always available):
- `.claude/context/repo/project-overview.md`
- `README.md`

**Extension Context**: Available when extensions are loaded via the extension picker. Query `index.json` for extension-specific context files.

## Multi-Task Creation Standards

See `.claude/docs/reference/standards/multi-task-creation-standard.md` for the full 8-component pattern, per-command compliance table, and reference implementation.

## Error Handling

- **On failure**: Keep task in current status, log via `issue-record.sh`, preserve partial progress
- **On timeout**: Mark phase [PARTIAL], next `/orchestrate` (or resumed dispatch) picks up from there
- **Git failures**: Non-blocking (logged, not fatal)

## jq Command Safety

Claude Code Issue #1132 causes jq parse errors when using `!=` operator (escaped as `\!=`).

**Safe pattern**: Use `select(.type == "X" | not)` instead of `select(.type != "X")`

```bash
# SAFE - use "| not" pattern
select(.type == "plan" | not)

# UNSAFE - gets escaped as \!=
select(.type != "plan")
```

Full documentation: `.claude/context/patterns/jq-escaping-workarounds.md`

Piping an entire JSON file through jq also reflows every record's formatting regardless of
which fields the filter targets; see that same file's "jq Rewrites Reflow Unrelated JSON
Formatting" section for the checkable trigger condition and the copyable recipe.

## Bounded Block Edits

A multi-line block edit that reconstructs the file from string slices of its own content, rather
than replacing identified lines in place, risks silently duplicating or dropping a region. Prefer
the `Edit` tool with a unique `old_string` for a small edit.

Full documentation: `.claude/context/patterns/bounded-block-edit.md`

## Syncprotect

The `.syncprotect` file at the **project root** (not inside `.claude/`) lists relative paths
(one per line, `#`-comments and blanks ignored) that sync operations (a full
`[Reload All]`/`[Regenerate]`, `deploy-headless.sh`, or an individual `Ctrl-l` update) must never
overwrite. See `.claude/context/guides/loader-reference.md` for the full detail.

## Important Notes

- Update status BEFORE starting work (preflight) and AFTER completing (postflight)
- state.json = machine truth, TODO.md = user visibility
- All skills use lazy context loading: plain backticked path references resolved on demand (never eager `@`-imports)
- Session ID format: `sess_{timestamp}_{random}` - generated at GATE IN, included in commits
