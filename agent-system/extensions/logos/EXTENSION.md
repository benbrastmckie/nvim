## Logos Extension

This project includes house-rule support for a Logos manual written in Typst via the logos
extension: a numbered rule inventory, a nine-lint checker, and a path-scoped rule file, layered
over the `typst` extension (an auto-loaded dependency), which supplies the underlying language
and tooling context.

### Task-Type Routing

| Task Type | Research Agent | Plan Agent | Implementation Agent |
|-----------|-----------------|------------|-----------------------|
| `logos` | typst-research-agent | planner-agent | typst-implementation-agent |

`logos` provides no agents of its own — it routes to the `typst` extension's existing research
and implementation agents, and to core's shared `planner-agent`, with house-rule context
layered on top via the path-scoped rule file below.

### Commands

No dedicated commands. Use the core research, plan, and implement phases (dispatched via
`/orchestrate`) with `task_type: "logos"`.

### The Rule File

`rules/logos-manual.md`, scoped by `paths: ["typst/**/*.typ"]` — the one channel that reaches a
`typst` dispatch editing a `.typ` file with no discovery step. It is a condensed restatement of
the full rule inventory; see the context pointer below for rationale, examples, and checks.

### Verification

The `verification`-stage lifecycle hook (`scripts/logos-verify.sh`) locates the repository's
Typst document directories and runs `scripts/logos-manual-lint.sh`'s nine mechanical lints over
each; see `scripts/logos-manual-lint.sh --help` for its flags.

### Context

- `context/project/logos/README.md` — navigation index and the authoritative numbered rule
  inventory (L1–L41)
