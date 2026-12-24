# Logos Extension

House rules for a Logos manual written in Typst: a numbered rule inventory (`L1`–`L41`), a
nine-lint checker, and a path-scoped rule file, so every writing and reviewing agent working
under a `typst/` directory that adopts this house style looks back to one set of conventions.
Layered on top of the `typst` extension rather than duplicating it: this extension adds the
house-style discipline, `typst` supplies the underlying language and tooling context beneath it.

## Overview

| Task Type | Agent | Purpose |
|-----------|-------|---------|
| `logos` | typst-research-agent | House-style-aware Typst document research |
| `logos` | planner-agent | Planning (shared core planner) |
| `logos` | typst-implementation-agent | House-style-aware Typst document implementation |

## What This Add-On Reuses From `typst`

Declaring `dependencies: ["core", "typst"]` auto-loads the `typst` extension, which supplies the
generic Typst language and compilation context this add-on never duplicates: compilation
standards, package usage, general semantic-element guidance, and the two base `typst` lints
(`typst-element-lint.sh`, `chapter-quality-check.sh`). `logos` provides **no agents of its own**
— every dispatch for `task_type: "logos"` reuses `typst-research-agent`,
`typst-implementation-agent`, and core's shared `planner-agent`; routing a task type to another
domain extension's agents is the mechanism `manifest.json`'s `routing_agents` entry uses, and
it is what unlocks this extension's own `hooks.verification` entry without duplicating
`typst`'s agent pair.

This add-on adds, on top of that: the fifteen `context/project/logos/` files covering the
numbered rule inventory, the nine-environment decision procedure, the reserved-terminology
list, and the seven-pass revision protocol; the path-scoped rule file `rules/logos-manual.md`;
and the nine-lint checker.

## Per-Document `STYLE.md` Boundary

This extension states the **shared floor** every Logos manual under this house style follows
and the escape **mechanisms** a document may use (`#gloss` for a term ahead of its definition,
per-invocation lint flags for exemption inputs) — never one document's particular exemption
list. A consuming document's own `STYLE.md` states where, within that shared floor, it departs
or adds a rule of its own; this extension's rule file and lints never encode one document's
particular choice, because doing so would tighten another document's own, already-passing,
convention. See `context/project/logos/README.md`'s "Scope boundary against `typst`" section
for the companion boundary against the base extension.

## Installation

Loaded via the extension picker (auto-loads `typst`, its own declared dependency). Once loaded,
`logos` becomes a recognized task type, and `rules/logos-manual.md` reaches any dispatch editing
a file under `typst/**/*.typ`.

## Commands

No dedicated commands. Use the core research, plan, and implement phases (dispatched via
`/orchestrate`) with `task_type: "logos"`.

## Lint and Hook Entry Points

- `scripts/logos-manual-lint.sh` — the nine mechanical lints (`imports`, `semicolons`,
  `proof-placement`, `lean-names`, `term-order`, `notation-order`, `forward-refs`,
  `missing-proofs`, `term-registry`) over one document directory. `bash
  scripts/logos-manual-lint.sh --help` for its flags.
- `scripts/logos-verify.sh` — the `hooks.verification` entry point: locates every document
  directory under a repository's `typst/` tree and runs the lint over each.
- `scripts/lib/logos-prose-stream.awk` — the running-text/code filter the text lints share.
- `scripts/lib/logos-lint-harness.typ` — the generic compiled-document query helper the three
  compile-dependent lints (`term-order`, `forward-refs`, `term-registry`) share.
- `scripts/lib/logos-lean-index.awk` — the self-contained Lean declaration indexer `lean-names`
  resolves pointers against.
- `scripts/tests/test-logos-manual-lint.sh` — the lint's own test suite: a compliant and a
  non-compliant case per mechanical rule, built from fixtures inline.

## Skill-Agent Mapping

No skills of its own. Dispatch goes through core's direct research/plan/implement execution,
routed per `manifest.json`'s `routing_agents` entry to `typst-research-agent`, `planner-agent`,
and `typst-implementation-agent`.

## File Inventory

```
logos/
  manifest.json                                              # Name, version, provides, routing, hooks, keyword overrides, merge_targets
  EXTENSION.md                                                # CLAUDE.md source content
  README.md                                                   # This file
  index-entries.json                                          # Context index entries
  rules/logos-manual.md                                       # Path-scoped rule file (typst/**/*.typ)
  scripts/logos-manual-lint.sh                                # The nine mechanical lints
  scripts/logos-verify.sh                                     # hooks.verification entry point
  scripts/lib/logos-prose-stream.awk                          # Running-text/code filter
  scripts/lib/logos-lint-harness.typ                          # Compiled-document query helper
  scripts/lib/logos-lean-index.awk                            # Self-contained Lean declaration indexer
  scripts/tests/test-logos-manual-lint.sh                     # Lint test suite
  context/project/logos/README.md                             # Navigation index + rule inventory table
  context/project/logos/standards/writing-style.md
  context/project/logos/standards/statement-environments.md
  context/project/logos/standards/proofs-in-appendix.md
  context/project/logos/standards/ordering-and-references.md
  context/project/logos/standards/tables-and-figures.md
  context/project/logos/standards/manual-structure.md
  context/project/logos/standards/notation.md
  context/project/logos/standards/terminology.md
  context/project/logos/standards/lean-citation.md
  context/project/logos/standards/revision-protocol.md
  context/project/logos/standards/typst-overrides.md
  context/project/logos/patterns/appendix-proof-pattern.md
  context/project/logos/templates/chapter-template.md
  context/project/logos/templates/appendix-template.md
```

No `opencode-agents.json`: `logos` provides no agents of its own, so the file would only
duplicate `typst`'s. No `settings-fragment.json`, `templates/` (extension-level), or
`mcp-fragment.json` — nothing MCP- or permission-specific to configure, and no fixed project
shape to scaffold.

## References

- `context/project/logos/README.md` — the full navigation index and the authoritative rule
  inventory table.
