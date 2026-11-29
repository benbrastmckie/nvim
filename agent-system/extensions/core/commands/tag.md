---
description: Create and push semantic version tags for CI/CD deployment (user-only)
argument-hint: "[--patch|--minor|--major] [--force] [--dry-run] [--skip-version-check] [--skip-changelog-check]"
---

# Command: /tag

**Purpose**: Creates and pushes semantic version tags to trigger CI/CD deployment to production.  
**User Only**: YES - Agents MUST NOT invoke this command  
**Layer**: 1 (Direct execution)  
**Delegates To**: skill-tag (Direct execution skill)

---

## Warning

**CRITICAL**: This command immediately triggers CI/CD deployment to production. Deployment timing is a user-controlled business decision. Agents are prohibited from invoking this command.

---

## Usage

```bash
/tag [--patch|--minor|--major] [--force] [--dry-run] [--skip-version-check] [--skip-changelog-check]
```

| Flag | Description |
|------|-------------|
| `--patch` | Increment patch version (default): `v0.2.3` -> `v0.2.4` |
| `--minor` | Increment minor version, reset patch: `v0.2.3` -> `v0.3.0` |
| `--major` | Increment major version, reset minor and patch: `v0.2.3` -> `v1.0.0` |
| `--force` | Skip confirmation prompt |
| `--dry-run` | Show what would be done without executing |
| `--skip-version-check` | Explicit override for a GENUINE declared-version mismatch the user chooses to tag through anyway; still reports the divergence. A manifest that intentionally does not track release tags is handled by `private`/`publish = false` detection or `.tagversionignore` instead — this flag is not the standing answer for that case |
| `--skip-changelog-check` | Explicit override for a missing or empty changelog entry; still reports the failure |

---

## Examples

```bash
/tag                    # Interactive patch release
/tag --minor            # Interactive minor release
/tag --major --force    # Force major release (no prompt)
/tag --dry-run          # Preview what would happen
```

---

## Workflow

1. **Validate Git State**: Check for clean working tree, branch fully pushed (no unpushed commits), and up-to-date with remote
2. **Compute Version**: Calculate new version based on increment type
3. **Validate Version Consistency**: Compare the declared version of every manifest that declares one against the computed tag; fail on a genuine mismatch, excluding unpublishable manifests (`private: true`, `publish = false`) and any manifest listed in `.tagversionignore`
4. **Validate Changelog Entry**: Require a non-empty `## [VERSION]` section in a discovered CHANGELOG; fail if present-but-missing
5. **Display Summary**: Show commits since last tag
6. **Confirm**: Interactive confirmation (unless --force)
7. **Create Tag**: `git tag -a vX.Y.Z -m "<version + CHANGELOG section>"` (annotated, not lightweight)
8. **Push Tag**: `git push origin vX.Y.Z`
9. **Update State**: Record deployment in state.json

---

## Requirements

- Clean working tree (no uncommitted changes)
- On a branch (not detached HEAD)
- Up-to-date with remote
- Branch fully pushed (no commits ahead of `origin/<branch>`) — a consuming repo's release
  preflight requires the tagged commit to be reachable from `origin/<branch>`; tagging an
  unpushed commit would produce a tag that fails that check only after it has already been pushed
- No existing tag with computed version
- Declared package version (if any non-excluded manifest declares one) matches the computed tag
  version — a repo with no manifest, or whose only manifests are excluded, satisfies this
  requirement vacuously. A manifest is excluded when `package.json` has `"private": true`,
  `Cargo.toml` has `publish = false`, or it is listed in a project-root `.tagversionignore` file
  (one repo-root-relative manifest path per line, `#` comments and blank lines ignored, exact
  path match only — same shape as `.syncprotect`). Exclusions are always disclosed, never silent.
- A discovered CHANGELOG (if any) has a non-empty `## [VERSION]` section for the computed
  version — a repo with no CHANGELOG satisfies this requirement vacuously

---

## Agent Restrictions

**Agents MUST NOT invoke /tag**. This is enforced by:
- `user-only: true` in skill frontmatter
- Explicit prohibition in agent rules
- No agent mapping in CLAUDE.md
