# Translation Extension

Shell-to-TypeScript port pipeline: staged port research that reads a named reference revision
rather than the live tree, port-phase sizing that survives a dropped implementation dispatch,
an equivalence case list proving carried-versus-dropped behaviour, and a module-layering lint
over a machine-readable layering map. Layered on top of the `typescript` extension rather than
duplicating it: this extension adds the porting discipline, `typescript` supplies the language
and tooling context underneath it.

## Overview

| Task Type | Agent | Purpose |
|-----------|-------|---------|
| `typescript:port` | port-research-agent | Port research: reference-revision reads, case census |
| `typescript:port` | planner-agent | Port planning (shared core planner; see Known Limitation) |
| `typescript:port` | port-implementation-agent | Port implementation: staged module cutover |

## What This Add-On Reuses From `typescript`

Declaring `dependencies: ["core", "typescript"]` auto-loads the `typescript` extension, which
supplies the generic TypeScript language context this add-on never duplicates: the style guide,
`tsconfig.json` reference, module-system reference, path-alias and Zod patterns, the `tsc` CLI
guide, package-manager detection, and the `typescript-adversarial-verification.md` hard contract.

This add-on adds, on top of that: the two port-specific agents and their two thin skill
wrappers, the port equivalence contract and its validator, the module-layering lint and its
schema, and the thirteen `project/translation` context files covering the shell-to-typed idiom
mapping and the pipeline's own staging discipline.

## Installation

Loaded via the extension picker (auto-loads `typescript`, its own declared dependency). Once
loaded, `typescript:port` becomes a recognized task type.

## Commands

No dedicated commands. Use the core research, plan, and implement phases (dispatched via
`/orchestrate`) with `task_type: "typescript:port"`.

## Skill-Agent Mapping

| Skill | Agent | Purpose |
|-------|-------|---------|
| skill-port-research | port-research-agent | Reference-revision reads, case census |
| skill-port-implementation | port-implementation-agent | Staged module cutover |

The plan phase routes to core's shared `planner-agent`, not to a port-specific planning agent --
see `context/project/translation/patterns/port-phase-sizing.md`'s own `plan-authoring` context
tagging for how the shared planner picks up port-specific phase-sizing guidance without this
extension adding a second planning agent.

## File Inventory

```
translation/
  manifest.json                                                  # Name, version, provides, routing, merge_targets, hard_contracts
  EXTENSION.md                                                    # CLAUDE.md source content
  README.md                                                       # This file
  index-entries.json                                              # Context index entries
  opencode-agents.json                                            # OpenCode agent definitions
  agents/port-research-agent.md                                   # Reference-revision reads, reference-case census
  agents/port-implementation-agent.md                             # Staged module cutover, one commit per phase
  skills/skill-port-research/SKILL.md                              # Thin research lifecycle wrapper
  skills/skill-port-implementation/SKILL.md                        # Thin implementation lifecycle wrapper
  context/contracts/port-equivalence-case-list.md                 # Case-list schema: counts, self-check, dropped-reason enum, validator interface
  context/project/translation/README.md                           # Pointer index for this tree
  context/project/translation/domain/argument-parsing.md
  context/project/translation/domain/exit-code-conventions.md
  context/project/translation/domain/jq-to-typed-data.md
  context/project/translation/domain/flock-to-typed-lock.md
  context/project/translation/domain/subprocess-policy.md
  context/project/translation/patterns/port-pipeline-stages.md
  context/project/translation/patterns/port-phase-sizing.md       # Commit-per-phase; the closing trio split into three phases
  context/project/translation/patterns/shell-native-seam.md
  context/project/translation/patterns/test-strategy-translation.md
  context/project/translation/patterns/known-failing-ledger.md
  context/project/translation/patterns/shared-registration-census.md
  context/project/translation/standards/module-map-schema.md
  scripts/port-case-list-validate.sh                              # Validates a case list against the contract above
  scripts/port-layering-lint.sh                                   # Implements module-map-schema.md's two checks
  scripts/translation-verify.sh                                   # The "verification" hook: delegates to typescript-verify.sh, then runs both lints
  scripts/tests/test-port-case-list-validate.sh                   # Validator suite: two negative controls plus the conforming/altered-subtotal pair
  scripts/tests/test-port-layering-lint.sh                        # Layering-lint suite: three negative controls plus the import_layers-mismatch case
  scripts/tests/test-translation-verify.sh                        # Hook suite: both delegate resolution forms, a mutation check, and both lint sub-checks
```

`check-extension-docs.sh` carries no dedicated `translation` block; the `FAIL:` lines a
drift-only diff may still report are produced by its generic manifest-entry rules (Gate 3),
reported under `[translation]` the same way any extension's missing-on-disk entry is, and
resolve once the source edits above are deployed. See Deliberately Omitted below for what
genuinely remains absent.

## Known Limitation

`detect_task_type()` evaluates its meta strong-anchor check before the `keyword_overrides` scan.
The meta anchor set, read at the mechanism's own source
(`scripts/lib/task-type-detect.sh`'s `_dtd_strong_anchor_meta`), is the literal list `.claude/`,
`agent-system`, `agent system`, `skill.md`, `claude.md`, `manifest.json`, `state.json`,
`slash command`, `subagent`, `task_type`, `keyword_overrides`, plus the `skill-<word>` /
`<word>-agent` hyphenated-compound pattern and a leading-slash command token. **`specs/` is not
a member of this list** -- a port task description naming `.claude/`, `manifest.json`, or any
`*-agent` token resolves to `meta` regardless of how many of this extension's own
`keyword_overrides` keywords it also contains, because the meta check runs first and short-
circuits the scan. A port task description that must avoid this misroute should state its intent
using this extension's own keyword set (see `manifest.json`'s `keyword_overrides` entry) while
avoiding every literal above, or declare `task_type: "typescript:port"` explicitly rather than
relying on keyword detection.

## Deliberately Omitted

- No `settings-fragment.json`, `templates/`, or `mcp-fragment.json` -- nothing MCP- or
  permission-specific to configure, and no fixed project shape to scaffold.

## References

- The closed design record settling this extension's shape (plan, "The Extension Design"
  section, and its research report).
- [TypeScript Handbook](https://www.typescriptlang.org/docs/handbook/intro.html) (via the
  `typescript` dependency)
