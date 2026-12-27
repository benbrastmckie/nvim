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

## Phase 2 Result: Recorded, Ratcheted, Redeployed

### Budget files

| File (under `agent-system/extensions/core/context/config/`) | Field | Before | After |
|------|-------|--------|-------|
| `orchestrator-context-budget.json` | `eager_load.baseline_bytes` | 82,900 | **82,900 (unmoved)** |
| | `eager_load.measured_bytes` | 82,871 | 81,499 |
| | `eager_load.measured_at` | 2026-12-22 | 2026-12-24 |
| | `eager_load.note` | — | one dated sentence appended (content removal, files cut, load state) |
| `claudemd-size-budget.json` | `core.ceiling_bytes` | 19,950 | 17,850 (16,536 B measured) |
| | `literature.ceiling_bytes` | 5,250 | 3,675 (3,465 B measured) |

`git diff fd767753c -- .../orchestrator-context-budget.json` shows three changed lines
(`measured_bytes`, `measured_at`, `note`); the `baseline_bytes` line is not among them.

The two merge-source ceilings moved **down**, by that file's own stated formula (round the
measured value up to the next 500 B, then add 5%). The plan paraphrased the formula as "next
1,000 B"; the file's wording was applied. Core is identical under either reading; literature is
3,675 B rather than 4,200 B.

### Redeploy

`deploy-headless.sh` reported `RESULT=landed_verify_red`: the deploy landed and its fast-gate
verification was red on gates 3, 7 and 9 only, none of them in this task's scope (attribution
below). Deployed copies confirmed byte-identical to the source store by `diff -q`:
`.claude/rules/git-workflow.md`, `.claude/rules/pr-prohibition.md`,
`.claude/context/standards/git-workflow-narrative.md`,
`.claude/context/project/literature/patterns/literature-command-modes.md`,
`.claude/context/config/orchestrator-context-budget.json`. The deployed `.claude/CLAUDE.md` is
39,796 B, exactly the measurement's predicted assembled size. `check-deploy-freshness.sh` exits 0
after the post-deploy commits.

### Gates after the redeploy

`verify-deploy.sh --skip-slow --only-gate 3,4,5,13,20`, `ORCHESTRATOR_BUDGET_GATE_MODE` unset
(default `hard`):

| Gate | Baseline at `fd767753c` | After | Notes |
|------|------------------------|-------|-------|
| 20 (context budget) | FAIL: eager-load 86,915 B > 82,900 B | **PASS** on all four sub-checks | "eager-load total (81499 B) within baseline (82900 B)"; volatile hits 0; `commands/orchestrate.md` 23,332/23,500; `skills/skill-orchestrate/SKILL.md` 27,502/28,000 |
| 4 (task-reference lint) | PASS | PASS | |
| 5 (parity + content hash) | PASS | PASS | |
| 13 (orphans) | PASS | PASS | |
| 3 (doc-lint) | FAIL, 3 findings | FAIL, the same 3 findings | All in the `translation` extension: `agents/port-research-agent.md`, `agents/port-implementation-agent.md`, `scripts/translation-verify.sh` missing on disk. The two "deployed rule content drift" findings Phase 1 produced are gone |

The deploy's own fast-gate pass additionally reported gate 7 (routing wiring lint: two
`translation/manifest.json` routing targets with no agent file) and gate 9 (postflight boundary
lint: `skill-typst-research/SKILL.md` missing its `## MUST NOT (Postflight Boundary)` section).
Neither file is touched by this task: the last commit under `agent-system/extensions/translation`
is `7eb0dbf92` (a different task's), and the typst skill is part of the typst extension that the
working tree's load state brought in before this task began. All three red gates are therefore
attributed outside this task's scope, with the finding text above as evidence.

### Suites after the redeploy

The scoped touched-path check ran once over this task's 13 paths
(`verify-touched.sh --task-dir <task dir> <13 paths>`): 56 resolved suites plus the OWED fallback
set.

| Set | Result |
|-----|--------|
| Phase 1's 15-suite set, now against the redeployed tree | 15 passed, 0 failed (all 15 are inside the 56) |
| 56 resolved suites | 53 passed, 3 failed |
| OWED fallback set (`--cost-class free`) | 103 passed, 0 failed |
| Enforcement suites (`test-guard-destructive-git.sh`, `test-batch-admission-lib.sh` inside the 56; `test-guard-git-push.sh`, `test-guard-gh-write.sh` run directly) | 4 passed, 0 failed |

The three failing suites, each read against the plan's baseline:

| Suite | Baseline | After | Attribution |
|-------|----------|-------|-------------|
| `test-routing-resolution.sh` | 2 failing asserts | the same 2 | Both name `translation/manifest.json` (`port-research-agent`, `port-implementation-agent`). Held at baseline |
| `test-verify-deploy-context-budget.sh` | "eager-load total (86915 B) exceeds recorded baseline" and "could not compute a safe eager-load pad amount", plus translation and typst findings | "baseline fixture is not clean (rc=1, **gate20 finding lines=0**)" | Both eager-load lines are gone. The fixture is still not clean only because of gate 3, 7 and 9 findings — the `translation` and `skill-typst-research/SKILL.md` findings recorded at baseline as outside scope |
| `test-orchestrate-cycle-plan.sh` | not in the plan's baseline set | killed at the 600 s per-suite bound inside the 56-suite parallel run; **passes when re-run alone** | A wall-clock timeout under batch load (cost hint 106.5 s; load average above 12 during the run), not an assertion failure. Recorded in `issues.jsonl` |

Three touched paths map to no suite and were recorded as owed in `records/full-sweep-owed.jsonl`
(`literature-command-modes.md`, this record file, `claudemd-size-budget.json`); the fallback set
ran for them and the once-per-batch close picks the record up. **The complete gate set was not
run independently in this dispatch**: it is deferred to the batch-level close per the dispatch's
Batch Gate Deferral directive.

`validate-context-budgets.sh`: 11 violations, unchanged from the baseline of 11.

## Enforcement Table

Every rule that was enforced before is enforced after. Guard-hook registration in the deployed
`.claude/settings.json`: `grep -c` over the three hook names returns 3, one `PreToolUse` command
each for `guard-destructive-git.sh`, `guard-gh-write.sh` and `guard-git-push.sh`.

| Candidate | Rule passage trimmed | Normative text kept in the eager file | Enforcement mechanism | Shown firing by |
|-----------|---------------------|---------------------------------------|----------------------|-----------------|
| G1 | Draft-history sentence in the Commit-Per-Green-Substep Mandate | The mandate itself, in full | None removed — the sentence was history, not a rule. The mandate's mechanism is `git-commit-phase.sh` | `test-git-commit-phase.sh` PASS |
| G2 | `git push` bullet under Never Run | "`git push --force` to main/master. All `git push` is prohibited", with a pointer to `pr-prohibition.md` §3 | `guard-git-push.sh` (PreToolUse hook, core-provided, registered) | `test-guard-git-push.sh` PASS |
| G3 | `## Branch` admission mechanics | A commit lands on the checked-out branch; no script creates or switches one except `git-snapshot.sh --branch`; an invocation off the declared `integration_branch` is refused at admission | `batch_admission_evaluate` in `scripts/lib/batch-admission-lib.sh`; the dirty-path do-not-stage instruction reaches a dispatch through its own dispatch file | `test-batch-admission-lib.sh` PASS |
| G4 | Session ID generation snippet | Format line and example | None removed — the single-source generator is `common_session_id` in `scripts/lib/common.sh` | `test-common-lib.sh` PASS (single-source assertion) |
| G5 | Exemption elaboration and see-also chain in No Destructive Git | Section heading, the full `**Forbidden on a dirty tree**` list, both exemptions, the snapshot-first instruction with explicit task number, the MUST NOT on the default reverting form with `--no-revert`, the `**Not blocked**` paragraph, the stash-identity enforcement paragraph | `guard-destructive-git.sh` (PreToolUse hook, registered): dirty-tree, history-rewrite and stash-identity predicates | `test-guard-destructive-git.sh` PASS |
| PR1 | CSLib `/pr` section | The prohibitions "hold whichever extensions are loaded" | `guard-git-push.sh` and `guard-gh-write.sh`, independent of any extension's commands | `test-guard-git-push.sh`, `test-guard-gh-write.sh` PASS |
| PR2 | Second Rationale paragraph (review failure modes) | §1–§5 and `## Required Behavior`, byte-identical, including §4's "Read before you write" and the never-alter-published-text clause | `guard-gh-write.sh` for merge, retarget, close, branch delete, review and comment. §1's `gh pr create` is rule-only both before and after, exactly as §5 of the rule states | `test-guard-gh-write.sh` PASS |
| L1 | Five `--lit` reference subsections | The section's three opening paragraphs and a pointer | None removed — reference material, no rule. `--lit` mechanics execute from `context/patterns/lit-stage4a-flow.md` | n/a |
| S1 | Four descriptive paragraphs | "Postflight wrapup", the "Do NOT call `sapience_remember` proactively mid-run" instruction, "Superseding the vendor SessionStart nudge", the `/sapience` line, the Context Pointers list, the 7-grant count, the `issue-record.sh` self-report instruction | None removed. The write path is enforced by `postflight-sapience-notes.sh` and the settings fragment's grants | `test-sapience-capture.sh` PASS |
| C1 | Three extension-authoring paragraphs | One pointer sentence to both guides | None removed — descriptive. Dependency loading, hook dispatch and `keyword_overrides` are loader and `skill-base.sh` behavior | `test-install-uninstall-extension.sh`, `test-skill-base-lifecycle.sh` PASS |

## Attribution of the Original Overage (Corrected)

The task description attributes the 4,015 B overage to the logos `CLAUDE.md` section plus a
concurrent `nix` extension load. Checked against `git log` and the extension load state, that is
half right. `nix` was already an active extension in the committed `.claude-extensions.json` at
the 2026-12-23 redeploy commits, so it was inside the last clean 82,871 B measurement. The actual
delta from 82,871 B to 86,915 B is 4,044 B:

| Source | Bytes |
|--------|-------|
| `logos/EXTENSION.md` (added by commit `4b7933ba6`) | 1,656 |
| `typst/EXTENSION.md` (typst is logos's auto-loaded dependency) | 2,362 |
| two section separators | 2 |
| `state-management.md` edit of 2026-12-23 (commit `7fdc6a33a`, 5,180 -> 5,204 B) | 24 |
| **Total** | **4,044** |

Neither the logos nor the typst section was cut: they are what a loaded extension legitimately
costs. The reduction came from content that was already stated elsewhere.

## Done-When Checklist

1. `measure-eager-context.sh --check` reports 81,499 B, at or below `eager_load.baseline_bytes`
   (82,900), with `baseline_bytes` unmoved. **Met.**
2. Before-and-after bytes are recorded per touched file above; `measured_bytes` / `measured_at`
   are refreshed. **Met.**
3. Each trimmed rule's enforcement mechanism is named in the Enforcement Table and its suite
   passes against the redeployed tree. **Met.**
4. Gate 20 passes in `hard` mode. **Met.**

## Open Item for a Separate Task

**The Gate 20 baseline is blind to extension load state.** The whole overage came from loading
one extension and its dependency, with 24 B of change to any existing file. A fixed total cannot
tell "content regrew" from "an extension was loaded", which is why this gate has been re-baselined
repeatedly. A per-extension contribution ceiling in bytes (the existing per-extension limit bounds
lines, not bytes), or a baseline keyed to the loaded-extension set, would address the cause. The
margin after this task is 1,401 B; the `translation` extension's merge source alone is 1,776 B, so
loading one more extension of that size will trip the gate again with no content regrowth at all.
Not built here; recorded in `issues.jsonl` with `suggested_channel: follow_up_task`.
