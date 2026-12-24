## Translation Extension

This project includes shell-to-TypeScript port pipeline support via the translation extension:
staged port research against a named reference revision, phase sizing that survives a dropped
implementation dispatch, an equivalence case list, and a module-layering lint. Layered over the
`typescript` extension (an auto-loaded dependency), which supplies the underlying language and
tooling context.

### Language Routing

| Task Type | Research Tools | Implementation Tools |
|-----------|-----------------|----------------------|
| `typescript:port` | WebSearch, WebFetch, Read, Bash (`git show <rev>:<path>` reference reads) | Read, Write, Edit, Bash (`tsc --noEmit`, the project's package-manager scripts) |

### Skill-Agent Mapping

| Skill | Agent | Purpose |
|-------|-------|---------|
| skill-port-research | port-research-agent | Reference-revision reads, case census |
| skill-port-implementation | port-implementation-agent | Staged module cutover |

The plan phase routes to core's `planner-agent` -- there is no port-specific planning agent; the
shared planner picks up port-specific phase-sizing guidance via a `plan-authoring`-tagged context
entry instead.

### Commands

No dedicated commands. Use the core research, plan, and implement phases (dispatched via
`/orchestrate`) with `task_type: "typescript:port"`.

### Verification

The `verification`-stage lifecycle hook (`scripts/translation-verify.sh`) wraps the `typescript`
extension's own `typescript-verify.sh` as its first step, then runs the equivalence-case
validator and the module-layering lint.

### Context

- `context/project/translation/README.md` - Pointer index for this extension's own context tree
  and its scope boundary against the base `project/typescript` tree
