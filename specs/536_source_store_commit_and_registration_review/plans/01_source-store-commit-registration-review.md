# Implementation Plan: Task #536

- **Task**: 536 - Source-store-aware commit path and plan-time registration-description review
- **Status**: [IMPLEMENTING]
- **Effort**: 4.5 hours
- **Dependencies**: 524 (completed; its ruling is consulted, not re-litigated)
- **Research Inputs**: specs/536_source_store_commit_and_registration_review/reports/01_source_store_commit_and_registration.md
- **Artifacts**: plans/01_source-store-commit-registration-review.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

Two independent deliverables. Part 1 closes the two remaining gaps in source-store commit
routing: an undocumented prohibition on committing a `SOURCE_STORE`-classified path outside
`git-commit-phase.sh` (gap b), and the cross-repository foreign-hunk limitation that
`commit-source-store-path.sh` carries silently (gap a). Part 2 adds a plan-time obligation —
mirroring `plan-format.md`'s existing Coupled-generated-surface declaration obligation — that a
phase rewriting a registered context note's CONTENT must enumerate that note's registration
descriptions (extension README row, `index-entries.json` `summary`) as review targets rather
than assuming them stable. All edits land in the source store under
`agent-system/extensions/core/`; the plan closes with a redeploy so the new obligations become
live for the planner that reads them.

### Research Integration

The research report settles three things this plan treats as decided rather than re-derived:
`--repo-root` on `git-commit-scoped.sh` is NOT the fix (`commit-source-store-path.sh` already
holds that job and is the right extension point); Part 1 splits into two separately-decidable
sub-deliverables with different risk profiles; and Part 2 is a `plan-format.md` standard
addition, not a new script gate, because prose-summary accuracy is not mechanically decidable.
The report's Context Extension Recommendation — a concurrency subsection in
`source-store-deploy-boundary-narrative.md` analogous to `git-staging-scope.md`'s Concurrency
Qualifier — is folded into Phase 2 rather than left as a follow-up, per the report's own
reasoning.

### Premise Re-Validation (Carried-Figure Discipline)

Every trigger-shaped claim the dispatch extracted from the task description was checked against
live state at starting commit `75eab59722a6012a7ca8f43e7d309a9459486b68`:

| Description claim | Live state | Verdict |
|---|---|---|
| `git-commit-scoped.sh` resolves `PROJECT_ROOT` via `common_repo_root` "near line 233" | `common_repo_root "$SCRIPT_DIR" 2` at line 442; `cd "$PROJECT_ROOT"` at line 493 | MECHANISM UNCHANGED, line number stale (drifted 233 -> 442) |
| `git-commit-scoped.sh` stages whole files and cannot commit in a second repository | Confirmed; no `source-store-path-lib.sh` reference anywhere in the script | CONFIRMED |
| A `--repo-root` option is one of the two candidate deliverables | Superseded: `agent-system/extensions/core/scripts/commit-source-store-path.sh` exists (7898 bytes) and is called from `git-commit-phase.sh` | SUPERSEDED, exactly as the description's own RE-MEASURED AND RULED note states |
| `plan-format.md` / `planner-agent.md` contain no registration-description review obligation | `grep -ci registration` returns 0 in both source files | CONFIRMED |
| `index-entries.json` `summary` is hand-authored and unverified for accuracy | Confirmed: `check-extension-docs.sh` Rule T checks presence only; Rule R checks the derived `line_count` only | CONFIRMED |
| Originating observation `iss_1791841137268_YNCuUv` | Resolves only in the source repository (`/home/benjamin/Projects/BimodalLogic/`), as the migration provenance states | NOT RE-READ; provenance accepted, no claim in this plan rests on its text |

### Measured Baselines at the Starting Commit

Starting commit: `75eab59722a6012a7ca8f43e7d309a9459486b68`.

- `suite_selection_select` (from `.claude/scripts/lib/suite-selection-lib.sh`) was run ONCE per phase over that phase's whole declared `Files to modify` path set; each phase's `Tier Justification` names that call's real-suite output verbatim. Phases 1 and 2 return a MIXED output (the `__FULL_SWEEP__` sentinel from the narrative doc, which maps to no suite, alongside real suites from the other declared paths), so their claims name the real suites and deliberately do not reproduce the sentinel. Phase 3's output contains no sentinel.
- The union of every suite those three selector calls returned — 19 suites — was measured at the starting commit: **19 passed, 0 failed, 0 skipped**. GREEN, so every phase criterion naming one of these suites is phrased absolutely.
- `bash .claude/scripts/check-extension-docs.sh core` -> **FAIL, exactly 1 issue**, and that issue is precisely `Rule R: index-entries.json entry 'formats/plan-format.md' line_count mismatch: declared 1591, actual 1604`. NOT GREEN at the starting commit. Phase 3 edits that same file, so it moves the same drift; Phase 4's `generate-context-line-counts.sh --write` reconciles both the pre-existing drift and this plan's own, which is why Phase 4 alone may phrase this gate absolutely (0 issues for `core`) while Phases 1-3 phrase it baseline-relative.
- Deployed-vs-source drift for the `core` extension is **already STALE** at the starting commit (per this dispatch's `deploy-freshness-context`). Not green, so no pre-redeploy phase asserts a clean pass on it; every phase defers it by name to Phase 4's redeploy.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and `roadmap_flag` is not set; no roadmap
consultation was performed and no roadmap phases are added.

## Goals & Non-Goals

**Goals**:
- Document, in the source-store/deploy boundary narrative, that a `SOURCE_STORE`-classified path
  is committed through `git-commit-phase.sh` and never through a direct `git-commit-scoped.sh`
  call, with the single sanctioned V10-veto recovery exception made explicit.
- Give the V10-veto single-path recovery procedure in `general-implementation-agent.md` an
  explicit `SOURCE_STORE` branch, so the one sanctioned bypass no longer silently lacks a
  source-store route.
- Rule gap (a) — the cross-repository foreign-hunk case — on measured caller-population evidence,
  and record the outcome in `commit-source-store-path.sh`'s own header plus a new concurrency
  subsection in the narrative doc.
- Add a Registration-description review obligation to `plan-format.md` and wire a one-line
  cross-reference into `planner-agent.md`'s Stage 4.
- Leave `check-extension-docs.sh core` at 0 issues and the `core` extension freshly deployed.

**Non-Goals**:
- No `--repo-root` parameter on `git-commit-scoped.sh` (confirmed not the fix).
- No new script gate for registration-description accuracy — prose accuracy is not mechanically
  decidable, which is the whole reason Part 2 is a plan-time obligation.
- No cross-repository lease/claim infrastructure unless Phase 2's caller-population measurement
  demonstrates a population needing it; absent that, documentation-only, matching task 524's own
  evidence standard.
- No rewrite of `general-implementation-agent.md` beyond one additive conditional branch.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Building cross-repo lease plumbing for gap (a) with no demonstrated caller | M | M | Phase 2 requires the caller-population grep as its FIRST task and defaults to documentation-only absent a population; if a population IS found, Phase 2 stops and returns `user_decision`/escalation rather than inventing lease-state siting inline |
| Part 2 lands as advisory prose nobody reads at plan time, reproducing the originating failure | H | M | Phrase the obligation as a structural MUST on the phase's `Files to modify` block (an enumerable item a reviewer can see is present), mirroring the Coupled-generated-surface obligation's own phrasing, and add a matching MUST NOT bullet to `planner-agent.md` |
| `general-implementation-agent.md` is large and frequently touched; a broad edit collides with concurrent work | M | L | Single additive branch at the canonical site (~lines 485-500) only; the second site (~line 1097) already delegates to it by reference, so verify that delegation rather than editing twice |
| Pre-existing uncommitted foreign edit in `agent-system/extensions/sapience/settings-fragment.json` (named in this dispatch's Dirty Tree Warning) rides into a commit | M | L | No phase stages that path; every commit uses explicit per-file pathspecs only, never a directory or glob |
| `check-extension-docs.sh core` is already red, so a new failure is mistaken for the pre-existing one | M | M | The baseline is recorded above as exactly 1 issue with its exact text; Phases 1-3 assert "no issue beyond that one line", Phase 4 asserts 0 |
| The deployed `.claude/**` copies of the edited files remain stale through Phases 1-3, so any step reading the deployed mirror reads pre-edit content | M | H | Every verification step in Phases 1-3 reads the SOURCE path under `agent-system/extensions/core/` directly (the true-read mechanism); the deployed-vs-source drift gate is deferred by name to Phase 4 |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 3 | -- |
| 2 | 2 | 1 |
| 3 | 4 | 1, 2, 3 |

Phases within the same wave can execute in parallel. Phases 1 and 3 are wave-1 parallel because
their file sets are disjoint (Phase 1: narrative doc + implementation-agent; Phase 3:
plan-format + planner-agent). Phase 2 follows Phase 1 solely because both edit
`source-store-deploy-boundary-narrative.md`.

---

### Phase 1: Source-Store Commit Routing Prohibition and the V10 Recovery Branch [COMPLETED]

**Goal**: Close Part 1 gap (b) — make the commit route for a `SOURCE_STORE`-classified path
explicit and documented, and give the one sanctioned bypass of `git-commit-phase.sh` a
source-store branch.

**Tasks**:
- [x] Add a new subsection to `agent-system/extensions/core/context/standards/source-store-deploy-boundary-narrative.md` (place it after the existing `## Enforcement` section, before `## The Deploy Adds and Changes...`) stating: a path classified `SOURCE_STORE` by `scripts/lib/source-store-path-lib.sh` is committed by `git-commit-phase.sh`, which routes it to `commit-source-store-path.sh`; a direct `git-commit-scoped.sh` call cannot commit it, because that script resolves `PROJECT_ROOT` from its own `BASH_SOURCE` location (`common_repo_root "$SCRIPT_DIR" 2`, line 442) and `cd`s there unconditionally (line 493) before staging, and has no `source-store-path-lib.sh` awareness at all. Cite the resolution mechanism, not only the line numbers, so the text survives the next line drift. *(completed)*
- [x] In that same subsection, name the ONE sanctioned exception explicitly: the V10-containment-veto single-path recovery documented in `agents/general-implementation-agent.md`, and state that for a `SOURCE_STORE`-classified vetoed path the recovery runs `commit-source-store-path.sh` directly instead of `git-commit-scoped.sh`. *(completed)*
- [x] In that same subsection, state the hand-run prohibition the originating incident violated: an agent MUST NOT improvise git plumbing (`git hash-object` + `git update-index --cacheinfo`, or a bare `git commit`) to stage a source-store path. Name the sanctioned route instead. *(completed)*
- [x] Edit `agent-system/extensions/core/agents/general-implementation-agent.md` at the canonical V10 recovery site (the "Mechanical follow-up-commit trigger (replaces 'read the WARNING output')" block, ~lines 485-500): add one additive conditional branch to step 2 of the two-step remedy — when the newly-appeared `proposed_file_scope` entry is itself `SOURCE_STORE`-classified, the scoped follow-up commit runs `bash .claude/scripts/commit-source-store-path.sh <target_root> <relative_path> <message> <session_id>` (and must treat its non-zero exit as non-fatal, per that script's own FAIL-OPEN CONTRACT) rather than `git-commit-scoped.sh`. Keep the existing non-source-store path byte-identical. *(completed)*
- [x] Verify the SECOND V10 site (~line 1097, "the SAME two-step trigger documented at the per-objective green-substep site above... applies here too") still correctly delegates to the edited canonical site; if its delegation sentence would now be ambiguous about which branch applies, add a single clause naming the branch — do NOT duplicate the branch text there. *(deviation: altered — second site restates the remedy rather than purely delegating by reference, exactly the outcome the phase's own Scope Hypothesis flagged as possible; added a single naming clause there, did not duplicate the branch text)*
- [x] Commit with `bash .claude/scripts/git-commit-phase.sh` (source-store routing is exactly what this phase documents; use it, do not hand-stage). *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select`, run once over this phase's whole declared path
set, returns a mixed output whose real suites are `test-context-reachability.sh`,
`test-deploy-orphans.sh`, `test-engine-written-state-paths-lib.sh`,
`test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`,
`test-install-uninstall-extension.sh`, `test-lint-agent-contracts-heartbeat.sh`,
`test-lint-agent-contracts.sh`, `test-manifest-scripts-sync.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-cycle-postflight.sh`, and
`test-roadmap-command-registration.sh` — the narrative doc contributes the `__FULL_SWEEP__`
sentinel (no suite maps to it, so none is claimed for it), and those twelve suites cover every
other declared path, with no script behavior changing in this phase.

**Scope Hypothesis**: This phase asserts that ONE additive conditional branch at the canonical
V10 site suffices, because the second site (~line 1097) delegates to it by reference rather than
restating the remedy. Confirm by reading both sites at implementation time before editing; if the
second site turns out to restate the remedy rather than delegate, edit both and say so in the
phase's commit message.

**Files to modify**:
- `agent-system/extensions/core/context/standards/source-store-deploy-boundary-narrative.md` - new commit-routing subsection after `## Enforcement`
- `agent-system/extensions/core/agents/general-implementation-agent.md` - one additive `SOURCE_STORE` branch at the canonical V10 recovery site; delegation clause at the second site only if needed
- `agent-system/extensions/core/index-entries.json` - declared because this phase moves the narrative doc's `line_count` (currently 238); Rule R is advisory, not commit-blocking (no `pre-commit` hook is installed), so regeneration is deferred to Phase 4 while the declaration is owed here

**Verification**:
- `bash .claude/scripts/verify-touched.sh` (the sanctioned entry point — never a hand-assembled `run-all.sh --only` list) exits 0 for this phase's touched paths, with all twelve suites named in the Tier Justification passing and 0 failures. Absolute criterion: every one of them was measured green at starting commit `75eab597`.
- `bash .claude/scripts/check-extension-docs.sh core` reports NO issue other than the single recorded baseline line `Rule R: index-entries.json entry 'formats/plan-format.md' line_count mismatch: declared 1591, actual 1604`, plus at most a new `Rule R` line for the narrative doc's own moved `line_count` (both reconciled in Phase 4). Baseline-relative because this gate was measured FAIL with exactly 1 issue at starting commit `75eab597`.
- Read the edited SOURCE files directly under `agent-system/extensions/core/` to confirm the new text is present — never the deployed `.claude/**` mirror, which stays stale until Phase 4.
- The deployed-vs-source drift gate is NOT asserted clean here; it is deferred by name to Phase 4's redeploy.
- `git show --stat HEAD` confirms the commit staged only this phase's declared files and did not stage `agent-system/extensions/sapience/settings-fragment.json`.

---

### Phase 2: Rule the Cross-Repository Foreign-Hunk Case and Record It [COMPLETED]

**Goal**: Close Part 1 gap (a) — decide, on measured evidence, whether
`commit-source-store-path.sh`'s whole-file staging in a second repository needs cross-repo lease
infrastructure, and record the decision where a reader will find it.

**Tasks**:
- [x] FIRST, measure the caller population, mirroring the evidence standard task 524 used for the single-repo case: search the source-store extension tree and `specs/state.json` for any orchestrator batch or cycle that dispatches two concurrent tasks whose `file_scope` entries resolve to the SAME file in the SAME second repository. Record the command(s) run and the count found, verbatim, in the phase's own notes. *(completed: measured population 0 across every repo on this machine declaring core.source_dir into this source store; see phase-2-progress.json objective 1 note for commands and detail)*
- [x] BRANCH A — population is empty (the hypothesis below): document the limitation rather than build for it. Add a limitation paragraph to `agent-system/extensions/core/scripts/commit-source-store-path.sh`'s own header, placed with the existing REFUSALS/FAIL-OPEN CONTRACT blocks: `git -C "$target_root" add -- "$relative_path"` stages the WHOLE file at that path, so a foreign uncommitted hunk already sitting in that same file in the SECOND repository rides into this commit; Refusal 7's `index.lock` check is a one-shot existence test at call time, not an acquired lease, and is therefore TOCTOU-racy; and task 524's two sanctioned single-repo remedies (the first-claim contended-path lease, per-dispatch working-tree isolation) do NOT reach here, because the lease state lives in the CALLING repository's `specs/.contention-manifest/` and this script takes no `--task` argument at all. State that this is a recorded, accepted limitation on measured zero-caller evidence, not an oversight. *(completed)*
- [x] BRANCH A, continued: add the concurrency subsection the research report's Context Extension Recommendation calls for to `agent-system/extensions/core/context/standards/source-store-deploy-boundary-narrative.md`, modeled on `context/standards/git-staging-scope.md`'s `### Concurrency Qualifier: Targeted Staging Is Necessary But Not Sufficient` (line 286). State the cross-repository analog of that section's point: correct, explicit single-pathspec staging in a second repository remains fully sufficient against over-broad staging and is NOT loosened here, but it does not subdivide a file by author, so it does not address a foreign co-located hunk. Cross-reference `git-staging-scope.md`'s section as the single-repo statement of the same finding at a different repository scope. *(completed)*
- [ ] BRANCH B — population is NON-empty: do NOT invent lease-state siting inline. Stop, write the measured population into the phase notes, and return `user_decision` on `.return-meta.json` naming the one decision needed (where cross-repo lease state lives: the calling repository's `specs/`, or the committed repository's own tree), since that choice carries a cost and a risk the artifacts cannot infer. Leave the header and narrative edits for a re-scoped round. *(deviation: skipped — Branch A was taken; measured population was empty, so Branch B's escalation path does not apply)*
- [x] Commit via `bash .claude/scripts/git-commit-phase.sh`. *(completed)*

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `interface` rather than `local` because `commit-source-store-path.sh` is
called by `git-commit-phase.sh` and Branch B could convert this phase into a change to that
cross-script calling contract, a surface no cheaper tier covers.
`suite_selection_select`, run once over this phase's whole declared path set, returns a mixed
output whose real suites are `test-commit-source-store-path.sh`,
`test-context-reachability.sh`, `test-deploy-orphans.sh`,
`test-engine-written-state-paths-lib.sh`, `test-generate-context-line-counts.sh`,
`test-git-commit-phase.sh`, `test-index-entries-schema.sh`,
`test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh`, and
`test-roadmap-command-registration.sh`; the narrative doc contributes the `__FULL_SWEEP__`
sentinel, so no suite is claimed for it.

**Scope Hypothesis**: This phase asserts the caller population is EMPTY and therefore that
Branch A (documentation-only, no new code) applies, by analogy to task 524's single-repo finding
of zero call sites. The hypothesis is confirmed or refuted by the phase's own FIRST task, before
any edit; both branches are in the task list above, so neither outcome contradicts this phase's
declared scope. Note that Branch A is header-comment-only on the script — it adds no option, no
argument, and no behavior — so `commit-source-store-path.sh` appears in `Files to modify` under
both branches but changes behavior under neither without the Branch B escalation.

**Files to modify**:
- `agent-system/extensions/core/scripts/commit-source-store-path.sh` - header limitation paragraph (Branch A); untouched if Branch B fires
- `agent-system/extensions/core/context/standards/source-store-deploy-boundary-narrative.md` - new concurrency subsection (Branch A); untouched if Branch B fires
- `agent-system/extensions/core/index-entries.json` - declared because Branch A moves the narrative doc's `line_count` again; advisory check, regeneration in Phase 4

**Verification**:
- `bash .claude/scripts/verify-touched.sh` exits 0 for this phase's touched paths, with all ten suites named in the Tier Justification passing and 0 failures. Absolute criterion: every one was measured green at starting commit `75eab597`.
- `bash -n agent-system/extensions/core/scripts/commit-source-store-path.sh` exits 0, and the repository's shellcheck gate reports no NEW finding for that file.
- `bash .claude/scripts/check-extension-docs.sh core` reports no issue beyond the recorded baseline line and the `line_count` drift of the context doc(s) this plan edits.
- The caller-population measurement command and its result are recorded in the phase notes, with the branch taken named explicitly — a Branch A outcome must cite the measured zero, never assert it.
- The deployed-vs-source drift gate is deferred by name to Phase 4.

---

### Phase 3: Registration-Description Review Obligation [COMPLETED]

**Goal**: Close Part 2 — add the plan-time obligation to `plan-format.md` and wire it into
`planner-agent.md`'s Stage 4.

**Tasks**:
- [x] Add a new `**Registration-description review obligation.**` subsection to `agent-system/extensions/core/context/formats/plan-format.md`, placed immediately after the existing `**Coupled-generated-surface declaration obligation.**` block (currently beginning at line 314) and before the `**Consumers of this heading contract**` paragraph. Phrase it as a structural MUST on the phase's own `Files to modify` block, matching the neighbouring obligation's phrasing: a phase whose steps rewrite the CONTENT (not merely the metadata) of a registered context note MUST enumerate that note's registration DESCRIPTIONS as review targets in the SAME phase — its extension's `README.md` row where one exists, and its `index-entries.json` `summary` field.
- [x] In that subsection, state the two facts that make the rule non-obvious, in the same shape the neighbouring obligation uses for its own two: (a) "no registration change required" is a CONCLUSION the phase must reach after reading both descriptions against the new content, never a default assumption — the originating failure was exactly a plan that asserted it up front; (b) this obligation is the HAND-AUTHORED counterpart of the mechanically-derived `line_count` case the neighbouring obligation covers — `check-extension-docs.sh` Rule T verifies only that `summary` is PRESENT and Rule R only that the derived `line_count` matches, so no script can or will catch a `summary` whose prose the rewrite overturned. Say explicitly that no new script gate is added, and why: prose accuracy is not mechanically decidable.
- [x] Give the subsection one self-demonstrating illustration drawn from this repository, mirroring how the neighbouring obligation does: `index-entries.json`'s entry for `standards/source-store-deploy-boundary-narrative.md` carries a `summary` that ENUMERATES that file's sections, so adding a section to it makes that summary incomplete even though every mechanical check still passes.
- [x] Add a one-line cross-reference item to `agent-system/extensions/core/agents/planner-agent.md`'s Stage 4 numbered list (as item 16, after the existing item 15 at line 379, keeping items 1-15 byte-identical), pointing at the new `plan-format.md` subsection by name, in the same shape items 9-15 use.
- [x] Add one matching `MUST NOT` bullet to `planner-agent.md`'s Critical Requirements MUST NOT list: do not write a phase that rewrites a registered context note's content without enumerating that note's registration descriptions as review targets in the same phase's `Files to modify` block, and do not record "no registration change required" without having read both descriptions against the new content.
- [x] Commit via `bash .claude/scripts/git-commit-phase.sh`. *(completed)*

**Timing**: 1.25 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select`, run once over this phase's whole declared path
set, returns no sentinel and these fourteen real suites — `test-context-reachability.sh`,
`test-deploy-orphans.sh`, `test-engine-written-state-paths-lib.sh`,
`test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`,
`test-install-uninstall-extension.sh`, `test-lean-challenge-snapshot.sh`,
`test-manifest-scripts-sync.sh`, `test-orchestrate-build-dispatch.sh`,
`test-phase-heading-patterns.sh`, `test-plan-file-scope-harvest.sh`,
`test-resume-scan-nonconformance.sh`, `test-roadmap-command-registration.sh`, and
`test-validate-artifact.sh` — which fully cover both edited files' parsed contracts; both edits
are additive markdown and no script, schema, or deployed-interface surface changes.

**Scope Hypothesis**: This phase asserts the new `plan-format.md` subsection needs no
corresponding row in that file's own "Enforcement level" listing, because the obligation is
deliberately judgment-only with no mechanical consumer. Confirm at implementation time by
reading `plan-format.md`'s enforcement-level section and `scripts/validate-artifact.sh`'s
authoring-shape scan; if either turns out to require an entry for every obligation regardless of
enforceability, add the entry and note the correction in the commit message.

**Files to modify**:
- `agent-system/extensions/core/context/formats/plan-format.md` - new Registration-description review obligation subsection after the Coupled-generated-surface obligation
- `agent-system/extensions/core/agents/planner-agent.md` - Stage 4 item 16 cross-reference; one MUST NOT bullet
- `agent-system/extensions/core/index-entries.json` - declared because this phase moves `formats/plan-format.md`'s `line_count` (declared 1591, actual 1604 already before any edit); advisory check, regeneration in Phase 4

**Verification**:
- `bash .claude/scripts/verify-touched.sh` exits 0 for this phase's touched paths, with all fourteen suites named in the Tier Justification passing and 0 failures. Absolute criterion: every one was measured green at starting commit `75eab597`.
- `bash .claude/scripts/check-extension-docs.sh core` reports no issue beyond the recorded baseline `Rule R` line for `formats/plan-format.md` (whose declared/actual numbers will both have moved) and the context docs this plan edits.
- Read the new subsection from the SOURCE path `agent-system/extensions/core/context/formats/plan-format.md` and confirm it is phrased as a MUST on the `Files to modify` block, not as advisory prose — the research report names advisory phrasing as the specific way this deliverable fails.
- `grep -c registration agent-system/extensions/core/agents/planner-agent.md` returns a non-zero count (it was 0 at the starting commit).
- The deployed-vs-source drift gate is deferred by name to Phase 4.

---

### Phase 4: Self-Apply the New Obligation, Reconcile Derived Surfaces, Redeploy [COMPLETED]

**Goal**: Discharge the obligation Phase 3 just created against this plan's OWN edits, reconcile
every derived surface, redeploy the `core` extension so the new obligations are live, and close
the task.

**Tasks**:
- [x] Apply Phase 3's new Registration-description review obligation to this plan's own rewritten context notes — `standards/source-store-deploy-boundary-narrative.md` and `formats/plan-format.md`. For each: read its `index-entries.json` `summary` against the file's new content and correct it where the content no longer matches. The narrative doc's current `summary` enumerates its sections ("...resolution procedure, unreachable-source-store fallback, worked example, Exceptions, Enforcement narrative, ...") and will be incomplete after Phases 1-2 add two sections; `formats/plan-format.md`'s summary ("Implementation plan file format specification") is generic enough that no change may be needed — record that as a reached conclusion, not an assumption.
- [x] For each of the same two notes, check whether `agent-system/extensions/core/README.md` carries a descriptive row for it. At the starting commit a grep for `plan-format`/`boundary-narrative`/`staging-scope` found only a tree-listing line for an unrelated file and no descriptive row for any of the three; re-check at implementation time and record the outcome explicitly. If no row exists, state that conclusion; if one has appeared, review and correct it.
- [x] Run `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write` (the UNNARROWED form — a `--only PATH` run still rewrites the whole file and would leave the other drifts in place; the pre-existing `formats/plan-format.md` drift is one of them).
- [x] Redeploy so the edited source-store files become live in `.claude/**`: `timeout 540 bash .claude/scripts/deploy-headless.sh`, invoked with the Bash tool's `timeout` parameter raised to 600000 (NOT its 120000 default), per `context/patterns/external-process-wait.md` Rule 1.
- [x] Confirm `bash .claude/scripts/check-extension-docs.sh core` now reports 0 issues, and that the deployed `.claude/context/formats/plan-format.md` and `.claude/context/standards/source-store-deploy-boundary-narrative.md` carry the new sections.
- [x] Write the task summary to `specs/536_source_store_commit_and_registration_review/summaries/01_source-store-commit-registration-review-summary.md`, recording the Phase 2 branch taken and its measured caller population.
- [x] Commit via `bash .claude/scripts/git-commit-phase.sh`. *(completed)*

**Timing**: 1 hour

**Depends on**: 1, 2, 3

**Verification Tier**: full

**Scope Hypothesis**: This phase asserts that `agent-system/extensions/core/README.md` carries
NO descriptive row for either of the two rewritten notes — at the starting commit a grep for
`plan-format`/`boundary-narrative`/`staging-scope` in that file returned only one tree-listing
line for the unrelated `plan-format-enforcement.md`. Confirm by re-running that grep at
implementation time before concluding no README edit is owed; the README is therefore listed in
`Files to modify` conditionally, and a confirmed-absent row makes it a no-op rather than a
dropped target.

**Files to modify**:
- `agent-system/extensions/core/index-entries.json` - corrected `summary` for the narrative doc (and `formats/plan-format.md` if the review concludes it needs one), plus every `line_count` the regeneration reconciles
- `agent-system/extensions/core/README.md` - only if the row-existence check finds a descriptive row needing correction; no edit otherwise
- `specs/536_source_store_commit_and_registration_review/summaries/01_source-store-commit-registration-review-summary.md` - task summary
- `__WHOLE_TREE__` - this phase invokes `deploy-headless.sh`, which regenerates the entire deployed tree

**Verification**:
- `bash .claude/scripts/check-extension-docs.sh core` reports **0 issues** — an absolute criterion here, and only here, because this phase's `generate-context-line-counts.sh --write` run reconciles both the single recorded baseline drift (`formats/plan-format.md`, declared 1591 vs actual 1604 at starting commit `75eab597`) and every drift this plan's own edits introduced.
- The deployed-vs-source drift gate deferred by name from Phases 1-3 is discharged HERE: after the redeploy, `bash .claude/scripts/verify-deploy.sh` reports no `core` staleness. Note that `core` was ALREADY stale at the starting commit, so the pass asserted is "no staleness after this redeploy", measured post-redeploy.
- The scoped touched-path check over this plan's full declared path set passes, and the complete gate battery is explicitly DEFERRED to the orchestration close (Move 4) rather than invoked as this phase's own independent criterion — this phase runs under `/orchestrate`.
- The registration-description review is recorded as a reached conclusion for each of the two notes and for the README-row question, naming what was read and what was changed or deliberately left alone.
- `git show --stat HEAD` confirms no commit in this plan staged `agent-system/extensions/sapience/settings-fragment.json`.

---

## Testing & Validation

- [x] The 19 suites the three per-phase `suite_selection_select` calls returned, all measured green at starting commit `75eab597`, remain green: `test-commit-source-store-path.sh`, `test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-engine-written-state-paths-lib.sh`, `test-generate-context-line-counts.sh`, `test-git-commit-phase.sh`, `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`, `test-lean-challenge-snapshot.sh`, `test-lint-agent-contracts-heartbeat.sh`, `test-lint-agent-contracts.sh`, `test-manifest-scripts-sync.sh`, `test-orchestrate-build-dispatch.sh`, `test-orchestrate-cycle-postflight.sh`, `test-phase-heading-patterns.sh`, `test-plan-file-scope-harvest.sh`, `test-resume-scan-nonconformance.sh`, `test-roadmap-command-registration.sh`, `test-validate-artifact.sh`.
- [x] `bash .claude/scripts/check-extension-docs.sh core` -> 0 issues after Phase 4.
- [x] `bash -n` clean on `commit-source-store-path.sh`; no new shellcheck finding for it.
- [x] `agent-system/extensions/core/README.md` and `index-entries.json` registration descriptions reviewed against the new content of both rewritten notes, with the outcome stated.
- [x] `core` extension freshly deployed; `verify-deploy.sh` reports no `core` staleness.
- [x] No deliverable file outside `specs/**` references a task number (`check-task-references.sh`) or carries record-versioning language.

## Artifacts & Outputs

- `agent-system/extensions/core/context/standards/source-store-deploy-boundary-narrative.md` - commit-routing subsection + cross-repository concurrency subsection
- `agent-system/extensions/core/agents/general-implementation-agent.md` - `SOURCE_STORE` branch in the V10-veto recovery procedure
- `agent-system/extensions/core/scripts/commit-source-store-path.sh` - header limitation paragraph (Branch A)
- `agent-system/extensions/core/context/formats/plan-format.md` - Registration-description review obligation
- `agent-system/extensions/core/agents/planner-agent.md` - Stage 4 item 16 + MUST NOT bullet
- `agent-system/extensions/core/index-entries.json` - corrected summary/line counts
- `specs/536_source_store_commit_and_registration_review/summaries/01_source-store-commit-registration-review-summary.md`

## Rollback/Contingency

Every edit is additive markdown or a comment block, and each phase commits separately, so
reverting is a per-phase `git revert <sha>` in `~/.config/nvim` followed by
`bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write` and a
redeploy. Before any rollback that would discard uncommitted work, take a durable checkpoint
first with `bash .claude/scripts/git-snapshot.sh 536 --no-revert`; the default reverting form is
reserved for a genuine rollback, not a precaution. If Phase 2's Branch B fires, nothing is
reverted — the phase simply produces no edit and returns a `user_decision`, leaving Phases 1, 3,
and 4 independently complete.
