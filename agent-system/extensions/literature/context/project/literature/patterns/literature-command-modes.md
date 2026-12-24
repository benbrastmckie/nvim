# Two-Mode `/literature` Command

The `/literature` command has two modes, selected by argument shape.

## Mode Detection

| Argument shape | Mode |
|----------------|------|
| Path-like (`~/paper.pdf`, `~/dir/`) | Mode B (Integrate) |
| Numeric or free text (`7`, `"modal logic"`) | Mode A (Discover) |
| No arguments | Mode B (status) |

## Mode A — Discover

Runs a three-tier discovery pipeline via `literature-discover.sh`:

1. **Tier 1 (offline)**: search `$LITERATURE_DIR/index.json`
2. **Tier 2 (local)**: search the Zotero library (`zotero-library.json`)
3. **Tier 3 (online)**: ordered provider fallback chain — Semantic Scholar API -> OpenAlex ->
   Crossref, advancing only on genuine provider failure — plus Unpaywall DOI lookup and arXiv
   direct PDF resolution

Results are shown interactively. For each selected `open_access` / `paywall` /
`in_zotero_no_pdf` entry, the user is offered:

- **"Ingest into Literature now"** — via `literature-ingest-online.sh`. Ingested items are
  registered in `specs/literature-index.json`.
- **"Just record in SOURCES.md"** — the default/fallback, and the only outcome when no PDF is
  discoverable. Unresolved items are appended to `specs/literature/SOURCES.md`.

## Mode B — Integrate

Runs the ingestion pipeline via `literature-ingest.sh`: converts PDFs/DJVUs, indexes the
resulting chunks in FTS5, and updates `specs/literature-index.json`. With no arguments it
reports status and index health instead of ingesting.

## `--lit` Flag Reference

Reference detail for the `--lit` flag that `/orchestrate` dispatches carry. The flag's
mechanics are defined in `context/patterns/lit-stage4a-flow.md`; this section holds the
surrounding conventions.

### specs/literature/ Directory Convention

The `specs/literature/` directory is user-maintained and not task-scoped:
- Place paper summaries, specification documents, algorithm descriptions, or reference PDFs
  (converted to .md/.txt) here
- All files in the directory are available to any task when `--lit` is active
- The directory is not created automatically — create it before using `--lit`
- Suitable content: academic paper summaries, RFC/spec excerpts, algorithm pseudocode,
  mathematical definitions the agent should treat as ground truth

### When to Use `--lit`

- Task requires implementing from a paper or formal specification
- Agent needs stable reference material beyond what is in memory
- Using `--hard` with H3 reference grounding tier "literature"
- Task description mentions "paper to code", "spec to implementation", or cites a specific document

### Relationship to `--clean`

The two flags are independent:

| Flag combination | Memory retrieval | Literature injection |
|------------------|-----------------|---------------------|
| (neither)        | active          | inactive            |
| `--clean`        | suppressed      | inactive            |
| `--lit`          | active          | active              |
| `--clean --lit`  | suppressed      | active              |

### Composability

- `--lit` works with `--hard`, `--fast`, and model flags
- `--lit` is threaded through all dispatch contexts in skill-orchestrate
- Per-invocation only: no sticky state in state.json

### Per-Invocation Only

`--lit` has no persistent state. Each `/orchestrate` invocation (whichever of `--research`,
`--plan`, or `--implement` it carries) must explicitly pass `--lit` to activate literature injection.

## Related

- `domain/literature-index.md` — the global index and per-repo sub-index schemas Mode B writes
- `tools/zotero-scripts.md` — the scripts behind Tier 2 and the online-ingest bridge
- `patterns/agent-exploration.md` — how agents consume the corpus once ingested
