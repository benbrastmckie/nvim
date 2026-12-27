---
next_project_number: 934
---

# TODO

## Task Order

*Updated 2026-12-27. Generated from state.json dependency graph.*

**Goal**: Make specs/ROADMAP.md generated (306, 307, 308, 313) so planning stops drifting, then push consent and admission posture.

**Dependency Waves**:
| Wave | Tasks | Blocked by | Topics |
|------|-------|------------|--------|
| 1 | 718,808,813,815,830,887,891,905,916,924,926 | -- | extensions, neovim, orchestrator, ... |
| 2 | 883,925,928,929,933 | 887,916,924,926 | agent-system, cloud-offload, scribe |

**Grouped by Topic** (indented = depends on parent):

### Extensions

830 [PARTIAL] — Create a logos extension on top of typst: house rules,...
905 [PARTIAL] — Make lean-challenge-snapshot.sh able to carry a dotted...

### Neovim

718 [NOT STARTED] — Move local email from the Himalaya CLI to notmuch.nvim:...

### Orchestrator

815 [NOT STARTED] — Local build safety: refuse to start under a memory threshold,...

### Agent System

924 [PARTIAL] — Next-batch surfaces lead with the milestone's aim and the...
  └─ 925 [PARTIAL] — Suggest the dependency-closed sequence batch, not only the...
933 [NOT STARTED] — Let a typed /slice push what it just built

### Cloud Offload

808 [PARTIAL] — Account for the rented machine solving one control nearly...
887 [NOT STARTED] — Rebuild the stale warm image that blocks every offload build,...
  └─ 883 [NOT STARTED] — Offload run mechanics: replay gate follows the batch list,...

### Nix Extension

813 [NOT STARTED] — Recommend a clean git tree before a NixOS rebuild in the nix...

### In Session Clearable Consent Gates

916 [PARTIAL] — Make the completion-consent path clearable in-session:...

### Scribe

926 [NOT STARTED] — Add a manifest documentation block and a doc-layer registry
  └─ 928 [NOT STARTED] — Add scribe-agent and a per-task postflight documentation pass
  └─ 929 [NOT STARTED] — Declare each extension's documentation layers in its manifest

### Core Agent System

891 [PARTIAL] — Translation extension: validator, layering lint, verify hook,...

## Tasks

### 933. Let a typed /slice push what it just built
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #916 (partial)
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 932, Task 916

**Description**: A `--stack` run ends by printing `/please push <remote> <branch>` for the operator to type, and a `--pr` run prints one push line per slice. Operator's ruling, 2026-12-26: a typed `/slice --stack` or `/slice --pr` authorizes the pushes of what that invocation built, with no separate `/please` line. Opening requests still asks once.

WHAT.
1. A typed `/slice --pr` already mints the series-scoped `push_slice_series` grant. Add the matching class for `--stack`: one grant for a non-force push of the line's own branch, bound to the commit the invocation fast-forwarded it to.
2. `/slice` performs the pushes under those grants in the same invocation and reports each result. A refused or non-fast-forward push is reported with its remedy and never retried with force.
3. The force-with-lease push of a rebuilt, already-pushed slice keeps its own typed line.
4. The rule text and the consent contract state the new exception. The guard stays the enforcer, and nothing but a typed `/slice` mints the grant.

EDIT TARGETS: agent-system/extensions/git/hooks/please-grant.sh and scripts/tests/test-please-grant.sh; agent-system/extensions/core/hooks/guard-git-push.sh; agent-system/extensions/core/rules/pr-prohibition.md; agent-system/extensions/core/context/standards/push-consent-relay.md; agent-system/extensions/git/commands/slice.md (the push step only); agent-system/extensions/git/commands/please.md.

DONE WHEN: a typed `/slice --stack` ends with the line pushed and no further typed line; an agent-issued or untyped invocation mints nothing and its push is refused; a force push, and a push of any other branch, are refused under the new grant; the grant suite covers all three.

Removes: one typed line per stack landing and one per slice of a `--pr` series. Net: +120. No removal answers this need: the consent guard must stay, so the grant is added beside it.

---

### 932. Rewrite /slice around the two landing workflows, cut by commit range
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 931
- **Research**: [932_rewrite_slice_command_around_two_workflows/reports/01_rewrite-slice-two-workflows.md]
- **Plan**: [932_rewrite_slice_command_around_two_workflows/plans/01_rewrite-slice-two-workflows.md]
- **Summary**: [932_rewrite_slice_command_around_two_workflows/summaries/01_rewrite-slice-two-workflows-summary.md]

**Description**: commands/slice.md is 2,356 lines for a command the operator uses two ways. Re-author it as a short command over those two: `--pr` (a series of requests against a release line) and `--stack` (squash commits fast-forwarded onto a local line such as `dev`), each resolving its target and mode from the landing line.

WHAT.
1. Division by commit range is the default. Unsliced work on the work ref is read as consecutive ranges, one per completed milestone and one per completed task for work in no milestone; each range becomes one `cut_commit` slice. Measured case (sapience-app, 2026-12-26): three tasks in no milestone, 41 + 7 + 9 commits ahead of `dev`, which milestone derivation could not divide at all. Path-grain division through `narrow` stays available on request for ranges that interleave.
2. One proposal, one approval. The prompts that remain are the approval of the division and the one question before requests are opened.
3. A guard that only blocks local, reversible work becomes a printed note or is removed: the milestone-maturity refusal and the plan carve-out logic it needs, the default review-and-revise pass (kept behind a flag), and the bar as anything but a printed figure.
4. Arms the two workflows do not use are removed once research confirms no caller: the goal grain, the prep-task arm, and the append and repair arms where a re-cut on the same line does the job. Script subcommands left with no caller go with them.
5. The command text documents the two workflows end to end, in the order the operator performs them.

EDIT TARGETS: agent-system/extensions/git/commands/slice.md; agent-system/extensions/git/scripts/slice-series.sh and tests/test-slice-series.sh; agent-system/extensions/git/context/contracts/slice-landing-modes.md; agent-system/extensions/git/README.md.

DONE WHEN: from a work ref with a `pr` series in flight, `/slice --stack` against a second line proposes one slice per completed range, builds them and fast-forwards the local line, with no refusal and one approval; `/slice --pr` still builds a series; the command text is under 600 lines (target, not measured); every refusal that remains names the irreversible or outward action it protects.

Removes: about 1,700 lines of command text and the script paths only the removed arms reach. Net: -1,500 or lower.

---

### 931. Key /slice series, landing mode and milestone landed-state on the landing line
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [931_slice_per_line_series_mode_and_milestone_state/reports/01_per-line-series-and-milestone-state.md]
- **Plan**: [931_slice_per_line_series_mode_and_milestone_state/plans/01_per-line-series-and-milestone-landing.md]
- **Summary**: [931_slice_per_line_series_mode_and_milestone_state/summaries/01_per-line-series-and-milestone-landing-summary.md]

**Description**: /slice cannot run a PR series on one line and squash commits on another from one work branch. Make the landing line -- (work ref, target) -- the key for everything now keyed on the work ref alone, and record a milestone's landing per line.

WHY (measured in sapience-app, 2026-12-26, on integration/work). One `pr` series was in flight against a release-line slice branch. `/slice --stack` for `dev` was refused by the series lock, and a no-flag run resolved `pr` from that series whatever target was chosen. The single per-repo last-used record would flip between the two lines. Eleven milestones read `ready` although their content was already on `dev`, because only the release-line series can close them; a `dev` cut would have redrafted all eleven and handed them a later task's edits to their files. `abandon` refused on eleven pushed branches with no request open.

WHAT.
1. Landing-mode resolution, the series lock and the remembered mode are keyed on (work ref, target). Two series from one work ref with different targets and different modes coexist; a lock binds only its own series.
2. A milestone carries one landed record per line in place of one `review` state. `reconcile` records a landing on the line whose series landed it. A milestone already landed on a line contributes no slice and claims no path in a cut for that line. The roadmap closes a milestone only when it has landed on every line the repository declares. Research decides where lines are declared (a repo-level declaration naming each line's target and mode is the candidate) and how an existing single `review` state migrates.
3. `abandon` refuses only for a slice with an open request. Pushed-but-unopened branches are listed with the delete line for each, and the local series is removed.

EDIT TARGETS: agent-system/extensions/git/scripts/slice-series.sh (ss_cmd_landing_mode, ss_check_landing_mode, ss_cmd_reconcile, ss_cmd_abandon) and tests/test-slice-series.sh; agent-system/extensions/git/context/contracts/slice-landing-modes.md; agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh; core/scripts/milestone-review-handoff.sh; core/scripts/roadmap-integration.sh; core/scripts/validate-state.sh; core/context/standards/repo-level-declarations.md.

DONE WHEN: the suite proves a `pr` series and a `squash` series build from one work ref against two targets with neither refusing the other; a milestone landed on one line is omitted from a draft for that line and still offered for the other; the roadmap shows it open until both land; `abandon` succeeds on a series with pushed branches and no request.

Removes: the work-ref-keyed lock refusal, the single per-repo mode record and the single review state. Net: +150.

---

### 930. Scope mint-time grant revocation by class so a /please push cannot delete a slice series' grants
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: in-session-clearable consent gates
- **Dependencies**: None
- **Plan**: [930_scope_mint_time_grant_revocation_by_class/plans/01_scope-mint-revocation-by-class.md]
- **Summary**: [930_scope_mint_time_grant_revocation_by_class/summaries/01_scope-mint-revocation-by-class-summary.md]

**Description**: A grant mint deletes every live push grant, including grants of an unrelated class minted by another session.

EVIDENCE (sapience-app specs/events.jsonl, recorded_at, 2026-12-25): a typed `/slice --pr` minted 11 `push_slice_series` grants at 22:08:26Z. At 22:08:49Z a separate `/please push origin integration/work` minted one `push_branch` grant. All 11 series grants were deleted unused, no message and no audit event recorded it, and every slice push was refused with "no matching grant".

CAUSE: `git/hooks/please-grant.sh:646` runs `pg_grant_revoke || true` before every mint, and `pg_grant_revoke` in `core/scripts/lib/push-grant-lib.sh` removes every `grant-*.kv` whatever its class.

SECOND GAP: `core/scripts/git-push-granted.sh:135-138` selects only `push_branch` or `push_tag`, so the sanctioned wrapper can never consume a `push_slice_series` grant, though `core/hooks/guard-git-push.sh:253` does try that class. The guard's refusal also sends a slice ref to `/please push` and never names `/slice --pr`.

DONE WHEN:
1. A mint of another class leaves live `push_slice_series` grants intact. At most one grant stays live among the other classes, and a new series mint replaces only earlier series grants.
2. Explicit `--revoke` still deletes every grant.
3. Any grant a mint deletes is named on stdout and recorded as an audit event.
4. `git-push-granted.sh` falls back to `push_slice_series` for `slice/<series>/<id>` refs only, never for a force form.
5. The guard's refusal for a slice ref names `/slice --pr`.
6. `test-please-grant.sh` covers the measured interleaving (series mint, then `/please push`, then a slice push is admitted) and the wrapper path.

CONSTRAINT: no fail-closed check, expiry, HMAC, pin or consume-once behaviour is weakened.

LANDING TARGET: hook and library code: `git/hooks/please-grant.sh` and `core/scripts/lib/push-grant-lib.sh` in the source store.

Removes: the class-blind revoke at mint time. Net: about +60 lines, mostly tests.

---

### 929. Declare each extension's documentation layers in its manifest
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #926 (not_started)
- **Task Type**: meta
- **Topic**: scribe
- **Dependencies**: Task 926

**Description**: With the manifest `documentation` block in place, the extensions that own documentation must declare it, or the scribe sees only core's layers.

WHAT. For each extension that maintains documentation of its own, add its `documentation` block to its `manifest.json`: every layer's paths, governing standard, lint with its tier, and trigger. Each declaration cites a standard and a check that ALREADY exist in that extension; a layer with no written standard is declared with the gap named, never with an invented one.

KNOWN LAYERS AT FILING, to be confirmed per extension by research: books -- `book.typ` beside `book.toml`, governed by the convention record and `rules/books.md`, checked by `docs-stage.sh` and `book-health.sh`; typst -- chapter and manual prose, governed by `standards/chapter-quality.md` and `standards/semantic-element-usage.md`, checked by `chapter-quality-check.sh` and `typst-element-lint.sh`; lean -- the copyright-header `Authors:` line under `rules/authorship-attribution.md` (a header, not a docstring; docstrings stay out of scope); literature -- the sub-index and its citations, checked by `/cite`; git -- the pull-request body files `/slice` writes; sapience -- the orientation documents under `context/project/sapience/`. Research sweeps the remaining extensions in `agent-system/extensions/` and adds any that own a layer; an extension that owns none declares nothing.

SCOPE. Declarations only. No extension's standards or lints are rewritten here, and no new lint is added.

DONE WHEN: every extension that owns a documentation layer declares it; every declared standard path and lint command resolves; `scripts/check-extension-docs.sh` passes over every declared block; a consumer repository loading a subset of extensions lists exactly that subset's layers plus core's; `docs/guides/creating-extensions.md` shows one worked declaration from a real extension; and `bash .claude/scripts/verify-deploy.sh` is no worse than its pre-change baseline, measured and recorded before any edit.

---

### 928. Add scribe-agent and a per-task postflight documentation pass
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #926 (not_started)
- **Task Type**: meta
- **Topic**: scribe
- **Dependencies**: Task 926, Task 927

**Description**: Add the scribe itself: one agent that looks after every declared documentation layer and drafts the prose that leaves the repository, dispatched once per task rather than once per commit.

DESIGN DECIDED BY THE OWNER, 2026-12-24. Contract + gate + postflight pass. The scribe is a core dimension, always on. Its scope for 'comments' is pull-request, review and issue comments -- text published to GitHub -- and NOT in-source comments or docstrings.

THE PASS. At the `[IMPLEMENTING]` -> `[COMPLETED]` transition, on both completion paths, a mechanical pre-check matches the task's changed paths against the doc-layer registry. If no layer is due, nothing is dispatched and the pass costs no agent call. Otherwise `scribe-agent` is dispatched once with the due layers and: reconciles each due layer against the standard the layer declares; runs the layer's own lint; commits the documentation changes through `scripts/git-commit-scoped.sh`; and writes DRAFT pull-request-body and comment text as task artifacts under the prose contract. The anchoring is mechanical, not instruction-dependent -- the same property `scripts/postflight-sapience-notes.sh` has in the sapience extension, and `scripts/run-task-observers.sh` has from `scripts/orchestrate-cycle-postflight.sh`.

ON DEMAND. A `/scribe` command and `skill-scribe`: `/scribe N` runs the pass for one task; `/scribe` with no argument reports, read-only, which declared layers are stale against the working tree.

HARD BOUNDARIES. The scribe never publishes: `rules/pr-prohibition.md` holds, submission is blocked by `hooks/guard-gh-write.sh` and editing a published comment is blocked unconditionally. Drafts are files a human or `/slice` picks up; research settles how a draft reaches `/slice`'s own body files under `specs/.orchestration/slices/` without a second source of truth. The scribe writes to the layer's declared paths only, and a layer whose paths resolve under a deployed `.claude/**` tree is edited at its source store per `rules/source-store-deploy-boundary.md`. A failed or timed-out scribe pass never blocks a task's completion; it is logged through `issue-record.sh` and reported.

OPEN FOR RESEARCH: where in the postflight sequence the pass sits relative to the observers and the sapience notes; the agent's model tier under `docs/reference/standards/agent-frontmatter-standard.md`; the draft artifact's path and format under `rules/artifact-formats.md`; and the per-task cost ceiling.

DONE WHEN: `scribe-agent`, `skill-scribe` and `/scribe` exist and are registered in core's manifest and CLAUDE.md merge source; a completing task whose changed paths make a layer due gets exactly one scribe dispatch, and one that makes none due gets zero; the pass runs on both completion paths; drafts land as artifacts and nothing is published; a failing pass leaves the task completed with a logged issue; tests cover the due/not-due pre-check and the failure path; and `bash .claude/scripts/verify-deploy.sh` is no worse than its pre-change baseline, measured and recorded before any edit.

---

### 927. State one prose contract for commits, PR bodies and comments, and gate commit messages on it
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: scribe
- **Dependencies**: Task 918, Task 923
- **Research**: [927_state_one_prose_contract_for_commits_pr_bodies_and/reports/01_scribe-prose-contract-research.md]
- **Plan**: [927_state_one_prose_contract_for_commits_pr_bodies_and/plans/01_scribe-prose-contract-and-gate.md]
- **Summary**: [927_state_one_prose_contract_for_commits_pr_bodies_and/summaries/01_scribe-prose-contract-and-gate-summary.md]

**Description**: What an agent may write into git history and onto GitHub is stated in several places -- `rules/git-workflow.md`, `context/standards/git-workflow-narrative.md`, `skills/skill-git-workflow/SKILL.md`, the PR-body conventions inside the git extension's `/slice`, and the two no-citation rules -- with no single owner. A first look found the commit-time gates checking the staged DIFF (`scripts/check-staged-citations.sh`, reached from `scripts/git-commit-scoped.sh` and from `hooks/guard-commit-citations.sh`) and found no check of the commit MESSAGE's own text; research confirms or corrects that before anything is built on it.

DESIGN DECIDED BY THE OWNER, 2026-12-24. Committing agents keep writing their own messages: there is NO agent dispatch per commit, because the commit-per-green-substep mandate makes that the expensive option. The scribe owns the contract and a mechanical gate instead.

WHAT THIS TASK ESTABLISHES. (1) One contract, a new `context/contracts/scribe-prose.md`, stating for each of three prose kinds -- a commit message, a pull-request or merge-request body, and a pull-request, review or issue comment -- its required shape, what it must and must not contain, and its voice. Existing statements of the same rules are replaced by pointers to it by path, never restated. (2) A commit-time message check inside the existing commit primitive `scripts/git-commit-scoped.sh`, with the bare-`git commit` bypass covered the way `hooks/guard-commit-citations.sh` already covers it for citations. The BLOCKING tier is limited to what is mechanically decidable -- subject shape (`task {N}: {action}` and the system-operation forms), the session line, attribution-trailer rules, length bounds; every judgment rule (voice, whether the body says why) is ADVISORY and is never allowed to affect an exit code.

CONSTRAINTS. A recorded audit ruled that the seven git-management surfaces stay separate; this task gives them one contract to point at and adds one check to the existing primitive, and merges none of them. Pull-request and comment text stays DRAFT-ONLY for an agent: `rules/pr-prohibition.md`, `hooks/guard-gh-write.sh` and `hooks/guard-git-push.sh` are not changed, and publishing stays behind `/slice` and `/please`. The gate must refuse no conforming message already in the history: measure it against the existing log before it is made blocking.

DONE WHEN: the contract exists and is indexed; `rules/git-workflow.md`, `git-workflow-narrative.md` and `skill-git-workflow` point at it rather than restating it; a non-conforming message is refused through both the scoped primitive and a bare `git commit`, with a named reason; the check's false-refusal rate against the existing commit log is measured and recorded as zero for the blocking tier; tests cover each blocking rule and the bypass path; and `bash .claude/scripts/verify-deploy.sh` is no worse than its pre-change baseline, measured and recorded before any edit.

---

### 926. Add a manifest documentation block and a doc-layer registry
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: scribe
- **Dependencies**: None

**Description**: Documentation in the agent system has no single owner, and an extension has no way to say which documentation it is responsible for. This task adds the seam a scribe stands on: a `documentation` block in an extension's `manifest.json` declaring that extension's documentation layers, and one library that resolves the declared layers of every loaded extension into a registry.

DESIGN DECIDED BY THE OWNER, 2026-12-24. The scribe is a core dimension, always on; extensions only ADD layers. The declaration follows the precedent of the `observers` block, which `scripts/run-task-observers.sh` reads at run time from the deployed `.claude/extensions/*/manifest.json`, so the extension loader needs no new merge target. In-source comments, script headers and docstrings are OUT OF SCOPE as layers.

WHAT A LAYER DECLARES. Each entry names: an id; the paths or globs it covers, and whether they are relative to the consuming repository or to the source store; the standard that governs it, as a context-file path; an optional lint or check command with its blocking or advisory tier; and its trigger -- which changed paths make the layer due for reconciliation. Research settles the exact field set against the existing `observers` and `hooks` blocks and `docs/reference/standards/extension-slim-standard.md`; the fields above are the minimum the registry's consumers need.

CORE'S OWN LAYERS. Core declares the layers it already maintains without a declaration: the per-extension README.md / EXTENSION.md pair that `scripts/check-extension-docs.sh` lints, `docs/**`, the context tree with its `index-entries.json`, the generated CLAUDE.md sections, and `specs/**` artifacts as the layer the two no-citation rules exempt.

SURFACES, all in the core extension source store (`agent-system/extensions/core/`), never the deployed `.claude/` mirror: a new `scripts/lib/doc-layers-lib.sh` (resolve the registry, list layers, match a set of changed paths to the layers they make due -- sourced by every consumer, never redefined); `scripts/check-extension-docs.sh`, which gains schema validation of the block (unknown field, missing standard file, unresolvable lint command); `manifest.json` (core's own block, and the new library in `provides.scripts`); and the three authoring documents plus the standard that must state the block: `docs/guides/creating-extensions.md`, `context/guides/extension-development.md`, `docs/architecture/extension-system.md`, `context/standards/documentation-standards.md`.

DONE WHEN: an extension can declare its layers, and a consumer repository's registry lists them only while that extension is loaded; core's own layers are declared; a malformed block fails `check-extension-docs.sh`; the library has a test suite covering resolution across loaded and unloaded extensions and changed-path matching; the authoring documents state the block; and `bash .claude/scripts/verify-deploy.sh` is no worse than its pre-change baseline, measured and recorded before any edit.

---

### 925. Suggest the dependency-closed sequence batch, not only the ready-now pool
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is PARTIAL, held by task #924 (partial)
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 924
- **Research**: [925_suggest_the_dependencyclosed_sequence_batch_not_on/reports/01_dependency-closed-suggester.md]
- **Plan**: [925_suggest_the_dependencyclosed_sequence_batch_not_on/plans/01_dependency-closed-suggester.md]
- **Summary**: [925_suggest_the_dependencyclosed_sequence_batch_not_on/summaries/01_dependency-closed-suggester-summary.md]

**Description**: The next-batch suggester ranks candidates by ready-now -- zero unmet dependencies -- and so understates what can actually be run on a chain-shaped dependency graph, because /orchestrate dispatches a batch in dependency-aware waves and will run a predecessor and its dependents in sequence, unattended, within one invocation.

MEASURED, in the lean-agents consumer repo on 2026-12-25. Of 37 open tasks exactly two carried zero unmet dependencies, so `/next` rendered `/orchestrate 104` and reported a ready pool of 3. The genuinely admissible dependency-closed batch was eight tasks -- `80, 81, 82, 83, 84, 85, 86, 104` once two in-flight predecessors land, or `78, 79, 80, 81, 82, 83, 84, 104` including those predecessors -- which is exactly MAX_TASKS. A dry run of the eight-task form dispatched cleanly with nothing blocked and no territory collision; the same dry run with the predecessor OMITTED reported its dependents blocked, naming the remedy in its own text: 'dependencies[] names non-terminal task(s) 78 that are not in this batch; no cycle of this run can advance them, so this task cannot be dispatched -- add them to the invocation (e.g. /orchestrate 78,80)'.

The suggester therefore contradicts two things the system already states. `orchestrate-cycle-plan.sh` names adding the predecessor as the remedy, in the blocked reason quoted above. `context/patterns/batch-orchestration-guardrails.md` already rules that batching is the default rather than an optimization, and that an unordered overlap should add the edge and run as a sequence rather than excluding a member. A suggester whose primary output is a width-1 batch on a graph whose dependency-closed set reaches MAX_TASKS is not reporting the backlog truthfully.

WHAT THE FIX MUST ESTABLISH. The suggestion surfaces compute and offer the maximal dependency-closed set as the PRIMARY suggestion whenever the graph is chain-shaped -- capped at MAX_TASKS, and ordered so that a predecessor always precedes its dependents in the rendered `/orchestrate` line. Dependency-closed means every member's `dependencies[]` resolves either to a terminal task or to another member of the same batch. A predecessor MUST NOT be dropped from the set merely because a live session currently holds it: a transient lock defers that one task for a cycle, which the engine already handles, and it never makes the batch itself wrong. The ready-now pool stays available as a distinct, labelled rendering rather than becoming the only answer.

SCOPE DECIDED BY THE OWNER: the suggestion surfaces only. `/orchestrate`'s own admission in `orchestrate-cycle-plan.sh` is explicitly OUT OF SCOPE and is not to be changed -- an explicit invocation that omits a predecessor must keep refusing with the blocked reason it already gives, rather than silently widening a batch the user typed. This task changes what is SUGGESTED, never what an explicit invocation means.

SURFACES, all in the core extension source store (`agent-system/extensions/core/`), never the deployed `.claude/` mirror: `scripts/orchestrate-suggest-next-batch.sh` (Mode A's candidate walk and its selection-doctrine rendering); `scripts/lib/task-readiness-lib.sh` (`READY_PRIORITY_RANK` and the shared readiness predicate -- note both `/next` and the conclusion stage's Step 7 consume this, and `lint/lint-roadmap-batch-proposals.sh` findings (g) and (h) already derive readiness and dependency-closure from `task_ids` against `active_projects[].status`/`.dependencies`, so reuse that derivation rather than writing a second copy); `skills/skill-next/SKILL.md`; `commands/next.md`; and the selection-doctrine text in `context/patterns/batch-orchestration-guardrails.md`.

DONE WHEN: on a chain-shaped graph the suggester's primary rendering is the dependency-closed sequence batch, predecessors first, capped at MAX_TASKS; a predecessor held by a live session is still included; the ready-now pool remains available as its own labelled option; `/next` and the conclusion stage's Step 7 agree because they share one derivation rather than two; `commands/next.md`, `skills/skill-next/SKILL.md` and `batch-orchestration-guardrails.md` state the new doctrine; the existing suggester and readiness test suites pass with assertions updated to the new contract where they encoded the old one; and `bash .claude/scripts/verify-deploy.sh` is no worse than its pre-change baseline, which must be measured and recorded before any edit.

---

### 924. Next-batch surfaces lead with the milestone's aim and the widest batch serving it
- **Status**: [PARTIAL]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 919
- **Plan**: [924_next_batch_surfaces_lead_with_milestone_aim/plans/01_next-batch-aim-led-render.md]

**Description**: Make both next-batch surfaces open with what the next milestone is actually for, then offer the largest batch of ready tasks that serves it.

EFFICIENCY CLASS: (d) operator-facing output quality -- every `/next` invocation and every `/orchestrate` conclusion pays it.

WHY. `roadmap_milestones[].aim` already holds motivated prose: M12's reads "Make a green battery informative: clear the standing verify-deploy reds, settle the suites the cost probe indicts, repair the enforcement that silently never runs, and make narrowing resolve to a suite set the edit actually touched." `orchestrate-suggest-next-batch.sh` never reads the field -- a `grep` for `aim` in its 1746 lines returns only unrelated prose. What the operator sees instead is authored-batch skip lines, per-task `admit` verdicts, band arithmetic ("narrower than its own size-adjusted target of 7 (band: floor 3, ceiling 7)") and "2 of a possible 3 selection-doctrine option(s)" -- machinery, with no statement of purpose. Observed 2026-12-24: the render led with a 1-task authored batch (M12 batch 3) followed by two unexplained mechanical fallbacks, and the operator could not tell what any of it was for.

EDIT TARGETS (under `agent-system/extensions/core/`): `scripts/orchestrate-suggest-next-batch.sh`, `skills/skill-next/SKILL.md`, `context/patterns/orchestrate-batch-results-template.md`, `commands/next.md`, and the suggester's own suite.

PARTS.
1. Lead with the aim. Both surfaces -- the suggester's Mode A render, and `orchestrate-batch-results-template.md`'s `### Next Batch` block, which `skill-next` and the conclusion stage both consume -- open with the milestone's `aim`, its title and the batch label, then the `/orchestrate` command line. One render shape, defined once and shared, not two copies that can drift.
2. Collapse the diagnostics. Every mechanical detail -- authored-batch skip lines, per-task `admit` verdicts, band arithmetic, selection-doctrine option labels, the ready-candidate tally -- collapses into one compact footer line. No flag is needed to read the default output. Decide where a skipped batch's reason survives; a reason the operator can never reach is not a reason.
3. Widen toward the aim. Selection prefers the widest admissible set of ready tasks serving the rendered milestone's aim. A `file_scope` collision between two members is sequenced by proposing a dependency edge, not by excluding a member and not by falling through to a mechanical option unrelated to the aim. The existing single `--write-edges` approval gate is kept -- this changes what is offered, never how many times the operator is asked.
4. Keep the fallback honest. When no milestone is admissible at all, say so in one sentence naming why, then render the mechanical option. The fallback is the exception path, not the default presentation.

DONE WHEN. `/next` and the conclusion-stage `### Next Batch` block both open with the milestone's aim in prose a reader can act on. Neither prints band arithmetic, selection-doctrine labels, per-task admit verdicts or authored-batch skip lines above the footer. A milestone whose ready members exceed the currently-rendered batch width renders the wider set, with any dependency edge needed to sequence it shown at the one existing approval gate. A run with no admissible milestone states that in one sentence before any mechanical option. Tests cover the aim render, the footer collapse, the widening, and the no-milestone fallback.

RELATED. Task 919 owns keeping milestone batch membership current (terminal members pruned, stale review reset); this task consumes that membership and never repairs it.

Removes: the multi-block mechanical render and its three parallel option sections, replaced by one aim-led block plus a footer line. Net: about -60 lines in the render path, +40 in tests.

---

### 923. Hook and dispatch latency programme
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 918
- **Plan**: [923_hook_and_dispatch_latency_programme/plans/01_hook-dispatch-latency-programme.md]
- **Summary**: [923_hook_and_dispatch_latency_programme/summaries/01_hook-dispatch-latency-programme-summary.md]

**Description**: Rank and land the agent system's remaining latency reductions, starting from the per-Bash-call hook chain and the measured cross-repo transcript record. Consumes the ranked scout list that `move_task_number_check_off_edits_and_speed_up_agent_system` produces and is explicitly asked to defer: that task's own Part 4 says to land the small, safe speed-ups there and propose each large one as a follow-up. This is that follow-up.

EFFICIENCY CLASS: (c) recurring per-Bash-call and per-dispatch cost. This task IS the measurement; it owes before-and-after figures by construction.

MEASURED INPUT, 2026-12-24, across 1,144 session transcripts under `~/.claude/projects/` from the 7 days to that date, spanning roughly 20 actively-worked repositories. Hook-event occurrences, unique by recorded invocation: `PostToolUse:Bash` 146,994; `PostToolUse:Edit` 17,007; `PreToolUse:Bash` 9,732; `PostToolUse:Write` 9,258; `Stop` 8,931; `UserPromptSubmit` 2,719; `SubagentStop` 1,746; `PreToolUse:Write` 913; `PreToolUse:Edit` 477; `SessionStart` variants 1,160. Re-derive every figure before acting [CARRIED-UNVERIFIED].

THE ASYMMETRY THAT MATTERS. `PostToolUse:Bash` outnumbers `PostToolUse:Edit` by roughly 8.6 to 1, so the per-Bash chain is the dominant steady-state hook cost, while the per-edit path's measured damage came from a timeout rather than frequency. Part of the discrepancy between the Pre- and PostToolUse:Bash counts is likely a recording artifact of how each hook's result is written to the transcript; establish what one occurrence actually counts before deriving any total from it, and state the counting rule used.

ZERO TIMEOUTS, MEASURED. Every hook registration in the deployed `settings.json` -- 2 SessionStart groups, 1 Notification, 5 PreToolUse, 1 UserPromptSubmit, 1 SubagentStop, 1 Stop, 3 PostToolUse -- carries no `timeout` field and inherits the 600 s default. `PreToolUse:Bash` alone fires an eight-hook chain. NOTE: setting those timeouts is already owed by `move_task_number_check_off_edits_and_speed_up_agent_system` Part 2; do not re-land it here. Verify it landed, and treat a gap as that task's to close.

CANDIDATE TARGETS, none pre-approved, each to be judged on measured cost against measured risk.
1. The per-Bash chain itself: whether each of the two PostToolUse and eight PreToolUse hooks must run on every Bash call, or can be narrowed by command shape so the common case short-circuits early. A guard that only matters for a `git`, `gh` or solver command need not parse every `ls`.
2. Whether several same-event hooks can share one process rather than paying shell startup each.
3. `/orchestrate` cycle planning and postflight, dispatch-file composition, redeploy and verification: where the wall clock goes per cycle.
4. Serial steps in the cycle that could run concurrently without weakening a gate.
5. The dispatch watchdog's alert file, which nothing reads until postflight, so a stalled dispatch waits for a person to notice. Already named as a lead by the task above; landing a reader is a candidate here.

HARD CONSTRAINT. Reliability is not traded for speed. Every landed change records before-and-after timings AND a check that the affected guard's verdicts are unchanged on a fixture that previously tripped it. A guard whose coverage would narrow is not landed, however cheap the saving: narrowing by command shape is admissible only where the guard provably cannot fire for the excluded shapes, shown by a test, not by argument.

DONE WHEN.
1. The ranked list is recorded, each entry carrying measured cost, estimated saving and a risk note, ordered by saving against risk.
2. Every change landed here records before-and-after timings and an unchanged-verdict check on a previously-tripping fixture.
3. Anything judged too large or too risky to land here is written up with its measurement, for the user to decide on, rather than silently dropped.
4. No guard's coverage is narrower after this task than before, demonstrated per touched guard.

---

### 922. Reduce eager context surface
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Plan**: [922_reduce_eager_context_surface/plans/01_reduce-eager-context-surface.md]
- **Summary**: [922_reduce_eager_context_surface/summaries/01_reduce-eager-context-surface-summary.md]

**Description**: Cut the eager-context surface back under its own gate baseline, which it currently exceeds. Every session and every dispatched subagent pays this surface before reading a single task file.

EFFICIENCY CLASS: (c) recurring per-dispatch cost. This task IS the measurement; it owes before-and-after figures by construction.

THE OVERAGE, MEASURED 2026-12-24 via `REPO_ROOT=$(pwd) bash .claude/scripts/measure-eager-context.sh --check`. Total 86,915 B, about 21,728 tokens. `orchestrator-context-budget.json` records `eager_load.baseline_bytes` 82,900 with a last clean measurement of 82,871 B on 2026-12-22, so the surface is roughly 4,015 B over a baseline that `ORCHESTRATOR_BUDGET_GATE_MODE` holds in `hard` mode. Re-derive every figure here before acting [CARRIED-UNVERIFIED].

COMPOSITION AT THAT MEASUREMENT. Assembled `.claude/CLAUDE.md` 42,990 B; eager rules 40,943 B; repo `CLAUDE.md` 2,982 B; resolved @-imports 0 B. Largest eager rules: `git-workflow.md` 11,507 B, `pr-prohibition.md` 7,101 B, `state-management.md` 5,204 B, `error-handling.md` 4,333 B, `artifact-formats.md` 3,754 B.

ATTRIBUTED CAUSE. A completing dispatch recorded the overage as jointly caused by a new `CLAUDE.md` section for the logos extension and a concurrent sibling's `nix` extension load in the same batch cycle -- a cross-task effect neither task owned alone, which is why it needs its own record. Confirm the attribution against `git log` over the merge sources before accepting it.

EDIT TARGET. `agent-system/extensions/core/rules/`, the extensions' `merge-sources/claudemd.md` files, and `agent-system/extensions/core/context/config/orchestrator-context-budget.json`. Source store only; never hand-author under `.claude/**`.

THE STANDING PATTERN TO BREAK. The archive holds repeated passes at this same surface that each ended by moving the number rather than the content: `rebaseline_or_reduce_eager_context_budget`, `restore_eager_context_budget`, `resolve_gate20_eager_load_budget_overage`, `gate20_eager_load_budget_over_baseline`, `clear_orchestrator_context_budget_gate`. `orchestrator-context-budget.json`'s own comment already states that `baseline_bytes` is a regression ceiling and not a rolling target. Raising it is therefore NOT an admissible remedy here, and the task is refused rather than closed if that is the only outcome reached. Reduce the surface, or record a reasoned exclusion naming what could not be moved and why.

WHAT TO DO. Reduce the eager surface to at or below the recorded baseline without losing an enforced rule. Each rule file is auto-loaded by the harness when a touched path matches its own `paths:` frontmatter glob, independently of CLAUDE.md's own list, so content that only applies to a narrow path family belongs behind that glob rather than in the always-on surface. Candidates, each to be judged on its own merits and none pre-approved: relocate detail from the largest rule files behind pointers into `context/standards/*-narrative.md` files that already exist for several of them; narrow a rule's `paths:` glob where its content is genuinely path-specific; and fold per-extension CLAUDE.md sections to the pointer shape the literature extension already uses, measuring each extension's own contribution first. Do not delete an enforced rule to make the number; a rule whose enforcement is mechanical (a hook, a lint, a script) may have its restatement trimmed, not its enforcement.

DONE WHEN.
1. `measure-eager-context.sh --check` reports a total at or below `eager_load.baseline_bytes`, with `baseline_bytes` itself unmoved, OR a reasoned exclusion records what could not be moved and why.
2. Before-and-after byte figures are recorded per touched file, and `measured_bytes`/`measured_at` are refreshed.
3. Every rule that was enforced before is still enforced after: name each trimmed rule's enforcement mechanism and show it still fires.
4. `verify-deploy.sh`'s Gate 20 passes in `hard` mode, or its remaining findings are attributed with evidence to something outside this task's scope.

---

### 921. Efficiency criterion for open tasks
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Plan**: [921_efficiency_criterion_for_open_tasks/plans/01_efficiency-criterion-open-tasks.md]
- **Summary**: [921_efficiency_criterion_for_open_tasks/summaries/01_efficiency-criterion-open-tasks-summary.md]

**Description**: Add an efficiency-versus-reliability criterion to every open task, and resolve the three that leave the expensive branch unchosen. The standing aim is to maximize agent-system efficiency without sacrificing reliability. Open tasks were written against reliability alone, so several would land a correctness win at an unmeasured and unbudgeted wall-clock or token cost.

EFFICIENCY CLASS: (a) no runtime cost -- this task edits task descriptions only.

EDIT TARGET. `specs/` only -- task descriptions in `specs/state.json` and `specs/TODO.md`, through the sanctioned writers (`state-write.sh`, `update-task-status.sh`). No source-store file is edited by this task.

CENSUS, MEASURED 2026-12-24. 21 open tasks: 15 not_started, 4 partial, 2 researched. Of those, 6 already name an efficiency, latency, timeout, token or wall-clock concern in their own description; 15 do not.

PART 1, THE GENERAL SWEEP. Give every open task a stated efficiency criterion in the shape its own DONE WHEN already uses, naming which of three classes it falls in: (a) no runtime cost -- prose, docs or tests only; (b) bounded one-off or rare cost -- runs at deploy, at export regeneration, or once per phase commit; (c) recurring per-dispatch, per-edit, per-Bash-call or per-cycle cost, which must record before-and-after timings and a check that its verdicts are unchanged. Class (c) is the only one that owes a measurement. For the 6 tasks that already state such a concern, classify only; do not add a second criterion.

PART 2, THE THREE UNCHOSEN BRANCHES. Three open tasks each name two remedies, one cheap and one expensive, and commit to neither, so whichever the implementing dispatch happens to pick becomes policy by default. Resolve each in the description itself, with its grounds:

- `verify_touched_lean_path_coverage`. A resolver mapping a Lean path to the project's declared `lake build`/`lake test` gate pays a Lake build on every Lean-touching dispatch: `verify-touched.sh` is invoked from `orchestrate-build-dispatch.sh` and `orchestrate-batch-gate.sh`, so this lands on the dispatch path, measured minutes rather than milliseconds. The NO-SUITE-BY-CLASS branch clears the same 15-row owed roster at zero runtime cost. Recommend NO-SUITE-BY-CLASS unless research shows per-path Lean verification is independently owed.
- `cmex10_delimiter_glyph_normalizer`. Of its own three named options, plumbing span fonts into the blocks path, and normalizing at span level in both paths, each make every PDF conversion more expensive; gating on the document font list costs one check per document and pays the full cost only for documents that contain CMEX10. Recommend the font-list gate.
- `jev_decision_model_harness_integration`. Its own DONE WHEN already admits that a verdict of no integration is a success, and the mechanical fix for its motivating miscalibration has already landed. State the efficiency cost it would add -- network, a secret, latency, partial failure, and 282 to 374 input tokens per call, in a script path where no script under `agent-system/extensions/*/scripts/` calls any model API today -- as a factor in that verdict rather than a risk to mitigate.

SCOPE DISCIPLINE. This task revises descriptions. It does not research, plan or implement any revised task, does not change any task's status, and does not create or abandon tasks. Where a revision would change a task's own `file_scope`, record the proposed change in that task's description for its own dispatch to make, rather than widening scope here.

DONE WHEN.
1. Every open task's description states its efficiency class, (a), (b) or (c), and every class (c) task owes before-and-after timings in its own DONE WHEN.
2. The three unchosen branches above are each resolved in the description, with grounds and a named recommendation.
3. `specs/TODO.md` and `specs/state.json` agree, and `validate-state.sh` passes.
4. No file outside `specs/` changed, and no task's status moved.

---

### 920. Stop /orchestrate --dry-run from writing dependency edges to the task list
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Plan**: [920_dry_run_writes_dependency_edge/plans/01_dry-run-no-state-writes.md]
- **Summary**: [920_dry_run_writes_dependency_edge/summaries/01_dry-run-no-state-writes-summary.md]

**Description**: Stop `orchestrate-cycle-plan.sh --dry-run` from writing to the task store.

WHY. `--dry-run` is documented as mutating nothing (`commands/orchestrate.md`, `skill-orchestrate/SKILL.md`), so operators and agents use it to preview a batch. It writes a dependency edge when two tasks in the batch overlap on a file and have no edge. Observed 2026-12-23: a dry run over 533, 815, 877, 898, 906, 907 and 918 logged `AUTO-EDGE` and added 877 to task 918's `dependencies`, with a `serialization` rationale, in the live `specs/state.json`; `TODO.md` and `ROADMAP.md` were regenerated.

CAUSE. `auto_serialization_edge()` calls `update-task-status.sh --depends-on-add` with no `dry_run` check, in the decision section both modes share. The script's other `specs/state.json` writes are meant to be guarded; its comments say so. The suite's dry-run group ("dry-run mutates nothing") uses a single task, so it never reaches a collision.

EDIT TARGETS (under `agent-system/extensions/core/scripts/`): `orchestrate-cycle-plan.sh` and `tests/test-orchestrate-cycle-plan.sh`. Part 3 needs `update-task-status.sh` only if the edge is still written through it.

PARTS.
1. Under `--dry-run`, write nothing and report the edge a live run would add, naming both tasks and the shared path. The live path is unchanged.
2. Check every other write the script can reach under `--dry-run`, directly or through a script it calls, and guard any that is not.
3. The edge write ignores `--state-file`: `update-task-status.sh` always writes `$PROJECT_ROOT/specs/state.json` and takes no other path, so a run pointed at another state file writes to the live one. Make the edge write follow the path the run was given.

DONE WHEN. A failing-first case runs `--dry-run` over two unordered tasks that share a file and shows the `specs/` tree byte-identical before and after, with the proposed edge in the report. A live run over the same pair still adds the edge. The suite passes.

Removes: nothing; the defect is a missing guard, so no removal answers it. Net: +40 lines.

---

### 919. Repair a milestone's stale state at the write layer: a merged review that outlived its work, and batch members that already finished
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 593, Task 798
- **Plan**: [919_reset_stale_milestone_review_when_work_is_added/plans/01_reset-stale-milestone-review.md]
- **Summary**: [919_reset_stale_milestone_review_when_work_is_added/summaries/01_reset-stale-milestone-review-summary.md]

**Description**: A milestone that gains work after its slice merged keeps `review.state = "merged"`, so it silently disappears from `specs/ROADMAP.md` and is never offered for slicing again. Reset the stale review when a merged milestone is reopened or gains a member.

EFFICIENCY CLASS: (c) recurring cost -- runs in every `state-write.sh` locked transform.

CAUSE. `slice-series.sh`'s reconcile closes a landed milestone and writes `review = {"state": "merged"}`. Nothing clears that when `progress.status` later goes `closed` -> `active` or a task joins `batches[].task_ids`. Two readers then trust the old value: `roadmap-integration.sh` omits any milestone that is complete and `merged`, and `milestone-review-handoff.sh` acts only when the state is `none`.

SECOND CAUSE. `roadmap_milestones[].batches[].task_ids` keeps a member after that task reaches a terminal status. `orchestrate-suggest-next-batch.sh` then finds every member of the batch not ready, skips the whole batch, and falls through to a mechanical option. `lint-roadmap-batch-proposals.sh` detects the condition and only reports it -- "roadmap authoring should drop them" -- leaving the repair to a hand-run `/roadmap`. Observed 2026-12-24: regeneration ran three times in one session and authored batches 1 and 2 still listed completed tasks 877, 907 and 898; both rendered as "skipped (every member not ready)".

EVIDENCE. In a consumer repository two merged milestones were reopened, each with one added member that was already completed. Being complete at once, neither ever rendered as active, and both were missing from the regenerated roadmap. Deleting `.review` by hand restored both as "completed, ready to slice".

WHAT TO CHANGE.
- `state-write.sh`: every sanctioned writer passes through it (member adds in `commands/task.md`, `meta-builder-agent.md`, `skill-fix-it` and `skill-spawn`; reopening by `roadmap-agent` or a direct call). Inside the existing locked transform, compare each milestone before and after. If its review was `merged` before and it was reopened or gained a member, drop the carried-over `review` and print one line naming the milestone. The SAME before/after milestone comparison also drops any member whose status is `completed`, `abandoned` or `expanded` from `batches[].task_ids`, printing one line naming the milestone and the dropped members -- the same reporting convention the review reset already uses. Siting the prune in the locked transform, rather than at regeneration time, is deliberate: it repairs the stored batch so every reader gets a correct one, instead of each reader re-deriving it, and it keeps a single writer deciding what a batch contains. Leave the rest of the store untouched. The planner may choose another single shared point, but not per-caller resets.
- `lint/lint-roadmap-batch-proposals.sh`: its terminal-member finding becomes a check that the prune ran, not the only line of defence.
- `validate-state.sh`: warn when a milestone has `progress.status` `active` and `review.state` `merged`, to catch stores already in this state.
- `roadmap-agent.md`: it says to write `review` only on an explicit instruction. State that the write layer performs this one reset, so the agent neither does it by hand nor restores the old value.
- `roadmap-format.md`: record the reset beside the rule that omits merged milestones.

DOES NOT CHANGE. Omitting a merged, unchanged milestone is correct and stays. The slice close itself, which removes nothing and adds no member, must not trigger the reset. Goal-level `review` is a once-only marker and is out of scope. States other than `merged` are left alone. Pruning never deletes a batch's authored identity or its label, and never reorders surviving members.

DONE WHEN. Reopening a merged milestone, or adding a member to it, makes it render in `ROADMAP.md` and become eligible for a new review handoff with no hand edit, including when the added member is already completed; an unchanged merged milestone stays omitted; `slice-series.sh` closing a milestone still leaves it `merged`; the validator warns on the stale combination; tests cover each case. A `state-write.sh` transform that takes a task to a terminal status leaves no terminal member in any authored batch; a batch emptied entirely by pruning is visibly accounted for rather than silently skipped; the lint reports zero terminal-member findings on a freshly written store; tests cover a partly-terminal batch, a wholly-terminal batch, and a batch with no terminal members. Before-and-after timings of a write touching no milestone are recorded, with verdicts unchanged.

Removes: the hand edit of `.review` after every reopen, and the hand-run `/roadmap` that clears terminal batch members the lint only reports. Net: about +140 lines, mostly tests.

---

### 918. Move the task-number check off every edit, and speed up the agent system without losing checks
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 877
- **Research**: [918_move_task_number_check_off_edits_and_speed_up_agent_system/reports/01_task-ref-check-and-hook-timeouts.md]
- **Plan**: [918_move_task_number_check_off_edits_and_speed_up_agent_system/plans/01_commit-time-citation-and-hook-timeouts.md]
- **Summary**: [918_move_task_number_check_off_edits_and_speed_up_agent_system/summaries/01_commit-time-citation-and-hook-timeouts-summary.md]

**Description**: Move the task-number citation check off every edit, bound the cost of every other hook, and find and land further speed-ups to the agent system. Each check still catches what it catches today.

EFFICIENCY CLASS: (c) recurring per-edit and per-Bash-call cost -- DONE WHEN already owes the timings and the unchanged-verdicts check.

WHY. The user wants the agent system as fast and efficient as possible without reducing its performance or functionality, and does not want `validate-no-task-references.sh` run before every edit if it is inefficient and liable to error. Its Edit path located the edited text with bash pattern-removal expansions, quadratic in file length. On a 5.7 MB file it outlived the 600 s default hook timeout, and a timed-out PreToolUse hook lets the edit through, so the file was never checked. Measured from the session transcripts of the 7 days to 2026-12-23, unique by tool call: 70 edits timed out, 11.7 hours of waiting, all in one consumer repository. Commit c4f269a27, a stopgap, made the search linear (about 2 s on that file, same verdicts).

EDIT TARGETS (under `agent-system/extensions/core/`): `hooks/`, `root-files/settings.json`, `scripts/check-task-references.sh`, `scripts/lib/task-reference-patterns.sh`, `scripts/git-commit-scoped.sh` and the hook's and the lint's suites.

PARTS.
1. Citation check. Move enforcement to commit time, scanning only added lines through the shared pattern library, and drop the per-edit registration. Cover commits that do not go through `git-commit-scoped.sh`. Keep a per-edit check only if measurement shows a negligible cost at any file size. Give `validate-no-record-versioning.sh` the same decision.
2. Every other hook. Set an explicit timeout on each registration (most core ones have none, so they inherit 600 s). Test each file-reading hook on a multi-megabyte file. Make a timeout visible to the operator.
3. Scout. Measure where agent wall-clock and tokens go: hooks, `/orchestrate` cycle planning and postflight, dispatch-file and context size, redeploy and verification, serial steps that could run together. Rank by time saved against risk. First leads, median per call: after every Bash call `record-stash-provenance.sh` takes 65 ms and `detect-noop-bash.sh` 44 ms; seven more hooks run before it, 19 to 140 ms each. Also: the dispatch watchdog's alert is a file nothing reads until postflight, so a stalled dispatch waits for a person to notice.
4. Land the small, safe speed-ups here. Propose each large one to the user as a follow-up task.

RELATED. Tasks 877 and 898 own the suite battery and load-aware gate verdicts; leave those to them.

DONE WHEN. No per-edit citation hook runs, or a recorded measurement justifies keeping one. A citation in any file, a multi-megabyte one included, is refused before it lands. Every hook registration has a timeout and a timeout is reported. Each landed speed-up records before and after timings and a check that its verdicts are unchanged. The ranked scout list is in the report.

Removes: the per-edit citation hook registration and its edit-reconstruction code. Net: -50 lines.

---

### 917. Landing verification exempts specs-only work in a gitignored-specs repository, overturning the recorded no-exemption ruling
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: in-session-clearable consent gates
- **Dependencies**: Task 798, Task 877, Task 896, Task 916, Task 918
- **Plan**: [917_landing_verification_recognizes_the_gitignored_specs_posture/plans/01_v2-exemption-ignored-specs.md]
- **Summary**: [917_landing_verification_recognizes_the_gitignored_specs_posture/summaries/01_v2-exemption-ignored-specs-summary.md]

**Description**: `agent-system/extensions/core/scripts/task-landing-verify.sh` requires a non-merge commit whose subject starts `task <N>:` or `task <N> phase ` on the integration branch, made at or after the task's own `created` timestamp (check V2). In a repository whose `specs/` tree is wholly gitignored, a task whose entire deliverable lies under `specs/` can never produce such a commit, so V2 is structurally unsatisfiable and refuses every task of that shape. Give V2 a narrow, recorded exemption for that case.

EFFICIENCY CLASS: (c) recurring per-dispatch cost -- `task-landing-verify.sh` runs on every finalizing `postflight implement` write, and moving the metadata parse ahead of V2 touches every task's path.

THIS TASK OVERTURNS A RECORDED RULING, DELIBERATELY. `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md`, section "Ignore Posture for `specs/`", currently says V2 "is not granted an exemption or a fallback attribution witness for this case", and its "Reversing the opt-in" paragraph records a checker-side exemption as "considered and rejected". Task 803 made that ruling, and archived task 764 carries a note saying the V2 half must not be revived from its own description. The repository owner chose on 2026-12-23 to overturn it. An agent working this task must not stop on, or route back to, the earlier ruling: this description is the later owner decision and governs. The archived records of 764 and 803 stay as they are.

WHY THE RULING IS OVERTURNED (rationale drafted for the owner; the planner may sharpen it). The ruling gave two costs that only tracking `specs/` removes: the task ledger exists on one disk only, and artifacts under an ignored tree cannot be cited from tracked documents. Both costs are real, and both follow from the ignore posture itself. Refusing the completion write removes neither: the ledger is exactly as undurable with the task held at `implementing` as with it `completed`. What the refusal adds is a finished task that cannot close, so the operator overrides the gate by hand each time, which trains the operator to override a gate that matters elsewhere. The documented remedy (untrack the ignore rule, commit the task's `specs/` files, optionally re-ignore) puts task state onto a branch that the repository's owner chose to keep it off. The durability warning belongs where the posture is chosen, and stays there.

VERIFIED EVIDENCE, two occurrences in one consumer repository that ignores `/specs` through `.git/info/exclude` (not `.gitignore`). In each, the plan's phases were all closed, the tree was clean, every reported path was under the ignored `specs/` tree, and V2 refused with exit 11 (surfaced as exit 7 by `update-task-status.sh`). The second task needed two `/please` grants and an operator-run `UPDATE_TASK_STATUS_ALLOW_DIRECT=1` command to close. The number of grants is task 916's subject, not this task's.

WHAT TO BUILD.
1. In `task-landing-verify.sh`, when V2 finds no attributed commit, pass by exemption only if ALL of these hold: the specs tree is ignored according to the existing `specs_tree_is_gitignored` predicate in `scripts/lib/specs-ignore-lib.sh`; the return metadata reports a non-empty `modified_files` list; and every reported path is under `specs/`. Missing or unparseable metadata, an empty list, any path outside `specs/`, or an indeterminate ignore answer keeps today's refusal. Call the existing predicate; do not write a second detection. It uses `git check-ignore`, so it covers `.git/info/exclude` as well as `.gitignore`.
2. Report it distinctly from an ordinary pass, following the V4 exemption's precedent: a `LANDING-EXEMPT ... [V2 attribution]` line and a disposition with its reason on the landing proof. An exempt task has no end commit, so the plan must settle what `end_commit`, the idempotence check and `--print-body` do in that case.
3. Rewrite the two paragraphs of `orchestrator-runtime-files.md` named above to state the exemption, its exact conditions and the reason. Keep the durability warning, and keep reversing the opt-in as the recommended route when durability or citability matters. Follow `no-record-versioning-in-deliverables`: state the current design, and use the permitted dated amendment note if the change of decision needs recording.
4. Add the new consumer to the consumer list in `specs-ignore-lib.sh`'s header. That file is in open task 877's `file_scope`, so it is left out of this task's declared scope; widen the scope at dispatch if 877 is not in flight, or order the two.

TWO DESIGN HAZARDS THE PLAN MUST ADDRESS.
- The script's header says reported paths "can only add a refusal; they never establish that work landed". The exemption makes the reported list part of a pass, so that sentence must be amended knowingly, and the plan must say what stops an under-reported source edit from slipping through. Weigh corroboration such as checking the working tree for uncommitted changes outside `specs/`, against false refusals caused by another task's edits in a shared tree.
- A task's declared `file_scope` cannot serve as the test. The second task above declared 64 source paths because it was attributing them to milestones, and modified none of them.
Note also that V2 runs before the script reads the metadata file, so that parsing has to move or be repeated.

CONSTRAINT THAT DOES NOT MOVE: wherever landing can be observed, the check is exactly as strict as today. A repository that tracks `specs/`, or a task that touched anything outside `specs/`, is still refused when its commit is absent. `git-commit-scoped.sh`'s own ignored-path handling (V13) is the precedent and needs no behaviour change.

DONE WHEN:
- a task whose reported changes are all under a wholly ignored `specs/` tree completes with no landing refusal, grant or override, and its pass is recorded as an exemption;
- `scripts/tests/test-task-landing-verify.sh` covers that pass for both `.gitignore` and `.git/info/exclude`, and covers continued refusal for: `specs/` tracked with no commit; `specs/` ignored but a reported path outside it; and missing metadata or an empty list;
- `orchestrator-runtime-files.md` no longer says the exemption is withheld or rejected, and no other source-store file contradicts the new rule.
- before-and-after timings of `task-landing-verify.sh` on a task whose V2 commit exists are recorded, with a check that its verdicts are unchanged wherever landing can be observed.

---

### 916. Make the completion-consent path clearable in-session: /please executes the task-status class, and one grant covers one invocation
- **Status**: [PARTIAL]
- **Task Type**: meta
- **Topic**: in-session-clearable consent gates
- **Dependencies**: Task 798, Task 896, Task 930
- **Plan**: [916_make_the_completion_consent_path_clearable_in_session/plans/01_clearable-completion-consent-path.md]
- **Summary**: [916_make_the_completion_consent_path_clearable_in_session/summaries/01_clearable-completion-consent-path-summary.md]

**Description**: Two defects make a `task_status_write` grant unusable without a terminal, and together they form a loop with no exit. Both were observed live while completing a task in a consumer repository.

EFFICIENCY CLASS: (c) recurring per-dispatch cost -- `update-task-status.sh` runs at every preflight and postflight and `please-grant.sh` on every user prompt; the refusal-message remedy alone costs nothing at runtime.

DEFECT 1 — the dead-end gate. `agent-system/extensions/git/commands/please.md` carries a section titled "Non-Git Open Form (`task-status`): No Execution From This Command", which states that `/please` never executes anything for the `task_status_write` class, so the user must run the bound invocation by hand in a terminal. Every other `/please` class executes the authorized action for the user after one `AskUserQuestion`. The stated rationale is that executing it would widen the command's `allowed-tools` to cover `update-task-status.sh`; weigh that against the fact that the user is already approving that exact argv interactively through `AskUserQuestion` before anything runs. The grant is already argv-exact and single-use, so the approval surface does not widen by executing what was just approved.

DEFECT 2 — one single-use grant cannot clear two gates. For a finalizing `postflight <N> implement` write, `agent-system/extensions/core/scripts/update-task-status.sh` calls `pg_grant_consume_argv` at BOTH PHASE 0.4 (the lead-call gate) and PHASE 0.6 (the landing gate). That function deletes the grant on use. A caller that does not carry `UPDATE_TASK_STATUS_LEAD_CALL=1` therefore spends the grant at PHASE 0.4, arrives at PHASE 0.6 with nothing, and no state write happens. PHASE 0.4's own refusal text then directs the human to mint another grant via `/please`, which reproduces the identical failure indefinitely.

VERIFIED EVIDENCE, not inference: after one such attempt, `specs/.push-grant/.pending-audit.jsonl` recorded exactly one `push_grant_consumed` line for the exact argv while the task remained at status `implementing`. The escape found by hand was to re-mint and re-run with `UPDATE_TASK_STATUS_LEAD_CALL=1`, so PHASE 0.4 was satisfied cooperatively and the grant survived to be consumed at PHASE 0.6 (landing refusal exit 11 overridden, not suppressed). PHASE 0.4's comment block documents that cooperative signal, but its refusal MESSAGE never mentions it — it names only the `/please` route that cannot work and the operator-only `UPDATE_TASK_STATUS_ALLOW_DIRECT` hatch an agent must not set.

Candidate approaches for the planner to weigh, not a prescription: make one grant cover a whole invocation rather than one gate (consume-once, check-many within a single process); or have PHASE 0.4 defer consumption to PHASE 0.6 so only the gate that actually needs the grant spends it; or have PHASE 0.4's refusal message name the cooperative signal as the first remedy.

CONSTRAINT THAT DOES NOT MOVE: do not weaken what these gates protect. PHASE 0.4 exists to stop a dispatched implementer from completing a task mid-flight with phases still open, and that purpose stays exactly as it is. This task changes the approval PATH so it is clearable in-session, never the existence of the approval. `UPDATE_TASK_STATUS_ALLOW_DIRECT` stays operator-only.

DONE WHEN: a user who types `/please task-status <invocation>` and approves once at the `AskUserQuestion` sees the status transition complete, with no terminal command of their own; and a single minted grant survives whatever gate sequence a finalizing `postflight implement` write traverses, demonstrated by a test that mints one grant and reaches the state write. Where the gate sequence or the grant hook changes, before-and-after timings of each are recorded, with a check that their verdicts are unchanged: every existing refusal still refuses.

DEFECT 3 — the hold-lift path compounds Defect 1, measured live 2026-12-24. Lifting a `[HOLD]`
is itself free: `preflight <N> unhold <session_id>` carries no grant requirement and restores
`prior_status` without consulting PHASE 0.4. The dead end arrives one step later, because a held
implement-phase task restores to `implementing`, and the write that finishes it is exactly the
finalizing `postflight <N> implement` the two defects above already block. So an operator who
only wants to retire a held task whose work is fully landed must clear a consent gate that was
designed to stop a dispatched implementer from completing a task mid-flight — a case that cannot
arise here, since the hold is being lifted precisely because the phases are closed. The status
model's own claim in CLAUDE.md, that resuming a held task costs "at most one interactive
acceptance ... never a hand-run script", holds for ADMITTING one dispatch
(`orchestrate-admit-held-task.sh` is the interactive path) and has no counterpart for LIFTING.
That asymmetry, not the gate's existence, is the defect.

A FOURTH REMEDY THE REFUSAL MESSAGE DOES NOT NAME, verified end to end. PHASE 0.4's refusal text
names three routes: the `/please task-status` mint (unusable per Defect 1, and self-defeating per
Defect 2), the operator-only `UPDATE_TASK_STATUS_ALLOW_DIRECT=1` hatch (which an agent must not
set), and the `preflight ... --file-scope-add` no-transition call (which performs no completion).
It omits `reconcile-task-status.sh <N> <session_id>`, which is itself one of the enumerated
legitimate lead-side issuers and sets the cooperative signal at its own call sites. Measured on a
real stuck task: with status `implementing`, 5 of 5 phases closed and the work committed, a direct
`postflight <N> implement` refused at PHASE 0.4, while `reconcile-task-status.sh <N> <session_id>`
promoted `implementing -> completed` cleanly, having first verified phase accounting (5/5 closed),
the deploy-overlap check, and the landing proof (2 commits, 3 paths) before writing. No hatch, no
laundered signal, no grant.

PRECONDITION, stated so this remedy is not overclaimed: that promotion fired because a summary
artifact existed for the task — reconcile's own trigger is "status=implementing but summary
exists, replaying postflight". A task with phases closed but no summary written is not reached by
this route, so naming it in the refusal message must carry that precondition with it. Adding this
one line to PHASE 0.4's refusal text is the cheapest candidate on this task's list: it changes no
mechanism, weakens no gate, and converts the message from naming only routes that cannot work to
naming one that does.

---

### 915. Resolve /slice's target automatically; stack only on declared edges
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: slice target auto-resolution and dependency-minimal stacking
- **Dependencies**: Task 913, Task 914
- **Plan**: [915_slice_auto_target_and_declared_edge_stacking/plans/01_auto-target-declared-edges.md]
- **Summary**: [915_slice_auto_target_and_declared_edge_stacking/summaries/01_auto-target-declared-edges-summary.md]

**Description**: /slice STEP 2 asks "Choose Target" on every invocation, and STEP 4's drafter declares depends_on naming the immediately-preceding slice unconditionally. Both contradict the operator's standing answer, retyped into free entry every run: resolve the target without asking, and stack only where a slice genuinely builds on an earlier one.

Edit target: agent-system/extensions/git/commands/slice.md. Read-only: that extension's scripts/slice-series.sh -- its check codes and the proposal table's `depends on` column already admit independent slices, so it needs no change.

(1) STEP 2 AUTO-RESOLUTION. STEP 2 builds its candidate set from three live sources plus free entry and always asks. Make the question conditional: when NO in-flight series matches this work ref and exactly one candidate is admissible (ancestor of the work ref, non-empty difference), print the resolved target line and continue without asking -- the same suppression STEP 2 already grants an unambiguous free-text description. Keep asking when an in-flight unmerged series for this work ref exists (the one genuinely ambiguous case), when two or more fresh candidates are admissible, or when none is.

(2) DEPENDENCY-MINIMAL STACKING. Both drafter branches -- milestone-grain ("Declare exactly one slice per included milestone") and goal-grain ("one slice per returned group") -- declare depends_on naming only the immediately preceding slice or group. Replace that with: declare an edge from B to A only when a member task of B's milestone carries a recorded dependency edge on a member task of A's milestone, or the milestone/goal layer declares that order. Otherwise no edge, and the slice opens against the target. The grain stays declared, never judged at draft time, matching the command's existing "no directory-structure heuristic, no regrouping by what reviews well together" rule; a textual content-reference heuristic was considered and rejected against it.

Carry the consequences through the same file: STEP 4's claim that depends_on_unknown and depends_on_cycle are "impossible by construction" because the drafter declares at most one edge per slice no longer holds, since a declared order can give a slice several predecessors -- restate what still bounds those codes. STEP 5's retarget accounting ("a ten-slice dependent chain therefore costs up to nine retargets") is the cost this removes; state the new shape. Commit-cut slices already declare no edges -- leave that branch alone.

Done when: a /slice run on an unambiguous work ref prints its resolved target and proposes with no question asked, and the proposal table shows `-` under `depends on` for every slice whose milestone members declare no edge.

Removes: one unconditional prompt per run, and the blind linear chain that forces up to n-1 retargets per series. Net: roughly +25 lines in slice.md -- the conditional and the edge rule, against the unconditional-chain text and the retarget-cost paragraph they invalidate.

---

### 914. Give /slice plan files a post-merge lifecycle and separate not-yet-ready milestone content from defects
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 913
- **Plan**: [914_slice_plan_post_merge_lifecycle_and_defect_vocab/plans/01_plan-lifecycle-defect-vocab.md]
- **Summary**: [914_slice_plan_post_merge_lifecycle_and_defect_vocab/summaries/01_lifecycle-defect-vocab-summary.md]

**Description**: Five of twelve measured /slice defects, the ones needing a design decision rather than a text correction: a plan file and its series_id have no lifecycle once the series merges, and not-yet-ready milestone content is reported as a defect. Measured over three /slice runs on integration/work cutting milestone M21; about half the session's wasted effort traces to items 1-3.

Edit targets: agent-system/extensions/git/commands/slice.md and scripts/slice-series.sh, both in that extension.

PLAN LIFECYCLE AFTER A MERGE
(1) STEP 4's plan lookup matches on (work_ref.name, target.remote, target.branch) alone, never content. A plan whose two slices were both state=merged, and whose declared paths all already existed on the target, matched and became the mandated candidate ("the matched document IS the candidate document"), making the one ready milestone unreachable. Nothing retires a plan when its series merges. Wants a retirement path, a predicate excluding an all-landed plan, or a lookup saying so.
(2) The refusal named the wrong fact: "target_not_ancestor", computed against the plan's pinned work_ref.commit (a dead draft tip), not the live tip. The real problem was that its content had already landed. The printed remedy, re-run with --plan, cost a second invocation.
(3) reconcile printed "RECONCILE nothing stale" all three times over exactly this: a fully merged series whose live plan file still sat in the lookup path.
(8) Because a --plan re-run "overwrites the same path it was read from", M21's content now lives under a series_id naming M14-M16, in both .slice-plans/ and specs/.orchestration/slices/. There is no rename, retire, or new-id path. Either allow re-identification when every slice of the matched plan is merged, or make series_id carry no more than (work ref, target). Related: the durable document held landing_mode "stack" though Usage says it is always "squash".

DEFECT VOCABULARY
(9) 15 paths were reported as "attributable to no task" and armed trigger (B)'s prep-task offer. They belonged to the 14 other open milestones whose members are not terminal yet -- the ordinary state of a mature integration branch, so a prep task was wrong. Separate "claimed by a declared but not-yet-ready milestone" from "claimed by nothing at all", count them apart, and let only the genuinely unclaimed set arm trigger (B).

DONE WHEN: an all-merged plan can no longer hijack a fresh cut and the route out is named at the refusal rather than needing a second invocation; reconcile reports that state; series_id is re-identifiable or content-independent; and the proposal table separates not-yet-ready milestone content from genuinely unclaimed content, trigger (B) armed only by the latter.

Removes: one whole failure mode (a merged plan hijacking the next cut) and its two-invocation workaround, plus a misleading defect count and the wrong remedy it offered. Net: about +30 lines across the two files -- the lifecycle rule is new text whose absence is the defect.

---

### 913. Correct /slice command text against its own scripts and cut per-invocation cost
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Plan**: [913_correct_slice_command_text_against_its_scripts/plans/01_correct-slice-command-text.md]
- **Summary**: [913_correct_slice_command_text_against_its_scripts/summaries/01_correct-slice-command-text-summary.md]

**Description**: Seven of twelve measured /slice defects: correct commands/slice.md against the scripts it drives, and cut what one invocation re-pays. Measured over three /slice runs on integration/work (631 commits ahead of origin/main; 703 files, 110,422 insertions) cutting milestone M21.

Edit target: agent-system/extensions/git/commands/slice.md. Read-only: that extension's scripts/slice-series.sh, core's scripts/lib/milestone-maturity-lib.sh.

CONTRADICTIONS WITH ITS OWN TOOLS
(4) STEP 5 item 1's append/repair/refusal taxonomy has no arm for an all-merged durable document plus a draft that drops those ids and declares a new one. The text routes that to "Refusal branch ... STOP", but ss_check_locked_slice_paths exempts dropping a merged slice and check returned exit 0 on that candidate. The doc's own later section agrees, so STEP 5 item 1 is the defective text. Add the arm: nothing pushed/open and the draft drops only merged ids -> write and build.
(5) Two wrong check signatures, slice.md:1247 and :1330, both `check <target> ${work_ref} <path>`. The script takes `check <document-path|->`, reading target and work_ref from the document; the written form produced "REFUSED: document_unreadable: no such file: origin/main". Audit every example against the usage block at slice-series.sh:454-459.
(11) The text calls milestone_maturity_evaluate and branches "On ready:"/"On refuse:" as if a verdict returned on stdout. It sets MILESTONE_MATURITY_VERDICT/_CLAUSE/_MESSAGE as globals, printing nothing (milestone-maturity-lib.sh:262-269); the first loop printed fifteen empty verdicts. State the globals at the call site; check goal_maturity_evaluate too.

PER-INVOCATION COST
(6) STEP 2.5 mandates reviewing the whole target..work_ref diff in-command with no subagent. At 703 files that is not performable: the operator improvised an ad hoc heuristic and reported "nothing found" on an undefined basis. Needs a scoping rule, a loud-degrading threshold, or leave to delegate. It re-ran three times over one diff.
(7) The target question was asked all three times with one candidate and no in-flight series. A single-candidate set should print-and-continue, as a free-text match does.
(10) The --plan -> /slice round trip re-ran STEP 1-4 identically, fifteen maturity evaluations and the review pass included.
(12) greenness UNVERIFIABLE printed every invocation and was restated twice, in a repo declaring neither closing_gate nor project_gates. Say it once, or name the declaration that fixes it.

DONE WHEN: every invocation example matches slice-series.sh's usage block; STEP 5 item 1 names the all-merged continuation arm; both maturity call sites state their globals; items 6, 7, 10 and 12 each changed or carry a stated reason to stay.

Removes: four redundant per-invocation surfaces (re-asked single-candidate question, thrice-restated greenness block, duplicated STEP 1-4 pass, unscoped whole-diff review) and two wrong code examples. Net: about -40 lines, the STEP 5 arm adding 10 back.

---

### 912. Cmex10 delimiter glyph normalizer
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: literature
- **Dependencies**: None
- **Research**: [912_cmex10_delimiter_glyph_normalizer/reports/01_cmex10-delimiter-glyph-normalizer.md]
- **Plan**: [912_cmex10_delimiter_glyph_normalizer/plans/01_cmex10-delimiter-glyph-normalizer.md]
- **Summary**: [912_cmex10_delimiter_glyph_normalizer/summaries/01_cmex10-delimiter-glyph-normalizer-summary.md]

**Description**: Normalize CMEX10 extensible-delimiter glyph slots during PDF conversion, so TeX-descended documents stop failing the quality gate on NUL bytes. Measured evidence (Spivak, "Polynomial Functors and Shannon Entropy", EPTCS ACT2022.19): PyMuPDF extracts spans whose font is CMEX10 and whose text is raw glyph indices U+0000, U+0001, U+0010, U+0011 rather than characters. Four slots were rendered to images and read directly: U+0000 and U+0010 are a left parenthesis at display sizes 1 and 2; U+0001 and U+0011 are the matching right parenthesis. A display line reading "(A,B) tensor ( (A1,B1)+(A2,B2) )" extracts with those glyph bytes standing in for the outer parentheses. The quality gate's control_char_count has zero tolerance for NUL, so the document is rejected; three documents were blocked this way in one session (44, 43 and 7 NULs), while a sibling paper with no CMEX10 spans converted and ingested cleanly.

EFFICIENCY CLASS: (b) bounded cost -- once per PDF conversion; under the font-list gate a document with no CMEX10 font pays one check.

OCR is the wrong remedy: these are born-digital PDFs with a good text layer, and rasterizing a 372-page category-theory book would lose far more mathematics than the delimiters it repaired.

Precedent to mirror, not duplicate: scripts/literature_combining_overlay.py already handles the sibling TeX-encoding defect (combining solidus overlays) as a shared module imported by both literature-convert.sh and its own fixture self-test, restricted by an explicit base whitelist. Build the delimiter normalizer the same way.

The full CMEX10 layout is two 16-slot banks, 0x00-0x0F at size 1 and 0x10-0x1F at size 2, each in the order ( ) [ ] floor-left floor-right ceil-left ceil-right { } angle-left angle-right bar doublebar slash backslash; only the four parenthesis slots were verified by rendering, so confirm the remaining 28 against the font before mapping them.

DESIGN POINT, RESOLVED: FONT-LIST GATE. The normalizer must be font-gated, because a control byte means nothing without the font that produced it, and a blanket byte-level substitution would corrupt any document whose control bytes arose some other way. The tier that currently rejects these documents is pymupdf-fallback-toc, which reads page.get_text("blocks") and carries no font information; per-span fonts are available only on the get_text("dict") path used for heading detection. Of the three ways to supply the font, plumbing span fonts into the blocks path and normalizing at span level in both paths each put every conversion on per-span extraction; gating on the document font list costs one check per document, and only a document listing CMEX10 pays for span fonts. Take the font-list gate, and show a document with no CMEX10 font converting byte-for-byte as before. Fall back to span-level normalization, for that document only, if the gate cannot attribute a control byte to its font.

PROPOSED FILE_SCOPE, for this task's own dispatch (none is declared), under `agent-system/extensions/literature/`: `scripts/literature-convert.sh`, the new module beside `scripts/literature_combining_overlay.py`, and `manifest.json`, which lists the scripts.

Verify by reconverting all three blocked documents (arXiv 2312.00990 Niu and Spivak, arXiv 1803.05316 Fong and Spivak, EPTCS ACT2022.19 Spivak) and reading the repaired display-math passages against the rendered PDF, never on the strength of a green gate alone.

Related but separate gate observation, not in scope here: the sentence-boundary-glue check fires on legitimate bibliography text in these same documents, matching arXiv category labels and DOI prefixes under its period-only lowercase-dot-uppercase rule.

---

### 908. Fail fast git credential prompt in agent shells
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [908_fail_fast_git_credential_prompt_in_agent_shells/reports/01_fail-fast-git-credential-prompt.md]
- **Plan**: [908_fail_fast_git_credential_prompt_in_agent_shells/plans/01_fail-fast-git-credential-prompt.md]
- **Summary**: [908_fail_fast_git_credential_prompt_in_agent_shells/summaries/01_fail-fast-git-credential-prompt-summary.md]

**Description**: Make a missing git credential fail loudly in agent shells instead of hanging behind a graphical prompt: add `GIT_TERMINAL_PROMPT=0` and an empty `GIT_ASKPASS` to the `env` block of `agent-system/extensions/core/root-files/settings.json`, so every agent Bash call in every deployed repository inherits them. Motivating incident (lean-agents, 2026-12-20): a merge bumped four private Lake dependency pins; `lake build --no-build` then ran git's lazy promisor fetch over https with no credential helper configured, git fell through to `SSH_ASKPASS` (seahorse ssh-askpass, "Username for 'https://github.com'"), and the non-interactive shell waited on that dialog at zero CPU with no output. The certifier's hold check hung until `timeout` killed it (exit 124), each killed attempt left an orphaned git-fetch/askpass chain behind, and the hang was misdiagnosed as a Lake workspace lock held by `lake serve`. With the two variables set the same command would have failed at once with git's own "could not read Username" error. The machine-level cause is already fixed outside this repository (the home-manager git module now sets `credential.https://github.com.helper` to `gh auth git-credential`); this task is the defence for any machine, host or repository where a helper is absent or the token cannot reach the remote. Verify before landing: (1) that a set-but-empty `GIT_ASKPASS` makes git skip askpass entirely, including the `SSH_ASKPASS` fallback (a reading of git's prompt code, not yet tested), and that a Claude Code settings `env` entry can carry an empty string -- otherwise use a no-op program such as `true`; (2) whether ssh-transport remotes need the analogous guard (`GIT_SSH_COMMAND` with `-oBatchMode=yes`) or are deliberately left alone; (3) that no sanctioned agent flow depends on an interactive git prompt, the authorised-push path above all. Also add one diagnostic line to the lean extension's build-hang guidance: a `lake build` idle at zero CPU with a `git ... fetch` descendant is a credential prompt on a bumped private pin, to be found by listing the process's descendants before suspecting a lock.

---

### 907. Flaky suites under concurrent sweep
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [907_flaky_suites_under_concurrent_sweep/reports/01_concurrent-sweep-fixture-contention.md]
- **Plan**: [907_flaky_suites_under_concurrent_sweep/plans/01_concurrent-sweep-suite-isolation.md]
- **Summary**: [907_flaky_suites_under_concurrent_sweep/summaries/01_concurrent-sweep-suite-isolation-summary.md]

**Description**: Make test-handoff-dispatch-identity.sh and test-orchestrate-recover-outcome.sh pass under a concurrent run, so a sweep stops reporting a NEW failure that is really a shared-fixture collision. Measured in one run: a verify-touched.sh sweep reported 2 NEW failing suites that an identical sweep minutes earlier did not (85 passed, 0 NEW), and both named suites PASS when run in isolation immediately afterwards. A suite that fails only beside its siblings and passes alone is contending for shared state, not detecting a regression, and every such report costs an operator a real investigation and teaches them to discount a NEW count that is meant to be trusted. Both suites touch orchestration handoff and recovery state, the two areas most likely to reach a fixed path under specs/.orchestration or a session-keyed temp file that a sibling also writes. Find what the two contend over, give each suite its own scoped fixture, and land a regression guard that runs the pair concurrently and demands both pass. Research whether the contention is a fixed path, a shared session id, or the test runner own working directory before changing either suite.

---

### 906. Verify touched lean path coverage
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 877
- **Research**: [906_verify_touched_lean_path_coverage/reports/01_lean-path-coverage-gap.md]
- **Plan**: [906_verify_touched_lean_path_coverage/plans/01_covered-by-gate-class-for-lean.md]
- **Summary**: [906_verify_touched_lean_path_coverage/summaries/01_covered-by-gate-class-for-lean-summary.md]

**Description**: Give verify-touched.sh a real coverage answer for a Lean path, so a Lean-only touched set stops resolving to a standing owed obligation. Run over a touched set of Lean files, verify-touched.sh resolves no shell suite, no NO-SUITE-BY-CLASS lint and no project gate, and reports OWED-NOT-PAID or a FINDING zero-real-coverage verdict with exit 3. Measured twice in one run: once over four paths (SpecialCases.lean, Examples/CanConditions.lean, Syntax.lean, Knowledge.lean), once over two. The tool behaves as written; the gap is that its written design has no resolver for the repository primary file type, so every Lean-touching task leaves a row in records/full-sweep-owed.jsonl with a null discharged_ts and the owed roster only grows, standing at 15 open rows across four tasks at the close of that run. A consumer repo already declares its own topology through verification_scope in .claude-extensions.json, and lake build plus lake test are the real gates a Lean path answers to.

EFFICIENCY CLASS: (b) bounded cost -- under the recommended branch, one class row read by `verify-touched.sh` once at a phase close, no build. The resolver branch would be class (c).

REMEDY, RESOLVED: NO-SUITE-BY-CLASS. Two remedies answer the gap: a resolver that maps a Lean path to the project declared Lean gate and discharges the owed row when that gate passes, or an explicit NO-SUITE-BY-CLASS class for Lean that records the path as covered-by-gate rather than owed. Land the class. GROUNDS. `verify-touched.sh` is on the dispatch path: `orchestrate-build-dispatch.sh` writes its invocation into each implement dispatch's Batch Gate Deferral directive, the dispatched agent runs it once per full-tier phase, and `orchestrate-batch-gate.sh` discharges the rows it leaves (measured by grep, 2026-12-24; neither script executes it directly). A resolver would add a Lake build, minutes [CARRIED-UNVERIFIED: task 921], to every Lean-touching phase close. The class clears the owed obligation with no build, and `lake build` stays that phase's own gate, which is what covered-by-gate records.

ALTERNATIVE. Take the resolver only if research shows per-path Lean verification is independently owed: that a Lean-touching phase can close without the project's Lean gate having run over the touched paths. The task is then class (c) and is done only with before-and-after timings of a Lean-touching phase close and a check that verdicts on non-Lean paths are unchanged. Research how the `verification_scope` declarable resolver backend is meant to be used before planning, and say how the 15 open rows are closed.

PROPOSED FILE_SCOPE CHANGE, for this task's own dispatch: add `agent-system/extensions/core/scripts/tests/suite-selection-noclass.data` and `agent-system/extensions/core/scripts/lib/unmapped-fallback-lib.sh`. Each row of that data file names a lint suite, and a Lean class has none, so the row format must admit a covered-by-gate row.

---

### 905. Lean challenge snapshot dotted and variable
- **Status**: [PARTIAL]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 533
- **Research**: [905_lean_challenge_snapshot_dotted_and_variable/reports/01_dotted_variable_fixes.md]
- **Plan**: [905_lean_challenge_snapshot_dotted_and_variable/plans/01_dotted-name-variable-block-fixes.md]
- **Summary**: [905_lean_challenge_snapshot_dotted_and_variable/summaries/01_dotted-name-variable-block-fixes-summary.md]

**Description**: Make lean-challenge-snapshot.sh able to carry a dotted declaration name, a variable-based Challenge block, and a variable line between two declarations. Three measured defects in agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh, all reached during one run and each stopping the tool before a verdict. First, LEAN_IDENT_PATTERN is dot-free, so a declaration named Ok.adj harvests as the bare Ok on the declaration side and a backticked dotted token terminates a Goals bullet leading identifier run; --check then refuses with "Ok resolves to more than one declaration in the current tree", naming one file twice, which is a false ambiguity rather than a real collision. Second, --dry-run --compile exits 74 on any variable-based Challenge block: the assembler truncates each forced declaration chunk at its top-level :=, so a mid-block variable line or structure is deleted outright. Third, the R1 extractor keeps the preamble up to the first declaration and then only declaration chunks, so a variable line sitting between two declarations is silently dropped from the assembled Challenge module. Land the three fixes in that script plus a test for each, so --check gives a verdict on a tree holding a dotted name and --compile assembles a variable-based block unchanged.

EFFICIENCY CLASS: (c) recurring per-cycle cost -- the Lean observer calls `--check`, which walks the project tree, from `orchestrate-cycle-postflight.sh` on each cycle of a `lean4` task. Also owed: before-and-after timings of `--check` on one real tree, and a check that its verdicts on a tree with no dotted name are unchanged.

---

### 904. Spool and replay Sapience postflight notes so a vault outage no longer loses the batch
- **Status**: [COMPLETED]
- **Task Type**: general
- **Topic**: sapience
- **Dependencies**: None
- **Research**: [904_spool_and_replay_sapience_postflight_notes/reports/01_spool-replay-sapience-notes.md]
- **Plan**: [904_spool_and_replay_sapience_postflight_notes/plans/01_spool-replay-sapience-notes.md]
- **Summary**: [904_spool_and_replay_sapience_postflight_notes/summaries/01_spool-replay-sapience-notes-summary.md]

**Description**: Persist Sapience postflight notes that fail to post to a durable local spool, and replay them on a later run, so a vault outage longer than the per-note retry ceiling no longer loses the whole batch.

PROBLEM (measured). During an /orchestrate run in the logos-frontend repo (session sess_1797727382_eb866a), 5 of 6 Sapience postflight notes for one completed task were lost permanently. Each failure reported `sapience-remember.sh: curl request to /ingest-kos failed after 3 retries`. Five consecutive losses are one outage outlasting the per-note retry ceiling, not five independent transport blips.

ROOT CAUSE (located in the source store at agent-system/extensions/sapience/ -- NOT a deployed .claude/** mirror, and NOT the vendor-owned ~/.sapience/mcp.py MCP-tool gap, which genuinely cannot be intercepted from a consumer repo; this is a different, extension-owned and fixable surface):
- scripts/sapience-remember.sh:315-320 posts to /ingest-kos with `curl -sS --connect-timeout 3 --max-time 8 --retry 3 --retry-delay 1 --retry-connrefused`, a per-note ceiling of roughly 30 seconds. Its own comment at lines 302-306 records that the retry was added because "a single transport blip used to lose the note outright", and that same comment at line 303 already names the gap: "the caller in postflight-sapience-notes.sh makes one call per note and does not re-queue a failure".
- scripts/postflight-sapience-notes.sh:27-29 holds the actual structural gap: it issues one sapience-remember.sh call per honored note and, on a non-zero exit, mirrors the failure to issue-record.sh as one `infrastructure/transport unavailable` row and CONTINUES -- its own header states "never aborts on first failure, never retries". There is no durable queue, no spool, no replay.
- Consequence: the existing retry only covers an outage shorter than one note's ceiling. Anything longer loses every note in the batch with no recovery path.

CONSTRAINT ANY FIX MUST RESPECT. sapience-remember.sh:308-314 records a deliberate tradeoff: a write through /ingest-kos is PERMANENT and the endpoint accepts no idempotency key, so naive replay risks duplicate KOs in the vault's review queue. That comment explicitly says "If the endpoint ever accepts an idempotency key, pass it here and this tradeoff disappears". RESEARCH MUST ESTABLISH whether /ingest-kos now accepts such a key BEFORE choosing between passing a key to the endpoint, a local sent-ledger, or a content-hash dedupe. Do not assume.

WHAT THE FIX MUST ACHIEVE. A note that fails to post is persisted to a durable local spool rather than dropped, and is replayed on a later run, with duplicate-suppression that respects the permanence constraint above.

SETTLED SCOPE DECISION (operator-confirmed, do not re-litigate). The replay drain runs at the start of each postflight-sapience-notes.sh run ONLY. A SessionStart drain was considered and deliberately excluded: it would change the extension's settings-fragment.json hook surface, which every repo loading the extension inherits, and the operator chose the narrower blast radius. Keep every edit inside the extension's own scripts/ tree plus the one domain doc. Consequence accepted: notes recover on the next completed task in that repo, not sooner.

RESEARCH POINTERS (two corrections to the creation-time brief, both verified at creation time -- re-verify, do not trust blindly):
- There is NO existing `spool` anywhere in the extension. `grep -rni spool agent-system/extensions/sapience/` returns nothing. The creation-time brief asserted sapience-remember.sh "already contains a spool mention" to be checked before designing a new one; that is false. The nearest existing prior art is the word "queue" at sapience-remember.sh:303 and :313 (prose, not a mechanism), and a genuinely relevant lock-beside-a-queue-directory pattern at scripts/sapience-tag-pending.sh:50, which takes a `.ledger.lock` next to its queue parent so it never races a concurrent writer. That locking pattern, not a nonexistent spool, is the real local precedent to follow for a concurrently-drained spool directory.
- scripts/lib/sapience-api-lib.sh (shared API helpers, with sapience_api_init/sapience_post/sapience_get) is the natural home for shared spool/replay logic, BUT sapience-remember.sh does not source it at all -- it issues the raw curl above. The lib is currently sourced only by sapience-retrieve.sh, sapience-vault-read.sh, sapience-publish.sh and sapience-project-bind.sh. So siting the logic in the lib requires first wiring the writer to the lib (a larger change to a permanent-write path than it looks), or siting the spool helper elsewhere. Research must decide which, explicitly.
- context/project/sapience/domain/per-repo-scoping.md documents the current contract in its "Hazards" and "Tagged-Write Call Site" sections and will need updating if the contract changes.

VERIFICATION REQUIREMENT. A test that does not require a real vault outage -- an injectable failing endpoint or a forced-failure flag -- exercising both the spool-on-failure and the replay-with-dedupe paths. scripts/tests/ is the existing home for this extension's suites (test-postflight-sapience-notes.sh and test-sapience-remember.sh already exist and should be extended rather than duplicated).

NOT DUPLICATES (backlog reconciliation). The audit returned every overlap verdict at a maximum semantic score of 0.029 -- mechanical file-territory overlap with closed Sapience tasks, i.e. noise, not genuine prior coverage. Two near neighbours are explicitly NOT duplicates: project 600 (sapience_retrieve_cold_start_retry) added a bounded cold-start retry on the vault READ path only, and project 635 (enforce_sapience_postflight_wrapup_write) mechanically anchored the postflight wrapup WRITE call site but gave it no durable queue. Neither provides a spool or replay for a failed write.

SITING NOTE FOR THE IMPLEMENTER. Every edit lands under /home/benjamin/.config/nvim/agent-system/extensions/sapience/. Never hand-author under any repo's .claude/** deploy tree -- that tree is regenerated and such an edit is silently wiped. After implementation, each consuming repo picks the change up via its own redeploy.

FILE SCOPE: agent-system/extensions/sapience/scripts/sapience-remember.sh, agent-system/extensions/sapience/scripts/postflight-sapience-notes.sh, agent-system/extensions/sapience/scripts/lib/, agent-system/extensions/sapience/scripts/tests/, agent-system/extensions/sapience/context/project/sapience/domain/per-repo-scoping.md

---

### 898. Make gate verdicts and cost measurements load-aware
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 900
- **Research**: [898_load_aware_gate_verdicts/reports/01_load-aware-gate-verdicts.md]
- **Plan**: [898_load_aware_gate_verdicts/plans/01_load-aware-gate-verdicts.md]
- **Summary**: [898_load_aware_gate_verdicts/summaries/01_load-aware-gate-verdicts-summary.md]

**Description**: Make gate verdicts and cost measurements load-aware, so a fixed timeout or benchmark band stops acting as a load detector.

WHY. A gate whose pass criterion is fixed (a timeout, a spawn bound, a benchmark band) passes on an idle machine and fails with four sibling dispatches running, and the red says nothing about the change. It reproduced here under a multi-dispatch batch (account: closed record `port_pipeline_and_translation_extension_design`).

EDIT TARGETS (core only, under `agent-system/extensions/core/scripts/`): `verify-deploy.sh`, `orchestrate-cycle-postflight.sh`, `measure-gate-costs.sh` and its two cost artifacts; and `specs/decisions/suite-cost-delete-keep-verdict.md`, which takes a realized-state paragraph.

RESEARCH OWED FIRST. A census of which gates carry fixed timing or spawn-count criteria.

PART 1 (898), gate verdicts. Two admissible shapes: give the gate the load it runs under so its band scales with concurrency, or have it decline to charge a load-induced red and report the measurement as indeterminate. Choose one per gate, recorded and justified against that gate's purpose. Not admissible: widening every band until nothing fails.

PART 2 (842, archived), cost artifacts. Its precondition, sustained idleness, is one this host never offers (one attempt read load 1.49 to 1.77 before and 3.26 to 3.86 after), so it is the same problem as part 1 and is solved with it, not waited for.
- Regenerate the suite hints (`measure-gate-costs.sh --regen-hints --skip-gate-measure`) and the gate cost model (`measure-gate-costs.sh`); trust a sample by the written file's own `# ALL_VALID=` header.
- Re-time `test-gate-cache-equivalence.sh`; the earlier 576.6 s reading is void. Its only trustworthy figure is the 543.0 s hint row dated 2026-10-16.
- Record the realized saving against the 1,406,493 ms baseline, and say whether `gate-cost-model.csv` still covers one gate of about 26.
- Never: raise the load threshold above 2.0, skip the gate measure while still writing a cost artifact, hand-edit an artifact, or interfere with another session's processes. All figures here [CARRIED-UNVERIFIED: task 842].

ORDER. Measure after task 900 moves suites between tiers: the artifacts describe the battery 900 changes.

DONE WHEN. The census is recorded; each fixed-criterion gate has a chosen shape; a load-induced red is reported as indeterminate or scaled; both artifacts carry `ALL_VALID=true` figures under the load-aware method, with the realized saving stated.

---

### 896. Admission reads what a dispatch will write: a subtractive file_scope correction and phase-aware collision
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 798, Task 877
- **Research**: [896_reviewed_subtractive_file_scope_correction/reports/01_reviewed-subtractive-file-scope-correction.md]
- **Plan**: [896_reviewed_subtractive_file_scope_correction/plans/01_reviewed-subtractive-file-scope-correction.md]
- **Summary**: [896_reviewed_subtractive_file_scope_correction/summaries/01_reviewed-subtractive-file-scope-correction-summary.md]

**Description**: Two corrections to how admission reads what a dispatch will write. Both are core-only findings from driving a real Bash-to-TypeScript port; the closed design record `port_pipeline_and_translation_extension_design` carries the account.

PART 1 (896), a subtractive `file_scope` correction.
- Defect: a declared `file_scope` can name the wrong path, most often a module directory guessed before research. The correcting mechanism unions the right entry beside the wrong one, so the wrong entry stays forever and admission collision, commit containment and staging derivation keep honouring a path the task never touches.
- Constraint to preserve: the additive-only design guarantees no false negatives, since nothing subtracts. The remedy is therefore a reviewed removal, recorded, attributable and visible on the entry itself, in the spirit of the audit gate's recorded override. It is not an unreviewed `--file-scope-remove`.
- Research first: the union-merge call sites and their consumers.
- Edit target: `agent-system/extensions/core/scripts/update-task-status.sh` and its suite.

PART 2 (897, archived), phase-aware collision.
- Defect: batch collision admission is phase-blind. It defers a plan-phase dispatch behind a sibling implementation over a `file_scope` overlap, although a plan-phase dispatch writes only under `specs/`. The deferral buys nothing and costs a dispatch slot.
- Establish before changing anything: that a plan-phase dispatch writes nothing outside `specs/`, measured against the planner's actual write surface. If any plan-phase write reaches outside, narrow the exemption to the paths that are safe or decline it with that measurement as the ground. A wrong exemption produces a real concurrent-write collision, which is worse than the deferral.
- Edit targets: `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh`, `orchestrate-batch-admit.sh` and their suites.

DONE WHEN. A wrong `file_scope` entry can be removed through a path that records who removed it and why, and no consumer honours the removed entry; a removal without that record is refused; the planner's write surface is measured and recorded; a plan-phase dispatch is admitted beside an overlapping implementation where the measurement allows it, with a negative control showing two implementations still collide.

---

### 891. Translation extension: validator, layering lint, verify hook, agents and skills, then load, redeploy and verify end to end
- **Status**: [PARTIAL]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 679, Task 888
- **Plan**: [891_translation_equivalence_contract_and_validator/plans/01_translation-validator-hook-agents-load.md]
- **Summary**: [891_translation_equivalence_contract_and_validator/summaries/01_translation-validator-hook-agents-load-summary.md]

**Description**: Build every executable part of the translation extension under `agent-system/extensions/translation/`, then load it, redeploy and verify it end to end.

EFFICIENCY CLASS: (c) recurring per-dispatch cost -- `translation-verify.sh` and both lints run at the verification stage of every `typescript:port` dispatch.

Task 888 writes the prose and manifest; this record adds what runs. Design: the closed record `port_pipeline_and_translation_extension_design`; a disagreement is a finding to record.

PARTS, in order.
- 891, case-list contract and validator: `context/contracts/port-equivalence-case-list.md`, `scripts/port-case-list-validate.sh` and its suite. The suite passes with both negative controls; a conforming list passes and the same list with one subtotal altered fails with the offending suite named.
- 892 (archived), layering lint: `scripts/port-layering-lint.sh` and its suite, implementing the import-direction invariant in `module-map-schema.md`. The suite passes with all three negative controls; a map with one upward import exits non-zero and names that exact edge.
- 894 (archived), phase sizing and verify hook: `context/project/translation/patterns/port-phase-sizing.md`; `scripts/translation-verify.sh`, declared as the `verification` hook. Its first action invokes the base extension's `typescript-verify.sh` explicitly, because hooks do not chain across a dependency; then it runs both lints, reports per sub-check, and never reports a pass when nothing was configured. Its suite asserts the delegation happened.
- 893 (archived), agents and skills: `agents/port-research-agent.md`, `agents/port-implementation-agent.md`, `skills/skill-port-research/SKILL.md`, `skills/skill-port-implementation/SKILL.md`, the `EXTENSION.md` mapping rows (still at most 60 lines) and `opencode-agents.json`. `lint-agent-contracts.sh` passes, with a recorded ruling for each of its four curated arrays, including each reasoned exclusion.
- 895 (archived), load and verify: load through the picker or `deploy-headless.sh`, recording whether the typescript dependency auto-loaded; redeploy; then record each check as observed, a check not run as not run: docs check clean, `EXTENSION.md` within 60 lines after merge, every index `line_count` matching the deployed file, the claudemd, index and opencode merges landed, a live routing resolution through all three phases, a live hook resolution selecting this extension's hook, and whether the type form 888 adopted survived.

DONE WHEN. All three suites pass, the agent-contract lint passes, and the load step's checks are recorded with `verify-deploy.sh` run at or after the redeploy. Before-and-after timings of that stage, the base `typescript-verify.sh` alone against this hook delegating to it, are recorded, with a check that the base hook's verdicts are unchanged.

---

### 888. Translation extension: the five root files and the twelve context files
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Plan**: [888_translation_extension_skeleton_and_routing/plans/01_translation-extension-skeleton-routing.md]
- **Summary**: [888_translation_extension_skeleton_and_routing/summaries/01_translation-extension-skeleton-routing-summary.md]

**Description**: Create the translation extension's prose: its five root files and its twelve context files, under `agent-system/extensions/translation/`.

EFFICIENCY CLASS: (a) no runtime cost -- prose, a manifest and index entries; nothing executes, and DONE WHEN already holds the eagerly loaded `EXTENSION.md` to 60 lines.

The design of this shell-to-TypeScript port extension is settled in the closed design record `port_pipeline_and_translation_extension_design` (plan artifact, section "The Extension Design"); read that and its research report before writing a file. A disagreement with it is a finding to record.

FILES.
- 888, five root files: `manifest.json` (name `translation`, `task_type` "typescript:port", dependencies core and typescript, all three `routing_agents` phases explicit, `merge_targets` mirroring the typescript extension, a top-level `hooks` block naming `scripts/translation-verify.sh`; `provides.rules` and `provides.hooks` stay empty), `README.md`, `EXTENSION.md`, `index-entries.json`, `opencode-agents.json`. Also register the index file in `core/scripts/lib/engine-written-state-paths-lib.sh`.
- 889 (archived), seven idiom-mapping files: the context `README.md`, five under `domain/` and `patterns/test-strategy-translation.md`.
- 890 (archived), five pipeline and seam files: `patterns/` known-failing-ledger, port-pipeline-stages, shared-registration-census, shell-native-seam; and `standards/module-map-schema.md`.

ROUTING PROBE, this record's own closing measurement. No compound-type extension is loaded to confirm the compound type. Resolve research, plan and implement agents and the lifecycle hook for "typescript:port" through the live ladder and record each result verbatim. Pre-authorized fallback if either rung fails: the bare type "port", with keyword overrides and hard contracts moved to the bare key. No third form.

KNOWN LIMITATION, to state in the README and not fight: `detect_task_type()` checks meta strong anchors before keyword overrides, so a port description naming `.claude/`, `specs/`, `manifest.json` or a `*-agent` token resolves to `meta`.

DONE WHEN. `check-extension-docs.sh` is clean for `translation`; `EXTENSION.md` is at most 60 lines; `manifest.json` parses with the keys above; `engine_written_state_paths()` returns 28 members including the translation entry; all twelve context files exist, each with one index entry whose `line_count` matches the file; `module-map-schema.md` states the import-direction invariant precisely enough that the layering lint (task 891) needs no further design; the probe's results and the adopted type form are in the summary.

---

### 887. Rebuild the stale warm image that blocks every offload build, and detect staleness before renting
- **Status**: [NOT STARTED]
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
- **Dependency-blocked**: resting status is NOT STARTED, held by task #887 (not_started)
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

### 877. A green core battery in the source store and in a deploy consumer: one red suite, a skip channel, the specs-ignore predicate, orphaned commands
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Plan**: [877_fix_two_red_core_suites_subprocess_and_fixture/plans/01_green-core-suites-honest-consumer.md]
- **Summary**: [877_fix_two_red_core_suites_subprocess_and_fixture/summaries/01_green-core-suites-honest-consumer-summary.md]

**Description**: Make the core suite battery green in the source store and honest in a deploy consumer: one red suite here, and three defects that make a consumer repository report a false red or a false skip.

EDIT TARGETS (under `agent-system/extensions/core/scripts/`): `lib/batch-admission-lib.sh` or `tests/test-batch-admission-lib.sh`, `tests/test-verify-deploy-context-budget.sh`, `lib/specs-ignore-lib.sh`, `check-runtime-file-tracking.sh`, `tests/run-all.sh`, `verify-touched.sh`, `tests/known-failures.txt`, `deploy-headless.sh`.

PARTS.
1. Red suite (877). `test-batch-admission-lib.sh` reports 140 passed, 1 failed (measured 2026-12-18): case 21e asserts layer 3 issues one git subprocess regardless of dirty-path count, and the measured count scales with the paths. Establish from the library's header and call sites whether the library unbatched a call or the assertion claims a guarantee never made, fix whichever is wrong, and record the verdict with its evidence. `test-verify-deploy-context-budget.sh` passes today, but its baseline fixture consults the live deployed tree: isolate it, verified by the suite passing against a deliberately drifted deployed tree. No assertion is deleted or weakened without a recorded rationale.
2. Ignore predicate (875, archived). `specs_tree_is_gitignored()` uses index-aware `git check-ignore`, which returns 1 for `specs` when any file under it is tracked. It returns 0 for the mixed posture (tree excluded, tracked files beneath), with a regression fixture covering mixed and pure postures; `path_is_gitignored()` still returns 1 for a tracked path matching an ignore rule; `check-runtime-file-tracking.sh` reports Check C SKIPPED, not FAILED, in the Sapience app repository, and its remediation text stops advising removal of an exclude line where that is wrong. Measured there: `git check-ignore --no-index -v -- specs` returns 0 where the default form returns 1 [CARRIED-UNVERIFIED: task 875].
3. Skip channel (876, archived). A suite declares source-store-only applicability through a documented channel `run-all.sh` and `verify-touched.sh` honour; the six suites that need a source store (`test-deploy-propagation.sh`, `test-gate-cache-equivalence.sh`, `test-git-commit-scoped.sh`, `test-routing-resolution.sh`, `test-source-store-path-lib.sh`, `test-validate-artifact.sh`, `test-verify-deploy-gate-selection.sh` are the candidates: confirm which six in the archived record) report SKIPPED in a consumer, verified by a run in the Sapience app repository; a zero exit from a skipped suite is never counted as a pass; the `known-failures.txt` row for `test-gate-cache-equivalence.sh` points at the channel.
4. Orphan prune (849, archived). `deploy-headless.sh` removes deployed files no extension owns. The retire-or-keep question is settled: `implement.md`, `plan.md` and `research.md` are retired, because `/orchestrate` is the only lifecycle entry point; no extension `commands/` directory holds them, and at least ten consumer repositories still carry them (measured 2026-12-18). They are the sole cause of the standing `test-common-lib.sh` single-source failure in consumers.

DONE WHEN. `run-all.sh --only test-batch-admission-lib.sh,test-verify-deploy-context-budget.sh` reports 2 passed here; parts 2 to 4 hold in a consumer after a redeploy.

---

### 833. Let a phase commit dispose of a path its plan declares uncommittable
- **Status**: [COMPLETED]
- **Task Type**: general
- **Topic**: agent-system
- **Dependencies**: None
- **Plan**: [833_declared_uncommittable_path_in_phase_commit/plans/01_declared-uncommittable-path.md]
- **Summary**: [833_declared_uncommittable_path_in_phase_commit/summaries/01_declared-uncommittable-path-summary.md]

**Description**: Let a phase commit leave out a path its plan declares uncommittable.

EFFICIENCY CLASS: (b) bounded cost -- runs once per phase commit or sub-step commit; with no declaration the path is byte-for-byte today's.

EDIT TARGET. `agent-system/extensions/core/scripts/git-commit-phase.sh` and its suite.

THE DEFECT, MEASURED [CARRIED-UNVERIFIED: task 833, session sess_1797112019_2eba9b in `~/Projects/Sapience/sf1-engine`]. `git-commit-phase.sh` derives its pathspec solely from the progress file's `objectives[].files_touched`. A plan that declares a path generator-owned and uncommittable cannot express that: the path is truthfully touched, since every gate run rewrites it, so it enters `files_touched` and is staged. In sf1-engine commit `4cfd8b31`, a phase commit staged `sf1-v2/diagnostics/result.json` and `sf1-v2/diagnostics/history.jsonl` after both the dispatch's Dirty Tree Warning and the plan's own recorded decision forbade it. The Containment Self-Check did not drop them and no `proposed_file_scope` entry appeared.

WHY EXISTING CHECKS MISS IT. The repository classification answers "which repository" and the Containment Self-Check "declared or not"; neither answers "in-repository, touched, and still not to be staged".

NOT A REVERSAL of the ruling carried by the record `stage_regenerated_derived_files_in_phase_commits`: checked-in derived surfaces whose staleness reddens a gate (inventory blocks, pinned counts) must still be regenerated and staged in the phase that desynchronizes them. The shape here differs in kind: a run-output artifact whose content is a measurement of the run that produced it. The remedy must distinguish the two.

WHAT IS OWED.
- A declared-uncommittable input the script can read, and a stated rule for where it lives, chosen on its merits: the plan's own progress file, a `.claude-extensions.json` key beside `derived_artifact_probes`, or the dispatch directive.
- A classified entry is removed from `files_touched` with wording textually distinct from the "scope excursion" and "source store excursion" messages.
- It is not deposited into `proposed_file_scope`: re-seeding `file_scope` with a path that must never be staged would guarantee the same drop forever.
- It is recorded in the issue log under its own class.
- Fail-soft: with no declaration, behaviour is byte-for-byte today's.

DONE WHEN. On a fixture, a touched path declared uncommittable is left out of the phase commit with the distinct message and its issue-log row, and without a `proposed_file_scope` entry; a regenerated derived surface is still staged; with no declaration the existing suite passes unchanged.

---

### 830. Create a logos extension on top of typst: house rules, conventions and lints for Logos manuals
- **Status**: [PARTIAL]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: None
- **Research**: [830_logos_extension_typst_manual_house_rules/reports/01_typst-house-rules-extension-survey.md]
- **Plan**: [830_logos_extension_typst_manual_house_rules/plans/01_logos-extension-typst-house-rules.md]
- **Summary**: [830_logos_extension_typst_manual_house_rules/summaries/01_logos-extension-typst-house-rules-summary.md]

**Description**: Create a `logos` extension at `agent-system/extensions/logos/`, depending on `typst`, that carries the house rules for Logos manuals written in Typst, so every writing and reviewing agent working under a `typst/` directory looks back to one set of conventions. First consumer: the manual on the Logos semantics and proof theory over Veil models at `/home/benjamin/Projects/Sapience/hackathon-frontend/typst/`.

EFFICIENCY CLASS: (c) recurring per-dispatch cost -- `logos-verify.sh` lints every document directory at each `logos` dispatch's verification stage, and the rule file loads whenever a `.typ` file under `typst/` is touched.

DELIVERABLES.
- `manifest.json` (dependencies core and typst; routing to the existing typst research and implementation agents; no new agents), `EXTENSION.md`, `README.md`, `index-entries.json`, and the extension's row in `agent-system/extensions/README.md`.
- One rule file scoped by `paths:` to `typst/**/*.typ`: a path-scoped rule is the only channel that reaches the typst agent without a discovery step.
- Context files under `context/project/logos/`: writing style, statement environments, proofs in the appendix, ordering and references, tables and figures, manual structure, notation, terminology, Lean citation, the appendix-proof pattern, chapter and appendix templates.
- A lint script with a test suite and, if the extension takes its own task type, a verification hook.

RULES TO ENCODE, each with a rationale, a compliant and a non-compliant example, and its check. No semicolon unless it follows a colon in the same sentence. No large table where prose or displayed clauses serve. No technical term before its one defining occurrence. No proof, sketch or lemma outside the appendix. No forward reference of any kind. An exact decision procedure for definition, notation, convention, axiom, theorem, proposition, corollary, lemma, example and remark. Terminology reserved as the owner's review comments require ('interpretation', 'signature', 'first-order', 'refer', 'model'). Sentence, paragraph, punctuation and economy rules. A seven-pass revision protocol. The extension states by rule number which `typst` standards it overrides: proofs after statements, informal previews, required chapter outlines, summaries and exercises.

RESEARCH INPUTS, read first: `05_typst-assets-and-extension-survey.md` (the 85-rule catalogue, manifest sketch, lint design probed on typst 0.14.2, recommendations R9 to R13) and `06_writing-style-specification.md` (sixty rules, the environment procedure, the revision protocol, the checks to build), both in `/home/benjamin/Projects/Sapience/hackathon-frontend/specs/019_logos_veil_manual_foundations/reports/`.

OWNER DECISIONS during research, listed in those reports: the exact semicolon exception; the size at which a table is large; whether a result may be followed by up to two sentences on why it holds; whether an introduction may describe later chapters; dashes and footnotes; own task type or `typst` routing; whether to repair the `typst` extension's own inconsistencies here or only override them. Routing a task type to another domain extension's agents has no precedent: research runs `lint-routing-wiring.sh` and `check-extension-docs.sh` against a draft manifest before planning.

DONE WHEN. The extension loads; both lints pass; the rule file reaches a typst dispatch editing a `.typ` file; the lint suite passes with a compliant and a non-compliant case per mechanical rule; the owner decisions are recorded. Before-and-after timings of that verification stage, without and with the hook, are recorded with the rule file's byte count, and the lint's verdicts on the suite cases are unchanged between a direct run and the hook's.

---

### 818. Evaluate and narrowly integrate the Jev decision model into the agent harness
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [818_jev_decision_model_harness_integration/reports/01_jev-decision-model-verdict.md]
- **Summary**: [818_jev_decision_model_harness_integration/summaries/01_jev-decision-model-verdict-summary.md]

**Description**: Evaluate whether TypeSafe's Jev decision model belongs in this agent harness and, if so, integrate it at one narrow site. Research first; a verdict of no integration is a successful outcome.

EFFICIENCY CLASS: (a) no runtime cost -- under the recommended verdict, no integration, nothing runs. An integration would be class (c): a network call at every task creation that reaches the site.

WHAT JEV IS (verified live against api.typesafe.ai; do not re-derive). `POST /v1/systemone` with one `state` string and a `questions` object returns typed answers with probabilities and never text. Four question types work in one call: `noul` (one probability), `choice` (`criteria` is a label-to-description object), `score` (`criteria` is an array), `box` (needs header `TypeSafe-Danger-Zone-Images: true`). `jev-latest` and `jev-preview` resolve to `jev-1.14.0`; bare `jev-1.14` is a 400. Auth is `Authorization: Bearer $TYPESAFE_API_KEY`, exported from `/run/secrets/typesafe_api_key`. Small calls measured 282 to 374 input tokens. Jev returns no reasoning, only numbers.

WHY IT IS A LIVE QUESTION. No script under `agent-system/extensions/*/scripts/` calls any model API. Judgment is made by a dispatched subagent (costly, but with reasons) or a mechanical script (cheap, lexical). Jev would be a third tier and a new dependency class. This system persists reasons; a bare probability fits poorly wherever a reason must be re-read. Partial mitigation to evaluate: record the probability, question type and model id wherever an answer influences a decision.

COST, A FACTOR IN THE VERDICT. An integration adds to every call at its site: a network round trip, a secret, latency not yet measured, a partial-failure mode, and 282 to 374 input tokens. The baseline is zero on each, since no script calls a model API today. This is what an integration costs, not a risk to mitigate after choosing one: the verdict weighs the benefit shown at one site against it. Degrade-never-block limits the damage of a failed call, not the cost of a successful one. RECOMMENDATION: no integration, unless research shows a benefit at one site that outweighs this cost, beyond what the landed mechanical fix already gives.

CANDIDATE SITES.
1. Pass 2 of backlog reconciliation (`scripts/audit-task-proposals.sh`), a lexical shortlist that never decides duplication. Contested: task 559, now completed, addressed the label miscalibration mechanically (a low-specificity shared path no longer yields `duplicate-of-open`) under a no-suppression guarantee. The sharper question: with that fix landed, does a `noul` per pair add anything? Read 559's archived record and `backlog-reconciliation.md` first.
2. The creation-time route verdict, a closed three-way `choice`. It must keep the rule that the field is omitted when a description asserts a checkable fact about code.
Not candidates: anything already mechanical and deterministic, the email classify step, and any site whose output must record why.

RESEARCH QUESTIONS, before design. Current practice on calibration, thresholds, gating versus ranking, abstention and escalation; TypeSafe's own guidance on rate limits, batching against one state and pinning; documented failure classes for near-duplicate detection and routing; what `confidence` means (a `choice` returned 0.37 with probabilities 0.58, 0.42, 0.0). Any threshold is grounded in evidence, never picked.

CONSTRAINTS. One narrow site proven end to end, not a capability layer. Degrade, never block: absent key, no network, timeout, non-2xx or a failed sanity check falls back to today's behaviour. The key never reaches a prompt, artifact, log line or committed file. Cost and latency are stated and bounded.

DONE WHEN. The verdict is recorded with its evidence and names the cost above as a factor weighed. If a site is integrated: the script passes shellcheck with its own suite; it is shown on the real backlog with before and after behaviour; the degraded path is exercised (unset key, forced timeout, forced non-2xx) and falls back cleanly; and before-and-after timings and token counts per call are recorded, with a check that the site's verdicts are unchanged wherever the call is skipped or fails.

---

### 815. Local build safety: refuse to start under a memory threshold, and never resume a build its operator halted
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 533

**Description**: Two safety properties for local builds, both from one run that drove a machine to 0.0 GiB available memory: a build refuses to start when memory is short, and a build its operator halted is never restarted by a message.

EFFICIENCY CLASS: (c) recurring per-build cost -- the gate sits in `lake-build-guard.sh`, which every guarded local build passes through.

MEASURED (2026-12-11, sapience-hackathon) [CARRIED-UNVERIFIED: tasks 815, 817]. A local control sweep reported `batch 7 of 24: 587 s; lowest available memory 0.0 GiB, lowest free swap 3.6 GiB` and went on to batch 8. The machine runs `earlyoom -m10 --prefer ^(lean|lake|claude|node|npm|opencode)$`. The dispatch was halted and its process tree killed; a sibling's coordination message then resumed it, and it relaunched the same detached sweep, which had to be killed again at batch 6.

EDIT TARGETS (under `agent-system/extensions/core/`): `scripts/lake-build-guard.sh`, `skills/skill-orchestrate/SKILL.md` (at its byte ceiling: prefer a pointer), `context/patterns/task-lock.md`.

PART 1 (815), memory gate.
- A pre-build reading of `MemAvailable` and free swap with a refusal threshold, sited in the build guard so every local build inherits it. The refusal is loud and names the figures it read.
- The threshold is derived, not a round number. The consuming plan's derivation: refuse under 20 GiB, and for a target whose recorded peak exceeds 20 GiB require peak plus 10 GiB.
- A refusal is distinguishable in the record from a build that failed on its merits; say whether it stops or routes to rented hardware under a cloud-default policy.
- Answer the concurrency question against the dead ends recorded in the guard's header (Lake rejects `-j` and `--jobs`); the only lever is how many modules a build covers.

PART 2 (817, archived), halted means unreachable.
- State the rule where a dispatching lead and a sibling agent both meet it: an agent whose dispatch was halted is unreachable, not resumable for questions. Check liveness before messaging, and route the question to the lead. The stop and message primitives are harness-owned and not editable here.
- Decide whether the orchestrator can reap a halted dispatch's detached descendants, using a pid or process-group record the build guard keeps. Build the reaper, or record the negative answer with a safe manual recipe.
- No documented recipe kills by command-line pattern. Use the pidfile or the process group.

DONE WHEN. A local build refuses to start under the threshold, with the derivation recorded; the unreachability rule is stated at that site; the reaping question is settled either way. Before-and-after timings of the guard from invocation to build start are recorded, with a check that its verdicts above the threshold are unchanged, and the record says what a refusal costs: a stopped build or a rental.

---

### 813. Recommend a clean git tree before a NixOS rebuild in the nix extension
- **Status**: [NOT STARTED]
- **Task Type**: nix
- **Topic**: nix-extension
- **Dependencies**: None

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
- **Status**: [PARTIAL]
- **Task Type**: general
- **Topic**: cloud-offload
- **Dependencies**: None
- **Research**: [808_offload_remote_solve_slowdown_unaccounted/reports/01_offload-remote-solve-slowdown.md]
- **Plan**: [808_offload_remote_solve_slowdown_unaccounted/plans/01_reach-solve-variance-campaign.md]

**Description**: Establish why the same SMT solve took 2.7-2.8x longer on the same rented machine shape than it had two days before, because the standing verdict against renting a control sweep currently rests on a figure nobody can account for. THE MEASUREMENT. Two runs, the same target (`ControlsReach`), the same instance shape (Hetzner ccx43, 16 dedicated vCPU, 64 GB, hel1), both with dependencies already built so neither paid cold dependency-tree cost: the first solved in 658 s (inside a 909 s total, measured 2026-12-09); the second took approximately 1800-1860 s of remote solve inside a 2032 s total (measured 2026-12-11). The slowdown is isolated to the solve step itself -- dependency bring-up was skipped entirely on the second run because a warm snapshot was reused, so the usual explanation for a slower run does not apply here. WHY THIS MATTERS MORE THAN IT LOOKS. The per-target cost figure that the consuming repository's `docs/offload.md` now carries, and the sweep verdict resting on it, are both computed from a wall time whose variance is unmeasured. A sweep's arithmetic multiplies that figure by the number of targets, so an unexplained factor of nearly three propagates straight into the decision. Either the 658 s figure or the 1800-1860 s figure is unrepresentative, and which one it is changes the answer. A second consideration: the second run's own wall time had to be BOUNDED by a live SSH process census rather than read off the record, because the run state keeps only the last phase reached and its timestamp -- so even the slower figure is a bracket, not a reading. HYPOTHESES, NONE TESTED. Noisy-neighbour contention on shared infrastructure despite the dedicated-vCPU instance class; a different physical host or CPU generation behind the same instance name; account-level throttling; a difference in what the warm snapshot's prebuilt tree let the solver skip or not skip; or a real change in the target's own solving difficulty between the two dates. The last is checkable locally and cheaply, and should be checked first precisely because it costs nothing. WORK. (1) Rule the cheap hypothesis out or in first: establish whether the target's own local solve time changed between the two dates, from whatever local timing record exists, before renting anything. (2) Record what the provider actually gives for an instance of this shape -- CPU model and flags as the rented machine reports them -- so two runs can be compared on more than the instance name. (3) Take enough repeated measurements of the same target on the same shape to say whether 658 s or ~1800 s is the outlier, and what the spread is. A single further run cannot settle a variance question and should not be presented as if it had. (4) State the per-target cost figure as a range with the spread this establishes, and say plainly whether the sweep verdict changes under the honest range rather than under either endpoint. LEFT OUT: the replay-gate refusal measured on the same run, which has its own task and is the more fundamental blocker -- this task assumes nothing about whether that gate can be made to pass, since the solve cost is paid either way; any change to the controls' encoding; and any change to the cost model's price table. DONE WHEN the local-difficulty hypothesis is settled, the rented machine's own CPU identity is recorded for a run of this shape, the spread across repeated runs is measured rather than assumed, and the per-target figure in the consuming repository's offload write-up is restated as a range whose endpoints are both measurements.

EFFICIENCY CLASS: (b) bounded cost -- repeated rentals on operator invocation; the deliverable is itself the cost figure, as a measured range.

---

### 798. A task can name a prerequisite in another repository, surfaced but never gating
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: None
- **Research**: [798_external_prerequisite_declared_and_surfaced/reports/01_external-prerequisite-declaration.md]
- **Plan**: [798_external_prerequisite_declared_and_surfaced/plans/01_external-prerequisite-declaration.md]
- **Summary**: [798_external_prerequisite_declared_and_surfaced/summaries/01_external-prerequisite-declaration-summary.md]

**Description**: Let a task name a prerequisite that lives in another repository, and make the batch surfaces say so, so a cross-repository ordering constraint stops living only in the operator's head.

GROUND (measured 2026-12-09). `dependencies` is an array of integers scoped to one `specs/state.json`: an edge between repositories is not expressible, nothing gates on it and no surface warns. Live instance: the offload-transport record here required proof "on a real control rather than a toy", and that proof was a record in `~/Projects/Sapience/sapience-hackathon`; admission here reported the transport ready behind its local chain alone. A second instance: the cost-model record here depended on the primary-source cost check there.

NON-GOAL, deliberate. No cross-repository dependency resolver, no read of another store's `state.json` at admission, no gating, deferring or blocking on an external record's status. That design is rejected as large, stateful and failure-prone, and as putting a cross-store read into an admission path whose single source of truth is local.

WORK.
1. A declared, advisory field on a task record naming, per external prerequisite: the repository, the record by a durable anchor (numbers are renumbered; research chooses project_name, title or a repo-qualified pair), and one sentence of what is waited on. Research decides the field name and placement, and states why the name will not be mistaken for a gating edge.
2. Surfacing at exactly two sites: the batch-suggestion command, and `scripts/orchestrate-predispatch-review.sh` as a new class row in its advisory, never-blocking posture, charged against nothing.
3. Schema and writer: `scripts/validate-state.sh` accepts and shape-checks the field; `scripts/update-task-status.sh` sets and clears it; `rules/state-management.md` documents it with the non-gating property in the rule text.
4. The status question: either establish a cheap, read-only, fail-soft way to read the external record's status, stating what happens when the other repository is absent, unreadable or mid-write, or rule that the surface names the prerequisite without claiming its state. Guessing a status is worse than declining to show one.

CONSTRAINTS. Additive only: no admission verdict, defer gate, cycle charge or exit status changes, and a record carrying the field admits and dispatches as today. No write to another repository; no synchronisation of records between stores. All paths are under `agent-system/extensions/core/`.

DONE WHEN. A record declares a prerequisite in another store and the declaration survives `validate-state.sh`; both surfaces render it distinctly from a real dependency edge; a record carrying it is shown admitting and dispatching unchanged; an absent or unreadable other repository degrades without failing the surface; the rule text states the non-gating property.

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

---

### 679. Sapience collaborator setup for plain Claude Code
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: sapience
- **Dependencies**: None
- **Research**: [679_sapience_collaborator_setup_for_plain_claude_code/reports/01_sapience-collaborator-setup.md]
- **Plan**: [679_sapience_collaborator_setup_for_plain_claude_code/plans/01_sapience-collaborator-setup.md]
- **Handoff**: [679_sapience_collaborator_setup_for_plain_claude_code/handoffs/phase-3-handoff-20261226T055415Z.md]
- **Summary**: [679_sapience_collaborator_setup_for_plain_claude_code/summaries/01_sapience-collaborator-setup-summary.md]

**Description**: Give a collaborator who does not use this extension picker a documented, minimal path to contribute to a linked project from Claude Code. The deployed .claude/ tree is a gitignored artifact of this loader, so a clone of a linked repo carries none of the Sapience wiring, and the Nix module, sops secrets, enforced hooks key and /nix/store paths in the MCP entry are specific to one machine. Territory: agent-system/extensions/sapience/ docs plus whatever in-repo files the path needs. Write and test the path: (1) the prerequisites (their own Sapience account and token, the vendor client at a version that resolves the link, accepted membership of the shared project); (2) MCP registration by `claude mcp add` or a committed .mcp.json that names no machine path and no secret; (3) the hooks a member needs for injection (session-start briefing, per-prompt context) as a settings snippet, and what they get with the MCP server alone and no hooks; (4) what in the repo is committed for everyone (.sapience/project.json and nothing else) versus per person; (5) a verify step that proves a write from their session lands in the project and a search returns project notes; (6) the same for a collaborator who does load this extension. State plainly which behaviours depend on the person's own configuration, since each collaborator wires injection their own way. Run the path once on a clean Claude Code profile and record the result. Done when a second person can follow the page from a fresh clone to a verified project note without help.

EFFICIENCY CLASS: (a) no runtime cost -- a documentation page and its snippets; the hooks it documents already exist, and the clean-profile run is a one-off test.

---

### 640. Add a derived-percentage bug class to the census methodology standard
- **Effort**: 30 minutes
- **Status**: [COMPLETED]
- **Task Type**: markdown
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [640_guard_derived_percentage_claims/reports/01_guard-derived-percentage-claims.md]
- **Summary**: [640_guard_derived_percentage_claims/summaries/01_guard-derived-percentage-claims-summary.md]

**Description**: Add a fourth bug class to the census methodology standard: a ratio or percentage over delimited regions measured as the outer span between the first opening and the last closing delimiter, instead of the sum of each pair's interior.

EFFICIENCY CLASS: (a) no runtime cost -- prose in one standards file; no script, lint, hook or test.

EDIT TARGET. `agent-system/extensions/core/context/standards/census-methodology.md`, one file, prose only.

MEASURED WORKED EXAMPLE [CARRIED-UNVERIFIED: task 640, iss_1791885300710_wlLHuY in the Logos/Verification repository]. A seed report claimed `docs/ci.md` was 94% generated, 1,372 of 1,457 lines inside GENERATED markers. The true figure is 7%, 103 lines. The author measured from the first BEGIN marker to the last END marker, so 1,354 lines of hand-written prose between the generated regions were counted as generated. The false figure was the stated justification for a programme's whole first wave, and it was caught only because research was told to re-derive rather than trust the seed.

WHAT TO ADD. The file already carries a Three-Part Rule (derive once; record the exact command; cross-check before publishing or acting) and a "Three Bug Classes" catalogue. Add this class in the same shape as the three existing ones, with the 94% against 7% example and both methods named: the wrong one (outer span) and the right one (per-pair sum). Add the authoring and review instruction that a published percentage states its numerator and denominator separately and is cross-checked under part 3 of the existing rule, tied to that rule and not restating it.

SCOPE DISCIPLINE. This instance was already caught and corrected; the record must not be inflated. No new enforcement script, no new `census-count.sh` subcommand, no lint, no hook, no test.

DONE WHEN.
1. `census-methodology.md` carries the new class in the shape of the existing three, with the measured example and both methods named.
2. The derived-percentage instruction is stated and tied to the Three-Part Rule.
3. Nothing but that file changed.
4. The file stays consistent with its own claim that `census-count.sh` is the shipped tool for the method: since the new class has no subcommand, it says so plainly.

---

### 593. Six amendments to plan-format.md and its checkers, in one pass
- **Effort**: medium
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 798
- **Plan**: [593_pinned_lean_challenge_signature_measurement/plans/01_six-plan-authoring-amendments.md]
- **Summary**: [593_pinned_lean_challenge_signature_measurement/summaries/01_six-plan-authoring-amendments-summary.md]

**Description**: Six amendments to the plan-authoring contract, made in one pass over `plan-format.md` so six records do not serialize on one file.

EDIT TARGETS (under `agent-system/extensions/`): `core/context/formats/plan-format.md`, `core/agents/planner-agent.md`, `core/context/guides/hard-mode-routing.md`, `core/scripts/validate-artifact.sh` (only if amendment 5 changes the checker), `lean/rules/plan-compliance.md`, `lean/scripts/lean-plan-compliance-check.sh` and its suite. State each rule's enforcement level (blocking or advisory) in the style of the file's existing enforcement-level subsections.

AMENDMENTS.
1. 593, measured pins. A pinned Lean Challenge signature is compiled sorry-free at plan time with the evidence recorded, or marked unpinned or gate-dependent. Define "measured" operationally (command, evidence, where recorded) and what the compliance checker does with an unmeasured pin. Statement Fidelity stays intact: the point is to surface the disagreement at plan time, not to permit weakening a pin.
2. 594 (archived), symmetric pairs. A phase claiming both directions of a pair, biconditional or round trip sizes and schedules each direction separately; an iteration or closure obligation on a landed primitive is its own named task item.
3. 595 (archived), decision gates. Goal Polarity gets a `conditional` value with defined check semantics, or the non-`refutation` workaround is named the sanctioned route. Choose one; the cheaper second may be correct. Existing `refutation` and mixed-polarity behaviour does not change.
4. 596 (archived), generated files. Generator-written files are a category distinct from hand-edited read-only ones, so a risk table and a phase's regeneration surface cannot disagree; settle how such a file meets the Scope-Hypothesis obligation and a sibling's `file_scope` claim.
5. 824 (archived), enumerated plans. Survey how often a light-tier plan exceeds the size target and what the overage is, then choose: an enumeration allowance in the guidance, a checker that measures the plan minus its enumerated regions, or no change. Do not raise the number until the observed size fits. If the checker changes, runs show it passing the measured 12,509-byte enumerated plan and still warning on a same-size prose plan; guidance and implementation state the same figure.
6. 566 (archived), `--deep`. Guidance says a verification criterion citing the dependency-cycle check must name `validate-state.sh --deep`, because Check D5 runs only in the deep block. No change to which checks run in which mode.

MEASURED FACTS [CARRIED-UNVERIFIED: tasks 593, 824]. A pin authored unmeasured was unprovable by exactly one hypothesis and forced a mid-task revision (iss_1794374793101_psy7sY). A light-tier plan for an 8-site edit landed at 12,509 bytes against a target of about 10,240.

DONE WHEN. All six rules are in `plan-format.md` with an enforcement level each; the Lean compliance suite and `validate-artifact.sh`'s existing tests pass.

---

### 552. Rewrite the two wait patterns around the measured 180 s foreground cap, and replace the copied agent-contract bullet with a pointer
- **Effort**: medium
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Plan**: [552_bounded_waiter_lint_beyond_rule_two/plans/01_bounded-waiter-rewrite-pointer.md]
- **Summary**: [552_bounded_waiter_lint_beyond_rule_two/summaries/01_bounded-waiter-rewrite-pointer-summary.md]

**Description**: Rewrite the two wait patterns around what the harness was measured to do, and make the copied contract bullet a pointer so re-propagation stops existing.

WHY. A foreground call is auto-backgrounded at about 180 s even with the Bash `timeout` raised to 600000, so the canonical waiter (`timeout 540 ... kill -0`) cannot run as documented.

EDIT TARGETS (under `agent-system/extensions/`).
- `core/context/patterns/bounded-build-waiter.md` (39,157 bytes) and `core/context/patterns/external-process-wait.md` (13,464 bytes): rewrite both around the measured cap and the harness's own background-plus-notification path, and shrink them.
- The `pid=$!` bullet copied verbatim into 25 agent contracts under `*/agents/`: replace each copy with a pointer to the pattern file.
- `core/scripts/lint/lint-agent-contracts.sh`: reconcile Checks H, K and M with the pointer form.
- `core/context/contracts/batch-gate-stage.md`, where it prescribes an output-capture form.

CARRIES (archived constituents).
- 641: no number in either file that is not measured or flagged as a safety margin; no surviving claim of a 600 s foreground budget. Its chained-bounded-segments prescription is replaced by the ruling above.
- 561: a bound is sized from the writer's worst case under concurrent load, not its solo runtime; output is captured by a direct file redirect, never a `tail -N` pipe, which also costs the `124` exit status.
- 454: the result-needed-this-turn criterion for choosing the foreground form is stated; a notification that arrived but was not consumed before the turn ended is named as its own failure shape.
- 642: no carrying contract holds a divergent copy, met by the pointer; `lint-agent-contracts.sh` passes.
- 552's own lint extension (`hooks/validate-bounded-waiter.sh` beyond Rule 2) is not built unless a violation recurs after the rewrite.

MEASURED FACTS.
- Auto-background at about 180 s despite `timeout: 600000` [CARRIED-UNVERIFIED: task 641, citing iss_1794369582063_zvzSyC in BimodalLogic].
- A 540 s run piped through `tail` gave no output when killed and finished at 900 s [CARRIED-UNVERIFIED: task 561].
- One dispatched subagent resumed on the harness notification, 2026-12-17, one trial [CARRIED-UNVERIFIED: task 901].

DONE WHEN. Both files state the measured cap and the notification path and are smaller than today; no agent contract carries a literal copy of the bullet; `lint-agent-contracts.sh` and `test-validate-bounded-waiter.sh` pass.

---

### 546. Diagnose the zero-result literature retrieval and settle the degraded-signal contract
- **Effort**: medium
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [546_literature_search_zero_result_degraded_contract/reports/01_zero-result-degraded-contract-diagnosis.md]
- **Plan**: [546_literature_search_zero_result_degraded_contract/plans/01_honest-degraded-on-empty.md]
- **Summary**: [546_literature_search_zero_result_degraded_contract/summaries/01_honest-degraded-on-empty-summary.md]

**Description**: Diagnose why a ranked literature query over indexed material returned nothing, and settle what the `degraded` field means on an empty result set. Two coupled items in `agent-system/extensions/literature/scripts/literature-search.sh`: item 2 is the signal that misled the caller about item 1, and its remedy depends on what item 1 turns out to be.

NOT A DATA REPAIR. Do not re-ingest, re-convert or re-chunk any source. If the diagnosis concludes a reindex is needed, state that and raise it.

ITEM 1, diagnosis first. `literature-search.sh` returned `degraded=true` with zero results for a query about the HWZ quasimodel construction, while a grep of the corpus source directory found the material [CARRIED-UNVERIFIED: task 546, iss_1791766528048_mRmvAU]. The sub-index `specs/literature-index.json` and the ranked search read different stores: presence in the former is not presence in the FTS5 database over chunk files. Settle which cause it was before changing code:
(a) the chunks were never indexed or the database is stale: a coverage problem whose fix is not in this script;
(b) the chunks are indexed and the query did not match: tokenization, query construction or ranking;
(c) an FTS5 error was swallowed into an empty result: check whether the envelope's `query_error` was populated and why the caller did not see it.

ITEM 2, the field. At three envelope-construction sites, `fallback_tier` is `'none'` whenever the result set is empty and `degraded = fallback_tier != 'bm25'`, so `degraded` is true on every empty result. A genuine zero-result and a degraded one are indistinguishable, which contradicts the comment above the first site. Choose in research, with every consumer of `degraded` and `fallback_tier` enumerated (the legacy bare-array envelope included):
- make the value honest: `degraded=false` when results are empty and `query_error` is null. This is an interface change;
- or keep the value and correct the contract: `degraded` is meaningful only when `results` is non-empty, with a stated rule for raw-JSON consumers.
Do not change `literature-briefing.sh`'s banner gate (`degraded` and a non-empty line array): it is the one guard that works. Its three banner variants (trigram_fallback, phrase_retry, generic) are preserved verbatim. A fourth banner for degraded-plus-zero-results, proposed by a record folded in here, is not adopted as written; it becomes applicable only once `degraded=true` on an empty set is reserved for real degradation.

DONE WHEN.
1. The diagnosis names (a), (b) or (c) with its evidence and says whether the FTS5 database covered the chunks.
2. If the cause was coverage, no speculative change was made to ranking or query construction, and guidance keeps the next caller from reading a coverage gap as a tool failure.
3. The field's code and its comment agree at all three sites.
4. A raw-JSON consumer has a stated, checkable rule for telling "nothing matched" from "retrieval broke", with the chosen shape and its reason recorded.
5. If the value changed, every consumer was checked or updated.
6. The banner gate is byte-identical to its current text, and the landed files carry none of the originating run's query strings or counts.

---

### 540. Record eight measured Lean facts in the lean extension's context
- **Effort**: low
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 533
- **Summary**: [540_lean_decide_authoring_and_probe_guard_facts/summaries/01_lean-decide-authoring-probe-guard-facts-summary.md]

**Description**: Record eight measured Lean facts as prose in the lean extension's context, so a planner pins the working form instead of discovering the failure. Nothing is broken: the deliverable is prose plus index wiring.

EDIT TARGETS (under `agent-system/extensions/lean/`): `context/project/lean4/patterns/tactic-patterns.md`, `context/project/lean4/domain/lean4-syntax.md`, `context/project/lean4/patterns/plan-authoring-gate-collisions.md`, `index-entries.json`. Facts 4 and 5 are elaboration behaviour, not tactic technique; site them accordingly.

FIVE FACTS (540), each stated with its working form.
1. `Decidable` synthesis under nested `Finset` binders: a membership test iff a further Finset-quantified test will not synthesize as a nested iff. Decide the inner quantifier separately and compare the two `Bool`s; factor each clause of a structure predicate into a named helper. Say why it is worth pinning in advance.
2. `set_option maxRecDepth` adds no axiom, in contrast with `native_decide`; a budget overrun is a hazard distinct from search-space size. Stated in one place, with a pointer from the other file.
3. The evidence-probe guard's printed total is the sum of its `WIRED` and `WIRED_REPO` arrays. State the relationship, not figures that drift. `check-evidence-probes.sh`, its arrays and every probe file stay unchanged.
4. A class at a coerced carrier does not synthesize, because instance search runs at reducible transparency. Pass instances positionally with `inferInstanceAs` at every application site; name the diagnostic shape (failed to synthesize an instance the reader knows exists).
5. A `def` by structural recursion over a multi-index inductive does not reduce by `rfl` (it goes through `brecOn`). Remedy: one simp-tagged equation lemma per constructor. Discriminating observation: a non-recursive sibling over the same inductive still reduces by `rfl`.

THREE CHECKLIST CONDITIONS (576, archived) for `plan-authoring-gate-collisions.md`, each with a trigger checkable before a criterion is written and the concrete command or marker form named.
A. A Verification Tier naming only build-shaped checks is silent about the repository's marker, index and linter-baseline gates; a full build covers none of them. Names all three trigger conditions.
B. A bracketed bundling binder plus a constraint named in prose owes a marker line; the marker vocabulary is closed; satisfying C34b alone can still fail C34a.
C. `lake-build-guard.sh` replays a recorded result within its 900 s window, so `--no-share` is needed when an edit is newer than the recorded result. Stated as that condition, not as a blanket flag. This is the window task 533 changes: write C against the landed behaviour.
No condition duplicates the checklist's existing Conditions 1 or 7.

DONE WHEN. Each fact is a separately checkable statement; every edited indexed file's `line_count` and keywords in `index-entries.json` agree with the file as landed; the prose carries no run-specific identifier or figure.

---

### 533. Three Lean guard repairs: the stale env-lean replay, a fixture-dependent Challenge pin, and the LSP index tier
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Plan**: [533_lake_build_guard_stale_replay_env_lean_file/plans/01_lean-guard-script-repairs.md]
- **Summary**: [533_lake_build_guard_stale_replay_env_lean_file/summaries/01_lean-guard-script-repairs-summary.md]

**Description**: Three repairs to Lean guard scripts, each a measured defect.

REPAIR 1 (533), stale replay. `lake-build-guard.sh build -- env lean FILE` replayed the previous run's captured output, with errors citing line numbers of FILE's old contents, after FILE was rewritten at the same path. The staleness fingerprint does not cover a file argument forwarded to `env lean`. Edit `agent-system/extensions/core/scripts/lake-build-guard.sh`; extend `tests/test-lake-build-guard.sh`. Acceptance: a failing-first test runs `build -- env lean FILE`, rewrites FILE at the same path so its outcome changes, re-runs the identical command without `--no-share`, and asserts the new outcome; the test is shown failing against the unmodified script. The header's staleness policy agrees in writing with the landed behaviour, so a reader of the header alone can predict the file-argument case.

REPAIR 2 (544, archived), fixture-dependent pin. `lean/scripts/lean-challenge-snapshot.sh` forces every matched declaration body to `sorry`, fixture `def`s included, so a gate statement mentioning a model-layer fixture cannot be pinned. Acceptance: the failure is reproduced against the source-store script and the summary names which elaboration step fails; one design option is implemented and the rejected ones recorded, stating what remains of the every-body-is-`sorry` invariant and why a challenge module still cannot smuggle in a proof; a fixture-dependent statement is expressible and mechanically checked; `test-lean-challenge-snapshot.sh` reports zero failures with a failing-first case; the exit-code distinction is implemented or its deferral recorded. Research report: `specs/archive/544_fixture_dependent_challenge_statement_pinning/reports/01_namespace-blind-name-matching.md`.

REPAIR 3 (550, archived), index tier. `lean_local_search` reported `index: unavailable` at research start, so every absence claim that round was grep-backed, and nothing carried that to the planner. `lean/scripts/lean-mcp-preflight-check.sh --dispatch-block` already injects a readiness block: change what its verdict line says, not the prose under it. Acceptance: a degraded index is measured, or its possibility surfaced, at dispatch start and reaches the planner in machine-readable form. The probe's contract holds: always exits 0, one line of valid JSON, warns and never blocks, silent on success.

DONE WHEN. All three suites pass with their failing-first cases, and `mcp-tools-guide.md` matches the landed probe behaviour.

---

### 437. Repair the Zotero sqlite-reconstruction export path: lost CSL fields and a shrink guard calibrated against a corrupt baseline
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: literature
- **Dependencies**: None
- **Plan**: [437_zotero_reconstruction_export_csl_and_shrink_guard/plans/01_zotero-reconstruction-fields-guard-provenance.md]
- **Summary**: [437_zotero_reconstruction_export_csl_and_shrink_guard/summaries/01_zotero-reconstruction-fields-guard-provenance-summary.md]

**Description**: Repair three measured defects in the Zotero export and search path. The immediate breakage was repaired by hand (a correct 1,556-entry export is installed); the tooling will reproduce all three on the next regeneration.

EFFICIENCY CLASS: (b) bounded cost -- paid once per export regeneration and per operator-invoked search or status call.

EDIT TARGETS. The Zotero export, status and search scripts under `agent-system/extensions/literature/scripts/` (paths in `file_scope`), and the `.zotero-library.meta.json` stamp they write.

DEFECT 1, lost fields. The direct sqlite reconstruction path emits only `citation-key`, `title`, `author`, `issued`, `keyword`, `abstract` and `attachments`: no `type`, `container-title` or `page`. Measured: searching the export for "Handbook of Modal Logic" returns nothing, while the live sqlite holds two chapters of it (`Higher Order Modal Logic`, Muskens, pp. 621-653; `6 Algebras and coalgebras`, pp. 331-426, DOI 10.1016/s1570-2464(07)80009-7). A chapter is unfindable by its book or series title, so a user can be told a work is absent when it is present. Fix: carry `type` (from `itemTypes.typeName`), `container-title` (from `publicationTitle` or `bookTitle`), `page` and `DOI` through the reconstruction.

DEFECT 2, shrink guard. The previous export held 4,042 entries, exactly the row count of the sqlite `items` table: it had enumerated 1,770 attachments, 670 annotations and 62 notes as entries, and 716 entries had no title. The true bibliographic count is 1,556. The guard blocked that correction as data loss, and `--allow-shrink`, which bypasses the check without evaluating it, was the only way through. Fix: validate baseline quality (fraction of untitled entries; a count equal to the raw `items` row count) before treating it as authoritative, and report which items disappeared, not only a count delta.

DEFECT 3, silent fallback. With no Zotero process running the local API probe returns HTTP 000 and the reconstruction path is chosen, correctly, but `zotero-export-status.sh` reports the result simply as fresh and `zotero-search.sh` returns zero results with no sign that container fields were never present. Fix: record the generating path in the meta stamp and have the status and search surfaces say so when the export came from reconstruction.

NOTE. `/home/benjamin/Projects/Literature/zotero-library.json` holds the corrected export. No copy of the corrupt 4,042-entry file was kept; the corruption is reproducible by running the generator before the fix. Re-verify every figure above against the tree as it stands [CARRIED-UNVERIFIED: task 437].

DONE WHEN. A reconstruction-path export carries `type`, `container-title`, `page` and `DOI`; searching it for "Handbook of Modal Logic" finds both chapters; the shrink guard tells a correction from a regression and needs no `--allow-shrink` to replace a baseline it can detect as corrupt; the meta stamp and both surfaces name the generating path when it was reconstruction.
