## TypeScript Extension

Generic TypeScript language/tooling/config support. Framework-specific work belongs to that
framework's own extension.

### Language Routing

| Language | Research Tools | Implementation Tools |
|----------|----------------|---------------------|
| `typescript` | WebSearch, WebFetch, Read, Bash (`tsc --version`) | Read, Write, Edit, Bash (`tsc --noEmit`) |

### Skill-Agent Mapping

| Skill | Agent | Purpose |
|-------|-------|---------|
| skill-typescript-research | typescript-research-agent | Tooling research |
| skill-typescript-implementation | typescript-implementation-agent | Implementation |

### Commands

None; use core's phases (`/orchestrate`) with `task_type: "typescript"`.

### Verification

- Type-check: `tsc --noEmit`
- `verification` hook: `ran_pass`/`ran_fail`/`skipped_no_command` per sub-check.

### Context

- `context/project/typescript/README.md` - Context tree index
