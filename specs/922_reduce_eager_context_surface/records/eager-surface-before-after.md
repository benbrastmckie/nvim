# Eager Surface: Before and After (Task 922)

Measurement command throughout: `REPO_ROOT=$(pwd) bash .claude/scripts/measure-eager-context.sh --check`
(predictive; reads the source store, never the deployed tree).

## Starting Position

- **Starting commit**: `056a5d083` (plan commit; the plan's own measurements were taken at
  `fd767753c`, two `specs/**`-only commits earlier).
- **Measured**: 2026-12-24, implement dispatch 4, before any edit.

| Channel | Bytes |
|---------|-------|
| repo `CLAUDE.md` | 2,982 |
| predicted assembled `.claude/CLAUDE.md` | 42,990 |
| resolved @-imports | 0 |
| eager rules | 40,943 |
| **TOTAL** | **86,915** (21,728 tokens est.) |

Ceiling: `eager_load.baseline_bytes` = 82,900 B. Overage at start: 4,015 B. Volatile-file hits: 0.

**Active extensions** (`jq -r '.extensions|keys[]' .claude-extensions.json`, 12): approvals, core,
email, git, lean, literature, logos, nix, nvim, sapience, solver, typst.

**Premise re-validation.** Every figure in the task description and in the plan's "Plan-Time
Measurements" was re-derived here and is confirmed unchanged: TOTAL 86,915 B, the four subtotals,
the 12-extension load state, and the five per-file sizes below. No difference to attribute.

**The five eager files this task edits, before** (`wc -c`, source store under
`agent-system/extensions/`):

| File | Before (B) |
|------|-----------|
| `core/rules/git-workflow.md` | 11,507 |
| `core/rules/pr-prohibition.md` | 7,101 |
| `core/merge-sources/claudemd.md` | 17,320 |
| `literature/merge-sources/claudemd.md` | 4,918 |
| `sapience/EXTENSION.md` | 3,910 |
