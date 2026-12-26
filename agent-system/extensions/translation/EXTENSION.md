## Translation Extension

Shell-to-TypeScript port pipeline: reference-revision research, phase sizing, case lists, a
layering lint. Layers over `typescript`.

### Language Routing

| Task Type | Research Tools | Implementation Tools |
|-----------|-----------------|----------------------|
| `typescript:port` | WebSearch, WebFetch, Read, Bash (`git show`) | Read, Write, Edit, Bash |

### Skill-Agent Mapping

| Skill | Agent | Purpose |
|-------|-------|---------|
| skill-port-research | port-research-agent | Reference reads, case census |
| skill-port-implementation | port-implementation-agent | Module cutover |

Plan routes to `planner-agent` (phase sizing via `plan-authoring` tag).

### Commands

None; core's phases (`/orchestrate`), `task_type: "typescript:port"`.

### Verification

`translation-verify.sh` wraps `typescript-verify.sh`, then runs the equivalence validator and
layering lint.

### Context

- `context/project/translation/README.md` - Pointer index
