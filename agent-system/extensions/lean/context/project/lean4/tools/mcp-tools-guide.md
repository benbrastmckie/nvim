# MCP Tools Guide for Lean 4 Development

## Overview

This guide describes the lean-lsp-mcp tools available for Lean 4 development in Claude Code. These tools are accessed directly via MCP (Model Context Protocol) with the `mcp__lean-lsp__*` prefix.

The `lean-lsp` MCP server provides four capability groups:

| Capability | Tools |
|------------|-------|
| Goal state inspection | `lean_goal`, `lean_minimal_hypotheses`, `lean_term_goal` |
| Proof search | `lean_state_search`, `lean_hammer_premise`, `lean_multi_attempt` |
| Mathlib lookup | `lean_loogle`, `lean_leansearch`, `lean_leanfinder`, `lean_local_search` |
| Code actions and diagnostics | `lean_code_actions`, `lean_hover_info`, `lean_build`, `lean_verify` |

### CRITICAL: Blocked Tools - DO NOT USE

**NEVER call these tools directly.** They have known bugs that cause incorrect behavior.

| Tool | Bug | Alternative |
|------|-----|-------------|
| `lean_diagnostic_messages` | lean-lsp-mcp #118 | `lean_goal` or `lake build` |
| `lean_file_outline` | lean-lsp-mcp #115 | `Read` + `lean_hover_info` |

## Configuration

The server is registered PER PROJECT in `~/.claude.json`'s LOCAL scope (never in a project-scoped
`.mcp.json`, never in any settings file, and no longer as a single top-level global entry), under
`.projects["<abs project path>"].mcpServers."lean-lsp"`. Registration is automatic: a
`SessionStart` hook (`lean-lsp-register-project.sh`) detects the enclosing Lake project at the
start of every session and invokes `lean/scripts/setup-lean-mcp.sh --scope project --quiet` to
write or repair THIS project's own entry, shaped like this:

```json
{
  "projects": {
    "/path/to/project": {
      "mcpServers": {
        "lean-lsp": {
          "type": "stdio",
          "command": "uvx",
          "args": ["lean-lsp-mcp"],
          "env": {
            "LEAN_LOG_LEVEL": "WARNING",
            "LEAN_PROJECT_PATH": "/path/to/project"
          }
        }
      }
    }
  }
}
```

Every Lean project on the machine gets its own such entry, so many concurrent Lean projects each
index correctly at once. See
[MCP Server Ownership](../../../../../core/context/patterns/mcp-server-ownership.md) for the full
per-project-vs-global rationale.

No wrapper script is involved: `command` is `uvx` (a package runner resolved on `PATH`), and the
only per-project value is carried by the `LEAN_PROJECT_PATH` environment variable. See
[MCP Server Ownership](../../../../../core/context/patterns/mcp-server-ownership.md)'s recorded
invariant — a server's `command` must never resolve inside any repository's own `.claude/`
deploy tree.

`~/.claude.json` (local scope) is required rather than project-scoped `.mcp.json` because
`lean-lsp` needs a per-project computed `LEAN_PROJECT_PATH` with multiple Lean projects open
concurrently on this machine -- not because of any subagent-reachability limitation (a
project-scoped `.mcp.json` server IS reachable by a dispatched subagent once the workspace is
trusted; see MCP Server Ownership's "Workspace trust" section). Tool permissions are granted
separately, by a `mcp__lean-lsp__*` wildcard in USER-scope `~/.claude/settings.json`, which
covers every project regardless of which one currently holds a registered local-scope entry. See
[MCP Server Ownership](../../../../../core/context/patterns/mcp-server-ownership.md) for the
full registration/permission split.

## Available Tools

### Core Tools (No Rate Limit)

#### lean_goal
**Purpose**: Get proof state at a position. MOST IMPORTANT tool.

**Usage**:
- Omit `column` to see `goals_before` (line start) and `goals_after` (line end)
- Shows how the tactic transforms the state
- An empty `goals_after` means no goals remain open at that position. It is NOT evidence that the
  declaration elaborates. An elaboration error inside a tactic term — for example an unknown
  constant in a closing `exact` — is recovered by Lean's elaborator with a synthetic `sorryAx`
  placeholder, which closes the goal, so `lean_goal` reports no goals while the declaration
  carries a `sorryAx` axiom. Measured: on Lean 4.27.0-rc1, a theorem closed by `exact` on an
  unknown constant reports an unknown-constant error and `#print axioms` on that theorem reports
  `depends on axioms: [sorryAx]`. The check that covers this: `lean_verify` on the declaration's
  fully qualified name, whose axiom check surfaces the synthetic `sorryAx` even though no literal
  `sorry` token appears in the source — which is why per-step verification pairs `lean_goal` with
  `lean_verify` rather than treating `lean_verify` as optional belt-and-suspenders.

```
Parameters:
- file_path: Absolute path to Lean file
- line: Line number (1-indexed)
- column: Column (1-indexed, optional)
```

#### lean_hover_info
**Purpose**: Get type signature and documentation for a symbol.

#### lean_completions
**Purpose**: Get IDE autocompletions.

#### lean_multi_attempt
**Purpose**: Try multiple tactics without modifying file.

#### lean_local_search
**Purpose**: Fast local search to verify declarations exist.

**Reading the `index` field — a three-state vocabulary, not a boolean**: a result carries an
`index` field with one of three values, and only one of them licenses treating an empty result
as proof of absence:

| `index` value | Meaning | Empty result means |
|----------------|---------|---------------------|
| `unavailable` | No language server is running for this project. | **Not** proof of absence — there was no index to search. Evidence of record has silently degraded to a grep sweep; interpret and report accordingly. |
| `warming` | A language server is running but the index is still loading. | **Not** proof of absence — the search ran against an incomplete index. |
| `consulted` | The index was actually searched. | Proof of absence. This is the **only** state in which an empty result licenses that conclusion. |

Treating an `unavailable` (or `warming`) empty result as proof of absence is a false conclusion —
the search never happened, so absence was never established. Before issuing the first
`lean_local_search` call, check this task's dispatch file for a `<lean-readiness-context>` block
(injected by `lean-mcp-preflight-check.sh --dispatch-block`; see
`context/patterns/mcp-server-ownership.md`'s registration-vs-reachability section). The block's
verdict is one line of machine-readable JSON (`{"project_root": ..., "registration": ...,
"reachability": ..., "index_expected": ...}`) immediately after the opening tag, followed by the
same interpretation prose: `reachability` carries the server's reachability tier up front
(`reachable` / `not_reachable` / `unknown`), and `index_expected` states what `lean_local_search`'s
own `index` field can be expected to report under that tier (`"unavailable"` for a
`not_reachable`/`unknown` tier, `"warming_or_consulted"` for `reachable` — the caller still has to
read the tool's own result to tell those two apart), so a degraded index is surfaced to a machine
reader in the same object rather than only in this prose. An `unavailable` index on the first real
call is therefore expected, not surprising, whenever the verdict's `index_expected` already said
so.

#### lean_minimal_hypotheses
**Purpose**: Return only the hypotheses relevant to the goal at a position, instead of the
full local context returned by a raw `lean_goal` call.

**When to prefer over `lean_goal`**: whenever the full local hypothesis list is not needed —
e.g., deciding the next tactic, summarizing state in the transcript, or checking a single
hypothesis' shape. Prefer this over `lean_goal`'s local-context dump for hypothesis pruning.

**Role in hypothesis pruning**: this is the primary tool for the hypothesis-pruning clause
of `@.claude/context/contracts/lean4-context-hygiene.md` — carry forward only
hypotheses the planned tactic references, not the full local context.

```
Parameters:
- file_path: Absolute path to Lean file
- line: Line number (1-indexed)
- column: Column (1-indexed, optional)
```

#### lean_build
**Purpose**: Build the Lean project and restart LSP.

### Search Tools (Rate Limited)

| Tool | Rate | Purpose |
|------|------|---------|
| `lean_leansearch` | 3/30s | Natural language search |
| `lean_loogle` | 3/30s | Type pattern search |
| `lean_leanfinder` | 10/30s | Semantic search |
| `lean_state_search` | 3/30s | Goal -> closing lemmas |
| `lean_hammer_premise` | 3/30s | Goal -> simp/aesop hints |

## Search Decision Tree

```
1. "Does X exist locally?" -> lean_local_search
2. "I need a lemma that says X" -> lean_leansearch
3. "Find lemma with type pattern" -> lean_loogle
4. "What's the Lean name for concept X?" -> lean_leanfinder
5. "What closes this goal?" -> lean_state_search
6. "What to feed simp?" -> lean_hammer_premise
```

After finding a name:
1. `lean_local_search` to verify it exists
2. `lean_hover_info` for full signature

## Proof Development Workflow

### Implementation Pattern

```
1. Write initial code structure
2. Check lean_goal for proof state
3. Apply tactics
4. Check lean_goal to confirm progress
5. Iterate until "no goals"
6. Verify with lake build
```

### Common Effective Tactics

- `simp [lemma1, lemma2]`
- `ring`, `omega` (arithmetic)
- `aesop` (automated reasoning)
- `exact h`, `apply lemma`
- `constructor`, `cases`, `induction`

## Rate Limit Management

### Best Practices
1. Use `lean_local_search` first (no limit)
2. Batch searches when possible
3. Cache found theorem names for reuse
4. Use lean_leanfinder for more queries (higher limit)
