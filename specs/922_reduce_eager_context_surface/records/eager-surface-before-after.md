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

## Phase 1 Result: After the Ten Cuts

Measured 2026-12-24 at commit `49e36baf1` plus the uncommitted index-summary edit, source store
only (the deployed tree is not yet regenerated at this point).

| Channel | Before (B) | After (B) | Reclaimed (B) |
|---------|-----------|----------|---------------|
| repo `CLAUDE.md` | 2,982 | 2,982 | 0 |
| predicted assembled `.claude/CLAUDE.md` | 42,990 | 39,796 | 3,194 |
| resolved @-imports | 0 | 0 | 0 |
| eager rules | 40,943 | 38,721 | 2,222 |
| **TOTAL** | **86,915** | **81,499** (20,374 tokens est.) | **5,416** |

Against the unmoved ceiling of 82,900 B: 4,015 B over before, **1,401 B under after**.
`eager_load.baseline_bytes` still reads 82,900 and `orchestrator-context-budget.json` is absent
from this phase's diff. Volatile-file hits: 0.

### Per touched eager file

| File (under `agent-system/extensions/`) | Before (B) | After (B) | Reclaimed (B) |
|------|-----------|----------|---------------|
| `core/rules/git-workflow.md` | 11,507 | 9,828 | 1,679 |
| `core/rules/pr-prohibition.md` | 7,101 | 6,558 | 543 |
| `core/merge-sources/claudemd.md` | 17,320 | 16,536 | 784 |
| `literature/merge-sources/claudemd.md` | 4,918 | 3,465 | 1,453 |
| `sapience/EXTENSION.md` | 3,910 | 2,952 (60 -> 48 lines) | 958 |
| **Sum** | 44,756 | 39,339 | **5,417** |

The per-file sum exceeds the measured TOTAL drop by 1 B: the literature merge source ended in a
blank line that the assembly prediction already normalized away, so removing it reclaims nothing
in the assembled file.

### Per candidate: estimate against actual

| Candidate | Passage | Est. (B) | Actual (B) | Disposition of the removed text |
|-----------|---------|---------|-----------|----------------------------------|
| G1 | `git-workflow.md` draft-history sentence | 310 | 287 | Deleted outright: it narrated the rule's own revision history, which `no-record-versioning-in-deliverables.md` forbids |
| G2 | `git-workflow.md` Never Run `git push` bullet | 390 | 276 | Deleted, already stated: `/please` exception, git-extension dependency and the always-registered guard in `pr-prohibition.md` §3; `git-push-granted.sh` fail-closed posture in the narrative's "Git Surface Boundary Map" |
| G3 | `git-workflow.md` `## Branch` | 600 | 504 | Deleted, already stated: session-mint ordering and the dirty-path warning (names every offending path, do-not-stage instruction) in `context/standards/repo-level-declarations.md`; admission mechanics in the narrative's "The Hot-Path Branch". Nothing needed moving |
| G4 | `git-workflow.md` Session ID generation snippet | 280 | 162 | Moved verbatim to the narrative's "Session ID Lifecycle" section |
| G5 | `git-workflow.md` No Destructive Git exemption prose | 450 | 450 | `/todo` safety-commit sentence was absent from the narrative and was moved there (new paragraph in "Snapshot Mode Detail"); the duplicated see-also chain collapsed to one pointer |
| PR1 | `pr-prohibition.md` CSLib section | 300 | 190 | Replaced by one sentence under `## Extension-Provided Commands`. A one-clause pointer to `context/project/cslib/pr-command-workflow.md` is kept (52 B) so that note stays reachable from the rule |
| PR2 | `pr-prohibition.md` Rationale, second paragraph | 440 | 353 | Moved verbatim to a new narrative section, "Review and Comment Prohibition — Motivating Failure Modes"; a two-line pointer remains |
| L1 | literature merge source, five `--lit` subsections | 1,500 | 1,453 | 1,728 B block moved verbatim to `patterns/literature-command-modes.md` under a new "`--lit` Flag Reference" section; one pointer sentence remains and the Context Pointers row names the addition |
| S1 | sapience `EXTENSION.md`, four paragraphs | 1,000 | 958 | Delete-only. Every removed fact confirmed by grep in `domain/per-repo-scoping.md` (six hook surfaces and their names, companion-owned durable writer, the four scripts, the MCP-registration triad, the self-report class) or `domain/injection-site-scoping.md` (ignored `project`, no per-item attribution, the probe). Kept in the eager file: the 7-grant count and the `issue-record.sh` self-report instruction |
| C1 | core merge source, three extension-authoring paragraphs | 700 | 707 | Deleted, already stated: silent dependency loading, circular detection and the depth limit of 5 in `context/guides/extension-development.md`; `keyword_overrides` there too; lifecycle hooks in `docs/guides/creating-extensions.md` |
| (L1 follow-on) | core merge source, `--lit` extension-pointer sentence | 0 | 77 | Reworded shorter: it said the literature section carries "the complete contract", which the shortened section no longer does |
| **Total** | | **5,970** | **5,417** | |

Estimates ran 553 B optimistic overall (G2, G4, PR1 and PR2 most), inside the plan's ~1,950 B
margin. No unlisted cut was made.

### Non-eager files that received text

| File | Before (B) | After (B) | `line_count` |
|------|-----------|----------|--------------|
| `core/context/standards/git-workflow-narrative.md` | 31,220 | 32,617 | 425 -> 449 |
| `literature/context/project/literature/patterns/literature-command-modes.md` | 1,765 | 3,721 | 41 -> 86 |

Both `index-entries.json` rows were reconciled: `line_count` by
`generate-context-line-counts.sh --write --only`, and each `summary` amended to name the added
material. Neither extension's `README.md` has a row for either note (`grep -c` returns 0 for
`literature-command-modes` in literature's README and for `git-workflow-narrative` in core's), so
no README row needed amending.

### Phase 1 verification

| Check | Result |
|-------|--------|
| `measure-eager-context.sh --check` | TOTAL 81,499 B, at or below 82,900; volatile-file hits 0 |
| `baseline_bytes` | 82,900, file not in the diff |
| 15-suite set (pre-redeploy; attests only that nothing else regressed) | 15 passed, 0 failed |
| `generate-context-line-counts.sh --check` | PASS, 652 exact, 0 mismatches |
| Gate 4 (`verify-deploy.sh --skip-slow --only-gate 3,4`) | PASS |
| Gate 3, baseline-relative | 5 findings: the 3 baseline `translation` findings, plus "deployed rule content drift" on `rules/git-workflow.md` and `rules/pr-prohibition.md` — the deployed-versus-source component the plan defers by name to Phase 2's redeploy. No other finding names a file this phase touched |
| Anchors in `git-workflow.md` | all nine present (`grep -c` >= 1); `replaces an earlier` returns 0 |
| `pr-prohibition.md` §1–§5 and `## Required Behavior` | byte-identical; the only hunk starts at the Rationale's second paragraph |
| Rule U / Rule V | sapience `EXTENSION.md` 48 lines (limit 60); literature merge source 3,465 B (< 5,250); core 16,536 B (< 19,950) |
| Moved passages present in their homes | `od -An -N3` (G4), `softening a change the human had demanded` (PR2), `safety-commit rollback flow` (G5) in the narrative; ``Relationship to `--clean` `` (L1) in `literature-command-modes.md` — one hit each |
