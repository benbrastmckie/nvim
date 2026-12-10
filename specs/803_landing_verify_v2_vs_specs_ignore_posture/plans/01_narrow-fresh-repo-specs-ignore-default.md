# Implementation Plan: Task #803

- **Task**: 803 - Rule on which surface yields where the default specs-tree-ignore posture meets task-landing-verify.sh's V2 attribution check
- **Status**: [IMPLEMENTING]
- **Effort**: 2.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/803_landing_verify_v2_vs_specs_ignore_posture/reports/01_v2-attribution-ignore-posture-ruling.md
- **Artifacts**: plans/01_narrow-fresh-repo-specs-ignore-default.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Implements the research round's ruling — **disposition (c)**: the fresh-repo default narrows so a
newly initialized consumer repository no longer gets its whole `specs/` tree gitignored, leaving
`specs/.gitignore`'s already-unconditional 32-member ephemeral-only block as the sole default.
Durable task provenance stays tracked by default; `task-landing-verify.sh` is not edited, so its
V2 attribution check passes on its own in the new default posture with no exemption granted.
Three sequential phases: retire the whole-tree generator and its call site; rewrite the standards
section plus its coupled doc-sync pin and derived `line_count`; redeploy and discharge the gates.

### Premise Re-Validation (dispatch obligation; results stated even where unchanged)

- **CONFIRMED unchanged**: V2's predicate (`scripts/task-landing-verify.sh`, subject-only
  `^task ${task_number}(:| phase )`, `refuse 11`, no path test); the three generators in
  `scripts/lib/runtime-file-patterns.sh` at lines 364/389/434; `init-specs.sh` Step 5b's
  `git ls-files -- specs/`-empty gate writing the managed block to the repo-root `.gitignore`.
- **DRIFTED, direction unaffected**: this repo tracks `specs/` — description says 10483 files,
  live count is 10516 at HEAD `0fffd51aa`.
- **FALSE as written**: "dependency edge already recorded" between this task and the dependent
  `task-landing-verify.sh` implementation task (764). Live `specs/state.json` has
  `depends_on: null` on **both**. Immaterial here (the ruling abandons 764 rather than sequencing
  after it), but not silently carried.
- **NOT RE-VERIFIABLE from this host**: sf1-engine's HEAD `6ab76f94` and its task 179 — that
  repository is not present locally. The ruling's remedy for that class is a procedure statement,
  not a measurement.
- **NEWLY PINNED DOWN** (the report left these unnamed): the coupled doc-sync pin is **Case 7** at
  `scripts/tests/test-runtime-file-tracking.sh:258-278`, pinning the `gitignore-specs-tree-ignore`
  fence to `specs_tree_ignore_block()`; Case 3 pins the separate plain `gitignore` fence to
  `runtime_ignore_block()`. `agent-system/extensions/core/index-entries.json` carries
  `line_count: 856` for `standards/orchestrator-runtime-files.md`, matching its live `wc -l` — so
  the doc edit moves that quantity.

## Goals & Non-Goals

**Goals**: stop writing a whole-tree `/specs/` rule as a fresh repository's automatic default;
keep the whole-tree posture available as an affirmative, hand-applied opt-in; record in the
standards document the residual terminus for a consumer that keeps that posture by informed
choice, and the remedy for one already stuck in it.

**Non-Goals**: editing `scripts/task-landing-verify.sh` (forbidden by the task's implementation
boundary, excluded from `file_scope`); altering any existing consumer's managed ignore block;
performing the abandonment state-write on the dependent task (Decision 3).

## Decisions

1. **The `init-specs.sh` call-site tension (research Recommendation 5): shape (ii).** Extend
   `file_scope` to include `agent-system/extensions/core/scripts/init-specs.sh` and remove Step
   5b's call site cleanly. Shape (i) (retarget the generator to a comment-only block) is rejected:
   it would still write a sentinel-delimited managed region carrying no pattern into a file the
   consumer owns, and leave a live call to a function that does nothing. The `file_scope`
   amendment happens by declaring the path in Phase 1's `Files to modify` block — the sanctioned
   `scripts/plan-file-scope-harvest.sh` mechanism, not a hand edit to `state.json`.
2. **The ruling's task-number-bearing statements live in `specs/**`, not the deliverable doc.**
   `no-task-references-in-deliverables.md` covers the whole repository except `specs/**`, and
   `agent-system/**` is in-repo. The standards document therefore records the rejected
   checker-side disposition and the stuck-consumer remedy by **durable anchor** (the V2
   attribution predicate in `scripts/task-landing-verify.sh`; "a consumer already in the
   all-ignored posture whose specs-only work cannot land"), never by number. The numbered DONE
   WHEN statements — the dependent task is **abandoned**; sf1-engine's 179 takes the
   reverse-direction remedy — live in this plan and the completion summary, which are exempt.
3. **The abandonment itself is not performed here.** The bar requires the ruling to *state* the
   dependent task's disposition, which it does. Mutating another task's status mid-run would be a
   cross-task `state.json` write while sibling dispatches are concurrently live; it is surfaced as
   a user follow-up instead.
4. **`check-record-versioning.sh` constrains the rewrite.** The section currently opens "**The new
   default**". The rewrite states the posture split as it stands, with no "no longer" /
   "previously" / "formerly" / "used to" framing.

## Implementation Phases

**Dependency Analysis**: Wave 1 = Phase 1 (no blockers); Wave 2 = Phase 2 (blocked by 1); Wave 3 =
Phase 3 (blocked by 2). No phases run in parallel — the Case 7 pin must match whatever Phase 1
decides the lib emits, and Phase 3 must observe both.

### Phase 1: Retire the Whole-Tree Default in the Lib and Its Call Site [COMPLETED]

**Goal**: a fresh repository's `init-specs.sh` run writes nothing to the repo-root `.gitignore`.

**Tasks**:
- [x] Remove `specs_tree_ignore_block()` (lines 434-448 region, including its 9-line header) from
      `scripts/lib/runtime-file-patterns.sh`. *(completed)*
- [x] Remove `init-specs.sh`'s Step 5b block entirely (the `# ── Step 5b:` comment through the
      closing `fi` of its work-tree guard, beginning at line 184), plus the now-unused
      `SPECS_TREE_GITIGNORE_BEGIN`/`_END` assignments (lines 98-99) and the header references at
      lines 30-35 and 187. *(completed: also rewrote the header's list-item 5/5b prose and the
      Non-Destructive/Idempotent paragraphs that described the two-posture split, since those
      referenced the removed step by name)*
- [x] Confirm no other caller remains:
      `grep -rn 'specs_tree_ignore_block\|SPECS_TREE_GITIGNORE'` over the source store should
      leave only `scripts/tests/test-runtime-file-tracking.sh` and
      `context/standards/orchestrator-runtime-files.md`, both handled in Phase 2. *(completed:
      confirmed exactly those two files remain)*
- [x] Leave `scripts/lib/specs-ignore-lib.sh`'s `specs_tree_is_gitignored()` and
      `git-commit-scoped.sh`'s V13 posture-aware skip untouched — the posture stays supported as a
      hand-applied opt-in, so both predicates keep their jobs. *(completed: confirmed neither
      references the removed function)*

**Timing**: 45 minutes

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-approve-paths.sh,test-batch-admission-lib.sh,test-check-working-tree-residue.sh,test-deploy-baseline-lib.sh,test-deploy-orphans.sh,test-deploy-propagation.sh,test-init-specs.sh,test-lint-roadmap-batch-proposals.sh,test-orchestrate-conclusion-roadmap.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-recap.sh,test-orchestrate-unwind-dispatch.sh,test-runtime-file-tracking.sh,test-verify-deploy-context-budget.sh` — the source-store form, because these are source-store edits not yet redeployed; this is `suite_selection_select`'s verbatim output over this phase's whole declared path set, run once as a single multi-path invocation.

**Scope Hypothesis**: `specs_tree_ignore_block()` has exactly three consumers (`init-specs.sh`,
Case 7, the doc's pinned fence) and the `SPECS_TREE_GITIGNORE_*` markers exactly one
(`init-specs.sh`). Confirm by re-running the grep in the third task above at HEAD before deleting
anything; a fourth consumer means this task list is incomplete.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh` - remove the whole-tree generator
- `agent-system/extensions/core/scripts/init-specs.sh` - remove Step 5b, its two sentinel variables, its header references

**Verification**:
- The `--only` suite run named in Tier Justification above: measure it at HEAD **before** editing
  to establish the baseline, then report the post-edit verdict relative to that baseline (this
  plan is light-tier and deliberately measures no baseline at plan time). `test-init-specs.sh` and
  `test-runtime-file-tracking.sh` Case 7 are both EXPECTED to go red here — Case 7's fence is not
  updated until Phase 2 — and that red is the designed coupling, not a regression.
- Any deployed-vs-source drift gate is **deferred by name to Phase 3**, the phase declaring
  `` `__WHOLE_TREE__` ``: this phase commits correct-but-undeployed source-store edits and cannot
  honestly assert a clean pass on such a gate.

---

### Phase 2: Rewrite the Standards Section, the Doc-Sync Pin, and the Derived line_count [COMPLETED]

**Goal**: the document states the narrowed default, the opt-in posture, the residual terminus and
the stuck-consumer remedy; Case 7 and `index-entries.json` agree with the new reality.

**Tasks**:
- [x] Rewrite `context/standards/orchestrator-runtime-files.md`'s "Fresh-Repo Default: Whole
      `specs/` Tree Ignored" section (lines 717-803) and retitle it: the 32-member ephemeral class
      via `runtime_ignore_block()`/`runtime_specs_ignore_block()` is the only pattern set written
      for any repository, fresh or not, and durable provenance (state.json, TODO.md, reports,
      plans, summaries) stays tracked by default. *(completed: retitled to "Ignore Posture for
      specs/: Ephemeral Class by Default, Whole-Tree Only by Explicit Opt-In")*
- [x] Delete the `gitignore-specs-tree-ignore` fenced block and the paragraph pinning it (the
      generator it pinned is gone). Keep "Why the repo root is the only placement that can do
      this" — still the correct mechanics for a consumer hand-applying the opt-in. *(completed)*
- [x] Preserve, not delete, the "Durability of an ignored specs tree" warning and the manual
      opt-in runbook; reframe both as documentation for a consumer that **affirmatively chooses**
      the whole-tree posture by hand. *(completed: runbook rewritten as a literal hand-applied
      `.gitignore` write since init-specs.sh no longer has any automated path to trigger, now that
      Phase 1 removed Step 5b)*
- [x] Add the residual-terminus paragraph: in a repository that keeps the all-ignored posture by
      informed choice, a work item whose only deliverables lie under `specs/` rests below
      completed until that consumer performs the reverse-direction switch — remove the repo-root
      managed block, `git add` the now-trackable durable files, commit under the task's own
      commit-subject convention — after which the V2 attribution predicate in
      `scripts/task-landing-verify.sh` passes unmodified and no exemption is granted. *(completed)*
- [x] Add the rejected-disposition paragraph: permanent checker-side tolerance for the
      all-ignored case (an exemption or skip inside that V2 predicate) is **not** adopted, naming
      the two costs such a disposition would leave standing — the ledger one `git clean` from
      loss, and the untracked artifact that cannot be cited from the tracked document it fed. No
      task numbers in any of this prose (Decision 2). *(completed: verified 0 occurrences via
      check-task-references.sh and 0 new findings via check-record-versioning.sh relative to
      baseline)*
- [x] Update `scripts/tests/test-runtime-file-tracking.sh`: remove Case 7 (lines 258-278) and its
      `specs_tree_ignore_block` invocation; keep Case 3 and Case 6 (Case 6 writes its own literal
      `/specs/` into a scratch repo and never calls the retired generator, so the posture-aware
      skip stays covered). Update the header case inventory to match. *(completed: the top-of-file
      header inventory never enumerated Case 6/7/8 by name, so there was nothing to change there)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write` to reconcile
      `index-entries.json`'s `line_count` for the edited doc (currently 856). *(completed: 873)*
- [x] **Registration-description review** (obligatory; state a conclusion either way): read
      `index-entries.json`'s `summary` for `standards/orchestrator-runtime-files.md` ("Runtime file
      inventory and cleanup contract for orchestrator-managed processes") against the rewritten
      content and state whether it still describes the file. The core extension's `README.md` has
      **no row** for this path (verified by grep at plan time), so there is no README description
      to review — state that conclusion rather than assuming it. *(completed: the summary still
      describes the file — only the ignore-posture subsection's content moved, the document's
      overall scope is unchanged; README.md confirmed to have no row for this path)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-audit-task-proposals.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-deploy-propagation.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-handoff-dispatch-identity.sh,test-index-entries-schema.sh,test-init-specs.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-roadmap-command-registration.sh,test-runtime-file-tracking.sh,test-session-runtime-files.sh` — the source-store form for the same not-yet-redeployed reason as Phase 1; this is `suite_selection_select`'s verbatim output over this phase's whole declared path set (the doc, the test suite, and `index-entries.json`), run once as a single multi-path invocation.

**Scope Hypothesis**: the section to rewrite spans lines 717-803, Case 7 spans lines 258-278, and
the `line_count` to reconcile is 856 — all measured at HEAD `0fffd51aa`. Confirm each at HEAD
before editing; Phase 1 touches neither file, but a sibling dispatch could.

**Files to modify**:
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` - rewrite the fresh-repo-default section, add the residual-terminus and rejected-disposition paragraphs, reframe the durability warning and opt-in runbook
- `agent-system/extensions/core/scripts/tests/test-runtime-file-tracking.sh` - remove Case 7, update the header case inventory
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: the doc edit moves its `line_count` for `standards/orchestrator-runtime-files.md`; regenerated in this same phase because `check-extension-docs.sh` (Gate 3) treats the drift as commit-blocking

**Verification**:
- The `--only` suite run named in Tier Justification above, measured at HEAD before editing and
  reported baseline-relative. Case 3 MUST stay green (it pins the separate plain `gitignore`
  fence, untouched here); `test-init-specs.sh` should return to green once Step 5b's removal and
  the doc agree.
- `bash .claude/scripts/check-task-references.sh` and
  `bash .claude/scripts/check-record-versioning.sh`, each measured at HEAD before editing and
  reported baseline-relative with exit status checked — both bear directly on this phase's prose
  (Decisions 2 and 4).
- Any deployed-vs-source drift gate is **deferred by name to Phase 3**. The `line_count`
  reconciliation is NOT deferred: `generate-context-line-counts.sh --write` writes to the source
  store and needs only the already-deployed `scripts/` tree, which this task does not edit.

---

### Phase 3: Redeploy and Discharge the Gate Set [COMPLETED]

**Goal**: the deployed tree matches the source store and the task's verification obligation is
discharged.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed `.claude/**` tree.
      *(completed: 43 checks, 0 failures)*
- [x] Run `bash .claude/scripts/tests/test-runtime-file-tracking.sh` — **here and not earlier**:
      the suite resolves deploy-tree-first (`$REPO_ROOT/.claude` before the source store), so a
      pre-redeploy run would have tested stale deployed copies. This is true-read mechanism (i).
      *(completed: 14 passed, 0 failed, post-redeploy)*
- [x] Discharge the drift-gate deferrals Phases 1 and 2 stated by name. *(completed: deploy-
      headless.sh's own verify-deploy pass is 43/43 clean; test-verify-deploy-context-budget.sh
      PASSes against the redeployed tree)*
- [x] Confirm `git check-ignore -q -- specs` behavior is unchanged **in this repository** (it
      tracks `specs/`, so it was never in the fresh posture) — a sanity check that the edit
      changed only the fresh-repo bootstrap path. *(completed: exits non-zero / not ignored,
      unchanged)*
- [x] **Deviation surfaced and resolved mid-phase**: the plan's Phase 1/2 file lists omitted
      `scripts/tests/test-init-specs.sh`, whose Case 9/10 asserted the OLD automatic repo-root
      whole-tree write Phase 1 intentionally retired. Post-redeploy, this surfaced as 3 genuine
      NEW failures (not a flake). Rewrote Case 9/10 to assert the new invariant (no repo-root
      `.gitignore` write occurs, in either posture) — this directly implements Phase 1's own
      stated Goal, which test coverage had not caught up to. `file_scope` widened via
      `update-task-status.sh preflight ... --file-scope-add`; `deploy-headless.sh` re-run as the
      new final step per the dispatch's Deploy Ordering constraint; recorded via
      `issue-record.sh` (class `plan-gap`).

**Timing**: 45 minutes

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- `agent-system/extensions/core/index-entries.json` - contingency: a second `line_count` reconciliation if `generate-context-line-counts.sh --check` reports residual drift after the redeploy

**Verification**:
- `bash .claude/scripts/verify-touched.sh` over this task's touched paths: the scoped
  touched-path check discharging this phase's own in-dispatch obligation under `/orchestrate`.
- The complete gate set (`bash .claude/scripts/verify-deploy.sh`) is **explicitly deferred to the
  orchestration close** (Move 4), never invoked independently as this phase's own criterion. Run
  standalone outside `/orchestrate`, this phase would run the complete set directly.
- `bash .claude/scripts/tests/test-runtime-file-tracking.sh`, exit status checked: all remaining
  cases PASS, relative to the baseline measured at HEAD in Phase 1.

## Testing & Validation

- [x] `specs_tree_ignore_block()` has no remaining caller anywhere in the source store.
      *(completed: verified via repo-wide grep)*
- [x] `init-specs.sh` makes no write to the repo-root `.gitignore` under any posture.
      *(completed: test-init-specs.sh Cases 9-11, 30/30 PASS)*
- [x] `test-runtime-file-tracking.sh` Case 3 and Case 6 both still PASS. *(completed: 14/14 PASS,
      post-redeploy)*
- [x] The standards document contains no task-number reference and no record-versioning language.
      *(completed: check-task-references.sh 0 occurrences; check-record-versioning.sh 21 ADVISORY
      = exact pre-existing baseline, 0 new, 0 BLOCKING)*
- [x] `index-entries.json`'s `line_count` for the edited doc matches the file. *(completed: 873 =
      873)*
- [x] `scripts/task-landing-verify.sh` is byte-unchanged by this task (`git diff --stat` over that
      path is empty) — the task's explicit implementation boundary. *(completed: verified empty)*

## Artifacts & Outputs

- Edited under `agent-system/extensions/core/`: `scripts/lib/runtime-file-patterns.sh`,
  `scripts/init-specs.sh`, `context/standards/orchestrator-runtime-files.md`,
  `scripts/tests/test-runtime-file-tracking.sh`, `index-entries.json`; plus the regenerated
  `.claude/**` deploy tree.
- Completion summary recording the ruling's five DONE WHEN statements with their task numbers
  (exempt under `specs/**`), including the dependent task's abandonment as a user follow-up.

## Rollback/Contingency

All five edits are source-store files with no schema or data migration. Revert by `git revert` of
the phase commits followed by a `deploy-headless.sh` re-run. A consumer repository that already
adopted the whole-tree posture is unaffected either way: the change touches only the fresh-repo
bootstrap path, and nothing already tracked or already ignored is altered.
