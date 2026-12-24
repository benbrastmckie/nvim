# Implementation Plan: Task #922

- **Task**: 922 - reduce_eager_context_surface
- **Status**: [IMPLEMENTING]
- **Effort**: 3.5 hours
- **Dependencies**: None
- **Research Inputs**: None (no research report; the stored route verdict is `phased_plan`, set at
  creation. The description carries the defect, the measured evidence, the work list and the
  acceptance bar, and every figure in it was re-derived in this planning dispatch — see
  "Plan-Time Measurements" below)
- **Artifacts**: plans/01_reduce-eager-context-surface.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

The eager-context surface measures 86,915 B against a fixed regression ceiling of 82,900 B
(`eager_load.baseline_bytes`), 4,015 B over, and `verify-deploy.sh` Gate 20 fails on it. This plan
removes content from the eager surface — it never moves the ceiling — by cutting ten passages across five eager files
that are each already stated in a non-eager home, restate a mechanically enforced rule at more
length than the enforcement needs, or violate another eager rule outright. The candidate list is
sized at roughly 5,970 B so that a shortfall on any one candidate does not push the task back
toward a baseline move. Done means: `measure-eager-context.sh --check` reports a total at or below
82,900 B with `baseline_bytes` unmoved, per-file before/after figures are recorded, every trimmed
rule's enforcement mechanism is shown still firing, and Gate 20 passes in `hard` mode.

### Research Integration

No research report. All inputs are the task description plus direct measurement in this dispatch.

### Plan-Time Measurements

Measured 2026-12-24 at starting commit `fd767753c`, with the working tree as found (tracked
modifications confined to `specs/**` and `.claude-extensions.json`).

**The total** (`REPO_ROOT=$(pwd) bash .claude/scripts/measure-eager-context.sh --check`):
86,915 B (21,728 tokens est.) = repo `CLAUDE.md` 2,982 + predicted assembled `.claude/CLAUDE.md`
42,990 + eager rules 40,943 + resolved @-imports 0. The description's figures are confirmed
exactly.

**Assembled `.claude/CLAUDE.md`, by contributing merge source** (12 active extensions; header
template 234 B):

| Extension | Source | Bytes | Lines |
|-----------|--------|-------|-------|
| core | `merge-sources/claudemd.md` | 17,320 | - |
| literature | `merge-sources/claudemd.md` | 4,918 | 93 |
| sapience | `EXTENSION.md` | 3,910 | 60 |
| email | `EXTENSION.md` | 3,098 | 47 |
| solver | `EXTENSION.md` | 2,982 | 57 |
| lean | `EXTENSION.md` | 2,981 | 43 |
| typst | `EXTENSION.md` | 2,362 | 48 |
| logos | `EXTENSION.md` | 1,656 | 38 |
| nvim | `EXTENSION.md` | 1,491 | 41 |
| nix | `EXTENSION.md` | 1,401 | 31 |
| git | `EXTENSION.md` | 520 | 14 |
| approvals | `EXTENSION.md` | 105 | 3 |

**Eager rules** (source store, `agent-system/extensions/core/rules/`): `git-workflow.md` 11,507;
`pr-prohibition.md` 7,101; `state-management.md` 5,204; `error-handling.md` 4,333;
`artifact-formats.md` 3,754; `no-record-versioning-in-deliverables.md` 3,375;
`source-store-deploy-boundary.md` 2,893; `no-task-references-in-deliverables.md` 2,017;
`workflows.md` 759.

**Attribution, corrected.** The description attributes the overage to the logos section plus a
concurrent `nix` extension load and asks for that to be confirmed against `git log`. It is half
right. `nix` was already an active extension in the committed `.claude-extensions.json` at HEAD
and at the 2026-12-23 redeploy commits, so it was inside the last clean 82,871 B measurement. The
actual delta is: `logos/EXTENSION.md` 1,656 B (added by commit `4b7933ba6`) + `typst/EXTENSION.md`
2,362 B (typst is logos's auto-loaded dependency) + 2 separator bytes + 24 B from the 2026-12-23
edit to `state-management.md` (commit `7fdc6a33a`, 5,180 -> 5,204 B) = 4,044 B, which is exactly
86,915 - 82,871. The logos/typst load exists only in the uncommitted working-tree
`.claude-extensions.json`; at the committed load state the total would be 82,895 B, 5 B under the
ceiling.

**Gate baselines at `fd767753c`** (the comparison points the phases below are phrased against):

| Check | Command | Result at starting commit |
|-------|---------|---------------------------|
| Gate 20 | `verify-deploy.sh --skip-slow --only-gate 20` | FAIL on one sub-check only: eager-load 86,915 B > 82,900 B. Volatile-file hits 0 (PASS); `commands/orchestrate.md` 23,332/23,500 B (PASS); `skills/skill-orchestrate/SKILL.md` 27,502/28,000 B (PASS) |
| Gate 3 | `verify-deploy.sh --skip-slow --only-gate 3` | FAIL, 3 findings, all in the `translation` extension (manifest entries `agents/port-research-agent.md`, `agents/port-implementation-agent.md`, `scripts/translation-verify.sh` missing on disk) — a sibling task's in-flight work, none in a file this plan touches |
| Gate 4 | `verify-deploy.sh --skip-slow --only-gate 4` | PASS |
| Gates 5, 13 | `verify-deploy.sh --skip-slow --only-gate 5,13` | PASS, PASS |
| `line_count` | `bash .claude/scripts/generate-context-line-counts.sh --check` | PASS, 0 mismatches |
| Phase 1 suite set | the `run-all.sh --only` command in Phase 1's Tier Justification | 15 passed, 0 failed |
| Enforcement and close suite set | the four enforcement suites in Phase 2's task list, plus the 44 suites `suite_selection_select` resolves for Phase 2's own paths (46 distinct suites, run once with `run-all.sh --only`) | 44 passed, 2 failed. All four enforcement suites PASS. `test-routing-resolution.sh` FAILS on two asserts, both naming `translation/manifest.json` (a sibling task's in-flight work). `test-verify-deploy-context-budget.sh` FAILS because its baseline fixture is not clean: it reports "eager-load total (86915 B) exceeds recorded baseline (82900 B)" and "could not compute a safe eager-load pad amount" — the defect this task fixes — alongside `translation` findings under gates 3 and 7 and one gate 9 finding in `skill-typst-research/SKILL.md` |
| Context budgets | `bash .claude/scripts/validate-context-budgets.sh` | FAIL, 11 violations (pre-existing; not a `verify-deploy.sh` gate) |

### Prior Plan Reference

No prior plan for this task. The archive holds five earlier passes at this same surface that each
ended in a baseline move; the standing instruction for this one is that a baseline move is not an
admissible outcome.

### Roadmap Alignment

`specs/ROADMAP.md` lists this task under "Open tasks in no batch" and `milestone_disposition` is
`none` (efficiency work has no milestone yet). This plan advances no roadmap item and adds no
roadmap phase.

## Goals & Non-Goals

**Goals**:
- Bring the live eager-load total to at or below 82,900 B by removing content, with
  `eager_load.baseline_bytes` byte-unchanged.
- Lose no enforced rule: every trimmed passage either keeps its normative statement in the eager
  file or is a restatement of something a hook, lint or admission script enforces on its own.
- Lose no content: text leaves the eager surface only when a non-eager home already states it, or
  after it has been moved to one in the same commit.
- Record per-file before/after bytes and refresh `measured_bytes` / `measured_at`.
- Ratchet the two shape-(a) merge-source ceilings down to the new sizes so the cut cannot silently
  regrow.

**Non-Goals**:
- Moving `eager_load.baseline_bytes` in either direction.
- Narrowing any rule's `paths:` glob (see Decisions).
- Editing `state-management.md`, `error-handling.md`, `artifact-formats.md`, the three
  frontmatter-absent rules, or any `EXTENSION.md` other than sapience's.
- Changing any hook, lint, script or test.
- Fixing the pre-existing `validate-context-budgets.sh` violations or the `translation` extension's
  doc-lint findings.
- Making the Gate 20 baseline aware of extension load state (recorded as a follow-up in Decisions).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A trim deletes an anchor that a hook's stderr message or a test comment cites by name | M | M | Phase 1 names the anchors that must survive verbatim and greps for each after editing |
| A relocated paragraph is dropped rather than moved | H | L | The rule is delete-only-if-already-stated, otherwise move in the same commit; each candidate's task names the home and a grep that confirms the statement exists there |
| The per-candidate byte estimates are optimistic and the total stays over 82,900 B | M | L | The list is sized ~1,950 B past the 4,015 B needed. If it still falls short, the phase is marked `[PARTIAL]` with per-candidate actuals; the baseline is not moved and no unlisted cut is improvised |
| The extension load state grows before implementation (the `translation` extension, 1,776 B, is being built by a sibling task) | M | M | Phase 1 opens by re-measuring and recording the active-extension list; a load-state delta is attributed by name in the record. The ~1,950 B margin covers a `translation` load |
| A sibling task edits one of the same source files between planning and implementation | M | L | Re-read each file immediately before editing; before-figures are taken at phase start, not carried from this plan |
| Adding lines to `git-workflow-narrative.md` (loaded by `general-implementation-agent`) worsens an already-failing context budget | L | H | Accepted: that agent is already over its cap at baseline, so the violation count cannot change; the criterion is "still 11 violations", and the narrative receives only text it does not already state |
| A pre-redeploy suite run reads the old deployed copy of an edited file and passes vacuously | M | M | Phase 1's suite run is stated as attesting only "nothing else regressed"; Phase 2 re-runs the same set after the redeploy |
| A whole-file `jq` rewrite reflows `orchestrator-context-budget.json` or an `index-entries.json` | L | M | Budget JSON is edited with exact-string replacement; `line_count` is written with the generator's `--write --only` narrowed form |
| The redeploy commits the pre-existing uncommitted `.claude-extensions.json` load entries (logos, typst) | L | H | Expected and correct: the file is state territory, the redeploy regenerates it from the same load state, and the phase commit message says so |

## Decisions

**D1. Remove content; the ceiling does not move.** `baseline_bytes` stays 82,900. If the listed
candidates do not reach it, the outcome is a `[PARTIAL]` phase and a revised plan, never a
rounded-up baseline.

**D2. Delete-only-if-already-stated.** A passage leaves an eager file under exactly one of two
conditions: (a) a named non-eager file already states it, confirmed by grep before the deletion; or
(b) it is moved into a named non-eager file in the same commit. A passage satisfying neither stays
where it is, and its bytes are simply not reclaimed. This is what keeps "trim the restatement, not
the enforcement" checkable.

**D3. `paths:` globs are not narrowed.** Each eager rule's glob (`specs/**/*`, `.claude/**/*`,
`**/*`) matches what the rule governs, and every real dispatch reads under both `specs/` and
`.claude/`. Narrowing a glob until it stops matching the measurement's two probe paths would lower
the reported number while leaving every real session's load unchanged — moving the number rather
than the content, which is the pattern this task exists to break.

**D4. Which merge sources are folded, and why only those.** Every active extension's contribution
was measured (table above). Two are cut: literature's (largest shape-(a) source after core; it
carries five `--lit` reference subsections, 1,726 B, under a section that already calls itself a
pointer) and sapience's (largest `EXTENSION.md`, exactly at the 60-line limit, restating detail its
own `domain/` notes hold). Core's merge source loses one passage that restates two guides it
already cites. The remaining `EXTENSION.md` files were measured but not audited paragraph by
paragraph, and are left untouched; the logos and typst sections are what a loaded extension
legitimately costs.

**D5. Relocation homes are chosen to avoid agent-loaded notes.** The `--lit` reference goes to
`patterns/literature-command-modes.md` (loaded only by `literature-agent` and `/literature`), not
`patterns/agent-exploration.md` (loaded by the planner and both general agents). Rule detail goes
to `standards/git-workflow-narrative.md`, the existing designated home for it.

**D6. The CSLib section in `pr-prohibition.md` shrinks to one sentence rather than moving to
cslib's `EXTENSION.md`.** Moving it would add bytes to the eager surface of every repository that
loads cslib. The universality statement stays in the core rule; the workflow detail already lives
in cslib's own `pr-command-workflow.md`.

**D7. The two shape-(a) ceilings in `claudemd-size-budget.json` are lowered by that file's own
formula.** Lowering a ceiling after a cut is the regression-prevention use the file documents, and
it is the opposite direction from the standing pattern. `orchestrator-context-budget.json`'s
`baseline_bytes` is deliberately not ratcheted, per the description's "unmoved".

**D8. Follow-up, recorded not built: the Gate 20 baseline is blind to extension load state.**
The whole 4,044 B delta came from loading one extension and its dependency, with almost no change
to any existing file. A fixed total cannot tell "content regrew" from "an extension was loaded",
which is why the same gate has been re-baselined five times. A per-extension contribution ceiling
(Rule U bounds lines, not bytes) or a load-state-relative baseline would address the cause. This
belongs to a separate task; Phase 2 writes it into the record file so the orchestration conclusion
can route it.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

Phase 2 measures, ratchets and redeploys what Phase 1 lands, so it cannot start until Phase 1 is
committed. The ten candidates inside Phase 1 share no ordering edge and are one phase.

### Phase 1: Cut the ten candidates from the eager surface [COMPLETED]

**Goal**: the source-store eager surface measures at or below 82,900 B, with every removed passage
either already stated in, or moved to, a named non-eager file.

**Tasks**:
- [x] **Open the record.** Re-run `REPO_ROOT=$(pwd) bash .claude/scripts/measure-eager-context.sh
      --check` and create the record file with: the starting commit, the TOTAL and four subtotals,
      the active-extension list (`jq -r '.extensions|keys[]' .claude-extensions.json`), and
      `wc -c` for each of the five eager files this phase edits. If any figure differs from
      "Plan-Time Measurements" above, record both and attribute the difference by file or by
      extension before editing anything. *(completed: all plan-time figures confirmed unchanged, TOTAL 86,915 B)*
- [x] **G1 — `git-workflow.md`, Commit-Per-Green-Substep Mandate: delete the draft-history
      sentence** ("This replaces an earlier, contradictory version of this rule ... and has been
      removed."). It narrates the rule's own revision history, which
      `no-record-versioning-in-deliverables.md` forbids in a deliverable. Pure deletion; the
      mandate itself and its pointer paragraph stay. Est. 310 B. *(completed: 287 B reclaimed)*
- [x] **G2 — `git-workflow.md`, Never Run: collapse the `git push` bullet** to the prohibition
      plus a pointer to `pr-prohibition.md` §3, which already states the `/please` exception, the
      git-extension dependency, and that `guard-git-push.sh` holds in every load state. Keep
      "`git push --force` to main/master" and "all `git push` is prohibited" in the bullet. Before
      deleting the `git-push-granted.sh` fail-closed sentence, grep
      `context/standards/git-workflow-narrative.md` for `git-push-granted.sh`; if absent, move the
      sentence there. Est. 390 B. *(completed: 276 B reclaimed; the fail-closed sentence was already stated in the narrative Git Surface Boundary Map, so deleted, not moved)*
- [x] **G3 — `git-workflow.md`, `## Branch`: reduce to the rule** (a commit lands on the primary
      tree's checked-out branch; no script creates or switches one during dispatch work except
      `git-snapshot.sh --branch`; an invocation off the declared `integration_branch` is refused
      at admission) plus the existing two pointers. The session-mint ordering and the dirty-path
      warning mechanics are admission-script behavior; confirm each is stated in the narrative's
      "Branch Strategy" section (it cites `batch_admission_evaluate`) and move whichever is not.
      Est. 600 B. *(completed: 504 B reclaimed; session-mint ordering and dirty-path warning mechanics are both already stated in repo-level-declarations.md, which the section already cites, so nothing was moved)*
- [x] **G4 — `git-workflow.md`, Session ID: move the generation snippet** (the `**Generation**`
      label and its code block) to the narrative's "Session ID Lifecycle" section, which today
      holds only the four lifecycle steps. Keep the format line and the example in the rule.
      Est. 280 B. *(completed: 162 B reclaimed; snippet moved verbatim to the narrative)*
- [x] **G5 — `git-workflow.md`, No Destructive Git on Uncommitted Work: tighten the exemption and
      walkthrough prose.** Stays in full: the section heading, the `**Forbidden on a dirty tree**`
      list, both numbered exemptions as one line each, the "run `git-snapshot.sh <task-number>`
      first, task number explicit" instruction, the MUST NOT on the default reverting form with
      its `--no-revert` alternative, the `**Not blocked**` paragraph, and the stash-identity
      enforcement paragraph. Goes: the `/todo` safety-commit elaboration under exemption 1 and
      the duplicated see-also chain in the closing paragraph. The narrative's "Snapshot Mode
      Detail" section already holds the rollback walkthrough and the `--allow-out-of-scope`
      mechanics; grep it for the `/todo` safety-commit flow and move that sentence there if
      absent. Est. 450 B. *(completed: 450 B reclaimed; the /todo safety-commit sentence was absent from the narrative and was moved there)*
- [x] **PR1 — `pr-prohibition.md`, CSLib section: replace the section with one sentence** stating
      that an extension-provided, user-invoked command (CSLib's `/pr`) is the only other path that
      pushes or opens a pull request, and that the prohibitions hold whichever extensions are
      loaded. The workflow pointer is already carried by cslib's own
      `context/project/cslib/pr-command-workflow.md`; do not edit any cslib file. Est. 300 B. *(completed: 190 B reclaimed; a one-clause pointer to the cslib workflow note is kept so that note stays reachable from the rule)*
- [x] **PR2 — `pr-prohibition.md`, Rationale: keep the first paragraph, move the second** (the two
      review failure modes and "neither is caught by the push guard") into a new short section of
      `git-workflow-narrative.md`, leaving a one-line pointer. §4 of the rule already carries the
      normative half ("Read before you write"; published text is never altered). §1–§5 and
      "Required Behavior" are not touched. Est. 440 B. *(completed: 353 B reclaimed; paragraph moved verbatim to a new narrative section)*
- [x] **L1 — literature `merge-sources/claudemd.md`: move the five `--lit` reference
      subsections** (`specs/literature/ Directory Convention`, `When to Use --lit`,
      `Relationship to --clean`, `Composability`, `Per-Invocation Only`; 1,726 B) into a new
      section of `patterns/literature-command-modes.md`, verbatim, and replace them with one
      pointer sentence under the `## Literature Mode (--lit)` heading. Keep that section's three
      opening paragraphs. Then re-read core's `## Literature Mode (--lit) — Extension Pointer`
      sentence against the shortened section and fix its wording only if it now misdescribes it,
      never growing it. Est. 1,500 B. *(completed: 1,453 B reclaimed, 4,918 -> 3,465 B; the 1,728 B block moved verbatim under a new "--lit Flag Reference" section; the core pointer sentence is re-read and fixed in the C1 commit, which edits the same file)*
- [x] **S1 — sapience `EXTENSION.md`: fold four descriptive paragraphs to pointers, delete-only.**
      Candidates: "Per-repo activation" (hook-by-hook enumeration), "What this extension adds"
      (the four-script list), "Primary-session content-scoping residual", and "Mechanical gap".
      For each sentence removed, first confirm the fact is stated in
      `context/project/sapience/domain/per-repo-scoping.md` or `domain/injection-site-scoping.md`;
      a sentence with no such home stays. Kept verbatim: "Postflight wrapup", the "Do NOT call
      `sapience_remember` proactively mid-run" instruction, "Superseding the vendor SessionStart
      nudge", the `/sapience` line, and the Context Pointers list. No sapience context note is
      edited. Est. 1,000 B. *(completed: 958 B reclaimed, 3,910 -> 2,952 B, 60 -> 48 lines; every removed fact confirmed by grep in per-repo-scoping.md or injection-site-scoping.md; the 7-grant count and the self-report instruction are kept in the eager file)*
- [x] **C1 — core `merge-sources/claudemd.md`, Task-Type-Based Routing: replace the three
      extension-authoring paragraphs** (dependencies, lifecycle hooks, `keyword_overrides`; 938 B)
      with one sentence pointing at `context/guides/extension-development.md` and
      `docs/guides/creating-extensions.md#lifecycle-hooks`. Both guides already state all three
      (plan-time grep: `keyword_overrides` section, silent dependency loading, `## Lifecycle
      Hooks`); re-confirm the depth-limit-of-5 and circular-detection facts by grep and keep any
      that is absent. Est. 700 B. *(completed: 707 B reclaimed by C1 plus 77 B from the literature pointer sentence, which misdescribed the shortened section and was reworded shorter; core merge source 17,320 -> 16,536 B; depth-limit-of-5, circular detection, silent dependency loading, lifecycle hooks and keyword_overrides all confirmed present in the two guides)*
- [x] **Reconcile `line_count`** for the two context notes that received text:
      `bash .claude/scripts/generate-context-line-counts.sh --write --only
      agent-system/extensions/core/context/standards/git-workflow-narrative.md,agent-system/extensions/literature/context/project/literature/patterns/literature-command-modes.md`.
      The deployed copy of this generator is not edited by this plan and writes only to the source
      store, so it gives a true result before the redeploy. *(completed: narrative 425 -> 449, command-modes 41 -> 86; --check passes with 0 mismatches)*
- [x] **Review both registration descriptions against the new content.** Read the `summary` field
      of the `standards/git-workflow-narrative.md` entry in core's `index-entries.json` and of the
      `project/literature/patterns/literature-command-modes.md` entry in literature's, each
      against what the note now contains, and amend each so it names the added material (the
      literature summary currently reads "two-mode `/literature`, discovery tiers" and is expected
      to need the `--lit` flag reference added). Neither extension's `README.md` has a row for
      either note (plan-time `grep -c` returned 0 in both); re-confirm with the same grep and
      record the conclusion in the record file. *(completed: both summaries amended; neither README has a row for either note)*
- [x] **Re-measure** and append to the record file the after-bytes for each edited eager file, the
      new TOTAL, and each candidate's actual reclaim beside its estimate. *(completed: TOTAL 81,499 B, 1,401 B under the ceiling; 5,417 B reclaimed against 5,970 B estimated)*
- [x] **If the new TOTAL is above 82,900 B**: do not move the baseline and do not cut anything not
      listed above. Mark this phase `[PARTIAL]`, and state in the record file the shortfall and
      which candidates under-delivered, so the plan can be revised with further candidates judged
      on their own merits. *(completed: condition not met — TOTAL is 81,499 B, so the phase closes normally)*

**Timing**: 2.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-context-reachability.sh,test-corroborate-phase-counts.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-guard-destructive-git.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-plan-file-scope-harvest.sh,test-roadmap-command-registration.sh,test-sapience-capture.sh,test-solver-offload-provider-seam.sh,test-validate-no-task-references.sh,test-validate-wiring.sh`
names the real suites `suite_selection_select` returned when called once over this phase's ten
declared paths (its output was mixed: `literature-command-modes.md` and the `specs/**` record file
map to no suite — the first is covered by the gate 3,4 check below, the second by a read-through —
so the sentinel is not claimed).

**Scope Hypothesis**: the ten candidates reclaim about 5,970 B in total (G1 310, G2 390, G3
600, G4 280, G5 450, PR1 300, PR2 440, L1 1,500, S1 1,000, C1 700), landing the total near
80,950 B. These are estimates from section and passage byte counts taken at `fd767753c`, not
measurements of the edited result; confirm each by `wc -c` before and after its own edit and
record the actual. A second hypothesis: no suite asserts on any removed text — at plan time the
only out-of-rule references to these files' wording were the anchors listed under Verification,
all of which are kept. Confirm by the suite run after editing; if a suite does key on removed
text, restore that text rather than editing the suite, since no test file is in this phase's scope.

**Files to modify**:
- `agent-system/extensions/core/rules/git-workflow.md` - G1 through G5
- `agent-system/extensions/core/rules/pr-prohibition.md` - PR1 and PR2
- `agent-system/extensions/core/context/standards/git-workflow-narrative.md` - receives the
  Session ID generation snippet, the review failure-mode paragraph, and any G2/G3/G5 sentence it
  does not already state
- `agent-system/extensions/core/index-entries.json` - the narrative note's entry only: its
  line count and its summary
- `agent-system/extensions/core/merge-sources/claudemd.md` - C1, and the literature pointer
  sentence only if L1 makes it inaccurate
- `agent-system/extensions/literature/merge-sources/claudemd.md` - L1
- `agent-system/extensions/literature/context/project/literature/patterns/literature-command-modes.md` -
  receives the five `--lit` reference subsections
- `agent-system/extensions/literature/index-entries.json` - the command-modes note's entry
  only: its line count and its summary
- `agent-system/extensions/sapience/EXTENSION.md` - S1
- `specs/922_reduce_eager_context_surface/records/eager-surface-before-after.md` - created here;
  starting figures, per-file before/after, per-candidate actuals

**Verification**:
- `REPO_ROOT=$(pwd) bash .claude/scripts/measure-eager-context.sh --check` reports
  `TOTAL: N B` with N at or below 82,900 and `Volatile-file hits: 0`. The script predicts from the
  source store and is not edited by this plan, so this is a true reading before the redeploy.
- `jq '.eager_load.baseline_bytes' agent-system/extensions/core/context/config/orchestrator-context-budget.json`
  still prints `82900`, and that file is absent from this phase's diff.
- The suite set named in Tier Justification: 15 passed, 0 failed, matching the plan-time baseline
  at `fd767753c`. **A pre-redeploy run cannot see this phase's new text wherever a suite resolves
  its subject deploy-tree-first**; this run attests only that nothing else regressed, and Phase 2
  re-runs the set against the redeployed tree.
- `bash .claude/scripts/generate-context-line-counts.sh --check` passes with 0 mismatches
  (baseline: PASS).
- `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4
  /home/benjamin/.config/nvim`: gate 4 PASS (baseline PASS). Gate 3 is read baseline-relative: no
  finding names a file this phase touched, and its findings stay at or below the recorded 3, all
  in the `translation` extension. Gate 3's deployed-versus-source component, and gates 5 and 13,
  necessarily go red once a source-store file is edited and are DEFERRED BY NAME to Phase 2, which
  declares `__WHOLE_TREE__`; a clean pass on them is not a criterion here.
- Anchors survive verbatim in `git-workflow.md` (each `grep -c` returns 1 or more):
  `### Commit-Per-Green-Substep Mandate`, `## Branch`, `### Never Run`,
  `### No Destructive Git on Uncommitted Work`, `**Forbidden on a dirty tree**`, `**Not blocked**`,
  `### No History Rewrites While Another Writer Is Live`, `guard-destructive-git.sh`,
  `--no-revert`. And `grep -c 'replaces an earlier' agent-system/extensions/core/rules/git-workflow.md`
  returns 0.
- `pr-prohibition.md` still carries headings `### 1.` through `### 5.` and `## Required Behavior`,
  each byte-identical to the starting commit (`git diff` shows hunks only in the Rationale and
  CSLib regions).
- Rule U and Rule V hold: `wc -l agent-system/extensions/sapience/EXTENSION.md` is at most 60;
  literature's merge source is under 5,250 B and core's under 19,950 B.
- Every moved passage is present in its named home: a grep for one distinctive phrase from each of
  G4, PR2 and L1 (and from any G2/G3/G5 sentence that was moved) returns a hit in the target file.

---

### Phase 2: Measure, ratchet, redeploy and close [COMPLETED]

**Goal**: the measurement is recorded, the merge-source ceilings are ratcheted to the new sizes,
the deployed tree carries Phase 1's text, every trimmed rule's enforcement is shown firing, and
Gate 20 passes in `hard` mode.

**Tasks**:
- [x] Re-run `REPO_ROOT=$(pwd) bash .claude/scripts/measure-eager-context.sh --check` and take the
      TOTAL as the figure to record. *(completed: TOTAL 81,499 B)*
- [x] In `orchestrator-context-budget.json`'s `eager_load` object, set `measured_bytes` to that
      TOTAL and `measured_at` to the measurement date, and append one dated sentence to `note`
      saying the surface was reduced by content removal with `baseline_bytes` unmoved, naming the
      files cut. Use exact-string replacement, not a whole-file `jq` rewrite. The sentence cites
      no task number and describes the current state only. `baseline_bytes` stays `82900`. *(completed: measured_bytes 81499, measured_at 2026-12-24, one dated sentence appended; baseline_bytes still 82900)*
- [x] In `claudemd-size-budget.json`, refresh the `core` and `literature` entries:
      `measured_bytes` and `measured_at` from `wc -c` of each merge source, and `ceiling_bytes`
      and `derivation` recomputed by that file's own stated formula (round up to the next 1,000 B,
      plus 5% headroom). Both ceilings move down. *(deviation: altered — the file's own formula rounds to the next 500 B, not 1,000 B; core 19,950 -> 17,850, literature 5,250 -> 3,675)*
- [x] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool timeout raised to
      600000). The redeploy rewrites `.claude-extensions.json`, which already carries uncommitted
      logos and typst load entries from before this task; committing the regenerated file is
      expected, and the commit message says it includes them. *(completed: RESULT=landed_verify_red — the deploy landed; its fast-gate verification is red on gates 3, 7 and 9 only, all outside this task: translation manifest entries and skill-typst-research/SKILL.md)*
- [x] Confirm the deployed copies match: `diff -q` each of `.claude/rules/git-workflow.md` and
      `.claude/rules/pr-prohibition.md` against its source-store original, and
      `wc -c .claude/CLAUDE.md` against the measurement's predicted assembled size. This is the
      first point in the plan at which reading a deployed copy is meaningful. *(completed: both rules, the narrative, the command-modes note and the budget JSON are byte-identical to source; .claude/CLAUDE.md is 39,796 B, exactly the predicted assembled size)*
- [x] Run the gates Phase 1 deferred, plus Gate 20:
      `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate
      3,4,5,13,20 /home/benjamin/.config/nvim` with `ORCHESTRATOR_BUDGET_GATE_MODE` unset (its
      default is `hard`). *(completed: gates 4, 5, 13 and 20 PASS in hard mode; gate 3 FAIL on the same 3 baseline translation findings only)*
- [x] Re-run Phase 1's Tier Justification suite set against the redeployed tree. *(completed: 15 passed, 0 failed, inside the verify-touched run)*
- [x] **Show enforcement still fires.** Run
      `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
      test-guard-destructive-git.sh,test-guard-git-push.sh,test-guard-gh-write.sh,test-batch-admission-lib.sh`
      and confirm the three guard hooks are registered:
      `grep -c 'guard-destructive-git.sh\|guard-git-push.sh\|guard-gh-write.sh' .claude/settings.json`
      returns 3 or more. Write the enforcement table into the record file, one row per trimmed
      rule passage: G2 push prohibition -> `guard-git-push.sh` (`test-guard-git-push.sh`); G3
      off-branch refusal -> `batch_admission_evaluate` (`test-batch-admission-lib.sh`); G5
      destructive-git and stash-identity rules -> `guard-destructive-git.sh`
      (`test-guard-destructive-git.sh`); PR1/PR2 PR, merge and review prohibitions ->
      `guard-gh-write.sh` (`test-guard-gh-write.sh`), with §1's `gh pr create` noted as
      rule-only both before and after, exactly as §5 of the rule already states. G1, G4, L1, S1 and
      C1 remove no enforced rule; the table says so for each and names what normative text, if
      any, was kept. *(completed: all four enforcement suites pass; three guard hooks registered; table written)*
- [x] Complete the record file: final per-file before/after table, total before/after against the
      unmoved 82,900 B, the corrected attribution from "Plan-Time Measurements", the enforcement
      table, the `validate-context-budgets.sh` violation count (baseline 11), and Decision D8's
      follow-up stated as an open item for a separate task. *(completed)*
- [x] Run the scoped touched-path check over this task's own paths (see Verification). *(completed: 56 suites, 53 passed; the 3 failures are the two baseline suites, each failing only on translation / typst findings with the eager-load lines gone, plus test-orchestrate-cycle-plan.sh, a 600 s wall-clock timeout under batch load that passes when re-run alone; full gate set deferred to the batch close)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: full

**Files to modify**:
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - the eager-load
  measured bytes and date, plus one appended note sentence; the baseline value is untouched
- `agent-system/extensions/core/context/config/claudemd-size-budget.json` - the core and
  literature entries, ceilings lowered by the file's own formula
- `specs/922_reduce_eager_context_surface/records/eager-surface-before-after.md` - completed
- `__WHOLE_TREE__` - whole-tree regeneration: the deploy script rewrites the entire deployed tree,
  so this phase serializes against any other task that would do the same
- `.claude-extensions.json` - rewritten by the redeploy (digest, source head, and the load
  entries already present in the working tree)

**Verification**:
- Gate 20 passes in `hard` mode on all of its sub-checks: volatile-file hits 0, both per-file
  ceilings within bounds, and "eager-load total (N B) within baseline (82900 B)".
- `git diff fd767753c -- agent-system/extensions/core/context/config/orchestrator-context-budget.json`
  shows no change to the `baseline_bytes` line.
- Gates 4, 5 and 13 PASS (each green at the starting commit). Gate 3 is read baseline-relative:
  findings at or below the recorded 3, every one in the `translation` extension, none naming a
  file this task touched. If a sibling has cleared them, 0 findings is also a pass.
- Phase 1's suite set: 15 passed, 0 failed, now against the redeployed tree.
- The four enforcement suites all pass (each passed at `fd767753c`), and the three guard hooks are
  registered.
- `test-verify-deploy-context-budget.sh`, read per check rather than by exit code: its
  "eager-load total ... exceeds recorded baseline" and "could not compute a safe eager-load pad
  amount" lines are gone. Any failure that remains must name only the `translation` extension or
  `skill-typst-research/SKILL.md`, the findings recorded at baseline as outside this task's scope;
  a full pass is also a pass.
- `test-routing-resolution.sh` is held at baseline: at most its two recorded failing asserts, both
  naming `translation/manifest.json`.
- `bash .claude/scripts/validate-context-budgets.sh` reports 11 violations, unchanged from
  baseline, with no agent newly over its cap.
- The scoped touched-path check over this task's own edits, against the redeployed tree:
  `bash .claude/scripts/verify-touched.sh` followed by every path in both phases' `Files to
  modify` blocks except the `__WHOLE_TREE__` sentinel. Its verdict is read against the two
  baseline rows above: no failing suite other than the two recorded there, and neither failing
  for a reason this task introduced.
- The complete gate set is DEFERRED to the orchestration close, which owns the
  once-per-invocation full battery. This phase invokes no independent full battery as its own
  criterion; `deploy-headless.sh`'s built-in post-deploy verification is part of landing the
  deploy, not a second sweep.

## Testing & Validation

- [x] `measure-eager-context.sh --check` reports a TOTAL at or below 82,900 B, with
      `eager_load.baseline_bytes` still 82,900. *(completed: 81,499 B)*
- [x] `verify-deploy.sh --only-gate 20` passes in `hard` mode after the redeploy. *(completed)*
- [x] The record file holds before and after bytes for every touched eager file and each
      candidate's actual reclaim, and `measured_bytes` / `measured_at` are refreshed. *(completed)*
- [x] The enforcement table names a mechanism for every trimmed rule passage, and the four
      enforcement suites and the hook-registration grep back it. *(completed)*
- [x] Every moved passage is found by grep in its named non-eager home. *(completed)*
- [x] Phase 1's 15-suite set passes both before and after the redeploy; gates 4, 5 and 13 pass;
      gate 3 shows no finding in a file this task touched. *(completed)*
- [x] `line_count` check passes; both amended `summary` fields describe their notes' new content. *(completed)*

## Artifacts & Outputs

- Five trimmed eager sources: `core/rules/git-workflow.md`, `core/rules/pr-prohibition.md`,
  `core/merge-sources/claudemd.md`, `literature/merge-sources/claudemd.md`,
  `sapience/EXTENSION.md` (all under `agent-system/extensions/`).
- Two non-eager notes that receive moved text, with their `index-entries.json` rows reconciled:
  `core/context/standards/git-workflow-narrative.md` and
  `literature/context/project/literature/patterns/literature-command-modes.md`.
- Two refreshed budget files under `agent-system/extensions/core/context/config/`.
- `specs/922_reduce_eager_context_surface/records/eager-surface-before-after.md` — the
  measurement record, enforcement table, corrected attribution and the D8 follow-up.
- A regenerated `.claude/**` tree and `.claude-extensions.json`.
- `specs/922_reduce_eager_context_surface/summaries/01_reduce-eager-context-surface-summary.md`.

## Rollback/Contingency

Both phases are text and JSON edits plus one regeneration, committed separately, with Phase 1
committed per green sub-step (one candidate, or one extension's candidates, per commit). Reverting
means `git revert` of the relevant commit followed by a re-run of `deploy-headless.sh`; no
working-tree discard is involved, so no snapshot-then-rollback recipe applies. A single candidate
that proves wrong (a lost anchor, a suite keyed on removed text) is reverted on its own without
disturbing the others, and its bytes are simply not reclaimed. If the total cannot be brought to
82,900 B from the listed candidates, the contingency is a `[PARTIAL]` Phase 1 and a revised plan —
not a baseline move.
