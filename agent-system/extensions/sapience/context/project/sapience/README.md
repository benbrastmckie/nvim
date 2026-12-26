# Sapience Context Index

Navigation for the Sapience extension's domain notes. These files are reference material, read
on demand, never eager-loaded by a hook or an index `load_when` entry -- see
`index-entries.json`, which sets `on_demand: true` and an empty `load_when` on every entry here.

## Loading Strategy

| File | When to read it |
|------|------------------|
| `domain/vault-model.md` | Need to understand the hosted vault, the MCP thin client, or the local CLI's actual mode inventory |
| `domain/review-gate-boundary.md` | Need to understand what "staged" vs. "direct" means for a sapience write, or why the permission grant is scoped the way it is |
| `domain/transcript-filter-ceiling.md` | Need to understand why orchestrated/subagent work cannot reach the vault except by an explicit tool call |
| `domain/subagent-orientation.md` | Need the full refutation of the gap-3 context-injection-hook approach and the accepted per-dispatch retrieval injection |
| `domain/per-repo-scoping.md` | Need the repo-tag-filtered scoping mechanism, `sapience-retrieve.sh`/`sapience-remember.sh`'s contracts, the postflight-wrapup tagged-write call site's bound/dry-run/degrade/spool-replay rules, or the no-delete-API / unreviewed-write / two-population / residual-duplicate-window hazards |
| `domain/injection-site-scoping.md` | Need the three primary-session hook sites' exact transmit/honor behavior, the two measured foreclosures on `POST /v1/cli/context`, the label-never-suppress ruling, or the vendor-ask/machine-wide-duplicate owner actions |
| `domain/command-draft-and-picker.md` | Need the `/sapience` draft-assembly heuristics (most-relevant-doc, decision-shaped), the single approval picker's pre-check defaults and literal-payload discipline, or the option-construction marker site |
| `domain/linked-repo-write-policy.md` | Need the rulings on how a `.sapience/project.json`-linked repo differs from an unlinked one (write-tool grant, mid-run ban, capture opt-in, transcript filtering, non-creator suggestions) or their cross-harness agreement with `sf1-engine` |
| `domain/collaborator-setup.md` | Need a documented, tested path for a collaborator with no `agent-system` extension loader at all -- MCP registration, the portable hooks snippet, what is committed vs. per-person, the verify step, and the parallel path for a collaborator who does load this extension |

None of these files is auto-loaded for any agent or command. Read one explicitly, or `grep`
across `context/project/sapience/` when a sapience-related question arises mid-task.
