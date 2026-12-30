---
next_project_number: 943
---

# TODO

## Task Order

*Updated 2026-12-30. Generated from state.json dependency graph.*

**Goal**: Make specs/ROADMAP.md generated (306, 307, 308, 313) so planning stops drifting, then push consent and admission posture.

**Dependency Waves**:
| Wave | Tasks | Blocked by | Topics |
|------|-------|------------|--------|
| 1 | 718,887,941 | -- | neovim, git, cloud-offload |
| 2 | 883,942 | 887,941 | git, cloud-offload |
| 3 | 808 | 883 | cloud-offload |

**Grouped by Topic** (indented = depends on parent):

### Neovim

718 [NOT STARTED] — Move local email from the Himalaya CLI to notmuch.nvim:...

### Git

941 [IMPLEMENTING] — Give /slice a batched, operator-selected force-with-lease...
  └─ 942 [NOT STARTED] — Give a pushed or open slice a supported route back to a...

### Cloud Offload

887 [RESEARCHING] — Rebuild the stale warm image that blocks every offload build,...
  └─ 883 [NOT STARTED] — Offload run mechanics: replay gate follows the batch list,...
    └─ 808 [PARTIAL] — Account for the rented machine solving one control nearly...

## Tasks

### 942. Slice nondeletion locked repair
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #941 (implementing)
- **Task Type**: general
- **Topic**: git
- **Dependencies**: Task 941

**Description**: Give a pushed or open slice a supported route back to a correct declaration when its gap is NOT deletion-shaped, so a partial-content slice can be repaired without a human closing its pull request. The deletion-shaped half of this problem was solved: ss_check_locked_slice_paths in agent-system/extensions/git/scripts/slice-series.sh admits a redeclaration of a pushed or open slice's paths and old_path_claims when nothing is dropped and every added entry is deletion-shaped, and records it as a supersession. The non-deletion half was left unsolved and is now measured live, twice in one /slice run against the sf1-engine repository's integration-work-by-folder series.

FIRST OCCURRENCE: the work ref modified a top-level .gitignore that no slice's paths claimed. The owning slice by every other integration-area path, the-record, was already open as a request, so the file could not be added to it (exit 29 locked_slice_paths, because the addition is a live modification rather than a deletion), and the only admitting declaration was not_landing, which defers the change rather than landing it.

SECOND OCCURRENCE, the costly one: that same not_landing deferral was applied to roughly sixty unassigned paths at once, and it split a coupled source change. The slice sessions-and-launcher declares its opencode-plugin sources by literal filename, so a rebuild landed the work ref's new sf1-v2/opencode-plugin/src/modelpolicy.ts and sf1-v2/bin/sf1.ts while sf1-v2/opencode-plugin/src/config.ts, src/curator.ts and src/outputlimit.ts stayed deferred. The landed half asks for the model anthropic/claude-sonnet-5.6; the deferred half is what makes that model available. Verified by direct measurement: sf1-v2/opencode-plugin/src/routing.ts is byte-identical on the target and the work ref, test/modelpin1104.test.ts passes on the work ref and on the slice's own pre-rebuild commit, and fails on the rebuilt slice commit, so the failure is caused by the partition and by nothing else. The request went red and cannot be made green, because every repair is a non-deletion change to a locked slice's paths and is refused, build only ever re-derives the same partial content from those same declared paths, and abandon refuses while any request in the series is open.

The freeze is sound as a property and must stay: a reviewer must not have the ground move under them silently. But a slice whose declaration is incomplete is already serving its reviewer wrong content, and the live evidence is that the lock as written converts a declaration gap into a closed request and a re-cut series. Consider admitting a non-deletion repair under the same supersession discipline the deletion case already uses, bounded so that it can only ADD paths already present in the target-to-work-ref difference and never drop or retarget anything, and so that every such repair is disclosed on the document and, where a forge comment is permitted, on the request itself, so the reviewer learns the ground moved rather than not learning it. An alternative worth weighing in the same breath is a narrower rule that makes the partition itself refuse to split a coupled set, by treating a directory whose files a slice declares individually as claiming that directory's other changed files too, or by refusing a not_landing entry that would separate a path from a sibling the same slice already claims; that would have prevented both occurrences at declaration time rather than repairing them afterwards.

Settle which of the two routes to take before implementing, cover whichever is chosen with cases in agent-system/extensions/git/scripts/tests/test-slice-series.sh, and state the outcome in agent-system/extensions/git/context/contracts/slice-landing-modes.md and in the command's own STEP 5 and STEP 6 text in agent-system/extensions/git/commands/slice.md.

---

### 941. Slice batched force repush selection
- **Status**: [IMPLEMENTING]
- **Task Type**: general
- **Topic**: git
- **Dependencies**: None
- **Research**: [941_slice_batched_force_repush_selection/reports/01_slice-batched-force-repush.md]
- **Plan**: [941_slice_batched_force_repush_selection/plans/01_slice-batched-force-repush.md]

**Description**: Give /slice a batched, operator-selected force-with-lease re-push path, so a series whose slices were rebuilt after being pushed can be re-pushed from inside the command on one approval instead of N hand-typed lines. This deliberately revisits a prior ruling, and the implementer must know that before starting: the work that made a typed /slice --pr and /slice --stack perform their own pushes explicitly carved force OUT, stating that the force-with-lease push of a rebuilt, already-pushed slice keeps its own typed line, and its completion criterion required that a force push be refused under the new grant. That carve-out was reasonable when written and is now measurably expensive. Measured live on an eleven-slice series against origin/main: the work ref advanced under the open slices, eight rebuilt in a single /slice invocation, and because agent-system/extensions/git/commands/slice.md STEP 6 item 4 returns every rebuilt-and-already-pushed slice to the operator as its own manual line, the operator had to have a throwaway shell script written and run to perform the eight pushes, with no selection surface and no approval surface anywhere in the command. The cost scales with how far the work ref has moved, which is exactly when a series is least safe to leave half-pushed.

The capability is missing rather than prohibited, and the existing library already admits its shape. pg_categorical_excluded in agent-system/extensions/core/scripts/lib/push-grant-lib.sh refuses a bare --force/-f on any ref, refuses any force form under the push_slice_series class on the stated ground that one series-scoped grant covers N pushes from a single typed prompt so admitting force there multiplies blast radius, and refuses even --force-with-lease on the default branch; it does not refuse --force-with-lease generally, and pg_grant_write already accepts a granted FORCE value of lease. So the remedy is a new action class, provisionally push_slice_force, carrying FORCE=lease, never covering a bare force and never covering the default branch, minted one grant per unmerged rebuilt slice and bound to both that slice's own slice/<series_id>/<id> ref pattern and its freshly built commit. push_slice_series must keep refusing force exactly as it does today; this class is added beside it, not loosened into it.

Settle the mint token as part of this work: hooks/please-grant.sh mints only from a literally typed word and a bare /slice mints nothing, so the class needs its own typed token rather than riding on --pr. The selection mechanism is already proven by push_slice_series, which mints N grants from one typed prompt and spends them selectively, so STEP 6 item 4 gains an AskUserQuestion with multiSelect true, chunked to the documented four-option ceiling, listing each rebuilt slice with its old and new short shas, and then performs only the selected pushes itself through scripts/git-push-granted.sh, reporting each result inline and never appending a bare force on any refusal, exactly as STEP 6 item 7 already does for the non-force series pushes. An unselected slice keeps its manual line, so the operator never loses the per-slice escape hatch.

The lease is the safety property that makes a batch admissible at all: a slice whose remote moved since the last fetch refuses rather than overwrites, so a stale selection fails closed per slice instead of silently discarding a reviewer's commit. Update rules/pr-prohibition.md section 3 with the new scoped exception beside the push_slice_series and push_slice_stack ones and correct the sentence there that currently reads the force case as never grant-authorizable, document the class in agent-system/extensions/git/context/contracts/slice-landing-modes.md, carry the same correction into the push-consent contract under agent-system/extensions/core/context/standards/push-consent-relay.md, verify hooks/guard-git-push.sh admits the class only on a live, matching, fresh grant and still refuses a bare force form and any ref outside the series pattern, and cover the mint, the per-slice commit binding, the lease-refusal path and every retained categorical exclusion with cases under agent-system/extensions/git/scripts/tests/.

---

### 940. Fix slice series merged slice validation bind
- **Status**: [COMPLETED]
- **Task Type**: general
- **Topic**: git
- **Dependencies**: None
- **Research**: [940_fix_slice_series_merged_slice_validation_bind/reports/01_merged-slice-validation-bind.md]
- **Plan**: [940_fix_slice_series_merged_slice_validation_bind/plans/01_merged-slice-glob-empty-exemption.md]
- **Summary**: [940_fix_slice_series_merged_slice_validation_bind/summaries/01_merged-slice-glob-empty-exemption-summary.md]

**Description**: Fix the three-way validation bind in agent-system/extensions/git/scripts/slice-series.sh that makes a paths-mode slice series unvalidatable once any of its slices merges, observed on a live series whose merged slice is depended on by a still-open one. ss_check_assignment_and_globs refuses 25 glob_empty because the merged slice's declared globs now match zero paths of the target->work_ref difference (its content already landed, so nothing differs there); dropping that merged slice from the candidate, which is the documented remedy, then refuses 26 depends_on_unknown because ss_check_depends_on resolves depends_on targets only against the candidate's own slices[]; and editing the open slice's depends_on to drop the now-dangling reference refuses 29 locked_slice_paths, since Decision D9 makes depends_on immutable for a pushed/open slice and its one narrow escape covers only deletion-shaped paths additions. Neither check nor build can pass in any of the three configurations, so no rebuild, re-push or re-open is reachable for the series' remaining open slices. Exempt a slice whose own state is merged from the zero-hit glob_empty refusal, or let ss_check_depends_on treat a depends_on target that is absent from the candidate but recorded merged in the durable document as satisfied; cover whichever is chosen with a case in agent-system/extensions/git/scripts/tests/test-slice-series.sh.

---

### 939. Add /slice --config: prompt once for each mode's source and target and save them as the declaration
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: Task 938
- **Plan**: [939_add_slice_config_to_prompt_once_and_save_each_modes_source_and_target/plans/01_slice-config-landing-lines.md]
- **Summary**: [939_add_slice_config_to_prompt_once_and_save_each_modes_source_and_target/summaries/01_slice-config-landing-lines-summary.md]

**Description**: Give /slice a guided way to set where each mode draws from and lands, so no operator hand-edits `.claude-extensions.json` or re-answers a target question. Today prompt 1 asks for a target on every fresh cut, and the landing_lines declaration is hand-written against a schema.

OBJECTIVE
- `/slice --config` asks in one pass: the line `--stack` lands on; whether `--pr` draws from the work ref or from the `--stack` line; the line `--pr` submits to. It prints the `--stack` source and never asks for it: the declared integration_branch, the only branch /slice admits.
- Answers are written by a script to the repository's own declaration at the project root, the store the promote path reads, leaving every other key and the file's formatting untouched. No new store.
- First run: a `/slice --stack` or `--pr` with nothing declared for that mode asks the same questions before prompt 1, saves, and continues. From then on prompt 1 is printed, not asked. A free-text description naming another target overrides for that invocation only and saves nothing.
- Candidates are the remote's branches, each marked with what the forge reports: the operator's permission on the repository and the branch's protection. A `--stack` target the operator cannot push to directly is shown and not selectable. The check is advisory and fails open with one printed line when the forge cannot be asked.
- A configured pair outranks a stale last-used record (specs/.orchestration/slice-landing-mode.json) for the same line.
- With nothing to change, `--config` prints the current pairs. It is refused beside `--pr` or `--stack`, mints no grant, pushes nothing and builds nothing. An in-flight series keeps its recorded target; `--config` names any series a changed pair leaves behind.
- Refused by name: a `--stack` target equal to the integration branch; a `--pr` target equal to its source.

EDIT TARGETS: agent-system/extensions/git/ commands/slice.md, scripts/slice-series.sh (a declaration read/write subcommand; landing-mode get's order), scripts/tests/test-slice-series.sh, context/contracts/slice-landing-modes.md, README.md, EXTENSION.md; agent-system/extensions/core/context/standards/repo-level-declarations.md. Read only: agent-system/extensions/git/hooks/please-grant.sh (`--config` must match no mint prefix), agent-system/extensions/core/scripts/lib/batch-admission-lib.sh.

DONE WHEN
- In a fixture with nothing declared, `/slice --config` answered for each topology (one target for both modes; a stack line feeding a pr line) writes a declaration the existing readers accept with no dropped-entry warning, and a re-run prints it back.
- A following `/slice --stack` and `/slice --pr` resolve source and target with no target question.
- The write leaves unrelated keys byte-identical.
- A stale last-used record does not override a configured pair.
- The suite covers both refusals and an unreachable forge.

Removes: prompt 1's per-cut target question and the hand-authored declaration. Net: +250.

---

### 938. Let /slice --pr open a request series from a stack line's own landed commits
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: None
- **Research**: [938_let_slice_pr_open_a_request_series_from_a_stack_lines_own_landed_commits/reports/01_slice-pr-promote-path.md]
- **Plan**: [938_let_slice_pr_open_a_request_series_from_a_stack_lines_own_landed_commits/plans/01_slice-pr-promote-path.md]
- **Summary**: [938_let_slice_pr_open_a_request_series_from_a_stack_lines_own_landed_commits/summaries/01_slice-pr-promote-path-summary.md]

**Description**: Add a promote path to /slice: a `--pr` series whose slices ARE an upstream stack line's existing commits, so what was tested on dev is what is reviewed for release.

MEASURED 2026-12-28 in a consumer repository (work ref integration/work, stack line integration/dev, pr line integration/release-line); re-measure before working.
(1) STEP 1 refuses any checked-out branch but integration_branch, so dev cannot be the work ref.
(2) `--pr` builds new commits from the work ref's first-parent walk; dev's commits reach it only as second parents of merge-up commits (release-line..dev: 16 commits; release-line..work: 405 first-parent, none dev's).
(3) STEP 4 drafts only non-closed milestones; reconcile closed all 13 on their dev landing, so a release-line draft holds exactly the units NOT on dev.
(4) No slice-series.sh subcommand takes an existing commit as a slice.

OBJECTIVE. The repository's declaration gives each mode a target line and gives `--pr` a source: the work ref (the default) or another declared line. The declaration is the only trigger, never a flag, so the same two typed commands serve a repository with a dev line and one without. When the source is a declared line, `/slice --pr` proposes the first-parent commits of `<target>..<source line>`; build creates `slice/<series_id>/<id>` refs AT those commits by compare-and-swap, with no new commit object; pushes go under push_slice_series and opens through STEP 7.

RESEARCH SETTLES: the field shape, such that one branch can be the target of both modes and still count as ONE line for milestone closing; what work_ref and the pinned commit mean for a promoted series, and how please-grant.sh's mint finds it; request bases (a dependent chain and its retarget cost, or every request on the target); the merge-method constraint (only a merge commit keeps promoted commits in the target's ancestry; a squash leaves the lines content-equal but divergent); reuse of the stack series' ids, titles and bodies.

EDIT TARGETS: agent-system/extensions/git/ commands/slice.md, scripts/slice-series.sh, scripts/tests/test-slice-series.sh, hooks/please-grant.sh, context/contracts/slice-landing-modes.md, context/contracts/slice-pr-body-contract.md. If the design requires: agent-system/extensions/core/ scripts/lib/batch-admission-lib.sh, scripts/lib/push-grant-lib.sh.

DONE WHEN
- Fixture A, no source declared: `--stack` and `--pr` both cut from the work ref against one target, as before.
- Fixture B, a stack line N commits ahead of the pr line naming it as source: `--pr` proposes N slices carrying that line's own SHAs; build creates N refs and no commit object.
- The grant mints and matches with the work tree on the integration branch.
- status/reconcile mark a promoted slice merged by ancestry, write the pr line's landed[] entry, and name the squash-merged case.
- slice-series.sh's static no-push/checkout/merge/forge-write assertion still passes.

Removes: nothing; no existing path submits an existing commit. Net: +400.

---

### 936. Give each task its own challenge snapshot slot
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: Per-task challenge snapshot slots
- **Dependencies**: None
- **Research**: [936_give_each_task_its_own_challenge_snapshot_slot/reports/01_per-task-challenge-slot-and-v4.md]
- **Plan**: [936_give_each_task_its_own_challenge_snapshot_slot/plans/01_per-task-challenge-slot-and-v4.md]
- **Summary**: [936_give_each_task_its_own_challenge_snapshot_slot/summaries/01_per-task-challenge-slot-and-v4-summary.md]

**Description**: lean-challenge-snapshot.sh writes every task's challenge statements into ONE shared repo-root Challenge.lean, committed under an attributed 'task {N}: snapshot lean challenge statements' subject. Because the path is shared, each later task's snapshot deletes the earlier task's added lines. task-landing-verify.sh's V4 check exempts a diverged path only when every net-added line of the task's own diff is still present verbatim at the tip, so a wholesale-replaced path denies the exemption, the verification refuses with exit 12, and the completion status write is withheld from tasks whose implementations are complete and verified green. The same test fails a second way, measured 2026-12-29 in a consumer repository: a generated certificate (LeanAgentsBook/Execution/book.cert.json) is a single line of JSON, so a later library-wide recertification that rewrites that line (commit b058cdc8, witnessed counts unchanged at 88 and 5) removes the task's only added line, and V4 refuses although nothing of the task's work was lost. Two tasks there are refused today, one on Challenge.lean alone and one on Challenge.lean and the certificate. The refusal's named remedy cannot be taken honestly: there is no work left to commit, and restoring one task's bytes clobbers a later task's and moves the identical refusal onto it. Remove both causes, with no grant and no exemption keyed on a path name. (1) Give each task its own snapshot slot (a per-task CHALLENGE_MODULE) so no snapshot overwrites another's: establish first which readers resolve the challenge module path and what naming scheme keeps a per-task slot discoverable to each, then change the writer and every reader together. (2) Decide, by research and a written design before any edit, what V4 asserts for a path a later commit legitimately regenerates or wholly replaces, weighing at least: verifying a declared generated artifact by regeneration equality, anchoring a snapshot by its manifest's pinned commit and content_sha256, and a declared class of regenerable paths; implement the one that keeps V4 able to detect real loss of a task's work. Done when: a later snapshot cannot change an earlier task's landing verdict; a later regeneration that keeps the task's content does not refuse; a test fixture reproduces each of the two refusals and passes after the change; and, after a redeploy, the two already-refused consumer tasks pass task-landing-verify.sh --check with no task_status_write grant, so the design must cover history that already attributes the shared Challenge.lean to them. Edit targets: agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh and agent-system/extensions/core/scripts/task-landing-verify.sh, with their tests.

---

### 935. Make the vacuous-definition check distinguish a load-bearing trivial proof from a placeholder
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: None
- **Plan**: [935_make_the_vacuousdefinition_check_distinguish_a_loa/plans/01_vacuous-check-load-bearing-split.md]
- **Summary**: [935_make_the_vacuousdefinition_check_distinguish_a_loa/summaries/01_vacuous-check-load-bearing-split-summary.md]

**Description**: Replace the vacuous-definition hard-zero requirement with a check that can tell a load-bearing trivial proof from a papered-over placeholder, because no grep over the body text can.

THE CHECK. The Lean implementation agent's Final Verification Stage greps for a declaration whose body is True, Unit, trivial or Trivial and requires vacuous_count to be 0 for an implemented status, on the stated ground that such a definition is semantically equivalent to sorry.

MEASURED FALSE POSITIVE, 2026-12-28. The term 'theorem envAssumed : (Sys).assumptions env := trivial' was flagged in a book whose Veil model declares no assumption. The proposition genuinely IS True there, confirmed by True.intro type-checking against it, and the term is load-bearing because modelOf consumes the proof. The dispatched agent handled it correctly, by naming the term after the proposition it inhabits rather than restating the body, and recorded the flag as a verification gap rather than suppressing it. The case recurs for every book whose model declares no assumption, so it is structural rather than a one-off.

WHY A PATTERN CHANGE ALONE DOES NOT SETTLE IT. What distinguishes the two cases is whether the proposition is genuinely True at that instantiation and whether anything consumes the proof. Neither fact is visible in the body text the grep reads, so narrowing the alternation can only move the boundary, never remove the ambiguity.

WHAT TO SETTLE. Decide the contract: keep the detection but require a per-site recorded justification naming the proposition inhabited and its consumer, surfaced to postflight rather than blocking; or narrow by the declared type where that is decidable; or both. Make the correct handling the sanctioned path rather than a deviation an agent has to argue for. A genuinely vacuous placeholder must still block.

Done when: a load-bearing trivial proof can reach implemented status with its justification recorded and visible to postflight; a genuinely vacuous placeholder still blocks; the two are separated by something checkable rather than the agent's assertion alone; and the agent file states the rule it now follows.

---

### 934. Give the owed-verification ledger a resolver for the non-Lean path classes a repository actually carries
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: None
- **Plan**: [934_give_the_owedverification_ledger_a_resolver_for_th/plans/01_non-lean-path-class-resolver.md]
- **Summary**: [934_give_the_owedverification_ledger_a_resolver_for_th/summaries/01_non-lean-path-class-resolver-summary.md]

**Description**: Give verify-touched.sh a real coverage answer for the non-Lean path classes, so a task touching documentation, shell, Lua, JSON, JSONL, Python, log or JavaScript paths stops leaving a standing owed obligation. This is the same gap verify_touched_lean_path_coverage closed for Lean paths, for the classes that work did not cover, and it should follow that task's own settled pattern rather than re-deciding it. That pattern is concretely visible as the `*.lean` row carrying the `__COVERED_BY_PROJECT_GATE__` sentinel in agent-system/extensions/core/scripts/tests/suite-selection-noclass.data.

MEASURED, 2026-12-29, in this repository (/home/benjamin/.config/nvim, which holds the source store at agent-system/extensions/core/). records/full-sweep-owed.jsonl exists in 141 task directories and carries 329 rows in total. The number of rows ever discharged is ZERO of 329. Zero of the 329 name a .lean path, which is the positive evidence that the Lean resolver works. Every one of the 329 carries the identical reason string: 'no map row and no class row; ran the --cost-class free fallback set'. Those three facts together are the spine of this task: they show the discharge path is broken on its own terms, independently of any narrowing.

THE CLASSES ARE REPOSITORY-SPECIFIC AND MUST NOT BE HARD-CODED FROM ONE MEASUREMENT. This repository's 329-row residual is 191 .md, 81 .sh, 37 .lua, 12 .json, 3 .jsonl, 2 .py, 2 .log and 1 .js. A consumer repository's distribution differs: classes such as .typ, .tsv, .yml and .txt carry rows there and carry zero rows here, while .lua, .jsonl, .log and .js carry rows here and none there. .lua is not an edge case in this repository -- this is a Neovim configuration repository, so .lua is a first-class path class alongside .md and .sh. The resolver must therefore be driven by the classes a repository actually carries, discovered from its own ledger and tree, rather than by a fixed list copied from either measurement. Both repositories must work.

THE NARROWING IS NOT THE CAUSE, AND MUST NOT BE RE-OPENED HERE. orchestrate-batch-gate.sh narrows to --only-gate 10 when no task touched agent-system/** or .claude/**, and that predicate was built deliberately by narrow_batch_gate_stage_verify_deploy_invocation and made honest in a deploy consumer by the task titled 'Make the core gate suite and the batch-gate narrowing honest in a deploy consumer'. The source store is where narrowing cannot fire, and it discharges nothing either, so the discharge path is broken independently of narrowing. Treat the narrowing as settled and out of scope; the subject here is the resolver and the discharge write.

WHERE THE DECLARATION ACTUALLY LIVES. `verification_scope` is ABSENT from .claude-extensions.json at every depth in this repository -- it is not an existing declaration point and must not be assumed to be one. The two declaration points that do exist are both checked-in TAB-separated data files under agent-system/extensions/core/scripts/tests/: suite-selection-map.data (per-path rows, `path_glob TAB suites TAB reason`, consulted via SUITE_RESOLVER_MAP_DATA) and suite-selection-noclass.data (per-class rows, `path_glob TAB lints TAB reason`, consulted via UNMAPPED_FALLBACK_NOCLASS_DATA, and the file that carries the reserved `__COVERED_BY_PROJECT_GATE__` sentinel defined in scripts/lib/unmapped-fallback-lib.sh). verify-touched.sh preflights both files before any resolution. Settle whether the per-class gate declaration belongs in suite-selection-noclass.data alongside the Lean precedent, or whether a new declaration surface is warranted; if the answer is a manifest key, that key has to be created, not referenced.

WHAT TO SETTLE. For each class the repository actually carries, either a resolver that maps the path to a gate the repository already declares and discharges the row when that gate passes, or an explicit no-suite-by-class row so the path never enters the owed ledger in the first place. A path that genuinely has no gate should be recorded as having none, not as owed forever.

EDIT TARGETS. All edits belong under the source store at agent-system/extensions/core/ -- principally scripts/verify-touched.sh, scripts/lib/unmapped-fallback-lib.sh, scripts/lib/suite-resolver-lib.sh, scripts/orchestrate-batch-gate.sh's discharge block, and the two .data files named above. Never hand-author under .claude/**, which is a disposable deploy artifact regenerated from that store.

Done when: a task touching only non-Lean paths either discharges its owed rows against a gate that genuinely inspects them, or records per class that no gate exists and leaves no owed row; at least one row somewhere in the tree carries a non-null discharged_ts, demonstrating the write path works end to end; the identical-reason-string fallback no longer fires for a class that has a declared gate; and a test pins both the discharge path and the no-gate path. Never close the gap by writing discharged_ts without running a gate.

---

### 887. Rebuild the stale warm image that blocks every offload build, and detect staleness before renting
- **Status**: [RESEARCHING]
- **Task Type**: meta
- **Topic**: cloud-offload
- **Dependencies**: None

**Description**: Rebuild the stale warm image that stops every offload build in the consuming repository, and make that staleness visible before a machine is rented.

EFFICIENCY CLASS: (b) bounded cost -- one image rebuild, priced in item 1, and a staleness check once per offload run.

WHY. Paid cloud offload against `/home/benjamin/Projects/Sapience/sapience-hackathon` cannot start a build. The warm image is stale, so Lake re-materializes every dependency, and the cvc5 native binary that `scripts/check-pins.sh` requires is never built for a target that does not itself invoke cvc5. `check-pins.sh` therefore refuses the build for any target.

MEASURED. Four genuine rentals spent 1.7724 USD inside the standing ceiling; each destroyed its machine and leaked nothing; each was blocked before any stage call by this one cause. Because of it, the end-to-end takeover confirmation is a recorded exclusion: `--attach`, `--fetch` and the salvaging deadline pass their suites and have never run against a real machine.

EDIT TARGETS (under `agent-system/extensions/solver/`): `scripts/solver-offload-snapshot.sh`, `scripts/solver-offload-preflight.sh`, `context/project/solver/domain/cloud-offload.md`. Redeploy to the consuming repository as well.

SCOPE.
1. Rebuild the image with `solver-offload-snapshot.sh --create`. One rebuild bills about one hour, roughly 0.443 USD at the recorded rate: confirm the current price before spending.
2. Show `check-pins.sh` accepting a build on the rebuilt image for a target that does not invoke cvc5. That is the case that failed.
3. Make the failure legible before it costs a rental: decide where a missing or stale image is detected (preflight, or the first batch failing fast) and record the choice with its reason.
4. Run the takeover confirmation the exclusion owed: one real run per takeover entrance, driver killed on purpose, completed through `--attach` and through `--fetch`.

BOUNDARY. Image content and retention by measurement belong to task 883. Rebuild only what makes a build start, measure what item 1 costs, and leave the retention rule there.

DONE WHEN. A rented build starts and reaches its first module on the rebuilt image; `check-pins.sh` is shown accepting a non-cvc5 target there; the detection decided in item 3 is implemented; the takeover confirmation has run on a real machine with its result recorded.

---

### 883. Offload run mechanics: replay gate follows the batch list, image retention, a non-Lake target, and a declared solving site
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #887 (researching)
- **Task Type**: meta
- **Topic**: cloud-offload
- **Dependencies**: Task 887

**Description**: Four changes to how an offload run is declared, gated and cleaned up, in the solver extension's transport scripts and `cloud-offload.md`.

EFFICIENCY CLASS: (c) recurring cost in parts 3 and 4 -- `local-solve-detect.py` is read by the guard before every Bash call, the plan validator runs after every plan write, and the site joins every planner and reviser dispatch. Parts 1 and 2 are class (b).

EDIT TARGETS (under `agent-system/extensions/`): `solver/scripts/solver-offload-run.sh`, `solver/scripts/solver-offload-snapshot.sh`, the provider libraries under `solver/scripts/lib/`, `solver/manifest.json`, `solver/context/project/solver/domain/cloud-offload.md` and `offload-authorization.md`, suites under `solver/scripts/tests/`, and `core/context/standards/plan-format.md`. Redeploy to `/home/benjamin/Projects/Sapience/sapience-hackathon` as well.

1. REPLAY GATE FOLLOWS THE BATCH LIST (883). The `verify` step asks `lake build --no-build` about the whole target, so a partial `--batch-list` over a glob target closes as failed with everything it was asked for built. Measured: run `t28-ph13b-1797294383`, 112 modules home, refused on the six left out [CARRIED-UNVERIFIED: task 883, that repository's `docs/costs.md`]. With a list, ask about exactly the listed modules the remote reported built; a listed module that does not replay fails the run by name; modules outside the list are counted in one line and never fail it. `test-solver-offload-replay-gate.sh` shows a listed module with a moved key refused beside a partial list that passes.

2. IMAGE RETENTION (874, archived). `--prune` deletes every image whose fingerprint matches none of the named repositories, says which and why, lifts a protection only on an explicit flag, never deletes the newest matching image, and refuses when no repository is named; `--create` offers the same for images it supersedes. Content by measurement: tabulate the time before the first module from recorded runs and keep in the image only what saves more billed time than it costs, both figures stated. Confirm no image carries a swap file. Preflight names a missing image and its price. Facts [CARRIED-UNVERIFIED: task 874]: storage is 0.0199 USD per GB-month; a rebuild takes about 36 minutes and bills one hour, 0.4431 USD.

3. NON-LAKE TARGET (844, archived). A target shape behind the adapter seam for work that is not a Lean build, with a result-return gate; the `solver_cloud` manifest block is widened to the task types that carry heavy work, and that widening lands last, after the capability exists. When a direct `z3` or `cvc5` call gains a route, add it to `scripts/lib/local-solve-detect.py` with refusing and passing cases. Ceilings and default shape are out of scope.

4. DECLARED SOLVING SITE (822, archived). A per-phase `**Solving Site**` field, `rented machine` or `nothing solves here`, with the shared batch list; the plan validator refuses a phase that sites a solve locally under a cloud policy and a plan whose prose sets a measure-locally-first rule; planner and reviser dispatches receive the policy's resolved site. No local-fallback ledger subcommand is built.

DONE WHEN. Each part's cases pass in the suites with a stub provider where one applies, and `cloud-offload.md` states the batch-mode gate, the retention rule and the adapter seam. For parts 3 and 4, before-and-after timings of the guard per Bash call and of the plan validator on one real plan are recorded, with a check that their verdicts on existing cases are unchanged.

---

### 815. Local build safety: make the memory refusal the default and reconcile the guard ratio model with a derived absolute floor
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: None
- **Research**: [815_memory_precondition_before_local_build/reports/01_memory-precondition-default-and-floor.md]
- **Plan**: [815_memory_precondition_before_local_build/plans/01_memory-precondition-default-and-floor.md]
- **Summary**: [815_memory_precondition_before_local_build/summaries/01_memory-precondition-default-and-floor-summary.md]

**Description**: Make a local build's memory refusal the default, and reconcile the guard's ratio-based pressure model with the derived absolute floor this task specifies.

EFFICIENCY CLASS: (c) recurring per-build cost -- the gate sits in `lake-build-guard.sh`, which every guarded local build passes through.

ORIGIN EVIDENCE (measured 2026-12-11, sapience-hackathon) [CARRIED-UNVERIFIED]. This is the incident that motivated filing the task, not a statement of current behavior. A local control sweep reported `batch 7 of 24: 587 s; lowest available memory 0.0 GiB, lowest free swap 3.6 GiB` and went on to batch 8. The machine runs `earlyoom -m10 --prefer ^(lean|lake|claude|node|npm|opencode)$`.

WHAT THE GUARD DOES TODAY (verified against `agent-system/extensions/core/scripts/lake-build-guard.sh`, mtime 2026-12-20). The pre-build memory reading is built and working. Do not rebuild it, and do not re-decide the systemd scope or PSI mechanisms -- they are settled:
- `preflight` mode reports memory pressure and exits 11 (header lines 104-106, 162-163).
- `build --defer-on-pressure` refuses to launch and exits 76 (lines 105-106, 151).
- Thresholds are ratios: `MEM_AVAILABLE_RATIO_THRESHOLD=10` (percent of MemTotal) and `SWAP_USED_RATIO_THRESHOLD=50` (percent of SwapTotal in use), lines 321-322.
- PSI: `PSI_SOME_AVG10_THRESHOLD=10.0`, `PSI_FULL_AVG10_THRESHOLD=5.0`, `LAKE_BUILD_GUARD_PSI_PATH` defaulting to `/proc/pressure/memory` (lines 260-261, 307, 319-320).
- systemd scope bounding via `--memory-bound`, `DEFAULT_MEMORY_HIGH="60%"` / `DEFAULT_MEMORY_MAX="80%"` (lines 317-318).

THE LIVE SCOPE. Two decisions remain, and they are the whole of this task.

1. WHETHER DEFERRAL BECOMES THE DEFAULT IN `build` MODE. It is opt-in: `DEFER_ON_PRESSURE=false` at line 1215, and line 981 states the policy as "default is warn-and-proceed", so a build under pressure proceeds with one extra stderr line (line 991). Decide whether `build` defers by default, with an explicit opt-out for callers that must proceed under pressure. Two call sites bound this decision and must be settled with it: `agent-system/extensions/lean/scripts/lean-sorry-census.sh` line 231 records a deliberate choice not to pass the flag, on the stated ground that a deferred build would silently under-count a verification read-out rather than fail loudly -- a default flip turns that into a required explicit opt-out; and `agent-system/extensions/lean/context/project/lean4/operations/multi-instance-optimization.md` lines 37 and 177-178 state the opt-in contract to readers and would have to match.

2. WHETHER THE THRESHOLD STAYS A RATIO OF MemTotal OR BECOMES A DERIVED ABSOLUTE FLOOR. The derivation this task carries is absolute: refuse under 20 GiB, and for a target whose recorded peak exceeds 20 GiB require peak plus 10 GiB. The guard's internal-defaults block carries a standing commitment against that shape -- line 314 reads "never hardcoded byte/GB constants -- ratios and percentages only". Reconcile the two: either express the absolute figures as a ratio and record that derivation, or justify an absolute floor against the commitment and amend it at the site. Whichever wins, the threshold is derived and the derivation is recorded, never a round number asserted.

Smaller, still in scope: a refusal must be distinguishable in the record from a build that failed on its merits (exit 76 separates it from the 20 band for build failures -- confirm the record carries that through to the consumer), and the refusal must say whether it stops or routes to rented hardware under a cloud-default policy.

CONCURRENCY IS ANSWERED -- do not re-open it. The guard's header line 70 records that Lake 5.0.0 exposes no `-j`/`--jobs` flag, confirmed against a live `lake build --help`, and lines 71-72 record that `lean`'s own `-j, --threads` is not forwarded by Lake, which exposes no lean-level thread override at all. The only lever is how many modules a build covers.

EDIT TARGETS (under `agent-system/extensions/core/`): `scripts/lake-build-guard.sh`. Conditional on the default flipping, both under `agent-system/extensions/lean/`: `scripts/lean-sorry-census.sh`, `context/project/lean4/operations/multi-instance-optimization.md`.

DONE WHEN. Deferral's default in `build` mode is decided and implemented, with the two bounding call sites settled to match. The threshold question is decided against the guard's ratios-only commitment, with the derivation recorded. Before-and-after timings of the guard from invocation to build start are recorded, with a check that its verdicts above the threshold are unchanged. The record says what a refusal costs: a stopped build or a rental.

---

### 813. Recommend a clean git tree before a NixOS rebuild in the nix extension
- **Status**: [COMPLETED]
- **Task Type**: nix
- **Topic**: nix-extension
- **Dependencies**: None
- **Plan**: [813_nix_clean_tree_before_rebuild_recommendation/plans/01_clean-tree-before-rebuild.md]
- **Summary**: [813_nix_clean_tree_before_rebuild_recommendation/summaries/01_clean-tree-before-rebuild-summary.md]

**Description**: Make the nix extension recommend a clean git tree before a NixOS rebuild, so the user does not have to ask for a commit each time.

EFFICIENCY CLASS: (c) recurring cost at sites 2 and 3 -- `rules/nix.md` loads whenever a `.nix` file is touched and `nix-preflight.sh` runs at every nix dispatch; the guides alone are class (a).

WHY. After a four-file change in a consuming repository the user had to ask for a commit before switching; the extension prompted nothing. Verified gap: `grep -niE "clean|dirty|uncommitted|git (status|tree)"` over `nixos-rebuild-guide.md` returns nothing.

GROUNDING, which research must confirm against current Nix and must not ship unverified. For a git-tracked flake, Nix copies the git tree into the store and untracked files are excluded from evaluation. A new `.nix` module that was never `git add`ed is invisible to `nixos-rebuild --flake` and `nix flake check`: evaluation fails confusingly, or the previous configuration evaluates cleanly and the rebuild reports success while omitting the change. A dirty tree also leaves `system.configurationRevision` unrecorded. Check the same reasoning for `home-manager switch`.

EDIT TARGETS (under `agent-system/extensions/nix/`); the plan chooses among them.
1. `context/project/nix/tools/nixos-rebuild-guide.md`: the documentation home.
2. `rules/nix.md`: its "Testing and Verification / The Gate" section already names `nix flake check`, and its `paths: **/*.nix` frontmatter auto-loads it whenever a `.nix` file is touched, so it reaches an agent mid-edit.
3. `scripts/nix-preflight.sh`: an existing non-fatal hook that already tests for `.git` and `flake.nix`; a `git status --porcelain` check naming untracked `.nix` files is a cheap mechanical signal. It fires at task start, so it needs pairing with 1 and 2.
4. `context/project/nix/tools/home-manager-guide.md`: the parallel guidance, so the two guides do not drift.
`agents/nix-implementation-agent.md` is deliberately out of scope: the bounded-wait record (task 552) rewrites a bullet in every agent contract. If the contract must change, that is a follow-up ordered after 552.

HARD CONSTRAINT. A recommendation or prompt, never an autonomous commit. The agent surfaces the clean-tree step and offers to commit; the user decides. Say so explicitly in the landed content.

ALSO. `deploy-headless.sh` regenerates `.claude-extensions.json` in a consuming repository; the guidance must not raise a false alarm on that.

DONE WHEN. The guidance is at the chosen sites with the untracked-file claim verified; the extension's content lints pass; a deploy into the consuming repository reproduces the guidance in its regenerated `.claude/` tree. For each recurring site chosen, its cost is recorded: bytes added to `rules/nix.md`, and before-and-after timings of `nix-preflight.sh`, with a check that its verdicts are unchanged and stay non-fatal.

---

### 808. Account for the rented machine solving one control nearly three times slower than the same machine shape did two days earlier
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is PARTIAL, held by task #883 (not_started)
- **Task Type**: general
- **Topic**: cloud-offload
- **Dependencies**: Task 883, Task 887
- **Research**: [808_offload_remote_solve_slowdown_unaccounted/reports/01_offload-remote-solve-slowdown.md]
- **Plan**: [808_offload_remote_solve_slowdown_unaccounted/plans/01_reach-solve-variance-campaign.md]

**Description**: Establish why the same SMT solve took 2.7-2.8x longer on the same rented machine shape than it had two days before, because the standing verdict against renting a control sweep currently rests on a figure nobody can account for. THE MEASUREMENT. Two runs, the same target (`ControlsReach`), the same instance shape (Hetzner ccx43, 16 dedicated vCPU, 64 GB, hel1), both with dependencies already built so neither paid cold dependency-tree cost: the first solved in 658 s (inside a 909 s total, measured 2026-12-09); the second took approximately 1800-1860 s of remote solve inside a 2032 s total (measured 2026-12-11). The slowdown is isolated to the solve step itself -- dependency bring-up was skipped entirely on the second run because a warm snapshot was reused, so the usual explanation for a slower run does not apply here. WHY THIS MATTERS MORE THAN IT LOOKS. The per-target cost figure that the consuming repository's `docs/offload.md` now carries, and the sweep verdict resting on it, are both computed from a wall time whose variance is unmeasured. A sweep's arithmetic multiplies that figure by the number of targets, so an unexplained factor of nearly three propagates straight into the decision. Either the 658 s figure or the 1800-1860 s figure is unrepresentative, and which one it is changes the answer. A second consideration: the second run's own wall time had to be BOUNDED by a live SSH process census rather than read off the record, because the run state keeps only the last phase reached and its timestamp -- so even the slower figure is a bracket, not a reading. HYPOTHESES, NONE TESTED. Noisy-neighbour contention on shared infrastructure despite the dedicated-vCPU instance class; a different physical host or CPU generation behind the same instance name; account-level throttling; a difference in what the warm snapshot's prebuilt tree let the solver skip or not skip; or a real change in the target's own solving difficulty between the two dates. The last is checkable locally and cheaply, and should be checked first precisely because it costs nothing. WORK. (1) Rule the cheap hypothesis out or in first: establish whether the target's own local solve time changed between the two dates, from whatever local timing record exists, before renting anything. (2) Record what the provider actually gives for an instance of this shape -- CPU model and flags as the rented machine reports them -- so two runs can be compared on more than the instance name. (3) Take enough repeated measurements of the same target on the same shape to say whether 658 s or ~1800 s is the outlier, and what the spread is. A single further run cannot settle a variance question and should not be presented as if it had. (4) State the per-target cost figure as a range with the spread this establishes, and say plainly whether the sweep verdict changes under the honest range rather than under either endpoint. LEFT OUT: the replay-gate refusal measured on the same run, which has its own task and is the more fundamental blocker -- this task assumes nothing about whether that gate can be made to pass, since the solve cost is paid either way; any change to the controls' encoding; and any change to the cost model's price table. DONE WHEN the local-difficulty hypothesis is settled, the rented machine's own CPU identity is recorded for a run of this shape, the spread across repeated runs is measured rather than assumed, and the per-target figure in the consuming repository's offload write-up is restated as a range whose endpoints are both measurements.

EFFICIENCY CLASS: (b) bounded cost -- repeated rentals on operator invocation; the deliverable is itself the cost figure, as a measured range.

---

### 718. Move local email from the Himalaya CLI to notmuch.nvim: audit, adapter, UI port, keymaps, tests, docs, deletion
- **Status**: [NOT STARTED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: None

**Description**: Replace the Himalaya-CLI-backed local email plugin with `yousefakbar/notmuch.nvim`, keeping and improving the UI built in the himalaya tree. One record from audit through deletion; the audit is its research phase.

EFFICIENCY CLASS: (b) bounded cost -- editor Lua run only when the mail interface is opened, by no agent dispatch, hook or gate; it must load lazily, not at editor startup.

WHY. The local plugin is about 46k lines across 128 files built against Himalaya CLI v1.2.0. The CLI has since broken compatibility repeatedly: v2.0.0 removed `account configure`, which this plugin calls, and a 3.0.0 entry renames `--json` keys [CARRIED-UNVERIFIED: task 718, 2026-11-25]. User requirement: preserve and improve the UI; this is not a clean-slate adoption of notmuch.nvim's own buffers.

EDIT TARGETS. Neovim Lua under `lua/neotex/plugins/` in this repository: `tools/himalaya/`, `tools/mail.lua`, `editor/which-key.lua`, and the new notmuch surface. These are ordinary config paths, not an agent-system source store.

STANDING CONSTRAINT. The `~/.dotfiles` email wrapper binaries and the aerc querymap flow keep working untouched; aerc remains the fallback client; the stack stays mbsync, notmuch and msmtp over `~/Mail` (Gmail and Logos).

STAGES, in order, each with its done-when.
1. Audit (718, research). For every module under `himalaya/{ui,data,core,features,utils}`, a preserve-or-drop verdict with evidence; verify, do not assume, that `commands/`, `sync/`, `config/` and `migrations/` are CLI-coupled. Answer five questions from the plugin's source or docs: its Lua API, how it sends mail and whether msmtp is reused unchanged, the two-account maildir split, whether its Telescope integration matters, and nixpkgs versus a lazy.nvim git dependency. Produce a port manifest: per preserved module its path, its CLI call sites and the adapter surface it needs.
2. Adapter (719, archived). notmuch.nvim loads under the declared spec; the adapter answers every call in the manifest's enumerated surface; no path outside the adapter invokes a mail binary.
3. UI port (720, archived). Every preserved module (sidebar, envelope list, reader, compose, drafts) runs against the adapter with no residual Himalaya call site; the sync-status display and UI state model behave as before; three improvements are present: thread-aware listing, tag display, multi-account views.
4. Keymaps (721, archived). No `<leader>m` binding points at a removed surface; `<leader>me`, `<leader>mN` and `<leader>mn` still work; which-key renders one email group; every `vim.keymap.set` carries a `desc`.
5. Tests and deletion (722, archived). The retained tests pass; the new surface loads headless; the himalaya tree and its plugin entry point are gone with no dangling reference; the wrapper binaries and the aerc flow are shown unaffected.
6. Docs (801, archived). The 51-file himalaya docs tree, with its draft lineages (`ARCHITECTURE_V2.md`, `ARCHITECTURE_V3.md`, `DRAFT_SYSTEM_V2.md` and others), is reduced to one document per subject stating the current design; a decision worth keeping from a removed draft is carried as a rejected alternative on its merits; the record-versioning check reports zero blocking findings there.

MEASURED (2026-11-25). Subtree sizes: ui 10,185 lines in 17 files; test 12,468 in 51; data 4,793 in 7; core 3,863 in 13; commands 3,326 in 8.
