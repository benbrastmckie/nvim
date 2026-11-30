## Git Extension

This project includes three user-only git surfaces: `/slice`, `/please`, and `/tag`. The
extension provides the **exception-granting mint path only** — every default-deny enforcement
surface (`guard-git-push.sh`, `guard-destructive-git.sh`, `push-grant-lib.sh`,
`git-push-granted.sh`) stays in core and stays unconditionally registered, independent of this
extension's load state. See `README.md` for the full reference-direction rules and the honest
consequence of unloading.

### Commands

| Command | Usage | Description |
|---------|-------|-------------|
| `/slice` | `/slice [description]` | Propose, build, and track a stack of reviewable slices cut from the current work ref against a chosen target (user-only) |
| `/please` | `/please push origin feature-x` | Authorize one blocked push (user-only) |
| `/tag` | `/tag [--patch\|--minor\|--major]` | Create semantic version tag (user-only) |

### Skill-to-Agent Mapping

| Skill | Agent |
|-------|-------|
| skill-tag | (user-only) |

### Context Pointers

- `context/contracts/slice-greenness-check.md` — repo-agnostic per-slice greenness facility
  contract (memoization-over-distinct-commits model, three-way classification, cache
  invalidation, worktree-teardown discipline)
