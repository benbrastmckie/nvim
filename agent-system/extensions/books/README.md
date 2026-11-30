# Books Extension

Authoring, certifying and documenting **lean books** per the Logos/Verification repository's
`books/convention.md` design record: a certified unit inside a Lake package, named by a
`book <Name>` command in its own book module, whose metadata splits facts (Lean annotations)
from judgments (`book.toml`) with everything else computed by the certifier into
`book.cert.json`.

## Overview

| Task Type | Agent | Purpose |
|-----------|-------|---------|
| `books` | books-research-agent | Books research |
| `books` | books-implementation-agent | Books implementation (also serves `books:certify`) |

`--hard` dispatches the SAME agents above (books declares no `hard_contracts` block, so a
`--hard` dispatch receives core's generic behavioral contracts rather than a books-specific
override or a separate `-hard`-suffixed agent — see
`context/guides/manifest-routing-schema.md`'s "Override Contract Placement Convention"
subsection for why: books' own hard-mode elaboration was judged duplicative of the generic core
contracts and was not extracted into one).

## Installation

Loaded via the extension picker. Once loaded, `books` becomes a recognized task type, with a
`books:certify` compound sub-route sharing the same base agents (the `lean4:lake` precedent).

## Directory Map

```
books/
├── manifest.json               # task_type, dependencies, provides, routing, keyword_overrides
├── agents/                     # two agents (research/implementation pair, model: sonnet)
├── skills/                     # two lifecycle skills + two direct-execution skills
├── commands/                   # /book, /certify, /books (--review/--revise)
├── rules/                      # books.md -- the non-negotiables
├── scripts/                    # books-certify.sh, books-observe.sh (the post-task observer) + tests
└── context/project/books/      # the domain corpus: README.md index + twenty documents
```

## Observer

`books-observe` (`scripts/books-observe.sh`) is a topic/task_type-keyed post-task observer,
registered in `manifest.json`'s `observers` block (topic `books`, task_type `books`). It fires
after a books-topic task reaches a resting state under `/orchestrate`, writing ONE OBSERVATION
record per task (`book.observation.json`, beside `.decisions.json`) that joins the generic
per-task `issues.jsonl`/`metrics.jsonl` logs with books-specific facts. Advisory and
non-blocking: it can never change task status or fail a dispatch. See
`context/project/books/standards/observation-record.md` for the full schema and
`context/project/books/patterns/signal-tagging.md` for how working agents feed it.

`/books --revise` reads this same evidence and tracks which of it a prior run already considered
via a watermark cursor at `specs/books-evidence/revise-log.json` (sibling to the digest log
`specs/books-evidence/observations.jsonl`), so a second run never re-proposes the first run's
evidence.

## Commands

| Command | Usage | Description |
|---------|-------|--------------|
| `/book` | `/book <name> [--lib DIR]` | Single-book developer loop: resolve the named book's `book.toml`, build its module scope, run the manifest validator, then the environment-walk check. Documentation reconciliation is explicitly out of its scope. |
| `/certify` | `/certify [OPTIONS] [ROOT]...` | Thin passthrough over the certify driver via `books-certify.sh`: graph-wide, dependency-ordered certification over every book under ROOT. |
| `/books` | `/books --review` or `/books --revise [--dry-run] [--verbose]` | Two sub-modes over the accumulated observation evidence: `--review` is a strictly read-only, per-dimension performance review of the convention that funnels to `--revise`; `--revise` is an interactive proposer of research-and-revision tasks, gated entirely in the lead session. Bare `/books` prints usage and exits non-zero — there is no default sub-mode. |
| `/reconcile` | `/reconcile [ROOT]...` | Aggregates `books/tool/docs-stage.sh --json` and `books/tool/book-health.sh --json` (both strictly read-only, stdout-only, build-free) into one reconciliation report, then interactively proposes follow-up tasks for whatever drift it finds, citing the specific probe signal that triggered each one. Not the Decision 17 `book.typ` reconciliation contract, which remains unbuilt. |

## Skill-Agent Mapping

| Skill | Agent | Purpose |
|-------|-------|---------|
| skill-books-research | books-research-agent | Books research |
| skill-books-implementation | books-implementation-agent | Books implementation (also serves `books:certify`) |
| skill-books-build | (direct execution) | `/book` |
| skill-books-certify | (direct execution) | `/certify` |
| skill-books-review | (direct execution) | `/books --review` / `/books --revise` |
| skill-books-reconcile | (direct execution) | `/reconcile` |

## Language Routing

| Task Type | Research Tools | Implementation Tools |
|-----------|----------------|---------------------|
| `books` | Read, Grep, Glob, Bash | Read, Write, Edit, Bash (`lake build`, `books-tool`, `books-certify.sh`) |

## Book Directory Layout (flattened)

```
<package-dir>/books/<name>/
├── book.toml        # judgments: name, module, version, status, maintainers, trust/provenance
├── book.cert.json   # the certifier's only non-Lean input/output; generated, never hand-edited
└── book.typ         # the book's own document, flattened beside the manifest, no docs/ segment
```

See `rules/books.md` for the full six-item non-negotiable set (facts-in-Lean/judgments-in-TOML,
the certificate boundary, the flattened layout, explicit lakefile globs, the licence-header line
order, and the never-hand-edit-a-generated-artifact rule).

## Twelve `book_layer` Values

The eight layers `interface | laws | extraction | impl | instances | refinement | challenge |
evidence` plus the four opt-in split tiers `impl.defs`, `impl.proofs`, `instances.defs`,
`instances.proofs`. A may-import matrix replaces a total order, enforced at elaboration over
direct imports and at certification over the computed graph.

## Common Operations

```bash
books-tool validate <book.toml> [--lib DIR]...     # manifest validator
books-tool check [--lib DIR]... [--only PREFIX]...  # module-grain environment walk + layer check
books-tool levels <module.olean>                    # per-module layer report
```

- `/book <name>` runs the single-book loop above end to end.
- `/certify` forwards to the consuming repository's own graph-wide certifier driver.

## Landed vs. Planned (re-verify before relying on either)

Landed: `books/lean` (the metadata provider), `books/tool` (`books-tool`), `books/tests` (the
fixture suite). Planned-only as of this extension's authoring: the certifier's docs stage, the
guarantee-approval script, and the book-health script — do not assume any of the three without
re-checking the live tree.

## References

- `books/convention.md` and `books/schema/book-toml-v2.md` (consuming-repository design
  record; normative)
- `context/project/books/README.md` (the domain corpus's navigation index; start at
  `domain/known-gap-register.md`)
