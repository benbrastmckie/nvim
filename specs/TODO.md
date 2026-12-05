---
next_project_number: 759
---

# TODO

## Task Order

*Updated 2026-12-05. Generated from state.json dependency graph.*

**Goal**: Make specs/ROADMAP.md generated (306, 307, 308, 313) so planning stops drifting, then push consent and admission posture.

**Dependency Waves**:
| Wave | Tasks | Blocked by | Topics |
|------|-------|------------|--------|
| 1 | 342,384,437,439,480,498,502,506,511,521,529,530,533,536,544,546,550,559,583,586,593,640,671,674,679,686,718,730,745,747,748,753,754,757,758 | -- | core-agent-system, extensions, literature, ... |
| 2 | 523,540,542,548,566,576,594,663,719,728,731,749,750,755,756 | 439,480,511,530,533,536,583,593,718,730,747,748,754 | core-agent-system, extensions, neovim, ... |
| 3 | 552,553,595,605,720,729,752 | 506,523,542,548,586,594,719,728,750 | core-agent-system, extensions, neovim, ... |
| 4 | 561,596,598,670,721 | 552,553,595,720 | neovim, orchestrator, agent-system |
| 5 | 454,655,672,722 | 561,598,670,721 | core-agent-system, neovim, orchestrator |
| 6 | 641,751 | 454,655 | orchestrator, agent-system |
| 7 | 642 | 641 | agent-system |

**Grouped by Topic** (indented = depends on parent):

### Core Agent System

439 [NOT STARTED] — Rule on the propagation model for the bounded-wait agent contract
480 [NOT STARTED] — Advisory detector for research tasks stranded at RESEARCHED...
  └─ 566 [NOT STARTED] — Document that the validate-state.sh cycle check requires...
502 [NOT STARTED] — Require research reports to enumerate generated doc-sync surfaces
506 [PLANNED] — Stop the bounded-waiter hook refusing a write whose prose...
521 [PARTIAL] — Fix the agent glob to match the -implement-agent.md variant
586 [PARTIAL] — Stand up the suite and gate wall-clock cost consumer: delete,...
  └─ 605 [NOT STARTED] — Flag an advisory known-failures roster row whose named suite...
745 [NOT STARTED] — Rule on the agent-system / core-agent-system topic boundary...
757 [NOT STARTED] — Fix backlog-prompt-filter.sh passing its proposals document...
454 [NOT STARTED] — State the result-needed-this-turn criterion for choosing the...
523 [NOT STARTED] — Make Gate 27 MISSING\_DECLARATION count call sites, not...
  └─ 605 [NOT STARTED] — Flag an advisory known-failures roster row whose named suite... (see above)

### Extensions

342 [HOLD] — Refactor the books extension's context corpus against the...
384 [NOT STARTED] — Adjudicate whether a books reconciliation postflight...
498 [HOLD] — Replace the email preference harvest tally substrate
747 [NOT STARTED] — Bash-to-TypeScript port pipeline: study the sf1-engine port,...
  └─ 749 [NOT STARTED] — Record that coherence governs slice boundaries and size is...
748 [NOT STARTED] — Offer to create a preparation task from /slice
  └─ 750 [NOT STARTED] — Define re-cutting a slice that already has an open pull request
    └─ 752 [NOT STARTED] — Give ss\_cmd\_next a series-order fallback when no slice id...
  └─ 756 [NOT STARTED] — Report per-slice gate greenness at /slice proposal time,...
728 [NOT STARTED] — Promote the Mathlib lint/CI toolchain cluster from cslib into...
  └─ 729 [NOT STARTED] — Generalize cslib's /vet into a repo-agnostic...

### Literature

437 [NOT STARTED] — Repair the Zotero sqlite-reconstruction export path: lost CSL...

### Neovim

583 [NOT STARTED] — Add a settings-defaults surface to the agent system loader picker
  └─ 663 [NOT STARTED] — Resolve the extension loader's project\_dir to the git...
718 [NOT STARTED] — Audit the himalaya UI tree and settle the notmuch.nvim...
  └─ 719 [NOT STARTED] — Install notmuch.nvim and build the notmuch data-layer adapter
    └─ 720 [NOT STARTED] — Port the preserved email UI layer onto the notmuch adapter
      └─ 721 [NOT STARTED] — Rewire the leader-m email keymaps and which-key surface
        └─ 722 [NOT STARTED] — Port retained tests, verify, and retire the himalaya tree

### Orchestrator

671 [HOLD] — Make the write-time and git-guard hooks two-root aware
674 [HOLD] — Build batch worktree cleanup, retention on partial batches,...
686 [HOLD] — Create the per-batch worktree and batch branch when isolation...
753 [NOT STARTED] — Make every batch-presenting surface agree with live...
655 [NOT STARTED] — Declare generated paths so they collapse in review
  └─ 751 [NOT STARTED] — Adaptive task orchestration in the core extension, for...
670 [HOLD] — Build the two-root contract in the dispatch composer and the...
  └─ 672 [HOLD] — Classify every remaining project-root consumer as code-root,...

### Agent System

511 [NOT STARTED] — Require git grep, not plain grep, for scope-hypothesis counts
529 [NOT STARTED] — Evaluate whether formal:logic implement routing should...
530 [NOT STARTED] — Land the three agent-system context extensions recorded by...
533 [NOT STARTED] — lake-build-guard replays stale result for env lean FILE
  └─ 576 [NOT STARTED] — Record the Lean verification-tier gate-naming rule, the...
536 [NOT STARTED] — Source-store-aware commit path and plan-time...
  └─ 540 [NOT STARTED] — Record five measured lean4 facts: the decide-synthesis...
  └─ 548 [NOT STARTED] — Harvest a plan's declared contingency files into file\_scope,...
    └─ 553 [NOT STARTED] — Name the typst-sync gate as the cause when...
      └─ 598 [NOT STARTED] — Provide a sanctioned in-dispatch remedy for a mechanically...
544 [NOT STARTED] — Make a fixture-dependent Lean gate statement expressible and...
546 [NOT STARTED] — Diagnose the zero-result literature retrieval and settle the...
550 [NOT STARTED] — Probe the Lean LSP index state at dispatch start and...
559 [NOT STARTED] — Stop one low-specificity shared path from producing...
593 [NOT STARTED] — Require pinned Lean Challenge signatures to be measured at...
  └─ 594 [NOT STARTED] — Size symmetric-pair phases and iteration obligations separately
    └─ 595 [NOT STARTED] — Define Goal Polarity semantics for decision-gate plans
      └─ 596 [NOT STARTED] — Separate generator-written files from hand-edited read-only...
640 [NOT STARTED] — Add a derived-percentage bug class to the census methodology...
542 [NOT STARTED] — Record the launch-side PID-fidelity condition on the...
  └─ 552 [NOT STARTED] — Extend the bounded-waiter lint beyond Rule 2 to the...
    └─ 561 [NOT STARTED] — Record the load-sized bound and the diagnostic-preserving...
641 [NOT STARTED] — Re-ground the documented foreground-wait cap and make the...
  └─ 642 [NOT STARTED] — Re-propagate the amended bounded-wait contract bullets to the...

### Sapience

679 [NOT STARTED] — Give a collaborator who does not use this extension picker a...
730 [NOT STARTED] — Make the Sapience capture/activation coupling seed once...
  └─ 731 [NOT STARTED] — Add a which-key keymap under the <leader>a Sapience group...
758 [NOT STARTED] — SF-1 picker: choose release or dev when launching SF-1

### Agent System Git Surface

754 [NOT STARTED] — Extend the /please grant mechanism to authorize pull-request...
  └─ 755 [NOT STARTED] — State merging explicitly in pr-prohibition.md instead of...

## Tasks

### 758. SF-1 picker: choose release or dev when launching SF-1
- **Status**: [NOT STARTED]
- **Task Type**: neovim
- **Topic**: sapience
- **Dependencies**: None

**Description**: Give the SF-1 launch in Neovim a picker between the release and the dev SF-1, in the manner of the Claude Code / OpenCode tool picker.

Today `:Sf1` (`<leader>as`, `lua/neotex/plugins/ai/sapience-plugin.lua`, `lua/neotex/plugins/ai/sapience/init.lua`) toggles one terminal running `sf1`, wrapped in `sf1_proxy.py`. Two different programs now exist on this machine and they share no code path:
- release: `sf1`, the vendor's line-based chat with the hosted vault (`~/.sapience/sf1.py`, a readline REPL), scoped with `--project <name>`.
- dev: `sf1-dev`, the OpenCode TUI with the SF-1 plugin and the task engine loaded, run from the mutable sf1-engine checkout on the Anthropic key and the local store. It is provided by `~/.dotfiles/packages/sf1-dev.nix` and takes its project from the working directory.

What:
1. Launching SF-1 with nothing running shows a `vim.ui.select` picker, in the style of stage one of `lua/neotex/plugins/ai/shared/picker/ai-tool-picker.lua`, with "SF-1 release" and "SF-1 dev". With one variant's terminal alive the same key toggles that terminal with no picker (the `smart_toggle` behaviour), and there is a stated way to reach the picker again to start the other one.
2. The dev variant runs `sf1-dev` in the project's working directory, never through `sf1_proxy.py` (the proxy inserts turn separators into the line REPL's output and has no meaning for a full-screen TUI). Whether it should pass any argument is settled by reading `sf1-v2/bin/sf1.ts` in `~/Projects/Sapience/sf1-engine`, not assumed.
3. Terminal keymaps (`lua/neotex/config/keymaps.lua`, `set_terminal_keymaps`): `is_sf1` is `cmd_str:match("^sf1")`, which also matches `sf1-dev` and would apply the readline rules to a TUI. The dev terminal needs the OpenCode-style handling (`<C-j>`/`<C-k>` as menu arrows, `<Esc>` behaviour checked against the TUI). While there, establish whether `^sf1` matches the styled release command at all, since that command begins with `python3 .../sf1_proxy.py`, and fix the classification if it does not.
4. The dev entry is absent, or says why it cannot start, when `sf1-dev` is not executable.
5. The `on_open` hook that hides a visible coding agent applies to both variants, and the two variants never share the sidebar at once.
6. `lua/neotex/plugins/ai/sapience/` stays free of any `neotex.*` require beyond the one backend line, so the directory remains liftable; host wiring stays in `sapience-plugin.lua`. `init_spec.lua`, the directory's `README.md`, the which-key description and the keymap table in `keymaps.lua` are brought up to date.

Acceptance: headless specs cover the command built for each variant (release proxied and project-scoped, dev unproxied) and the keymap classification of both terminals; by hand, the picker appears, each variant opens in the 40 percent right sidebar, toggling hides and re-shows a live session without restarting it, and `<C-h>` leaves either terminal to the left.

---

### 757. Fix backlog prompt filter arg strlen
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None

**Description**: Fix backlog-prompt-filter.sh passing its proposals document as a command-line argument, which exceeds MAX_ARG_STRLEN and fails the filter closed on any mature backlog

LANDING TARGET. agent-system/extensions/core/scripts/backlog-prompt-filter.sh (source store; the deployed .claude/scripts/ copy is byte-identical and regenerates from it).

SYMPTOM. The script exits 2 with its own fail-closed message: "ERROR: backlog-prompt-filter.sh: internal jq error -- fail CLOSED: .../jq: Argument list too long". Because it fails closed, every caller then treats EVERY non-genuinely-new, non-scope-blind verdict as prompt-worthy, so the AskUserQuestion backlog-check prompt fires on spurious sub-0.11 semantic-score matches at every single task creation. The filter's entire purpose -- suppressing low-confidence noise so the common genuinely-new case stays friction-free -- is therefore inoperative.

ROOT CAUSE, measured. Around line 296 the jq invocation passes the proposals document by value:
  RESULT="$(jq -c -n \
    --argjson proposals "$PROPOSALS_DOC" \
    --slurpfile live_arr <(printf '%s' "$LIVE_DOC") \
    --slurpfile archive_arr <(printf '%s' "$ARCHIVE_DOC") \
    ...
The two --slurpfile arguments correctly use process substitution, so they pass a short /dev/fd path and have no size ceiling. --argjson does not: it places the whole JSON document in the argv array.

The binding limit is MAX_ARG_STRLEN, the PER-ARGUMENT cap, NOT ARG_MAX. On Linux MAX_ARG_STRLEN is fixed at 32 * PAGE_SIZE = 131072 bytes and is not configurable; ARG_MAX on the measuring machine was 2097152, i.e. sixteen times larger and never the constraint. Raising ulimit therefore CANNOT fix this, and anyone diagnosing it from the "Argument list too long" text alone will reach for that first and be misled.

MEASUREMENT that establishes the threshold. Taken in the BimodalLogic repository at 104 active_projects entries: the audit document produced by audit-task-proposals.sh measured 162344 bytes for one proposal and 150597 for another, against the 131072-byte per-argument cap. Both exceed it, and the filter failed on both. The script is thus permanently broken in that repository and in any repository whose audit document passes roughly 128 KiB -- which scales with the size of the backlog, so every repository reaches it eventually and none recovers on its own.

SUGGESTED FIX, not prejudged. Pass the proposals document the same way its two siblings in the same invocation already do, via --slurpfile with process substitution, then read $proposals_arr[0] where the program body currently reads $proposals; or write it to a temp file and --slurpfile that. Either removes the argv ceiling. Whichever is chosen, audit the same file (and its siblings under extensions/core/scripts/) for any other --argjson or --arg whose value is a whole document rather than a scalar, since this defect class is latent wherever that pattern appears.

WORTH CONSIDERING during planning. The fail-closed posture is correct and should be kept -- it is what kept this defect merely noisy instead of silently admitting duplicate tasks. But the failure was invisible as a defect for as long as it has existed, because a fail-closed filter and a filter that is merely conservative look identical from the caller's side. A regression test that feeds the script a document comfortably above 131072 bytes and asserts exit 0 would make a recurrence visible; consider whether the fail-closed branch should also distinguish "the filter could not run" from "the filter ran and found everything prompt-worthy" in what it reports to its caller.

VERIFICATION. The script exits 0 and emits well-formed prompt_worthy_verdicts and counts on an audit document above 131072 bytes (reproduce by running audit-task-proposals.sh in a repository with a backlog of ~100 active projects, or by synthesising a document of that size). A task creation whose verdicts are all low-score no longer fires the backlog-check prompt. Existing behaviour on small documents is unchanged.

CONFIRMING CONTRAST, same script and same caller, only document size differing. In this repository the audit document for this very proposal measured 15972 bytes, below the 131072 cap, and the filter exited 0 and rendered its counts correctly (corroborated 0, weakly_corroborated 5, uncorroborated 45, prompt_worthy 0). In BimodalLogic at 104 active projects the documents measured 150597 and 162344 bytes, above the cap, and the same script exited 2 on both. Size is the only variable, which is what makes MAX_ARG_STRLEN rather than anything in the jq program the cause.

---

### 756. Report per-slice gate greenness at /slice proposal time, before any ref is built
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 748

**Description**: /slice evaluates greenness only AFTER each build: STEP 5 runs slice-greenness.sh per built slice. Nothing at proposal time tells the operator which slices will be red, so a division that cannot be green is approved and built before anyone learns it. TWO PARTS. (a) STEP 3/STEP 4 must state explicitly when greenness is UNVERIFIABLE in the current repository because `verification_scope.project_gates`/`closing_gate` is undeclared, instead of that surfacing later as a post-build exit-20 skipped-no-command report. (b) STEP 4's proposal table must report, per proposed slice, which declared gates would be red given `coupled_generated_surfaces` trigger matches, so the division can be revised BEFORE any ref is built -- the existing STEP 4 prompt family already offers approve / adjust bar / revise / cancel, and the report belongs beside the table those arms act on.

MEASURED EVIDENCE, from the proof-mode series in repository BimodalLogic (7 slices, pull requests 13-19, branch dev/m7-ladder-continuation against origin/main): every slice was approved and built with slice-greenness.sh skipped for want of a declared closing gate. The coupling that was never declared: module moves invalidate FormalSystem.lean (gate `lake exe mk_all --lib FormalSystem --check`), typst/generated/*.typ (gate typst-sync-check.sh, measured MISMATCH_COUNT=4), scripts/module-invariants-manifest.txt (gate check-module-invariants.sh C6, measured 11 unreachable live modules absent from the manifest; C5 separately measured 5 unresolved module paths in non-specs markdown plus 7 allowlist entries no longer occurring), and README `Last verified:` stamps (gate readme-lint.sh, measured 21 new stale dates on pull request 14 and 22 at the series tip). CONSEQUENCE: the repository-level slice at the top of the series ended up owning every regeneration, so pull requests 13-18 are red BY CONSTRUCTION; making them individually green would require all seven slices to each carry current copies of those same generated files, which guarantees conflicts on every future cascade and spreads each slice's ownership into its siblings' territory -- observed concretely as the top slice's own diff going from 31 to 52 files once the README restamps landed there.

MEASURED ABSENT 2026-12-03: zero occurrences of "greenness", "verification_scope" or "coupled_generated" among the project_name values in the global specs/state.json active_projects, so the proposal-time reporting surface is NEW SURFACE, not a repair of existing reporting.

WHAT IS ALREADY BUILT AND MUST NOT BE REBUILT: slice-greenness.sh itself, its per-slice `check --only <id>` form, its exit-20 skipped-no-command report, the `verification_scope`/`coupled_generated_surfaces` declaration schema in context/standards/repo-level-declarations.md, and the STEP 4 approve / adjust bar / revise / cancel prompt family. This record adds proposal-time REPORTING over those existing mechanisms; it does not add a new gate, a new refusal, or a new declaration schema.

RELATIONSHIP TO TASK 748, WHICH MUST NOT BE RESTATED: 748 owns the "offer to create a preparation task" prompt arm and explicitly leaves "the trigger conditions for 'preparation required'" to be defined. A division that leaves derived artifacts stale in every slice but the last IS such a trigger condition, so this record's part (b) output is the natural feed into 748's trigger definition. Do not re-implement 748's prompt arm here; do not define 748's trigger set here beyond supplying this one condition's signal.

NOT IN SCOPE, DELIBERATELY: declaring `verification_scope.project_gates` or `coupled_generated_surfaces` in any consumer repository. BimodalLogic declares neither, and context/formats/plan-format.md records `coupled_generated_surfaces` as declared by NO repository at all -- hence "provably inert everywhere it runs today". The BimodalLogic declaration is a separate, repo-local record the operator files from that repository with `/meta --local`, since a declaration's edit target is that repo's own project-root .claude-extensions.json.

MUST NOT RE-LITIGATE: task 749 (coherence governs slice boundaries, size is descriptive). This record is about gate greenness, never about slice size; an over-bar slice remains not a defect and the size bar remains descriptive reporting.

DONE WHEN: STEP 3/STEP 4 state the unverifiable-greenness condition explicitly at proposal time when the repository declares no closing gate; STEP 4's proposal table carries a per-slice predicted-gate-status column derived from `coupled_generated_surfaces` trigger matches; the existing STEP 4 prompt arms are unchanged in count and meaning; and scripts/tests/test-slice-series.sh covers both the undeclared-repository path and the declared-with-predicted-red path.

SOURCE STORE IS THE EDIT TARGET: resolve `.extensions.git.source_dir` and edit there; never hand-author under any `.claude/**` deploy tree, and redeploy afterwards under the bounded-wait idiom.

BATCH NOTE: this record shares write territory (commands/slice.md, scripts/slice-series.sh, scripts/tests/test-slice-series.sh) with tasks 748, 750 and 752. The backlog audit classed 750 and 752 as path-exact matches and 748 as a superset, with semantic scores of 0.043, 0.036 and 0.028 respectively -- path-identical, semantically distinct. All four are batch candidates for a single /orchestrate invocation, serialized rather than excluded.

AUDIT DISPOSITION, ALREADY DECIDED AT THE CONFIRMATION GATE -- DO NOT RE-OPEN: the backlog audit returned `superset-of-open` 748 slice_preparation_task_offer (shared: commands/slice.md, scripts/tests/test-slice-series.sh), `duplicate-of-open` 750 slice_recut_with_open_pull_request (exact, all three paths), and `duplicate-of-open` 752 slice_next_series_order_fallback (exact, all three paths); corroboration counts corroborated 3, weakly_corroborated 4, uncorroborated 45; passes.mechanical true, passes.semantic true. The user reviewed these and chose "new record, serialized with 748" over folding into 748.

ADDITIONAL, INDEPENDENT DELIVERABLE -- STEP 4a COMMITS THE PLAN IT WRITES. This part is deliberately NOT part of the greenness-reporting work above; it shares only the file. Do not blend the two narratives, and do not let either block the other.

THE LEAK (measured, repository sapience-app, session sess_1796445130_a3a940): STEP 4a of /slice --plan allocates a series_id, writes the approved candidate document to <plan_dir>/<series_id>.json, and STOPS, printing "next: commit and review the plan". The commit is left to the operator. plan_dir resolves via batch_admission_slice_plan_dir to the declared slice_plan_dir or the documented default .slice-plans -- which context/standards/repo-level-declarations.md defines as a TRACKED, repo-root-relative directory, deliberately never under specs/.orchestration/. The orchestrator's own state territory is exactly (specs, .claude-extensions.json, .memory), so a written-but-uncommitted slice plan sits outside it by construction.

THE CONSEQUENCE, MEASURED TWICE: the next /orchestrate invocation in that repository refused batch-wide at its first cycle-plan call. Second incident, the one that produced this record: a single dirty path, .slice-plans/release-line-1.json (+4/-185, a re-plan against a newly merged target), cost a one-task invocation its entire run -- pre-dispatch review reported 0 findings across all eleven classes, queue-check exited 0, and the refusal landed only after session mint, session-register and queue-register, so Move 4 and Move 5 both had to run for a run that could never dispatch. Note that the same two writers sit in one library: batch-admission-lib.sh resolves slice_plan_dir AND owns the state-territory constant that excludes it.

THE FIX: STEP 4a commits the plan file it just wrote, as its own scoped commit, via scripts/git-commit-scoped.sh with an explicit single-file pathspec -- never a directory or glob pathspec, per rules/git-workflow.md's over-staging prohibitions. The printed next-step line must then stop telling the operator to commit something that is already committed; it keeps the "review the plan, or edit it and re-run /slice --plan" guidance and drops the commit instruction. Research must settle three things before implementation: (i) whether the commit belongs on both the fresh-plan and the overwrite-an-already-matched-plan paths that STEP 4a names, or only the former; (ii) what the commit message convention is for a non-task-scoped artifact under rules/git-workflow.md's System Operations table, which has no slice row today; and (iii) whether a commit failure must leave STEP 4a's own "plan written" success line intact (the plan file is on disk either way) or must be reported as a partial outcome.

ALTERNATIVE CONSIDERED AND REJECTED, DO NOT REOPEN: moving slice_plan_dir inside the orchestrator state territory, so an uncommitted plan is exempt rather than committed. Rejected because repo-level-declarations.md defines slice_plan_dir as a tracked repo-root directory ON PURPOSE -- a division plan is a reviewable deliverable the operator reads and edits, not orchestrator runtime state -- and because the exemption would hide every future uncommitted plan rather than commit it.

NOT THIS RECORD'S CONCERN: how admission RESPONDS to a dirty tree it finds. That is owned separately and is being changed to a non-blocking warning with a cause guess; this record removes one cause, it does not touch the response. The two are independent -- closing this leak is worth doing even once the response is a warning, because a committed plan is the correct end state regardless.

AUDIT DISPOSITION FOR THIS ADDITION, ALREADY DECIDED AT THE CONFIRMATION GATE -- DO NOT RE-OPEN: proposed as its own record slice_plan_write_commits_itself, the backlog audit returned four subset-of-open verdicts all sharing exactly agent-system/extensions/git/commands/slice.md -- 748 slice_preparation_task_offer (0.028), 750 slice_recut_with_open_pull_request (0.044), 752 slice_next_series_order_fallback (0.033) and this record (0.026) -- with corroborated 4, weakly_corroborated 4, uncorroborated 47, passes.mechanical true, passes.semantic true. Path-identical, semantically distinct. The user reviewed these and chose to fold the fix into this record rather than file a fifth slice.md task.

DONE WHEN, FOR THIS PART: /slice --plan leaves no uncommitted file behind in slice_plan_dir on either of STEP 4a's write paths; the printed next-step line no longer instructs a commit that already happened; the commit uses an explicit single-file pathspec through git-commit-scoped.sh; and a fixture pins that a /slice --plan run followed immediately by a dirty-tree check finds slice_plan_dir clean.

---

### 755. State merging explicitly in pr-prohibition.md instead of leaving it inferable from rationale
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: Task 754

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/rules/pr-prohibition.md (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in the file landing under agent-system/**; both are permitted here in specs/**.

pr-prohibition.md scopes itself to agents not being able to "create pull requests, merge requests, or push to remote repositories". "Merge requests" there is the GitLab noun for the pull-request OBJECT -- i.e. creation -- so MERGING an existing pull request is nowhere named in its Prohibited Operations list. Its four numbered clauses cover pull-request/merge-request creation, pushing, submitting or altering a review or comment, and autonomous /slice invocation. Merging is absent from all four.

The consequence is concrete and was observed: an agent asked to merge a verified-green pull request had to INFER the prohibition from the Rationale section's "deployment-adjacent operations that require human judgment" and from the absence of any grant form, rather than reading it stated. That inference is fragile in both directions -- a different agent could as easily have inferred that merging, being unlisted, was permitted.

Add an explicit numbered clause giving merging's disposition and its scoped grant exception, matching whatever the /please merge-grant task actually implements, including the narrow --admin condition (grantable only when the sole unmet requirement is an approval the author cannot self-supply). Cover the four further operations that task adds (pull-request base retargeting, deleting a merged remote branch, closing a pull request without merging, and approving a pull request), and record the disposition of the approve operation per that task's finding on whether the existing gh_review grant class already reaches it.

Follow the file's established shape: each numbered clause states the prohibition, lists the concrete command spellings it covers, and carries its "**Scoped exception**" paragraph naming the grant class and the enforcing guard. Keep the note that the block holds in every extension load state where that is true.

WHY THIS WAITS ON THE MECHANISM TASK: the rule text must describe what was built, not what was proposed. The predecessor's final grant-form shape and the exact narrow --admin condition it implements are what this clause has to state.

BACKLOG AUDIT: covered-by-closed against remove_merge_command, git_extension_extraction and please_command_rule_and_docs -- all CLOSED. No open task collides with this file_scope.

---

### 754. Extend the /please grant mechanism to authorize pull-request merges and four further remote-write operations
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: None

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. The targets span TWO extensions -- git (agent-system/extensions/git) and core (agent-system/extensions/core) -- so do not assume a single source_dir; resolve each via .claude-extensions.json's source_dir. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

MOTIVATING CASE, measured not hypothetical. Pull request 12 in benbrastmckie/BimodalLogic was verified ready to merge -- CI run 47019215817 reported 10 of 11 gates PASS, the single FAIL (readme-lint.sh) being pre-existing on main and NOT a required status check, and the API reported mergeable=MERGEABLE. An agent still could not merge it. main's protection sets required_approving_review_count=1 with NO required_status_checks at all; reviewDecision=REVIEW_REQUIRED with 0 reviews; a pull-request author cannot self-approve. The merge needed the CLI merge subcommand with --merge --admin (enforce_admins=false, user has admin=true). The user was away from their computer and explicitly asked the agent to run it; the agent declined because no /please grant form covers a merge. Verified, ready work stalled on the user's physical presence. That is the gap to close.

SCOPE.

(1) A merge grant form inside /please -- single-use and HMAC-signed exactly as the push grants are. Bind the grant to pull-request number, head SHA, and merge method (merge/squash/rebase). Head-SHA binding is load-bearing, not decorative: a grant minted against one head must not authorize a merge after new commits land. Merge method must be bound too, because squash-vs-merge is not cosmetic in a stacked pull-request series -- a squash replaces the head commit's SHA and breaks every descendant slice's ancestry.

(2) --admin branch-protection bypass is GRANTABLE BUT NARROWLY, which is the user's decision on the central judgement call. It is authorized ONLY when the sole unmet requirement is an approval the pull-request author cannot self-supply. The sanctioned wrapper must inspect branch protection and reviewDecision at execution time and REFUSE when anything else is unmet -- a failing required status check, a merge conflict, a requested change, a draft pull request. The point is to cover the shape of the motivating case without becoming a general override of whatever main requires. Do not implement unconditional bypass; do not implement categorical exclusion.

(3) A guard blocking an ungranted merge, analogous to how guard-git-push.sh blocks an ungranted push, plus a sanctioned wrapper analogous to scripts/git-push-granted.sh. KNOWN WEAKNESS TO DESIGN AGAINST, recorded in this repo's own knowledge: the PreToolUse guard for pushes matches on the RAW TEXT of the Bash tool's command string, not on resolved git state. A merge guard built the same way inherits the same evasion surface -- CLI aliases, variable indirection, and a direct REST call (PUT against the /repos/{owner}/{repo}/pulls/{n}/merge endpoint) which never contains the CLI subcommand spelling at all. Match on the API endpoint shape as well as the CLI spelling.

OBSERVED DEMONSTRATION OF (3), recorded while this task was being created: writing this very description through a shell heredoc was BLOCKED by the existing guard-gh-write.sh hook, which pattern-matched prose text describing an approve subcommand as if it were an actual submission attempt and refused fail-closed on an unresolvable target. Two findings for research, both from one event: the raw-text matcher produces false positives on documentation as well as false negatives on indirection, and both failure directions are properties of the same design choice.

(4) Grant forms for four further operations, all four selected by the user:
- pull-request base retargeting (the CLI edit subcommand with --base) -- needed to restack a slice series; came up concretely while weighing whether to extract pull request 18 from its stack
- deleting a merged remote branch (low risk, commits already on the base; natural companion to a merge grant)
- closing a pull request without merging (reversible, but a visible state change others may react to)
- approving a pull request (the CLI review subcommand with the approve flag) -- FIRST CONFIRM, do not assume: the existing `review <owner/repo> <number>` grant (class gh_review, in core/hooks/guard-gh-write.sh) may already reach approve. Also confirm that GitHub's self-approval refusal makes it useless for the author's own pull request, which is exactly the motivating case. Report the finding either way rather than silently adding a redundant form.

CONSTRAINTS FROM THE CLOSED remove_merge_command RECORD -- both verified live, and both are hard:

- please-grant.sh's own header comment reads "Recognises exactly three literal prompt prefixes -- /please, /tag, /pr". That record deliberately narrowed it from four by removing /merge. The new capability MUST be a grant form INSIDE /please (e.g. `merge <number>`), and MUST NOT resurrect a /merge prompt prefix. If the header's count changes, change it honestly; do not add a fourth prefix.

- Three test files assert /merge's absence deliberately: test-milestone-review-handoff.sh lines 188 and 195, and test-orchestrate-conclusion-roadmap.sh line 505. That record's phase-5 handoff states these must NOT be touched. Do not weaken or delete them to make a new grammar pass.

- please-grant.sh:83 carries a mint arm shared between `merge` and `pr` (`if [ "$MINT_SOURCE" = "merge" ] || [ "$MINT_SOURCE" = "pr" ]`). That record CORRECTED its own plan here mid-flight: deleting that arm as written would have broken /pr minting. Read that arm before editing near it.

WHY THE CLOSED remove_merge_command RECORD IS NOT A CONTRADICTION, recorded so the next reader does not have to re-derive it: the /merge that record removed CREATED a pull request and was superseded by /slice. This task adds the ability to MERGE AN EXISTING pull request. Different operation, opposite direction.

BACKLOG AUDIT: both this proposal and its companion rule task returned covered-by-closed against remove_merge_command, git_extension_extraction and granted_push_sets_upstream_tracking -- all three CLOSED. The remove_merge_command relationship is resolved as non-blocking for the reason recorded immediately above. No open task collides with this file_scope.

---

### 753. Make every batch-presenting surface agree with live admission, so a presented /orchestrate command is never refused wholesale
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: None

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

ORIGIN: operator request after two /orchestrate invocations ended ZERO DISPATCH on an unrelated dirty tree. Operator's requirements, both standing: a batch the system presents as runnable must never turn out to be un-runnable; and uncommitted work elsewhere in the tree must not cost an operator a whole invocation.

WHAT HAPPENED, FIRST INCIDENT (measured, session sess_1796254398_0fc6bc, 3 tasks, 0 cycles, status partial):
1. The batch came from the authored roadmap (roadmap_milestones M4, batch 1, task_ids [501,513,717,524,688]). The batch itself was sound: 717 and 688 were ready, 524 is ordered behind 717 by an in-batch dependency edge.
2. Every surface that runs before dispatch passed it: orchestrate-predispatch-review.sh reported 0 findings in Class J (dirty-worktree advisory) because Class J only intersects each candidate's file_scope with the dirty tree; task-lock.sh queue-check exited 0; orchestrate-suggest-next-batch.sh --next-batch, run while the tree was still dirty, printed "task 717: admit", "task 688: admit" and "verified admissible when suggested".
3. The first orchestrate-cycle-plan.sh call then refused batch-wide: stop.reason = dirty_primary_tree, "6 tracked path(s) outside the state territory (specs, .claude-extensions.json, .memory) differ from HEAD". By then the session had been minted, session-registered and queue-registered, and Move 4/Move 5 had to run to completion for a run that could never dispatch.
4. The dirty paths were unrelated uncommitted work under agent-system/extensions/core and agent-system/extensions/git; none was in any batch member's file_scope, which is why the file_scope-keyed advisory was silent.
5. Separately, the authored batch still lists 501 (completed) and 513 alongside the live members; the suggester renders "omitting not-ready member(s): 501,513,524 -- rendering only the ready subset", so the command the roadmap shows differs from the command that can run.

WHAT HAPPENED, SECOND INCIDENT (measured, session sess_1796445130_a3a940, repository sapience-app, 1 task, 0 cycles, status partial): identical shape, single dirty path .slice-plans/release-line-1.json. Pre-dispatch review reported 0 findings across all eleven classes and queue-check exited 0; the first cycle-plan call refused dirty_primary_tree. The attributable writer was identified by hand afterwards: /slice --plan's STEP 4a writes the division plan to the tracked slice_plan_dir, prints "next: commit and review the plan", and leaves the commit to the operator -- so the command that creates the dirt is an agent-system command, and nothing told the operator that this was the cause. The leak itself is owned elsewhere (the slice_plan_dir writer's own record); this record owns only how admission responds to dirt it finds.

THE DEFECT, TWO HALVES:
(i) AGREEMENT. The dirty_primary_tree and off_integration_branch verdicts live in lib/batch-admission-lib.sh's whole-invocation gate (BATCH_ADMISSION_REASON) but are only consulted on the live cycle-plan path. The surfaces that PRESENT a batch as runnable -- the next-batch suggester, the roadmap batch-proposal lint, the pre-dispatch review, queue-check, and (to be verified in research) --dry-run -- do not consult them, so "admit" from those surfaces does not mean the invocation will be admitted.
(ii) PROPORTION. For a dirty tree specifically, a whole-invocation REFUSAL is the wrong response. Pre-existing dirt outside the state territory does not make a dispatch incorrect; it makes a dispatch's commit scoping hazardous. The proportionate response is to proceed and tell the dispatch what it must not touch, not to refuse the invocation.

DELIVERABLE:
(a) One shared verdict: every batch-presenting surface reads the same whole-invocation admission verdict the live cycle uses (reuse the existing predicate in batch-admission-lib.sh; do not add a second copy). When that verdict is a REFUSAL, the surface must say so up front, naming the reason and the remedy, instead of printing "admit"/"verified admissible". When it is the dirty-tree WARNING defined in (b), the surface must render the warning alongside the admit rather than suppressing either.

(b) Dirty tree becomes a NON-BLOCKING WARNING, carried into the dispatch. batch_admission_evaluate must stop returning verdict=refuse/reason=dirty_primary_tree. It returns admit, plus a structured warning object that orchestrate-cycle-plan.sh threads through orchestrate-build-dispatch.sh into every dispatch file composed for that invocation. The invocation dispatches normally. Three required properties:
  - SAFETY, the reason the gate existed: the warning text handed to the dispatched agent must name every pre-existing dirty path and state that those paths were already modified before this dispatch began, that the dispatch did not create them, and that they must never be staged by this dispatch's own commits. This is the warn-and-proceed replacement for the refusal's protection, and it composes with the existing under-stage-not-over-stage direction in context/standards/git-staging-scope.md and the git add -A / glob-pathspec prohibitions in rules/git-workflow.md. Research must confirm whether git-commit-scoped.sh already refuses an out-of-pathspec path strongly enough that this is belt-and-braces rather than the sole protection, and say which it is.
  - The first-cycle-only scoping of the existing dirty test is PRESERVED: the warning is computed once per invocation, on the first cycle, for the same reason the refusal was -- from the second cycle on, the invocation's own dispatches legitimately leave uncommitted work in the tree. A later cycle must not re-derive the warning and must not inherit a stale one as if it were fresh.
  - State-territory dirt (specs, .claude-extensions.json, .memory) stays exempt and produces no warning at all, exactly as it produced no refusal.

(c) CAUSE GUESS, fast and guaranteed-terminating. The warning carries a best-effort attribution per dirty path, built in a strict cost order, each layer optional and each falling back to empty rather than spending time:
  - LAYER 1, always runs, never fails: a path-shape heuristic classifying each dirty path into a small fixed set -- source store (resolvable against a source_dir in .claude-extensions.json), declared slice_plan_dir, repo declaration file, deliverable/source, test, unknown -- and stating the generic remedy for that shape. This layer is the guaranteed floor: it is pure string work against already-loaded declarations, needs no subprocess beyond what admission already runs, and must always produce a classification, "unknown" included.
  - LAYER 2, cheap attributions only: a known-writer lookup mapping a path shape to the agent-system surface that writes it and does not commit it -- the declared slice_plan_dir to /slice --plan's STEP 4a being the one measured instance. A static table consulted by lookup, never a scan.
  - LAYER 3, strictly bounded and strictly optional: whatever git provenance can be had in one bounded call (for instance the last commit touching each dirty path) to guess which command or session left it. This layer MUST be hard-bounded and MUST fail fast to empty -- no retry, no unbounded git walk, no per-path fan-out that grows with the dirty-path count. An empty layer-3 result is a normal outcome and renders as nothing, never as an error.
  The composed guess renders as a short line per dirty path. An unattributed path says so plainly; the warning never invents an attribution to fill the slot.

(d) META-TASK SUGGESTIONS. When layer 2 attributes a dirty path to a known agent-system writer that leaves its own output uncommitted, the warning additionally prints a suggested follow-up naming the writer and its source-store path, phrased so the operator can file it in the global source store ($CLAUDE_AGENT_GLOBAL_ROOT, default ~/.config/nvim) with /meta. SUGGESTS ONLY: this record creates no task, writes no specs/state.json entry, and dispatches nothing -- the same posture as the conclusion stage's channels (b) and (c). A path with no layer-2 attribution produces no suggestion.

(e) Refuse early, for the SURVIVING refusal only. off_integration_branch REMAINS A REFUSAL and is not weakened by (b): a tree on the wrong branch makes every commit land in the wrong place, which is not a scoping hazard but a correctness one. That refusal must be hit before session mint, session-register and queue-register, at the same site as the blocking queue-check, so a doomed invocation costs one line rather than a full Move 4/Move 5 pass. Research must establish whether --dry-run already reports it and close the gap if not.

(f) Presented command equals runnable command: an authored roadmap batch must not be rendered with terminal members or with members silently dropped; either the lint flags terminal/not-ready members in an authored batch as a finding that names them, or the render states the exact command that will run and why each omitted member is omitted (terminal vs. waiting on which predecessor). An in-batch-ordered member such as 524-behind-717 is legitimate and must remain includable in the command.

(g) Fixtures pinning every direction: dirty tree outside the state territory -> admission ADMITS, the warning is emitted once, it names every dirty path, it carries a layer-1 classification for each, and the dispatch file composed for that invocation contains the do-not-stage instruction; the same fixture with layers 2 and 3 yielding nothing -> still admits, warning still renders, no suggestion block, no error; a path matching the known-writer table -> the suggestion block names that writer; second cycle of the same invocation -> no re-derivation and no stale warning; state-territory-only dirt -> no warning at all; clean tree -> output unchanged; wrong branch -> still refuses, and now before session mint; authored batch with a terminal member -> flagged by name.

WHAT MUST NOT CHANGE: the state-territory exemption (specs, .claude-extensions.json, .memory); the first-cycle-only computation window; the Class J file_scope advisory's own narrower meaning, which stays as it is and is not merged into the new warning; off_integration_branch's refusal; and the under-stage-not-over-stage commit direction, which this record leans on rather than relaxes.

MUST NOT RE-LITIGATE: the dirty-tree gate's response is settled as warn-and-proceed by operator decision; do not restore a dirty-tree refusal, and do not add a flag to opt back into one. The cause guess is settled as layer-1-guaranteed plus cheap-only layers 2 and 3 with empty fallback; do not propose an expensive attribution pass.

RELATED CLOSED WORK (context, not dependencies): 409 advise_on_dirty_file_scope_at_admission (Class J), 669 integration_branch_admission_and_batch_worktree (origin of the whole-invocation gate), 739 authored_batch_preempts_next_batch_selection and 643 next_batch_suggestion_ignores_roadmap_ordering (authored-batch rendering in the suggester).

DONE WHEN: a dirty tree outside the state territory admits and dispatches, with one warning carrying per-path layer-1 classifications and whatever layers 2-3 cheaply yielded; every dispatch file from that invocation carries the named do-not-stage paths; an attributed writer produces a /meta suggestion naming its source-store path; off_integration_branch still refuses and now refuses before session mint; every batch-presenting surface agrees with the live verdict; an authored batch's rendered command equals its runnable command; and test-batch-admission-lib.sh plus test-orchestrate-cycle-plan.sh pin every fixture in (g).

WRITER SWEEP, MEASURED 2026-12-04 -- LAYER 2'S TABLE HAS EXACTLY ONE ENTRY TODAY. The sweep that established this, so the implementer neither re-runs it nor over-builds for it: (i) repo-level-declarations.md's declaration table carries exactly one key naming a tracked output directory outside the state territory -- slice_plan_dir; every other declaration is a read-only probe, gate, branch or mode. (ii) batch_admission_slice_plan_dir has exactly one producing consumer, git/commands/slice.md; its other three references are the resolver itself, its test, and the declaration doc. (iii) Every other agent-system write lands in one of three exempt places: under specs/ (inside the state territory), under .claude/ (a deploy artifact, excluded from git -- measured here via .git/info/exclude, not a repository .gitignore, which is itself worth noting since a per-repo check must not assume .gitignore), or committed by its own writer. git-snapshot.sh is the near-miss worth naming: its working-progress-{ts}.patch is deliberately NOT gitignored, per that script's own header, but it is written to specs/{NNN}_{SLUG}/ and is therefore exempt by location; its .git-snapshot-marker is separately gitignored.

CONSEQUENCE FOR (c) LAYER 2 AND (d): the known-writer table is a one-row static lookup, not a registry needing a maintenance process. Build it as such. It must still fail soft -- an unmatched path classifies at layer 1 and produces no suggestion -- because the table's value is that it stays correct when empty, not that it stays complete. Do not build a discovery mechanism, a writer-registration convention, or a lint that requires every writer to register.

---

### 752. Give ss_cmd_next a series-order fallback when no slice id matches a milestone id
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 750

**Description**: THE GAP. /slice STEP 4 explicitly admits a hand-authored plan whose slices are not one-per-milestone, in its own words, "whenever check passes". But ss_cmd_next (agent-system/extensions/git/scripts/slice-series.sh; the deployed copy reads at lines 1103-1135) walks roadmap_milestones in array order and tests `.slices[] | select(.id == $id)` against the milestone id LITERALLY. A plan whose slice ids are content names therefore passes check and then cannot be driven: next reports `NEXT <mid> declared=no state=-`, and /slice STEP 5's declared=no branch instructs the operator to stop without building. check passes; next cannot drive it. MEASURED ABSENT 2026-12-01: zero occurrences of "ss_cmd_next", "declared=no" or "milestone id" in the global TODO, so this is new surface, not a repair.

THE RESOLVED DESIGN DECISION, ruled by the operator 2026-12-01: the fallback triggers at DOCUMENT LEVEL -- only when NO slice id in the series document matches ANY open roadmap_milestones id. A milestone-keyed plan therefore keeps today's selection behaviour byte-identical; only a wholly content-keyed plan takes the new path. The per-milestone alternative (fall back whenever the specific milestone next would name has no matching slice) was considered and REJECTED, because it silently changes selection for a plan that mixes milestone-keyed and content-keyed ids. Do not implement the rejected reading.

MEASURED OBSERVATION that motivated it, from repository BimodalLogic on branch dev/m7-ladder-continuation against origin/main: 465 commits, 789 diff paths, 296 assignable after the standing specs/** holdback. A hand-authored 8-slice plan passed check clean (assigned=296 unassigned=0 in_two_slices=0) and then stalled at `NEXT M4 declared=no`. The milestone-derivation route was measured and is NOT a workaround for this case: of the eight open milestones (M4, M7, M12, M8, M9, M1, M10, M11) only M4 evaluates ready -- the rest refuse with member_partial_or_blocked or member_not_done -- so STEP 4's drafter would emit exactly ONE slice; M4's member file_scope union is 182 paths of which only 156 are on the branch, leaving 137 branch paths unassigned and 26 scope paths absent from the branch. The branch shape that forces the fallback (an accumulation spanning two CLOSED milestones plus two active ones) is ordinary, not pathological.

DONE WHEN: ss_cmd_next selects the first non-merged slice in series order when no slice id in the document matches any open roadmap_milestones id, leaving milestone-keyed selection byte-identical otherwise; /slice STEP 5's declared=no branch text is corrected, since it currently tells the operator that "a fresh STEP 4 draft is what continuing needs" -- an instruction that becomes wrong once the fallback exists; and scripts/tests/test-slice-series.sh covers BOTH the fallback path and the unchanged milestone-keyed path.

SCOPE DISCIPLINE -- MUST NOT: do not re-litigate the size bar, the over-bar advisory demotion, or the STEP 4 prompt arms. Those are owned by open records slice_coherence_governs_amendment and slice_preparation_task_offer respectively. This record owns one thing: the next-selection fallback and the STEP 5 text that documents it.

SOURCE STORE IS THE EDIT TARGET: resolve .extensions.git.source_dir and edit there; never hand-author under any .claude/** deploy tree, and redeploy afterwards under the bounded-wait idiom.

== BATCH NOTE ==

The declared dependency edge onto slice_recut_with_open_pull_request is a territory-serialization edge over an IDENTICAL file_scope, not a logical prerequisite. That record already carries exactly this kind of edge onto slice_preparation_task_offer, so the resulting chain serializes all three /slice code records on one write territory. They are batch candidates for a single /orchestrate invocation, serialized rather than excluded.

---

### 751. Adaptive task orchestration in the core extension, for comparison with the SF-1 task engine
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 655

**Description**: Give the Claude Code agent system the counterpart of the adaptive task management being built into the SF-1 task engine, so the two can be compared on the same tasks. It is for comparison only: orchestration is moving to SF-1, so this is the smallest change that makes the comparison fair, not a product line. SPECIFICATION: `vision/decisions/adaptive-tasks.md` in the sf1-engine repository (/home/benjamin/Projects/Sapience/sf1-engine), written by that repository's task `adaptive_tasks_design_record`; this task does not start before that record exists, and no dependency edge can express that across repositories. WHAT, each as that record rules it: (1) the next phase of a task chosen by one policy function in `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`, linear by default, with an adaptive policy selected by one named switch that is off by default; (2) the postflight in `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` reading an optional `next` proposal from the return metadata and the plan disposing of it against a budget and a depth bound, generalising the existing `needs_research` verdict; (3) `done_when` on a task and a deliver transition in `agent-system/extensions/core/scripts/update-task-status.sh`, with the fields added to `agent-system/extensions/core/context/schemas/state-schema.json`; (4) a split that leaves the parent live, with dependency edges onto its children, in place of what `agent-system/extensions/core/context/patterns/task-expand-mode.md` and `agent-system/extensions/core/skills/skill-spawn/SKILL.md` do to a parent, nothing new writing `expanded`; (5) the status values, the state fields and the task-directory formats staying as the shared contract of the sf1-engine record requires, so a task started on either harness finishes on the other. Edits go to the source store only; `.claude/` is regenerated. DONE WHEN: with the switch off every existing orchestration suite passes unchanged; with it on, a task that researches twice before planning, a task that delivers a report with no implement dispatch, and a split parent that delivers after its children each run end to end; a task that depends on a split parent waits instead of being handed to a person; and a state file written here under the switch is read and rewritten by the SF-1 kernel with no field lost.

---

### 750. Define re-cutting a slice that already has an open pull request
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 748

**Description**: Reslicing is often in order while pull requests are still open. MOST OF THIS IS ALREADY BUILT AND MUST NOT BE REBUILT: slices[].state covers proposed/built/pushed/open/merged; a content-based merged test recognises a squash merge; ss_resolve_unmerged_base resolves a base among unmerged declared dependencies; the derived base is re-derived when a dependency merges; a "continue <series_id>: n of m merged" resume path exists; and a stale plan already prints "Stale plan: re-run /slice --plan to update it before continuing." THE GAP is the open-pull-request case: what happens to a slice already in state "open" when --plan re-cuts the series so that slice's path set changes or it ceases to exist. DONE WHEN: the disposition is defined and implemented -- whether an open slice can be re-cut at all, what the operator is told when a re-cut would invalidate an open pull request, and how the already-merged prefix stays excluded from a fresh cut without being re-reviewed; and the suite covers it. CONSTRAINT: /slice must not close, reopen, or push to a pull request itself; every forge action remains the operator's, per the push and PR prohibition. SOURCE STORE IS THE EDIT TARGET: resolve .extensions.git.source_dir and edit there; never hand-author under any .claude/** deploy tree, and redeploy afterwards under the bounded-wait idiom.

== GROUNDING ALREADY ESTABLISHED -- DO NOT RE-DERIVE ==

The three originally reported defects (hub-file fusion, order_cycle misdiagnosis, closed-milestone selection) were all properties of review-stack-prepare.sh, which has been DELETED OUTRIGHT from the source store; the copy that produced those measurements is a stale deploy artifact in another repository dated 2026-11-25. The current builder (agent-system/extensions/git/scripts/slice-series.sh) has ZERO occurrences of union-find or shared_paths grouping. Do not reintroduce or repair any of that.

== BATCH NOTE ==

This record shares write territory with the sibling record slice_preparation_task_offer (agent-system/extensions/git/commands/slice.md and scripts/tests/test-slice-series.sh). The declared dependency edge onto it is a territory-serialization edge, not a logical prerequisite: the two are batch candidates for a single /orchestrate invocation, serialized rather than excluded.

---

### 749. Record that coherence governs slice boundaries and size is descriptive
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 747

**Description**: The operator ruled 2026-12-01 that slice boundaries are governed by natural coherence boundaries, and that the size bar is descriptive reporting only, never a gate: a coherent unit is never split to get under it, and an over-bar slice is not a defect. THE MECHANISM IS ALREADY ADVISORY AND THIS RECORD MUST NOT RE-LITIGATE IT: the over-bar-without-reason condition has already been demoted from a refusal to an advisory, commands/slice.md line 325 states that an over-bar slice is never a reason check or build refuses, and the interactive approve / adjust bar / revise / cancel sign-off is already built at STEP 4 recording a replaced bar as "chosen at prompt". What is unrecorded is the CRITERION: the decision record still frames the bar as the governing test with a recorded-reason escape, rather than as a report subordinate to coherence. DONE WHEN: a dated cross-document amendment note is applied to the size-bar decision in specs/decisions/slice-command-one-path-to-review.md stating the coherence-governs criterion -- an amendment note on the decision the record OWNS, never a competing record and never page-level version language; and task 655 (branch_aware_orchestration_and_squash_landing), which consumes the bar-as-refusal semantics, is reconciled with the amended criterion. The separate requirement that no slice absorb unrelated work still binds in full: relaxing size is not a licence to fuse.

NOTE FOR THE PLANNER: task 655 should gain a dependency edge onto THIS task rather than the reverse, since the criterion must land before 655 consumes it. That edge is therefore NOT declared as a dependency of this record.

---

### 748. Offer to create a preparation task from /slice
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: None

**Description**: When /slice determines that preparation is required before a reviewable series can be cut, it must OFFER to create a task for the user to research and prepare the slice, rather than stopping at a refusal or emitting a series the user then has to repair by hand. MEASURED ABSENT 2026-12-01: agent-system/extensions/git/commands/slice.md has zero occurrences of any create-a-task path (searched for "create a task", "/task", "preparation", "prepare"), so this is new surface, not a repair. The offer belongs in the existing STEP 4 prompt family, which already offers approve / adjust bar / revise / cancel and already records a replaced bar as "chosen at prompt"; add the task-creation arm alongside those rather than introducing a separate prompt. /slice is user-only, so the offer is always a prompt and the created task is an ordinary task: /slice never creates one on its own initiative and never dispatches work. DONE WHEN: the trigger conditions for "preparation required" are defined and implemented; the new prompt arm exists alongside the four existing arms; the created task's description is specified to carry enough series state that the preparation work is actionable without re-deriving it; and the suite covers the new arm. SOURCE STORE IS THE EDIT TARGET: resolve .extensions.git.source_dir and edit there; never hand-author under any .claude/** deploy tree, and redeploy afterwards under the bounded-wait idiom.

== WHY THIS SET AND NOT MORE (GROUNDING ALREADY ESTABLISHED -- DO NOT RE-DERIVE) ==

The originating request was to redesign /slice to fix hub-file fusion, order_cycle misdiagnosis and closed-milestone selection. Grounding established that ALL THREE were properties of review-stack-prepare.sh, which the closed record git_extension_extraction's successor work DELETED OUTRIGHT from the source store; the copy that produced those measurements is a stale deploy artifact in another repository dated 2026-11-25. The current builder (agent-system/extensions/git/scripts/slice-series.sh) has ZERO occurrences of union-find or shared_paths grouping. The over-bar refusal is already demoted to an advisory, and the interactive size sign-off already exists at STEP 4. Partly-merged-stack handling already exists (slices[].state, content-based merged test, ss_resolve_unmerged_base, base re-derivation on dependency merge, the continue-series resume path, the stale-plan prompt). None of that is to be rebuilt.

---

### 747. Bash-to-TypeScript port pipeline: study the sf1-engine port, design the translation extension, emit the work as a task batch
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: None

**Description**: Bash-to-TypeScript port pipeline: study the sf1-engine port, design the translation extension, emit the work as a task batch

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/** in /home/benjamin/.config/nvim, resolved via .claude-extensions.json's .extensions.<name>.source_dir. Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via .claude/scripts/deploy-headless.sh using the bounded-wait idiom (context/patterns/external-process-wait.md, context/patterns/bounded-build-waiter.md) -- never an unbounded foreground wait. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description.

== WHAT THIS RECORD OWNS ==

Three phases, three distinct deliverables:

1. RESEARCH -- a grounded study of a real, in-flight Bash-to-TypeScript port, not an abstract treatment of porting.
2. PLAN -- the design of a "translation" ADD-ON extension layered over the existing typescript extension at agent-system/extensions/typescript.
3. IMPLEMENT -- emit the build work as a dependency-wired batch of task records in THIS repository, ready to orchestrate as a unit.

This record writes NO extension file itself. The extension is DESIGNED here and BUILT by the emitted batch.

== THE EVIDENCE BASE (RESEARCH PHASE) ==

Ground every finding in one real port. The subject is the repository at /home/benjamin/Projects/Sapience/sf1-engine, which is at this moment porting its own Bash orchestration kernel to TypeScript under sf1-v2/kernel/. That repository is a SEPARATE checkout from this one: read it READ-ONLY and never write to it, including never writing a scratch file inside it.

Read specifically:

- Its specs/1*_*/ task artifacts for the kernel module records -- reports, plans and summaries. Twenty-nine such directories exist as of this writing (103, 110, 132-154). These carry per-module research findings, phase plans, carried-vs-dropped reference-case lists, and measured figures. specs/151_kernel_outcome_recovery/plans/01_kernel-outcome-recovery.md is the 193-case list named under question 2 below; specs/143_*, specs/144_*, specs/145_*, specs/147_* and specs/149_* reports each carry their own carried/dropped classifications.
- Its git history on the integration branch (currently integration/work). Each plan phase is one commit with a conventional message of the form "task {N} phase {P}: {name}", so real phase granularity, commit size and ordering are recoverable from the log rather than inferred from the plans' intentions.
- vision/decisions/task-engine-architecture.md -- the architecture record. This carries the layering discipline and the per-module gate.
- sf1-v2/diagnostics/checks/k-lints/module-map.json -- the module map. NOTE: this is NOT at sf1-v2/kernel/module-map.json; the map lives under the diagnostics lint tree, and sf1-v2/kernel/README.md (around line 89) and sf1-v2/diagnostics/README.md (around line 329) both point at it. Verify the path before citing it; it may have moved again.
- The shell/native seam: the SHELL_OPERATIONS list, which shrinks as modules land. Live sites are sf1-v2/kernel/src/engine/index.ts, sf1-v2/kernel/src/engine/shell/kernel.ts, sf1-v2/kernel/src/engine/README.md, and sf1-v2/kernel/test/engine/shell-kernel.test.ts.
- The per-module READMEs under sf1-v2/kernel/src/**, plus sf1-v2/kernel/README.md.
- sf1-v2/diagnostics/ -- the k-tier check battery, benchmark bands and coverage gate (checks/, gate-verdict.sh, baseline.json, known-failing.json, budgets.json under sf1-v2/kernel/bench/, history.jsonl). This is the worked example of how a port verifies equivalence with the scripts it replaces.

== THE FIVE QUESTIONS THE RESEARCH MUST ANSWER CONCRETELY ==

Q1. WHAT DOES A REPEATABLE PORT PIPELINE LOOK LIKE, STAGE BY STAGE, from a Bash script plus its Markdown contract to a typed module with tests, benchmarks, a case list and a gate? Derive the stages from what those records ACTUALLY DID, including what went wrong -- not from what a clean methodology would prescribe. Account for each of these failure modes, every one observed in that port:
  - Declared file_scope naming the wrong module directory names, so every research round had to emit a corrected scope.
  - Missing sibling ordering edges, discovered only at admission time.
  - Architecture-record and task-description divergence, with research agents repeatedly ruling "record over description".
  - Shared registration files -- one benchmark-registration module and one diagnostics README that every module must edit -- serializing a seven-task batch to width one.
  - Per-task closing gates dominating wall time: code phases of two to seven minutes against closing-gate phases of fifty to seventy.
State for each whether the pipeline design prevents it, detects it, or merely tolerates it.

Q2. HOW SHOULD EQUIVALENCE WITH THE REPLACED SCRIPT BE ESTABLISHED AND RECORDED? Study how those records enumerated reference cases from the shell test suites and classified them CARRIED vs DROPPED WITH A REASON PER DROPPED CASE. One module's list ran to 193 cases over seven suites: 126 carried, 67 dropped. Reconcile that figure against the artifact itself rather than restating it. Then study the shell/native seam that lets both implementations run side by side during cutover, and how an operation actually moves across it -- what has to be true for SHELL_OPERATIONS to lose an entry.

Q3. WHAT BELONGS IN THE TRANSLATION EXTENSION ITSELF -- skills, agents, context files, rules, scripts. Consider at minimum:
  - A port-research skill.
  - A port-planning skill that SIZES PHASES TO SURVIVE A DROPPED DISPATCH.
  - A port-implementation skill.
  - A case-list / equivalence contract.
  - A module-layering lint.
  - Context files covering the shell-to-typed idiom mapping: argument parsing; exit-code conventions; jq pipelines becoming typed data; flock becoming a typed lock; and the subprocess-spawning policy question of WHICH LAYER IS ALLOWED TO START A PROCESS.

Q4. HOW THE ADD-ON COMPOSES WITH THE EXISTING typescript EXTENSION. That extension's manifest declares dependencies: ["core"], task_type "typescript", and provides agents (typescript-research-agent, typescript-implementation-agent), skills (skill-typescript-research, skill-typescript-implementation), rules (typescript-rules.md), context (project/typescript, contracts), scripts (typescript-verify.sh plus its test), hard_contracts, keyword_overrides, merge_targets, and a verification-stage lifecycle hook at scripts/typescript-verify.sh. Settle what the add-on REUSES versus what it must ADD, and whether it declares typescript as a manifest dependency -- noting that dependencies auto-load silently, with circular detection and a depth limit of five.

Q5. WHAT THE AGENT SYSTEM ITSELF GOT WRONG WHILE DRIVING THE PORT, and which failures are fixable in the extension versus only in core. Named candidates, each observed:
  - Scope declared before research can know it.
  - proposed_file_scope feedback that UNIONS rather than REPLACES, so a corrected scope keeps the wrong entry alongside the right one.
  - Phase-blind collision admission that defers a PLAN-phase dispatch behind a sibling IMPLEMENTATION, even though a planner writes only under specs/.
  - Gates whose fixed timeouts and benchmark bands make them LOAD DETECTORS rather than correctness checks.
  - Transport-death accounting that charges a dropped dispatch to the work-cycle budget because the agent had already written its early metadata.
For each, rule extension-fixable or core-only, with grounds. A core-only ruling is a finding, not a deferral -- name it as such.

== THE DESIGN (PLAN PHASE) ==

The plan must specify the extension concretely enough to build from, with no design decisions left to the implementer:

- The manifest.json: name, version, dependency declaration, provides keys, any keyword_overrides for routing a port task by description, any lifecycle hooks, and any merge_targets.
- A PER-FILE INVENTORY: every skill, agent, context file, rule and script, each with its purpose in one line and its real source-store path under agent-system/extensions/<name>/.
- The routing-table entries the extension merges into the command tables and the context index (EXTENSION.md merge source, index-entries.json, opencode-agents.json where applicable).

== THE TASK BATCH (IMPLEMENT PHASE) ==

Emit the build work as task records in THIS repository, with dependency edges, so the batch can be orchestrated as a unit.

- Use the sanctioned creation path: scripts/state-write.sh with its audit-evidence gate, and scripts/update-task-status.sh --depends-on-add (or the edge_only preflight pair) for edges. NEVER hand-author specs/state.json or specs/TODO.md.
- --depends-on-add requires an operation/target pair resolving to the task's CURRENT status as a no-op replay; a not_started task takes `preflight <N> edge_only`.
- Run the backlog-reconciliation audit over the emitted proposals, as the multi-task creation standard requires (docs/reference/standards/multi-task-creation-standard.md, context/patterns/backlog-reconciliation.md), and carry its verdicts into the writes via --audit-verdict with each verdict's proposal.id set to the slug the write will use.
- Declare each emitted task's file_scope FROM THE DESIGN, not guessed -- and name shared registration files EXPLICITLY, since the research will have established that undeclared shared files are what serialized the batch being studied.
- Order the batch so shared-file contention is an explicit SEQUENCE OF DEPENDENCY EDGES rather than a chain of admission deferrals.

== PRIOR ART WORTH READING FIRST ==

Three closed records in this repository, cited by slug:

- slice_build_task_set -- the same shape as this record's implement phase: a record that produced a proposal packet, audit verdicts and a foreground runbook for a set of successor records and their edges (six successors, sixteen edges). Read how it structured that output, and note that its own summary records record-creation as owed by a FOREGROUND step rather than by the dispatched agent.
- file_scope_declaration_hygiene_remediation and narrow_coarse_file_scope_declarations -- both bear directly on the scope-declaration failure mode in Q1 and Q5. RECONCILE their findings with what the sf1-engine port independently hit, rather than rediscovering them.

== SCOPE BOUNDARIES ==

- This record writes no file under agent-system/extensions/**.
- Do not modify anything in the sf1-engine repository. It is read-only evidence.
- This record's file_scope declares specs/TODO.md and specs/state.json, which every task-creating record must write. It therefore collides in admission with the open records migrate_mis_sited_agent_system_tasks, migrate_mis_sited_agent_system_task_delta and delete_memory_extension_and_repoint_refs. DO NOT BATCH IT WITH THOSE THREE. The backlog audit's duplicate-of-open / subset-of-open / overlaps-open verdicts against those three are mechanical shared-path artifacts at semantic scores of 0.003-0.017, not subject-matter conflicts; no dependency edge is declared onto any of them.

== VERIFICATION ==

- The research report answers all five questions with citations to SPECIFIC files and commits in the evidence base, and states explicitly anything it could not verify rather than smoothing it over.
- The plan's per-file inventory is complete enough that each emitted task names real paths.
- Every emitted task validates: scripts/validate-state.sh passes, each has a non-null title and a declared file_scope, and the dependency graph is acyclic.
- The emitted batch's edges are present in specs/state.json, verified by READING IT BACK -- not by trusting the write's exit code.

---

### 746. Make the orchestration conclusion report readable in one second: landed, errors, next batch
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 739, Task 741
- **Research**: [746_conclusion_report_terse_default/reports/01_conclusion-report-terse-default.md]
- **Plan**: [746_conclusion_report_terse_default/plans/01_conclusion-report-terse-default.md]
- **Summary**: [746_conclusion_report_terse_default/summaries/01_conclusion-report-terse-default-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in /home/benjamin/.config/nvim (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Resolve the extension's own source_dir from <project-root>/.claude-extensions.json and edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh using the bounded-wait idiom (timeout 540, Bash tool timeout 600000 -- context/patterns/external-process-wait.md Rule 1). No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

=== GOAL ===

Make the /orchestrate conclusion report readable in one second: a one-to-two sentence plain-prose
account of what landed, bullets for anything that failed or needs the operator, and the next-batch
recommendation. Nothing else on screen by default.

=== THE OPERATOR'S OWN WORDS, 2026-11-29 ===

"I often find that the feedback I get after an orchestration completes is not the kind of
information I actually need. Instead of reporting as it does what exactly happened, but in a sort
of lengthy and descriptive manner, saying that it ran from research to plan to implement and so
on, none of these details are needed. All I need to know, and it's all way too long, I don't want
to have to read a paragraph, but want clean bullet points that summarize exactly what landed and
any errors. This should be something I can take in a second. Right now there's like wins and so
on. This is what I need then is a very clear, intuitive interpretation of the work that was
accomplished. And this should be written as a sentence, but like a single sentence or maybe two if
it's a lot of work. And it should be very intuitive to read. Then the fixes and follow-ups I don't
really need to hear about."

=== SETTLED BY THE OPERATOR AT A CONFIRMATION GATE -- NOT RE-OPENABLE ===

R1. THE DEFAULT REPORT KEEPS EXACTLY THREE THINGS: (i) what landed, as one-to-two sentences of
plain prose; (ii) anything that failed or needs operator attention, as bullets; (iii) the
next-batch recommendation. The operator was shown a details-toggle variant (terse default plus the
full report written to a file under specs/.orchestration/) and a landed-plus-next-batch-only
variant, and chose this one.

R2. ERROR REPORTING IS NOT TRIMMED. Failed tasks, the System Defects Detected rows, deploy-verify
failures, and the batch-gate verdict when it is not clean are operator-attention material and stay
in the default report under (ii). The brevity target applies to narration, never to a failure
signal. A silent failure reading as success is a worse defect than a long report.

R3. WINS, CHANNEL OUTCOMES, THE UNKNOWN-CLASS AND IMPLICIT-OPEN TALLIES, THE DEFER AND
IDLE-OVERLAP LEDGERS, AND THE ZERO-CONTRIBUTION LIST LEAVE THE VISIBLE REPORT. They are not
deleted from the system: channels (b) and (c) already record their proposals to specs/events.jsonl
for /telemetry --meta to consume in batches, and that recording is untouched. This record removes
them from the SCREEN, not from the evidence store.

=== MEASURED STARTING STATE ===

context/patterns/orchestrate-batch-results-template.md is 451 lines carrying twelve ###-level
sections (ZERO DISPATCH, Succeeded, Failed, Skipped, Admitted idle-overlap advisory, three
Deferred variants, Pre-Existing Deploy-Verify Failures, System Defects Detected, Batch Gate Stage
Result, Conclusion, Next Steps) plus the leading unheaded Verdict/why-account block. A completed
single-task run rendered a report with a wins list, six channel-(b) proposal classes, two tallies,
an idle-overlap advisory, a next-batch suggestion and a next-steps line -- the run the operator was
reacting to.

The leading Verdict/why-account block is ALREADY the right shape and is PRESERVED: the archived
record conclusion_report_verdict_and_why_account built it, sourcing the why-account write-side from
mt_state_file.task_summaries (persisted by scripts/orchestrate-cycle-postflight.sh) rather than
from any artifact read. Read specs/archive/738_conclusion_report_verdict_and_why_account/summaries/
before changing anything about that block. This record SHORTENS WHAT FOLLOWS IT; it does not
rebuild what precedes it.

=== DECIDE, DO NOT ASSUME ===

D1. Whether the twelve sections are deleted from the template, made conditional on having
non-empty content, or collapsed into the two surviving groups (landed / needs-attention). The
cheapest hypothesis is conditional rendering, since several sections already render only when
their ledger is non-empty -- confirm per-section which already self-suppress and which do not,
rather than assuming uniform behaviour.

D2. Whether the one-to-two sentence "what landed" prose is the existing why-account paragraph
reused under a tighter bound, or a distinct composition. If the why-account can carry it, do not
add a second prose field; if it cannot, state why in the record.

D3. Where the bound on that prose is enforced. The description-length bound on roadmap batch
entries (<= 100 characters, checkable per context/formats/roadmap-entry-template.md) is the
existing precedent in this system for a checkable prose bound; decide whether this one is
checkable the same way or is guidance only, and say which.

D4. What the report does on a MULTI-task batch where several tasks landed. One sentence per task
does not scale to eight; one sentence for the batch may lose which task did what. Settle this
explicitly -- the operator's "maybe two if it's a lot of work" is the stated tolerance.

D5. Whether the Next Steps block survives. It currently recommends /recap unconditionally. The
operator did not ask for its removal, but it is narration under R1's test; rule on it rather than
leaving it by default.

=== PRESERVE ===

The Context Flatness Constraint (skills/skill-orchestrate/SKILL.md): this record must not add a
reports/plans/summaries/handoffs read anywhere in the loop. Everything the terse report needs is
already on mt_state_file write-side, and the measured 995 B/cycle/task figure must not move.
Move 5's conclusion-stage body stays the sole emission site, Step 6 stays the sole renderer, and
the pending-marker/Stop-hook backstop mechanism is untouched. The spoken recap written by
orchestrate-recap.sh at Step 6 is already short prose and is the model for the tone this report
wants; it is not replaced by it.

=== ORDERING ===

Behind the sibling record authored_batch_preempts_next_batch_selection, declared as a dependency:
that record settles WHAT the next-batch recommendation contains (target width 3-7, dependency
edges, flag selection, and the roadmap/conclusion ownership line), and this record renders it. The
two share context/contracts/conclusion-stage.md and
context/patterns/orchestrate-batch-results-template.md, so the edge serializes shared file
territory rather than excluding either -- see context/patterns/batch-orchestration-guardrails.md's
"Batching Is the Default" section.

=== VERIFY BY ===

A real /orchestrate invocation's conclusion report fitting in a single screen with R1's three
elements present and R3's material absent; a FAILING invocation's report still carrying every R2
signal; test-orchestrate-cycle-postflight.sh and any template-conformance lint still passing;
generate-context-line-counts.sh --check clean; and deploy-headless.sh reporting a clean verify.

---

### 745. Rule on the agent-system / core-agent-system topic boundary and document it or fold the split
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None

**Description**: Rule on the agent-system / core-agent-system topic boundary and document it or fold the split

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (resolve via .claude-extensions.json). Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description.

THE GAP, MEASURED 2026-11-29. Two topics carry 68 of this repository's 107 active tasks between them -- agent-system at 40 and core-agent-system at 28 -- and no file anywhere under agent-system/** or the deployed .claude/context/** states what distinguishes them. A grep for the literal string "core-agent-system" across agent-system/ and .claude/context/ returns ZERO hits: the topic exists only as a value in specs/state.json's active_topics array and on individual task entries. Re-run that grep before acting; a single documenting sentence added since this was measured changes the shape of the work.

WHY THIS IS NOT COSMETIC. context/formats/task-order-format.md's "Topic Taxonomy" section states that topics are project-specific with no global hardcoded taxonomy, and that each project defines its own by adding a topic field per task plus an optional active_topics array for render order. That is the correct general rule and is NOT the defect. The defect is that this repository exercised that freedom twice for what may be one concept, and left no record of the intended distinction -- so every subsequent topic assignment is a guess, the two topics' tasks are visibly near-identical in shape (single-fix validator, gate, waiter-contract and lint items appear in both), and ROADMAP.md's own progress note already describes the undivided bucket as "still mixed".

RULE ON ONE OF THREE DISPOSITIONS, WITH GROUNDS. Do not assume which is correct; the evidence is the 68 task records themselves.
  (a) A REAL boundary exists and is simply undocumented -- e.g. core names what ships in the core extension while agent-system names the orchestration layer built on it, or one is source-store work and the other deploy-consumer work. If so, state the rule and classify every one of the 68 against it, reporting any record that resists classification rather than forcing it.
  (b) The split is STALE -- it tracked a distinction that no longer holds, or one topic was introduced as a rename that never completed. If so, fold one into the other and update active_topics plus every affected task entry.
  (c) The boundary is real but drawn in the WRONG PLACE, in which case name the correct line and the records that must move across it.
A BULK VERDICT IS NOT ACCEPTABLE OUTPUT for the classification half of (a) or (c): the ruling is per record where a record's siting is in question, each with its grounds.

LANDING TARGET. context/formats/task-order-format.md's "Topic Taxonomy" section, extended with this repository's own topic roster and the boundary rule chosen above -- OR, if disposition (b) is ruled, the same section recording that the roster is flat with a stated reason the split was folded. context/patterns/topic-assignment-pattern.md is the secondary target: its three assignment modes and its Mode C path heuristic table both currently route by file path alone and name neither topic, so whichever disposition is ruled, that heuristic must be made consistent with it or explicitly recorded as deliberately path-only.

SCOPE BOUNDARY. This record owns the topic roster's own coherence and its documentation. It does NOT own the milestone division of the undivided roadmap bucket, which the roadmap store's own aim field already assigns to a /roadmap run, and it does NOT re-decide the general no-global-taxonomy rule in task-order-format.md, which is correct as written. If the ruling implies a change to manage-topics.sh's behaviour rather than only to prose, say so and scope that change explicitly rather than widening silently.

VERIFICATION.
- A grep for each topic name across agent-system/** resolves to a stated rule, not zero hits.
- Every one of the 68 records either sits under a topic the documented rule places it in, or is named in the deliverable as an exception with grounds.
- specs/state.json's active_topics array and the documented roster agree exactly, with no topic present in one and absent from the other.
- manage-topics.sh's own suite passes, and deploy-headless.sh completes with verification clean.

---

### 743. Fix four small defects a consumer-repo batch surfaced: octal sequence parse, a wrong lookup comment, empty completion summaries, and the meta task-type anchor
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 740, Task 741
- **Research**: [743_four_small_defects_from_a_consumer_repo_batch/reports/01_four-small-defects-reproduction.md]
- **Plan**: [743_four_small_defects_from_a_consumer_repo_batch/plans/01_four-small-defect-fixes.md]
- **Summary**: [743_four_small_defects_from_a_consumer_repo_batch/summaries/01_four-small-defect-fixes-summary.md]

**Description**: Four independent, small defects, each with a measured reproduction. (1) validate-artifact.sh (about line 1001) evaluates a zero-padded artifact sequence number in an arithmetic context, where bash reads it as octal: `09: value too great for base`. It is non-fatal today (the script still exits 0) but the check it guards is skipped for sequence numbers 08 and 09; force base 10. (2) scripts/lib/task-lookup-lib.sh's header comment says an active_projects entry wins a duplicate project_number collision against the archive. Measured against jq, the archive entry wins, because from_entries/add lets the later-concatenated group overwrite. Decide which is intended and make the comment and the fold order agree. (3) Every completion in the batch logged 'WARNING: task completed with empty completion_summary (reason=NONE)': typescript-implementation-agent never writes completion_summary, so every completed task carries none. Either require it in the agent contract or have postflight derive it from the handoff summary. (4) scripts/lib/task-type-detect.sh classified two task descriptions about TypeScript code under a consumer repo's own source tree as `meta`, because the prose mentions an extensions/core/scripts path and the word specs; the strong-anchor rule for meta fires on a path mention alone. Narrow the anchor so a description that only cites such a path is not routed to the meta agents.

---

### 742. Act on a dispatched agent's idle notice that carries a stale dispatch_seq, and stop the dispatch watchdog exiting silently at its outer bound
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 741
- **Research**: [742_lead_side_idle_notice_rule_and_watchdog_outer_bound/reports/01_idle_notice_rule_and_watchdog_outer_bound.md]
- **Plan**: [742_lead_side_idle_notice_rule_and_watchdog_outer_bound/plans/01_idle-notice-rule-watchdog-outer-bound.md]
- **Summary**: [742_lead_side_idle_notice_rule_and_watchdog_outer_bound/summaries/01_idle-notice-rule-watchdog-outer-bound-summary.md]

**Description**: In one consumer-repo batch, seven implementation dispatches ended their turn waiting on a background verify-touched.sh or node --test run; the harness completion notification resumed none of them, and the lead had to confirm by pid that the run had exited and message each agent by hand. orchestrate-dispatch-watchdog.sh raised no alert for any of the seven. For an eighth dispatch that hung outright for 86 minutes, the watchdog reached its 3000s outer bound and exited clean with 'no stranded verdict observed', so the longest stall of the batch had no detector running at all. Two changes. (1) The mechanical signal the lead does receive is an idle notification from a dispatched agent while that task's .orchestrator-handoff.json still carries an older dispatch_seq than the one minted for this dispatch. skill-orchestrate/SKILL.md gives no instruction for it; state the rule (confirm no child process of the run is live, then re-prompt the same dispatch once, as the Abandoned Wrap-Up section already does for stall_suspected) so the lead does not improvise. (2) The watchdog must not exit silently at its outer bound while its dispatch is still unresolved: either keep watching, or write an alert row saying the bound was reached with the dispatch still open. This task is the lead-side and watchdog-side half; the agent-side bounded-waiter contract is separate work.

---

### 741. Classify a lead-stopped hung dispatch, stop a failed task from blocking its siblings through file scope, and prefer the in-flight task in an in-batch overlap
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [741_hung_dispatch_classification_and_failed_task_scope_release/reports/01_hung-dispatch-and-scope-release.md]
- **Plan**: [741_hung_dispatch_classification_and_failed_task_scope_release/plans/01_hung-dispatch-scope-release.md]
- **Summary**: [741_hung_dispatch_classification_and_failed_task_scope_release/summaries/01_hung-dispatch-scope-release-summary.md]

**Description**: Three loop-control defects around one event, all in the cycle-plan/postflight pair. (1) No sanctioned classification exists for a dispatch the lead stops because its agent hung (observed: 86 minutes with no file write, commit, process or reply to a message, still listed as running). orchestrate-cycle-postflight.sh sees a stale handoff and no commit in the dispatch window, returns verdict=failed, and the task is charged to failed_tasks; the same event passed as --transport-error true would have been an infra-exempt retry, and error-handling.md already names delegation_hang as an operational error. State in skill-orchestrate/SKILL.md's Move 3 how a lead-stopped hang is classified, and make postflight accept it. (2) The command contract says a failed task never blocks siblings in its own wave. It does: a task charged to failed_tasks is excluded from re-dispatch but stays non-terminal, so every sibling whose file_scope overlaps it is deferred with the reason file_scope overlap with non-terminal task #N (not in this batch), although nothing is executing the failed task and nothing will for the rest of the run. Two planned siblings were stranded this way with 18 cycles of budget unused. The convergence guard does end the run after three consecutive zero-dispatch cycles, but its message names a tie-breaker defect, a deploy checkpoint or a session chain as the likely cause and never the failed task the deferred tasks are waiting on. Either release a failed task's scope claim for the remainder of the invocation, or keep the deferral and make the stop message name the failed task and each task waiting on it. (3) When two in-batch tasks overlap on one shared file and both are eligible, the tie-break dispatched a planned, not-yet-implementing task and deferred the task already at 5 of 20 implementation phases, parking the in-flight task and its dependents for the other's whole implementation. Prefer the task already implementing.

---

### 740. Give file_scope widening a path with no status transition, and refuse an implementer's own postflight under orchestrator_mode
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [740_file_scope_widening_without_status_transition/reports/01_file_scope_widening_without_status.md]
- **Plan**: [740_file_scope_widening_without_status_transition/plans/01_file-scope-widening-without-status.md]
- **Summary**: [740_file_scope_widening_without_status_transition/summaries/01_file-scope-widening-without-status-summary.md]

**Description**: update-task-status.sh accepts --file-scope-add only on `postflight N research|plan|implement`, and the postflight:implement arm of map_status() finalizes the task to completed. An implementation agent that needs to widen file_scope mid-implementation (to admit a file its plan did not name, so git-commit-scoped.sh's containment check will stage it) therefore has no call that does not also complete the task. Observed in a consumer-repo batch: one implementer flipped its task to completed with 4 of 20 phases open and had to restore `implementing` by hand with a preflight call; a later implementer of the same task ran the same call at the end of its own dispatch, so the lead's orchestrate-cycle-postflight.sh found the task already completed and its landing verification was a no-op. Add a scope-widening invocation that performs no status transition and is usable while a task is in flight, and make a postflight status write refuse (or be ignored with a recorded defect) when it comes from an implementer running under orchestrator_mode rather than from the lead's own postflight. Update the implementation agents' contracts to name the scope-widening call.

---

### 739. Stop a stale authored roadmap batch from pre-empting the next-batch selection it short-circuits
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 738, Task 741
- **Research**: [739_authored_batch_preempts_next_batch_selection/reports/01_authored-batch-preempts-selection.md]
- **Plan**: [739_authored_batch_preempts_next_batch_selection/plans/01_authored-batch-preempts-selection.md]
- **Summary**: [739_authored_batch_preempts_next_batch_selection/summaries/01_authored-batch-preempts-selection-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in /home/benjamin/.config/nvim (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Resolve the extension's own source_dir from <project-root>/.claude-extensions.json and edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md) -- task numbers ARE permitted in this description and elsewhere under specs/**, which is exempt, but the DELIVERED files may not carry them.

=== GOAL ===

Make the conclusion stage end on a substantial, sequenced, topic-coherent next batch instead of a single task.

=== PRIOR ART THIS BUILDS ON, NOT DUPLICATES ===

Archived completed task 602 (conclusion_stage_next_batch_proposal_quality, specs/archive/602_conclusion_stage_next_batch_proposal_quality/summaries/01_next-batch-proposal-quality-summary.md) already added MAX_BATCH_OPTIONS=3, the additive joint-batch second pass, and the fail-closed `edges` approval key. Do not rebuild any of that.

=== MEASURED DEFECT ===

Observed live 2026-11-26 in the sapience-app repository, deployed copy verified byte-identical to the source store, so this is NOT a staleness artifact: two consecutive /orchestrate conclusions each rendered exactly ONE single-task suggestion ("/orchestrate 114", then "/orchestrate 107"), never a joint batch and never three options.

CAUSE: orchestrate-suggest-next-batch.sh's authored-roadmap-batch pass runs BEFORE the three mechanical selection-doctrine criteria and `return 0`s on a successful render (around line 473), short-circuiting them entirely.

The authored batches themselves are stale -- the run's own output read "Authored roadmap batch 1: skipped (every member not ready)" for four consecutive batches, then rendered batch 5 as a readiness-filtered subset of a single task. The advisory lint lint/lint-roadmap-batch-proposals.sh independently reports roughly 230 findings per run across 40 batches, nearly all Rule 1 shared-file-territory exclusions -- the same staleness from the other side.

=== DECIDE, DO NOT ASSUME ===

1. Whether a thin authored batch (a readiness-filtered proper subset below some width) should still pre-empt the mechanical criteria, or whether the two should be rendered side by side as labelled options.

2. How much of the roadmap-authoring half belongs to skill-roadmap/roadmap-agent versus this stage. BOTH write roadmap_milestones[].batches[] in specs/state.json, and conclusion-stage.md Step 5 explicitly forbids this stage from scaffolding or migrating because it has no approver. Settle the ownership line rather than adding a second writer.

3. Whether the ~230 lint findings should become a blocking authoring gate for roadmap-agent, stay advisory, or feed back as automatic batch repair.

=== PRESERVE ===

The `edges` approval key's fail-closed posture and its independence from every channel key (no channel approval satisfies `edges`, and `edges` satisfies no channel); Step 7's zero-proposed-edge skip; the declined-approval byte-identity invariant on specs/state.json; and Step 5's classify-only, never-scaffold posture.

=== SURFACES ===

scripts/orchestrate-suggest-next-batch.sh, scripts/orchestrate-conclusion-roadmap.sh, context/contracts/conclusion-stage.md Steps 5 and 7, and the roadmap_milestones[].batches[] authoring path (skills/skill-roadmap, agents/roadmap-agent).

=== ADJACENT, NOT DUPLICATE ===

Global task 665 (previous_work_section_in_generated_roadmap) touches the generated roadmap's output but concerns displacing a Previous-work record.

=== SECOND MEASURED DEFECT, 2026-11-29: THE AUTHORING HALF RENDERS UNRUNNABLE COMMANDS ===

Observed live in the sapience-app repository. `/orchestrate 125` was run exactly as that store's
generated specs/ROADMAP.md directed it, in its C1 batch 2 block, and could never have been
admitted: task 125's dependencies[] names 154, which is not_started and sits in a DIFFERENT
milestone (O1). scripts/orchestrate-cycle-plan.sh's eligibility pass (around line 1724)
classifies an unfinished OUT-OF-BATCH predecessor as one that can never become eligible during
that run, so the rendered invocation is structurally guaranteed to be refused. The user then
added further dependency edges, which cannot help -- more edges never make a task eligible.

SCOPE, counted the same day in that store: `orchestrate-suggest-next-batch.sh --next-batch`
reported "Authored roadmap batch N: skipped (every member not ready)" for ELEVEN consecutive
authored batches before reaching one it could render, and that one rendered a single task.
`lint/lint-roadmap-batch-proposals.sh` reported 487 findings across 49 batches in the same store
-- the ~230-across-40 figure recorded above has roughly doubled, so the advisory lint is tracking
a worsening condition nobody reads.

THREE CAUSES, EACH DISTINCT FROM THE CONCLUSION-STAGE SHORT-CIRCUIT ALREADY RECORDED ABOVE:

(1) agents/roadmap-agent.md's "Deciding Batches" section states no readiness rule, no
dependency-closure rule, and no MAX_TASKS awareness. Its one piece of composition guidance --
group by "a shared theme, a shared blocking relationship, a shared extension -- not an arbitrary
bucket of the next N ready tasks" -- actively pushes toward small thematic batches, and nothing
anywhere tells the agent that a batch holding no ready member renders a command that cannot run.

(2) A batch is confined by schema to exactly one milestone ("every batch sits under exactly one
milestone"), but dependency closure is a property of the whole open graph. A batch whose
predecessors live in another milestone is therefore UNREPRESENTABLE as a runnable batch.
Measured instances: 125 (milestone C1) behind 154 (O1); 136 and 134 (both P2) behind 154 (O1);
and on the ready side, 135 (R1) and 137 (O1) were the only two ready tasks in the whole
repository and could not be placed in one batch at all.

(3) scripts/roadmap-integration.sh already computes a per-member readiness token (its precedence
chain HOLD > IN FLIGHT > BLOCKED > PARTIAL > EXT-BLOCKED > blocked:N > ready, around line 170)
and then emits `/orchestrate <open ids>` unconditionally (around line 255), with no path that
suppresses or restates the command for a batch holding no ready member.

=== WHAT THIS ADDS TO THE DECISIONS ABOVE ===

Decision 2 (ownership of the roadmap-authoring half) must now settle three concrete questions,
not only the ownership line:

(a) Which batch-composition properties roadmap-agent must satisfy, and whether each is authored
and checked or mechanically derived: dependency-closed (every member's predecessors terminal or
in-batch), at least one ready member, and at most MAX_TASKS members.

(b) How a cross-milestone dispatch order is expressed, given cause (2). Decide between two
shapes rather than assuming one: EITHER a new generated section in the roadmap file carrying one
ordered dispatch queue computed over the whole open graph (milestones stay reviewable units and
the queue states the real run order), OR a schema relaxation letting a batch draw members from
more than one milestone. The first leaves the milestone/batch schema untouched and is the
cheaper hypothesis; it is not thereby the correct one.

(c) What the renderer does with a batch that has no dispatchable invocation: suppress the
`/orchestrate` line, or render it beside an explicit statement of the out-of-batch predecessor
blocking it. Silence and an unrunnable command are both defects; this picks the replacement.

=== A SEPARATE SMALL DEFECT, FIX HERE OR SPLIT OUT DELIBERATELY ===

scripts/orchestrate-batch-admit.sh reads only DIRECT dependencies[] edges when deciding whether
a file_scope collision is already ordered, so two transitively-ordered tasks still defer on a
shared path. Two measured instances in that store, both cleared by hand with a redundant direct
edge: 139 (deps [138], and 138 deps [137]) collided with 137 at `tools/checks/chk_prose.py`; 150
(deps [149], and 149 deps [148]) collided with 148 at `Dockerfile`. Each pair admitted
immediately once the direct edge was added. Decide whether the predicate should close over the
dependency graph, or whether the redundant direct edge is the intended authoring burden.

=== ADDITIONAL SURFACES ===

scripts/roadmap-integration.sh (the renderer's unconditional command emission),
agents/roadmap-agent.md's "Deciding Batches" section, context/formats/roadmap-entry-template.md
(the batch entry shape, should a closure or readiness field be introduced),
lint/lint-roadmap-batch-proposals.sh (its disposition under Decision 3 above, now at 487
findings), and scripts/orchestrate-batch-admit.sh (the transitive-edge question).

=== A FOURTH CAUSE, MEASURED THE SAME DAY: ORDER AND PLACEMENT, NOT ONLY COMPOSITION ===

After the batches above were re-authored to be dependency-closed, the regenerated
specs/ROADMAP.md STILL led the reader to the refused command: the first `/orchestrate` line in
the file, at line 92, was `/orchestrate 125`, while the two runnable invocations appeared at
lines 108 and 137. Two independent reasons, both separate from the three causes above:

(4a) `roadmap_milestones` array position is milestone order, and nothing ties that order to the
dependency graph. C1 sat at position 4 and O1 at position 7, even though O1's close-out (154) is
a predecessor of 125, 134, 136, 46, 80, 81 and 33, and transitively of the whole refactor chain.
A reader following the file top-down therefore met the one structurally-unrunnable command
first. Decide whether milestone order should be constrained by, or merely checked against, the
dependency graph -- a milestone every other open milestone waits behind should not render below
them.

(4b) `roadmap_context` renders in the file's LAST section, after every milestone's batch blocks.
The cross-milestone dispatch order recorded there -- the only place the real run order can live,
given the one-milestone-per-batch schema -- is thus the last thing a reader reaches, below every
per-milestone `/orchestrate` line it is meant to override. Decision (b) above must therefore
settle PLACEMENT as well as existence: an ordered dispatch queue rendered after the thing it
corrects is not a fix. The generated intro (goals, status table, one link) is the candidate
site.

Evidence that the prose-only remedy is insufficient: roadmap-agent was asked to make the
non-dispatchable batches say so, and did -- C1 batch 2's description became "No command until
154 lands" and its member annotation opens "not dispatchable" -- and `/orchestrate 125` was still
emitted verbatim directly beneath both, because the renderer's emission is unconditional and the
agent's write contract forbids it touching scripts. The authoring half cannot repair this
without the renderer change.

=== A FIFTH CAUSE, STATED BY THE OPERATOR 2026-11-29: NO TARGET WIDTH EXISTS AT ALL ===

Every defect recorded above describes a batch coming out SMALLER than it should. None of them
names the missing quantity that would make "too small" checkable, and the code confirms the gap:
`scripts/orchestrate-suggest-next-batch.sh` carries `MAX_TASKS=8` (around line 205) and
`MAX_BATCH_OPTIONS=3` (around line 277) and nothing else about width. There is no floor, no
target, and no signal distinguishing a one-task render that is correct from one that is a
selection failure. A renderer that emits a single task is therefore behaving exactly as
specified, which is why the prose remedies above did not move it.

OPERATOR'S STATED TARGET, in their own words: "typically I'd like to run at least 3 to, maybe
more, 5 or 7, if depending on how big the tasks are. It is important to only include a single
task when that's actually called for."

This settles the direction but NOT the mechanism. Decide, do not assume:

(5a) Whether the target width is a constant, a range, or a function of the candidate tasks' own
size (plan phase count where a plan exists, file_scope breadth otherwise). A fixed floor that
forces a fourth member into a batch of three large tasks would be a worse defect than the one it
replaces -- "depending on how big the tasks are" is part of the target, not a caveat on it.

(5b) What a below-target selection RENDERS. A batch that genuinely cannot reach the target
(because only two ready tasks exist, or because the only other ready members collide
irreconcilably) must say which of those two it is, so a narrow batch reads as a measured verdict
rather than a silent failure. A single-task batch must be able to state why it is correct.

(5c) Whether the target belongs to the mechanical selector, the authoring agent, or both -- and
if both, which one is authoritative when they disagree. This is Decision 2's ownership line
applied to width specifically; answer it there rather than opening a second ownership rule.

(5d) Whether `agents/roadmap-agent.md`'s "Deciding Batches" guidance is the right place for the
authored half. Its current composition sentence -- group by "a shared theme, a shared blocking
relationship, a shared extension -- not an arbitrary bucket of the next N ready tasks" -- is the
one instruction in the system that bears on batch width, and it pushes toward narrow batches
with no counterweight. Whatever target is adopted, that sentence is where the authoring half of
it lands or is contradicted.

Note the interaction with the dependency-edge work already in scope above: reaching a target
width of 3-7 will surface MORE unordered file_scope collisions, not fewer, so the
`--depends-on-add` edge proposal path and the transitive-edge predicate question recorded in
"A SEPARATE SMALL DEFECT" above become load-bearing for this cause rather than incidental to it.
The operator's framing is explicit that edges are the intended remedy: "where we should look to
add task dependencies if need be so that that batch can sequence properly."

=== A SIXTH CAUSE, SAME CONVERSATION: THE TWO HALVES DISAGREE ABOUT FLAGS ===

The batch schema ALREADY carries an optional authored `flags` field for a batch's rendered
`/orchestrate` line (`agents/roadmap-agent.md`'s "Deciding Batches" documents it;
`context/formats/roadmap-entry-template.md` carries its shape). Two measured problems with it,
both distinct from every cause above:

(6a) THE SUGGESTER NEVER READS IT. `scripts/roadmap-integration.sh` renders the field (around
line 256, appending the cleaned flag segment to the emitted command) but
`scripts/orchestrate-suggest-next-batch.sh` contains no occurrence of `flags` at all. A batch
the roadmap renders as `/orchestrate 1,2,3 --hard` is therefore recommended by the conclusion
stage as a bare `/orchestrate 1,2,3`. This is a concrete, mechanical instance of the
come-apart this record already exists to fix, and it is cheap to close once Decision 2's
ownership line is settled.

(6b) NOTHING SAYS WHEN A FLAG IS WARRANTED. The field's entire authoring guidance is "when the
batch's own nature calls for one", which states no criterion. The operator's stated intent is
that flag selection be part of the recommendation, not an afterthought: "using the flags
appropriately. For instance, running a task with Fable if it needs to be really a deep thinking
task, or using the --hard if you need the adversarial component, and the like really regimented
back and forth and careful execution."

Decide: which batch properties justify which flag, stated as a checkable criterion rather than a
disposition. The flag surface itself is already built and documented
(`docs/reference/standards/agent-frontmatter-standard.md` for the tier table and the independent
effort/model flag semantics; `context/guides/hard-mode-routing.md` for `--hard`'s own "when to
use" criteria, which is the existing prose this criterion should reuse rather than restate).
Do NOT add a new flag, a new routing mechanism, or a new agent -- this cause is satisfied by a
selection criterion plus the missing read in (6a).

=== WHAT IS DELIBERATELY NOT IN THIS RECORD ===

The shape and length of the conclusion stage's own rendered REPORT is a separate concern on a
separate surface (`context/patterns/orchestrate-batch-results-template.md`'s twelve sections) and
is owned by the sibling record `conclusion_report_terse_default`, which is ordered behind this
one so it renders whatever batch recommendation this record settles. This record owns WHAT the
recommendation contains; that one owns HOW the report around it reads. Do not edit the template's
section set here beyond what the next-batch render line itself requires.

---

### 735. Distinguish a transient blocker from a permanent one instead of length-counting both
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 473, Task 518, Task 556, Task 577
- **Research**: [735_transient_blocker_class_and_reevaluation/reports/01_transient-blocker-reevaluation.md]
- **Plan**: [735_transient_blocker_class_and_reevaluation/plans/01_transient-blocker-discriminator.md]
- **Summary**: [735_transient_blocker_class_and_reevaluation/summaries/01_transient-blocker-discriminator-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Resolve the extension's own source_dir from <project-root>/.claude-extensions.json (the key is nested PER EXTENSION: jq -r '.extensions.core.source_dir'; a top-level jq -r '.source_dir' returns null) and edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh using the bounded-wait idiom (timeout 540, Bash tool timeout 600000 -- context/patterns/external-process-wait.md Rule 1). No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

=== WHAT THIS RECORD OWNS: THE MISSING TRANSIENCE DISTINCTION IN blockers[] ===

blockers[] has no way to express that a blocker is TRANSIENT, and blocker_count is never re-evaluated. A self-clearing condition therefore gates a task permanently, and no ordinary dispatch can ever resume it.

MEASURED SYMPTOM, RE-DERIVABLE. An implement dispatch closed its final phase [PARTIAL] with one blockers[] entry recording that a sibling task held agent-system/extensions/core/scripts/deploy-headless.sh -- the exact script that phase must invoke -- on the shared working tree, evidenced by a live heartbeat in the sibling's .lock/holder.json and its .return-meta.json reporting in_progress. That condition has since cleared: the sibling reached completed, its .lock/holder.json is absent, its .return-meta.json reports implemented, and deploy-headless.sh is clean in the worktree. All four conditions the blocker itself named are now verifiably false. The task nevertheless still classifies needs_human on every subsequent /orchestrate invocation, and would do so indefinitely.

MECHANISM, PINNED. scripts/orchestrate-triage-classify.sh's `elif $status == "partial"` branch reads blocker_count from the handoff as a raw array length ($hinfo.blocker_count) and routes:

  if   $cont     -> group "implement"
  elif ($bc > 0) -> group "needs_human"
  else           -> group "implement"

There is no predicate, no expiry, and no re-check. Nothing distinguishes a blocker whose precondition can never be met -- where needs_human is the correct and intended routing, per context/contracts/wrap-up.md's "blocked vs. partial-with-blockers" subsection, which says so explicitly -- from a blocker that is a minutes-long concurrency stop on shared file territory, where it is wrong. The gate is right to exist; it fires on a class of thing it cannot see.

A COMPOUNDING OBSERVATION, NOT THIS RECORD'S TO FIX. The observed entry carried its own complete mechanical re-check procedure (the exact git status / git log / lock-holder / return-meta probes that would discharge it) in prose, in a `resolution` field that appears in no schema and that no reader consumes. The element-shape half of that problem belongs to the open records named under TERRITORY below; what THIS record takes from it is the design signal: the information needed to re-evaluate the blocker was already produced by the authoring agent and had nowhere schema'd to go.

=== SCOPE DISCIPLINE -- READ BEFORE PLANNING, DO NOT RE-LITIGATE ===

The open record titled "State the blockers[] admission contract and continuation-on-partial requirement at every handoff-authoring site" already considered a blunt mechanical guard as its candidate approach (C) and explicitly rejected it, on the stated grounds that "a guard that forces a continuation pointer whenever blockers exist would also break the legitimate external-blocker case wrap-up.md describes, where needs_human IS the wanted outcome." That ruling stands and must not be re-argued here.

This record's subject is the missing DISTINCTION itself -- precisely what would let such a guard discriminate the two cases instead of collapsing them. It is the complement of that record, not a competitor to it: that record states the admission contract for a blocker entry in prose at the authoring sites; this one asks what a blocker entry must CARRY for the classifier to tell a transient stop from a permanent one.

CANDIDATE APPROACHES -- weigh and choose in the plan, do not assume:

(A) A `kind` or `transient` discriminator on the blocker entry, read by orchestrate-triage-classify.sh's partial branch, with transient entries routing to implement (or to a bounded retry) rather than needs_human. Simplest to classify against; depends entirely on the authoring agent labelling honestly, with no way to verify the label.

(B) A machine-checkable predicate field carrying the re-check the authoring agent already knows how to write (the observed entry proves agents produce this content unprompted). The classifier, or a cheap preflight probe, re-runs it and drops the blocker when it passes. Strongest discrimination; raises a real question about what a classifier may safely execute, and the predicate language must be bounded rather than arbitrary shell.

(C) Rule that territory-collision stops do not belong in blockers[] at all -- they are a continuation case, since the remaining work is fully specified and only the moment is wrong. Smallest schema change and arguably the most honest modelling; needs a ruling on what the authoring agent writes instead, and interacts directly with the continuation-on-partial requirement the sibling record owns.

(D) An age or expiry bound on an entry, so a blocker older than some threshold stops counting. Cheapest to implement; weakest, since elapsed time is not evidence the condition cleared, and it would also expire a genuinely permanent blocker.

Whichever is chosen, state in the plan what happens to a handoff written before the change -- a blocker entry carrying no discriminator must keep its current needs_human routing rather than being silently reclassified in either direction.

=== TERRITORY -- SHARED, DECLARE EDGES RATHER THAN CLAIMING SILENTLY ===

The likely file territory is scripts/orchestrate-triage-classify.sh, docs/architecture/handoff-schema.md, context/schemas/orchestrator-handoff-schema.json and context/contracts/wrap-up.md. Several are shared with open records, so run the overlap gate and declare sequencing edges with update-task-status.sh --depends-on-add instead of taking a shared file silently:

  - The handoff-authoring-sites record (blockers[] admission contract and continuation-on-partial) declares handoff-schema.md and wrap-up.md, and owns the admission-criterion prose this record's discriminator must be described in terms of. Its own ruling is load-bearing for this one.
  - The validator record (validate-handoff.sh crash-as-false-negative and the canonical blockers shape) declares the schema file and owns the element shape. A discriminator field cannot be specified before the element shape is settled, so that record is almost certainly a predecessor rather than a sibling.
  - The record making a blocker-triggered aux plan-revision consumable by triage declares orchestrate-triage-classify.sh. Different subject, same file.

=== VERIFY BY ===

A fixture-level demonstration that orchestrate-triage-classify.sh routes a transient-labelled (or predicate-discharged) blocker-bearing partial to implement while continuing to route an unlabelled and a permanent one to needs_human -- all three in the same test run, since a change exercising only the new case is half-tested. Existing triage test cases extended, never replaced. The validator and schema conformed to whatever shape is chosen, rather than left to drift. deploy-headless.sh reporting a clean verify. Note that verify-touched.sh resolves run-all.sh from the deployed .claude/ mirror in preference to the source store, so a pre-redeploy gate run silently tests stale code -- redeploy first, or run suite files directly against the source store.
=== BACKLOG RECONCILIATION ===

scripts/audit-task-proposals.sh was run over this exact proposal before task creation. Verdict counts: covered-by-closed 98, duplicate-of-open 30, overlaps-open 3, scope-blind 49. The full verdict document is recorded on this entry's own audit_verdict field.

Highest duplicate-of-open semantic score is #518 at 0.523 -- ALREADY DISCRIMINATED pre-creation by reading #518 in full: it is the complement of this record, not a duplicate (see the SCOPE DISCIPLINE section above). Every other row scoring >= 0.50 carries shared_paths=none, i.e. diffuse corpus similarity rather than real duplication. Do not re-run the audit and do not re-litigate the #518 discrimination.

The three overlaps-open rows are #473, #519 and #556, each sharing one file.

EDGE RATIONALE. The three dependency edges (#518, #556, #577) were chosen at a confirmation gate and are SERIALIZING, on shared file territory plus two genuine logical components:

  - #556 is a predecessor because the blockers[] element shape must settle before a discriminator field can be specified.
  - #518 is a predecessor because it owns the admission-criterion prose the discriminator must be described in terms of.
  - #577 serializes on orchestrate-triage-classify.sh, the main file this record edits.

#472 is transitively serialized via #518. #473, #519 and #571 share only handoff-schema.md and were deliberately NOT given edges, following #518's own recorded precedent of not over-serializing behind single-file overlap on a large document.

=== PROVENANCE ===

Observed live in orchestrate session sess_1795662456_de6235 on 2026-11-26 while driving the please_confirm_remote_ref_probe record. Conclusion-stage evidence is already recorded in specs/events.jsonl as conclusion_proposal_recorded:

  - channel b, class "territory", citing {707, iss_1795655567178_hUvW0x}
  - channel c, class "unresolved task-domain blocker", citing {707, iss_1795659475795_9AA0wP}

---

### 731. Add a which-key keymap under the `<leader>a` Sapience group that toggles the current repository's Sapience capture on or off.
- **Status**: [NOT STARTED]
- **Task Type**: neovim
- **Topic**: sapience
- **Dependencies**: Task 730

**Description**: Edit target: `lua/neotex/` in this repository.

OWNER DECISIONS (settled, not open for research): (a) build the confirmation on the existing shared picker layer at `lua/neotex/plugins/ai/shared/picker/` — the layer `<C-CR>` drives via `ai-tool-picker.smart_toggle()` at `lua/neotex/config/keymaps.lua:294-316` — not a bare `vim.ui.select`; find the right entry point in that layer rather than assuming one. (b) Site it in the which-key `<leader>a` Sapience group, not as a top-level chord; leave `<C-CR>` unchanged. (c) It is a toggle, not an enable-only action: its purpose is re-enabling a repository that was added and later turned off, which only behaves predictably once the seed-if-absent change has landed — hence the dependency.

Requirements: (1) Resolve the repository root from the current buffer rather than the cwd (`vim.fs.root` or `git rev-parse --show-toplevel`); a buffer outside any repository is reported with no change made. (2) Read the exact-path entry for that root from `~/.sapience/config.json`'s `capture.projects` to show current state before prompting, distinguishing absent, disabled and enabled, and offer the opposite action. Use exact-path matching, matching the writer's own idempotence key, not the longest-prefix rule the read path uses. (3) Perform the change by shelling out to `sapience projects on|off <root>` asynchronously (`vim.system` or equivalent; never block the UI). Lua must never edit `~/.sapience/config.json` directly — the vendor CLI is the sole sanctioned writer, because that file is under a two-way sync with the app. (4) Surface exit status and output through the config's existing notification path, not `print()`; report plainly when the `sapience` binary is absent from PATH. (5) Surface, rather than work around, the hazard that the command must not run while an extraction holds `.run.lock`. (6) Pick a which-key letter that does not collide with an existing binding, with a descriptive label. (7) Carry test coverage in whatever pattern `lua/neotex/plugins/ai/sapience/` already uses (`init_spec.lua` exists there).

Done when the keymap reports the current state, toggles it via the vendor CLI on confirmation, reports the outcome, and does not fight the SessionStart hook.

---

### 730. Make the Sapience capture/activation coupling seed once instead of asserting forever, so the app panel and the local CLI become a genuine two-way pair.
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: sapience
- **Dependencies**: None

**Description**: Edit target: the sapience extension's source store at `agent-system/extensions/sapience/` (resolve via `.claude-extensions.json`'s `.extensions.sapience.source_dir`), never a deployed `.claude/**` copy.

The problem, already diagnosed — research verifies rather than re-derives it: `process_capture_set()` in `scripts/setup-sapience-mcp.sh` (authoring-time lines ~352-385) has an asymmetric steady-state check. For `value=on` it returns early only when the exact-path state is already `enabled`, so a `disabled` entry is treated as drift and overwritten with `on` at the next session start. The vendor client's own `capture_sync()` in `upload.py` is already fully bidirectional — it GETs `/v1/capture`, adopts the panel's edit when `panel_at` is newer, then POSTs the machine's own capture map back with `'from': 'machine'` — so app-to-local and local-to-app both already work, arbitrated by timestamp. The hook's re-assertion is the only thing defeating that, making extension activation silently outrank the app panel for any loaded repository.

The change: in the `on` branch, skip whenever the exact-path entry is anything other than `absent` — seed an entry only when none exists, and never overwrite an existing `enabled` or `disabled` entry. Keep `capture_state_for_path`'s exact-path (never longest-prefix) lookup exactly as it is; that distinction is load-bearing and documented in the script's own header.

OWNER DECISIONS (settled, not open for research): (a) the `off` branch stays asserting — unloading the extension still disables capture, since unloading is an unambiguous stop and is the safe direction. (b) Accept that a repository whose entry was deliberately turned off stays off across a reload of the extension, because the entry still exists; re-enabling is then an explicit action (the CLI, the app panel, or the companion keymap task). Document this rather than engineer around it.

Also in scope: update the hook-coupling test cases in `scripts/tests/test-sapience-mcp-registration.sh` (authoring-time capture-coupling cases 66-71 and writer capture-set cases 56-61) to assert seed-if-absent semantics, including the specific case that an existing `disabled` entry is left untouched for an active repository. Update the "Capture/Activation Reconciliation" subsection of `context/project/sapience/domain/per-repo-scoping.md`: its claim that routing writes through the vendor CLI means "no second writer exists to disagree with it" holds for byte-level serialization but not for intent, and the intent conflict is what this change resolves — state the new precedence plainly, as a dated amendment to the ruling that subsection owns. If an `index-entries.json` entry tracks that file's `line_count`, update it.

Cross-repository handover, not an edit: `~/.dotfiles/docs/sapience.md`'s "Adding a repository" section states "Turning capture off for a repository whose extension stays loaded therefore does not hold — unload the extension instead", which this change falsifies. That file lives in a different repository, so record the needed correction as an owner handover record under this task rather than editing it from here.

Done when an active repository with a `disabled` exact-path entry is left untouched across a session start, a repository with no entry still acquires one enabled, unloading still disables, the test suite passes, and `per-repo-scoping.md` states the new precedence.

---

### 729. Generalize cslib's /vet into a repo-agnostic standards-conformance gate in core
- **Effort**: large (3-6 hours)
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 728

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/{core,cslib}/** (resolve .extensions.core.source_dir / .extensions.cslib.source_dir from <project-root>/.claude-extensions.json; both are under /home/benjamin/.config/nvim/agent-system/extensions/ on this filesystem). Never hand-author under .claude/**, a gitignored disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md. REDEPLOY afterwards via deploy-headless.sh under the bounded-wait idiom (context/patterns/external-process-wait.md Rule 1). No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted in this description and elsewhere in specs/**.

=== THE CAPABILITY, AND WHY CORE LACKS IT ===

The cslib extension's /vet -- cslib/commands/vet.md (182 lines), cslib/skills/skill-cslib-vet/SKILL.md (405 lines) and cslib/agents/cslib-vet-agent.md (486 lines) -- implements a post-implementation standards-conformance gate that core has no equivalent of. Given one or more task numbers, it resolves each task's changed .lean files from git history, runs the repository's CI verification pipeline, checks the changed files against the repository's root standards documents, presents the violations it found for interactive selection, and creates scoped fix tasks behind a single approval gate. It is deliberately orthogonal to the task lifecycle: it changes no task status and operates on a task in any status.

Core's /review is not this. /review reviews code via code-reviewer-agent (or scout-agent for a brief); it does not gate a specific task's diff against the repository's own declared standards, and it does not emit fix tasks. The gap is real and the implementation to close it already exists -- in the wrong place, for one repository.

=== WHY IT BELONGS IN CORE, NOT LEAN ===

Nothing in the workflow is Lean-specific except the changed-file filter (.lean) and the particular CI commands run. The shape -- task numbers -> changed files from git history -> run the repo's checks -> compare against the repo's standards docs -> interactive violation selection -> scoped fix tasks -> commit -- is domain-neutral. Siting it in lean would deny it to every non-Lean repository that deploys this agent system and has standards documents of its own.

`slice_greenness_check_repo_agnostic` is the methodological precedent: a capability that existed only as a repo-local tool in one consuming repository, lifted into core. Follow its route.

=== WHAT HAS TO CHANGE ===

1. The hardcoded repository root. /home/benjamin/Projects/cslib is written literally throughout all three files, in command bodies, skill stages and agent instructions. Parameterize on $CLAUDE_PROJECT_DIR.

2. The literally-named standards documents. The command names cslib's four: CONTRIBUTING.md, NOTATION.md, ORGANISATION.md, CODE_OF_CONDUCT.md. Replace with discovery, so a repository is vetted against the standards documents it actually has. The BimodalLogic repository, for instance, has CONTRIBUTING.md, NOTATION.md and ORGANISATION.md at root plus docs/development/LEAN_STYLE_GUIDE.md -- overlapping but not identical, and the style guide is not at root.

3. The CI pipeline. cslib's seven-step order (cache get, build, checkInitImports, lint, lint-style, test, mk_all, shake) is one repository's. Decide whether the per-repo pipeline belongs in a repo-level declaration -- see core/context/standards/repo-level-declarations.md, which already carries `derived_artifact_probes` as a repo-declared `check_command` precedent -- or whether it is discovered from the repository's own CI workflow or verify script. The decision and its grounds are part of the deliverable. Note that the postflight boundary standard forbids build/verification commands in postflight except via a narrowly-scoped repo-declared `check_command`; a vet command is NOT a postflight body, so it carries no such restriction, but the declaration mechanism it should reuse is the same one.

4. The changed-file filter. .lean is cslib's. Make it a per-repo or per-invocation concern.

5. What cslib keeps. After the port, cslib retains only its own standards-document list and CI order as overrides, plus whatever genuinely cslib-specific violation classes its agent checks. The three large files collapse to a thin override, and cslib/manifest.json and cslib/index-entries.json are updated to match.

=== DESIGN QUESTIONS DELIBERATELY NOT PRE-DECIDED ===

- Whether the generalized command keeps the name /vet or takes one that reads less like cslib jargon.
- Whether the agent is a new vet-agent in core or whether core's existing code-reviewer-agent absorbs the role with a standards-conformance mode.
- Whether standards-document discovery is a fixed candidate list, a repo-level declaration, or a glob with a precedence order.
- Whether the fix-task creation path reuses the multi-task creation standard's components directly or keeps /vet's own lighter approval picker.

A dispatch is expected to settle these with recorded grounds, not to pick silently.

=== SEQUENCING ===

This task depends on the lint/CI promotion task: that task edits cslib/manifest.json and cslib/index-entries.json, which this one also rewrites, and it establishes what the lean extension knows about CI pipelines -- which informs how much of the pipeline knowledge this task needs to carry itself.

This is a design-and-port task, not a file move. It is sized Large deliberately.

=== DONE WHEN ===

A repo-agnostic standards-conformance gate is live in core with no hardcoded repository path and no literally-named standards document; its CI-pipeline and changed-file-filter sources are declared or discovered, with the mechanism's grounds recorded; cslib's three files are reduced to its own overrides with manifest and index updated; the four deliberately-open design questions are each settled with recorded grounds; and deploy-headless.sh reaches RESULT=landed_verify_clean.

---

### 728. Promote the Mathlib lint/CI toolchain cluster from cslib into the lean extension
- **Effort**: medium (1-3 hours)
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 530, Task 734

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/{lean,cslib}/** (resolve .extensions.lean.source_dir / .extensions.cslib.source_dir from <project-root>/.claude-extensions.json; both are under /home/benjamin/.config/nvim/agent-system/extensions/ on this filesystem). Never hand-author under .claude/**, a gitignored disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md. REDEPLOY afterwards via deploy-headless.sh under the bounded-wait idiom (context/patterns/external-process-wait.md Rule 1). No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

=== THE MEASURED GAP ===

The lean extension has no coverage of the Mathlib lint/CI toolchain. Verified by grep across the whole of agent-system/extensions/lean/: `lake shake` -> no hits. `lake lint` -> no hits. `lint-style` -> no hits. `docBlame` / `simpNF` / `unusedSectionVars` / `dupNamespace` -> no hits. "environment linter" -> no hits. `mk_all` -> two incidental mentions only (domain/sentence-translation-contract.md, patterns/plan-authoring-gate-collisions.md). `cache get` -> present only in comparator and version-management contexts, never as a build-cache model.

Consuming repositories already run exactly that toolchain. In the BimodalLogic repository, lakefile.toml sets `lintDriver = "batteries/runLinter"` and `weak.linter.mathlibStandardSet = true` (with a documented `weak.linter.unicodeLinter = false` opt-out), and .github/workflows/ci.yml runs `lake exe mk_all --lib FormalSystem --check`, `lake exe lint-style`, and `lake lint` against scripts/nolints.json. That repository also has its own `lake exe checkInitImports` executable for FormalSystem.Init. So the extension that drives every Lean dispatch there knows nothing about the gates its own work must pass.

The material already exists, written and tested, in the cslib extension. cslib declares `dependencies: ["core", "lean", "literature"]`, so anything promoted into lean is inherited by cslib and the cslib copy becomes redundant.

=== WHAT TO PROMOTE, AND THE EDIT EACH ONE NEEDS ===

Paths are relative to agent-system/extensions/.

1. cslib/context/project/cslib/standards/lint-prevention-rules.md -> lean/context/project/lean4/standards/
   REQUIRED CORRECTION, do not promote as-is: its Rule 3 reads "Declaration names MUST use lowerCamelCase (no underscores)". That contradicts cslib's own mathlib-style.md in the same extension ("Theorem names use lowercase with underscores: `foo_bar_baz`"), and it misstates Mathlib's `defsWithUnderscore` linter, which targets defs and instances, not theorems. Promoted unchanged it would instruct agents to rename theorems in a Mathlib-style tree. Narrow Rule 3's scope to the declaration classes the linter actually covers. Rules 1 (docstrings/docBlame), 2 (defLemma), 4 (verify `@[simp]` before adding/simpNF), 5 (minimal section variables/unusedSectionVars), 6 (namespace instances/topNamespace) and 7 (no redundant qualified names/dupNamespace) are generic and sound as written.

2. cslib/context/project/cslib/tools/linters.md -> lean/context/project/lean4/tools/
   Keep the three-category taxonomy: syntax linters run during `lake build`; environment linters run via `lake lint` or an editor `#lint`; text linters run via `lake exe lint-style`. Strip the Cslib/Init.lean shake-comment specifics and the cslib-specific disabled-linter table; state per-repo opt-outs as something the consuming repo declares rather than a fixed list. The taxonomy is load-bearing, not decoration: it is precisely why BimodalLogic's own `unicodeLinter` opt-out comment has to spell out that a text linter never runs during a build and is read only by `lake exe lint-style`.

3. cslib/context/project/cslib/tools/build-cache-strategy.md -> lean/context/project/lean4/operations/ (beside the existing long-builds.md)
   Keep the cache-key model: the Mathlib cloud cache is keyed on the lean-toolchain version AND the lake-manifest.json Mathlib commit, and both must match or `lake exe cache get` reports a miss and falls back to a full Mathlib recompile. Keep the invalidation triggers and the time table. Drop the upstream/fork-divergence worktree strategy -- that is a contribute-to-an-upstream-library concern, not generic Lean operations.

4. cslib/context/project/cslib/tools/lake-commands.md -> merge into lean/commands/lake.md, or land as a new file under lean/context/project/lean4/tools/; the siting is the implementer's call, recorded with its grounds.
   Keep the command inventory and its "when to use" column; drop the Cslib.lean / Cslib.Init specifics. `lake shake` is NOT in BimodalLogic's CI: include it as advisory import-minimization tooling, never as a gate.

5. PARTIAL promotion: cslib/context/project/cslib/standards/citation-conventions.md -> lean/context/project/lean4/standards/
   The mechanics are generic Mathlib-documentation convention: the BibKey display format `* [A. Author, *Title*][BibKey], location`, `## References` last inside the module docstring after Main definitions / Main results / Notation / Implementation notes, and references.bib hygiene (no duplicate keys, alphabetical order). BimodalLogic has references.bib at its root, so this lands on real substrate. BUT its BibKey-case claim must NOT be promoted as stated: cslib uses CamelCase (`Blackburn2001`) as a deliberate project choice, while BimodalLogic's keys are lowercase (`brastmckie2026construction`, `gabbay1994`, `burgess1982`) -- the Mathlib convention. State the key-case convention as per-repo, or an agent reading this will mass-rename an existing bibliography. Drop cslib's legacy-pattern conversion table and its "Current State" section, both of which describe one library's migration state.

=== ALSO IN SCOPE ===

- Update lean/manifest.json's `provides.context` and lean/index-entries.json for every promoted file.
- Delete or re-point the cslib copies, given the cslib -> lean dependency edge, and update cslib/manifest.json and cslib/index-entries.json to match. Any cslib file that cross-references a promoted path (mathlib-style.md, ci-pipeline.md, hard-mode-selection.md, reuse-first.md, notation-conventions.md, contributing-standards.md all reference one or more of them) must be re-pointed, not left dangling.
- Remove the "Literature Fidelity" and "Vacuous Definitions (PROHIBITED)" sections from cslib/rules/cslib.md: both are verbatim duplicates of sections in lean/rules/lean4.md, which cslib already inherits through its dependency on lean.

=== EXPLICITLY OUT OF SCOPE ===

These stay cslib-specific and MUST NOT be promoted. Each is keyed to Foundations/, Cslib.Init, cslib's three-notation-option scheme, or cslib governance: patterns/reuse-first.md, domain/notation-conventions.md, domain/project-organization.md, domain/contributing-standards.md, standards/mathlib-style.md, domain/hard-mode-selection.md, patterns/proof-structure.md, patterns/lint-fix-wave-assignment.md. cslib/rules/cslib-lint-fix.md also stays: its lint-driven targeting is useful but its activation keywords and `cd ~/Projects/cslib` commands are repo-bound, and re-siting it is not this task's scope.

=== THE PER-REPO PARAMETERIZATION IS THE WHOLE RISK ===

Three of the five files carry a claim true of one repository and false of another: the disabled-linter table, the BibKey case, and whether `lake shake` is a gate. Promoting any of them unparameterized puts repository-specific content into the shared source store -- the exact defect the open record `repo_specific_content_in_shared_source_store` exists to clean up for four other files. Follow that record's per-file route convention: for each claim, choose explicitly between stating it as a per-repo declaration and dropping it, and record the grounds that settled the choice.

=== DONE WHEN ===

Four files (plus the partial fifth) are live under agent-system/extensions/lean/, each with its stated correction applied; lean/manifest.json and lean/index-entries.json list them; the cslib copies are gone or re-pointed with no dangling cross-references and cslib's own manifest/index updated; the two duplicated sections are out of cslib/rules/cslib.md; every per-repo claim is parameterized or dropped with its grounds recorded; and deploy-headless.sh reaches RESULT=landed_verify_clean.

---

### 727. Extract the agent system's git surfaces into a git extension
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 723, Task 724, Task 725, Task 732, Task 733
- **Research**: [727_git_extension_extraction/reports/01_git-extension-extraction-boundary.md]
- **Plan**: [727_git_extension_extraction/plans/01_git-extension-extraction.md]
- **Summary**: [727_git_extension_extraction/summaries/01_git-extension-extraction-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET for anything under agent-system/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md; resolve the edit target by reading .extensions.core.source_dir from <project-root>/.claude-extensions.json and editing the mirrored path under it, never hand-authoring under .claude/**). REDEPLOY afterwards via deploy-headless.sh using the bounded-wait idiom (timeout 540, Bash tool timeout 600000 -- context/patterns/external-process-wait.md Rule 1). No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

=== AIM ===

Extract the git-related functionality that does not belong in the core agent system into a new `git` extension, so that core carries only the git machinery its own task lifecycle depends on. RESEARCH-FIRST: the extraction boundary must be determined by research, never assumed from the candidate list below.

=== CANDIDATE MEMBERS (to be confirmed, not assumed) ===

- `/slice` -- `commands/slice.md`, `scripts/slice-series.sh`, `scripts/tests/test-slice-series.sh`
- `/please` -- `commands/please.md`, `scripts/git-push-granted.sh`, `scripts/lib/push-grant-lib.sh`, `hooks/please-grant.sh`, `hooks/guard-git-push.sh`
- `/tag` -- `commands/tag.md`, `skills/skill-tag`

=== STRONG CANDIDATES TO STAY IN CORE ===

`skills/skill-git-workflow`, `scripts/git-commit-scoped.sh`, `scripts/git-commit-phase.sh`, `scripts/git-snapshot.sh`, `scripts/commit-source-store-path.sh`, and `scripts/task-landing-verify.sh` are load-bearing for every task's postflight commit (`scripts/orchestrate-cycle-postflight.sh` calls into them on every phase transition, for every task type). Research must confirm or refute each one individually rather than accepting this list. `hooks/guard-destructive-git.sh` is genuinely ambiguous -- it guards the commit path core depends on as well as the push path that would move -- and needs its own verdict.

=== EXPLICITLY OUT OF MEMBERSHIP ===

`commands/merge.md` is NOT moved. The accepted ruling specs/decisions/slice-command-one-path-to-review.md deletes that command outright rather than keeping it, and the open record `remove_merge_command` owns the removal along with the `merge` minting branch of `hooks/please-grant.sh`. Leave the file in core for that record to delete. Do not declare a dependency edge onto it: excluding the file is what keeps these two records out of each other's way, and that record carries an operator precondition (one real pull request opened by `/slice`) that must not be inherited here.

=== WHAT THE DESIGN MUST SETTLE ===

1. Per-surface verdicts: for every candidate above and every core-side script named, state whether it moves or stays, with the reason. Report honestly where a surface is not separable; do not move something merely to make the extension look complete.

2. The reference direction. A moved surface must be referenceable without creating a core-to-extension dependency. State the mechanism concretely, and show that core does not import, source, or hard-path any extension file.

3. The merged CLAUDE.md sections. `.claude/CLAUDE.md` is generated from loaded extensions' merge sources. Decide which of core's existing git-related sections (the `/slice`, `/please`, `/merge`, `/tag` rows of the Command Reference table, and any Git Commit Conventions prose) move to the new extension's own `merge-sources/claudemd.md` and which stay.

4. Rule disposition. `rules/pr-prohibition.md` (`paths: "**/*"`) and `rules/git-workflow.md` are auto-loaded natively by the harness whenever a touched path matches their own YAML `paths:` frontmatter glob -- a mechanism completely independent of the CLAUDE.md `@`-import list. Rule on whether each rule moves, stays, or splits, and account for what an unloaded extension does to the prohibition's coverage. A push prohibition that silently stops applying when an extension is unloaded is a failure mode the design must name and prevent.

5. Deploy and verification wiring: `manifest.json` `provides` entries, `index-entries.json`, the `deploy-headless.sh` path, and whatever `verify-deploy.sh` gates assert about the moved files.

6. The unload test, as an explicit acceptance criterion: with the `git` extension NOT loaded, core must deploy clean and every task type's research/plan/implement lifecycle must still commit normally through its postflight.

=== TERRITORY NOTES (no dependency edges) ===

The records `please_confirm_remote_ref_probe` and `tag_version_gate_unpassable_for_private_manifest` edit `/please` and `/tag` surfaces that would move; coordinate at research time rather than declaring edges. The open research-first record `audit_and_consolidate_git_management_surfaces` rules on whether the seven git-management scripts need to stay separate -- read its report if it has landed by then, but this record does its own boundary research and is deliberately not ordered behind it.

=== ORDERING ===

Behind the three open `/slice` feature records (`slice_plan_flag_durable_division`, `slice_greenness_check_repo_agnostic`, `slice_reviewer_selection`), declared as dependencies so the `/slice` files are settled before they move.

=== VERIFY BY ===

`deploy-headless.sh` reporting a clean verify with the `git` extension loaded AND again with it unloaded; `test-slice-series.sh` passing from its new home; the push-grant suite passing; a typed `/please`, `/tag` and `/slice` each resolving with the extension loaded and being absent with it unloaded; `generate-context-line-counts.sh --check` clean; and a full `/orchestrate` phase transition committing normally with the extension unloaded.

=== BACKLOG AUDIT (audit-task-proposals.sh, 2026-11-25) ===

208 `covered-by-closed`, 45 `scope-blind`, 17 `duplicate-of-open`, 8 `overlaps-open`, 3 `superset-of-open`. The real overlaps are the three open `/slice` feature records (`slice_plan_flag_durable_division`, `slice_greenness_check_repo_agnostic`, `slice_reviewer_selection`), addressed by the dependency edges onto all three so the `/slice` files are settled before they move; `remove_merge_command` at 0.44, addressed by excluding `commands/merge.md` from membership; and `audit_and_consolidate_git_management_surfaces` at 0.43, a related but distinct audit, addressed by citation. The remaining high-score verdicts carried zero shared paths and are the known weak-predicate false-positive class.

---

### 722. Port retained tests, verify, and retire the himalaya tree
- **Status**: [NOT STARTED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 721

**Description**: Port only the tests that cover carried-over UI modules, verify the new surface headless, then delete the himalaya tree and clear its stale references.

EDIT TARGET: Neovim Lua configuration under lua/neotex/plugins/ in this repository. These are deliverable Lua config paths, NOT .claude/** and NOT an agent-system source store -- the source-store/deploy-boundary rule does not apply to this record, and this repository is the correct siting because every path in file_scope exists on its own filesystem.

=== DECISION AND RATIONALE ===

Replace the Himalaya-CLI-backed local email plugin with yousefakbar/notmuch.nvim (v0.5.0 Sep 2026, last commit 2026-10-23, 83 stars, pure Lua). The local plugin is ~46k lines across 128 files built against Himalaya CLI v1.2.0; the CLI has since moved toward JSON/REPL/MCP consumers and broken compatibility repeatedly -- v2.0.0 removed `account configure`, which this plugin calls, and removed built-in OAuth/keyring; a 3.0.0 changelog entry dated 2026-11-25 renames `--json` keys to camelCase. The official pimalaya/himalaya-vim is 30 commits and its README asks for new maintainers.

=== SUBTREE SIZES, MEASURED 2026-11-25 ===

ui/ 10,185 lines / 17 files; test/ 12,468 / 51; data/ 4,793 / 7; core/ 3,863 / 13; commands/ 3,326 / 8; features/ 2,551 / 7; sync/ 2,188 / 5; config/ 1,983 / 6; utils/ 1,880 / 7; setup/ 1,157 / 2; migrations/ 394 / 1.

=== STANDING CONSTRAINT (applies to every record in this series) ===

The ~/.dotfiles email wrapper binaries (email-census, email-classify, email-unsubscribe-extract, email-archive-confirmed, email-delete-confirmed) and the aerc querymap review flow MUST keep working untouched; aerc remains the fallback client. The backing stack stays mbsync + notmuch + msmtp with the maildir at ~/Mail (Gmail and Logos accounts), declared in ~/.dotfiles/modules/home/email/.

=== USER'S EXPLICIT SCOPE REQUIREMENT ===

PRESERVE AND IMPROVE the UI developed in the himalaya tree. The UI layer is salvaged and re-pointed at the adapter; this is NOT a clean-slate adoption of notmuch.nvim's own buffers.

=== BACKLOG AUDIT (audit-task-proposals.sh, 2026-11-25) ===

No genuine duplicate and no closed-task coverage. Every verdict returned is low-confidence noise against unrelated agent-system records (max semantic 40-46%, zero shared paths) -- the known weak-predicate false-positive class. This is the first email-client record in the backlog; nothing else in it touches lua/neotex/plugins/tools/himalaya/ or a notmuch surface.

=== AIM ===

Port the retained tests, verify the new email surface, and retire the himalaya tree. This is the record that actually deletes the old code, and it does so only after verification passes.

=== TESTS ===

From the 51-file, ~12,468-line himalaya/test/ tree, port ONLY the tests covering UI modules actually carried over. Drop those covering the removed CLI-coupled layers -- a test for a deleted layer is not evidence of anything. The port manifest's preserve list is the criterion.

=== VERIFICATION ===

Confirm the new surface loads and functions under nvim --headless, asserted against observed behaviour rather than inferred from a return value. Verification precedes deletion, not the reverse.

=== RETIREMENT ===

Then, and only then: delete lua/neotex/plugins/tools/himalaya/ and lua/neotex/plugins/tools/himalaya-plugin.lua, and clear stale himalaya references from the config docs and READMEs.

=== REGRESSION CHECK (required, not optional) ===

Confirm the ~/.dotfiles email wrapper binaries and the aerc querymap review flow still work untouched. This is the negative control for the whole series and must be asserted, not assumed.

=== DONE WHEN ===

The retained tests pass; the new surface loads headless; the himalaya tree and its plugin entry point are gone with no dangling references in docs or READMEs; and the wrapper binaries plus aerc flow are demonstrably unaffected.

---

### 721. Rewire the leader-m email keymaps and which-key surface
- **Status**: [NOT STARTED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 720

**Description**: Reconcile the shared <leader>m prefix now that the Himalaya bindings are gone, and register the notmuch UI entry points as one coherent email group.

EDIT TARGET: Neovim Lua configuration under lua/neotex/plugins/ in this repository. These are deliverable Lua config paths, NOT .claude/** and NOT an agent-system source store -- the source-store/deploy-boundary rule does not apply to this record, and this repository is the correct siting because every path in file_scope exists on its own filesystem.

=== DECISION AND RATIONALE ===

Replace the Himalaya-CLI-backed local email plugin with yousefakbar/notmuch.nvim (v0.5.0 Sep 2026, last commit 2026-10-23, 83 stars, pure Lua). The local plugin is ~46k lines across 128 files built against Himalaya CLI v1.2.0; the CLI has since moved toward JSON/REPL/MCP consumers and broken compatibility repeatedly -- v2.0.0 removed `account configure`, which this plugin calls, and removed built-in OAuth/keyring; a 3.0.0 changelog entry dated 2026-11-25 renames `--json` keys to camelCase. The official pimalaya/himalaya-vim is 30 commits and its README asks for new maintainers.

=== SUBTREE SIZES, MEASURED 2026-11-25 ===

ui/ 10,185 lines / 17 files; test/ 12,468 / 51; data/ 4,793 / 7; core/ 3,863 / 13; commands/ 3,326 / 8; features/ 2,551 / 7; sync/ 2,188 / 5; config/ 1,983 / 6; utils/ 1,880 / 7; setup/ 1,157 / 2; migrations/ 394 / 1.

=== STANDING CONSTRAINT (applies to every record in this series) ===

The ~/.dotfiles email wrapper binaries (email-census, email-classify, email-unsubscribe-extract, email-archive-confirmed, email-delete-confirmed) and the aerc querymap review flow MUST keep working untouched; aerc remains the fallback client. The backing stack stays mbsync + notmuch + msmtp with the maildir at ~/Mail (Gmail and Logos accounts), declared in ~/.dotfiles/modules/home/email/.

=== USER'S EXPLICIT SCOPE REQUIREMENT ===

PRESERVE AND IMPROVE the UI developed in the himalaya tree. The UI layer is salvaged and re-pointed at the adapter; this is NOT a clean-slate adoption of notmuch.nvim's own buffers.

=== BACKLOG AUDIT (audit-task-proposals.sh, 2026-11-25) ===

No genuine duplicate and no closed-task coverage. Every verdict returned is low-confidence noise against unrelated agent-system records (max semantic 40-46%, zero shared paths) -- the known weak-predicate false-positive class. This is the first email-client record in the backlog; nothing else in it touches lua/neotex/plugins/tools/himalaya/ or a notmuch surface.

=== AIM ===

Rewire the leader-m email keymaps and the which-key surface.

=== WHAT TO RECONCILE ===

1. Free the <leader>m slots the removed Himalaya bindings held: f (change folder) and S (full sync).

2. Keep the existing bindings in lua/neotex/plugins/tools/mail.lua working: aerc (<leader>me), sync (<leader>mN) and notmuch-search (<leader>mn).

3. Register the new notmuch UI entry points in lua/neotex/plugins/editor/which-key.lua as ONE coherent email group, not two overlapping sets. The pre-existing split between the mail.lua bindings and the himalaya bindings is the specific defect this record closes.

=== CONSTRAINT ===

Per this repository's Neovim conventions, every vim.keymap.set call this record adds or edits carries a desc.

=== DONE WHEN ===

No <leader>m binding points at a removed Himalaya surface; the three retained bindings still work; and which-key renders a single email group covering both the retained wrappers and the new notmuch UI.

---

### 720. Port the preserved email UI layer onto the notmuch adapter
- **Status**: [NOT STARTED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 719

**Description**: Re-point the preserved sidebar, envelope list, message reader, compose and draft UI modules at the notmuch adapter, and make the improvements the Himalaya CLI made awkward.

EDIT TARGET: Neovim Lua configuration under lua/neotex/plugins/ in this repository. These are deliverable Lua config paths, NOT .claude/** and NOT an agent-system source store -- the source-store/deploy-boundary rule does not apply to this record, and this repository is the correct siting because every path in file_scope exists on its own filesystem.

=== DECISION AND RATIONALE ===

Replace the Himalaya-CLI-backed local email plugin with yousefakbar/notmuch.nvim (v0.5.0 Sep 2026, last commit 2026-10-23, 83 stars, pure Lua). The local plugin is ~46k lines across 128 files built against Himalaya CLI v1.2.0; the CLI has since moved toward JSON/REPL/MCP consumers and broken compatibility repeatedly -- v2.0.0 removed `account configure`, which this plugin calls, and removed built-in OAuth/keyring; a 3.0.0 changelog entry dated 2026-11-25 renames `--json` keys to camelCase. The official pimalaya/himalaya-vim is 30 commits and its README asks for new maintainers.

=== SUBTREE SIZES, MEASURED 2026-11-25 ===

ui/ 10,185 lines / 17 files; test/ 12,468 / 51; data/ 4,793 / 7; core/ 3,863 / 13; commands/ 3,326 / 8; features/ 2,551 / 7; sync/ 2,188 / 5; config/ 1,983 / 6; utils/ 1,880 / 7; setup/ 1,157 / 2; migrations/ 394 / 1.

=== STANDING CONSTRAINT (applies to every record in this series) ===

The ~/.dotfiles email wrapper binaries (email-census, email-classify, email-unsubscribe-extract, email-archive-confirmed, email-delete-confirmed) and the aerc querymap review flow MUST keep working untouched; aerc remains the fallback client. The backing stack stays mbsync + notmuch + msmtp with the maildir at ~/Mail (Gmail and Logos accounts), declared in ~/.dotfiles/modules/home/email/.

=== USER'S EXPLICIT SCOPE REQUIREMENT ===

PRESERVE AND IMPROVE the UI developed in the himalaya tree. The UI layer is salvaged and re-pointed at the adapter; this is NOT a clean-slate adoption of notmuch.nvim's own buffers.

=== BACKLOG AUDIT (audit-task-proposals.sh, 2026-11-25) ===

No genuine duplicate and no closed-task coverage. Every verdict returned is low-confidence noise against unrelated agent-system records (max semantic 40-46%, zero shared paths) -- the known weak-predicate false-positive class. This is the first email-client record in the backlog; nothing else in it touches lua/neotex/plugins/tools/himalaya/ or a notmuch surface.

=== AIM ===

Port the preserved email UI layer onto the notmuch adapter, following the port manifest.

=== WHAT TO PORT ===

The preserved sidebar, envelope list, message reader, compose and draft modules, each re-pointed from its Himalaya-CLI call sites to the adapter. Carry over the sync-status display and the UI state model intact -- these are the parts the user built and wants kept.

=== WHAT TO IMPROVE ===

Three things the Himalaya CLI made awkward and notmuch makes natural: (a) thread-aware listing rather than flat envelope lists; (b) tag display in place of folder-only navigation; (c) multi-account views spanning the Gmail and Logos maildirs rather than one account at a time.

=== CONSTRAINT ===

Every data access goes through the adapter. If a UI module needs something the adapter does not expose, extend the adapter -- do not shell out from the UI module.

=== DONE WHEN ===

Every module on the port manifest's preserve list runs against the adapter with no residual Himalaya-CLI call site; the sync-status display and UI state model behave as before; and the three improvements above are present rather than deferred.

---

### 719. Install notmuch.nvim and build the notmuch data-layer adapter
- **Status**: [NOT STARTED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 718

**Description**: Add the notmuch.nvim plugin spec and write the single adapter module that replaces every Himalaya-CLI call the preserved UI layer makes.

EDIT TARGET: Neovim Lua configuration under lua/neotex/plugins/ in this repository. These are deliverable Lua config paths, NOT .claude/** and NOT an agent-system source store -- the source-store/deploy-boundary rule does not apply to this record, and this repository is the correct siting because every path in file_scope exists on its own filesystem.

=== DECISION AND RATIONALE ===

Replace the Himalaya-CLI-backed local email plugin with yousefakbar/notmuch.nvim (v0.5.0 Sep 2026, last commit 2026-10-23, 83 stars, pure Lua). The local plugin is ~46k lines across 128 files built against Himalaya CLI v1.2.0; the CLI has since moved toward JSON/REPL/MCP consumers and broken compatibility repeatedly -- v2.0.0 removed `account configure`, which this plugin calls, and removed built-in OAuth/keyring; a 3.0.0 changelog entry dated 2026-11-25 renames `--json` keys to camelCase. The official pimalaya/himalaya-vim is 30 commits and its README asks for new maintainers.

=== SUBTREE SIZES, MEASURED 2026-11-25 ===

ui/ 10,185 lines / 17 files; test/ 12,468 / 51; data/ 4,793 / 7; core/ 3,863 / 13; commands/ 3,326 / 8; features/ 2,551 / 7; sync/ 2,188 / 5; config/ 1,983 / 6; utils/ 1,880 / 7; setup/ 1,157 / 2; migrations/ 394 / 1.

=== STANDING CONSTRAINT (applies to every record in this series) ===

The ~/.dotfiles email wrapper binaries (email-census, email-classify, email-unsubscribe-extract, email-archive-confirmed, email-delete-confirmed) and the aerc querymap review flow MUST keep working untouched; aerc remains the fallback client. The backing stack stays mbsync + notmuch + msmtp with the maildir at ~/Mail (Gmail and Logos accounts), declared in ~/.dotfiles/modules/home/email/.

=== USER'S EXPLICIT SCOPE REQUIREMENT ===

PRESERVE AND IMPROVE the UI developed in the himalaya tree. The UI layer is salvaged and re-pointed at the adapter; this is NOT a clean-slate adoption of notmuch.nvim's own buffers.

=== BACKLOG AUDIT (audit-task-proposals.sh, 2026-11-25) ===

No genuine duplicate and no closed-task coverage. Every verdict returned is low-confidence noise against unrelated agent-system records (max semantic 40-46%, zero shared paths) -- the known weak-predicate false-positive class. This is the first email-client record in the backlog; nothing else in it touches lua/neotex/plugins/tools/himalaya/ or a notmuch surface.

=== AIM ===

Install yousefakbar/notmuch.nvim and build the notmuch data-layer adapter. This record owns the boundary; it does not touch UI modules.

=== WHAT TO BUILD ===

1. The lazy.nvim spec for yousefakbar/notmuch.nvim (Neovim 0.10+; requires notmuch and libnotmuch; optional w3m for inline HTML), following the packaging verdict from the port-manifest record.

2. The adapter module under lua/neotex/plugins/tools/notmuch/, exposing the surface the preserved UI layer calls instead of the Himalaya CLI: envelope listing, message read, thread and tag queries, draft save, send, flag operations, and folder/tag operations. Backed by notmuch.nvim's Lua API plus direct notmuch and msmtp invocations.

=== HARD BOUNDARY ===

The adapter is the SINGLE place that shells out to a mail binary. No UI module may invoke notmuch, msmtp or any other mail binary itself. This is the property that makes the remaining records tractable and must hold at the end of this one.

=== SYNC ===

Reuse the existing mail-sync wrapper and mbsync channels. Do NOT introduce a second sync path.

=== DONE WHEN ===

notmuch.nvim loads under the declared spec; the adapter answers every call in the port manifest's enumerated surface; and no path outside the adapter invokes a mail binary.

---

### 718. Audit the himalaya UI tree and settle the notmuch.nvim integration contract
- **Status**: [NOT STARTED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: None

**Description**: Measure which modules under the himalaya tree are portable, settle the open notmuch.nvim integration questions, and produce the port manifest the four downstream records implement against.

EDIT TARGET: Neovim Lua configuration under lua/neotex/plugins/ in this repository. These are deliverable Lua config paths, NOT .claude/** and NOT an agent-system source store -- the source-store/deploy-boundary rule does not apply to this record, and this repository is the correct siting because every path in file_scope exists on its own filesystem.

=== DECISION AND RATIONALE ===

Replace the Himalaya-CLI-backed local email plugin with yousefakbar/notmuch.nvim (v0.5.0 Sep 2026, last commit 2026-10-23, 83 stars, pure Lua). The local plugin is ~46k lines across 128 files built against Himalaya CLI v1.2.0; the CLI has since moved toward JSON/REPL/MCP consumers and broken compatibility repeatedly -- v2.0.0 removed `account configure`, which this plugin calls, and removed built-in OAuth/keyring; a 3.0.0 changelog entry dated 2026-11-25 renames `--json` keys to camelCase. The official pimalaya/himalaya-vim is 30 commits and its README asks for new maintainers.

=== SUBTREE SIZES, MEASURED 2026-11-25 ===

ui/ 10,185 lines / 17 files; test/ 12,468 / 51; data/ 4,793 / 7; core/ 3,863 / 13; commands/ 3,326 / 8; features/ 2,551 / 7; sync/ 2,188 / 5; config/ 1,983 / 6; utils/ 1,880 / 7; setup/ 1,157 / 2; migrations/ 394 / 1.

=== STANDING CONSTRAINT (applies to every record in this series) ===

The ~/.dotfiles email wrapper binaries (email-census, email-classify, email-unsubscribe-extract, email-archive-confirmed, email-delete-confirmed) and the aerc querymap review flow MUST keep working untouched; aerc remains the fallback client. The backing stack stays mbsync + notmuch + msmtp with the maildir at ~/Mail (Gmail and Logos accounts), declared in ~/.dotfiles/modules/home/email/.

=== USER'S EXPLICIT SCOPE REQUIREMENT ===

PRESERVE AND IMPROVE the UI developed in the himalaya tree. The UI layer is salvaged and re-pointed at the adapter; this is NOT a clean-slate adoption of notmuch.nvim's own buffers.

=== BACKLOG AUDIT (audit-task-proposals.sh, 2026-11-25) ===

No genuine duplicate and no closed-task coverage. Every verdict returned is low-confidence noise against unrelated agent-system records (max semantic 40-46%, zero shared paths) -- the known weak-predicate false-positive class. This is the first email-client record in the backlog; nothing else in it touches lua/neotex/plugins/tools/himalaya/ or a notmuch surface.

=== AIM ===

RESEARCH-FIRST. The terminus of this record is a PORT MANIFEST, not code.

=== WHAT TO MEASURE ===

For each module under lua/neotex/plugins/tools/himalaya/{ui,data,core,features,utils}, determine whether it is genuinely decoupled from the Himalaya CLI (and therefore portable) or CLI-coupled (and must be dropped). commands/, sync/, config/ and migrations/ are the PRESUMED-coupled set -- VERIFY this rather than assuming it; a presumption carried forward unverified is the failure mode to avoid here. Enumerate the concrete Himalaya-CLI call sites in every module judged portable, since those are exactly the lines the downstream records rewrite.

=== OPEN INTEGRATION QUESTIONS TO SETTLE ===

Against yousefakbar/notmuch.nvim: (a) what its Lua API actually exposes, module by module; (b) how it sends mail, and whether it can use the existing msmtp configuration unchanged; (c) how it handles the two-account Gmail/Logos maildir split under ~/Mail; (d) whether its WIP Telescope integration matters given this config already depends on telescope; (e) whether it is packaged in nixpkgs or must be declared as a lazy.nvim git dependency.

=== WHAT TO PRODUCE ===

A port manifest naming, for each preserved module: its path, its current Himalaya-CLI call sites, and the adapter surface it needs. Plus an explicit drop list with the verified reason each entry is CLI-coupled. Plus answers to (a)-(e) above, each grounded in a cited source rather than inference.

=== DONE WHEN ===

Every module under the five audited subtrees carries a preserve-or-drop verdict with evidence; the five integration questions are answered from the plugin's own source or docs; and the adapter surface the downstream records build is fully enumerated.

---

### 717. Audit and consolidate the agent system's git-management surfaces
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 501, Task 704, Task 716
- **Research**: [717_audit_and_consolidate_git_management_surfaces/reports/01_git-management-surfaces-audit.md]
- **Plan**: [717_audit_and_consolidate_git_management_surfaces/plans/01_git-management-surfaces-consolidation.md]
- **Summary**: [717_audit_and_consolidate_git_management_surfaces/summaries/01_git-management-surfaces-consolidation-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (resolve .extensions.core.source_dir from <project-root>/.claude-extensions.json). Never hand-author under .claude/**, a gitignored disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md. REDEPLOY afterwards via deploy-headless.sh under the bounded-wait idiom (timeout 540, Bash tool timeout 600000 -- context/patterns/external-process-wait.md Rule 1). No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

=== AIM ===

Streamline, simplify and otherwise improve git management across the agent system. RESEARCH-FIRST, and its terminus is a PLAN plus dependency-edge proposals -- not a speculative rewrite of the scripts it audits.

=== SUBJECT MATTER, READ-ONLY ===

These are inputs to the audit, deliberately NOT in file_scope: the seven git-management scripts scripts/commit-source-store-path.sh, scripts/git-commit-phase.sh, scripts/git-commit-scoped.sh, scripts/git-push-granted.sh, scripts/git-snapshot.sh, scripts/slice-series.sh, scripts/task-landing-verify.sh; plus skills/skill-git-workflow, commands/please.md and commands/slice.md.

=== WHAT TO PRODUCE ===

1. For each of the seven scripts, a verdict on whether it genuinely needs to stay separate or collapses into another. Report findings honestly -- do NOT merge scripts just to reduce the count, and say so plainly where separation is correct.

2. A reconciliation against the open git-management backlog, which is dense and partly overlapping. Cross-check these records by name and report, for each, whether it is already redundant, still needed, or needs a dependency edge: task_landing_target_requirement; shared_extension_metadata_commit_containment; enumeration_grep_sweeps_gitignored_venv; phase_commit_boundary_mechanical_check; scoped_commit_staged_vs_worktree_divergence; source_store_commit_and_registration_review; git_commit_scoped_gate_refusal_diagnostic; stall_signal_counts_unattributed_commits; branch_aware_orchestration_and_squash_landing; and the held two_root_contract_dispatch_and_commit_scripts.

3. Any missing dependency edges among those records, proposed with a direction and a reason.

4. Doc consolidation where the rules and standards files in this record's file_scope duplicate or contradict each other.

=== CONSTRAINTS ===

Must not break the landing-verification chain or the phase-commit boundary detector. This record edits documentation surfaces only; any script change it concludes is warranted becomes a proposed successor record, not work done here.

=== BACKLOG AUDIT (audit-task-proposals.sh, 2026-11-25) ===

Highest real overlap is branch_aware_orchestration_and_squash_landing at 3 shared paths, plus single-shared-path overlaps with cycle_postflight_containment_parity, scoped_commit_staged_vs_worktree_divergence, plan_contingency_file_scope_and_containment_drop, git_commit_scoped_gate_refusal_diagnostic and v10_containment_remedy_for_coupled_pair_paths. Addressed by construction: this record's file_scope was deliberately narrowed to the three documentation surfaces so it does not claim those records' script territory, and those records are its read-only subject matter rather than its edit target. The remaining 40-55% verdicts in the audit carried zero shared paths and are the known weak-predicate false-positive class.

---

### 706. Delete memory extension and repoint refs
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 390, Task 684
- **Research**: [706_delete_memory_extension_and_repoint_refs/reports/01_delete-memory-extension-research.md]
- **Plan**: [706_delete_memory_extension_and_repoint_refs/plans/01_delete-memory-extension-plan.md]
- **Summary**: [706_delete_memory_extension_and_repoint_refs/summaries/01_delete-memory-extension-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/** in /home/benjamin/.config/nvim (resolve via .claude-extensions.json's .extensions.<name>.source_dir). Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via deploy-headless.sh using the bounded-wait idiom (timeout 540, Bash tool timeout 600000 -- context/patterns/external-process-wait.md Rule 1). No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description. Sibling records are named below by slug, never by number.

== WHAT THIS RECORD OWNS: DELETE THE MEMORY EXTENSION, REPOINT ITS SURVIVING CITATIONS ==

The operator has ruled the memory extension and its /distill command out of the system. Delete agent-system/extensions/memory/ entirely and repoint every surviving reference to the command that actually owns each capability.

== WHY IT IS SAFE TO DELETE: EVERY SUB-MODE ALREADY LEFT ==

Re-verify each of these against the tree before acting; they were measured 2026-11-24 and fix the shape of the work, not its exact contents.

- --meta, --review and --dream moved to /telemetry. commands/distill.md states this at its own lines 13, 74, 160 and 174.
- --revise and --learn were retargeted onto the hosted Sapience knowledge store. The extension's own README.md says so at lines 30-32.
- --auto's vault maintenance (decay scoring, re-confirmation, conflict detection) is, per that same README at line 34, "performed server-side by the hosted store instead".
- No extension declares memory in its manifest.json dependencies array. It has no dependents.
- The extension is absent from .claude-extensions.json in this repository, so nothing here deploys it today.
- The local vault at <project-root>/.memory/ is stale: distill-log.json was last written 2026-09-18.

The extension provides two commands, learn.md and distill.md. Both go. Settle in research whether /learn's capability is wholly covered by the hosted store's own write path (mcp__sapience__sapience_remember plus the postflight note mechanism in scripts/postflight-sapience-notes.sh) or whether some part of it has no successor; if a genuine gap exists, report it rather than quietly dropping the capability.

== THE LOAD-BEARING DAMAGE THIS CLOSES ==

core is loaded and names /distill --meta as the designated consumer of every /orchestrate conclusion-stage proposal, in context/contracts/conclusion-stage.md, context/patterns/orchestrate-batch-results-template.md and context/formats/events-format.md. That consumer does not exist. Measured 2026-11-24: specs/events.jsonl in this repository holds 320 conclusion_proposal_recorded events spanning 2026-11-12 to 2026-11-24 with nothing reading them. Re-count before acting.

A sibling record, sweep_stale_command_and_submode_references, owns the reference-hygiene sweep and the lint change that would have caught this class, and has already ruled that the correct target in all seven /distill --meta occurrences is /telemetry --meta. THIS RECORD MUST NOT DUPLICATE THAT SWEEP. Settle the division of labour in research and state it in the plan: the likely correct split is that the sibling owns the generic validator and the corpus-wide sweep, while this record owns the deletion itself plus any citation that exists only because the memory extension existed. Where the two would touch the same file, add a dependency edge and sequence rather than both editing it.

== THE 320 STRANDED PROPOSALS NEED A DISPOSITION ==

Repointing the prose makes /telemetry --meta the named consumer, but it does not make the existing backlog of events readable to it. Rule on this explicitly and state the verdict in the plan; do not silently leave it:

(a) Whether /telemetry --meta, as it exists today, can already ingest conclusion_proposal_recorded events from specs/events.jsonl, or whether its reader needs a change. If it needs one, decide whether that change belongs here or in its own record -- a behaviour change to a telemetry sub-mode is plausibly out of this record's reference-hygiene-plus-deletion scope.
(b) Whether the 320 accumulated events are worth consuming at all or should be marked consumed-without-action. They are real evidence from twelve days of orchestration, so discarding them is a decision, not a default.

Note that the task which previously owned the --meta consumer's behaviour (its dedup against already-open tasks, its per-invocation proposal cap, its consolidation channel) has been abandoned: its entire design cited a specification file, patterns/distill-meta-submode.md, that does not exist, for a sub-mode that had already moved. That substance is NOT carried here. If it is still wanted it belongs in a fresh record against /telemetry --meta, and surfacing that as a recommendation is in scope for this record's research; building it is not.

== ALSO DEAD, SAME CAUSE ==

state.json carries a memory_health object (last_distilled 2026-09-18, distill_count 3, total_memories 8) documented as maintained by /distill in context/reference/state-management-schema.md line 72 and declared in context/schemas/state-schema.json around line 85. With the command gone the field has no writer. Decide whether to remove it from both the schema and live state or to leave it as inert historical data, and say which in the plan. A schema change needs its own suite check; confirm which suite owns state-schema.json validation.

scripts/validate-context-budgets.sh carries "/distill" and "/learn" in its dlc_direct_commands array (around line 363). Both entries go.

scripts/sweep-invalidated-claims.sh's header comment (around line 27) describes "/distill --learn's retroactive batch sweep against the hosted knowledge store" as the mechanism that rediscovers an invalidated claim. With /distill gone that sentence names no live mechanism; repoint it to whatever actually performs that sweep now, or state plainly that nothing does.

== VERIFICATION ==

- agent-system/extensions/memory/ does not exist.
- No reference to /distill, skill-distill, /learn or skill-learn survives anywhere under agent-system/**, except where a deliberate historical account names the removal and is marked as such.
- The sibling sweep's lint, run over the full extensions corpus, reports zero findings at landing.
- scripts/lint/lint-extension-readme-table.sh and the context-reachability check both pass: deleting an extension removes index-entries.json rows and README table rows that other checks assert on.
- deploy-headless.sh completes with verification clean, and the deployed tree no longer carries a memory extension.
- Note that verify-touched.sh resolves run-all.sh from the deployed .claude/ mirror in preference to the source store, so a pre-redeploy gate run silently tests stale code. Run suite files directly against the source store for genuine pre-redeploy verification, or redeploy first.

---

### 689. Oversized plan phase count advisory
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: None
- **Research**: [689_oversized_plan_phase_count_advisory/reports/01_phase_count_advisory.md]
- **Plan**: [689_oversized_plan_phase_count_advisory/plans/01_phase-count-advisory.md]
- **Summary**: [689_oversized_plan_phase_count_advisory/summaries/01_phase-count-advisory-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Resolve the extension's own source_dir from <project-root>/.claude-extensions.json and edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: conclusion stage (channel c, follow-up task) of an /orchestrate invocation over three tasks, session sess_1795451386_ec8465. User-approved at the lead level.

THE GAP: nothing in admission or pre-dispatch review observes that a plan's phase count exceeds what one implement dispatch can plausibly close. A plan is admitted on artifact existence alone, so an under-decomposed task is discovered only after the run is underway -- by which point the operator has already paid for the dispatches that revealed it.

MEASURED IMPACT: in the originating invocation a seven-phase plan was admitted as a single task. Its first implement dispatch ran roughly 30 minutes and 127 tool calls to close phase 1 alone and returned status=partial at 1/7; a second continuation dispatch ran roughly 26 minutes and 91 tool calls to close phase 2 and returned partial at 2/7. The remaining five phases are each comparable in size, so the task as filed represented several hours of dispatch time across at least five more cycles. The run was closed deliberately at 2/7 rather than continuing, and that judgment had to be made by the operator mid-run with no prior signal.

WHY PRE-DISPATCH REVIEW IS THE SITE: scripts/orchestrate-predispatch-review.sh already runs once per invocation before any dispatch, already carries nine advisory defect classes (dependency-edge classification, metadata defects, self-modification, missing serializing edges, session contention, absent-scope, cross-session hazard, dirty worktree, file_scope shape), and is already advisory-loud rather than blocking. A phase-count signal is the same shape as what it already emits and needs no new invocation site.

DELIVERABLE: add an advisory class that reads each admitted candidate's newest plan artifact, counts its phase headings, and warns when that count exceeds a declared threshold -- naming the task, the count, and that a split is the remedy. ADVISORY ONLY: it must never block a dispatch, never fail one, never alter a status, and never gate admission. Prefer deriving the threshold from observed close rates where that is cheap; otherwise a single declared constant with its rationale stated at the declaration site is acceptable. Fixture coverage must pin both a plan over the threshold (warns) and one under it (silent), and must assert that the warning changes no exit code.

SEPARATE, NOT INCLUDED HERE: dividing the specific seven-phase task that motivated this record is a task-management operation (/task --expand on that record, which retires it and files its remainder as children) and is the operator's call, not a deliverable of this one. This record owns only the detection signal.

CITATIONS -- issue-log entries this record is built from:
  {task 685, iss_1795458112170_xGgcKs} -- class "task sizing", severity costly, implement phase. The 1-of-7 first dispatch and the under-decomposition it exposed.

---

### 688. Dispatch redeploy clears staleness verdict
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 501
- **Research**: [688_dispatch_redeploy_clears_staleness_verdict/reports/01_dispatch_redeploy_clears_staleness_verdict.md]
- **Plan**: [688_dispatch_redeploy_clears_staleness_verdict/plans/01_dispatch-redeploy-clears-staleness-verdict.md]
- **Summary**: [688_dispatch_redeploy_clears_staleness_verdict/summaries/01_dispatch-redeploy-clears-staleness-verdict-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Resolve the extension's own source_dir from <project-root>/.claude-extensions.json and edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: conclusion stage (channel b, agent-system change request) of an /orchestrate invocation over three tasks, session sess_1795451386_ec8465. User-approved at the lead level.

THE DEFECT: the completion-deploy gate in postflight refuses an implement dispatch's completion write (exit 6, "extension 'core' is stale relative to its source store") even when the dispatch being completed has ALREADY run deploy-headless.sh itself to a clean result. The staleness signal the gate reads is not refreshed by a deploy performed inside the dispatch, so the redeploy is effectively performed twice and an entire additional orchestration cycle is consumed doing nothing but re-deploying and reconciling.

MEASURED IMPACT: in the originating invocation two of six cycles were spent on this class alone. One task's dispatch closed all three of its phases and passed its scoped verification, then had its completion write refused and waited a full cycle for the Inter-Cycle Redeploy Checkpoint to promote it. The second occurrence is the sharper one: that dispatch ran deploy-headless.sh as its own terminal phase, landing clean at 41 checks and 0 failures, and postflight STILL refused on a stale-core verdict -- so the work was complete, the deploy was current, and a cycle was burned anyway.

WHAT IS NOT WRONG: the recovery path itself is correct and automatic -- the checkpoint deploys, reconciles, and promotes without operator action, and both affected tasks reached completed status with their plan stamps and state writes intact. The gate is also right to exist: refusing a completion write against a stale deployed tree is the behaviour that keeps a deploy artifact from being trusted when it diverges from its source. The defect is narrowly that the gate cannot observe a deploy that happened inside the dispatch it is gating.

DELIVERABLE: make a dispatch-performed deploy observable to the postflight completion-deploy gate, so a dispatch that leaves the tree current is not refused. Either re-probe freshness at gate time rather than reading a verdict computed earlier in the cycle, or have deploy-headless.sh record a landing the gate can read and compare against the dispatch window. The gate MUST still refuse when the tree is genuinely stale; this is a freshness-observation fix, never a relaxation of the gate's criterion. Fixture coverage must pin both directions explicitly: a dispatch that deployed is admitted, and a dispatch that did not deploy against a stale tree is still refused with exit 6.

TERRITORY: file_scope overlaps the open record cycle_postflight_containment_parity at scripts/orchestrate-cycle-postflight.sh. That record owns a different defect in the same file (containment parity in what a cycle commit stages) and the two must not be worked concurrently; a dependencies[] edge is declared so they serialise rather than collide.

CITATIONS -- issue-log entries this record is built from:
  {task 486, iss_1795458111817_E2ou8C} -- class "stale deploy or source-store boundary", severity costly, implement phase. First occurrence.
  {task 675, iss_1795458111998_VgGZ4g} -- class "stale deploy or source-store boundary", severity costly, implement phase. Second occurrence, the dispatch that had already deployed.

---

### 686. Create the per-batch worktree and batch branch when isolation is declared on
- **Status**: [HOLD]
- **Held**: 2026-11-23
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 669

**Description**: Create the per-batch worktree and batch branch when isolation is declared on

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in the repository that owns the source store, never a deployed .claude/** tree. Edit the mirrored path, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language under agent-system/**.

ON HOLD AT CREATION, 2026-11-23, by operator direction: worktree isolation is deferred while the branch-and-PR workflow is built isolation-off first. This task exists so the deferred element is recorded rather than lost, and so the admission task has a named target to point its refusal message at. Do not dispatch it until the hold is lifted.

ORIGIN: this is the worktree-creation element carved out of the integration-branch admission task when that task was narrowed. The ruling it builds is specs/decisions/batch-worktree-isolation-and-task-squash-landing.md, sections "R2, amended" and "R5, amended", and built-mechanism verdict D3. Evidence: specs/667_amend_branch_topology_per_batch_worktree_squash/reports/01_batch-worktree-squash-amendment.md, whose finding 4 gives the measured sparse-checkout recipe, and specs/decisions/external-worktree-harness-behaviour.md, the measurement of how the harness behaves with a worktree outside the project directory.

1. WORKTREE CREATION, only when `worktree_isolation` is `batch`: `git worktree add <dir> -b <batch-branch> <integration-branch>`, sited per R2, idempotent on resume (keyed on the batch record), sparse and excluding `specs/` wherever `specs/` is tracked. Nothing is cloned, hardlinked or symlinked in -- the hardlink-clone hazard class is what the two removal verdicts record, and this design must not reintroduce it.
2. BATCH RECORD FIELDS: add the batch-branch name and the absolute worktree path to the batch record the admission task registers. No script derives the worktree path; every consumer reads it from the record. The admission task is required to have made this an additive field write.
3. ADMISSION REFUSAL REMOVED: the admission task refuses loudly when `worktree_isolation` is declared `batch` while this machinery is absent. Removing that refusal is part of this task, not a separate cleanup, and the refusal's test must be replaced rather than deleted.
4. COMPOSITION: one worktree per invocation, never per dispatch or per task. Must compose with task-lock, the session registry, the orchestration queue and MAX_TASKS, and preserve the batching-by-default doctrine.
5. THE LANDING MECHANISM MAY HAVE MOVED. The landing task is required to rule how a reviewable unit is produced with no batch branch, and to record that ruling. Read it before planning: if it chose a plumbing-built per-batch ref, the batch branch this task creates may be redundant or may need to become that ref rather than a checkout. Reconcile rather than assume.

PREREQUISITES BEYOND THE EDGES: the two-root contract tasks and the batch-worktree cleanup task are held alongside this one and are its real companions. Lifting this hold without them produces a worktree no script is root-aware about.

VERIFICATION CRITERIA THIS TASK OWNS:
- A multi-task batch produces one worktree and one batch branch.
- A repository with isolation off is unaffected: no worktree, no batch branch, no behaviour change.

---

### 679. Sapience collaborator setup for plain claude code
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: sapience
- **Dependencies**: Task 677, Task 678, Task 682, Task 683

**Description**: Give a collaborator who does not use this extension picker a documented, minimal path to contribute to a linked project from Claude Code. The deployed .claude/ tree is a gitignored artifact of this loader, so a clone of a linked repo carries none of the Sapience wiring, and the Nix module, sops secrets, enforced hooks key and /nix/store paths in the MCP entry are specific to one machine. Territory: agent-system/extensions/sapience/ docs plus whatever in-repo files the path needs. Write and test the path: (1) the prerequisites (their own Sapience account and token, the vendor client at a version that resolves the link, accepted membership of the shared project); (2) MCP registration by `claude mcp add` or a committed .mcp.json that names no machine path and no secret; (3) the hooks a member needs for injection (session-start briefing, per-prompt context) as a settings snippet, and what they get with the MCP server alone and no hooks; (4) what in the repo is committed for everyone (.sapience/project.json and nothing else) versus per person; (5) a verify step that proves a write from their session lands in the project and a search returns project notes; (6) the same for a collaborator who does load this extension. State plainly which behaviours depend on the person's own configuration, since each collaborator wires injection their own way. Run the path once on a clean Claude Code profile and record the result. Done when a second person can follow the page from a fresh clone to a verified project note without help.

---

### 674. Build batch worktree cleanup, retention on partial batches, and orphan reporting in /refresh
- **Status**: [HOLD]
- **Held**: 2026-11-23
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 664, Task 673

**Description**: Build batch worktree cleanup, retention on partial batches, and orphan reporting in /refresh

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in the repository that owns the source store, never a deployed .claude/** tree. Edit the mirrored path, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language under agent-system/**.

RULING THIS TASK BUILDS: specs/decisions/batch-worktree-isolation-and-task-squash-landing.md (the amending record). Read the sections named below before planning; they are cited, not restated, and the record wins over this description wherever the two differ. Evidence: specs/667_amend_branch_topology_per_batch_worktree_squash/reports/01_batch-worktree-squash-amendment.md (the research report; if its task directory has been archived, find it by filename under specs/archive/).

STANDING CONSTRAINTS: (1) every behaviour built here must hold in a repository with isolation declared off (worktree_isolation undeclared or `off`), where no worktree and no batch branch exist; (2) add NO prose to skill-orchestrate/SKILL.md or commands/orchestrate.md, both of which sit at their byte ceilings -- mechanics go in scripts and the dispatch composer; (3) repo-agnostic: no literal branch name and no consumer-repo path in any deliverable; (4) git push and PR/MR creation stay prohibited for agents, guard-destructive-git.sh is respected, and git rebase -i is unavailable.

BUILDS: record sections "Cleanup and retention" and "Defects engaged" entry 1.

1. WHEN: only when every task of the batch has a recorded landing proof in the batch record. Never on an inferred verdict, never on an empty or nothing-to-land verdict. `git merge-tree --write-tree` equal to the integration tree is a necessary check and never by itself a proof.
2. REMOVAL PRECONDITION: in the worktree, `git status --porcelain --ignored` shows nothing outside a declared allowlist. `git worktree remove` does not refuse on ignored files (report finding 6), so a build product or report on an ignored path would otherwise be deleted silently. Define the allowlist and where it is declared.
3. REMOVAL: `git worktree remove` WITHOUT --force. A refusal is reported and the worktree stays.
4. BRANCH DELETION: `git branch -d` refuses a squash-landed branch as unmerged. Delete by compare-and-swap, `git update-ref -d <ref> <proven tip>`, against the tip recorded with the landing proof, so a branch that advanced after its proof cannot be deleted.
5. RETENTION: a task left [PARTIAL], [BLOCKED], failed or abandoned keeps worktree and branch for resume. A batch holding both landed and retained tasks keeps both.
6. /refresh LISTS batch records whose session is not live and whose worktree still exists. It REMOVES NOTHING.

Shares commands/refresh.md, skills/skill-refresh/SKILL.md and claude-refresh.sh with `refresh_tmp_sweep_pass`; order the two at admission rather than editing concurrently.

VERIFICATION CRITERIA THIS TASK OWNS (from the originating task's VERIFICATION block; each is owned by exactly one task):
- After a fully landed batch the worktree and branch are gone; after a partial one they remain.

---

### 672. Classify every remaining project-root consumer as code-root, state-root or both
- **Status**: [HOLD]
- **Held**: 2026-11-23
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 670

**Description**: Classify every remaining project-root consumer as code-root, state-root or both

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in the repository that owns the source store, never a deployed .claude/** tree. Edit the mirrored path, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language under agent-system/**.

RULING THIS TASK BUILDS: specs/decisions/batch-worktree-isolation-and-task-squash-landing.md (the amending record). Read the sections named below before planning; they are cited, not restated, and the record wins over this description wherever the two differ. Evidence: specs/667_amend_branch_topology_per_batch_worktree_squash/reports/01_batch-worktree-squash-amendment.md (the research report; if its task directory has been archived, find it by filename under specs/archive/).

STANDING CONSTRAINTS: (1) every behaviour built here must hold in a repository with isolation declared off (worktree_isolation undeclared or `off`), where no worktree and no batch branch exist; (2) add NO prose to skill-orchestrate/SKILL.md or commands/orchestrate.md, both of which sit at their byte ceilings -- mechanics go in scripts and the dispatch composer; (3) repo-agnostic: no literal branch name and no consumer-repo path in any deliverable; (4) git push and PR/MR creation stay prohibited for agents, guard-destructive-git.sh is respected, and git rebase -i is unavailable.

BUILDS: the remainder of the two-root audit, after the commit scripts and the hooks.

INPUT: specs/667_amend_branch_topology_per_batch_worktree_squash/reports/01_two-root-consumers.tsv (one row per file with per-mechanism counts), plus the report's cross-check set and the agent, skill and command documents that invoke `.claude/scripts/` by relative path.

DO: classify every row as code-root, state-root, or both, and fix each consumer that resolves the wrong one under a batch worktree. Three resolution mechanisms behave differently (report finding 8): fixed-depth from the script's own location follows the path the script was invoked by and so yields the state root; `rev-parse --show-toplevel` follows the working directory; $CLAUDE_PROJECT_DIR is always the primary tree. A consumer that needs the code root and gets the state root must refuse loudly, never degrade to a warning.

TREAT THE REPORT'S COUNTS AS A HYPOTHESIS TO RE-DERIVE, not as a premise: it records 168 table rows, 26 further cross-check files (194 files) and 27 instruction documents. Re-run the enumeration at plan time and state the live counts. The report flags its own coverage gap: a consumer that reaches a root only through a sourced library function, with neither search token in its own file, matches neither pattern, and the instruction documents were counted by one pattern only. Close that gap by tracing the callers of the shared root resolvers (common_repo_root and its siblings), not by widening a grep.

The eight loaded extensions are in scope (core, lean, literature, sapience, email, nvim, nix, approvals); edit each extension's own source store. The file_scope below names only the shared resolvers known at creation; WIDEN it at plan time from the classification, file by file, never to a directory.

Expect to divide: if the classification shows more than one plan's worth of wrong-root consumers, split by extension or by resolution mechanism and record the split.

VERIFICATION CRITERIA THIS TASK OWNS: none of the originating task's running-behaviour criteria; its own criterion is stated in the body above.

---

### 671. Make the write-time and git-guard hooks two-root aware
- **Status**: [HOLD]
- **Held**: 2026-11-23
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 668, Task 669

**Description**: Make the write-time and git-guard hooks two-root aware

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in the repository that owns the source store, never a deployed .claude/** tree. Edit the mirrored path, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language under agent-system/**.

RULING THIS TASK BUILDS: specs/decisions/batch-worktree-isolation-and-task-squash-landing.md (the amending record). Read the sections named below before planning; they are cited, not restated, and the record wins over this description wherever the two differ. Evidence: specs/667_amend_branch_topology_per_batch_worktree_squash/reports/01_batch-worktree-squash-amendment.md (the research report; if its task directory has been archived, find it by filename under specs/archive/).

STANDING CONSTRAINTS: (1) every behaviour built here must hold in a repository with isolation declared off (worktree_isolation undeclared or `off`), where no worktree and no batch branch exist; (2) add NO prose to skill-orchestrate/SKILL.md or commands/orchestrate.md, both of which sit at their byte ceilings -- mechanics go in scripts and the dispatch composer; (3) repo-agnostic: no literal branch name and no consumer-repo path in any deliverable; (4) git push and PR/MR creation stay prohibited for agents, guard-destructive-git.sh is respected, and git rebase -i is unavailable.

BUILDS: record section "Defects engaged", entries 1 and 2 (the hook routes), and "Cleanup and retention" (its last bullet).

1. guard-destructive-git.sh evaluates the tree the command TARGETS. Today it judges safety from `git status --porcelain` in its own process directory with no handling of `cd` or `git -C` in the command text; the report observed it blocking commands aimed at a scratch repository because this repository's tree was dirty. The same logic in reverse allows a destructive command aimed at a dirty batch worktree whenever the primary tree is clean, which is a route back to the destructive-release defect.
2. While a batch record is live for the session, a write-time hook REFUSES an edit to a tracked non-state path under the primary root, naming the code root the edit should have targeted. This is the most likely failure in practice: an agent's working directory resets to the project directory on every Bash call and every relative path resolves there.
3. CLASSIFY the payload-path hooks and libraries the report's cross-check found: they resolve no root of their own and take a path from the hook payload or a caller (the report names validate-no-task-references.sh, validate-meta-write.sh, validate-state-sync.sh and the email extension's mail-guard.sh). A payload path inside an external worktree is outside the project directory; each hook must either handle it or refuse loudly, never pass silently. Deployed settings reference $CLAUDE_PROJECT_DIR in hook commands, so hooks resolve the primary tree whatever the worktree contains.

Depends on the harness measurement: what working directory and payload path a hook actually receives for a worktree file is measured there, not assumed here.

VERIFICATION CRITERIA THIS TASK OWNS (from the originating task's VERIFICATION block; each is owned by exactly one task):
- No script commits from the wrong root, and a wrong-root invocation refuses loudly -- the HOOK half (the commit-path half is owned by the commit scripts task).

---

### 670. Build the two-root contract in the dispatch composer and the commit scripts
- **Status**: [HOLD]
- **Held**: 2026-11-23
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 513, Task 536, Task 553, Task 567, Task 669

**Description**: Build the two-root contract in the dispatch composer and the commit scripts

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in the repository that owns the source store, never a deployed .claude/** tree. Edit the mirrored path, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language under agent-system/**.

RULING THIS TASK BUILDS: specs/decisions/batch-worktree-isolation-and-task-squash-landing.md (the amending record). Read the sections named below before planning; they are cited, not restated, and the record wins over this description wherever the two differ. Evidence: specs/667_amend_branch_topology_per_batch_worktree_squash/reports/01_batch-worktree-squash-amendment.md (the research report; if its task directory has been archived, find it by filename under specs/archive/).

STANDING CONSTRAINTS: (1) every behaviour built here must hold in a repository with isolation declared off (worktree_isolation undeclared or `off`), where no worktree and no batch branch exist; (2) add NO prose to skill-orchestrate/SKILL.md or commands/orchestrate.md, both of which sit at their byte ceilings -- mechanics go in scripts and the dispatch composer; (3) repo-agnostic: no literal branch name and no consumer-repo path in any deliverable; (4) git push and PR/MR creation stay prohibited for agents, guard-destructive-git.sh is respected, and git rebase -i is unavailable.

BUILDS: record section "Defects engaged", entry 2 (the wrong-root defect, NOT closed by design and the amendment's primary risk), and "R6, consequence".

THE CONTRACT: the CODE root is the batch worktree; the STATE root is the primary tree, which holds specs/ and .claude/. Symlinking either into the worktree is rejected by the record. State is reached by absolute path; the code root is passed explicitly.

1. orchestrate-build-dispatch.sh carries an absolute code-root path in the dispatch file whenever a batch record is live. It carries no isolation field, so nothing can be forwarded to the harness's own per-agent worktree option.
2. Make two-root aware: git-commit-scoped.sh and git-commit-phase.sh (code pathspecs to the code root, specs/ pathspecs to the state root), git-snapshot.sh (snapshots the tree holding the task's edits), verify-touched.sh, orchestrator-postflight.sh, skill-base.sh, and the callers of lake-build-guard.sh (it already resolves from --dir; pass it the code root). commit-source-store-path.sh already takes an explicit target root and is the model.
3. THE REFUSAL. While a batch record is live for the session, a code pathspec arriving with no code root is REFUSED before staging. The report's finding 3 reproduced the surviving silent shape with the live script: a relative pathspec naming a file modified only in the worktree prints "nothing to commit ... (non-blocking)" and exits 1, which every caller treats as benign. After this task that case must be unreachable, and a fixture must prove it. Also close the `cd <worktree>; git ...` shape the report observed, where a failed cd continues in the primary tree.
4. Give phase_commit_boundary_mechanical_check's expected-ref parameter its per-tree value where isolation is on.

UNCONFIRMED ASSUMPTION, NOT A USER RULING: in a repository where specs/ is tracked, this task assumes bookkeeping commits keep landing directly on the integration branch in the primary tree, and the per-task squash carries code only (record section "Unconfirmed assumption", option A). The user has not answered. If the user answers that bookkeeping must be held and folded into the squash, RE-PLAN this task's two-root split before building: it changes which root every specs/ pathspec targets.

VERIFICATION CRITERIA THIS TASK OWNS (from the originating task's VERIFICATION block; each is owned by exactly one task):
- No script commits from the wrong root, and a wrong-root invocation refuses loudly -- the COMMIT-PATH half (the hook half is owned by the hooks task).

---

### 665. Record the last dispatching orchestration batch in a displaced Previous work section of the generated roadmap
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 697, Task 702, Task 739
- **Research**: [665_previous_work_section_in_generated_roadmap/reports/01_previous-work-roadmap-section.md]
- **Plan**: [665_previous_work_section_in_generated_roadmap/plans/01_previous-work-roadmap-section.md]
- **Summary**: [665_previous_work_section_in_generated_roadmap/summaries/01_previous-work-roadmap-section-summary.md]

**Description**: Record the last dispatching orchestration batch in a displaced "Previous work" section of the generated roadmap

GOAL (user's own words): "when I orchestrate a task, that task shows up under a 'Previous work', but only one orchestration batch should be listed, where it is displaced each time."

Exactly ONE record is retained at any time: the most recent DISPATCHING /orchestrate invocation's batch. Each new dispatching invocation overwrites (displaces) it. Never an append-only history, never a growing list, never two batches at once.

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in /home/benjamin/.config/nvim (resolved via .claude-extensions.json's .extensions.core.source_dir). Never hand-author under the deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). Edit the source-store path mirroring the deployed one, then REDEPLOY via deploy-headless.sh.

=== SETTLED BY THE REQUESTING OPERATOR -- NOT RE-OPENABLE ===

R1. ONLY A DISPATCHING INVOCATION DISPLACES THE RECORD. An invocation that dispatched nothing leaves the existing record standing, untouched. The section means "the last batch that actually did work", not "the last command I typed". The operator was shown the alternative (every invocation displaces, with a "not dispatched" outcome rendered) and declined it explicitly. Do not re-litigate this; design to it.

   The mechanical predicate is already available at the write site and must be used rather than re-derived: the invocation's multi-state file carries .dispatch_start_ts, a per-task map that is EMPTY exactly when no dispatch was issued. This is the same signal the existing Move 4 finalize sequence already reads to compute forward_progress_violated. A non-empty .dispatch_start_ts is the ruled definition of "dispatching"; an empty one means skip the write entirely and leave the prior record intact.

R2. PLACEMENT: the section renders immediately AFTER the milestone summary table and BEFORE the first milestone section, as a top-level "## Previous work" heading. The operator chose this over a trailing position beside "Open tasks in no batch", on the grounds that "what just happened" should read before "what is planned". The existing reading order is otherwise unchanged: sentinel, "# Roadmap", primary-goals bullets, milestone summary table, [NEW SECTION], "See also" link, milestone sections, "Rules, conventions and repo context", "Open tasks in no batch". Resolve where the "See also" link sits relative to the new section as a presentation detail, but the section itself goes between the table and the first milestone.

=== MEASURED EVIDENCE -- RE-DERIVABLE, DO NOT RE-DERIVE FROM SCRATCH ===

M1. THE GENERATED ROADMAP IS A PURE FUNCTION OF state.json. scripts/roadmap-integration.sh computes the entire file in one jq pass held in the MS_RENDER_JQ shell variable, reading exactly four input families: .primary_goals (falling back to .active_goal), .roadmap_milestones[], .roadmap_context, and .active_projects[] plus the sibling archive at $(dirname STATE_PATH)/archive/state.json. It reads NOTHING from specs/events.jsonl, specs/.orchestration/, or git history. The new section must therefore be fed from a state.json key written ahead of the render, never derived at render time from an orchestration log.

M2. THE RENDERED SECTION INVENTORY is small and fully enumerated by MS_RENDER_JQ's final emission block: the generated sentinel, "# Roadmap", the primary-goals bullet list, the milestone summary table, a "See also" link, one msection() per milestone (each containing bsection() per batch), an anchored "## Rules, conventions and repo context" holding listsec() subsections for Repository/Rules/Conventions, and a trailing "### Open tasks in no batch" fenced block. The new section slots into that emission block at the position R2 fixes.

M3. THE RENDERER SPEAKS A LINE PROTOCOL, not direct printf. MS_RENDER_JQ emits L/BS/O/X/BE records consumed by render_milestone_file()'s while-read dispatcher: L prints a literal line; BS opens a row buffer; O emits an open task whose status token is resolved by status_token/token_rank from the task's own JSON; X emits a done or missing task with a caller-supplied token; BE flushes the buffer sorted by token rank then task number, through format_task_row. Reuse this protocol rather than inventing a second row formatter.

   THE CENTRAL RENDERING PROBLEM: the existing O and X vocabulary reports a task's CURRENT status, not what a given invocation DID to it. The new section needs a per-invocation outcome. X already accepts a caller-supplied token (it is how "done" and "missing" are emitted today), so it is the closer fit -- but confirm that token_rank's sort order and format_task_row's column widths behave sensibly for whatever outcome vocabulary is chosen, and extend them deliberately rather than by accident.

M4. THE ONCE-PER-INVOCATION WRITE SITE ALREADY EXISTS. scripts/orchestrate-conclusion-roadmap.sh is invoked unconditionally from skill-orchestrate's Move 4 finalize sequence, documented in context/contracts/conclusion-stage.md Step 5 as the SOLE executor -- never called from Move 5's body and never twice per invocation. It already receives --session SID and --state-file pointing at the invocation's multi-state file, which carries .task_numbers, .completed_tasks, .failed_tasks, .current_statuses, .dispatch_start_ts and .cycle_count. It already resolves the output path, classifies it via lib/roadmap-preflight-lib.sh classify, and on a `generated` verdict calls roadmap-integration.sh --regenerate followed by a scoped commit of that path alone. It is the correct site to land the displaced record BEFORE the regenerate it already performs, so one pass and one commit carry both.

M5. THE MOTIVATING OBSERVATION. An orchestration invocation regenerated the roadmap and committed it, but the diff was a single unrelated line -- a newly created task appearing in "Open tasks in no batch" -- because the invocation dispatched nothing: the planner returned a no_eligible_stuck stop verdict at admission, three declared predecessors being unfinished and out of batch. Nothing in the file recorded that an orchestration had happened at all. Under R1 that specific run correctly writes no record; the gap it exposed is that a SUCCEEDING run leaves no trace either, which is what this work closes.

=== WHAT TO BUILD ===

A. STATE SCHEMA: one new state.json key holding exactly one record. The record needs at minimum the invocation's task numbers, each task's per-invocation outcome, each task's title (see D below), the session identity, and a timestamp. Decide and document whether it sits as a new top-level key beside roadmap_milestones/roadmap_context, or nested inside roadmap_context -- noting that roadmap_context currently holds only the three prose listsec families (overview/rules/conventions), so nesting an outcome record there may be a category error. Add the schema row to whichever declaration document owns the roadmap state surface, beside the existing roadmap_milestones/roadmap_context rows.

B. WRITER in scripts/orchestrate-conclusion-roadmap.sh: compose the record from the multi-state file the script already reads and land it via state-write.sh -- never a hand-rolled jq-to-tmp-and-mv rewrite of state.json, which that script exists to own. Observe CLAUDE.md's jq-command-safety rule (use select(.x == "y" | not), never the != form, which gets escaped and breaks). The write must land BEFORE the --regenerate call in the same invocation so the regenerate already performs renders the new record in the same pass and the same commit. Displacement is a REPLACE of the single record, never an append. Gate the whole write on R1's .dispatch_start_ts predicate.

C. RENDERER in scripts/roadmap-integration.sh's MS_RENDER_JQ plus render_milestone_file: emit the new section from the state key, at R2's position, reusing the L/BS/O/X/BE protocol and format_task_row per M3. An absent or empty record renders NO section at all -- not an empty heading, not a placeholder -- so a store that has never had a dispatching invocation produces the file it produces today.

D. OUTCOME AND TITLE CARRYING: the record stores each task's title alongside its number, rather than resolving titles at render time from active_projects. Two reasons, both load-bearing: a completed task migrates out of active_projects into the archive and would otherwise lose its title or force the renderer to widen what it reads; and a vault operation renumbers tasks, after which a stored bare number is meaningless while a stored title still reads. State explicitly in the format doc that these titles are a point-in-time snapshot and intentionally do not track later retitling.

=== DESIGN QUESTIONS TO RULE ON DURING PLANNING (do not silently default) ===

Q1. Does the record still get written when the roadmap preflight verdict is NOT `generated` (absent, classic, stage, unknown), where orchestrate-conclusion-roadmap.sh skips the regenerate entirely and degrades loudly at three surfaces? State-writing and file-rendering are independent concerns, and a skipped render is not obviously a reason to lose the state record -- but a record written into a store whose roadmap is hand-authored will surface only at some later migration. Rule explicitly either way and document the ruling.

Q2. What outcome does the record show for a dispatching invocation whose task ended in a non-terminal exception state ([PARTIAL], [BLOCKED]) versus completed versus failed? The multi-state file distinguishes .completed_tasks from .failed_tasks, but a task that was dispatched and ended [PARTIAL] or [BLOCKED] appears in NEITHER array, so the outcome vocabulary cannot be derived from those two arrays alone -- .current_statuses is the third input that closes the gap. Fix the full vocabulary and its render order.

Q3. Does a run that dispatched some tasks and refused others record only the dispatched ones, or the whole invocation roster with the refused ones marked? R1 governs whether the RECORD IS WRITTEN AT ALL (any dispatch means it is); it does not settle the record's MEMBERSHIP once written. Rule explicitly.

=== CONSTRAINTS ===

- Repo-agnostic: no consumer-repo-specific path or literal in any deliverable.
- Additive. Must not change the existing rendered sections' content or relative order beyond inserting the new section at R2's position, and must not alter what the roadmap commit stages (the scoped commit of the resolved output path alone).
- The regenerate must stay a pure function of state.json (M1). Do not make the renderer read events.jsonl, specs/.orchestration/, or git.
- Regenerating twice from unchanged state must stay byte-identical. The record carries a timestamp, so the timestamp must come from the WRITE, never from render time, or idempotence breaks.
- The generator refuses to overwrite a non-generated file (refuse_non_generated, a permanent property per roadmap-format.md). Do not weaken that refusal.
- Do not edit the roadmap generator's caller contract (context/patterns/roadmap-update.md) in a way that changes an existing caller's mode; this work adds a write to one caller, it does not re-wire the caller split. Note that postflight-tool-restrictions.md's Conclusion Stage table names that contract as invoked-never-edited from the stage body; this task edits the generator and its own documented caller script, which is a different actor from the stage body, so confirm the boundary reading during planning.
- No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md). Note the tension this creates with A, C and D: the RECORD's own payload legitimately contains task numbers as DATA, in state.json and in the rendered roadmap under specs/**, which is the primary exemption zone for both rules -- but the prose of any script comment, doc or test under agent-system/** must not cite a task number.
- git push and pull-request creation stay prohibited for agents (rules/pr-prohibition.md).

=== VERIFICATION ===

A dispatching /orchestrate invocation that completes a task leaves exactly one "Previous work" record naming that task, its title and its outcome, rendered between the milestone summary table and the first milestone section. A second dispatching invocation on a different task REPLACES that record entirely: the first invocation's tasks are gone from the file and the section never holds two batches. An invocation refused at admission with zero dispatches writes nothing and leaves the prior record byte-identical -- verified against the real signal, an empty .dispatch_start_ts. A store with no record renders no section and no empty heading. Regenerating twice from unchanged state is byte-identical. The generator still refuses to overwrite a non-generated file. Every pre-existing section renders unchanged apart from the insertion. Both named test scripts cover the new section, the displacement, the zero-dispatch no-write path, and the absent-record no-section path.

---

### 664. Add a /tmp sweep pass to /refresh for dead scratchpad sessions and agent-test litter
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Research**: [664_refresh_tmp_sweep_pass/reports/01_refresh-tmp-sweep-research.md]
- **Plan**: [664_refresh_tmp_sweep_pass/plans/01_refresh-tmp-sweep-pass.md]
- **Summary**: [664_refresh_tmp_sweep_pass/summaries/01_refresh-tmp-sweep-pass-summary.md]

**Description**: Add a /tmp sweep pass to /refresh for dead scratchpad sessions and agent-test litter

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated by the loader -- an edit there appears to succeed and is silently wiped).

THE GAP. /refresh has eleven documented passes and none of them touches /tmp at all. The existing passes cover orphaned Claude processes, Lean LSP process trees, orphaned build waiters, zombies, MCP fan-out, specs/ postflight markers / task locks / session-scoped orchestration files / session registry entries, .claude/ .backup files, and ~/.claude/ directory age cleanup. /tmp is simply outside the surface's reach.

MEASURED ON THIS MACHINE, 2026-11-20, during an interactive /refresh run that then had to be followed by a manual, ad-hoc cleanup:

- /tmp held 32G across 68,871 entries.
- 25G of that was /tmp/claude-1000 Claude scratchpad session dirs: 619 session dirs idle >=48h totalling 21G, including a single 14.9G session dir that had been idle 93 hours.
- ~1.3G across ~43,000 entries was agent-test litter directly under /tmp: skill-task-data.*.json (20,573 entries), tmp.* (19,825), sf1-*-test-* and siblings (10,308), verify-touched-timings.* (1,442), lb-* (493).
- A stray 2.6G /tmp/strip-test.json.
- 44,347 of those entries were created on a single day, so this litter regenerates within days -- a one-off manual sweep does not solve it.

REQUIREMENTS.

1. A new age-threshold-gated sweep for /tmp/claude-$UID scratchpad session dirs. The staleness key MUST be the newest content mtime found within each session dir, NOT the session dir's own mtime -- the directory mtime updates spuriously and reads as fresh for a dir whose contents are months old. The invoking session's own scratchpad dir MUST be explicitly excluded by its session id, not merely relied upon to fall outside the age threshold. Add a configurable threshold env var following the established precedent of BUILD_WAITER_REAP_MIN, TASK_LOCK_REAP_MIN, ORCHESTRATOR_SESSION_REAP_MIN (document the default and its derivation, as those passes do).

2. A second sweep for the known agent-test litter patterns directly under /tmp, pattern-allow-listed, never wildcard-matched -- the same recall-for-safety trade the existing Process Protection predicates make. Give it its own, shorter threshold env var (this litter is worthless within hours; a scratchpad may not be).

3. --dry-run MUST preview both sweeps without deleting, reporting per-item detail (path, age, size) the way the existing specs/ sweeps echo their reaper output verbatim.

4. Decide and document the placement, and record the reasoning in the deliverable: either inside claude-refresh.sh (making these passes 6-7, which the hourly claude-refresh.timer then reaches in report-only form, since its shipped ExecStart passes --dry-run), or as /refresh-only skill Steps like the specs/ sweeps. The user was asked and explicitly chose to leave this as the task's own decision point rather than pre-committing it -- so research MUST weigh both and the plan MUST commit to one with its reasoning stated. Choosing the script places this task in the same file territory as an open task (see the shared-territory note below); choosing the skill does not. The two conditional paths (agent-system/extensions/core/scripts/claude-refresh.sh and agent-system/extensions/core/scripts/tests/test-claude-refresh-matcher.sh) are declared in file_scope so the footprint is honest about the maximum territory this task may touch, not because the script placement is presumed.

IMPLEMENTATION HAZARDS ALREADY MEASURED -- do not rediscover these.

- du -s on a glob of 68k entries fails SILENTLY with argument-list-too-long: it prints nothing and returns success-looking output, which is how an earlier survey pass appeared to report "no large entries" for a 25G directory. Use find -printf piped to du --files0-from=-, or iterate; never a bare du -s /tmp/*.
- find -mtime +1 truncates to whole days, so it does NOT match a 30-hour-old file. Use -mmin with an explicit minute count for every threshold comparison.

DOCUMENTATION COUPLING -- both files, or the docs contradict each other.

- commands/refresh.md: add the new row(s) to its Pass Inventory table AND a new owning subsection describing the sweep in full.
- skills/skill-refresh/SKILL.md: add the corresponding row(s) to its own Pass Inventory table plus the new Step body. The two tables are required by their own prose to agree row-for-row on gate and destructiveness -- a change to one without the other is a defect.
- Update the "Hourly cadence" column honestly for whichever placement is chosen.

SHARED-TERRITORY NOTE, recorded instead of a dependency edge. Open task 586 (suite_gate_cost_standing_consumer, status [PARTIAL]) declares __WHOLE_TREE__ plus agent-system/extensions/core/scripts/claude-refresh.sh and agent-system/extensions/core/scripts/tests/test-claude-refresh-matcher.sh. The user was asked and explicitly chose no dependency edge, on the grounds that 586 is whole-tree and would block indefinitely. This overlap is recorded here so a batch orchestration can serialize the two rather than run them concurrently if this task's placement decision lands in the script.

PRECEDENT TO FOLLOW. Closed tasks 174 (refresh_orphan_waiter_reaper), 159 (orphaned_lean_lsp_reclamation_pass), 160 (report_only_mcp_and_zombie_passes) and 161 (unattended_refresh_policy_and_surfaces) each added a pass to this same surface and are the shape to follow, including 161's pass-inventory-agreement requirement and 174's systemd-cadence ruling.

DONE WHEN. /refresh reaches /tmp: a scratchpad-session sweep keyed on newest content mtime with the invoking session excluded by id, a pattern-allow-listed agent-test-litter sweep on its own shorter threshold, both previewable under --dry-run with per-item path/age/size detail, both threshold env vars documented with their derivation, the placement decision made and its reasoning recorded, and the two Pass Inventory tables agreeing row-for-row on gate and destructiveness with the hourly-cadence column honest for the chosen placement.

---

### 663. Resolve the extension loader's project_dir to the git toplevel and refuse a load rooted in a source store
- **Status**: [NOT STARTED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 583

**Description**: Resolve the extension loader's project_dir to the git toplevel instead of vim.fn.getcwd(), and refuse a load whose cwd resolves under an agent-system source store.

EDIT TARGET: lua/neotex/plugins/ai/shared/extensions/ (Neovim Lua, NOT .claude/** and NOT a source store -- the source-store/deploy boundary rule does not apply to this task).

THE DEFECT, MEASURED 2026-11-19. lua/neotex/plugins/ai/shared/extensions/init.lua resolves the load target as `project_dir = opts.project_dir or vim.fn.getcwd()` at four separate call sites (the load, unload, reload and resync-all entry points). lua/.../state.lua then appends config.root_state_file to it, so the load ledger is written to whatever directory Neovim happened to be sitting in. There is no git-root resolution and no guard that the cwd is a project root rather than a directory inside a source store.

THE OBSERVED CONSEQUENCE. A load run on 2026-11-12 at 01:03 local, one minute after a commit to the core manifest, wrote a 68KB ledger to agent-system/extensions/core/.claude-extensions.json -- a phantom recording 691 installed files at .claude/... paths relative to itself, with installed_dirs empty and no .claude/ tree ever created there. It sat untracked for a week. Its disposition is owned elsewhere and the file has since been deleted; what this task owns is the writer, so the next mis-rooted load does not recreate it.

WHY IT IS NOT MERELY UNTIDY. Two consumers resolve a ledger by a route that a nested copy can win. scripts/validate-artifact.sh's _cgs_find_repo_root walks UPWARD from the artifact's own directory to the first .claude-extensions.json, so for any path under agent-system/extensions/core/** it stops at the nested copy rather than the root. scripts/skill-base.sh's skill_get_extension_dir reads a bare cwd-relative ".claude-extensions.json", so anything invoked with cwd inside a source store sees only the extensions that copy lists. Both are fail-open and both were silent in this instance -- the upward walk because neither ledger carries a coupled_generated_surfaces key today, and the cwd-relative read because extension hooks are non-blocking by contract. Neither silence is a property to rely on: the first becomes a wrong answer the day that key is added to the root ledger, and the second already means every non-core extension's lifecycle hooks skip without a trace.

WHAT TO SETTLE IN RESEARCH, NOT HERE. (a) Whether project_dir should resolve via `git rev-parse --show-toplevel` from the cwd, or whether a refusal is the better behaviour when cwd is not already a project root -- the criterion is that a load must never write a ledger to a directory that is not the root of the tree being deployed into. (b) Whether a load into a legitimately non-git directory is a case that must keep working, which decides whether a git-toplevel resolution can be unconditional. (c) Whether the guard belongs in the four init.lua call sites or once inside state.lua's path construction, where every writer necessarily passes. (d) Whether unload and resync-all need the same treatment as load, given that an unload resolving to the wrong root would remove files from a tree it never deployed into.

VERIFICATION. A load invoked with cwd set to a directory inside agent-system/extensions/ either writes its ledger to the repository root or refuses outright, asserted against the filesystem rather than inferred from a return value; and a load invoked normally from the project root behaves exactly as it does today, with its ledger landing at the root and the same extension set recorded. The second half is the negative control and is required.

DONE WHEN. No load, unload, reload or resync path can write .claude-extensions.json to a directory that is not the root of the tree being deployed into; a mis-rooted invocation is visibly refused or correctly redirected rather than silently honoured; and a normal root-cwd load is demonstrably unchanged.

---

### 655. Declare generated paths so they collapse in review
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 513, Task 517, Task 553, Task 598, Task 654, Task 657, Task 688, Task 701, Task 717

**Description**: RE-GROUNDED 2026-11-24 ON THE /slice RULING. specs/decisions/slice-command-one-path-to-review.md gives this record's generated-path declaration a second consumer and overturns the ground it was last given ("Verdict on each open record", this record's row). A slice is a declared set of paths cut from the work-branch tip, and it is refused when it is over a size bar ("The size bar"). That bar counts added lines over the slice's paths, and "What is counted" in the same section excludes paths declared generated from the line count while still listing them. The declaration of generated paths is this record's. Until it exists every path counts toward the bar and the /slice proposal prompt says so, which makes the bar wrong, on the high side, in any repository that commits generated files: the ruling calls this a hard edge from the accuracy of the bar onto this record, not from the bar's existence.

So this record now serves two readers of one declaration: the review surface, where declared paths collapse, and the /slice line count, where they are excluded. Design the declaration so both read the same list. The count lives in the /slice script, in the place slice_bar_measurement_and_declaration leaves for an exclusion list; this record is ordered after that record and wires its declaration into that place, touching nothing else in the script. That edge is to be written by the foreground step in specs/698_slice_build_task_set/records/01_creation-runbook.md; until it has been run the predecessor may not exist, and the wiring half of this record waits on it while the declaration half does not.

=== ORIGINAL DESCRIPTION BELOW, UNCHANGED ===

Declare generated paths so they collapse in review

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in the repository that owns the source store, never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language under agent-system/**.

SCOPE: THE GENERATED-FILE DECLARATION ONLY. This record's slug still names branch-aware orchestration and squash landing; that work is no longer here. See "WHAT MOVED" below.

=== WHAT TO BUILD ===

A repo-agnostic mechanism declaring machine-written paths so they collapse by default in review. `.gitattributes` with `linguist-generated=true` is the mechanism; the declaration site, and whether it is generated or hand-maintained, is the design question. The system already knows which paths it generates -- task-management artifacts under specs/, the deployed .claude/** tree, the regenerated task list and roadmap -- so it can declare them rather than asking the operator to enumerate them. It must not change what is COMMITTED, only how it RENDERS in review.

Inputs to design for:
- `.claude-extensions.json` top-level keys, documented in context/standards/repo-level-declarations.md, are the existing home for a per-repository declaration (specs/decisions/commit-layer-cluster-ordering.md, "Inputs to the branch feature", item 5).
- A repository may ignore `specs/` wholly or in part; a declaration for an ignored path must be harmless there.
- Under the batch-worktree topology, and on that record's own unconfirmed assumption about bookkeeping commits (its "Unconfirmed assumption" section; the user has not ruled), the per-task squash commit carries code only wherever `specs/` is tracked, so the generated state files reach review as separate bookkeeping commits, not inside the squash. Design the declaration for the review surface a reader actually sees: the integration branch's range.

=== WHAT MOVED ===

Every branch-topology element this record used to carry is superseded by specs/decisions/batch-worktree-isolation-and-task-squash-landing.md, which amends specs/decisions/branch-topology-and-landing-strategy.md, and is owned by the task named here:
- Admission-time starting-branch verification, and per-invocation branch creation: `integration_branch_admission_and_batch_worktree`.
- Phase commits landing on the invocation's branch: `two_root_contract_dispatch_and_commit_scripts`, with `two_root_contract_in_hooks` and `two_root_classification_of_remaining_consumers`.
- Per-task squash landing: `per_task_attribution_squash_landing`.
- Failure and partial retention: `per_task_attribution_squash_landing` (the branch is left intact on a refusal) and `batch_worktree_cleanup_retention_orphan_report` (retention and cleanup).
- Documentation parity for the branch strategy: `branch_topology_documentation_parity`.
Do not build any of those here.

=== CARRIED STATE TO CORRECT AT PLAN TIME ===

- `file_scope` still lists the seven files of the superseded scope (two orchestration scripts, two commit scripts, one rule file, two standards documents). It was left unchanged because this description does not fix which files the declaration touches. Re-declare it from the plan, file by file; until then it over-claims territory on the commit scripts.
- `dependencies` still lists the predecessors of the superseded scope. They were left in place; the amending record's Edges section states which of them this scope still needs.

=== CONSTRAINTS ===

- Repo-agnostic: no literal branch name and no consumer-repo-specific path in any deliverable.
- git push and pull-request creation stay prohibited for agents (rules/pr-prohibition.md).
- Must not change commit scope, pathspec containment, or staging. This is a rendering declaration.

VERIFICATION. The declared generated paths render collapsed in review. Nothing that was committed before is committed differently. In a repository that ignores `specs/`, the declaration is inert and produces no warning.

---

### 642. Re-propagate the amended bounded-wait contract bullets to the carrying agent contracts and reconcile the lint checks
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 641

**Description**: Re-propagate the amended bounded-wait contract bullets to the carrying agent contracts and reconcile the lint checks.

== WHY ==

`bounded-build-waiter.md`'s "Canonical Agent-Contract Bullet (Generated-Copy Source)" section is the single authoritative source for a MUST/MUST NOT bullet pair that is copied VERBATIM into the `## Critical Requirements` lists of dispatchable agent contracts. Its own Brittleness Note states the consequence directly: a wording change at the source "is expected to be followed by a mechanical re-propagation pass across every literal copy."

The upstream task re-grounds that wording against a measured harness foreground cap, and the current MUST bullet contains exactly the two claims the measurement falsifies -- that the idiom belongs "all inside one Bash call that does not return control until the wait resolves," and that the plain foreground form is preferable "whenever the command plausibly fits within the Bash tool's own ceiling." Left unpropagated, 23 agent contracts keep instructing the single-call shape that was auto-backgrounded at roughly 180 seconds, which is the defect the upstream change exists to remove. A fix that lands only in the pattern document is a fix no dispatched agent reads at its point of use.

MEASURED SURFACE: 23 files under `agent-system/extensions/*/agents/` reference `bounded-build-waiter` (core 2, books 2, cslib 3, nix 2, nvim 2, python 2, rust 2, web 2, z3 2, email 1, latex 1, lean 1, typst 1). `extensions/core/scripts/lint/lint-agent-contracts.sh` enforces this surface mechanically and reads its forbidden phrasings from the source document's own fenced blocks at runtime: Check H verifies PRESENCE of the bullet pair across a curated in-scope array, Check K verifies ABSENCE of contradicting prose across every dispatchable agent contract using four anchor lines read verbatim from the "Forbidden-Shape Lint Anchor" block, and Check M covers the research-agent in-scope array (`BOUNDED_WAIT_RESEARCH_IN_SCOPE_RELATIVE_PATHS`).

Because the checks read from source at runtime, a wording change upstream shifts what the lint demands without any edit to the lint itself -- so this task must verify the lint still passes against the amended text rather than assume it does.

== DEPENDS ON ==

The upstream re-grounding task. Do not start until the amended bullet wording exists at its authoritative source; this task propagates that wording, it does not decide it.

== EDIT TARGET ==

SOURCE STORE, not the deployed tree. Per `.claude/rules/source-store-deploy-boundary.md`, read `source_dir` from `.claude-extensions.json` and edit at the mirroring path beneath it -- `/home/benjamin/.config/nvim/agent-system/extensions/` for the agent contracts and the lint script.

== SCOPE ==

(1) Determine which of the 23 referencing files actually carry a literal copy of the bullet pair versus merely a by-path pointer to the pattern document. Only the literal copies need the mechanical pass; a by-path pointer resolves to the amended text on its own. Record the classification -- the upstream document already models this with its own per-file measured classification tables, and the same standard of evidence applies here.

(2) Propagate the amended wording verbatim into every literal copy, honoring the source document's stated copy discipline: both bullets on a single physical line each, inserted as the next sequential item of the MUST and MUST NOT lists respectively, with no renumbering or rewording of surrounding bullets, and no divergent second copy left anywhere.

(3) Re-run `lint-agent-contracts.sh` and reconcile Checks H, K, and M against the amended text. Check K's predicate is the live hazard: it FAILs a file where a notification phrase and a background phrase co-occur in one window without a prohibitive marker, and the upstream task adds affirmative prose about what `run_in_background` IS for -- prose that could legitimately place those phrases near each other. If the amended text trips the predicate, fix the text or the window, not the predicate's intent; `CHECK_K_EXCLUDED_RELATIVE_PATHS` is currently empty and should stay empty unless a genuine domain-adapted mechanism justifies an entry, recorded inline with its reason.

(4) Confirm the curated in-scope arrays are still accurate. The upstream document records that three `-hard`-suffixed research agents were retired in the `routing_agents_hard` -> `hard_contracts` migration (23 research agents measured, now 20); verify the arrays reflect the current file set rather than carrying stale entries.

== OUT OF SCOPE ==

Do not re-litigate the bullet wording -- it is settled upstream, and a second divergent wording is the specific failure the single-source discipline exists to prevent.

Do not widen the propagation to agents that have never carried the bullet pair. The upstream document's Item 4 ruling and its Rule 5 Non-Propagation Ruling both record deliberate scope boundaries with stated reasons; extending coverage to new files is separate work, not part of a wording refresh.

Do not change any script's actual waiting behavior, including `lake-build-guard.sh`.

== ACCEPTANCE CRITERIA ==

(1) Every literal copy of the bullet pair matches the amended authoritative text exactly; a repository-wide search finds no surviving copy of the superseded wording and no divergent variant.
(2) The by-path-pointer-only files are identified as such and left unmodified, with the classification recorded.
(3) `lint-agent-contracts.sh` passes, with Checks H, K, and M each confirmed against the amended text rather than assumed.
(4) Any lint exclusion added carries an inline reason naming the domain-adapted mechanism that justifies it; no exclusion is added merely to make a check pass.
(5) Per `.claude/rules/no-task-references-in-deliverables.md`, no edited agent contract or lint script carries a task-number reference.
(6) Every edit lands in the source store, not under `.claude/**`.

== MIGRATION PROVENANCE (appended on relocation; everything above is the original record, verbatim) ==

RELOCATED into this repository on 2026-11-16 from the Logos/Verification repository
(~/Projects/Logos/Verification/specs/), where it was filed as `repropagate_bounded_wait_agent_bullets`. Every edit target it
names resolves only under this repository's source store at `agent-system/extensions/**`, and the
originating repository carries no `agent-system/` directory at all -- only a deployed `.claude/`
tree plus a `.claude-extensions.json` whose `source_dir` points here. A dispatch picking this
record up there could read nothing it was meant to edit and commit nothing it managed to write.
Procedure followed: `context/patterns/cross-repo-task-migration.md`.

CITATION RESOLVABILITY: every `specs/{NNN}_{slug}/issues.jsonl` path and `iss_*` entry_id cited
above resolves under the ORIGINATING repository, not this one. Read them repository-qualified --
`~/Projects/Logos/Verification/specs/<task-dir>/issues.jsonl`. No evidence was copied across; that
repository remains the single store of record for those entries.

PARENT RECORD STAYS BEHIND: authored as a child of the originating repository's
`produce_fresh_complete_gate_record`, COMPLETED there and not migrating. `parent_task` is null
here; the relation is prose, not an edge.

DEPENDENCY EDGES AT MIGRATION: the single declared edge -- on the upstream re-grounding record,
`reground_foreground_wait_cap_and_idiom` -- survives the move because both ends migrated
together, remapped into this repository's numbering space. Note also that this repository already
holds `audit_cross_extension_bounded_wait_duplication`, which rules on whether the bullet pair
should be INHERITED from one canonical place instead of copied into each contract. If that ruling
lands first, the mechanical propagation this record prescribes changes shape, so check it before
dispatch. No separate edge was added for it: it is already transitively upstream, via the
`same_turn_gate_runs_foreground` edge carried by the re-grounding record this one depends on.

FILE SCOPE AT MIGRATION: DERIVED -- the record carried none. Derived from its `== EDIT TARGET ==`
and `== MEASURED SURFACE ==` sections: the lint script plus the carrying agent contracts.

RE-MEASURED AT MIGRATION, and the body above is now stale on this point: the description states
23 files under `agent-system/extensions/*/agents/` reference `bounded-build-waiter`. Today the
count in this repository is TWENTY-FIVE (`grep -rl bounded-build-waiter agent-system/extensions/*/agents/`),
per extension: books 2, core 2, cslib 3, email 1, latex 1, lean 1, nix 2, nvim 2, python 2,
rust 2, typescript 2, typst 1, web 2, z3 2. The typescript extension's two agents are the
addition. Treat 25 as the live figure, re-derive again at dispatch, and keep Scope item (1)'s
literal-copy-versus-by-path-pointer classification as the thing that actually governs which of
them need the mechanical pass.

---

### 641. Re-ground the documented foreground-wait cap and make the bounded-waiter idiom survive a long wait
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 454, Task 561

**Description**: Re-ground the documented foreground-wait cap and make the bounded-waiter idiom survive a long wait.

== WHY ==

The canonical bounded-waiter idiom does not behave as documented, and two agents in one orchestration run lost real wall-clock to it.

MEASURED (task 286, issues.jsonl entry_id iss_1794369582063_zvzSyC, class waiter-infra-deviation, severity minor): the canonical idiom -- an inner `timeout 540 bash -c 'while kill -0 "$pid"; do sleep N; done'` loop issued with the Bash tool's own `timeout` parameter raised to 600000 -- was auto-backgrounded by the harness at roughly the 180-second mark DESPITE the raised parameter. This is a harness-level foreground cap distinct from the documented 120000ms Bash-tool default, and neither pattern document anticipates it. The implement agent recovered without ending its turn by switching to a sequence of ~150-second-bounded foreground `kill -0` polls on the same captured PID, issued back-to-back across 8 segments until the process exited naturally with EXIT=0.

This falsifies load-bearing prose in both documents, not a detail. `external-process-wait.md` Rule 1 step (2) states that raising the tool parameter to 600000 is what makes an inner bound "meaningful at all," and its "Why 540 < 600" paragraph derives the 60-second margin from a 600-second foreground budget that the measurement says does not exist. `bounded-build-waiter.md`'s canonical idiom carries `timeout 3000`, and its shape taxonomy declares sub-case 3a ("the call fits under the 600s ceiling but the parameter was left at its default") resolvable by raising the parameter alone. If the real cap is near 180s, 3a's remedy is wrong for everything above the cap and the 3b sequencing path is the normal case rather than the exception.

CORROBORATING OBSERVATION from the same run, attributed to the orchestrate lead's own transcript rather than to a logged entry: the research-phase agent on the same task stalled the orchestration loop across FOUR separate returns because it launched its waiters with `run_in_background` -- which returns immediately -- and therefore idled instead of waiting, returning no-op text of the form "I'll wait for this notification before continuing" each time. The orchestrate lead had to hold the bounded wait itself in the foreground to keep the loop alive. The failure mode therefore has two distinct faces: (a) the documented foreground idiom silently exceeding a harness cap it does not know about, and (b) an agent reaching for `run_in_background` as the apparent fix and thereby not waiting at all. Both cost wall-clock in a run already dominated by a 26-minute gate, so the remedy's value is concrete rather than stylistic.

Face (b) is a documentation gap even though both documents already forbid the shape. `external-process-wait.md` Rule 3 prohibits `run_in_background` for CI waits inside a subagent, and `bounded-build-waiter.md`'s taxonomy shape 1 prohibits it for agent-chosen local-gate backgrounding. The prohibition did not stick because it is stated only negatively: neither document states the mechanical reason -- that `run_in_background` returns control immediately, so it is structurally incapable of being a wait -- nor what the affordance IS legitimately for.

== EDIT TARGET ==

SOURCE STORE, not the deployed tree. Per `.claude/rules/source-store-deploy-boundary.md`, read `source_dir` from `.claude-extensions.json` and edit at the mirroring path beneath it. For the core extension this resolves to:

- `/home/benjamin/.config/nvim/agent-system/extensions/core/context/patterns/external-process-wait.md`
- `/home/benjamin/.config/nvim/agent-system/extensions/core/context/patterns/bounded-build-waiter.md`

Note the source-store copy of `bounded-build-waiter.md` is ahead of the deployed copy (35572 vs 26113 bytes); read the source copy, never the deployed one, as the basis for any edit.

== SCOPE ==

(1) Establish what the real foreground cap actually is. One observation at ~180s is a signal, not a specification. Measure it rather than writing 180 into the documents as given -- determine whether the cap is wall-clock on the call, whether the raised `timeout` parameter has any effect on it at all, and whether it varies. If the measurement cannot pin a single number, the documents should say what is known and prescribe a margin that is safe under the uncertainty, rather than asserting precision that was not measured.

(2) Make the documented idiom one that survives a long wait. The chained-bounded-segments shape is what empirically worked, so prescribe a loop of bounded segments against a captured PID with an explicit re-entry instruction -- not a single call with a large inner timeout. This means `bounded-build-waiter.md`'s "Sizing a Wait Near the Per-Call Ceiling" subsection stops being an edge case for jobs near a 600s ceiling and becomes the governing shape for any wait beyond the measured cap, and `external-process-wait.md` Rule 1's four steps plus its "Why 540 < 600" derivation are restated against the measured cap.

(3) Reconcile the 3a/3b sub-case split in `bounded-build-waiter.md`'s shape taxonomy and in `external-process-wait.md` Rule 1 against the measurement. Whatever band 3a still covers after the measurement, state it; do not leave prose asserting that raising the parameter is sufficient for calls the measurement shows it is not sufficient for.

(4) State plainly why `run_in_background` is NOT the fix for a wait -- it returns immediately, so it cannot block -- and say what it IS for, so the affirmative mechanism is on the page next to the prohibition rather than the prohibition standing alone.

(5) Record the cost of both faces concretely, so a reader can see the remedy is load-bearing rather than cosmetic.

== OUT OF SCOPE ==

Do not change any script's actual waiting behavior as part of this task. If a script needs changing, record it as a separate finding rather than absorbing the work here.

Do not update the literal bullet-pair copies carried by the 23 agent contracts that reference `bounded-build-waiter`, and do not touch `extensions/core/scripts/lint/lint-agent-contracts.sh`. That propagation is a separate, downstream task; `bounded-build-waiter.md`'s own Brittleness Note anticipates it as a mechanical pass following any wording change here. Amend the "Copy this exact text" fenced block in this task only insofar as it is the authoritative source for that wording -- leave its downstream copies alone.

== ACCEPTANCE CRITERIA ==

(1) The real foreground cap is established by measurement, with the method and the result recorded; no number appears in either document that is not either measured or explicitly flagged as a safety margin under stated uncertainty.
(2) Both documents prescribe a chained-bounded-segments shape with a captured PID and an explicit re-entry instruction for any wait beyond the measured cap.
(3) No surviving prose in either document asserts a 600-second foreground budget, or asserts that raising the Bash `timeout` parameter alone resolves a call above the measured cap.
(4) Both documents state affirmatively why `run_in_background` cannot serve as a wait, and what it is for.
(5) The cost of both failure faces is recorded with its source: the implement-side cap overrun cited to the issue-log entry above, the research-side idling attributed to the orchestrate lead's transcript and NOT presented as a logged entry.
(6) Per `.claude/rules/no-task-references-in-deliverables.md`, the documentation edits themselves carry NO task-number references. Task numbers and the entry_id are permitted in this description and in specs/** artifacts only; in the pattern documents, cite durable anchors (file names, section headings, the measured behavior itself).
(7) Every edit lands in the source store, not under `.claude/**`.

== MIGRATION PROVENANCE (appended on relocation; everything above is the original record, verbatim) ==

RELOCATED into this repository on 2026-11-16 from the Logos/Verification repository
(~/Projects/Logos/Verification/specs/), where it was filed as `reground_foreground_wait_cap_and_idiom`. Every edit target it
names resolves only under this repository's source store at `agent-system/extensions/**`, and the
originating repository carries no `agent-system/` directory at all -- only a deployed `.claude/`
tree plus a `.claude-extensions.json` whose `source_dir` points here. A dispatch picking this
record up there could read nothing it was meant to edit and commit nothing it managed to write.
Procedure followed: `context/patterns/cross-repo-task-migration.md`.

CITATION RESOLVABILITY: every `specs/{NNN}_{slug}/issues.jsonl` path and `iss_*` entry_id cited
above resolves under the ORIGINATING repository, not this one. Read them repository-qualified --
`~/Projects/Logos/Verification/specs/<task-dir>/issues.jsonl`. No evidence was copied across; that
repository remains the single store of record for those entries.

PARENT RECORD STAYS BEHIND: this record was authored as a child of the originating repository's
`produce_fresh_complete_gate_record`, which is COMPLETED there and is not migrating. That edge
cannot be expressed in this repository's numbering space, so `parent_task` is null here and the
relation is recorded as prose instead. The parent is the run the measurement came from, not
unfinished upstream work.

DEPENDENCY EDGES AT MIGRATION: the downstream propagation record
(`repropagate_bounded_wait_agent_bullets`) migrated together with this one, so the edge between
them survives, remapped into this repository's numbering space. Two further edges were ADDED at
migration, against the two tails of the serialized chains already standing in this record's exact
two-file territory: `same_turn_gate_runs_foreground` (which declares both of this record's files)
and `bounded_waiter_load_sizing_and_output_capture` (tail of the
detach-form -> lint-coverage -> load-sizing chain over `bounded-build-waiter.md`). Unlike the
`git-commit-phase.sh` territory, the bounded-waiter cluster here IS serialized by observed house
practice, and this record amends the same load-bearing prose those records amend; dispatching it
concurrently would produce a three-way race on one document.

FILE SCOPE AT MIGRATION: DERIVED -- the record carried none, which the pre-dispatch review
reports as a defect in its own right. Derived from its own `== EDIT TARGET ==` section, which
names both pattern documents explicitly.

---

### 640. Add a derived-percentage bug class to the census methodology standard
- **Effort**: 30 minutes
- **Status**: [NOT STARTED]
- **Task Type**: markdown
- **Topic**: agent-system
- **Dependencies**: None

**Description**: Observed during task 275's research phase, session sess_1791884846_4f1288; cited evidence: entry_id iss_1791885300710_wlLHuY in specs/275_refactor_repo_tooling_to_four_layer_architecture/issues.jsonl. MEASURED: task 275's seed report claimed 'docs/ci.md is 94% generated (1,372 of 1,457 lines inside GENERATED markers)'. The true figure is 7% (103 lines). The author measured the span from the first BEGIN marker to the last END marker, rather than summing the content inside each marker pair; the numerator was thereby inflated by every line lying between the generated regions, and 1,354 lines of hand-written prose were counted as generated. The false figure was load-bearing -- it was the stated justification for the program's entire recommended first wave -- and it was caught only because the research phase was instructed to re-derive rather than trust the seed. context/standards/census-methodology.md already codifies a Three-Part Rule (derive once; record the exact command; cross-check before publishing or acting) and a 'Three Bug Classes' catalogue, each class a specific previously-observed way a repo-wide count silently comes out wrong. This defect is a fourth such class and belongs in that catalogue: for a RATIO or PERCENTAGE over delimited regions, measuring the outer span between the first opening delimiter and the last closing delimiter instead of summing each delimiter pair's own interior. SCOPE DISCIPLINE -- this is deliberately the smallest and lowest-value of the three items in its batch, approved on the understanding that this instance was already caught and corrected. It must not be inflated. Add the bug class as prose, with the concrete 94%-vs-7% numbers as its worked example and both measurement methods named, plus the authoring/review instruction that a published percentage states its numerator and denominator separately and is cross-checked per part 3 of the existing Three-Part Rule. Do NOT add a new enforcement script, a new census-count.sh subcommand, a lint, or a hook. ACCEPTANCE CRITERIA: (1) census-methodology.md carries the new bug class in the same shape as the three existing ones, with the measured 94%/7% worked example and both the wrong (outer-span) and right (per-pair sum) methods named; (2) the authoring instruction for derived-percentage claims is stated explicitly and tied to the existing Three-Part Rule rather than restating it; (3) no new script, subcommand, test or hook is added by this task; (4) the file stays internally consistent with its own claim that census-count.sh is the shipped tool implementing the method -- if the new class has no corresponding subcommand, say so plainly rather than implying one exists. EDIT TARGET: the source store at /home/benjamin/.config/nvim/agent-system/extensions/core -- this repo's .claude/ is a gitignored deploy artifact and edits there are wiped by the next regeneration.

== MIGRATION PROVENANCE (appended on relocation; everything above is the original record, verbatim) ==

RELOCATED into this repository on 2026-11-16 from the Logos/Verification repository
(~/Projects/Logos/Verification/specs/), where it was filed as `guard_derived_percentage_claims`. Every edit target it
names resolves only under this repository's source store at `agent-system/extensions/**`, and the
originating repository carries no `agent-system/` directory at all -- only a deployed `.claude/`
tree plus a `.claude-extensions.json` whose `source_dir` points here. A dispatch picking this
record up there could read nothing it was meant to edit and commit nothing it managed to write.
Procedure followed: `context/patterns/cross-repo-task-migration.md`.

CITATION RESOLVABILITY: every `specs/{NNN}_{slug}/issues.jsonl` path and `iss_*` entry_id cited
above resolves under the ORIGINATING repository, not this one. Read them repository-qualified --
`~/Projects/Logos/Verification/specs/<task-dir>/issues.jsonl`. No evidence was copied across; that
repository remains the single store of record for those entries.

DEPENDENCY EDGES AT MIGRATION: none in either direction, before or after the move.

FILE SCOPE AT MIGRATION: the single declared path, rewritten from the originating repository's
absolute source-store form to this repository's relative house style. Nothing dropped, nothing
derived.

TERRITORY CONTENTION: none. No open record in this repository declares
`context/standards/census-methodology.md`.

---

### 631. Replace test-typescript-verify.sh's fixed-depth REPO_ROOT walk with a boundary-safe resolver
- **Effort**: small
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [631_gate29_typescript_test_fixed_depth_walk/reports/01_fixed-depth-walk-already-fixed.md]
- **Plan**: [631_gate29_typescript_test_fixed_depth_walk/plans/01_gate29-already-green-closure.md]
- **Summary**: [631_gate29_typescript_test_fixed_depth_walk/summaries/01_gate29-already-green-closure-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/typescript/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh.

verify-deploy.sh gate 29 (lint-test-root-resolution.sh) reports exactly ONE violation across 200 files, and it is agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh: an unconditional fixed-depth walk assigns/uses REPO_ROOT at effective depth 5 against this file's safe extension-root boundary of 2. The lint's own message names the remedy: use common_test_repo_root / common_test_ext_root from scripts/lib/common.sh, or add a git-first fallback / validated-candidate guard if a fixed walk is genuinely required.

WHY IT MATTERS BEYOND THE LINT: a 2-level divergence between the source-store original and the deployed mirror is precisely the depth that makes a path resolve differently in the two trees. This is the same hazard class the source-store/deploy boundary rule exists to prevent.

KNOWN CASCADE: this single violation is also the sole cause of test-gate-registry-resolution.sh's case32 failure (that case invokes verify-deploy.sh --only-gate 29 and checks its exit status). Fixing this clears both.

ACCEPTANCE: lint-test-root-resolution.sh reports 0 violations; test-typescript-verify.sh still passes standalone.

---

### 609. Stop a pending user question from charging its own task into failed_tasks and killing its dependents
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 534, Task 543, Task 547, Task 577
- **Research**: [609_pending_ask_user_charged_to_failed_tasks/reports/01_ask-user-charge-remaining-gaps.md]
- **Plan**: [609_pending_ask_user_charged_to_failed_tasks/plans/01_ask-user-charge-remaining-hardening.md]
- **Summary**: [609_pending_ask_user_charged_to_failed_tasks/summaries/01_ask-user-charge-remaining-hardening-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: an /orchestrate --hard --lit run over BimodalLogic tasks 925 and 924, session sess_1794425759_f1ad4f. Defect class ASK_USER_CHARGED_TO_FAILED_TASKS.

## Goal

A pending user question is not a task failure. Today it is recorded as one, and the record is never retracted, so answering a blocking question is what kills the task that asked it.

## The mechanism, measured end to end -- RE-DERIVE rather than trusting this snapshot

1. `scripts/orchestrate-cycle-postflight.sh` resolves `verdict` at roughly line 1719. `ask_user` takes precedence over every other signal there: when a `user_decision` payload is present on the handoff or `.return-meta.json`, the verdict is `ask_user` regardless of what the status ladder did with `dispatch_status`.
2. The same script then charges `failed_tasks` at roughly line 2162, under `if [ "$dispatch_status" = "failed" ] || [ "$dispatch_status" = "blocked" ] || [ "$offschema_dispatch_status" = "true" ]`. That condition never consults `verdict`. So a `blocked` dispatch that produced a pending, answerable question is charged exactly like a dispatch that genuinely failed.
3. `skills/skill-orchestrate/SKILL.md`'s Move 3 routes the `ask_user` verdict into `pending_ask_user[]` for Move 4's batched `AskUserQuestion` relay, and Move 4 records the answer via `scripts/orchestrate-record-decision.sh`. Nothing in that path clears a `failed_tasks` entry -- the decision writer is documented as single-responsibility (append one entry to `.decisions.json`) and touches no multi-state file.
4. The next cycle's `scripts/orchestrate-cycle-plan.sh` filters an already-`failed_tasks` task out of the eligible set, and emits for each dependent "a predecessor dependency reached a non-completed terminal status or is itself failed; this task can never proceed".

OBSERVED LIVE: task 925 returned `dispatch_status=blocked` with a blocking `user_decision`; postflight returned `verdict=ask_user` AND charged 925 into `failed_tasks`. The relay asked the question, the user answered, the answer was recorded. The following cycle then produced `dispatch: []`, `blocked: [{task: 924, reason: "a predecessor dependency reached a non-completed terminal status or is itself failed; this task can never proceed"}]`, with `failed_tasks: [924, 925]` -- 924 charged by the `has_failed_pred` branch in cycle-plan.sh on the strength of 925's bogus entry. Zero dispatches. Both tasks dead for the run until `failed_tasks` was cleared by hand, after which both completed normally in the same invocation.

GENERALIZATION: this is not specific to those tasks or that question. Every blocking `AskUserQuestion` in this system kills its own task and every dependent at the moment the human answers it.

## Candidate remedies -- EVALUATE, do not assume one

(i) Gate the charge on the verdict: skip it when `verdict = "ask_user"` AND the dispatch is not off-schema. Preserve the off-schema charge -- `halt` is literally `offschema_dispatch_status` (see the script's own return-shape block), and an off-schema status is a protocol violation whose outcome cannot be trusted, not a resumable condition.
(ii) Clear the entry when the corresponding `pending_ask_user` entry is answered, in Move 4 or in `orchestrate-record-decision.sh`. Weigh against that script's stated single-responsibility contract before extending it.
(iii) Settle explicitly what happens when a question is NEVER answered (non-interactive run, user declines, run ends). Verify the claim that a safety net already exists: the next cycle's `scripts/orchestrate-triage-classify.sh` should classify the still-blocked task `needs_human`, and `scripts/orchestrate-cycle-plan.sh`'s `needs_human` branch charges `failed_tasks` there. If that holds, postflight pre-charging is not merely harmful but redundant, and the division of labour is the argument for (i).

ALSO IN SCOPE -- the unblocking half: clearing `failed_tasks` was necessary but not sufficient in the observed instance. The plan's Phase 2 marker was left `[BLOCKED]` by the escalating dispatch and nothing in the loop clears it once the question is answered, so it had to be flipped to `[NOT STARTED]` by hand too. Decide whether answering a blocking question should also retract the phase marker the escalation set, and where that belongs. Note `scripts/orchestrate-cycle-plan.sh` and `scripts/orchestrate-build-dispatch.sh` contain no `BLOCKED` phase-marker handling at all today.

## Relationship to adjacent records -- SHARED TERRITORY, READ BEFORE STARTING

Task 577 closes the INVERSE cascade-amplifier failure on the `needs_human` triage path, where an aux plan-revision remedy is in flight. Its `file_scope` excludes `scripts/orchestrate-cycle-postflight.sh` and its trigger is a `partial` status with non-empty handoff `blockers[]`, so this is a genuinely distinct write site, not a duplicate. But the two share `skills/skill-orchestrate/SKILL.md` and `docs/architecture/orchestrate-state-machine.md`, and 577's own "ALSO IN SCOPE" paragraph states the same underlying principle: a dependent must not be written off while its predecessor's remedy is in flight. Per the "Batching Is the Default" guardrail the overlap is handled with a dependency edge and a sequence, not an exclusion -- hence the edge on 577. Consider whether both records should converge on one stated rule about when `failed_tasks` may be charged at all, rather than two independent patches.

## Acceptance

A regression test under `scripts/tests/` that FAILS on today's code: a `blocked` dispatch carrying a `user_decision` payload must NOT appear in the multi-state `failed_tasks` array, while an off-schema dispatch still must. Plus a case proving a dependent is not declared unreachable while its predecessor's user question is pending. State the chosen rule in `docs/architecture/orchestrate-state-machine.md` (its "Consolidated Output and Exit-Status Resolution" section is where `failed_tasks` semantics are described) and in `skills/skill-orchestrate/SKILL.md`'s Move 3 bookkeeping block.

NOTE ON THE ORIGINATING INSTANCE: the charge site was already corrected in the source store during the originating session, and the originating tasks were unblocked by hand and completed. This record is about the REMAINING hardening -- the regression test, the documented rule, remedy (iii)'s never-answered case, and the phase-marker half -- not about recovering any particular task. Re-derive the current state of the charge site rather than assuming either the pre-fix or post-fix shape.

DURABLE EVIDENCE (in the BimodalLogic repo, /home/benjamin/Projects/BimodalLogic): specs/events.jsonl; specs/.orchestration/.return-meta-multi-sess_1794425759_f1ad4f.json (metadata.detected_defects[0], class ASK_USER_CHARGED_TO_FAILED_TASKS).

---

### 605. Flag an advisory known-failures roster row whose named suite now passes
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 476, Task 523, Task 586, Task 604

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md).

GOAL. scripts/tests/known-failures.txt is an ADVISORY-ONLY baseline roster: run-all.sh reads it to
annotate a failing suite EXPECTED vs NEW, and a missing or truncated file changes nothing about
which suites run. That advisory status is exactly why a row that has gone STALE -- its named suite
now passes -- fails nothing and rots silently. Three such rows existed and were found only because
a human looked during planning; neither the dispatch description nor the research report had named
them. Add a check that FLAGS a roster row whose named suite now passes.

=== WHERE THE TWO INPUTS ALREADY MEET ===

run-all.sh already holds both halves at classification time:
  - KNOWN_FAILURE_CATEGORY, the basename-keyed map built from the roster (~lines 538-547), and
  - the per-suite pass/fail results it classifies against (~lines 966-988).
The stale-row check is the INVERSE of the lookup already there: today it asks "is this FAILING
suite in the roster"; the new check asks "is this ROSTER ROW's suite passing". Prefer that site
over a new standalone scanner unless there is a stated reason not to -- a separate scanner would
have to re-run the corpus to learn what run-all.sh already knows.

=== THE LOAD-BEARING DISTINCTION: PASSED vs NOT RUN ===

run-all.sh supports narrowing its suite set. A roster row whose suite was NOT RUN in a given
invocation must NOT be reported stale -- only a row whose suite RAN and PASSED. Getting this wrong
turns every narrowed run into a false-positive generator, which is how an advisory report earns
being ignored or deleted. State the predicate explicitly and cover the narrowed-run case in the
verification, not just the full-corpus case.

=== ADVISORY STATUS MUST SURVIVE ===

The roster is advisory by deliberate design (see known-failures.txt's own header and run-all.sh's
--fail-on-new contract). A stale-row report must therefore stay a REPORT, not become a new failure
mode. Rule explicitly on which it is -- an unconditional warning line, a --fail-on-new-style
opt-in, or silent-by-default -- and do not let it change the exit status of a run that would
otherwise be green absent an explicit opt-in.

=== CURRENT ROSTER STATE (verified at task-creation time, so no cleanup is owed) ===

The three stale rows that motivated this are ALREADY REMOVED. known-failures.txt currently carries
exactly three rows, none naming the repaired suites:
  test-run-all-parallel.sh|intermittent|...
  test-gate-cache-equivalence.sh|load-sensitive|...
  test-verify-deploy-context-budget.sh|real-defect|...
This task is therefore purely the missing CHECK. Do not spend a phase re-removing rows that are
already gone, and do not treat those three live rows as stale without actually running them.
Note the roster header already states the standing policy this check mechanizes: a `needs-owner`
row "is a known gap, not an accepted steady state".

=== NON-GOALS ===
- Do NOT make the roster authoritative or non-advisory.
- Do NOT remove or re-triage the three live rows as part of this work.
- Do NOT build the fixture dependency-declaration drift lint here; that is the prerequisite task.

=== DEPENDENCY RATIONALE ===

Depends on the fixture-drift-lint task for SERIALIZATION, not semantics -- nothing here needs that
detector to exist first. Both tasks land guidance in context/standards/shell-script-testing.md, and
an unordered overlap on a shared file is batched as a sequence rather than excluded, per
context/patterns/batch-orchestration-guardrails.md's "Batching Is the Default".

=== AUDIT TRAIL (citations backing this proposal) ===
Raised by /orchestrate's conclusion stage, session sess_1794402680_74378a, channel (b)
(agent-system change request); approved by the user at the orchestrate-lead level before dispatch.
- task 569, entry_id iss_1794382676221_Vzf8li -- class "incomplete prior remedy", severity minor:
  the three stale known-failures.txt rows, named by neither the dispatch description nor the
  research report, discovered during planning and added as a plan phase. This is the citation that
  drives this task.
- task 569, entry_id iss_1794382148686_HUfPaU -- class "stale dispatch description", severity
  minor: the paired citation, which drives this proposal's sibling fixture-drift-lint task.
Both citations are from the same task, so there is no cross-task grouping to preserve. Neither
carried a suggested_channel hint, so no hint override applies.

=== GAP CONFIRMED MECHANICALLY AT TASK-CREATION TIME ===
run-all.sh's classification loop iterates FAILED_SUITE_NAMES only and asks
KNOWN_FAILURE_CATEGORY["$base"] per FAILING suite. Nothing anywhere in the script iterates the
roster itself, and a grep for stale/now-pass/obsolete row handling returns no hit in any
roster-related code path. The inverse direction is genuinely absent, not merely undocumented.

=== FILE TERRITORY (backlog reconciliation run at task-creation time) ===
Mechanically corroborated overlaps against the open backlog, from
scripts/audit-task-proposals.sh. None is a duplicate; each is shared territory to sequence:
  BOTH scripts/tests/run-all.sh AND scripts/tests/known-failures.txt
        -- shared with #586 (the standing suite/gate wall-clock cost consumer, whose
           delete/optimize/DEMOTE remit edits roster rows). This is the strongest mechanical
           overlap in the corpus for this task: two shared paths. Subjects are disjoint (cost
           versus row staleness), so this is a sequencing concern, not a merge. Note #586 is a
           STANDING task, so do not take a dependency on its completion.
  scripts/tests/run-all.sh                 -- also shared with #476 (declare the red Gate 8
                                              suites expected, i.e. ADDING roster rows -- the
                                              opposite direction from this task) and #584.
  context/standards/shell-script-testing.md -- shared with #511, #523, and this proposal's own
                                              prerequisite task.
Every other audit verdict was Pass-2 semantic only (mech=none, no shared paths) and is
uncorroborated noise -- the scorer's known inflation against verbose corpus records. The closed
record that built the EXPECTED/NEW machinery this task inverts was checked; the absence of any
roster-side iteration in today's run-all.sh is the direct evidence that it stopped at the
failure-side direction.
=== AMENDMENT: A SECOND STALENESS DIMENSION -- DANGLING PATH CITATIONS ===

The check this task builds must cover TWO kinds of roster rot, not one. The original dimension
above is "the named suite now passes". The second, added here, is "a path this row CITES no
longer resolves".

MEASURED INSTANCE. known-failures.txt's test-gate-cache-equivalence.sh row cites
`specs/170_isolate_shell_suites_from_host_state/reports/02_corpus-triage-ledger.md` as its triage
home. That task has since been archived, so the live path is
`specs/archive/170_isolate_shell_suites_from_host_state/reports/02_corpus-triage-ledger.md`. The
cited path does not resolve. Nothing flagged it; it was found only because a human followed the
citation while triaging that suite.

WHY THIS BELONGS HERE RATHER THAN IN ITS OWN TASK. It is the same silent rot in the same advisory
file, discovered the same way (a human happening to look), and closable by the same check at the
same site. A roster row's value is almost entirely in its reason text and the pointers that text
carries -- a row whose citation dead-ends has already lost most of its worth, exactly like a row
whose suite now passes. Building a separate scanner for it would duplicate this task's own
machinery.

SCOPE OF THE PATH CHECK. Validate `specs/`-rooted path citations appearing in a roster row's
reason field: flag a cited path that does not exist on disk, and where an archived sibling DOES
exist at `specs/archive/<same-basename>/...`, say so in the finding so the fix is obvious. Do not
attempt to repair the row automatically -- a citation may be stale for reasons other than
archival (a renamed report, a genuinely deleted record), and guessing is worse than reporting.
Do not extend this to arbitrary URLs or to prose mentions that are not path-shaped.

THE ADVISORY-STATUS AND PASSED-vs-NOT-RUN RULINGS ABOVE APPLY UNCHANGED to this second dimension.
A dangling citation is a REPORT, never a new failure mode, and must not change the exit status of
an otherwise-green run absent an explicit opt-in.

=== CORRECTION TO "CURRENT ROSTER STATE" ABOVE ===

That section states the roster carries exactly three rows. It now carries FOUR -- a
test-double-loading-check.sh row (class real-defect, Case 5 bucket-classification assertion) has
been added since this description was written. The section's substantive point is unaffected: the
three stale rows that motivated this task are still gone, and this task is still purely the
missing check. Verify the live roster contents before relying on any count stated here.

---

### 598. Provide a sanctioned in-dispatch remedy for a mechanically coupled pair path dropped by git-commit-scoped.sh's V10 containment guard
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 548, Task 553, Task 597

**Description**: META TASK. Source store resolved from .claude-extensions.json: /home/benjamin/.config/nvim/agent-system/extensions. All edits land there, never under .claude/**.

Measured in task 853 (citations: 853:iss_1794306406773_b3PFRR, 853:iss_1794306480665_1NQyk3). scripts/git-commit-scoped.sh's V10 containment guard drops any positive pathspec lying outside the dispatching task's declared file_scope and reports exit 7 when the commit otherwise succeeded. There is no sanctioned in-dispatch remedy for a MECHANICALLY COUPLED pair file - a path whose edit is REQUIRED by another edit the phase is making.

Concrete instance: a @[nolint unusedArguments] attribute requires a paired entry in scripts/nolint-attribute-allowlist.txt (enforced by scripts/check-module-invariants.sh C26), but that path was not in task 853's file_scope, so the guard dropped it. git-commit-scoped.sh has no --allow-out-of-scope flag (that flag belongs to scripts/git-snapshot.sh). The implementing agent landed the pair in a separate commit invoked WITHOUT --task rather than mutating state.json's file_scope from an implementation dispatch - a defensible workaround, but the required pairing then lands outside the task-scoped commit, so the commit no longer records the coupled change as part of the phase that necessitated it.

The structural reason no in-dispatch remedy exists: scripts/update-task-status.sh's --file-scope-add is RESTRICTED to operation=postflight with target_status in {research, plan, implement}, i.e. it fires AFTER the phase's commits. The widening surface and the moment the widening is needed are on opposite sides of the commit.

Design the remedy and state the rejected alternatives. Candidate shapes: (a) a narrow, audited coupled-path allowance in git-commit-scoped.sh keyed on a repo-declared pairing manifest (attribute -> allowlist, generated-artifact -> source), so V10 never drops a path the repository itself declares as coupled - this keeps the guard's refusal semantics intact for genuinely unrelated paths; (b) a pre-commit, in-dispatch file_scope widening path narrower than the full --file-scope-add surface, with its own stderr announcement in the shape of emit_file_scope_notice(); (c) leave the mechanism alone and discharge the problem entirely at plan-authoring time via the coupled-surface declaration obligation (the sibling task this one depends on), accepting a residual failure mode for pairings a plan could not foresee. Whichever is chosen, the no-sanctioned-remedy state must end: the dispatch-time guidance must name one procedure an implementing agent can follow without either widening the commit pathspec or mutating state.json mid-dispatch.

Coordinate with the plan-authoring declaration obligation landed by the task this one depends on: if that obligation makes coupled paths a plan-time declaration, remedy (a)'s manifest may be derivable from the plan's own Files to modify harvest (scripts/plan-file-scope-harvest.sh) rather than a second hand-maintained list.

PRIOR RECORDS -- decide explicitly, do not silently resurrect. `plan_contingency_file_scope_and_containment_drop` (#839, ABANDONED) owned the same V10-plus-harvest mechanism from a different trigger: a plan's declared Scope Hypothesis CONTINGENCY file, never harvested because `plan-file-scope-harvest.sh` deliberately reads only the `Files to modify` block (its own header states the exclusion outright). `git_commit_scoped_gate_refusal_diagnostic` (#845, ABANDONED) owned a narrow, message-only diagnostic defect in the same script and is NOT this record's subject. The coupled-PAIR-path trigger measured in task 853 is new residue on the mechanism #839 left unsettled; if that record's design question was abandoned as policy, settle this one the same way explicitly rather than by implementation.

EDIT TARGET, binding. Re-derive the source store rather than trusting any path quoted here: `source_dir` lives PER-EXTENSION at `.extensions.<name>.source_dir` in `<project-root>/.claude-extensions.json`, not as a top-level key -- a top-level `jq -r '.source_dir'` returns null and must NOT be read as the key being absent. All seven loaded extensions resolve under /home/benjamin/.config/nvim/agent-system/extensions/<name>. Edit at the path mirroring the deployed one; a hand-authored file under .claude/** is silently wiped by the next regeneration.

NOT a repair of this repository's own gates. `.githooks/pre-commit`, `scripts/typst-sync-check.sh`, `scripts/check-module-invariants.sh`, `scripts/nolint-attribute-allowlist.txt`, `typst/generated/status.typ` and the generated README inventory blocks are correct as they stand; do not edit them. The subject is agent-system guidance and mechanism only.
=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository on 2026-11-11, under the ruling that all meta records
live in this repository, following context/patterns/cross-repo-task-migration.md. The description
above was copied programmatically, not retyped: every iss_* id, line number and enumerated
sub-fault is as authored.

CITATION RESOLVABILITY (procedure step 3). Approach used uniformly across this migration:
REPOSITORY-QUALIFIED ABSOLUTE PATHS. Every citation of the form NNN:iss_* above resolves in the
source repository only, at:
  /home/benjamin/Projects/BimodalLogic/specs/{NNN}_{slug}/issues.jsonl
Read any bare task number in the text above as a pointer into that repository's numbering space,
never this one's. The cited logs were verified present at migration time.

FILE SCOPE (procedure step 7). The scope declares source-store paths only, matching this
repository's house style. The source record declared them as absolute ~/.config/nvim/agent-system
paths; they are relativized here because agent-system/** is a real path in this repository's tree,
which is what this repository's own overlap gate runs over. A consequence of the move, not a
correction.

DEPENDENCY EDGES (procedure step 8), AND A STALE PREMISE CORRECTED. The source record's edge on
coupled_generated_surfaces_in_plan_authoring is a both-ends-move edge: that record migrated in the
same sweep and the edge is remapped to its new number here.

A PREMISE IN THE TEXT ABOVE IS STALE, AND THE CORRECTION CHANGES WHAT THIS RECORD OWES. The text
names plan_contingency_file_scope_and_containment_drop as "(#839, ABANDONED)" and
git_commit_scoped_gate_refusal_diagnostic as "(#845, ABANDONED)". Both statements were true of the
SOURCE repository and are FALSE here: both records were themselves migrated into this repository
earlier and are LIVE, status not_started. The first is the serious one. This record reasons that
the V10-plus-harvest mechanism was "left unsettled" by an abandoned record and that its own
coupled-pair trigger is "new residue" on it -- but that record is open here, owns the same
git-commit-scoped.sh V10 containment guard and the same plan-file-scope-harvest.sh contract, and
its own item 2 is "the same drop firing on a file class no plan phase would ever name," which is
arguably the general form of this record's coupled-pair trigger. An edge onto it has therefore been
added, and the two must be planned together rather than separately: do not settle this record's
design question without reading that one, and do not implement either as though the mechanism had
no live owner. Whether this record should be absorbed into it outright is left open deliberately
and is the first thing to decide at planning time; it was NOT settled during migration, because the
migration procedure forbids amending an absorbing record mid-dispatch. The second reference needs
no action beyond the status correction: this record already rules that record out as "NOT this
record's subject," and that ruling stands independently of its status.

---

### 596. Separate generator-written files from hand-edited read-only scope declarations
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 593, Task 594, Task 595, Task 597, Task 599

**Description**: Agent-system change request from the /orchestrate conclusion stage (channel b), approved by the user.

ORIGINATING EVIDENCE (issue-log entry; audit the proposal against it before acting):
- {task 918, iss_1794387273674_2UjfIi}

OBSERVED DEFECT (severity: minor). Two provisions of ONE plan contradicted each other about the
same file. 918's plan risk table declared
`FormalSystem/Metalogic/Decidability/RaySummary/README.md` READ-ONLY (a sibling task holds it in
its `file_scope`), while that same plan's Phase 7 Scope Hypothesis instructed the implementer to
"add any file they touch that is absent here" -- and `check-module-invariants.sh --emit-inventory`
rewrites four tracked files, that README among them.

The implementation resolved it by running the regeneration anyway (leaving the INV gate red from
the task's own new module was the worse outcome) and recorded the tension rather than silently
picking a side.

ROOT SHAPE OF THE DEFECT. The plan-authoring contract has a single category -- "read-only" --
covering two materially different things: a file a HUMAN/agent must not hand-edit because another
task owns it, and a file a GENERATOR rewrites wholesale as a side effect of a gate the plan
itself requires to be green. The second is not an edit the plan can decline to make; declaring it
read-only states an obligation the plan cannot keep.

CHANGE REQUEST. Reconcile the contract so a risk table's read-only declaration and a phase's
generated-file regeneration surface cannot disagree. The suggested shape (not mandated -- assess
it): require generator-written files to be declared as a DISTINCT category from hand-edited
read-only ones, so a plan can say "this file will be rewritten by <generator>, not hand-edited,
and that is expected" without either lying about read-only status or being silently out of scope.
Whatever shape is chosen must also settle how such a file interacts with the Scope-Hypothesis
self-consistency obligation and with a sibling task's `file_scope` claim on the same path.

CURRENT STATE TO READ FIRST. plan-format.md already carries a "Files to modify" authoring shape
with its own enforcement level, a "### Scope-Hypothesis / task-list self-consistency obligation",
and a "## Risks & Mitigations" section in the skeleton. The fix almost certainly belongs in the
interaction between those, not in a new top-level section.

EDIT TARGET (source store, NOT the deployed mirror). Per .claude/rules/source-store-deploy-boundary.md,
`.claude/**` here is a gitignored deploy artifact; source_dir for the `core` extension resolves
from .claude-extensions.json to /home/benjamin/.config/nvim/agent-system/extensions/core. Edit:
- /home/benjamin/.config/nvim/agent-system/extensions/core/context/formats/plan-format.md
  (the "Files to modify" enforcement-level subsections, the Scope-Hypothesis self-consistency
  obligation, and the "## Risks & Mitigations" skeleton entry)

NOTE ON FILE TERRITORY: plan-format.md is shared with the sibling tasks created from this same
approved batch; this task is last in that serialized chain.

OPEN-RECORD RECONCILIATION -- READ THIS BEFORE PLANNING (backlog audit run at creation time;
verdict recorded verbatim in this entry's `audit_verdict` field). Verdict `subset-of-open` against
#912 `coupled_generated_surfaces_in_plan_authoring` [not_started]: this task's entire declared
file scope (`core/context/formats/plan-format.md`) is a mechanical SUBSET of #912's, and the
subject is adjacent rather than merely co-located.

#912's Defect A targets the same mechanism from the other side: it asks for "a general,
repo-agnostic coupled-generated-surface declaration obligation in
core/context/formats/plan-format.md's 'Files to modify' contract", i.e. that a phase whose edits
move a quantity a generated artifact derives MUST declare that artifact's path in the SAME phase's
Files to modify block and schedule its regeneration there. #912 names
`scripts/check-module-invariants.sh` and the generated README inventory blocks explicitly -- the
very generator and the very README this task's evidence is about.

RULING, rendered at creation time rather than deferred: this record is filed as a REFINEMENT of
#912's remedy (i), not as independent work, and carries a hard dependency on #912. #912 establishes
that a generated surface must be DECLARED; this record adds the distinction #912 does not make --
that a generator-written file is a DIFFERENT CATEGORY from a hand-edited read-only one, so a risk
table cannot declare the former read-only without stating an obligation the plan cannot keep. The
918 evidence is the post-#912-filing recurrence that shows declaration alone is insufficient.

THEREFORE, explicitly admissible outcomes for this record, to be decided in its own research phase
rather than assumed: (a) if #912's implementation already distinguishes generator-written from
hand-edited read-only scope when it lands, close this record as covered, naming #912's artifact as
the discharging evidence -- do NOT re-litigate it; (b) otherwise, implement the distinction here on
top of #912's landed obligation. Silently duplicating #912's remedy is the one outcome ruled out.
=== MIGRATION NOTE (filed in this repository, not in the one that generated it) ===

ORIGIN. This record was created by the conclusion stage (channel (b), agent-system changes) of an
/orchestrate invocation over the ProofChecker repository, user-approved at the lead level and
dispatched to the meta builder for task creation only. It was first written into that repository's
task space by mistake and migrated here, because its work targets the shared source store under
~/.config/nvim/agent-system/** and therefore cannot be performed or committed from the repository
it was authored in. The description above this note is preserved verbatim from that authoring,
including every iss_* citation id; only this note was added.

CITATION RESOLVABILITY (how the cross-repo citation requirement was discharged). Every iss_* id
cited above was confirmed present in the originating repository and nowhere else. Read from inside
this repository a bare specs/NNN_.../issues.jsonl path resolves to nothing, so the approach chosen
here is REPO-QUALIFIED ABSOLUTE PATHS. The two issue logs holding every id cited above are:
  /home/benjamin/Projects/BimodalLogic/specs/917_forward_slack_witnessed_discharge_or_refutation/issues.jsonl
  /home/benjamin/Projects/BimodalLogic/specs/918_ladder_cell_index_positive_factorization/issues.jsonl
Each cited id was verified to resolve in one of those two files at migration time. Where the text
above names a bare task number from the originating repository, read it as a pointer into that
repository's space, never this one's.

FILE SCOPE. The scope above declares source-store paths only, matching this repository's house
style. The authoring repository recorded them as absolute ~/.config/nvim/agent-system/** paths;
they are relativized here because agent-system/** is a real path in this repository's tree, which
is what this repository's own admission overlap gate runs over. This is a consequence of the move,
not a correction of an authoring error.

DROPPED DEPENDENCY EDGES, RULED ON EXPLICITLY. The authoring repository gave this record numeric
dependency edges on two records in ITS space. Those numbers are meaningless in this repository's
space, so the edges were dropped rather than carried across or silently reinterpreted. Neither
record has been migrated here yet; both are part of the known mis-sited-agent-system-task delta
that this repository already tracks. Their durable anchors are the slugs
coupled_generated_surfaces_in_plan_authoring and batch_gate_deferral_narrowing_for_project_sources.
Re-point the edge at whichever one is migrated here if it lands before this record is planned;
until then, read whichever of the two touches this record's own file_scope before planning, so
nothing plans against a stale reading of a file they will rewrite.

EDGES RE-POINTED (amended 2026-11-11). The paragraph above recorded that the two records whose
numeric edges were dropped on migration had not yet been migrated into this repository. Both have
since been migrated in a later sweep of the same backlog and are live here, so the edges they
stood for are now expressible and have been restored as real dependency edges on this record:
coupled_generated_surfaces_in_plan_authoring and
batch_gate_deferral_narrowing_for_project_sources. Match on those slugs; the numbers now carried
in this record's dependencies array belong to this repository's own space. Nothing else about the
dropped-edge reasoning changes -- it records correctly why the source repository's numbers could
not be carried across.

---

### 595. Define Goal Polarity semantics for decision-gate plans
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 539, Task 593, Task 594, Task 597, Task 599

**Description**: Agent-system change request from the /orchestrate conclusion stage (channel b), approved by the user.

ORIGINATING EVIDENCE (issue-log entry; audit the proposal against it before acting):
- {task 917, iss_1794372876974_DWXNdc}

OBSERVED DEFECT (severity: minor). plan-format.md requires a `## Lean Challenge Statements` block
whose identifier set equals the plan's Goals, and lean-plan-compliance-check.sh's Final
Verification Stage spot-check then requires every named identifier to be PRESENT in the resolved
Lean source roots. A DECISION-GATE plan -- one whose later phases may legitimately close
`[COMPLETED WITH EXCLUSIONS]` because the gate resolved the other way -- cannot satisfy those
must-exist semantics. The `refutation` polarity is equally wrong for it: the identifiers are not
required to be ABSENT either.

917 worked around this by declaring an explicit non-`refutation` Goal Polarity value, which makes
the spot-check record `compliance_check: "skipped"` with a stated reason. That is the documented
mixed-polarity escape hatch, used here for a purpose it was not written for.

CHANGE REQUEST. The polarity vocabulary has no `conditional` value. Pick one of two resolutions
and implement it fully:
(a) add a `conditional` value with DEFINED check semantics for decision-gate plans (what the
    spot-check asserts, and what it records, when the gate may foreclose a Goal); or
(b) document the non-`refutation`-polarity workaround as the SANCTIONED route for decision-gate
    plans, named as such in plan-format.md, so the next planner does not rediscover it.
Resolution (b) is cheaper and may well be correct -- do not assume (a) is the answer. Whichever
is chosen, the existing `refutation` and mixed-polarity semantics must not change behaviour for
plans already relying on them.

CURRENT STATE TO READ FIRST. plan-format.md's "## Goal Polarity (optional, lean/lean4 plans)"
section already defines: field-absent default (every identifier must be present), `refutation`
(every identifier must be absent), and the mixed-polarity ruling (any explicitly declared
non-`refutation` value records `skipped` with a stated reason). Note the implication: the escape
hatch already works mechanically -- what is missing is naming it for this case.

EDIT TARGET (source store, NOT the deployed mirror). Per .claude/rules/source-store-deploy-boundary.md,
`.claude/**` here is a gitignored deploy artifact; source_dir resolves from .claude-extensions.json
to /home/benjamin/.config/nvim/agent-system/extensions/{core,lean}. Edit:
- /home/benjamin/.config/nvim/agent-system/extensions/core/context/formats/plan-format.md
  (the "## Goal Polarity (optional, lean/lean4 plans)" section)
- /home/benjamin/.config/nvim/agent-system/extensions/lean/scripts/lean-plan-compliance-check.sh
  (only if resolution (a) is chosen)
- /home/benjamin/.config/nvim/agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh

NOTE ON FILE TERRITORY: plan-format.md and lean-plan-compliance-check.sh are shared with the
sibling tasks created from this same approved batch; this task is serialized behind the
symmetric-pair phase-sizing task, which is itself behind the pinned-signature-measurement task.

OPEN-RECORD RECONCILIATION (backlog audit run at creation time; verdict recorded verbatim in this
entry's `audit_verdict` field). Verdict `overlaps-open` against #912
`coupled_generated_surfaces_in_plan_authoring` and #914
`batch_gate_deferral_narrowing_for_project_sources`, both [not_started], 1 shared path each:
`core/context/formats/plan-format.md`. RULING: not duplicates -- file territory only; neither
record concerns Goal Polarity. Dependency edges on both are recorded rather than exclusions.
Separately, the audit's highest-scoring closed match is #785
`lean_plan_gate_collision_authoring_guidance` (semantic 0.68), which authored the gate-collision
conditions this plan-format area sits in, and #827 `plan_self_consistency_and_artifact_existence`
(0.64). Read both before planning and decide explicitly whether the decision-gate polarity case is
already addressed there; the 917 evidence is a post-closure recurrence, which is why it is filed.
=== MIGRATION NOTE (filed in this repository, not in the one that generated it) ===

ORIGIN. This record was created by the conclusion stage (channel (b), agent-system changes) of an
/orchestrate invocation over the ProofChecker repository, user-approved at the lead level and
dispatched to the meta builder for task creation only. It was first written into that repository's
task space by mistake and migrated here, because its work targets the shared source store under
~/.config/nvim/agent-system/** and therefore cannot be performed or committed from the repository
it was authored in. The description above this note is preserved verbatim from that authoring,
including every iss_* citation id; only this note was added.

CITATION RESOLVABILITY (how the cross-repo citation requirement was discharged). Every iss_* id
cited above was confirmed present in the originating repository and nowhere else. Read from inside
this repository a bare specs/NNN_.../issues.jsonl path resolves to nothing, so the approach chosen
here is REPO-QUALIFIED ABSOLUTE PATHS. The two issue logs holding every id cited above are:
  /home/benjamin/Projects/BimodalLogic/specs/917_forward_slack_witnessed_discharge_or_refutation/issues.jsonl
  /home/benjamin/Projects/BimodalLogic/specs/918_ladder_cell_index_positive_factorization/issues.jsonl
Each cited id was verified to resolve in one of those two files at migration time. Where the text
above names a bare task number from the originating repository, read it as a pointer into that
repository's space, never this one's.

FILE SCOPE. The scope above declares source-store paths only, matching this repository's house
style. The authoring repository recorded them as absolute ~/.config/nvim/agent-system/** paths;
they are relativized here because agent-system/** is a real path in this repository's tree, which
is what this repository's own admission overlap gate runs over. This is a consequence of the move,
not a correction of an authoring error.

DROPPED DEPENDENCY EDGES, RULED ON EXPLICITLY. The authoring repository gave this record numeric
dependency edges on two records in ITS space. Those numbers are meaningless in this repository's
space, so the edges were dropped rather than carried across or silently reinterpreted. Neither
record has been migrated here yet; both are part of the known mis-sited-agent-system-task delta
that this repository already tracks. Their durable anchors are the slugs
coupled_generated_surfaces_in_plan_authoring and batch_gate_deferral_narrowing_for_project_sources.
Re-point the edge at whichever one is migrated here if it lands before this record is planned;
until then, read whichever of the two touches this record's own file_scope before planning, so
nothing plans against a stale reading of a file they will rewrite.

EDGES RE-POINTED (amended 2026-11-11). The paragraph above recorded that the two records whose
numeric edges were dropped on migration had not yet been migrated into this repository. Both have
since been migrated in a later sweep of the same backlog and are live here, so the edges they
stood for are now expressible and have been restored as real dependency edges on this record:
coupled_generated_surfaces_in_plan_authoring and
batch_gate_deferral_narrowing_for_project_sources. Match on those slugs; the numbers now carried
in this record's dependencies array belong to this repository's own space. Nothing else about the
dropped-edge reasoning changes -- it records correctly why the source repository's numbers could
not be carried across.

---

### 594. Size symmetric-pair phases and iteration obligations separately
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 593, Task 597, Task 599

**Description**: Agent-system change request from the /orchestrate conclusion stage (channel b), approved by the user.

ORIGINATING EVIDENCE (issue-log entry; audit the proposal against it before acting):
- {task 918, iss_1794387530357_nlDygI}

OBSERVED DEFECT (severity: costly). Phase sizing. 918's Phase 3 budgeted 2.5 hours and an
estimated +220 lines for "both directions" of the composite splice. The raising primitive's
ADMISSIBILITY HALF ALONE came to +276 lines -- the single estimate for a symmetric pair was
already exceeded by one of its two halves.

Two compounding omissions, both invisible in the plan's task list:
- The raise must be ITERATED to reach an exact multiple of `P + 1`. The only landed iterate
  carries the pending-forever hypothesis that the task's own regime DENIES -- in two separate
  places. None of this appeared as a task-list item.
- The composite's formulation had to be REDESIGNED mid-phase to be iterable at all.

Outcome: three of seven phases landed rather than seven.

CHANGE REQUEST. Add a plan-authoring rule with two clauses:
(1) A phase claiming "both directions" -- or any symmetric pair, biconditional, or round-trip of
    a primitive -- must size and schedule EACH DIRECTION SEPARATELY. One budget covering a
    symmetric pair is not a budget.
(2) An ITERATION or CLOSURE obligation on a landed primitive (iterate to reach a multiple, take a
    transitive/reflexive closure, discharge a hypothesis the regime denies) must appear as its
    OWN NAMED task-list item, not be absorbed into the primitive's phase.
Make both clauses checkable: state the enforcement level (blocking vs advisory) in the same style
as plan-format.md's existing enforcement-level subsections, and say what a reviewer or script
looks for.

CURRENT STATE TO READ FIRST. plan-format.md already carries "## Implementation Phases (format)",
a "### Counts-are-hypotheses obligation", a "### Cross-phase ceiling consistency obligation", and
per-obligation "### Enforcement level" subsections -- the new rule should match that established
shape rather than invent a new one. hard-mode-routing.md separately states phase sizing (H8) as
"each phase bounded to one agent run (~100-500 lines output)"; the +276-line half inside a
+220-line budget is a direct H8 datapoint, so check whether H8's wording also needs the
symmetric-pair clause. planner-agent.md is the agent that must actually apply the rule.

EDIT TARGET (source store, NOT the deployed mirror). Per .claude/rules/source-store-deploy-boundary.md,
`.claude/**` here is a gitignored deploy artifact; source_dir for the `core` extension resolves
from .claude-extensions.json to /home/benjamin/.config/nvim/agent-system/extensions/core. Edit:
- /home/benjamin/.config/nvim/agent-system/extensions/core/context/formats/plan-format.md
  ("## Implementation Phases (format)" and its obligation/enforcement-level subsections)
- /home/benjamin/.config/nvim/agent-system/extensions/core/context/guides/hard-mode-routing.md
  (the H8 phase-sizing entry)
- /home/benjamin/.config/nvim/agent-system/extensions/core/agents/planner-agent.md

NOTE ON FILE TERRITORY: plan-format.md is shared with the sibling tasks created from this same
approved batch; this task is serialized behind the pinned-signature-measurement task.

OPEN-RECORD RECONCILIATION (backlog audit run at creation time; verdict recorded verbatim in this
entry's `audit_verdict` field). The audit emitted `duplicate-of-open` against #912
`coupled_generated_surfaces_in_plan_authoring` [not_started] (2 shared paths:
`core/context/formats/plan-format.md`, `core/agents/planner-agent.md`; semantic score 0.40).
RULING: NOT a duplicate -- the shared verdict is driven by file territory, not subject. #912's two
defects are (A) coupled generated surfaces going undeclared in a phase's Files to modify, and (B)
`linter.style.longFile` acceptance-window semantics. Neither is phase SIZING of a symmetric pair,
and neither covers an unscheduled iteration/closure obligation. What IS shared is the authoring
surface: #912 adds a declaration obligation to plan-format.md's "Files to modify" contract and adds
a lean-context pointer to planner-agent.md. A dependency edge on #912 is recorded rather than an
exclusion, so this task amends plan-format.md and planner-agent.md after #912's edits land, not
against a stale reading of them. #914 also carries plan-format.md in its scope; an edge on it is
recorded for the same reason.
=== MIGRATION NOTE (filed in this repository, not in the one that generated it) ===

ORIGIN. This record was created by the conclusion stage (channel (b), agent-system changes) of an
/orchestrate invocation over the ProofChecker repository, user-approved at the lead level and
dispatched to the meta builder for task creation only. It was first written into that repository's
task space by mistake and migrated here, because its work targets the shared source store under
~/.config/nvim/agent-system/** and therefore cannot be performed or committed from the repository
it was authored in. The description above this note is preserved verbatim from that authoring,
including every iss_* citation id; only this note was added.

CITATION RESOLVABILITY (how the cross-repo citation requirement was discharged). Every iss_* id
cited above was confirmed present in the originating repository and nowhere else. Read from inside
this repository a bare specs/NNN_.../issues.jsonl path resolves to nothing, so the approach chosen
here is REPO-QUALIFIED ABSOLUTE PATHS. The two issue logs holding every id cited above are:
  /home/benjamin/Projects/BimodalLogic/specs/917_forward_slack_witnessed_discharge_or_refutation/issues.jsonl
  /home/benjamin/Projects/BimodalLogic/specs/918_ladder_cell_index_positive_factorization/issues.jsonl
Each cited id was verified to resolve in one of those two files at migration time. Where the text
above names a bare task number from the originating repository, read it as a pointer into that
repository's space, never this one's.

FILE SCOPE. The scope above declares source-store paths only, matching this repository's house
style. The authoring repository recorded them as absolute ~/.config/nvim/agent-system/** paths;
they are relativized here because agent-system/** is a real path in this repository's tree, which
is what this repository's own admission overlap gate runs over. This is a consequence of the move,
not a correction of an authoring error.

DROPPED DEPENDENCY EDGES, RULED ON EXPLICITLY. The authoring repository gave this record numeric
dependency edges on two records in ITS space. Those numbers are meaningless in this repository's
space, so the edges were dropped rather than carried across or silently reinterpreted. Neither
record has been migrated here yet; both are part of the known mis-sited-agent-system-task delta
that this repository already tracks. Their durable anchors are the slugs
coupled_generated_surfaces_in_plan_authoring and batch_gate_deferral_narrowing_for_project_sources.
Re-point the edge at whichever one is migrated here if it lands before this record is planned;
until then, read whichever of the two touches this record's own file_scope before planning, so
nothing plans against a stale reading of a file they will rewrite.

EDGES RE-POINTED (amended 2026-11-11). The paragraph above recorded that the two records whose
numeric edges were dropped on migration had not yet been migrated into this repository. Both have
since been migrated in a later sweep of the same backlog and are live here, so the edges they
stood for are now expressible and have been restored as real dependency edges on this record:
coupled_generated_surfaces_in_plan_authoring and
batch_gate_deferral_narrowing_for_project_sources. Match on those slugs; the numbers now carried
in this record's dependencies array belong to this repository's own space. Nothing else about the
dropped-edge reasoning changes -- it records correctly why the source repository's numbers could
not be carried across.

---

### 593. Require pinned Lean Challenge signatures to be measured at plan time
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 451, Task 588, Task 597, Task 599

**Description**: Agent-system change request from the /orchestrate conclusion stage (channel b), approved by the user.

ORIGINATING EVIDENCE (issue-log entries; audit the proposal against these before acting):
- {task 917, iss_1794374793101_psy7sY}
- {task 917, iss_1794375246019_OW3KwL}

OBSERVED DEFECT (severity: blocking). Pinned Lean Challenge signatures were authored without
being measured. 917's Phase 4 pinned statement for `exists_deleted_ladderPath_of_next_region_nxt`
was unprovable AS PINNED -- incomplete by exactly one hypothesis (`nxtAt g z <= cntAt g z`).

The plan's own Decision 3 had assumed every pin between `z` and the deleted block is undisplaced.
Their POSITIONS are; but `delCnt` lowers the VALUE of the pin starting the region that contains
the block, by exactly `l`. The deficit was measured by compiling the proof with and without the
hypothesis (both variants preserved under that task's evidence/), the phase was marked BLOCKED
per lean plan-compliance.md's Statement Fidelity rule rather than laundering the extra hypothesis
under the pinned name, and a mid-task plan revision was required.

THE PRACTICE THAT AVOIDED IT ALREADY EXISTS, VOLUNTARILY. 918's planner then measured all four of
its pinned arithmetic statements through `lake env lean` BEFORE closing the plan, and deliberately
left its gate-dependent signatures unpinned -- recording in its own Decisions that an unmeasured
pin is exactly what forced 917's revision.

CHANGE REQUEST. Promote that voluntary practice into the plan-authoring contract: a pinned
Challenge signature must EITHER be compiled sorry-free at plan time (evidence recorded) OR be
explicitly marked unpinned / gate-dependent. Define what "measured" means operationally (what
command, what evidence, where recorded) and what the compliance checker does with an unmeasured
pin, so the obligation is checkable rather than aspirational.

CONSTRAINT TO PRESERVE. Statement Fidelity must stay intact: the point is not to permit
weakening a pinned statement once reality disagrees, it is to make the disagreement surface at
plan time instead of mid-implementation.

EDIT TARGET (source store, NOT the deployed mirror). Per .claude/rules/source-store-deploy-boundary.md,
`.claude/**` here is a gitignored deploy artifact; source_dir resolves from .claude-extensions.json
to /home/benjamin/.config/nvim/agent-system/extensions/{core,lean}. Edit:
- /home/benjamin/.config/nvim/agent-system/extensions/core/context/formats/plan-format.md
  (the "## Lean Challenge Statements (format, lean/lean4 plans only)" section)
- /home/benjamin/.config/nvim/agent-system/extensions/lean/rules/plan-compliance.md
  (the "## Statement Fidelity" section)
- /home/benjamin/.config/nvim/agent-system/extensions/lean/scripts/lean-plan-compliance-check.sh
- /home/benjamin/.config/nvim/agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh

NOTE ON FILE TERRITORY: plan-format.md and lean-plan-compliance-check.sh are shared with the
sibling tasks created from this same approved batch (goal-polarity semantics for decision-gate
plans; generator-written vs read-only scope; symmetric-pair phase sizing). This task is first in
that serialized chain; the others depend on it.

OPEN-RECORD RECONCILIATION (backlog audit run at creation time; verdict recorded verbatim in this
entry's `audit_verdict` field). Verdict `overlaps-open` against #912
`coupled_generated_surfaces_in_plan_authoring` and #914
`batch_gate_deferral_narrowing_for_project_sources`, both [not_started], 1 shared path each:
`core/context/formats/plan-format.md`. RULING: not duplicates -- neither record concerns Lean
Challenge pin measurement; the shared verdict is file territory only. Dependency edges on both are
recorded rather than exclusions, so this task amends plan-format.md after their edits land.
Separately, two CLOSED records sit near this subject and must be decided explicitly rather than
silently resurrected or silently skipped: #813 `lean_plan_challenge_block_authoring_contract` and
#824 `fixture_dependent_challenge_statement_pinning` (both surfaced `covered-by-closed`). Read
both before planning: if either already fixes the measurement obligation, say so and close this
record against it; the 917 evidence is a post-closure recurrence, which is why it is filed.
=== MIGRATION NOTE (filed in this repository, not in the one that generated it) ===

ORIGIN. This record was created by the conclusion stage (channel (b), agent-system changes) of an
/orchestrate invocation over the ProofChecker repository, user-approved at the lead level and
dispatched to the meta builder for task creation only. It was first written into that repository's
task space by mistake and migrated here, because its work targets the shared source store under
~/.config/nvim/agent-system/** and therefore cannot be performed or committed from the repository
it was authored in. The description above this note is preserved verbatim from that authoring,
including every iss_* citation id; only this note was added.

CITATION RESOLVABILITY (how the cross-repo citation requirement was discharged). Every iss_* id
cited above was confirmed present in the originating repository and nowhere else. Read from inside
this repository a bare specs/NNN_.../issues.jsonl path resolves to nothing, so the approach chosen
here is REPO-QUALIFIED ABSOLUTE PATHS. The two issue logs holding every id cited above are:
  /home/benjamin/Projects/BimodalLogic/specs/917_forward_slack_witnessed_discharge_or_refutation/issues.jsonl
  /home/benjamin/Projects/BimodalLogic/specs/918_ladder_cell_index_positive_factorization/issues.jsonl
Each cited id was verified to resolve in one of those two files at migration time. Where the text
above names a bare task number from the originating repository, read it as a pointer into that
repository's space, never this one's.

FILE SCOPE. The scope above declares source-store paths only, matching this repository's house
style. The authoring repository recorded them as absolute ~/.config/nvim/agent-system/** paths;
they are relativized here because agent-system/** is a real path in this repository's tree, which
is what this repository's own admission overlap gate runs over. This is a consequence of the move,
not a correction of an authoring error.

DROPPED DEPENDENCY EDGES, RULED ON EXPLICITLY. The authoring repository gave this record numeric
dependency edges on two records in ITS space. Those numbers are meaningless in this repository's
space, so the edges were dropped rather than carried across or silently reinterpreted. Neither
record has been migrated here yet; both are part of the known mis-sited-agent-system-task delta
that this repository already tracks. Their durable anchors are the slugs
coupled_generated_surfaces_in_plan_authoring and batch_gate_deferral_narrowing_for_project_sources.
Re-point the edge at whichever one is migrated here if it lands before this record is planned;
until then, read whichever of the two touches this record's own file_scope before planning, so
nothing plans against a stale reading of a file they will rewrite.

EDGES RE-POINTED (amended 2026-11-11). The paragraph above recorded that the two records whose
numeric edges were dropped on migration had not yet been migrated into this repository. Both have
since been migrated in a later sweep of the same backlog and are live here, so the edges they
stood for are now expressible and have been restored as real dependency edges on this record:
coupled_generated_surfaces_in_plan_authoring and
batch_gate_deferral_narrowing_for_project_sources. Match on those slugs; the numbers now carried
in this record's dependencies array belong to this repository's own space. Nothing else about the
dropped-edge reasoning changes -- it records correctly why the source repository's numbers could
not be carried across.

---

### 588. Bar a pre-redeploy plan step from naming a deploy-tree-resolved subject unless it declares how it gets a true read
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 509
- **Research**: [588_plan_deploy_tree_first_subject_rule/reports/01_deploy-tree-first-subject-rule.md]
- **Plan**: [588_plan_deploy_tree_first_subject_rule/plans/01_deploy-tree-first-subject-rule.md]
- **Summary**: [588_plan_deploy_tree_first_subject_rule/summaries/01_deploy-tree-first-subject-rule-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Resolve source_dir PER-EXTENSION from <project-root>/.claude-extensions.json at .extensions.<name>.source_dir (a top-level jq -r '.source_dir' returns null and must not be read as the key being absent), edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: conclusion stage (channel b, agent-system change request) of an /orchestrate invocation, session sess_1794367153_fe56ab. Both citing entries were hinted fix_now; the lead overrode that to this channel because the remedy is planning-contract guidance, not a single file edit. User-approved at the lead level and dispatched to the meta builder for task creation only.

SEVERITY: minor per the entries, but authored-in rather than accidental -- both were caught and worked around during implementation, so no damage was done. The defect is that plan authoring has no guidance against writing them.

CITATIONS -- specs/587_error_logging_contract_and_central_log/issues.jsonl (task 587):
  iss_1794369082643_5NQvbe -- a phase's Verification listed `verify-deploy.sh --skip-slow --only-gate 3,4` as a pass/fail check, while the same plan's standing note deferred redeploy to its final phase. Gate 3's deployed-script-content-drift rule and the index-entries.json line-count check both compare against the DEPLOYED tree, so the criterion read stale content by construction. Worked around by measuring the gate's pre-edit baseline.
  iss_1794369662047_4YqXde -- a phase's task named `bash .claude/scripts/init-specs.sh` as the entry point for regenerating a managed .gitignore block. That is the DEPLOYED copy, which sources the stale pre-edit library; running it as written would have silently regenerated the block WITHOUT the new pattern, losing the edit entirely. Worked around by sourcing the source store's own edited library instead.

=== THE SUBJECT: A PLAN STEP WHOSE SUBJECT RESOLVES FROM THE DEPLOYED TREE ===

Both entries are one hazard in two guises. A plan step -- a verification criterion OR a task/tooling instruction -- names a subject whose content is resolved from the deployed .claude/** tree, while the same plan defers redeploy to a later phase. Run as written, the step reads or executes stale pre-edit content. The failure is silent in the second guise: a mutating tool resolved from the deployed tree regenerates its output from stale logic and overwrites the very edit the phase just made, with a clean exit status and nothing in the output to say so.

THE ASK: add plan-authoring guidance, and where cheap a mechanical check, stating that a plan step whose subject resolves from the deployed tree MUST either (i) run at or after the plan's redeploy phase, or (ii) declare explicitly how it gets a true read before redeploy. The three mechanisms observed to work, to be named as the permitted set rather than left to invention: a pre-edit baseline measurement with a baseline-relative verdict; sourcing or invoking the source store's own edited copy directly; or a temporary overwrite-then-restore of the deployed copy. A step that declares none of the three, and runs before redeploy, is the thing the guidance forbids.

=== THE TWO ANCHORS TO REUSE RATHER THAN REINVENT (verify both by direct read first) ===

1. `scripts/lib/common.sh`'s `common_test_resolve_subject` already settles this exact distinction with a three-value mode vocabulary -- `deployed` and `source-store` as correctness requirements never overridden by the environment, `deploy-tree-first` as a preference that CORE_TEST_SUBJECT_MODE may override. Its header also records WHY a global flip to source-store-first was rejected: the Inter-Cycle Redeploy Checkpoint's pre/post divergence signal depends on a pre-redeploy run resolving the stale copy. Borrow that vocabulary for the plan rule so an author and a test suite describe the same thing with the same words; do NOT invent a parallel set of terms, and do NOT propose changing the default resolution order.
2. `context/formats/plan-format.md`'s existing `### Naming a tool's entry point in verification criteria` section is the sibling site. It already requires a criterion to name the repository's sanctioned entry point for a tool rather than a bare binary, and is explicitly advisory-prose-only with no validate-artifact.sh check. The new rule extends the same section's concern from WHICH entry point to WHICH TREE that entry point resolves from, and covers a phase's task instructions, not only its verification criteria -- the second citation was a task step, not a criterion.

=== WHAT IS ALREADY OWNED ELSEWHERE -- DO NOT RE-DECIDE IT ===

redeploy_phase_declaration_and_gate_criterion (DEPENDENCY, filed) owns the first citation's guise completely and independently: its half (ii) is the sibling rule barring a pre-redeploy phase from asserting a deployed-vs-source DRIFT GATE, with the same verify-deploy gate 3 evidence, the same remedy site (plan-format.md plus the planner's own contract), and a WHEN/WHAT/WHERE specification already written out. Read that record, and whatever it actually lands, before planning here; its rule governs the drift-gate case and must not be restated or re-decided under this record.

WHAT REMAINS GENUINELY UNCOVERED, and is this record's whole subject: that record's WHEN clause binds a verification criterion invoking a gate that COMPARES the deployed tree against the source store. The second citation is neither a gate nor a comparison -- it is a MUTATING tool whose code is resolved from the deployed tree, so the stale read is executed rather than reported, and the loss is silent. Generalizing the rule from "a drift gate" to "any step whose subject resolves from the deployed tree", and extending it from verification criteria to task instructions, is what this record owes. State plainly in the deliverable whether the result is one generalized rule superseding the narrower drift-gate clause or two sibling clauses, and why.

Also related, no edge filed: baseline_relative_gate_criteria (as named by the record above) owns the baseline-relative-verdict requirement for a gate with standing pre-existing findings. The pre-edit baseline measurement is one of the three permitted true-read mechanisms here, so cite that rule rather than re-specifying how a baseline-relative verdict is formed.

=== CONSTRAINTS ===

- Do NOT weaken any gate. Gate 3 reported real drift correctly, and init-specs.sh behaved exactly as written; the defect is a plan step that demanded a true read from a stale subject.
- Do NOT make plan-format.md longer than it has to be. It is already a long standard whose requirements compete for an author's attention. Site the rule as a sibling of the existing entry-point and criterion rules and reuse their framing instead of restating it; a pointer is preferable to a second copy.
- Any mechanical enforcement is a RULING to make, not an assumption. Decide whether validate-artifact.sh can flag a pre-redeploy step naming a .claude/** subject without false-flagging the legitimate post-redeploy case and without false-flagging a step that correctly declares one of the three true-read mechanisms. An advisory-prose-only outcome is acceptable and must be recorded as the ruling if a check would misfire.
- The guidance must be placed where plan authors AND the planner agent actually encounter it: whatever lands in plan-format.md must be reachable from agents/planner-agent.md's own contract, not only from the format document.

=== VERIFY ===

The documentary check (the rule present at the sited section, reachable from the planner's contract), plus whatever validate-artifact.sh ruling lands. If a check is built, pin BOTH the flagged case (a pre-redeploy step naming a .claude/** subject with no declared true-read mechanism) and the unflagged cases (the same step at or after the redeploy phase, and a pre-redeploy step that declares one of the three mechanisms) in scripts/tests/test-validate-artifact.sh, extending that suite rather than replacing it.

---

### 586. Stand up the suite and gate wall-clock cost consumer: delete, optimize, or demote every suite the probe indicts
- **Status**: [PARTIAL]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 476
- **Research**: [586_suite_gate_cost_standing_consumer/reports/02_suite-cost-verdict-table.md]
- **Plan**: [586_suite_gate_cost_standing_consumer/plans/02_suite-cost-consumer-actions.md]
- **Summary**: [586_suite_gate_cost_standing_consumer/summaries/02_suite-cost-consumer-actions-summary.md]

**Description**: STANDING CONSUMER for the suite/gate wall-clock cost probes (measure-gate-costs.sh -> gate-cost-model.csv, tests/suite-cost-hints.txt), neither of which has a consumer acting on its output. Filed as ONE standing task per ROADMAP Settled decision 16 (a systemic cost is filed against a probe's output, not as a stream of point defects), which also records that the predecessor probe has had no standing consumer since its own work landed.

MEASURED 2026-11-10, CARRIED-UNVERIFIED, re-derive first: 149 suites, 23.5 min total serial wall time; the top 10 are 78% of that and test-gate-cache-equivalence.sh alone is 38% (543s). gate-cost-model.csv puts gate8 at 662,462ms. 35 of 149 suites re-invoke the full run-all.sh or verify-deploy.sh inside throwaway fixture copies; 1,780 leaked /tmp fixtures totalling 1.1GB were observed, because run-all.sh dispatches suites under 'timeout -k 5 600' and SIGKILL skips the EXIT trap.

NOT A DUPLICATE of the archived systematic script-and-test-corpus-efficiency record, and the backlog audit's 50% semantic match on it is the recall-biased over-inclusion that matcher's own header warns about. That record optimised for CORPUS SIZE (duplication, boilerplate, NET-TEST/NET-MD deletion deltas), not wall clock. Its one runtime-touching phase built a shared deployed-tree fixture and found the eligible consumer set to be exactly ONE suite, explicitly excluding gate-cache-equivalence and the other flag-matrix meta-suites BY CONSTRUCTION on the ground that 'the variance across invocations is what it verifies'. That exclusion is precisely why the expensive suites survived, and this record's objective function (wall clock, with deletion authority) is different.

OWNER RULING: this audit MAY DELETE suites outright, not merely optimize or demote them. Settled discrimination rule for the recursive meta-suite class: DELETE when a verify-deploy gate already asserts the same property against the real tree; KEEP when the fixture reaches a state the real tree cannot be put into (crash nets, stale-lock reclaim, nested invocation, fail-open degradation).

Seed report: specs/586_suite_gate_cost_standing_consumer/reports/01_suite-gate-cost-audit.md

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh.
=== AMENDMENT 2026-11-26: FOUR FINDINGS RE-DERIVED LIVE, ONE OF THEM A CHANGE IN KIND ===

Re-derived this date from agent-system/extensions/core/scripts/tests/suite-cost-hints.txt and
scripts/tests/run-all.sh, independently of the carried 2026-11-10 figures above. Two of the
carried figures CORROBORATE within rounding and may now be treated as re-derived rather than
carried-unverified: the hinted corpus totals 1,406,493ms across 156 hinted suites (23.4 min
serial), and test-gate-cache-equivalence.sh accounts for 543,000ms of it (39%). The suite count
has grown from the carried 149 to 184 test-*.sh files in core, and 220 across all extensions.

(1) A CHANGE IN KIND, not degree -- the tail suite no longer merely dominates, it now returns
NOTHING. run-all.sh dispatches every suite under a uniform RUN_ALL_SUITE_TIMEOUT_S bound of 600s
(scripts/tests/run-all.sh, `timeout -k 5 "$RUN_ALL_SUITE_TIMEOUT_S"`). At the carried 543s,
test-gate-cache-equivalence.sh fit inside that bound with ~57s of headroom. It no longer does: it
was observed exceeding the bound and being killed twice independently on this date, by two
separate dispatches, and the harness itself tags the result "1 expected, 0 NEW" via its
known-failures.txt row. The sweep therefore now spends its single largest cost block -- a full ten
minutes -- to obtain zero verification signal. This reframes the discrimination rule above for
this one suite: the DELETE-vs-KEEP question is no longer only about whether a verify-deploy gate
asserts the same property, because a suite that cannot finish inside the harness's own bound is
asserting nothing either way. Rule explicitly on whether the remedy is to fix it, split it,
raise or tighten its bound, or move it to a cost class the sweep does not run -- and if it is
reclassified out of the sweep, name its new home rather than leaving it homeless.

(2) PARALLELISM IS CAPPED FAR BELOW THE HOST. run-all.sh sets JOBS_CAP=4 as a fixed constant, so
`--jobs auto` resolves to 4 on a host reporting nproc=24. The script's own header carries a
rejected-alternatives note arguing that raising the cap "would buy nothing", explicitly derived
against suite-cost-hints.txt's figures at the time it was written. That derivation predates the
current profile, in which a single killed 600s suite sets the wall-clock floor regardless of job
count -- which both weakens the case for raising the cap (Amdahl: the tail dominates) AND changes
what the remaining ~863s of work costs at 4 jobs versus more. Re-derive the cap against measured
evidence; do not assume either direction, and if the existing note's conclusion survives
re-derivation, say so rather than silently leaving it unexamined.

(3) A SERIAL PREFIX RUNS BEFORE THE POOL. Seven suites named in run-all.sh's
LOAD_SENSITIVE_BASENAMES array (test-lake-build-guard.sh, test-state-write-concurrency.sh,
test-state-write-regen-timing.sh, test-four-tier-conflict.sh, test-run-all-parallel.sh,
test-lint-shellcheck-parallel.sh, test-gate-lock.sh) are run alone and serially BEFORE the
parallel pool starts, regardless of --jobs, because they make timing or lock-contention
assertions. That is a sound reason to serialize them, so this is a measurement request rather
than a defect report: the prefix's own wall-clock contribution is not currently stated anywhere,
so it cannot be weighed against the pool's.

(4) 28 SUITES ARE SCHEDULED BLIND. suite-cost-hints.txt carries 156 entries against 184 core
suites on disk. Scheduling order is derived from that file, so 28 suites are ordered with no cost
data at all. Regenerate hints covering every suite; the file's own header already states it is a
re-runnable probe output rather than a hand-curated snapshot, and that truncating it must never
change WHICH suites run, only their order.

(5) --full-sweep MULTIPLIES PER ROOT. scripts/verify-touched.sh's --full-sweep branch loops over
every declared root, resolving each root's own run-all.sh and invoking the complete unnarrowed
battery once per root. In a repository declaring several roots the whole cost above is paid per
root. Note this interacts with the narrowing-data work filed separately against
suite-selection-map.data / suite-selection-noclass.data: that work makes a TOUCHED-PATH pass
narrower, whereas --full-sweep deliberately skips resolution entirely, so it is untouched by
better mapping data and needs its own answer here.

DELIVERABLES THIS AMENDMENT ADDS. A real timing profile captured from run-all.sh's own --timings
output rather than from the hinted file; an explicit ruling on test-gate-cache-equivalence.sh per
(1); a re-derivation of JOBS_CAP per (2); the serial prefix's measured cost per (3); and
regenerated hints covering all 184 suites per (4).

INVARIANT, unchanged and non-negotiable. The owner ruling above grants deletion authority; it
does not grant coverage reduction as a way to buy wall clock. No suite may leave the battery
merely because it is slow, and any suite reclassified out of the sweep must have its new home
named explicitly. Converting a slow check into a silent one is the failure mode to avoid.

---

### 583. Add a settings-defaults surface to the agent system loader picker
- **Status**: [NOT STARTED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 369, Task 563
- **Research**: [583_loader_settings_defaults_surface/reports/01_loader-settings-defaults-seed.md]

**Description**: GOAL. Extend the `<leader>al` agent system loader picker so it is the single control surface for
agent-system-governed session defaults -- not only which extensions are loaded, but the default
model, the output style, and any other settings key where a single correct value exists. The
source store in this repository stays the authoritative definition; the picker becomes the way to
read and change it, and a load/resync is what applies it.

INTENT, in the operator's words: keep all agent system maintenance consolidated in this
repository rather than split between here and a separately-maintained global settings file.

EDIT TARGETS SPAN TWO TREES, and the boundary rule differs between them:
- `lua/neotex/plugins/ai/**` is ordinary tracked Neovim configuration in this repository. Edit it
  directly; `rules/source-store-deploy-boundary.md` does NOT apply to it.
- `agent-system/extensions/core/**` IS the source store. Never hand-author under a deployed
  `.claude/**` tree, which is a gitignored disposable artifact regenerated from it. Resolve with
  `jq -r '.extensions.core.source_dir' .claude-extensions.json`. REDEPLOY afterwards.

=== WHAT ALREADY EXISTS (verified; do not rebuild it) ===

The enforcement half of this feature has already landed and is working. A per-key carve-out from
the install-once guard re-asserts declared keys from the source-store template into an existing
deployed settings file on every load:
- `AUTHORITATIVE_ROOT_FILE_KEYS` in `lua/neotex/plugins/ai/shared/extensions/loader.lua`,
  currently `{["settings.local.json"] = {"outputStyle"}}`.
- `reconcile_authoritative_keys()` in the same file, wired into the install-once skip branch of
  `copy_category` and declared on the `root_files` descriptor as `authoritative_keys`.
- `outputStyle` is `"Concise"` in `agent-system/extensions/core/root-files/settings.local.json`
  and in all 11 deployed repos that carry the file.

So the mechanism to APPLY a governed default exists. What does not exist is a UI to see or change
one, and a considered answer to which keys belong under governance.

=== WHAT THIS RECORD OWES ===

1. A picker surface for governed defaults. Model it on the existing special-entry pattern in
   `display/entries.lua` (`[Reload All]`, `[Regenerate]`, `[Global Update]`: `entry_type =
   "special"`, an `is_*` flag, a `display` line, and a `detail` block whose first line states
   destructiveness), with its action wired in `picker/init.lua` beside those entries' handlers.
   Research owns the shape: one `[Defaults]` entry opening a submenu, one entry per governed key,
   or a heading-grouped section listing each key with its current value.

2. A decision on where the governed-key list lives. It is currently a hardcoded Lua table. For
   the picker to present keys with labels, allowed values and help text, that table likely needs
   to become data -- a manifest block in `agent-system/extensions/core/manifest.json`, or a
   dedicated source-store file -- so adding a governed key does not require editing Lua. Weigh
   that against the existing precedent that `INSTALL_ONCE_ROOT_FILES` is also a hardcoded table.

3. Per-key allowed values and validation. `outputStyle` and `model` are closed sets in practice;
   an invalid value fails silently at session start, which is the failure mode to prevent. Decide
   whether the picker offers a fixed choice list per key and where that list is declared.

4. A ruling on which keys to govern. This is the load-bearing judgement, because every key added
   removes protection the install-once guard exists to provide. Evidence is in this record's seed
   report; the short version:
   - `model` -- RECOMMENDED. Measured drift: `protocol` pins a stale
     `claude-opus-4-5-20251101`, two repos have no key, the rest say `opus`.
   - `enableAllProjectMcpServers` -- RECOMMENDED. Binary policy, absent in one repo.
   - `enabledMcpjsonServers` -- optional; already uniform, so no drift to repair.
   - `permissions` -- MUST NOT be governed. Per-repo accumulated approvals range from 1 to 68
     entries against a 46-entry template; governing it would delete real grants. This is the
     single most important non-goal in this record.

5. Propagation scope, and its honest limits. `[Reload All]` and `[Regenerate]` are current-repo
   only; `[Global Update]` iterates the repo registry. A defaults change therefore reaches other
   repos only on their next load, or through `[Global Update]`. Note the open
   registry-enumeration record this one declares an edge on: that registry is measured unusable
   as a deploy-enumeration source, so do not promise reliable cross-repo propagation until it is
   repaired. State the limitation in the picker's `detail` text rather than implying global reach.

6. Interaction with `manager.wipe`. `[Regenerate]` snapshots and restores `settings.local.json`
   across the wipe. Confirm a governed key is reconciled rather than restored to its pre-wipe
   value, or the destructive path will silently undo a defaults change.

=== EXPLICIT NON-GOALS ===

- Governing anything in the user-global `~/.claude/settings.json`. That file is declaratively
  owned by Home Manager (`~/.dotfiles/config/claude/settings.json`), which force-restores `env`,
  `hooks`, `model`, `permissions` and `statusLine` on every switch. Writing those keys from this
  picker would be reverted on the next rebuild, and the keys that genuinely must stay global --
  process-level `env`, the systemd sleep-inhibitor and Sapience hooks, `statusLine`, `editorMode`
  -- are out of scope by design, not by omission. See the seed report's layer analysis.
- Removing the non-enforced global keys' live-editability. `editorMode`, the voice and
  notification toggles and similar are deliberately left editable via `/config` so interactive
  changes survive rebuilds; do not move them under source-store governance.
- Changing `permissions` handling anywhere.
- Any change to the `--dangerously-skip-permissions` flag in the loader's command string.

=== RELATIONSHIP TO THE OPEN OUTPUT-STYLE RECORD ===

The backlog audit returned `superset-of-open` against the concise-output-style record on the
shared template path, and that verdict is correct: this record subsumes it. That record's
concrete deliverable (a concise output style applied by default) has already landed via the
mechanism described above, and its original research questions about authoring a custom style
are moot because `Concise` turned out to be a valid built-in. Dispose of it -- abandon it citing
this record, or narrow it to the one piece still outstanding -- rather than running both.

=== VERIFICATION ===

- Changing a governed key in the source store and invoking the picker's reload applies it to the
  current repo, with no other key in the target settings file altered.
- A hand-edited non-governed key in a deployed `settings.local.json` survives the operation.
- An invalid value is rejected at selection time rather than written and failing at session start.
- The destructive regenerate path leaves a governed key at the governed value.
- Existing loader behavior for extensions is unchanged; the extension toggle path is untouched.

---

### 579. Record the selector's full-path-set aggregation rule in the Tier Justification authoring contract
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 509, Task 564
- **Research**: [579_selector_aggregation_rule_in_plan_authoring/reports/01_selector-aggregation-rule-research.md]
- **Plan**: [579_selector_aggregation_rule_in_plan_authoring/plans/01_selector-aggregation-rule-plan.md]
- **Summary**: [579_selector_aggregation_rule_in_plan_authoring/summaries/01_selector-aggregation-rule-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Resolve the extension's own source_dir from <project-root>/.claude-extensions.json -- source_dir is a PER-EXTENSION key, not a top-level one: `jq -r '.extensions.core.source_dir' .claude-extensions.json` yields /home/benjamin/.config/nvim/agent-system/extensions/core. Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: conclusion stage (channel b, agent-system change request) of an /orchestrate invocation, session sess_1794339852_4b2213. User-approved at the lead level and dispatched to the meta builder for task creation only.

SEVERITY: minor per the citation, but structurally broad: it affects every planner composing a Tier Justification for any multi-path phase, not one plan.

CITATION: entry iss_1794340746440_jpNxog in specs/578_sf1_neovim_virtual_plugin_with_split_position/issues.jsonl (class verification-gap, severity minor, phase plan, dispatch_seq 2). Verbatim what_happened: "First draft of the plan cited real suite names from suite_selection_select in two Tier Justifications, but validate-artifact.sh flagged both as fabricated: the selector aggregates across ALL of a phase's touched paths, and one path per phase (sapience-plugin.lua, docs/MAPPINGS.md) returns __FULL_SWEEP__, making the whole phase a sentinel case. Fixed by switching both to the sub-case (c) --only-gate 4 form. Lesson: run the selector over the phase's full path set, not per path."

THE DEFECT IS AN AUTHORING-CONTRACT GAP, NOT A MISSING MECHANISM DESCRIPTION. The aggregation rule is already stated canonically in two places, and both were verified present by direct read of the source store at filing time (line numbers move; re-derive before editing):
  (1) context/standards/shell-script-testing.md, in its "Mapping a touched file to its suite" subsection, stratum 3: "A single unmappable path among several touched paths escalates the entire multi-path call (the aggregation rule is 'union of per-path selections, except one unmappable path escalates everything')."
  (2) scripts/lib/suite-selection-lib.sh's PUBLIC API header for suite_selection_select: "either the single line $SUITE_SELECTION_FULL_SWEEP_SENTINEL (any touched path unmappable), or the sorted, de-duplicated UNION of resolved suite basenames across every given path".
The library's implementation agrees: suite_selection_select loops its arguments and returns the sentinel immediately on the first path _ssl_resolve_one cannot map, discarding suites already accumulated for earlier paths.

WHAT THE AUTHORING CONTRACT ACTUALLY SAYS, and why an author following it correctly still gets it wrong. context/formats/plan-format.md's Verification Tiers section already imposes the measurement obligation -- a below-full tier's claim "is honest only when the author ran suite_selection_select over the phase's Files to modify paths and the line's suite names or sentinel match that output verbatim". But its __FULL_SWEEP__ case bullet then describes the sentinel per path: the selector "returns the sentinel __FULL_SWEEP__ for a touched path with no mapped suite". Nothing on that page tells the author the invocation is ONE call over the phase's full declared path set rather than one call per path, and nothing names the mixed-phase consequence. An author who reads "for a touched path", runs the selector path by path, and reads real suite names off the paths that do map has satisfied the letter of the obligation and produced a claim the checker calls fabricated.

THE CHECKER AND THE AUTHOR DISAGREE BY CONSTRUCTION. scripts/validate-artifact.sh's per-phase Tier Justification measurement calls `suite_selection_select "${_tj_touched[@]}"` as a single MULTI-PATH call and compares that output against the author's claim. A per-path-composing author is therefore judged against a different invocation than the one they ran, in both directions: the fabrication warning the citation records, and the symmetric "under-verifies ... additionally returns" warning for the opposite composition.

THE ASK -- state the aggregation rule where plan authors read it, as prose guidance only:
(1) In context/formats/plan-format.md's Verification Tiers section, make the measurement obligation explicit about invocation shape: the selector is run ONCE over the phase's complete declared Files-to-modify path set, never per path, and per-path results are never composed by hand. Cite shell-script-testing.md's existing canonical statement of the rule by reference; do NOT restate the mechanism a third time or fork its wording.
(2) In the same section's __FULL_SWEEP__ case bullet, name the mixed-phase consequence: one unmapped path among otherwise-mapped paths makes the WHOLE phase a sentinel case, so the honest justification is the applicable (a)/(b)/(c) sub-case form and not the real suite names the phase's other paths map to. The citation's own fix -- switching to the sub-case (c) --only-gate 4 form -- is the worked instance of this.
(3) In agents/planner-agent.md, extend the tier bullet's existing one-line pointer (which today names the two narrowing mechanisms and "the __FULL_SWEEP__ honesty case") so it carries the full-path-set invocation rule rather than leaving it to be inferred from plan-format.md.
(4) Keep every word of the existing measurement obligation intact. This record adds the invocation shape the obligation was always meant to carry; it weakens no tier, relaxes no honesty requirement, and introduces no new field.

NON-GOAL, AND WHERE THAT HALF LIVES INSTEAD: no change to validate-artifact.sh, to its warning text, or to its pass/fail behaviour, and no change to suite-selection-lib.sh or its header. The validator's warning text does not name the aggregation rule that caused the finding, and amending it is a real improvement -- but the open record fix_validateartifactsh_tier_justification_false_po already declares scripts/validate-artifact.sh, scripts/lib/suite-selection-lib.sh and both their suites, already documents this same per-path-versus-multi-path asymmetry in its appended corroboration section, and already flags the caller-facing composition contract as its own loose end ("A line in the header, or in whatever document instructs an author to run the selector for a Tier Justification, would close the authoring half of this defect alongside the mechanical half"). This record IS that authoring half, scoped to the authoring documents alone; the warning-text and library-header halves belong to that record, which owns those files. Do not claim them here.

DEPENDENCY, FILED AS AN EDGE RATHER THAN A NOTE: depends on fix_validateartifactsh_tier_justification_false_po, which is chartered to make the selector's set semantics compositional -- "A set containing both sentinel-mapped and non-sentinel members must yield the union of what its members require, not the sentinel alone. Treat the sentinel as a floor contributed by its own member, not a ceiling imposed on the set." If that lands first, the mixed-phase consequence in ask (2) changes substance: a mixed set would no longer collapse to the sentinel, and a phase like the citation's would resolve to its mapped paths' suites. Documenting today's short-circuit behaviour before that change would produce guidance the change immediately invalidates. Land the mechanical record first, then re-derive the actual set semantics against the changed selector before writing ask (2). Ask (1) and ask (3) -- the one-call-over-the-full-set invocation rule -- hold either way, since the checker calls the selector multi-path under both semantics. That record itself depends on suite_selection_non_core_extension_paths, so this record sits third in that chain.

TERRITORY: context/formats/plan-format.md is declared by many open records (notably baseline_relative_gate_criteria, redeploy_phase_declaration_and_gate_criterion and document_that_the_validatestatesh_cycle_check_requ, each of which also declares agents/planner-agent.md and so is a superset-shaped overlap of this record's whole scope). Subject matter is disjoint in every case -- none touches the Tier Justification measurement obligation's invocation shape -- so no further edges are filed. If any of them is admitted to the same batch as this record, batch them rather than excluding either, per context/patterns/batch-orchestration-guardrails.md's "Batching Is the Default".

VERIFY, bearing in mind this is a pure-guidance markdown change with no executable surface:
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` (doc-lint and task-reference lint; TARGET must be the repository root holding BOTH a deployed .claude/ tree and the agent-system source store -- passing <source_dir> itself cannot work, since a source-store directory has no .claude/ subdirectory and gate0 exits 2 before gate selection is consulted).
- Diff read-through of both edited files for the record-versioning and task-reference rules.
- Self-check the amendment against its own subject: compose a Tier Justification for this task's own plan by running suite_selection_select ONCE over the phase's full declared path set, and confirm the resulting plan validates with 0 Tier Justification warnings under `bash .claude/scripts/validate-artifact.sh <plan-path> plan`. A guidance amendment about running the selector correctly that is itself filed with an unmeasured justification would be self-refuting.
- Redeploy via deploy-headless.sh and confirm the deployed copies match.

---

### 577. Make a blocker-triggered aux plan-revision consumable by triage, and stop the same-cycle failed_tasks charge from killing dependents
- **Effort**: high
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 543, Task 547, Task 551
- **Research**: [577_aux_revision_cannot_clear_handoff_blocker/reports/01_aux-revision-handoff-blocker-supersession.md]
- **Plan**: [577_aux_revision_cannot_clear_handoff_blocker/plans/01_aux-revision-handoff-blocker-supersession.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: conclusion stage (channel b, agent-system change request) of an /orchestrate run over BimodalLogic tasks 838 and 853, session sess_1794289705_1b4c8a. Defect class AUX_REVISION_CANNOT_CLEAR_HANDOFF_BLOCKER.

## Goal

A blocker-triggered aux plan-revision must be CONSUMABLE. Today the orchestrate loop prepares an aux plan-revision for exactly the condition that an aux revision is architecturally incapable of clearing, so the revision succeeds and changes nothing. Close that, and stop the same-cycle failed_tasks charge from killing the stranded task's dependents.

## The mechanism, measured end to end -- RE-DERIVE rather than trusting this snapshot

Observed live over two cycles of one invocation, and reproduced by a fresh --dry-run on a clean session (so this is NOT session-local state: the deadlock survives re-invocation).

  1. The task was `partial`. `scripts/orchestrate-cycle-plan.sh` cycle 1 classified it `needs_human` ("is partial with 1 unresolved blocker(s) and no continuation; needs human"), charged it into `failed_tasks`, AND -- in the same cycle -- prepared an `aux_dispatch[]` row `kind: plan-revision`, `agent: reviser-agent`, precisely to address that blocker.

  2. The aux dispatch RAN AND SUCCEEDED. It re-derived the blocker against the Lean source, found it mis-anchored, withdrew it, revised the plan (a Phase moved `[BLOCKED]` -> `[NOT STARTED]` with a BLOCKER WITHDRAWN record), and wrote the `.plan-revised.json` sentinel.

  3. The triage verdict is keyed on `.orchestrator-handoff.json`'s `blockers[]` via `$hinfo`, not on the plan and not on the revision sentinel. In `scripts/orchestrate-triage-classify.sh`'s `elif $status == "partial"` branch the order is: `if $cont` -> implement; `elif ($bc > 0)` -> needs_human; else implement. Nothing in that branch can see that a revision newer than the handoff has withdrawn the blocker. An `aux_dispatch[]` row carries `orchestrator_mode: false` and NO `handoff_path`, and is contractually FORBIDDEN to write that file (skills/skill-orchestrate/SKILL.md Move 2: "an aux dispatch never writes .orchestrator-handoff.json"; docs/architecture/handoff-schema.md Postflight Boundary). An aux row also never reaches Move 3, so no postflight clears the blocker either.

  4. Therefore cycle 2 re-read the same stale handoff, reached the same `needs_human` verdict, and -- because the task was already in `failed_tasks` -- emitted for its dependent "a predecessor dependency reached a non-completed terminal status or is itself failed; this task can never proceed". Zero dispatches; both tasks dead for the run.

## Candidate remedies -- EVALUATE, do not assume one

  (i) Have triage also consult `.plan-revised.json` / the revised plan's phase markers, so a revision NEWER than the handoff supersedes the handoff's `blockers[]`. Settle the freshness comparison explicitly (mtime is not obviously the right key).
  (ii) Give the aux plan-revision path a narrow, SANCTIONED way to retract the specific blocker it addressed -- e.g. a retraction sidecar the handoff reader honors -- WITHOUT granting aux rows general handoff-write access. The Postflight Boundary must survive whatever is chosen.
  (iii) Stop charging a `needs_human` task into `failed_tasks` in the SAME cycle that prepares its own aux remedy, so the revision has a cycle in which to be consumed.

ALSO IN SCOPE -- the cascade amplifier: a dependent is declared to "never proceed" on the strength of a `failed_tasks` entry that a same-invocation aux remedy was still working on. A dependent must not be written off while its predecessor's own remedy is in flight.

## Relationship to adjacent records -- SHARED TERRITORY, READ BEFORE STARTING

This record shares `scripts/orchestrate-triage-classify.sh` and `scripts/orchestrate-cycle-plan.sh` with the aux-carrier record named in `dependencies`, which closes the INVERSE failure (the carrier dead-drop: the blocker-research file is never written, so the plan-revision row is never emitted at all). This record is the next failure along the same chain: the row IS emitted, the reviser DOES succeed, and the result cannot be consumed. Per .claude/CLAUDE.md's "Batching Is the Default" guardrail the overlap is handled with a dependency edge and a sequence, not an exclusion -- do the carrier record first and build on its test fixtures.

Two further adjacent records to read, not duplicate: the blockers[] admission-contract record (what may legitimately be PLACED in blockers[], and continuation-on-partial at authoring sites) and the dispatch_seq consumption-time supersession record (the same consumption-time staleness shape, different key). Neither covers triage's inability to see a successful revision.

## Acceptance

A regression test in `scripts/tests/test-orchestrate-triage-classify.sh` that fails on today's code: a `partial` task with a non-empty handoff `blockers[]` AND a newer plan revision withdrawing that blocker must NOT classify `needs_human`. Plus a `scripts/tests/test-orchestrate-cycle-plan.sh` case proving a dependent is not declared unreachable while its predecessor's aux remedy is in flight. Update docs/architecture/orchestrate-state-machine.md and docs/architecture/handoff-schema.md to state whatever supersession rule is chosen.

NOTE ON THE ORIGINATING INSTANCE: it was unblocked by hand (blockers[] cleared on that task's handoff), so this record is about the MECHANISM, not about recovering any particular task.

DURABLE EVIDENCE (in the BimodalLogic repo, /home/benjamin/Projects/BimodalLogic): specs/events.jsonl; specs/.orchestration/.return-meta-multi-sess_1794289705_1b4c8a.json (metadata.detected_defects[0], class AUX_REVISION_CANNOT_CLEAR_HANDOFF_BLOCKER); specs/838_two_sided_open_core_pin_free_pigeonhole/issues.jsonl entry iss_1794290566064_eorL8P.

---

### 576. Record the Lean verification-tier gate-naming rule, the Constraints-consumed marker duty, and the build-guard replay window
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 533, Task 549

**Description**: Add three new conditions to the Lean plan-authoring gate-collisions checklist, each one a fact a
plan can enumerate in advance rather than discover when a phase's verification turns out not to
cover what it needed to.

MEASURED, NOT HYPOTHESIZED. All three come from completed Lean work in the consumer repository
/home/benjamin/Projects/BimodalLogic. Citations are issue-log entries, by entry_id:
  - specs/898_plus_invariance_base_without_saturation/issues.jsonl  iss_1794279386715_kPDOR6
  - specs/897_universal_cover_oriented_forest_two_way_bounded/issues.jsonl  iss_1794271994301_33gjJM
  - specs/897_universal_cover_oriented_forest_two_way_bounded/issues.jsonl  iss_1794271994258_ZM5jTE

CONDITION A -- A PER-PHASE VERIFICATION TIER THAT NAMES ONLY BUILD-SHAPED CHECKS IS SILENT ABOUT
THE REPOSITORY'S MARKER, INDEX AND LINTER-BASELINE GATES. This is the sharpest of the three and
the reason this record exists. Four consecutive phases each closed on a green full `lake build`
plus the plan's own declared interface-tier dependent builds plus `verify-deploy.sh --only-gate 4`,
and all four were COMMITTED on that evidence. `scripts/check-module-invariants.sh`, which no
phase's Verification Tier named, then reported five classes of failure introduced by exactly those
phases: C34 closed-vocabulary marker violations (twelve), C34b (three), C34a (one), C15 (two), C16
(two), plus a stale invariant baseline. All were repaired in a later phase, so nothing shipped
broken -- but the evidence four phase commits rested on was silent about real failures those
phases had introduced. The generalizable fact is that a full build covers NONE of the docstring-
marker, index-anchoring or linter-baseline gates, so a tier naming only build-shaped checks cannot
see them.

State the rule with a trigger a plan author can check before writing the criterion, not as a
blanket instruction. `check-module-invariants.sh` belongs in a phase's Verification Tier when that
phase does any of three things: (i) touches a `Constraints consumed:` docstring marker; (ii) adds
or changes a `docs/theorem-index.md` row; or (iii) changes which binders a proof actually reads --
which is what C16's `unusedArguments` linter detects, and is the least obvious of the three
because a proof refactor that leaves a signature untouched still meets it.

CONDITION B -- A BRACKETED BUNDLING BINDER PLUS A CONSTRAINT NAMED IN PROSE OWES A MARKER LINE,
AND THE MARKER VOCABULARY IS CLOSED. Two distinct facts, both observed, that belong together
because the second is the trap inside the first.

C34b flags any declaration whose docstring names a constraint while the declaration carries a
bracketed BUNDLING binder: the bundle supplies the constraint, so a prose mention without a marker
line reads as an unmarked constraint claim. The observed instance was a declaration carrying
`[F.IsRegular]` whose docstring named Saturation; the gate's own remedy is a
`Constraints consumed:` line enumerating ALL FOUR constraints that binder supplies --
Compositionality, Seriality, Limit, Saturation -- so that C34a stays green too. Enumerating only
the one the prose happened to mention satisfies C34b and then fails C34a. Any new declaration that
takes such a binder and mentions a constraint name in prose owes this line.

The trap: the `Constraints consumed:` marker vocabulary is CLOSED. A side-attributing form -- the
shape `source F': <constraints>; base F: none`, which reads naturally and which a plan did in fact
specify -- is INADMISSIBLE on the marker line, because the parser accepts only vocabulary terms
there. That is what produced twelve of the C34 violations cited above: a plan specified a marker
form the gate cannot accept, and every declaration written to that plan inherited it. A plan that
needs to express side attribution puts it in prose around the marker, never on the marker line.

CONDITION C -- `lake-build-guard.sh` REPLAYS A RECORDED RESULT WITHIN ITS 900s WINDOW, SO A BUILD
ISSUED RIGHT AFTER AN EDIT CAN REPORT THE PRE-EDIT VERDICT. Observed: the guard replayed a
recorded result of age 115s for a build issued immediately after an edit, reporting a warning that
edit had already fixed. `--no-share` is required for any build issued after an edit that lands
inside the replay window. State the window as the checkable condition (an edit newer than the
recorded result) rather than as a blanket "always pass --no-share", which would discard the
sharing the guard exists to provide.

ALREADY DOCUMENTED IN THIS SAME FILE -- DO NOT ADD A CONDITION FOR EITHER, AND DO NOT RESTATE
THEM. Two further collisions recurred in the same two tasks and are ALREADY covered by this
checklist's existing conditions, verified by reading the file as it stands:
  - A Lean line-count change drifting `typst/generated/status.typ`'s `formalsystem-line-count` and
    being refused by the pre-commit gate is Condition 1's surface (b), including the
    `--fix`-plus-stage remedy and the file-scope consequence.
  - `linter.style.longFile` tripping against a file's in-source baseline, and the
    bump-per-the-documented-convention remedy, is Condition 7, including its acceptance window.
Both recurred ANYWAY, which makes them evidence about DISCOVERABILITY rather than about missing
content: the conditions exist and were not reached by the authoring dispatch. Do not treat that as
licence to restate them more loudly. If research concludes the discoverability gap is the real
defect, say so as a finding and raise it separately rather than duplicating two conditions.

WHY CONDITIONS A AND B ARE ONE RECORD BUT MUST STAY TWO CONDITIONS. They interact -- the
`Constraints consumed:` marker is the subject of A's trigger (i) and of all of B -- and they are
nonetheless different obligations addressed to different readers at different moments: A is about
WHICH GATE a phase's verification criterion must name, read by a plan author choosing a tier; B is
about WHAT A DECLARATION'S DOCSTRING OWES, read by an implementer writing the declaration. They
are filed as one record because they land in one file and would otherwise race it, and they must
appear as two separately-triggered conditions because a reader checks them separately. A single
merged condition covering both would be unreachable from either reader's question.

SCOPE BOUND, deliberate. Extend the EXISTING checklist file; no new context file. The core
plan-format Verification Tiers section is DELIBERATELY EXCLUDED from file_scope: the gate named
here is a consumer-repository script, not a universal tier rule, and that file is claimed by
several other open records. If research concludes a core-side cross-reference is genuinely
required, STOP and raise it rather than taking that territory.

TERRITORY. `agent-system/extensions/lean/context/project/lean4/patterns/plan-authoring-gate-collisions.md`
is also claimed by the open record `lean_unusedarguments_narrow_remedy_route`, whose subject --
the narrow remedy route for the `unusedArguments` finding -- is adjacent to this record's
Condition A trigger (iii), which names that same linter as a TRIGGER without prescribing its
remedy. A dependency edge on that record is declared to serialize the shared file. Read its landed
state first: if it has already added a condition covering that linter, Condition A cites it for
the remedy and states only the trigger, rather than restating it.

Extending any of these files changes its recorded `line_count`, so
`agent-system/extensions/lean/index-entries.json` is part of THIS change and is declared in
file_scope, not left as a follow-up.

SOURCE-STORE BOUNDARY. Edit under the source store, never under a deployed `.claude/**` tree,
which is a gitignored artifact regenerated by the next deploy. Re-derive the store rather than
trusting this note: `jq -r '.extensions.lean.source_dir' .claude-extensions.json` in the consumer
repository. Note that `source_dir` is PER-EXTENSION, at `.extensions.<name>.source_dir`; a
top-level `jq -r '.source_dir'` returns null and must not be read as the key being absent.

DELIVERABLE HYGIENE. Every edited file lies outside `specs/**`, so its prose carries no
task-number references and no record-versioning language. The gate names, check identifiers
(C34, C34a, C34b, C15, C16), script names, the marker string and the vocabulary terms are durable
anchors and may be cited; the originating task numbers and issue entry_ids may NOT appear in the
guidance prose -- they live in this record only. Describe each condition as a fact a plan author
checks, never as a narration of a past incident.

ACCEPTANCE. (1) Each of the three conditions states a trigger the reader can check BEFORE writing
a criterion, and names the concrete command or marker form at issue rather than describing one.
(2) Condition A names all three trigger conditions and says plainly that a full build covers none
of the gates in question. (3) Condition B states both the enumerate-all-constraints duty and the
closed-vocabulary inadmissibility of the side-attributing form, and says why satisfying C34b alone
can still fail C34a. (4) Condition C states the replay window as a checkable condition rather than
a blanket flag instruction. (5) No condition duplicates existing Condition 1 or Condition 7.
(6) `index-entries.json`'s `line_count` for the edited file agrees with the file as landed.
(7) A redeploy reports a clean verify.

---

### 575. Stop the cross-phase ceiling check reading a stop-word as a unit and false-positiving on N-of-M prose
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 545
- **Research**: [575_fix_ceiling_check_stopword_unit_false_positive/reports/01_ceiling-check-stopword-fix.md]
- **Plan**: [575_fix_ceiling_check_stopword_unit_false_positive/plans/01_ceiling-check-stopword-fix.md]
- **Summary**: [575_fix_ceiling_check_stopword_unit_false_positive/summaries/01_ceiling-check-stopword-fix-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Resolve it with `jq -r '.extensions.core.source_dir' .claude-extensions.json` (source_dir is a PER-EXTENSION key, not a top-level one). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: Conclusion stage (channel b, agent-system change request) of an /orchestrate invocation, user-approved at the lead level and dispatched to the meta builder for task creation only. CITATION: task 420, entry iss_1794090946368_48ofpk in specs/420_warn_plan_size_exceeds_cycle_budget/issues.jsonl (class tooling-or-harness-defect, severity minor, plan phase, resolution open, suggested_channel agent_system -- this routing agrees with the hint). That entry records TWO defects; this record owns the FIRST only. See the SECOND DEFECT IS ALREADY OWNED section below.

THE DEFECT, reproduced at creation time and not inferred. validate-artifact.sh's advisory cross-phase ceiling-consistency check extracts a per-phase quantity estimate from a phase's **Scope Hypothesis** block with `grep -oE '[0-9]+(-[0-9]+)?[[:space:]]+(added[[:space:]]+)?[A-Za-z]+'` and takes the match's TRAILING WORD as the unit noun. Ordinary statistical prose of the shape "N of M <noun>" therefore yields the unit word "of": the token "92 of" matches, "of" becomes the unit, and the check then hunts a ceiling citation and a conformance assertion for the unit "of". Both scans find one trivially, because "of" occurs in nearly every line of English prose that also contains a digit and one of the words ceiling, limit, budget, or cap -- the three-condition gate the check's own comment calls "deliberately strict to keep false positives low" collapses entirely when the unit is a stop-word. The ceiling value is then read as the first integer on whatever line matched, producing a nonsensical bound.

EXACT REPRODUCTION (re-run it before editing; it is cheap and it is the failing-first case):
  - Take a plan that validates clean. Appending the clause "Measured: 92 of 155 run_sut call sites already pass the fixture root explicitly." to one phase's Scope Hypothesis line was sufficient.
  - `validate-artifact.sh <plan> plan` then emits: `[WARN] Per-phase of estimates (phases:5) sum to 92 (incl. baseline 0), past the cited 0-of ceiling this plan also asserts it stays within`.
  - Unmodified, the same plan reports `[PASS] plan artifact is valid (0 warning(s))`.
  - Under `--strict` the same false positive turns the run into `[FAIL] 0 error(s), 1 warning(s)`, because this check rides the pre-existing `total_issues = errors + warnings` branch. A false positive is therefore gate-blocking in strict mode, not merely noisy.

WHY IT MATTERS MORE THAN ITS SEVERITY SUGGESTS. The originating dispatch worked around it by rephrasing its own prose to drop the N-of-M shape. That leaves the checker defect unfixed and recurring for any author who writes a legitimate N-of-M statistic -- and it carries the same bad incentive the sentinel-path-set record names: it pressures authors to write worse, less precise prose to satisfy a checker rather than fixing the checker. Two further consequences: the check's documented promotion criterion in context/formats/plan-format.md is "promote the warning to an error once a default-mode sweep of every non-terminal plan under specs/ shows zero plans newly warning", so false positives on ordinary prose indefinitely block a promotion that is otherwise earned; and if the check were promoted with this hole open, honestly-worded plans would hard-fail. Note that plan-format.md's own Enforcement level subsection contains the phrase "0 of 14 non-terminal plans under specs/" -- the governing document is itself written in the shape its checker misreads.

THE DESIGN TENSION, which must be resolved deliberately rather than by accident. plan-format.md's Cross-phase ceiling consistency obligation is deliberately unit-generic: "a line count, a file count, a token budget, or any other countable dimension", and its worked example states the obligation holds "regardless of which linter or unit the ceiling happens to come from". So the fix must NOT be a whitelist of known units such as line and file -- that would silently narrow the stated obligation. The fix must exclude non-units while keeping the unit vocabulary open.

THE ASK:
(1) Stop a stop-word from ever being read as a unit noun. At minimum "of" must be excluded; enumerate the closed set of function words that can legitimately follow a bare integer in English prose (of, in, to, out, and, or, than, per, through, across, from, by, with, as, at, is, are, was, were, the, a, an) and decide the predicate deliberately rather than patching the single observed token. State the chosen set and its reasoning.
(2) Recognize the N-of-M shape itself as a ratio rather than a quantity estimate. "92 of 155 run_sut call sites" states a proportion over an existing population; it is not a per-phase quantity this phase will add, so it must not enter the accumulation at all -- not under the unit "of", and not under the unit "sites" either. Decide and state whether the M-side noun is admitted, excluded, or admitted only outside an N-of-M context.
(3) Keep the check's existing deliberate lossiness posture intact: its comment records that a miss is a missed warning and never a suppressed stricter finding, and that it must not be promoted to log_error as part of an unrelated change. Honor both. A narrower extraction that misses a real contradiction is acceptable; a false positive on honest prose is not.
(4) Leave the three-condition gate's structure alone unless the ruling in (1) and (2) genuinely requires changing it, and say which if it does.

VERIFY:
(1) Extend agent-system/extensions/core/scripts/tests/test-validate-artifact.sh with fixtures pinning: (a) the exact reproduction above warning ZERO times, demonstrated failing-first against the unmodified source-store script; (b) a genuine same-unit contradiction in the shape plan-format.md's worked example describes -- per-phase line estimates summing past a cited line ceiling while the plan asserts conformance -- still warning, so the fix is a narrowing of the predicate and not a disabling of the check; (c) each function word in the chosen stop-word set exercised at least once; (d) an N-of-M clause whose M-side noun coincides with a real unit the same plan also cites a ceiling for, behaving as the ruling in (2) decided.
(2) Re-run the default-mode sweep that produced the promotion criterion's residue figure and report the re-measured count rather than carrying the recorded one forward. If the residue is now zero, say so and say explicitly whether the promotion criterion is thereby met -- but do NOT promote the check in this task; promotion is its own decision with its own consumers.
(3) Update the obligation and Enforcement level subsections in context/formats/plan-format.md only insofar as the implemented predicate changed what authors can rely on. Do not restate the implementation there.
(4) Name covering suites from an actual suite_selection_select run over the touched paths, not from assertion.

THE SECOND DEFECT IN THE CITED ENTRY IS ALREADY OWNED -- DO NOT WORK IT HERE. That entry's second half records that suite_selection_select returns a LARGER set for a multi-path call than the union of per-path calls over the same paths. That is the same mechanism the open record fix_validateartifactsh_tier_justification_false_po (titled for the Tier Justification false positive from sentinel path-set membership) already owns: a path set containing one sentinel-mapped member escalates the WHOLE call to __FULL_SWEEP__, so the sentinel member dominates every non-sentinel member. Measured here independently at creation time: `suite_selection_select context/contracts/phase-closure.md scripts/lib/suite-selection-lib.sh` returns `__FULL_SWEEP__`, while the second path alone returns `test-run-all-selection.sh` and `test-validate-artifact.sh` -- an author composing a Tier Justification from per-path runs and discarding the sentinel line therefore under-names real covering suites, which is exactly the observed under-naming. That record's point (1) also settles the question of which result is correct: the compositional union, with __FULL_SWEEP__ kept as a floor contributed by its own member rather than a ceiling imposed on the set. This record creates no duplicate of it and must not edit suite-selection-lib.sh.

TERRITORY. scripts/validate-artifact.sh and scripts/tests/test-validate-artifact.sh are contended by four open records: the sentinel-path-set Tier Justification fix, the reversed-argument-order fault, the CARRIED-UNVERIFIED mark validation record, and the baseline-relative gate criteria record. context/formats/plan-format.md is contended more widely still. No dependency edge is filed, matching the explicit, stated treatment both the sentinel-path-set record and the argument-order record already give this exact file pair: subject matter is disjoint -- a different check in a 677-line script -- so the overlap is mechanical only. Re-check at admission time and batch rather than exclude. In particular, if the sentinel-path-set record is admitted alongside this one, run them in one batch: they touch the same two files and the same script, and serialized batching is the sanctioned response to shared territory.

NON-GOALS: no promotion of this check from warning to error; no edit to scripts/lib/suite-selection-lib.sh or tests/test-run-all-selection.sh; no change to the Verification Tier or Files to modify checks that share the same per-phase loop; no change to the argument-parsing guard sequence; no hand-authored file under any deployed .claude/** tree.

---

### 571. Invalidate an in-flight dispatch whose dispatch_seq has been superseded, at consumption time
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 450, Task 473, Task 487, Task 518
- **Research**: [571_invalidate_superseded_inflight_dispatch/reports/01_invalidate-superseded-dispatch.md]
- **Plan**: [571_invalidate_superseded_inflight_dispatch/plans/01_invalidate-superseded-dispatch.md]
- **Summary**: [571_invalidate_superseded_inflight_dispatch/summaries/01_invalidate-superseded-dispatch-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: conclusion stage (channel b, agent-system change request) of an /orchestrate run over BimodalLogic tasks 893 and 901, session sess_1794246177_f0f988. User-approved at the orchestrate-lead level and dispatched to the meta builder for task creation only. FILED HERE, NOT IN BIMODALLOGIC, per the mis-siting correction recorded under this repo's #390.

SEVERITY: costly. No corruption resulted -- the receiving agent refused on its own initiative -- but a full plan dispatch was spent on a task that had already finished, and the refusal depended on the agent noticing an output-path collision rather than on any contract.

## The defect

A dispatch whose dispatch_seq has been superseded is still deliverable, and is still delivered.

MEASURED: a plan dispatch at dispatch_seq 2 reached a planner-agent after its task had completed its entire lifecycle. At delivery time the loop guard already recorded `dispatch_seq_counter` 3; the plan file was marked [COMPLETED] with all four phases closed; and both `.return-meta.json` and `.orchestrator-handoff.json` carried `dispatch_seq` 3 with `status: implemented`. Every piece of state needed to recognise the dispatch as superseded was already on disk and already consistent.

The planner behaved correctly: it refused to write any artifact, because its assigned output path collided exactly with the plan that had already been executed, and it left a report instead. That refusal is a fortunate consequence of a path collision, not an enforced contract -- a dispatch whose output path happened not to collide would have proceeded and overwritten live state.

## Where the gap is

dispatch_seq freshness is checked only on the RETURN side. The closed record under this repo's #143 built `orchestrate-cycle-postflight.sh` around an mtime staleness gate plus a dispatch_seq identity gate on the handoff read, and gave `orchestrate-recover-outcome.sh` the same identity check; #33 gave `.orchestrator-handoff.json` per-dispatch identity in the first place. Read both records' artifacts before re-deriving any of this. Both operate on what comes BACK. Nothing validates identity at dispatch CONSUMPTION time, so the loop guard can know the counter has advanced while an in-flight dispatch carrying the old seq remains perfectly deliverable.

## Scope

Add an identity check an agent performs before doing any work, and give it a defined no-op outcome. Shape, to be settled during the work:

- The dispatch file written by `scripts/orchestrate-build-dispatch.sh` already carries an Identity section with a `dispatch_seq:` line; the receiving agent already echoes that value verbatim into its handoff and return-meta. Extend that contract so the agent first COMPARES it against the live `.orchestrator-loop-guard` `dispatch_seq_counter` and the task's persisted status.
- On a superseded dispatch, abort as an explicit no-op: write a terminal return-meta naming the supersession, author no artifact, and make no status transition. Define how postflight classifies that outcome so a correct no-op is not then recorded as a work failure.
- The check belongs wherever it cannot be skipped. Prose in each dispatched agent's own file is the cheapest route and matches how `dispatch_seq` echoing is already specified; a script-side preflight the dispatch body invokes is the stronger route. Decide which, and say why in the record.

## Hard constraints

- MUST NOT weaken the existing return-side staleness and identity gates.
- MUST NOT make a legitimately re-dispatched same-seq retry look superseded: the stall/strand re-prompt relay deliberately re-dispatches at the SAME dispatch_seq, and that path must keep working.
- A superseded dispatch MUST NOT write an artifact, and MUST NOT rely on an output-path collision to stop itself.

## Durable evidence anchors

- BimodalLogic specs/893_lcu_until_form_schema_ztime_validity/issues.jsonl: iss_1794254863132_W2Q6md
- the refusing agent's own report: specs/893_lcu_until_form_schema_ztime_validity/stale-dispatch-2-plan-report.md in BimodalLogic
- closed prior art to read first: this repo's #143 and #33

## Overlapping open file territory

#450 (validate_settled_route_before_dispatch) declares orchestrate-build-dispatch.sh, its test, skill-orchestrate/SKILL.md and handoff-schema.md -- a near-complete overlap with this record. #487 (identical_dispatch_halt_despite_phase_progress) declares orchestrate-build-dispatch.sh. #518 (handoff_blockers_admission_contract_at_authoring_sites) declares all four dispatched-agent files and handoff-schema.md. All three are declared as dependencies so batch admission orders rather than parallelizes them.

---

### 570. Stop the stall signal firing on commits it cannot attribute to the dispatch under judgement
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 519, Task 543
- **Research**: [570_stall_signal_counts_unattributed_commits/reports/01_stall-commit-attribution.md]
- **Plan**: [570_stall_signal_counts_unattributed_commits/plans/01_stall-commit-attribution.md]
- **Summary**: [570_stall_signal_counts_unattributed_commits/summaries/01_stall-commit-attribution-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: conclusion stage (channel b, agent-system change request) of an /orchestrate run over BimodalLogic tasks 893 and 901, session sess_1794246177_f0f988. User-approved at the orchestrate-lead level and dispatched to the meta builder for task creation only. FILED HERE, NOT IN BIMODALLOGIC: an agent-system change belongs in the repository that owns the source store, per the mis-siting correction recorded under this repo's #390.

SEVERITY: costly. The signal is advisory, so it changes no verdict, but a false firing routes a dead dispatch into the one-re-prompt relay and spends a cycle re-prompting an agent that produced nothing.

## The defect

`stall_suspected` fires for a dispatch that did no work at all, because its commit probe attributes nothing.

In `scripts/orchestrate-cycle-postflight.sh` the trigger is a conjunction of (phase is plan or implement) AND (no outcome recovered) AND (at least one commit touching the task directory since `dispatch_start_ts`). The commit half is a bare existence count:

    stall_commit_count=$(git -C "${SKILL_REPO_ROOT:-.}" log --oneline \
      --since="@${dispatch_start_ts}" -- "$TASK_DIR" 2>/dev/null | grep -c . )

Nothing ties a counted commit to the dispatch under judgement. Two distinct provenances therefore trip it:

1. A commit from an EARLIER dispatch_seq whose own phase commit landed inside this dispatch's window. This is the measured case: a plan dispatch died of an API transport error (ESERVFAIL) having authored nothing, and `stall_suspected=true` was raised on the strength of one commit carried over from the previous phase.
2. Postflight's OWN per-task commit. The script's `rd_stall_*` record-time block already documents this asymmetry in its own comment -- it states that WORK (i)'s per-task commit "lands strictly between this point and that later computation, so a commit this block sees here is necessarily the DISPATCHED AGENT's own work, never postflight's". The canonical `stall_suspected` computation runs AFTER that commit and carries no equivalent guarantee.

## Why the existing comment does not already cover this

Read `stall_suspected`'s own DELIBERATE NON-WIDENING comment before editing; it is adjacent enough to misjudge. That comment refuses to OR a stale-dispatch_seq signal INTO the trigger as an additional disjunct, on the ground that a stale seq cannot distinguish an abandoned wrap-up from an instant death. This record asks for the opposite operation on the other half of the conjunction: NARROW the existing commit term by attributing each counted commit, so a commit that cannot belong to this dispatch stops satisfying it. That strengthens the discrimination the comment exists to protect rather than dissolving it, and the non-widening ruling stands unchanged.

## Scope

Decide the attribution mechanism and implement it. Candidates, not a mandate: key the probe on the commit message's own task/phase marker; bound the window below by this dispatch's own start rather than relying on `--since` alone; or compare against the commit set already present at dispatch start and count only the delta. Whatever is chosen must also close the postflight-own-commit leak, or state in the code why that leak is acceptable at the canonical site when the record-time site took care to avoid it.

## Hard constraints

- MUST preserve the commit-gated conjunction as the field's only discrimination (see the DELIBERATE NON-WIDENING comment).
- MUST NOT make a genuine abandoned wrap-up stop firing: the measured symptom this field exists to catch is an agent that committed real work and then ended its turn on an unresolved background wait.
- `stranded_suspected` is a lexically separate field and is NOT in scope; do not merge the two.

## Durable evidence anchors

- BimodalLogic specs/893_lcu_until_form_schema_ztime_validity/issues.jsonl: iss_1794248764333_aYwsfu, iss_1794248927414_qePymU
- detecting site: scripts/orchestrate-cycle-postflight.sh, the `stall_suspected` block

## Overlapping open file territory

This repo's #519 (infra_exempt_transport_error_dispatch_deaths) is the sibling half of the same measured misdiagnosis -- it owns the `transport_error` + `status=in_progress` cycle-charge question and may restructure the branch whose message this field's corroboration feeds. #543 owns the stall/strand re-prompt REMEDY TEXT in the same script and the same test file. Both are declared as dependencies so batch admission orders rather than parallelizes them. #551, #501 and #472 also declare this script; no edge is asserted for those, the overlap is recorded so admission can order it.



RE-MEASURED AND RULED (commit-layer cluster ordering, specs/decisions/commit-layer-cluster-ordering.md): Ruling: NEEDS EDGE (scope unchanged; this block records one re-measured fact and one request). RE-MEASURED: both stall probes in orchestrate-cycle-postflight.sh are git log --since=... -- "$TASK_DIR". In a repository whose specs/ is gitignored no commit ever touches TASK_DIR, so the count is structurally zero and stall_suspected cannot fire there. This is read from the code, not reproduced in a fixture. REQUEST: key the chosen attribution on the commit message's task/phase marker, not on TASK_DIR paths. That closes the blind spot, and it lets the branch feature's per-task commit attribution (branch_aware_orchestration_and_squash_landing, 655) reuse the same mechanism. ORDERING: cycle_postflight_containment_parity (501) now depends on this task, by shared territory in orchestrate-cycle-postflight.sh.

---

### 566. Document that the validate-state.sh cycle check requires --deep at every call site that specifies it
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 452, Task 480

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: Conclusion stage (channel b, agent-system change) of an /orchestrate invocation over BimodalLogic:#902 (re-assess the L-plus ZTime completeness NO-GO against CSLib omega-automata), user-approved at the lead level and dispatched to the meta builder for task creation only. FILED HERE, NOT IN BIMODALLOGIC: an agent-system change belongs in the repository that owns the source store, matching the standing precedent set by the records for the settled-user-decision route and baseline-relative gate criteria, both filed here from this same channel. BimodalLogic carries only the deployed, disposable .claude/ tree; a record filed there whose edit targets resolve only under this store cannot be worked or committed from there, which is why the audit-verdict argv record filed there was abandoned as mis-sited by owner direction, and why the mis-sited-delta migration records exist.

RESOLVING THE SOURCE STORE, because the originating session got this wrong and the correction is load-bearing: source_dir is a PER-EXTENSION key, not a top-level one. Resolve with `jq -r '.extensions.core.source_dir' .claude-extensions.json`, which yields /home/benjamin/.config/nvim/agent-system/extensions/core. The originating issue entry read the top level, found no source_dir, and concluded the source store was unreachable; that conclusion is FALSE -- the store exists and every file named below was confirmed present at filing time.

CITATION: the plan-defect cluster in BimodalLogic:specs/902_reassess_lplus_ztime_nogo_cslib_omega_automata/issues.jsonl -- entries iss_1794232152215_azaeZh, iss_1794232152239_LNegjQ, iss_1794232478589_ECQN4Z, iss_1794232478611_zThTVn, iss_1794232627189_lpNGZD. The load-bearing one is iss_1794232478589_ECQN4Z. Read these before editing; the cluster as a whole is the evidence that unsatisfiable and vacuous verification criteria are a recurring authoring failure in that session, not a single slip.

THE DEFECT. The dependency-cycle check is Check D5, inside validate-state.sh's --deep block. A bare `bash .claude/scripts/validate-state.sh` runs only the base-mode checks, NEVER reaches D5, and exits 0 either way. Nothing in the usage text a caller reads says so. Measured: a plan specified "validate-state.sh exits 0, cycle check included" as a phase verification criterion with a bare invocation. That criterion WOULD HAVE PASSED VACUOUSLY. Re-run as `validate-state.sh --deep` it reported 19 passed / 19 warnings / 0 failed, exit 0, with "No dependency cycles detected among active_projects" explicitly observed -- so the claim happened to be true, and the criterion that asserted it was still worthless. A verification criterion that cannot fail is worse than no criterion, because it manufactures confidence that nothing checked.

THE ASK, two surfaces:
(1) validate-state.sh's own usage output and --help must state that the dependency-cycle check requires --deep and is NOT run in base mode. The script's doc header already distinguishes base from --deep checks; the usage text a caller actually reads does not. Additionally, make the base-mode summary output name that deep checks were not run, so a reader of the OUTPUT -- not only a reader of the flag list -- can tell that a cycle check did not happen. The output-side notice is the part that would actually have caught the cited plan, since the plan author read output, not usage.
(2) Plan-authoring guidance (context/formats/plan-format.md, with the planner agent's verification-criteria guidance pointing at it rather than restating it) must state that a cycle-check verification criterion MUST specify --deep, naming the vacuous-pass failure mode as the reason. State the rule once; point to it from the second surface.

GENERALIZE EXACTLY ONE STEP, NO FURTHER. While here, check whether any OTHER check a plan is likely to cite as a verification criterion is likewise gated behind a flag that a bare invocation never reaches. The --strict and --archive modes are the obvious candidates, and the script's doc header notes that no current caller passes --strict. Name whichever ones are real in the same guidance sentence. Do NOT restructure the flag layout and do NOT promote D5 into base mode: the fix is honest documentation of a real gate, not a change to what the gate is or what it costs.

VERIFY: `validate-state.sh --help` states the --deep requirement for the cycle check; a base-mode run's output names that deep checks did not run; plan-format.md states that a cycle-check criterion must specify --deep and names the vacuous-pass failure mode; the planner agent points at that rule without duplicating it; and a grep of the guidance surfaces shows no remaining example specifying a bare validate-state.sh as a cycle-check criterion. Extend the existing validate-state.sh suite with a fixture pinning the base-mode "deep checks not run" notice.

TERRITORY AND ORDERING. This record declares context/formats/plan-format.md and agents/planner-agent.md, both also declared by the baseline-relative-gate-criteria record and the evidence-discipline record in this backlog. The baseline-relative record edits the same verification-criteria guidance in the same two files, so a dependency edge is FILED on it: land it first and write this rule into the structure it leaves behind, rather than having two records edit that guidance concurrently. Its subject is distinct (an absolute criterion over a gate carrying standing pre-existing findings, versus a criterion naming a check that a bare invocation cannot reach), so this is a serialization edge, not a duplication claim. The evidence-discipline record's overlap is on different sections of the same files; no edge filed, re-check at admission.

NON-GOALS. No hand-authored file under any deployed .claude/** tree; no change to which checks run in which mode and no promotion of D5 into base mode; no attempt to fix the pre-existing legacy file_scope warnings the deep run reports; no new validation script.

---

### 563. Make the extension repo registry usable for deploy enumeration: rule between refusing test-fixture registration and pruning on read
- **Status**: [COMPLETED]
- **Task Type**: neovim
- **Topic**: extensions
- **Dependencies**: None
- **Research**: [563_extension_repo_registry_deploy_enumeration/reports/01_registry-fixture-pollution-and-prune-trigger.md]
- **Plan**: [563_extension_repo_registry_deploy_enumeration/plans/01_registry-fixture-refusal-prune-trigger.md]
- **Summary**: [563_extension_repo_registry_deploy_enumeration/summaries/01_registry-fixture-refusal-cleanup-summary.md]

**Description**: The cross-repo extension registry at ~/.local/share/nvim/neotex-ai/extension-repo-registry.json is unusable as a deploy-enumeration source. Measured 2026-11-08: 313 entries, of which 311 are /tmp paths and only 2 are real repositories (/home/benjamin/Projects/BimodalLogic and /home/benjamin/Projects/Logos/Theory). The /tmp entries are genuine test-fixture residue -- agent scratchpad trees (/tmp/claude-1000/.../scratchpad/wt435-pre, .../opencode-test/e2e_project) and `mktemp -d` deploy fixtures (/tmp/tmp.00uM2fRkwI/deployed, /tmp/tmp.0k6Zm9RlyP/fixture) -- written by test runs that loaded an extension into a temporary project directory. For comparison, a bounded filesystem scan (`find $HOME -maxdepth 5 -name .claude-extensions.json`) finds 16 repositories carrying a deploy manifest.

Consequence: any consumer that needs to enumerate deployed repos -- a before/after measurement, a fleet-wide sweep, or a control set -- cannot use the registry and must fall back to filesystem enumeration. The immediate consumer already worked around this: the orphan-sweep plan at specs/369_orphan_sweep_for_removed_merge_target_entries/plans/01_orphan-sweep-hook-registrations.md specifies filesystem enumeration rather than the registry as its control-set source. The workaround is in place, so this is not urgent; what remains unfixed is the registry itself.

DECIDE between two candidate shapes rather than assuming one:
(1) Refuse test-fixture registration at write time, so /tmp paths never enter the registry. Addresses the cause; leaves the existing 311 stale entries needing a one-off cleanup. Open sub-question the task must answer: what the refusal predicate actually keys on. A bare /tmp prefix test is the obvious candidate but is not obviously right -- it would also reject a legitimate project a user happens to keep under /tmp, and it would not catch a fixture rooted elsewhere (TMPDIR pointed at a non-/tmp path, or a scratchpad under $XDG_RUNTIME_DIR). Consider instead keying on the fixture's own marker, or on an explicit opt-out the test harness sets, and rule on which is defensible.
(2) Prune non-existent and /tmp-anchored entries on read or on a maintenance pass. Self-healing, but keeps writing entries that will later be discarded.
A combination is plausible and should be considered on its merits, not excluded by default.

GROUNDING the task must not re-derive, and must not duplicate: shape (2) is PARTIALLY BUILT ALREADY. `M.prune_unreachable()` exists at lua/neotex/plugins/ai/shared/extensions/repo_registry.lua:182 and removes every registered row whose directory no longer exists on disk. It is wired, but only from one site -- lua/neotex/plugins/ai/claude/commands/picker/init.lua:343 -- inside the interactive `Global Update` picker action, and only when that action has already observed at least one unreachable row (`if #unreachable > 0 then`). So the pruning MECHANISM is not the gap; its TRIGGER is. Nothing prunes on read (`M.read()` at repo_registry.lua:57 returns the file as-is), which is why 311 dead fixture rows have accumulated. Scoping shape (2) as "write prune_unreachable" would be rework; the real shape-(2) question is whether `M.read()`, `M.list()`, or a scheduled maintenance pass should call it, and what that costs on every read.

The registration write path is `M.upsert()` at repo_registry.lua:114, called via `pcall(repo_registry.upsert, project_dir, extension_name)` from lua/neotex/plugins/ai/shared/extensions/init.lua:736 on every successful extension load. `M.upsert` already has one exclusion precedent to follow rather than invent: the HOST-REPO EXCLUSION (`M.is_host_repo`, repo_registry.lua:46), which returns early with success and registers nothing. A shape-(1) fixture exclusion is structurally the same move and should match that shape, including its non-fatal posture -- a registry refusal must never fail an otherwise-successful extension load.

SCOPE NOTE: the registry file itself is runtime state under ~/.local/share/nvim/, not source-controlled content. The fix lands in the Lua code that writes and reads it -- repo_registry.lua, and picker/init.lua if the prune trigger moves -- never in the registry JSON as a checked-in artifact. The one-off cleanup of the 311 existing stale entries is a runtime-state operation, not a repo edit, and should be specified as such (a documented one-shot invocation, not a committed file change).

TASK TYPE RATIONALE: filed as task_type `neovim`, not `meta`. The change request reached this backlog through the agent-system channel, but the implementation site is plain Neovim Lua under lua/neotex/plugins/ai/, so `neovim` routing (neovim-research-agent / planner-agent / neovim-implementation-agent) is the honest routing. No file under .claude/** or agent-system/extensions/** is in scope.

BACKLOG RECONCILIATION, already run (scripts/audit-task-proposals.sh, verdict recorded on this entry's audit_verdict field): the mechanically-corroborated matches are closed tasks that BUILT this registry, not ones that fixed it. Task 45 ("Picker fixes: Global Update extension-repo registry, and honest [Reload All]/[Regenerate] entries", mechanical_class subset, discharging_artifact null) and task 22 created repo_registry.lua and prune_unreachable itself -- task 22's plan records both as completed checklist items. Neither addressed test-fixture pollution or the prune trigger, so this is a follow-up defect on closed work, not a duplicate of it. The 15 duplicate-of-open verdicts are all pure-semantic with mechanical_class "none", no shared paths, and scores 0.42-0.52; per the matcher's own stated posture these are recall-biased shortlist noise, and none concerns the registry.

EVIDENCE CITATION: recorded during task 369's plan phase as issue-log entry iss_1794210505854_rff529 (class: tooling, severity: minor) in specs/369_orphan_sweep_for_removed_merge_target_entries/issues.jsonl.

---

### 561. Record the load-sized bound and the diagnostic-preserving output capture on the bounded-waiter idiom
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 552, Task 737

**Description**: Record two conditions the bounded-waiter guidance assumes but never states: that a waiter's bound
must be sized from its writer's measured worst case under CONCURRENT AGENT LOAD rather than its
solo expected runtime, and that a bounded run's output capture must be one that preserves partial
output when the bound fires.

NOTHING IN ANY SCRIPT IS BROKEN AND THIS IS NOT A DATA-REPAIR RECORD. The deliverable is guidance
prose in the core extension's source store plus its index wiring.

=== THE TWO MEASURED FACTS ===

(1) A full `verify-deploy.sh` re-measurement, bounded at `timeout 540` and piped through
`tail -150`, was killed by its own 540s bound before producing ANY output, under concurrent
multi-agent CPU load -- many sibling `verify-deploy.sh` invocations were observed running
concurrently. It completed only on a retry bounded at 900s.

(2) That same killed run yielded ZERO diagnostic signal: the caller could not tell how far it had
got or which gate it died in, because the `tail` pipe emitted nothing. A direct file redirect
preserves partial output across a kill.

=== READ THIS BEFORE WRITING ANY PROSE: THE "RAISE IT TO 900" FRAMING IS WRONG TWICE OVER ===

The obvious reading of fact (1) is "the bound was too small, use 900." Do NOT write that. It is
wrong on two independent, checkable grounds, and both must be reflected in the guidance.

FIRST, 900 DOES NOT FIT. The Bash tool's `timeout` parameter has a documented CEILING of
`600000`ms (600s). An inner `timeout 900` inside a foreground Bash call can therefore never fire:
the harness auto-backgrounds the call at 600s at the latest, which is precisely the failure
`external-process-wait.md` Rule 1 step (2) and `bounded-build-waiter.md`'s canonical-idiom section
both already exist to prevent. A bound above ~540 is not a tuning choice available to the
foreground form at all; it is a statement that the job has left the foreground form's reach.

SECOND, AND MORE IMPORTANTLY, THE BOUND WAS KILLING THE WRONG THING. In the foreground form
(`timeout N cmd`), the bound kills the SUBJECT -- the work is destroyed when the bound fires. In
the detach-plus-waiter form (`cmd >log 2>&1 & pid=$!` then a bounded liveness wait), the bound
ends only the WAITING; the writer runs on and the log survives on disk, so an expired waiter costs
one more bounded call rather than the whole run. The measured incident used the foreground form
for a job that needs the detached one. Under the detached form a 540s waiter expiry is a non-event
and fact (2) cannot arise either, because the writer's output is already going to a file by
redirect.

So the correct resolution of fact (1) is NOT a bigger number. It is that a full `verify-deploy.sh`
run under concurrent batch load is `external-process-wait.md` Rule 1's sub-case 3b -- a job that
cannot fit under the 600s ceiling -- and sub-case 3b is already resolved, in full, by
`bounded-build-waiter.md`'s `### Sizing a Wait Near the Per-Call Ceiling` section: launch once
with a captured PID, then issue a SEQUENCE of separate bounded calls, each gated on liveness and
sized safely under the ceiling, reading the log once liveness ends. THAT SECTION IS ALREADY
CORRECT AND MUST NOT BE REWRITTEN. What is missing is only the sizing INPUT that tells a caller
they are in 3b rather than 3a.

=== THE SIZING INPUT IS THE ACTUAL GAP ===

`bounded-build-waiter.md` Rule 1 currently reads, in part, "Size `N` to the command's expected run
time, within whatever the calling tool allows." A caller reads "expected run time" as the duration
they have observed, which in practice is a solo run on an idle machine. Under a batch
orchestration, concurrent agent load is the NORMAL case rather than the exception, and the
measured spread for this one process crosses the ceiling: comfortably inside 540 solo, above 600
under load. The rule must say that the sizing input is the measured worst case under the
concurrency the job will actually meet, and that when that figure approaches or exceeds the
ceiling the job is 3b and takes the sequence form -- not a larger inner bound.

State this as a property of the sizing INPUT, governed by the EXISTING 3a/3b split. Do NOT
introduce a new numeric threshold of any kind: the 3a/3b split already decides when the sequence
form is warranted, and a second arbiter would contradict it. Any number cited for the tool
`timeout` parameter is `120000`ms (default) or `600000`ms (ceiling).

=== THE OUTPUT-CAPTURE CONDITION, AND THE MEASUREMENT THAT REFUTES THE OBVIOUS PHRASING ===

READ THIS BEFORE WRITING ANY PROSE. It is tempting to state fact (2) as "a pipe buffers, so never
pipe a bounded run." That is measurably WRONG and would be an over-broad prohibition. Measured
directly, a writer emitting 200 lines then sleeping, killed by a 3s bound, with the capture varied:

  (a) `cmd 2>&1 | tail -150 > out`   -- out is 0 bytes, 0 lines. TOTAL LOSS.
  (b) `cmd > out 2>&1`               -- out is 3692 bytes, 200 lines. FULL partial output.
  (c) `cmd 2>&1 | head -150 > out`   -- out is 2742 bytes, 150 lines. Output SURVIVED.
  (d) `cmd 2>&1 | cat > out`         -- out is 3692 bytes, 200 lines. Output SURVIVED IN FULL.

The pipe is not the mechanism. `cat` through a pipe preserved everything and `head -N` preserved
everything it had taken. The mechanism is specific to `tail -N`: it cannot know which lines are
the LAST N until the stream ends, so by its own semantics it emits nothing before EOF, and a kill
before EOF yields nothing at all. The rule to write is therefore a POSITIVE property, not a
blocklist: the capture must be one that writes incrementally and does not require end-of-stream,
for which a direct redirect to a file is the simple guaranteed form. Name `tail -N` as the
concrete violating instance WITH its mechanism, so a reader does not generalize to every pipe and
go looking for pipes to remove elsewhere.

A SECOND, INDEPENDENT DEFECT OF THE PIPE FORM, ALSO MEASURED. The pipeline form destroys the
`exit 124` discrimination that `external-process-wait.md` Rule 1 step (3) depends on. Measured on
the same writer, reproducibly across runs:

  `timeout 3 cmd 2>&1 | tail -150 > out`  -- the caller's `$?` is 143, PIPESTATUS is (124, 143)
  `timeout 3 cmd > out 2>&1`              -- the caller's `$?` is 124

A pipeline's exit status is its LAST command's, so the `124` that step (3) tells the caller to
read as "the bound fired, re-check state rather than reading this as a failure of the command's
subject" is not what `$?` reports; the caller sees 143 and has lost the distinction unless they
reach into `PIPESTATUS[0]`. This is worth stating because it means the pipe form degrades the
bounded-wait contract in two places at once, not just diagnostics.

=== SITING: THREE FILES, AND WHY THE THIRD IS THE ONE THAT NAMES THE GATE ===

Measured by reading the store, the generic-540 prescription the change request describes is NOT in
either pattern file in the form the request implies. Precisely:

  - `context/patterns/bounded-build-waiter.md` Rule 1 owns the local sizing rule ("Size `N` to the
    command's expected run time"). The under-load sizing input belongs HERE. Its
    `## The Canonical Idiom` section owns the `cmd >log 2>&1 & pid=$!` form; the output-capture
    condition belongs HERE, as the stated rationale for a redirect the idiom already uses.
  - `context/patterns/external-process-wait.md` carries the `540`-versus-`600` arithmetic, but its
    `timeout 540` is a `gh run watch` example and the file states explicitly that it covers "the
    case where there is no local writer to probe." A local gate run is not its case. DO NOT edit
    it; its Rule 1 sub-case 3b already points at the bounded-waiter file by name and so inherits
    whatever this record lands. This matches the standing ruling in the sibling record on this
    file family that `external-process-wait.md` carries no restatement.
  - `context/contracts/batch-gate-stage.md` is the file that actually prescribes a bound for THIS
    process. Its `## The Executable Stage Body` step 2 directs the complete `verify-deploy.sh`
    gate set -- run by `scripts/orchestrate-batch-gate.sh`, whose own header states it "Runs the
    complete verify-deploy.sh gate set EXACTLY ONCE for the whole batch" -- to be invoked via "a
    captured PID, a `kill -0` liveness loop, an outer `timeout 540` inside a single Bash tool call
    whose own `timeout` parameter is raised to `600000`."

That last prescription is the sharpest finding in this record and the reason it names a specific
file rather than only amending generic prose. It hard-codes BOTH a 540 bound AND "a single Bash
tool call" for the heaviest gate in the system, at the one site where that gate runs under
maximum batch concurrency -- exactly the conditions under which 540 was measured insufficient and
exactly where the Sizing section calls for a SEQUENCE rather than a single call. Note the
prescription is not flatly wrong: it is correct for a solo-ish run that fits, and under-specified
for the loaded run it will routinely meet. Research should decide whether the fix is to replace
"a single Bash tool call" with the sequence form by reference, or to state the load condition and
let the Sizing section's existing 3a/3b split route it. Do not resolve that by guessing here.

=== HARD SCOPE BOUNDARY: DO NOT TOUCH THE GENERATED-COPY CONTRACT BULLET ===

`bounded-build-waiter.md`'s `## Canonical Agent-Contract Bullet (Generated-Copy Source)` section
is the single authoritative source for a MUST / MUST NOT bullet pair whose MUST half names "a
captured `pid=$!`, a `kill -0` liveness loop, and an outer `timeout N`". MEASURED: the binding
string `bounded-build-waiter.md's canonical idiom VERBATIM` appears in 28 files across the
extensions tree, and `lint-agent-contracts.sh` Check H keeps every copy byte-identical by
comparing against this file. Verify with a grep for that literal string across the source store.

Both conditions in this record are plainly tempting additions to that bullet -- it already names
"an outer `timeout N`" (which this record says how to size) and it is the text agents actually
read. DO NOT ADD EITHER. Doing so converts a two-file prose change into a synchronized edit across
every carrier, gated by a blocking lint. The bullet already binds its carriers to the canonical
idiom VERBATIM and so already inherits whatever the idiom and Rule 1 say. If research concludes
the bullet genuinely must change, RAISE IT rather than executing a multi-file edit under a record
scoped and sized as a guidance change.

=== RELATIONSHIP TO THE THREE OPEN RECORDS ON THESE FILES ===

A backlog audit run at creation time returned `superset-of-open` against
`bounded_waiter_detach_form_pid_fidelity` (mechanical class `superset`, the highest semantic score
of any corpus match) and `duplicate-of-open` against `bounded_waiter_lint_beyond_rule_two` and
`bounded_block_edit_index_and_assert`. The matcher never decides duplication, so those verdicts
are a shortlist, and the ruling is recorded here rather than left implicit:

  - `bounded_waiter_detach_form_pid_fidelity` is COMPLEMENTARY, not overlapping. Its subject is
    launch-side PID fidelity -- whether the detach form's `$!` is the writer process itself -- and
    it says nothing about bound duration or output capture. This record says nothing about which
    detach form to use. They meet only in that both amend the same file's rules, and in one
    genuine adjacency worth stating once: this record's reframe pushes callers of the heaviest gate
    TOWARD the detached form, which is precisely the form whose PID fidelity that record governs.
    The two are mutually reinforcing and neither subsumes the other.
  - `bounded_waiter_lint_beyond_rule_two` is a MECHANICAL-COVERAGE record (a hook plus its tests)
    that touches this file only to record which shapes are not detectable. No prose contention.
  - `bounded_block_edit_index_and_assert` shares only `index-entries.json`.

DEPENDENCY EDGE, AND WHY AN EDGE RATHER THAN AN EXCLUSION. Those three already form a chain
(`bounded_block_edit_index_and_assert` -> `bounded_waiter_detach_form_pid_fidelity` ->
`bounded_waiter_lint_beyond_rule_two`, itself behind a completed record on `jq` reserialization of
JSON record files). This record's edits land in `bounded-build-waiter.md`, claimed by two links of
that chain, and in `index-entries.json`, claimed by a third. Per this repository's batching
discipline, shared file territory is serialized by an explicit edge rather than excluded, so this
record depends on `bounded_waiter_lint_beyond_rule_two` as the chain's current tail, extending it
to four rather than racing a fourth writer into the same two files. There is one substantive
reason beyond territory: the detach-form record's own folded-in addition edits
`### Sizing a Wait Near the Per-Call Ceiling`, the same subsection this record's 3a/3b reasoning
turns on, so landing after it means amending settled text rather than colliding in it.

=== SOURCE-STORE BOUNDARY ===

`.claude/**` is a gitignored, regenerated deploy artifact; a hand edit there is wiped by the next
regeneration and will appear to succeed while having no lasting effect. The owning extension is
`core`. RE-DERIVE the store rather than trusting this note -- `source_dir` lives per-extension at
`.extensions.core.source_dir`, not as a top-level key, so a top-level lookup returns null and must
not be read as the key being absent:
  jq -r '.extensions.core.source_dir' .claude-extensions.json
It currently yields `/home/benjamin/.config/nvim/agent-system/extensions/core`, so every edit
target is `agent-system/extensions/core/**` and never a deployed `.claude/**` path, per
`rules/source-store-deploy-boundary.md`. Redeploy afterwards via
`bash .claude/scripts/deploy-headless.sh` and confirm `RESULT=landed_verify_clean`.

=== CROSS-REPO SITING NOTE -- A KNOWN AND ACCEPTED CONDITION ===

This record is filed in the BimodalLogic task space while its edit target resolves only under
`/home/benjamin/.config/nvim/`. That is the same deliberate, previously approved condition carried
by its three sibling records on these files, and it is load-bearing here: a dependency edge cannot
span two repositories' task spaces, so filing this record anywhere else would silently drop the
serialization that keeps four writers out of one file. A migrator should treat the siting as a
deliberate choice, not an authoring slip. Three records in the source-store repository's own task
space bear on this class and are named so a future reader finds them without a search:
`migrate_mis_sited_agent_system_tasks`, `cross_repo_source_store_gate_blindness`, and
`agent_system_task_siting_and_target_root`.

=== AN EDITING HAZARD THE IMPLEMENTER WILL VERY LIKELY HIT ===

`hooks/validate-bounded-waiter.sh` is a PreToolUse hook that blocks a command whose text supplies
three legs at once (a loop keyword, a delay call, and a process-name-matching liveness test). It
matches raw command TEXT, heredoc payloads included, so writing prose ABOUT the forbidden shape
can itself be blocked -- the sibling record on this file family documents exactly that happening
while its own description was being written via a heredoc. Reach for a non-Bash file-writing tool
for these edits rather than concluding the edit is malformed. This is a known false-positive class
and is NOT part of this record's deliverable.

=== DELIVERABLE HYGIENE ===

Every edited file lies outside `specs/**`, so its prose must carry no task-number references
(`rules/no-task-references-in-deliverables.md`) and no record-versioning language
(`rules/no-record-versioning-in-deliverables.md`). Durable anchors may be cited freely: the script
names (`verify-deploy.sh`, `orchestrate-batch-gate.sh`, `lint-agent-contracts.sh`), the shell
tokens (`tail`, `head`, `cat`, `>log 2>&1`, `$!`, `kill -0`, `timeout`, `PIPESTATUS`), the rule
numbers, the sub-case labels `3a`/`3b`, and the section headings of the edited files. The
originating task number, the issue entry_id, the specific byte and line counts from the capture
measurement, and the observed concurrent-invocation count may NOT appear in the guidance prose --
they live in this record only. State each condition as what a caller does and what the shell does,
never as a narration of a past run.

=== ACCEPTANCE ===

(1) `bounded-build-waiter.md` Rule 1 states that the sizing input for `N` is the writer's measured
    worst case under the concurrent load the job will actually meet, not its solo expected
    runtime, and that concurrent agent load is the normal case in a batch orchestration.
(2) It states that when that figure approaches or exceeds the ceiling the job is sub-case 3b and
    takes the `### Sizing a Wait Near the Per-Call Ceiling` sequence form -- never a larger inner
    bound. The existing 3a/3b split remains the sole arbiter of when the sequence form is
    warranted, and NO new numeric threshold is introduced anywhere.
(3) The guidance states the foreground-versus-detached consequence once: a foreground bound kills
    the subject, a detached bound ends only the waiting and leaves the log intact.
(4) `## The Canonical Idiom` states the output-capture condition as a positive property -- the
    capture must write incrementally and must not require end-of-stream -- with a direct redirect
    named as the guaranteed form, and `tail -N` named as the concrete violating instance WITH its
    mechanism (it cannot know the last N lines before EOF). It does NOT state or imply that pipes
    generally buffer or that piping is generally forbidden.
(5) The `exit 124` consequence is stated: a pipeline's status is its last command's, so the
    pipe form costs the caller step (3)'s `124` discrimination.
(6) `batch-gate-stage.md`'s complete-gate-set prescription no longer directs a bound and a single
    call that the loaded case is measured to exceed; whichever resolution research chose is
    recorded with its reason.
(7) `external-process-wait.md` is unedited and carries no restatement of either condition.
(8) The `## Canonical Agent-Contract Bullet (Generated-Copy Source)` section is byte-identical to
    its current text, every carrier copy is untouched, and `lint-agent-contracts.sh` Check H still
    passes.
(9) `index-entries.json` reflects the landed files: `line_count` for every file whose length
    changed agrees with the file as landed, and the file remains valid JSON parseable by `jq`.
(10) The guidance carries no task-number references, no record-versioning language, and none of
     the measured counts named under DELIVERABLE HYGIENE.
(11) `bash .claude/scripts/deploy-headless.sh` reports `RESULT=landed_verify_clean` afterwards.

=== PROVENANCE ===

Raised during orchestration of the Lean plan-gate-collision authoring-guidance record and approved
at the orchestrate-lead level as an agent-system change request, dispatched through
/orchestrate's conclusion stage agent-system channel in session `sess_1794089411_892cf6`. The
originating entry is `specs/785_lean_plan_gate_collision_authoring_guidance/issues.jsonl`,
entry_id `iss_1794090161774_0yd94u` (class `gate-collision`, severity minor, phase implement,
dispatch_seq 16). The four-form capture measurement and the `PIPESTATUS` measurement in this
record were performed fresh during task creation; the originating run measured only the failing
form.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #892 (project_name `bounded_waiter_load_sizing_and_output_capture`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.

---

### 559. Stop one low-specificity shared path from producing duplicate-of-open, and settle Component 7 under /orchestrate
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 492

**Description**: META TASK. TWO changes to the task-creation pipeline, ONE record, because both are consumed by
the same Component 4b/Component 7 confirmation surface and both edit the same two source files:
item 1 is a mechanical tuning of the duplicate predicate, item 2 is the contract clause that
says what the confirmation gate means when no human is in the loop.

EDIT TARGET, binding. Per rules/source-store-deploy-boundary.md this repository's `.claude/`
tree is a gitignored, disposable deploy artifact regenerated from a source store; a
hand-authored file landing under `.claude/**` is silently wiped by the next regeneration -- the
edit appears to succeed and has no lasting effect. Make every edit under the source store at the
path mirroring the deployed one. RE-DERIVE the store rather than trusting this note, but know
what re-derivation currently yields: `source_dir` lives PER-EXTENSION at
`.extensions.<name>.source_dir` in `<project-root>/.claude-extensions.json`, NOT as a top-level
key. A top-level `jq -r '.source_dir'` returns null and must NOT be read as the key being absent.
Re-derive with:

  jq -r '.extensions.core.source_dir' .claude-extensions.json

which currently yields `/home/benjamin/.config/nvim/agent-system/extensions/core`, so the edit
targets are `agent-system/extensions/core/scripts/audit-task-proposals.sh`,
`agent-system/extensions/core/context/patterns/backlog-reconciliation.md`,
`agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md`, and
`agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh`.

=== ITEM 1 -- ONE LOW-SPECIFICITY SHARED PATH MUST NOT ALONE PRODUCE duplicate-of-open ===

MEASURED. During a multi-task creation attempt, `audit-task-proposals.sh` returned a
`duplicate-of-open` verdict for a proposal named `oriented_forest_saturation` against open task
869 (`open_modal_invariance_ray_agreement_lifting`) on `mechanical_class: overlap`,
`semantic_score: 0.43`, `shared_paths: ["FormalSystem/Semantics/README.md"]`. Inspection showed
the two are unrelated in content: 869 is open-future/open-past modal invariance along ray
agreement; the proposal was an oriented-forest Saturation lemma. The entire overlap was ONE
shared catch-all README. Disposition at the time: the proposal's declared `file_scope` was
narrowed by hand to drop `FormalSystem/Semantics/README.md`, keeping only
`FormalSystem/Semantics/TaskFrame.lean`, rather than auto-applying a fold or adding a spurious
dependency edge between unrelated records. That manual narrowing is the defect's cost: it
distorts a record's declared scope to satisfy the matcher.

RE-REPRODUCED WHILE THIS RECORD WAS BEING FILED, and this is the strongest available evidence
that the predicate is miscalibrated rather than merely unlucky. An audit of this very proposal
against the live backlog returned `duplicate-of-open` against SIX open records -- 827, 785, 822,
834, plus others -- every one of them with `mechanical_class: "none"` and `shared_paths: []`,
i.e. NO file overlap at all, on semantic scores between 0.41 and 0.48. A verdict named
"duplicate" is being emitted for records that share literally nothing mechanically and that a
reader can confirm in one glance are unrelated. The full audit document is committed as this
record's evidence; re-derive it, do not trust this summary.

WHAT THE SCRIPT ALREADY SAYS ABOUT ITSELF, and why that is not a defence. The script's own
header states plainly that Pass 2 is "a recall-biased, over-inclusive SHORTLIST" and that "THE
SCRIPT NEVER DECIDES DUPLICATION" -- a Pass-2-only verdict is "this script's own best-effort
disposition at its stated threshold", not a certified fact. That posture is correct and must be
PRESERVED: the fix is not to start suppressing records, which the header explicitly forbids. The
problem is the LABEL, not the recall. Emitting the word `duplicate-of-open` for a zero-shared-path,
0.41-semantic-score pair spends the caller's attention and, worse, trains a caller to dismiss the
verdict vocabulary wholesale -- which is precisely how a real duplicate gets filed.

DESIGN QUESTION THE RESEARCH PHASE MUST SETTLE, not a decision this record makes. Candidate
shapes, to be weighed against `context/patterns/backlog-reconciliation.md`'s False-Negative
Posture and D5 (read that document first; it owns the vocabulary and the rationale for every
existing choice):
  (a) require mechanical corroboration -- a non-`none`, non-`scope-blind` mechanical_class --
      before the `duplicate-of-open` label may be used, demoting the uncorroborated cases to a
      weaker existing verdict (`overlaps-open`) or to a new shortlist-only label;
  (b) weight a shared path by its specificity, so a catch-all (`README.md`, `index.json`,
      `manifest.json`, a directory-level entry) counts for less than a leaf source file, with
      a single low-specificity path alone insufficient for `duplicate-of-open`;
  (c) raise the semantic threshold for the uncorroborated case only, leaving the corroborated
      case where it is.
Whichever is chosen, the chosen rule belongs in `backlog-reconciliation.md` alongside the
vocabulary it constrains, and gets a regression case in
`scripts/tests/test-audit-task-proposals.sh`. NO SUPPRESSION: every corpus record must still
appear in the output with SOME verdict, per the script's standing no-suppression guarantee.

=== ITEM 2 -- COMPONENT 7 UNDER AN /orchestrate DISPATCH ===

MEASURED CONTRACT AMBIGUITY, resolved once by hand and not written down. The Multi-Task Creation
Standard's Component 7 requires foreground user confirmation before tasks are filed. Inside an
`/orchestrate` dispatch there is no foreground user to confirm, and the dispatched task's own
description can itself pre-authorize the filing (the observed wording: "file the implementation
as its own task"). The two requirements collide, and the standard is silent on the collision.

HOW IT WAS RESOLVED IN PRACTICE, which is the candidate the standard should either adopt or
explicitly reject: the dispatch treated the task description's own pre-authorization as
standing in for the Component 7 prompt, kept the full Component 4b audit evidence intact, and
RENDERED the Component 7 confirmation table into the task summary as a durable record instead
of prompting with it. The deviation was stated as an assumption in the plan's Risks table rather
than applied silently.

WHAT THIS RECORD OWES. State the resolution in
`docs/reference/standards/multi-task-creation-standard.md`'s Component 7 section: who may
pre-authorize, what artifact the confirmation table must be written into when it is not
prompted, and -- the part the hand-resolution did not settle -- whether a pre-authorization must
be explicit in the dispatched task's description or whether the `/orchestrate` context alone
suffices. Note that `meta-builder-agent` cannot call `AskUserQuestion` at all (it is withheld
from dispatched subagents), so Component 7 is ALREADY relocated upstream to `skill-meta`'s
pre-delegation stage for the `/meta` path; the clause must be consistent with that existing
relocation rather than contradict it.

=== PROVENANCE ===

Item 1: issue-log entry iss_1793896439283_Vm6ITF in
specs/865_tm_plus_lc_axiomatization_and_automaton_obstruction/issues.jsonl.
Item 2: issue-log entry iss_1793894998996_z69HrN in the same log.
Read both `what_happened` fields before planning; they are the primary record and this
description is a compression of them.

=== ORDERING ===

Depends on the open record that owns the `--audit-verdict` argv overflow
(`state_write_audit_verdict_argv_overflow`). That record's declared scope already includes
`scripts/audit-task-proposals.sh`, `context/patterns/backlog-reconciliation.md` and
`scripts/tests/test-audit-task-proposals.sh` -- three of this record's four paths -- and a live
audit of this proposal returned `duplicate-of-open` against it on `mechanical_class: overlap`
for exactly those three. The overlap is real and the two must not run concurrently. Sequence
them: the argv fix lands first (it changes how the verdict document reaches the gate), then this
record's predicate tuning (which changes what that document contains).

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #883 (project_name `backlog_audit_duplicate_predicate_component7`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 2 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
DEPENDENCY EDGES (procedure step 8): dropped edge(s) on source-repository task(s) 858 -- each referent is completed, archived, or stays behind, so the edge cannot be expressed in this
repository numbering space and is recorded here as provenance.

---

### 556. Fix validate-handoff.sh crash-as-false-negative and settle the canonical blockers shape
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [556_validate_handoff_crash_and_blockers_shape/reports/01_validator_crash_and_blockers_shape.md]
- **Plan**: [556_validate_handoff_crash_and_blockers_shape/plans/01_validator_crash_and_blockers_shape.md]
- **Summary**: [556_validate_handoff_crash_and_blockers_shape/summaries/01_validator_crash_and_blockers_shape-summary.md]

**Description**: META TASK. Fix a validator that reports a well-formed handoff as invalid, and settle the
canonical `blockers` shape that three different authorities currently disagree about.

=== MEASURED SYMPTOM, RE-DERIVABLE ===

During cycle 2 postflight of the ladder-realization work, `orchestrate-cycle-postflight.sh` ran
`validate-handoff.sh` against that task's `.orchestrator-handoff.json`. The validator printed
eleven consecutive `[PASS]` lines and not one `[FAIL]`, then postflight emitted:
  ERROR: HANDOFF VALIDATION FAILED - <file> fails validate-handoff.sh's required-field checks
Reproduce (read-only):
  bash .claude/scripts/validate-handoff.sh specs/761_ladder_realization_theorem/.orchestrator-handoff.json; echo "EXIT=$?"
Observed: EXIT=5, and the output STOPS after "Blockers array present with 3 entry(s)" - the
"All blockers have required fields" line, the Validation Summary block, and the final verdict
line are all absent. The validator never reaches its own summary.

=== ROOT CAUSE, PINNED - NOT A HYPOTHESIS ===

`validate-handoff.sh` sets `set -euo pipefail`. Its Check 7 block, having confirmed a non-empty
`blockers` array, loops over the entries probing each as an OBJECT:
  has_phase=$(jq -r ".blockers[$i].phase // \"__MISSING__\"" "$HANDOFF_FILE" 2>/dev/null)
In the observed handoff the `blockers` entries are STRINGS, not objects. Indexing a string with
`.phase` is a jq runtime error ("Cannot index string with ..."), jq exits 5, `2>/dev/null`
discards the message, and under `set -e` the failed command substitution terminates the script
immediately with that exit 5. Confirm the per-entry failure directly:
  jq -r '.blockers[0].phase' specs/761_ladder_realization_theorem/.orchestrator-handoff.json; echo "EXIT=$?"
Note that 5 is not a documented exit code: the script's own header documents only 0 (valid),
1 (invalid) and 3 (file not found). The script therefore has an undocumented crash exit that is
indistinguishable, to any caller testing `-ne 0`, from a legitimate validation failure.

=== WHY THE CONSEQUENCE IS WORSE THAN A WRONG MESSAGE ===

The postflight call site treats any non-zero exit as a required-field failure, then tries to name
the failing fields by parsing `^\[FAIL\]` lines out of the captured output. A crash produces no
FAIL lines, so that parse yields an empty list and the `--extra-detail-json` flag is omitted by
the call site's own never-guess rule. The result is a HANDOFF_VALIDATION_FAILED system defect
raised against a handoff that is in fact well-formed, carrying no evidence of what failed,
because nothing did. A defect channel that reports healthy inputs as defective erodes trust in
every other entry it carries; this one firing is enough to warrant the fix.

=== THE REAL DISAGREEMENT: WHAT SHAPE IS `blockers`? ===

Settle this FIRST; it decides which side of the fix is the non-conforming one. Three authorities
disagree, measured:
  (a) `context/schemas/orchestrator-handoff-schema.json` - `blockers.items` is `type: "object"`
      with `required: ["phase", "target"]`, plus optional `verbatim_goal`, `what_was_tried`,
      `why_it_failed`. Its own description calls this "Canonical wrap-up/hard-mode blocker shape".
  (b) `extensions/lean/agents/lean-implementation-hard-agent.md` - instructs, in prose: "On
      `partial` or `blocked`: populate `blockers` with verbatim goal text from plan checklist."
      Followed literally, that yields an array of STRINGS, which is what the live handoff holds.
  (c) `validate-handoff.sh` Check 7 - probes `.phase`/`.target` unguarded, i.e. assumes (a) and
      crashes rather than failing on (b).
So the writer's instruction and the schema contradict each other, and the validator cannot survive
the contradiction. Do not resolve this by guarding the validator alone: that would leave a writer
producing data its own schema rejects, silently. Decide which shape is canonical, then conform the
other two sides to it, and say in the plan which authority was chosen and why.

A fourth data point to weigh, because it cuts against (b): the open record
`postflight_detail_free_blocking_partial_issue_entry` (task 770) asserts as measured fact that
"the live returns carry `{phase, target, verbatim_goal, what_was_tried, why_it_failed}`" and that
jq's `join` on them errors. Both that record and this one observed a jq exit 5 on `blockers`, from
OPPOSITE shape assumptions - which means the shape varies across writers or across time. Establish
the actual distribution before ruling; a ruling that explains only one of the two observations is
incomplete. Check the object-shaped and string-shaped producers separately rather than assuming one
global shape.

=== STRUCTURAL HARDENING, IN SCOPE ===

Independently of the shape ruling: an unguarded `jq` under `set -euo pipefail` with `2>/dev/null`
converts any data-shape surprise into a silent, undocumented, non-zero exit with no diagnostic.
Make the validator detect a shape it cannot probe and report it as a real `[FAIL]` line with a
documented exit code, so the summary block is always reached and callers can distinguish
"invalid handoff" from "validator crashed". Removing or redirecting the error-swallowing
`2>/dev/null` on these probes is in scope and is the reason this was invisible.

=== TERRITORY - DO NOT TAKE THESE FILES ===

`orchestrate-cycle-postflight.sh` is claimed by three open records (tasks 770, 823 and 842) and
`system-defect-record.sh` by task 842. This record deliberately declares NEITHER, and confines
itself to the validator, the schema and the lean hard agent's instruction. If the fix turns out to
require changing how the call site interprets the validator's exit status - a reasonable outcome,
since distinguishing crash from failure is only useful if the caller acts on it - add a dependency
edge with `update-task-status.sh --depends-on-add` rather than editing a file another record owns.
Recommended sequencing to raise at plan time: this record's shape ruling is load-bearing for task
770, whose fix renders blocker entries into prose on the assumption they are objects. Settle the
shape here first, or fold the two together deliberately.

=== EDIT TARGET, BINDING ===

Per `rules/source-store-deploy-boundary.md` this repository's `.claude/` tree is a gitignored,
disposable deploy artifact regenerated from a source store; a file hand-authored under `.claude/**`
is silently wiped by the next regeneration and the edit will appear to succeed while having no
lasting effect. Edit under the source store at the mirroring path. Re-derive it rather than
trusting this note - `source_dir` lives PER EXTENSION, not at top level:
  jq -r '.extensions.core.source_dir' .claude-extensions.json
  jq -r '.extensions.lean.source_dir' .claude-extensions.json
A top-level `jq -r '.source_dir'` returns null; that is the key being nested, not absent. Reading
of this record's creation: `/home/benjamin/.config/nvim/agent-system/extensions/{core,lean}`.
After editing, redeploy with `bash .claude/scripts/deploy-headless.sh` and confirm the result is
a clean verify. Stage narrowly: explicit file lists only, never a directory or glob pathspec.

=== ACCEPTANCE ===

- The reproduction command above exits 0 with the Validation Summary block present, OR exits with
  a documented code after printing at least one `[FAIL]` line naming the real problem. A silent
  non-zero with only PASS lines is the defect and must not survive.
- Extend the validator's test coverage (do not replace existing cases) with one string-shaped
  `blockers` fixture and one object-shaped fixture, and show the string-shaped case fails against
  the unmodified script.
- The shape ruling is recorded in the plan with its chosen authority, and whichever of the schema
  or the lean hard agent instruction is non-conforming is actually amended - not left to drift.
- The validator's header exit-code list matches its real exit paths.

=== DELIVERABLE HYGIENE ===

Every edited file is outside `specs/**`, so its prose must carry no task-number references
(`rules/no-task-references-in-deliverables.md`) and no record-versioning language
(`rules/no-record-versioning-in-deliverables.md`). Cite durable anchors - file names, function
names, check names, field names, flag names - only.

=== PROVENANCE ===

Observed live in session `sess_1793823065_4dcf25`, cycle 2 of task 761, and approved at the
orchestrate-lead level as an agent-system change request. The run's detected-defect entry carries
defect_class HANDOFF_VALIDATION_FAILED, detecting_site
`skill-orchestrate/SKILL.md:cycle-postflight-handoff-validation`. The mathematical work of the
originating task closed green (full `lake build` exit 0, sorry 0, five repo gates passing); this
is a fault in the agent system, not in that work.


=== CANDIDATE DUPLICATE, NOT YET RULED (2026-11-04) ===

The source-store repository's open record #472 handoff_validator_crash_and_defect_record_gap
addresses the same validate-handoff.sh crash as this record. #472 is 15,791 characters against this
record's 8,752 and carries a second half this record does not (the defect recorder refusing every
consumer-repo attribution). This record's own promise to settle the canonical blockers shape may or
may not fall inside #472's scope, and neither record cites an entry_id, so there is no provenance
shortcut. RULING THIS PAIR REQUIRES READING BOTH IN FULL -- it was deliberately left undecided
rather than guessed from the titles. The identifier #472 is a number in THAT repository's task space
and does not resolve here.


=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #857 (project_name `validate_handoff_crash_and_blockers_shape`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3): no iss_* ids cited; nothing to re-point.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.


=== THIRD OBSERVED blockers ELEMENT SHAPE (appended) ===

This record's "THE REAL DISAGREEMENT" section measures two shapes: the schema's {phase, target, ...} object, and the bare string the lean hard agent's prose yields. A THIRD live shape has now been observed, distinct from both: {description, resolution}, written by a core implementation agent.

docs/architecture/handoff-schema.md retires the {description, phase, severity} shape and reads .description on exactly one labelled recovery path (orchestrate-cycle-postflight.sh's partial-outcome renderer, which prefixes it "[retired {description} shape, no target]" -- that prefix was observed verbatim in the resulting issue-log entry). The resolution key appears in NO schema at all, and in the observed case it carried a complete, correct mechanical re-check procedure for discharging the blocker -- written into a field with zero readers.

This record's own description asks that the actual shape distribution be established before ruling; this is a third data point it did not have, and it strengthens the case that the distribution varies by WRITER rather than over time. Session sess_1795662456_de6235, 2026-11-26.

---

### 553. Name the typst-sync gate as the cause when git-commit-scoped.sh reports a refused commit
- **Effort**: low
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 536, Task 548

**Description**: META TASK. ONE defect, ONE record: when `git-commit-scoped.sh`'s commit attempt is refused by
this repository's typst-sync pre-commit gate, the script's own caller-facing verdict misnames the
cause as the V8 silent-staging-drop defect and calls the refusal "non-blocking", naming neither
the gate that refused nor the remedy that clears it. The deliverable is the DIAGNOSTIC MESSAGE
ONLY.

EDIT TARGET, binding. Per `rules/source-store-deploy-boundary.md` this repository's `.claude/`
tree is a gitignored, disposable deploy artifact regenerated from a source store; a hand-authored
file landing under `.claude/**` is silently wiped by the next regeneration -- the edit appears to
succeed and has no lasting effect. Make every edit under the source store at the path mirroring
the deployed `.claude/scripts/git-commit-scoped.sh`. RE-DERIVE the store rather than trusting
this note, but know what re-derivation currently yields: `source_dir` lives PER-EXTENSION at
`.extensions.<name>.source_dir` in `<project-root>/.claude-extensions.json`, not as a top-level
key. A top-level `jq -r '.source_dir'` returns null and must NOT be read as the key being
absent. Re-derive with:

  jq -r '.extensions.core.source_dir' .claude-extensions.json

which currently yields `/home/benjamin/.config/nvim/agent-system/extensions/core`, so the edit
target is `agent-system/extensions/core/scripts/git-commit-scoped.sh`. The owning extension is
`core`, not `typst` and not `lean`: the file to change is the commit wrapper, not the gate. If
`source_dir` is absent or its path does not exist when this task runs, record that as an
observation of its own rather than silently hand-authoring under `.claude/**`.

=== THE DEFECT AS OBSERVED ===

MEASURED {task 838, entry_id iss_1793728724405_1fBgOG} (class `gate collision`, severity
`costly`, resolution open). A commit touching `FormalSystem/**/*.lean` is refused by the
typst-sync pre-commit gate unless the same commit also carries a regenerated
`typst/generated/status.typ`, whose theorem and line counts are derived from the Lean tree.
`git-commit-scoped.sh` surfaced this as a "PARTIAL commit" report rather than naming the gate as
the cause.

COST, which is why this is filed rather than absorbed. It recurred at EVERY phase of that
implementation run, and each recurrence cost a diagnosis cycle -- the operator had to re-derive
the same cause from the same misleading text repeatedly. One recurrence additionally provoked a
reproduction probe that committed `README.md` under the placeholder message `x` (commit
`947dd9e8d`); the amend that would have folded it into the phase commit was refused by the
history-rewrite guard because a concurrent writer was live, so that commit remains in history.
That stray commit is a consequence of the misdiagnosis, not a separate defect, and it is NOT in
scope here: do not attempt to rewrite history to remove it.

THE REMEDY THAT ACTUALLY WORKED, each time, and the text the new message must carry:

  bash scripts/typst-sync-check.sh --fix
  # then add typst/generated/status.typ to the commit pathspec

=== MECHANISM -- VERIFIED BY SOURCE READING, NOT YET REPRODUCED END-TO-END ===

The following is a reading of the deployed script at the time this record was written. Confirm it
against the source store before acting, and confirm the end-to-end shape by actually driving a
refusal; the claims below are code-path reasoning plus the measured symptom, not a reproduction.

(1) `commit_output=$(git commit -m "$full_message" -- "${pathspecs[@]}" 2>&1)` captures the
    hook's stderr, and `echo "$commit_output"` later emits it on STDOUT. The gate's own text is
    therefore present but buried mid-stream, below the script's own authoritative-sounding
    stderr lines.

(2) The V8 post-commit integrity gate runs UNCONDITIONALLY, regardless of `commit_exit` -- its
    own header comment says so. When the hook refuses, no commit is created, so every
    V8-snapshotted path compares as `absent from HEAD` (or as differing content), V8's mismatch
    array is non-empty, and it prints on stderr: "ERROR: git-commit-scoped.sh detected a PARTIAL
    commit -- one or more named positive pathspecs did not land in HEAD as intended (Verified
    Finding V8). This is the silent-staging-drop defect: ...". That attribution is WRONG for this
    shape. Nothing was silently dropped; a gate refused the whole commit.

(3) `if [ "$commit_exit" -ne 0 ]; then echo "NOTE: Nothing to commit or git commit failed
    (non-blocking)" >&2; fi` then characterizes a HARD gate refusal as non-blocking, which
    invites exactly the wrong response -- proceeding as though nothing is owed.

(4) THE EXIT CODE IS ALREADY CORRECT AND MUST NOT CHANGE. V8's dedicated `exit 5` is guarded by
    `[ "$commit_exit" -eq 0 ]`, so it does NOT fire on a refusal; the script falls through to
    `exit "$commit_exit"`, which is git's own nonzero code. The defect is PURELY TEXTUAL. A fix
    that alters exit codes has exceeded its scope.

WHERE THE GATE LIVES, as durable anchors the new message may name. `core.hooksPath` is
`.githooks`, so the gate is `.githooks/pre-commit`; it invokes
`scripts/typst-sync-check.sh --counts-only`, fires only when the staged set touches a `.lean`
path, and is blocking rather than auto-regenerating. Its own text already names the remedy
(`lake build && bash scripts/typst-sync-check.sh --fix && git add typst/generated/status.typ`).
The gate is NOT broken and must not be edited by this task -- the hook's diagnosis is correct; it
is the wrapper's verdict on top of it that is wrong.

=== THE DESIGN QUESTION TO SETTLE, NOT A PARSER TO PATCH ===

`git-commit-scoped.sh` is deployed into repositories that do not have a typst gate, so the fix
must NOT hard-code one repository's hook. Research must settle which of these the change is, and
say why:

  (a) Detect the refusal class generically -- a nonzero `commit_exit` whose `commit_output`
      indicates a pre-commit hook refusal rather than an empty diff -- and reframe BOTH the V8
      ERROR and the "non-blocking" NOTE for that shape, re-emitting the hook's own captured text
      as the authoritative cause instead of burying it. This generalizes to every hook in every
      deploy and names no repository-specific path in the script.
  (b) Additionally pattern-match the typst-sync gate specifically to name `--fix` and the
      `status.typ` pathspec in the wrapper's own words.

(a) is the structurally sound half and is likely sufficient on its own, since the hook already
prints the remedy and (a) promotes that text rather than paraphrasing it. Prefer (a); adopt (b)
only if research shows the hook's text does not in fact reach the caller, and if it does, keep
any repository-specific knowledge out of the script body. The minimum acceptable outcome is that
a reader of the script's output can tell a gate refusal from a staging drop WITHOUT re-reading
the script.

=== TERRITORY -- WHY THIS DEPENDS ON THE CONTINGENCY/CONTAINMENT RECORD ===

Open record #839 (`plan_contingency_file_scope_and_containment_drop`, not_started) already claims
`agent-system/extensions/core/scripts/git-commit-scoped.sh` AND
`agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh` in its `file_scope` --
both of this record's files. The two changes are INDEPENDENT in substance: #839 settles the V10
containment guard and the `plan-file-scope-harvest.sh` contract, which is a different code path
from the post-commit reporting block changed here. Neither subsumes the other and neither should
be closed as a duplicate of the other.

They are nonetheless the same file with no mechanism to serialize them, which `.claude/CLAUDE.md`'s
batching guardrail names as a reason to sequence rather than exclude. The edge runs #839 -> this
record, with #839 first, because #839 is the structural change that may itself move the reporting
block this record edits, and because #839 must settle a design question before its own code lands.
Applying the smaller message change on top of the settled structure is strictly cheaper than the
reverse. If #839 is abandoned or descoped away from `git-commit-scoped.sh`, this record becomes
independent and the edge may be dropped.

=== SCOPE BOUNDARY -- THREE THINGS DELIBERATELY EXCLUDED ===

(1) THE PLAN-AUTHORING HALF IS ALREADY OWNED ELSEWHERE. Open record #785
    (`lean_plan_gate_collision_authoring_guidance`, not_started) owns the gate-collision facts a
    Lean implementation plan must anticipate BEFORE a criterion is written -- including this
    exact typst-sync surface, its `--fix` remedy, and the pre-commit-versus-later-verification
    asymmetry. Its `file_scope` is entirely within the lean extension and does not overlap this
    record. DO NOT write plan-authoring guidance here and DO NOT duplicate #785. It is named as
    related context only: a reader who wants "how should a plan have avoided this" goes there,
    while this record answers only "what should the script have said when it happened".

(2) The stray `947dd9e8d` commit and the history-rewrite guard refusal described above are
    consequences, not deliverables. No history rewrite.

(3) Two further findings from the same run were considered for this channel and DELIBERATELY
    EXCLUDED by the user's choice. They are NOT in scope and no task is to be created for them:
    the Scope-Hypothesis inventory-consumer miscount, and the non-importable prototype file under
    `specs/**`.

=== DELIVERABLE HYGIENE ===

Every edited file lies outside `specs/**`, so its contents -- including any new message string --
must carry no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and
no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). The
script names (`typst-sync-check.sh`, `git-commit-scoped.sh`), the flag spellings
(`--counts-only`, `--fix`), the generated path `typst/generated/status.typ`, the hook path
`.githooks/pre-commit` and the existing finding labels (V6, V8, V10) are durable anchors and may
be cited freely. The originating task number, the issue entry_id, the adjacent record numbers
above and the `947dd9e8d` sha may NOT appear in the script or in any deliverable prose -- they
live in this record only.

=== ACCEPTANCE ===

(1) A pre-commit-hook refusal no longer produces the V8 "PARTIAL commit ... silent-staging-drop
    defect" ERROR as its cause attribution, and the V8 ERROR still fires unchanged for the shape
    it genuinely owns (a commit that WAS created and still dropped a named path).
(2) The "non-blocking" characterization no longer applies to a hard gate refusal.
(3) The hook's own text reaches the caller as the authoritative cause, not buried below the
    script's own stderr lines.
(4) The remedy is recoverable from the output without re-reading the script.
(5) No exit code changes: a hook refusal still exits with git's own nonzero code via
    `exit "$commit_exit"`, and the dedicated codes 4/5/6/7 keep their existing guards and
    precedence.
(6) No repository-specific hook knowledge is hard-coded into the script, or if any is, the
    research record states why (a) alone was insufficient.
(7) `scripts/tests/test-git-commit-scoped.sh` covers the refusal shape, asserting on the new text
    AND on the preserved exit code.
(8) The typst gate itself (`.githooks/pre-commit`, `scripts/typst-sync-check.sh`,
    `typst/generated/status.typ`) is unmodified.
(9) `bash .claude/scripts/deploy-headless.sh` reports `RESULT=landed_verify_clean` afterwards.

=== PROVENANCE ===

Raised during orchestration of the two-sided open-core pin-free pigeonhole record (task 838) and
approved at the orchestrate-lead level as an agent-system change request, dispatched through the
conclusion stage's agent-system channel. Originating entry:
`specs/838_two_sided_open_core_pin_free_pigeonhole/issues.jsonl`, entry_id
`iss_1793728724405_1fBgOG`. The user was shown this finding with its citation, together with the
two findings listed as excluded above, and chose this one alone for this channel.

CROSS-REPO SITING NOTE. This record is filed in the BimodalLogic task space while its edit target
resolves only under `/home/benjamin/.config/nvim/`. That mismatch is the same deliberate,
previously-approved condition #785 carries and documents at length: the record sits beside the run
that measured it. A migrator should treat it as a deliberate choice rather than an authoring slip,
and should read #785's own cross-repo siting note for the three adjacent source-store records that
bear on it. No dependency edge can express that coordination, because those records live in a
different repository's task space.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #845 (project_name `git_commit_scoped_gate_refusal_diagnostic`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
PARENT: source-repository parent #838 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

---

### 552. Extend the bounded-waiter lint beyond Rule 2 to the backgrounded-and-blocked shape that stranded two dispatches
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 506, Task 542

**Description**: Give the bounded-waiter discipline mechanical coverage of the shape that actually stranded two
dispatches, instead of leaving a blocking gate on the one rule that was not broken.

ORIGIN. Recorded as context rather than as a numbered observation in the change request that
/orchestrate's conclusion stage handed the meta builder for session `sess_1793665477_08dde0`:
"two implementation dispatches in this run stranded themselves by backgrounding a command and then
blocking on a completion notification whose waiter had already died; both needed an out-of-band
resume."

EDIT TARGET, binding. Per rules/source-store-deploy-boundary.md this repository's `.claude/`
tree is a gitignored, disposable deploy artifact regenerated from a source store; a hand-authored
file landing under `.claude/**` is silently wiped by the next regeneration. Make every edit under
the source store at the mirroring path. RE-DERIVE the store rather than trusting this note, but
know what re-derivation currently yields: the rule says to read `source_dir` from
`<project-root>/.claude-extensions.json`, and that file DOES carry it -- per-extension, at
`.extensions.<name>.source_dir`, not as a top-level key. All seven loaded extensions (core, lean,
formal, typst, memory, literature, filetypes) resolve to
`/home/benjamin/.config/nvim/agent-system/extensions/<name>`, so the store root is
`/home/benjamin/.config/nvim/agent-system` and resolution works exactly as the rule documents.
Re-derive the path for the extension you are editing with:
  jq -r '.extensions.core.source_dir' .claude-extensions.json
A top-level `jq -r '.source_dir'` returns null and must not be read as the key being absent; that
mistake is what produced an earlier claim of a missing key. If `source_dir` is
still absent when this task runs, record that as an observation of its own rather than silently
hand-authoring under `.claude/**`.

THIS IS NOT A GUIDANCE GAP. `extensions/core/context/patterns/bounded-build-waiter.md` already
states every rule the strand broke: Rule 1 (wrap the wait in `timeout N` so the waiter cannot
outlive its writer), Rule 3 (a dead writer ends the wait immediately -- treat a missing sentinel as
"the writer died", never as "keep waiting"), Rule 4 (one waiter per log; a second would-be waiter
attaches or fails loudly and "must never silently stop and hand the turn back"), and its "Shape
Taxonomy" section, whose shape 1 prohibits `Bash(run_in_background: true)` and an armed `Monitor`
outright for agent-chosen local-gate backgrounding. The observed strand is a VIOLATION of rules
that already exist in full. The deliverable is therefore mechanical coverage, not more prose.

THE GAP, measured by reading the hook. `extensions/core/hooks/validate-bounded-waiter.sh` enforces
Rule 2 ONLY -- its own header says so, naming Rule 2's prohibition on `ps | grep`, `pgrep -f` and
any process-name-matching test -- and it does so by pattern-matching the raw command STRING,
deliberately without parsing shell structure. Nothing mechanically catches:
  - a wait with no outer `timeout` (Rule 1);
  - a wait with no `kill -0` liveness check backing it (Rule 3);
  - a `Bash(run_in_background: true)` or armed-`Monitor` wait (shape 1's outright prohibition).
Rule 2 has a blocking gate. The rules the strand actually broke have none.

WHAT TO DECIDE AND RECORD. Which of those shapes is detectable from the command string alone at
the hook's existing fidelity, and which is not. A shape that is NOT detectable must be recorded as
not-detectable WITH THE REASON -- never approximated by a lint that fires on correct code, since
this hook blocks. Note in particular that detecting the ABSENCE of a liveness check is a different
problem from detecting a textual pattern's presence, and that the `run_in_background` and `Monitor`
shapes are tool-call parameters rather than command text, so they may not be visible to a
command-string hook at all; if they are not, name the surface that could see them instead of
forcing them into this one.

DO NOT REOPEN A SETTLED DECISION WITHOUT ENGAGING IT. The hook's own header already REJECTS a
shared pattern library for this file, recording the `validate-no-task-references.sh` /
`scripts/lib/task-reference-patterns.sh` split as the established precedent and explaining why it
does not apply here. If this record's fix needs that split after all, address the recorded
reasoning directly rather than silently adopting the rejected shape.

DEPENDENCY AND RELATION. Task 822 holds `bounded-build-waiter.md` and
`agent-system/extensions/core/index-entries.json` in its own `file_scope` and is unstarted, so this
record depends on it rather than editing the same guidance file concurrently -- the batching
guardrail's rule for an unordered overlap is to add the edge and run as a sequence. That task's
subject is adjacent but distinct: it states the launch-side condition that the detach form's `$!`
be the writer process itself, i.e. a waiter resolving IMMEDIATELY against the wrong live process,
whereas this record concerns a waiter that DIED and left the dispatch blocked indefinitely. Both
are Rule-2-adjacent failures that Rule 2's own lint cannot see.

VERIFICATION: extend `tests/test-validate-bounded-waiter.sh`. Every newly-blocked shape needs both
a positive case and a negative case proving the hook stays silent on the canonical idiom from
`bounded-build-waiter.md`'s own "The Canonical Idiom" and "Conforming Examples"
sections.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #843 (project_name `bounded_waiter_lint_beyond_rule_two`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3): no iss_* ids cited; nothing to re-point.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
PARENT: source-repository parent #836 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

---

### 550. Probe the Lean LSP index state at dispatch start and propagate the degraded evidence tier downstream
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 463

**Description**: Make a cold or unavailable Lean LSP index a measured, propagated condition instead of a notice the
research round observes and nothing downstream ever learns.

EDIT TARGET, binding. Per rules/source-store-deploy-boundary.md this repository's `.claude/`
tree is a gitignored, disposable deploy artifact regenerated from a source store; a hand-authored
file landing under `.claude/**` is silently wiped by the next regeneration. Make every edit under
the source store at the mirroring path. RE-DERIVE the store rather than trusting this note, but
know what re-derivation currently yields: the rule says to read `source_dir` from
`<project-root>/.claude-extensions.json`, and that file DOES carry it -- per-extension, at
`.extensions.<name>.source_dir`, not as a top-level key. All seven loaded extensions (core, lean,
formal, typst, memory, literature, filetypes) resolve to
`/home/benjamin/.config/nvim/agent-system/extensions/<name>`, so the store root is
`/home/benjamin/.config/nvim/agent-system` and resolution works exactly as the rule documents.
Re-derive the path for the extension you are editing with:
  jq -r '.extensions.core.source_dir' .claude-extensions.json
A top-level `jq -r '.source_dir'` returns null and must not be read as the key being absent; that
mistake is what produced an earlier claim of a missing key. If `source_dir` is
still absent when this task runs, record that as an observation of its own rather than silently
hand-authoring under `.claude/**`.

MEASURED {task 836, entry_id iss_1793666803790_QXkGkm}. `lean_local_search` reported
`index: unavailable` for this project at research-dispatch start (phase `research`, dispatch_seq 2),
so every existence and absence claim in that research round is grep-backed rather than LSP-backed.
Per the MCP contract an empty `lean_local_search` result is proof of absence ONLY when its `index`
field says `consulted`; under `unavailable` or `warming` the search never happened, so absence was
never established.

WHAT ALREADY EXISTS -- DO NOT REBUILD IT. `extensions/lean/scripts/lean-mcp-preflight-check.sh
--dispatch-block` is already called unconditionally and already injects a
`<lean-readiness-context>` block into Lean dispatches, and that block already carries both a
REACHABILITY tier (`reachable` / `not_reachable` / `unknown`) and the full three-state `index`
interpretation rule, ending with the instruction to "Proceed, but announce this evidence tier
rather than treating a degraded or unavailable index" as proof of absence.
`context/project/lean4/tools/mcp-tools-guide.md`'s `lean_local_search` subsection already carries
the same three-state table and already tells the agent to check for the readiness block before its
first call. So this is NOT a documentation gap and NOT a missing readiness block.

THE ACTUAL GAP, TWO PARTS:
  1. The probe measures REACHABILITY, never index STATE. A server can be reachable while its index
     is `unavailable` or `warming` -- which is what the cited research round hit -- so the injected
     tier was silent about the condition that actually degraded the evidence. The injected prose
     explains how to interpret an `index` value the probe never obtains.
  2. Nothing carries the degraded tier OUT of the research round. The research agent did announce
     it -- the cited issue record is that announcement -- and the downstream planner received no
     machine-readable signal, so a plan was built on grep-backed absence claims with no indication
     they were weaker than LSP-backed ones.

DECIDE AND RECORD, both questions, with the rejected option stated:
  - Should the preflight WARM the index, or only CLASSIFY it? Warming must be bounded against the
     hook's absolute existing contract, which this record must not weaken: always exits 0, always
     emits exactly one line of valid JSON, WARN-never-BLOCK, silent on success, and degrades every
     failure path to a silent empty object rather than non-JSON noise. The `--dispatch-block`
     mode's measured non-Lean early exit of ~6ms is also a cost baseline to respect.
  - What is the propagation carrier for the degraded tier: a field in the research return metadata,
     an explicit statement in the research report, or both? Name the consumer that reads it.

ALSO SETTLE: whether `extensions/lean/hooks/lean-lsp-register-project.sh`'s own documented
session-start snapshot trap -- "a SessionStart hook's own write is NOT reliably visible within the
SAME session that performed it" -- is a contributing cause of `index: unavailable` on a first call,
or an unrelated mechanism. State the finding either way; a negative finding here is a useful result,
not a dead end.

SCOPE BOUND, deliberate: no new context file, and no edit to `extensions/lean/manifest.json` or
`extensions/lean/index-entries.json`. Task 810 holds `extensions/lean/manifest.json` and task 785
holds `extensions/lean/index-entries.json` in their own declared `file_scope`; this record stays
off that territory on purpose. If the chosen design turns out to require a new context file and
therefore index wiring, STOP and raise it rather than taking the overlap.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #841 (project_name `lean_lsp_index_state_probe_and_evidence_tier`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
PARENT: source-repository parent #836 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

=== ADDED EVIDENCE (2026-11-09): A SECOND INSTANCE THAT PINS GAP PART 1 EXACTLY ===

A SECOND independent instance, in a different task's research dispatch, and it is sharper than the
first because this time BOTH values were observed in the same dispatch and they DISAGREED.

The dispatch's injected lean-readiness block reported the reachability tier as `reachable`. The
FIRST `lean_local_search` of that same dispatch then returned `index: unavailable` with
`sources_searched: [source_text]` only -- no language server running. Per the block's own
interpretation rule this put the whole research session in the degraded evidence tier: every
Mathlib and FormalSystem name in the resulting report is evidenced by a grepped declaration site
(file:line) rather than an LSP lookup, and no empty result was treated as proof of absence. The
report states this honestly, so nothing unsound was concluded -- the cost is that an entire
research round's evidence is weaker than its own readiness block implied, and nothing said so until
the first search returned.

Provenance: consumer repository /home/benjamin/Projects/BimodalLogic, issue-log entry
iss_1794262004178_C6fQLK in
specs/897_universal_cover_oriented_forest_two_way_bounded/issues.jsonl, class `tooling-degraded`,
severity `minor`, phase `research`. Raised at an orchestrate conclusion stage and approved at the
lead level as an agent-system change request.

WHY THIS IS THE DECIDING MEASUREMENT FOR GAP PART 1, NOT MERELY A REPEAT. This record already
states that the probe measures REACHABILITY and never index STATE, and that a server can be
reachable while its index is `unavailable` or `warming`. That was an inference about a mechanism.
This instance OBSERVES the disagreement directly: the printed verdict said `reachable` while the
tool reported `unavailable`, in one dispatch, minutes apart. So the probe's verdict is not merely
incomplete -- it is affirmatively misleading at the moment a reader most relies on it, because
`reachable` is the reassuring value and it was printed while the condition that actually degrades
the evidence was already true.

A DISTINCTION THE FIX MUST PRESERVE, AND WHICH THE PROBE'S OWN DOCUMENTATION ALREADY STATES. The
probe is honest about its own limits in prose: it records that a live process is a NECESSARY but
not SUFFICIENT condition, since a live-but-hung server still reports `reachable` from a process
presence check. The defect is therefore NOT that the probe lies about what it measured; it is that
the ONE-LINE VERDICT a dispatch actually reads carries a word implying readiness, while the
qualification that makes it conditional sits in the interpretation prose below it. Whichever
option this record's planning selects -- obtaining the real index state, or surfacing the degraded
POSSIBILITY in the verdict line itself -- the fix is about what the verdict LINE says, not about
adding more interpretation prose. More prose is what already exists and what already failed to
prevent this.

CONSTRAINTS RESTATED, UNCHANGED BY THIS EVIDENCE. The probe's absolute existing contract still
binds any warming or state-querying option: always exits 0, always emits exactly one line of valid
JSON, WARN-never-BLOCK, silent on success, every failure path degrading to a silent empty object
rather than non-JSON noise, and the measured non-Lean early exit treated as a cost baseline. This
instance adds no licence to weaken any of those.

GAP PART 2 IS ALSO CORROBORATED, SECOND-HAND. As in the first instance, the research agent DID
announce the degraded tier -- this issue-log entry is that announcement -- and nothing carried it
to the planner in machine-readable form. The plan for that task was built on grep-backed absence
claims with no marker distinguishing them from LSP-backed ones. Both gap parts are now evidenced
twice, independently.

---

### 548. Harvest a plan's declared contingency files into file_scope, and stop the containment drop from losing a legitimately-modified file
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 536

**Description**: META TASK. TWO defects, ONE record, because they are one mechanism: `git-commit-scoped.sh`'s
V10 containment guard drops any pathspec the dispatching task's declared `file_scope` does not
contain, and `file_scope` is computed by `plan-file-scope-harvest.sh` from the per-phase
`Files to modify` lists and nothing else. Item 1 is the harvesting gap that produced an
uncontained path; item 2 is the same drop firing on a file class no plan phase would ever name.
They share the V10 effective-scope computation and the harvest contract, which the batching
guardrail in `.claude/CLAUDE.md` names as a reason to batch rather than separate.

EDIT TARGET, binding. Per rules/source-store-deploy-boundary.md this repository's `.claude/`
tree is a gitignored, disposable deploy artifact regenerated from a source store; a hand-authored
file landing under `.claude/**` is silently wiped by the next regeneration. Make every edit under
the source store at the mirroring path. RE-DERIVE the store rather than trusting this note, but
know what re-derivation currently yields: the rule says to read `source_dir` from
`<project-root>/.claude-extensions.json`, and that file DOES carry it -- per-extension, at
`.extensions.<name>.source_dir`, not as a top-level key. All seven loaded extensions (core, lean,
formal, typst, memory, literature, filetypes) resolve to
`/home/benjamin/.config/nvim/agent-system/extensions/<name>`, so the store root is
`/home/benjamin/.config/nvim/agent-system` and resolution works exactly as the rule documents.
Re-derive the path for the extension you are editing with:
  jq -r '.extensions.core.source_dir' .claude-extensions.json
A top-level `jq -r '.source_dir'` returns null and must not be read as the key being absent; that
mistake is what produced an earlier claim of a missing key. If `source_dir` is
still absent when this task runs, record that as an observation of its own rather than silently
hand-authoring under `.claude/**`.

=== ITEM 1 -- A PLAN'S DECLARED CONTINGENCY FILE IS NEVER HARVESTED ===

MEASURED {task 836, entry_id iss_1793680230317_j91ffI}. A plan declared a Scope Hypothesis
contingency -- move the type lemmas to `LadderPumpType.lean` once `LadderPump.lean` passes 1,000
lines. The implementation took that contingency. `git-commit-scoped.sh` then dropped
`FormalSystem/Metalogic/Decidability/RaySummary/LadderPumpType.lean` from the commit pathspec as
not contained in that task's declared `file_scope`, and the split had to be reverted (commit
`54ba68cc4`). That is real rework caused by a harvesting gap, not by a bad implementation
decision.

THE EXCLUSION IS DELIBERATE AND DOCUMENTED, NOT AN OVERSIGHT. `plan-file-scope-harvest.sh`'s own
header grammar states it outright: "`**Scope Hypothesis**:` is deliberately never treated as a
second harvest source (see plan-format.md's 'Counts-are-hypotheses obligation'
cross-reference) -- only the `Files to modify` block above is read." So this record must SETTLE a
design question, not patch a parser. The two candidate resolutions:

  (a) Scope Hypothesis contingency paths become a second harvest source, and the
      counts-are-hypotheses rationale is amended to say why a contingency PATH is not a
      contingency COUNT.
  (b) `plan-format.md` gains an authoring obligation: a Scope Hypothesis that names a file must
      also list that file in the owning phase's `Files to modify`. The harvester already supports
      this with no code change -- the same header records that it "never stats, resolves, or
      filesystem-validates a harvested path" precisely so that "a path a plan names for a file it
      will CREATE is exactly what must be harvested, not filtered out."

Pick one, implement it, and record the rejected alternative on its own merits.

=== ITEM 2 -- THE SAME DROP, ON A FILE NO PHASE WOULD NAME ===

MEASURED {task 836, entry_id iss_1793678719709_NIgfxx} and {task 836, entry_id
iss_1793679130246_5z9d25}. `git-commit-scoped.sh` dropped `scripts/nolints.json` from a commit
pathspec twice in the same session, for the same containment reason. That file holds four
`unusedArguments` exemption rows for hypotheses the task's pinned Goal signatures carry but their
proofs do not read -- a legitimate, intended modification that no per-phase `Files to modify`
list would plausibly have anticipated.

CURRENT STATE, verify before acting: the file was still uncommitted in the working tree at
`/home/benjamin/Projects/BimodalLogic/scripts/nolints.json` when this record was created
(`git status --short scripts/nolints.json` reported ` M`). Committing it is NOT this record's
deliverable and must not be done under a record scoped as a source-store change. If it is still
uncommitted when this task runs, raise it rather than committing it.

=== THE TWO DECISIONS THIS RECORD OWES ===

Both were named explicitly in the originating change request and both must be answered, with the
rejected option recorded:

  1. Should V10's drop-and-warn posture additionally surface an explicit `proposed_file_scope`
     follow-up rather than only warning? Today a V10 drop produces a WARN textually distinct from
     the other drop classes, an entry in the dedicated `containment_dropped` ledger, and one
     non-fatal `issue-record.sh --class "scope excursion"` call -- which is exactly how the three
     citations above exist at all. The warning is therefore working as designed; the question is
     whether a warning is a sufficient terminus for a drop that silently changes what a commit
     contains.
  2. Should a lint-ledger file like `scripts/nolints.json` belong in a default-permitted scope?
     Note that V10's effective scope is ALREADY wider than the bare declared array: it admits the
     task's own resolved directory, the two fixed literals `specs/TODO.md` and `specs/state.json`,
     and every declared derived-output prefix from `lib/derived-artifact-probe-lib.sh`'s
     `derived_probe_output_prefixes`. So this is a question about extending an existing widening
     mechanism, not about inventing one.

=== CONSTRAINTS ===

NOT a data-repair record. V10's unconditional fail-open posture (on a missing `--task`, a missing
state entry, a malformed `file_scope`, or any internal resolution error), its `issue-record.sh`
call, and the derived-output widening are all correct as they stand. Do NOT weaken V10 into a
refusal: its documented posture is drop-and-warn, never refuse, and the exit-7 observability path
depends on the commit still succeeding. Do not disturb V6's partial-drop gate or V9's
out-of-repository classification; both share the `dropped_pathspecs` ledger with V10 by design and
the header explains why each keeps its own separate array.

VERIFICATION: extend `tests/test-plan-file-scope-harvest.sh` and `tests/test-git-commit-scoped.sh`
rather than replacing them. A regression case reproducing the LadderPumpType drop from a plan
fixture is the minimum bar for item 1.

=== ADDED EVIDENCE (2026-11-05): SEVEN MORE DROPS, PLUS A NAMED REMEDY FOR ITEM 2 ===

ITEM 2 CONFIRMED AT SCALE, WITH A CONSEQUENCE. In one task's implement phase,
`git-commit-scoped.sh --task 856` dropped FIVE pathspecs as not contained in that task's declared
`file_scope`, in a single commit attempt:
  - `scripts/module-invariants-allowlist.txt` -- the C5 gate repair, WITHOUT WHICH THE BARE
    `check-module-invariants.sh` GATE STAYS RED. This is the one that matters: the dropped path
    was not cosmetic, it was the fix for a gate the repository depends on.
  - `FormalSystem/Semantics/README.md`, `FormalSystem/StarLanguage/README.md`,
    `docs/ARCHITECTURE.md`, `docs/development/MODULE_ORGANIZATION.md` -- four semantic-only prose
    corrections produced by a grep the plan itself mandated re-running.
Individually logged as iss_1793896677444_Gi5Aya, iss_1793903419765_Hn0bP8,
iss_1793903419848_o9cxpo, iss_1793903419933_PKigiI, iss_1793903420012_frFQG8,
iss_1793903420105_WeIWvR and summarized in iss_1793903473205_8SeEjU, all in
specs/856_open_language_proof_system_and_soundness/issues.jsonl.

WHAT THE IMPLEMENTER DID INSTEAD, and why it is the wrong shape. Because the deployed script has
NO `--allow-out-of-scope` flag, and because the V10 containment guard is `--task` opt-in and
FAIL-OPEN when the scope array is empty, the five paths were committed in a SECOND commit with
`--task` omitted -- i.e. untagged, outside the containment contract entirely. The documented
fail-open path is being used as the routine escape hatch for legitimately-out-of-scope work. That
is strictly worse than an explicit, recorded override: the commit loses its task attribution and
the excursion leaves no trace in the commit itself.

NAMED REMEDY FOR ITEM 2, to be weighed rather than adopted uncritically: add an explicit
`--allow-out-of-scope` flag to `git-commit-scoped.sh` that keeps `--task` attribution, stages the
out-of-scope paths, and records the excursion (the issue log already has a `scope excursion`
class, and `--honest-index-rows` is precedent for a flag that changes what a commit asserts about
itself). The point is to make the honest path cheaper than the fail-open path.

ITEM 1 EXTENDED: TWO GENERATED SURFACES NO PLAN PHASE WILL EVER NAME. Every new `.lean` file in
this repository forces two generated surfaces, and the pre-commit gate stays red until both are
regenerated:
  - `typst/generated/status.typ`, regenerated by `scripts/typst-sync-check.sh --fix`;
  - the library root `FormalSystem.lean`, regenerated by `lake exe mk_all --lib FormalSystem`.
The second was absent from the task's declared `file_scope` and was silently dropped by the V10
containment guard on the first attempt; `file_scope` was patched by hand afterwards. Because
`plan-file-scope-harvest.sh` ALREADY auto-appends some companion paths, the fix is most likely an
EXTENSION of that existing mechanism -- a companion-surface rule keyed on "the phase touches any
`.lean` file" -- rather than a new mechanism. Confirm the existing auto-append set at research
time before designing a second one. Provenance: iss_1793896751357_yvMFdq in the same log.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #839 (project_name `plan_contingency_file_scope_and_containment_drop`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 11 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
PARENT: source-repository parent #836 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.


=== ADDED EVIDENCE (2026-11-10): THREE MORE DROPS, IN THE CORE REPOSITORY, FROM A SEMANTIC OBLIGATION NO FILE-TYPE RULE CAN DERIVE ===

Source: conclusion stage (channel b) of an /orchestrate invocation, session sess_1794367153_fe56ab, user-approved at the lead level. The originating change request was audited against this backlog at creation time; NO separate record was created, because every direction it named is already owned (ownership map at the end of this block). The evidence is filed here instead.

CITATIONS -- specs/587_error_logging_contract_and_central_log/issues.jsonl, class "scope excursion", three firings in ONE task's implement phase:
  iss_1794370223132_3sfBaB -- agent-system/extensions/core/context/standards/orchestrator-runtime-files.md dropped from a phase commit pathspec (a runtime-file-pattern doc row the change obliged).
  iss_1794375709818_V6uFbt -- agent-system/extensions/core/context/config/orchestrator-context-budget.json dropped (an eager-load budget a new context file pushed over threshold).
  iss_1794375710170_CXRtB9 -- agent-system/extensions/core/scripts/tests/test-runtime-file-tracking.sh dropped (a suite count the same change invalidated).
Each was a legitimate, necessary edit, not straying work. Three commits shipped missing files and had to be noticed and recovered by hand.

WHY THIS SHARPENS ITEM 1 EXTENDED RATHER THAN REPEATING IT. The two generated surfaces already recorded under ITEM 1 EXTENDED are derivable from the touched path's TYPE -- a phase touches any .lean file, therefore two named companion surfaces follow, which is why a companion-surface auto-append rule keyed on file type is the plausible remedy there. These three are NOT derivable that way. The obligation is SEMANTIC: adding a context file obliges a budget edit only when it crosses a threshold; changing a pattern set obliges a doc row and a suite-count assertion whose paths share no type relationship with the file that was touched. A type-keyed companion rule cannot reach this class. Weigh that when ruling on the harvest-closure direction: the honest options for this class may be the implementer-duty route or an in-window declaration extension rather than a harvest extension, and saying so explicitly is a legitimate outcome for this record.

DO NOT READ THE LATE WIDENING AS A SECOND MECHANISM DISAGREEING WITH THE DROP. The change request observed that the implement postflight's --file-scope-add widening fired for these same paths at the END of the run, after the drops. Verified in the source store at filing time (re-derive; line numbers move): git-commit-phase.sh's propose_file_scope_addition() deposits a dropped path into the task directory's .return-meta.json proposed_file_scope, and the implement postflight (orchestrator-postflight.sh, and skill-base.sh on the skill path) unions that deposit into state.json's file_scope. That is one designed loop completing, not two mechanisms in conflict. What the evidence does show is that the loop closes too late to save the commit the drop just emptied, and too late for a later phase in the same run.

OWNERSHIP MAP ESTABLISHED AT FILING TIME -- the reason no new record exists:
- The harvest-closure direction (pre-empt the obliged-path class at harvest time): THIS record, items 1 and 2 plus ITEM 1 EXTENDED. Closed close_the_plan_to_file_scope_reconciliation_gap landed the plan-to-file_scope reconciliation this builds on.
- The in-dispatch / in-window extension channel: closed feed_undeclared_implement_paths_into_file_scope settled whether and how a dispatch proposes an addition to its own file_scope, and landed the deposit channel described above. Open cycle_postflight_containment_parity owns what a dispatch may legitimately COMMIT in the window before that proposal has merged (its outcome 3, a guarded recovery route), and carries its own added evidence note for these three firings.
- A consolidated drop record instead of per-path warnings: open collapse_perpath_scope_excursion_issue_rows_into_o.
- The implementer's duty to regenerate and stage the derived surfaces a phase stales: open stage_regenerated_derived_files_in_phase_commits.

---

### 546. Diagnose the zero-result literature retrieval and settle the degraded-signal contract
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None

**Description**: Diagnose why a ranked literature query over indexed material returned nothing, and settle the `degraded` field's contract on an empty result set. Two coupled items in `literature-search.sh`, which must be investigated together: item 2 is the signal that misled the caller about item 1, and item 2's correct remedy depends on what item 1 turns out to be.

NOTHING IN THE CORPUS IS BROKEN AND THIS IS NOT A DATA-REPAIR RECORD. The deliverable is a fix (or, for item 2, a possibly documentation-only correction) in the literature extension's source store. Do NOT re-ingest, re-convert or re-chunk any source as part of this record; if the diagnosis concludes that a reindex is required, state that conclusion and raise it rather than performing a corpus operation under a record scoped as a script fix.

=== ITEM 1 -- A RANKED QUERY RETURNED NOTHING FOR MATERIAL THAT IS PRESENT ===

MEASURED, in the originating run: `literature-search.sh` returned `degraded=true` with ZERO results for a query about the HWZ quasimodel construction. The caller worked around it by grepping the corpus source directory directly for `Theorem 14` and `Definition 12`, and found the material. So the content was reachable by substring search at the moment the ranked search reported nothing.

MEASURED FRESH DURING THE CREATION OF THIS RECORD, not copied from the originating run: this repository's `specs/literature-index.json` holds 106 entries and contains both the token `HWZ` and the token `quasimodel` (the latter at several entries). The material is therefore NOT absent from this repository's literature sub-index.

THE DISCRIMINATION THE DIAGNOSIS MUST MAKE FIRST, BEFORE ANY FIX. The sub-index and the ranked search read DIFFERENT STORES. `specs/literature-index.json` is per-repo metadata; the ranked search reads an FTS5 full-text database over converted chunk files. Presence in the former is not evidence of presence in the latter, and the measurement above establishes only the former. Settle, in this order, which of these is the actual cause before changing any code:

  (a) The chunks for that source were never indexed into the FTS5 database, or the database is stale with respect to them -- a coverage/freshness problem, whose fix is not in this script at all.
  (b) The chunks are indexed but the query did not match them -- a tokenization, query-construction or ranking problem, whose fix may be in this script.
  (c) The query raised an FTS5 error that was swallowed into an empty result rather than surfaced -- note that the envelope carries a `query_error` field precisely for this, so check whether it was populated and, if it was, why the caller did not see it.

Report which of (a), (b) or (c) it was. If it is (a), this record's item 1 deliverable is that finding plus whatever authoring or diagnostic guidance prevents the next caller from reading a coverage gap as a tool failure -- NOT a speculative change to the ranking code.

=== ITEM 2 -- `degraded` CARRIES NO INFORMATION EXACTLY WHEN THE RESULT SET IS EMPTY ===

MEASURED in the deployed copy, at THREE separate envelope-construction sites (the single-query builder and two others; locate all three by searching for the assignment, and fix or document all three rather than the first one found -- line numbers drift and are not durable anchors). Every site has the same shape:

    if merged:
        ... fallback_tier = 'bm25' | 'phrase_retry' | 'trigram' | 'none'
    else:
        fallback_tier = 'none'
    degraded = fallback_tier != 'bm25'

On an empty result set `fallback_tier` is unconditionally `'none'`, so `degraded` is unconditionally `true`. A genuine zero-result query and a retrieval-degraded zero-result query are therefore INDISTINGUISHABLE in the envelope: both report `degraded=true, fallback_tier='none'`.

THIS CONTRADICTS THE FIELD'S OWN DOCUMENTED CONTRACT. The comment sitting immediately above the first of those sites states that `degraded` "is the honest, never-silent signal that distinguishes 'retrieval degraded' from 'genuine zero-result'". The code cannot make that distinction. Whatever else this record does, that comment and the code must be brought into agreement -- either by making the code deliver what the comment promises, or by correcting the comment. Leaving a comment that overpromises a field's meaning is what produced the originating confusion.

CONSUMER SCOPE, MEASURED -- AND ONE PASSAGE THAT MUST NOT BE "FIXED". `literature-briefing.sh` gates its `[DEGRADED RETRIEVAL - fallback_tier: ...]` banner on `degraded` being true AND the briefing line array being NON-EMPTY. The briefing path is therefore ALREADY guarded against the tautology above and never shows a degraded banner on a zero-result query. Do not change that gate: it is correct as it stands, and an implementer who "fixes" it will be removing the one guard that works. The unguarded consumer is any caller that reads the raw envelope JSON directly, which is exactly what the originating run did.

THE REMEDY IS A CHOICE, NOT A FOREGONE CONCLUSION -- MAKE IT IN RESEARCH, WITH THE CONSUMERS ENUMERATED. Two defensible shapes, and the decision must be recorded with its reason:

  - Make the value honest: report `degraded=false` when the result set is empty and `query_error` is null (a genuine zero-result), reserving `degraded=true` for a real degradation. This CHANGES THE FIELD'S VALUE for existing callers and is therefore an interface change -- enumerate every consumer of `degraded` and `fallback_tier` across the source store before choosing it, including the legacy bare-array envelope shape the briefing script still accepts.
  - Keep the value and correct the contract: document that `degraded` is meaningful only when `results` is non-empty, and state the rule a raw-JSON consumer should use instead -- most plausibly that an empty `results` with a null `query_error` is a genuine zero-result, while a non-null `query_error` is a hard failure.

Whichever is chosen, a raw-JSON caller must be left with a stated, checkable rule for telling "nothing matched" from "retrieval broke". That is the actual deliverable of item 2.

=== WHY THE TWO ITEMS ARE ONE RECORD ===

Item 2 alone does not explain item 1, and fixing item 2 in isolation would be the worse outcome of the two: a tidied flag reporting an honest `degraded=false` on a query that STILL returns nothing for material that is present would retire the only signal that anything was wrong, while leaving the retrieval failure untouched and harder to notice next time. Item 1 is the primary; item 2 is the reason the caller misread it. Settle item 1 first.

=== DEPENDENCY EDGE, AND WHY IT IS AN EDGE RATHER THAN AN EXCLUSION ===

`agent-system/extensions/literature/scripts/literature-search.sh` is already claimed by the open grouped defect record `agent_system_batch_defect_group`, whose own `file_scope` lists this exact path and whose DEFECT 4 fixes the `--read` chunk-file path resolution in the same script. That is an unordered overlap on shared file territory. Per this repository's batching discipline, shared territory is serialized by an explicit edge rather than excluded: this record therefore depends on that grouped record rather than racing a second writer into the same script. The two concerns are genuinely distinct -- that record's DEFECT 4 is about resolving a chunk file's path once a row has been FOUND, while this record is about no row being found at all -- so folding this into it was considered and rejected in favour of the edge; it is also a record consolidated by an explicit user ruling, which a later writer should extend only deliberately.

=== SOURCE-STORE BOUNDARY ===

`.claude/**` is a gitignored, regenerated deploy artifact; a hand edit there is wiped by the next deploy and will appear to succeed while having no lasting effect. The owning extension is `literature`: resolve `source_dir` from `<project-root>/.claude-extensions.json` and edit under it at the path mirroring the deployed one, per `.claude/rules/source-store-deploy-boundary.md`. At the time of writing that resolves to `/home/benjamin/.config/nvim/agent-system/extensions/literature`, so every edit target is `agent-system/extensions/literature/**` and never a deployed `.claude/**` path -- but re-resolve it rather than trusting this sentence. Redeploy afterwards via `bash .claude/scripts/deploy-headless.sh` and confirm `RESULT=landed_verify_clean`. Note that the measurements in this record were taken against the DEPLOYED copy; confirm each against the source-store copy before editing, since the two can differ.

=== CROSS-REPO SITING NOTE -- A KNOWN AND ACCEPTED CONDITION ===

This record is filed in the BimodalLogic task space while its edit target resolves only under `/home/benjamin/.config/nvim/`. That mismatch is the same deliberate, previously approved condition carried by the sibling records `lean_plan_gate_collision_authoring_guidance` and `bounded_waiter_detach_form_pid_fidelity`: the record sits beside the run that measured it. A migrator should treat it as a deliberate choice, not an authoring slip. No dependency edge or `file_scope` overlap gate spans the two repositories, so any coordination with records in the source-store repository's own task space is a manual read.

=== DELIVERABLE HYGIENE ===

Every edited file lies outside `specs/**`, so its prose and comments must carry no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). The script and field names (`literature-search.sh`, `literature-briefing.sh`, `specs/literature-index.json`, `degraded`, `fallback_tier`, `query_error`, `results`, `bm25`, `phrase_retry`, `trigram`) are durable anchors and may be cited freely. The originating record's number, the issue entry_id, the specific HWZ query, the `Theorem 14` / `Definition 12` strings and the 106-entry count may NOT appear in the shipped prose -- they live in this record only. If any context document is edited, that extension's `index-entries.json` `line_count` for it must be updated to agree with the file as landed and the file must remain valid JSON parseable by `jq`.

=== ACCEPTANCE ===

(1) The diagnosis states which of causes (a), (b) or (c) produced the zero-result query, with the evidence that settled it, and says explicitly whether the FTS5 database covered the chunks in question.
(2) If the cause was coverage or staleness rather than a script defect, no speculative change was made to the ranking or query-construction code, and the finding is recorded with whatever guidance keeps the next caller from reading a coverage gap as a tool failure.
(3) The `degraded` field's code and its documenting comment agree with each other in the landed result, at ALL THREE envelope-construction sites.
(4) A raw-JSON consumer is left with a stated, checkable rule for distinguishing a genuine zero-result from a degraded or failed retrieval, and the chosen remedy shape is recorded with its reason.
(5) If the field's VALUE was changed, every consumer of `degraded` and `fallback_tier` in the source store was enumerated and each was checked or updated, the legacy bare-array envelope shape included.
(6) `literature-briefing.sh`'s banner gate is byte-identical to its current text.
(7) The landed files carry no task-number references, no record-versioning language, and none of the originating run's query strings or counts.
(8) `bash .claude/scripts/deploy-headless.sh` reports `RESULT=landed_verify_clean` afterwards.

=== PROVENANCE ===

Raised during orchestration of the ladder-realization-theorem record (task 761) and approved at the orchestrate-lead level as an agent-system change request, dispatched through the conclusion stage's agent-system channel. The originating entry is in `specs/761_ladder_realization_theorem/issues.jsonl`, entry_id `iss_1791766528048_mRmvAU` (class `tooling bug or gap`, severity minor, resolution `worked_around`). The three-site `degraded` measurement, the `literature-briefing.sh` banner-gate measurement and the sub-index token measurement in this record were all performed fresh during task creation; the originating entry recorded only the symptom.


=== FOLD DIRECTION, MEASURED 2026-11-04 -- THIS RECORD IS THE LARGER ONE ===

This record and the source-store repository's open record #453
degraded_retrieval_zero_result_directive share the SAME originating entry_id,
iss_1791766528048_mRmvAU, and are the same defect. DO NOT ABANDON THIS RECORD AS COVERED: at 12,222
characters against #453's 8,124 it is the RICHER of the two, so the correct disposition is a fold
of this record's content INTO #453, with roughly 4 KB to move, before this one is retired. The
identifier #453 is a number in THAT repository's task space and does not resolve here.


=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #826 (project_name `literature_search_zero_result_degraded_contract`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
DEPENDENCY EDGES (procedure step 8): dropped edge(s) on source-repository task(s) 810 -- each referent is completed, archived, or stays behind, so the edge cannot be expressed in this
repository numbering space and is recorded here as provenance.
PARENT: source-repository parent #761 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.


=== FOLDED IN 2026-12-01 -- RULED FRESH, REVERSING THE 2026-11-04 DIRECTION ===

Re-measured 2026-12-01: this record stands at 14,217 characters (12,222 substantive plus the
appended migration-provenance block) against #453 degraded_retrieval_zero_result_directive's
8,124. The 2026-11-04 note above said fold THIS record's content INTO #453; ruled fresh here with
both descriptions read in full, the correct direction is the opposite -- #453 is folded into this
record, which survives, and #453 is now abandoned with a pointer here plus the shared originating
id iss_1791766528048_mRmvAU.

GROUNDS. #453's own analysis and this record's ITEM 2 reach opposite conclusions on the same
code: #453 reads literature-briefing.sh's existing banner guard (`degraded` AND non-empty results)
as a defect and proposes adding a fourth banner variant specifically for the degraded-plus-zero-
results case. This record's three-site measurement of fallback_tier/degraded establishes that
fallback_tier is unconditionally 'none' -- and therefore degraded is unconditionally true -- on
every empty result set, degraded or not; the existing guard is exactly what keeps that tautology
from firing a banner on every ordinary empty-result query, and changing it (or adding an
equivalent banner on the same untreated condition) would do precisely that. The richer measurement
is the one that should stand, so #453's proposed fourth banner is NOT adopted as written. It is
preserved below as a live disagreement rather than discarded, because it becomes directly
applicable once item 2's own choice (make `degraded` honest, or document its contract) is settled:
once `degraded=true` on an empty result set is reserved for genuine degradation (or callers have a
stated rule for telling the two apart), a banner naming that condition stops being a tautology and
#453's drafted directive content is the right starting point for it.

TRANSPLANTED FROM #453 (content this record did not already carry):
- The three existing banner variants are named explicitly: trigram_fallback, phrase_retry, and
  generic. Whatever lands for item 2 must preserve each of these three verbatim in its own
  triggering case -- this record's own text said "do not change that gate" without naming them;
  naming them here closes that gap for whoever implements the fix.
- Candidate directive content for a future degraded-and-zero-results banner, conditional on item
  2's remedy landing first as explained above: distinguish "nothing in the corpus answers this"
  from "the index did not answer this query" and say which the tool can and cannot tell apart; name
  re-querying with narrower or alternative terms (including --multi mode for per-term recall in one
  process), --toc/--doc navigation by structure instead of ranking, and reading the corpus source
  directly as the explicit last resort; and state whether an index-health problem is indicated and
  where that is checked (/literature --validate and its index-health mode).
- Territory edge to #328 systematic_script_and_test_corpus_efficiency: this record's own
  `dependencies` field did not carry this edge. #453 declared it as a direct, named collision on
  literature-search.sh and the scripts/tests/ directory. Re-measured 2026-12-01: #328 is now
  `completed`, so the edge is discharged and is not added here -- recorded as provenance only.
- Adjacent-record check against #437 (Zotero sqlite-reconstruction export path repair): #453
  checked it explicitly and ruled it disjoint (different files, different mechanism -- a lossy
  sqlite reconstruction versus a dropped retrieval-health banner). Re-confirmed here: #437's
  file_scope is still the Zotero export/search path only, so the disjoint ruling still holds and no
  edge is added.
- Duplicate check: #453 recorded that no open record other than this pair named
  literature-briefing.sh. Still true at this record's own file_scope (below).

FILE_SCOPE UNIONED (constraint (7) applied to a fold, source-store paths only -- #453 declared no
local paths to strip): this record's own two entries plus #453's four, five total after removing
the one entry both declared.

DEPENDENCY EDGE RESOLVED (constraint (8)): this record's own `dependencies: [453]` pointed at the
record just folded into it -- a self-reference once merged, so it is dropped rather than rewritten.
#453's own `dependencies: [328]` is independently satisfied (#328 completed) and does not carry
forward since #453 is terminal.

---

### 545. Report a reversed validate-artifact.sh invocation as an argument-order fault, not a missing file
- **Effort**: low
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [545_validate_artifact_argument_order_fault/reports/01_argument-order-fault.md]
- **Plan**: [545_validate_artifact_argument_order_fault/plans/01_argument-order-fault.md]
- **Summary**: [545_validate_artifact_argument_order_fault/summaries/01_argument-order-fault-summary.md]

**Description**: Make `validate-artifact.sh` report an argument-order fault as an argument-order fault, instead of as a missing file that does not exist.

MEASURED. The script's contract is `validate-artifact.sh <artifact_path> <type> [--fix] [--strict]`, with `<type>` one of `report`, `plan`, `summary`. Invoked in the reversed order it fails with `[FAIL] File not found: report` and exit 3 -- naming the TYPE as though it were a path. The reader is pointed at a filesystem problem that does not exist: a path they never passed, reported absent, while the real fault is positional. No deliverable was affected; the re-run in the documented order passed with 0 warnings. The cost is diagnostic misdirection, which is why the severity is minor and the fix should stay small.

WHY IT HAPPENS. The guard sequence in `agent-system/extensions/core/scripts/validate-artifact.sh` is: a both-arguments-non-empty check (empty either side prints the usage line and exits 4), then `[ ! -f "$artifact_path" ]` (exit 3, the observed message), then `[ ! -s "$artifact_path" ]` (exit 1), and only then the `case "$artifact_type"` dispatch whose `*)` arm prints `[FAIL] Unknown artifact type: ... (expected: report, plan, summary)`. A reversed invocation passes the non-empty check with both slots filled, then dies on the file test before the type test is ever reached. The type-validation arm that could have named the real fault is downstream of the file test that cannot.

NOTE THE NEAR-MISS REMEDY. Merely moving the `case` dispatch ahead of the file-existence test does NOT fix this. On a reversed invocation the type slot holds the PATH, so the type check would fire with `[FAIL] Unknown artifact type: specs/.../01_foo.md (expected: report, plan, summary)` -- a different misdirection, not a correction. The fault must be detected as a swap, not inferred from one slot in isolation.

DESIGN SPACE. Two options, both acceptable; the change request approved either:
  (a) ACCEPT EITHER ORDER. Detect the swap -- the second argument is not one of the three type keywords while the first argument is -- and transparently swap the two before validating. Permissive and friction-free, at the cost of making the documented argument order advisory in practice; if chosen, decide whether to emit an advisory note on the swapped path or stay silent, and say which in the summary.
  (b) NAME THE REAL FAULT. Keep the documented order strict, but detect the same swap condition and fail with a message that says so -- argument order reversed, expected `<artifact_path> <type>`, naming both received values -- rather than reporting a phantom missing file. If a new exit code is introduced for this, treat it as a vocabulary change and check the existing consumers of exits 1, 3 and 4 first; reusing 4 (the usage/arity code) is the natural choice and needs no new vocabulary.
Whichever is chosen, the detection predicate must handle the genuinely ambiguous cases deliberately rather than by accident: both arguments being type keywords, neither being one (which should keep today's behaviour -- a real missing-file report is correct then), and a real file on disk literally named `report`, `plan`, or `summary`.

OVERLAP -- CROSS-REPO ONLY, AND NOTHING MECHANICAL WILL CATCH IT. No record in this repository claims this script. The source-store repository (~/.config/nvim) maintains its own task space that no dependency edge or file_scope gate can reach, and two records there are not_started and claim `agent-system/extensions/core/scripts/validate-artifact.sh`: `validate_that_every_carried_unverified_mark_names_a_source` and `extend_the_carried_figure_obligation_to_a_recommendations_mechanical_claim`. The second also claims `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh`, the test suite this record must extend. Both are about CARRIED-UNVERIFIED mark validation -- a different concern from argument parsing, so there is no duplication of substance and neither record subsumes this one. Re-derive their state at implement time rather than trusting this snapshot, read whatever has landed, and coordinate rather than racing. Because the overlap cannot be expressed as a dependency across repositories, this coordination is a human obligation, not a gated one.

ACCEPTANCE.
  (1) A reversed invocation no longer reports a missing file. It either succeeds (option a) or fails with a message naming argument order as the fault (option b).
  (2) The chosen option is recorded with its reasoning, and the rejected one on its own merits.
  (3) The ambiguous cases enumerated above each have a decided, tested behaviour -- in particular, a genuinely missing path with a valid type still reports `File not found` at exit 3, unchanged.
  (4) `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` reports zero failures, with a failing-first case for the reversed invocation. Demonstrate it fails against the source-store script before the fix.
  (5) The usage line at the top of the script and its header comment agree with the implemented behaviour. If option (a) is chosen, the usage line must not imply the order is mandatory.
  (6) The deployed tree is not hand-authored. The edit lands in `agent-system/extensions/core/**` and reaches `.claude/**` only by deploy.

DELIVERABLE PROSE CONSTRAINTS. The edited files lie outside `specs/**`: no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). Durable anchors citable freely: the script name `validate-artifact.sh`, the flag spellings (`--fix`, `--strict`), the type keywords (`report`, `plan`, `summary`), the exit codes (`1`, `3`, `4`), and the message texts themselves. MUST NOT appear: the originating task number, the issue entry_id, and the specific artifact path from the measured run.

PROVENANCE. Raised during orchestration and approved at the orchestrate-lead level as an agent-system change request, dispatched through the conclusion stage's agent-system channel. Originating entry: {task: 820, entry_id: iss_1792347398463_OSs9p5}, class `tooling`, severity `minor`, phase `research`, in specs/820_*/issues.jsonl. No `suggested_channel` hint was carried, so there is no hint-versus-decision override to record.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #825 (project_name `validate_artifact_argument_order_fault`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
PARENT: source-repository parent #820 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

---

### 544. Make a fixture-dependent Lean gate statement expressible and mechanically checkable in a plan Challenge block
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 539

**Description**: Give the Lean Challenge-pinning mechanism a way to express and mechanically check a gate statement that depends on a model-layer fixture. Today such a statement cannot be pinned at all, and the workaround in use -- a per-phase "Target statement" line in prose -- is checked by nothing.

MEASURED MECHANISM. `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` forces EVERY matched declaration body to `sorry` when it assembles the standalone challenge module. The declaration regex (`DECL_RE`, the `(?:theorem|lemma|def|instance)` alternation) matches `def` as well as `theorem`, so a fixture `def` is not exempt: its body is replaced too, by the same `head + " := sorry"` rewrite at the body-forcing assembler, and again at the git-pinned signature reader's own `header + " := sorry"` site. The consequence to confirm against the script before designing the fix: a fixture `def` reduced to `sorry` no longer carries the model it defined, so a gate theorem whose statement mentions that fixture cannot elaborate standalone in the assembled module, and the whole pin attempt fails rather than the one statement degrading. Verify the precise failure mode -- whether elaboration fails on the fixture `def` itself (an unannotated `:= sorry` has no inferrable type) or downstream on the theorem's own statement -- since the two admit different remedies and the design choice depends on which it is.

THE WORKAROUND, AND WHY IT IS UNENFORCED. The approach actually used was to pin only the fixture-free generic theorems in the plan's `## Lean Challenge Statements` block, and to record each fixture-level gate theorem's intended signature per phase under a "Target statement" line, naming the statement-fidelity obligation in prose. That split is sound as a plan-authoring judgment and should not be condemned; the defect is that it has no contract and no check. The string "Target statement" appears NOWHERE in the source store's context or rules trees -- not in `plan-format.md`, not in `challenge-snapshot.md`, not in `plan-compliance.md` -- so it is private ad-hoc prose, carrying none of the standing a pinned block carries and verified by nothing. A pinned statement is diffed declaration-by-declaration; a Target statement line is read by a human or not at all.

DESIGN SPACE -- DECIDE, DO NOT ASSUME. At least three shapes are available and the record deliberately does not pick one:
  (a) Exempt fixture declarations from body-forcing, so the assembled module retains enough of the model layer for a fixture-dependent statement to elaborate. This is the most direct fix and the most invasive: it weakens the "every body is `sorry`" invariant the script's own comment asserts, and the reason that invariant exists (a challenge module must not smuggle in a proof) must be re-established for whatever carve-out is chosen. An opt-in marker on the fixture, rather than a blanket `def` exemption, is likely the narrower form.
  (b) Promote "Target statement" from prose to a recognised plan-format construct with its own mechanical check -- a declaration-by-declaration signature diff against the implemented declaration, with the same advisory standing `--check` has. This leaves the script's sorry invariant untouched and makes the workaround enforceable as-is.
  (c) Allow a pinned statement to declare its fixture dependencies explicitly, so the snapshot can assemble a module that includes them unforced while still forcing every theorem body.
Choose on the merits during the plan round, state the reasoning, and record the rejected options on their own merits.

SECONDARY ANGLE -- SAME TOOL, AND LARGELY ALREADY OWNED ELSEWHERE. At implement time `lean-challenge-snapshot.sh --check` was unavailable: it exited 71 because no snapshot had been taken at plan time, so even the pinned generic statements were verified only by a hand token-by-token comparison against the plan. CORRECT THE FRAMING BEFORE ACTING ON IT: the failure is not silent. The script prints `ERROR: no manifest found at <path> -- run the snapshot (without --check) first.` to stderr before exiting. The real deficiencies are that exit 71 is overloaded (it is also the identifier-set-mismatch code and the catch-all config-error code, at several distinct sites), and that nothing at plan time makes the snapshot prerequisite visible before `--check` is written into a Verification criterion. BOTH of those are already owned by #813 `State the precedence and snapshot-prerequisite rules for a lean plan's pinned Challenge block` [not_started], whose item 2 states the prerequisite rule in both directions, names the declaration-by-declaration diff as the sanctioned self-contained substitute, and adds the no-manifest case to the exit-code table's 71 row -- while explicitly binding itself NOT to change the script. Do not re-do that work here and do not close either record as a duplicate of the other. The residue genuinely left to this record is the tooling question that record forbade itself: whether the script should distinguish no-manifest from identifier-mismatch at all, and if so how, given that a new exit code is a vocabulary change with its own consumers. Treat that as a scoped decision with "leave the exit code alone, the contract fix suffices" as a legitimate outcome -- in which case say so in the completion summary rather than leaving it unaddressed.

OVERLAP ON THESE SAME FILES -- TWO RECORDS IN THIS REPO, ONE ACROSS REPOS. Both in-repo records are claimed as dependency edges rather than excluded, because the overlap is unordered and the territory is shared:
  - #768 `lean-challenge-snapshot swallows declarations, mishandles Unicode names, and over-reads Goals prose` [not_started] owns three defects in this same script and touches the same declaration-alternation and body-forcing sites this record must touch. Its record also warns that the source store carries UNCOMMITTED repairs to the script and its test suite plus two untracked fixtures, and that the DEPLOYED copy is stale and will mislead anyone who reads it to establish current behaviour. Read the source store, not the deploy tree, and read that record's landed state first.
  - #813, delimited above, owns `challenge-snapshot.md` and `plan-compliance.md`. If the option chosen here requires a change to the design record `challenge-snapshot.md`, coordinate rather than editing a file another record claims.
  - CROSS-REPO, AND NOTHING MECHANICAL WILL CATCH IT: the source-store repository (~/.config/nvim) holds `lean4_plan_with_zero_lean_goals` [not_started] -- "Define the sanctioned shape for a lean4-typed plan that commits to no theorem, and make lean-challenge-snapshot.sh distinguish it from a malformed one" -- whose file_scope is exactly `agent-system/extensions/core/context/formats/plan-format.md`, `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh`, and `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md`. Its subject (a deliberate no-theorem plan being indistinguishable from a malformed one, both exiting 71) is different from this one, but it is the third claimant on the same three files and the two task spaces cannot see each other. Re-derive its state at implement time and coordinate.

ACCEPTANCE.
  (1) The fixture-dependent failure mode has been reproduced against the script as it stands in the SOURCE STORE (including its uncommitted modifications), and the completion summary names which elaboration step actually fails.
  (2) One of the design options is implemented, with the rejected ones recorded on their own merits, and the chosen option states explicitly what remains of the "every theorem body is `sorry`" invariant and why a challenge module still cannot smuggle in a proof.
  (3) A fixture-dependent statement is now expressible AND mechanically checkable -- a change that makes it expressible but still unchecked does not satisfy this record, since unenforceability is the defect.
  (4) `agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh` reports zero failures, with a failing-first case covering a gate statement that depends on a fixture declaration. Demonstrate the case fails against the source-store script before the fix, not against the stale deployed copy.
  (5) The secondary angle is dispositioned: either the exit-code distinction is implemented, or the summary records the decision to leave it to the contract-level record and why.
  (6) The deployed tree is not hand-authored. Every edit lands under `agent-system/extensions/lean/**` (or `core/**` if plan-format is touched) and reaches `.claude/**` only by deploy.

DELIVERABLE PROSE CONSTRAINTS. Every edited file lies outside `specs/**`: no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). Durable anchors citable freely: the script name `lean-challenge-snapshot.sh`, flag spellings (`--check`, `--force`, `--dry-run`), exit codes (`65`, `71`, `73`), section names (`## Lean Challenge Statements`, `**Goals**:`), the manifest path shape `specs/{NNN}_{SLUG}/challenge/manifest.json`, and neighbouring file names. MUST NOT appear: the originating task number, the issue entry_id, and the specific declaration or fixture names from the measured run -- those live in this record only.

PROVENANCE. Raised during orchestration and approved at the orchestrate-lead level as an agent-system change request, dispatched through the conclusion stage's agent-system channel. Originating entry: {task: 820, entry_id: iss_1792348402766_UnLOsz}, class `planning`, severity `minor`, phase `plan`, in specs/820_*/issues.jsonl. No `suggested_channel` hint was carried, so there is no hint-versus-decision override to record.

FILE_SCOPE IS DELIBERATELY NARROWER THAN THE DESIGN SPACE -- RAISE, DO NOT WIDEN SILENTLY. This record's file_scope names only the script, its test suite and its fixtures directory. It deliberately OMITS `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` and `agent-system/extensions/core/context/formats/plan-format.md`, because #813 claims the first and the cross-repo record claims both. Design option (b) in particular -- promoting "Target statement" to a recognised plan-format construct -- cannot be executed without one or both of them. If the chosen option requires either file, RAISE IT at plan time and have the scope widened or the work re-sited by agreement, rather than editing a file another record claims or quietly expanding scope at implement time. "The option I picked needs a file outside scope" is a planning signal, not an obstacle to route around.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #824 (project_name `fixture_dependent_challenge_statement_pinning`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
DEPENDENCY EDGES (procedure step 8): dropped edge(s) on source-repository task(s) 768 -- each referent is completed, archived, or stays behind, so the edge cannot be expressed in this
repository numbering space and is recorded here as provenance.
PARENT: source-repository parent #820 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

---

### 542. Record the launch-side PID-fidelity condition on the bounded-waiter detach form
- **Effort**: low
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 439, Task 538

**Description**: Record, in the core extension's bounded-waiter guidance, the launch-side condition that Rule 2 currently assumes but never states: the detach form must be one whose `$!` is the writer process itself. Rule 2 ("Writer liveness by captured PID, never by name") governs how liveness is TESTED and is explicit that a name-matching test is forbidden; it says nothing about how the writer is LAUNCHED, and therefore nothing about whether the PID it tells the caller to capture is in fact the writer's. A wrapper that forks between the shell and the writer satisfies Rule 2 to the letter and still produces a waiter that resolves immediately against a live writer.

NOTHING IN ANY SCRIPT IS BROKEN AND THIS IS NOT A DATA-REPAIR RECORD. The deliverable is guidance prose in the core extension's source store plus its index wiring. The canonical idiom at `## The Canonical Idiom` is already the correct direct form (`cmd >log 2>&1 & pid=$!`) and must not be rewritten; this record adds an explicit condition naming what that form is doing, so that a caller who substitutes a wrapper knows it is a substantive change rather than a cosmetic one.

=== THE MEASURED FAILURE ===

An implementation round detached `scripts/check-evidence-probes.sh` via a `setsid nohup ... &` form. Because `setsid` forks, `$!` captured the setsid wrapper rather than the guard, so the `kill -0` liveness loop saw its target exit almost immediately and reported the build finished while the guard was still running. The round recovered by polling the log for the guard's own terminal verdict line, and the guard did ultimately print its `PASS` verdict for all wired probes. Later detachments in the same round used a direct `bash script &` so that `$!` is the writer's own PID.

WHY IT MATTERS, AND WHY IT IS WORTH GUIDANCE AT ALL. This is a silent degradation of the idiom, not a loud failure. The waiter returns early, reports success, and whatever reads the log next sees a truncated or empty result that then gets interpreted as a real outcome. Every visible signal is a success signal. Contrast the name-matching failure already recorded in this file as symptom 3, which fails loudly by spinning forever and eventually drew an operator: that one announces itself, this one does not. A waiter that cannot tell "the writer finished" from "the wrapper I was watching exited" has lost the one property the idiom exists to provide.

=== THE DISCRIMINATION THE GUIDANCE MUST GET RIGHT, MEASURED ON THIS MACHINE ===

READ THIS BEFORE WRITING ANY PROSE. It is tempting to state the rule as "`setsid`/`nohup`-wrapped forms break PID capture." That is WRONG for `nohup`, and writing it would make the file contradict its own two correct examples. Measured directly, four detach forms of the same 4-second writer script, comparing the captured `$!` against the PID the writer printed for itself:

  (a) `bash ./w.sh >log 2>&1 & pid=$!`              -- captured PID == writer PID. `kill -0` correctly reports alive.
  (b) `nohup bash ./w.sh >log 2>&1 & pid=$!`        -- captured PID == writer PID. `kill -0` correctly reports alive.
  (c) `setsid nohup bash ./w.sh >log 2>&1 & pid=$!` -- captured PID is NOT the writer PID. `kill -0` fails within 1s while the writer runs on for 4 more seconds, then completes normally and writes its full output to the log.
  (d) `setsid bash ./w.sh >log 2>&1 & pid=$!`       -- captured PID is NOT the writer PID. Same early-exit failure as (c).

The mechanism, which the guidance should state rather than merely asserting a list of banned words: `nohup` `exec`s into the command and so is PID-transparent, while `setsid` forks a child to become a process-group leader and so interposes a process between the shell and the writer. `setsid` is the breaking wrapper in the measured incident; the `nohup` in that same command line was incidental. The rule to write is therefore a POSITIVE property with a test, not a blocklist: the detach form must be one whose `$!` is the writer itself, and any wrapper that forks rather than `exec`s violates it. State `setsid` as the known concrete instance and `nohup` as the known-safe contrast, because a reader who has just been told "wrappers are dangerous" will otherwise go looking for the `nohup` forms in this very file and break them.

=== TWO PASSAGES THAT MUST NOT BE EDITED ===

Both are measured-correct under (b) above, and an implementer who reads the new rule as anti-`nohup` will be drawn to both. They stay exactly as they are:

  1. In `## The Defect`, symptom 3's quoted incident command, which begins `nohup timeout 3000 ... check.sh > log 2>&1 & disown`. This is a verbatim quote of a historical non-conforming command, non-conforming for its name-matching poll, NOT for its `nohup`. Rewriting a quoted incident to match a later rule destroys the evidence the passage exists to carry.
  2. In `## Conforming Examples`, the generic gate-script entry `nohup timeout 3000 bash gate.sh >log 2>&1 & pid=$!`. This remains conforming. If the new condition were written as anti-`nohup`, this example would have to be edited to stay consistent -- and that pressure is the signal the rule was written wrong, not that the example is wrong.

=== HARD SCOPE BOUNDARY: DO NOT TOUCH THE GENERATED-COPY CONTRACT BULLET ===

The file's `## Canonical Agent-Contract Bullet (Generated-Copy Source)` section is the single authoritative source for a MUST / MUST NOT bullet pair whose MUST half reads in part "a captured `pid=$!`, a `kill -0` liveness loop, and an outer `timeout N`". MEASURED: that bullet text appears verbatim in 27 agent files across 14 extensions, and `lint-agent-contracts.sh` Check H keeps every copy byte-identical by comparing against this file. Verify with a grep for the literal string `bounded-build-waiter.md's canonical idiom VERBATIM` across the source store.

Consequently: adding the detach-form condition to that bullet converts a one-file prose change into a 28-file synchronized edit gated by a lint check. DO NOT DO IT. The bullet already binds its carriers to the canonical idiom "VERBATIM" and so already inherits whatever the idiom section says; the new condition belongs in the Required Rules prose, where a reader who follows the bullet's own pointer will meet it. If research concludes the bullet genuinely must change, RAISE IT rather than executing a 28-file edit under a record scoped and sized as a single-file guidance change.

=== THE SECOND NAMED FILE IS A CROSS-REFERENCE, NOT A SECOND HOME ===

The change request named `context/patterns/external-process-wait.md` as a place that "states the same idiom." MEASURED: it does not. That file contains ZERO detach-launch forms -- no `& pid=$!` line anywhere in it -- and mentions `kill -0` exactly twice, both times as a cross-reference pointing at the bounded-waiter file (once in its sub-case 3b remedy, once in its `## Local vs. Remote Waits` section, which states explicitly that it covers the case where "there is no local writer to probe" and directs the local detached case to the other file). Its subject is a polled remote status with no local PID at all, so a launch-side PID-fidelity rule has no work to do there.

The correct action for that file is therefore NOTHING, or at most leaving its existing cross-references untouched because they already resolve to the amended rule. DO NOT restate the condition there: the bounded-waiter file's own `### Item 1 Ruling: One Shared Home, Rejected Candidates Recorded` section establishes the single-home principle for exactly this idiom, and a second copy in a file whose scope excludes local writers would be both redundant and wrong in its own context. If the implementer judges a pointer sentence genuinely adds navigational value, it may be added as one sentence that points, never one that restates -- and `external-process-wait.md`'s `line_count` in `index-entries.json` must then be updated with it.

=== AN ADJACENCY RAISED, DELIBERATELY NOT FOLDED IN ===

`hooks/validate-bounded-waiter.sh` is a PreToolUse hook that BLOCKS the name-matching waiter shape via a three-leg conjunction (a loop keyword, a delay call, and a process-name-matching liveness test). It does not detect the forking-wrapper shape, and cannot: the shape has no name-matching leg. That hook's own header argues that for this family "documentation-as-prohibition had already failed for this exact command shape, which is why this hook exists: mechanical teeth, not a sixth restatement."

That argument plainly bears on the present record, which IS a documentation change for a sibling failure in the same family. It is named here so a future reader does not mistake its absence for an oversight. It is NOT in scope: the approved change request is guidance-only, a hook leg for this shape is a separate design question (what is the safe conjunction? a bare `setsid` is legitimate in other contexts, so a one-leg match would be a false-positive machine of exactly the kind that hook's header forbids), and the two have different blast radii. Whoever executes this record should state in its completion summary whether the mechanical backstop is worth proposing as a follow-up, rather than quietly adding a hook leg.

A FURTHER MEASURED PROPERTY OF THAT HOOK, RECORDED HERE AS EVIDENCE RATHER THAN AS SCOPE. The hook matches the raw command TEXT, which includes heredoc payloads. During the creation of this record, an attempt to write this very description into a file via a `cat <<'EOF'` heredoc was BLOCKED by the hook, because the description's own prose about the forbidden shape supplied all three legs of the conjunction. Writing documentation about the banned shape is therefore itself blocked by the guard protecting that shape, and the workaround was to write the file with a non-Bash file-writing tool. This is a real false-positive class, it will recur for anyone editing this family of guidance, and it is NOT part of this record's deliverable -- it is reported separately to the dispatching lead for triage. It is noted here only because a future implementer of THIS record will very likely hit it while editing these same files, and should reach for a non-Bash write rather than concluding their edit is malformed.

=== SOURCE-STORE BOUNDARY ===

`.claude/**` is a gitignored, regenerated deploy artifact; a hand edit there is wiped by the next deploy and will appear to succeed while having no lasting effect. The owning extension is `core`: its `source_dir`, resolved from `<project-root>/.claude-extensions.json`, is `/home/benjamin/.config/nvim/agent-system/extensions/core`, so every edit target is `agent-system/extensions/core/**` and never a deployed `.claude/**` path, per `.claude/rules/source-store-deploy-boundary.md`. Redeploy afterwards via `bash .claude/scripts/deploy-headless.sh` and confirm `RESULT=landed_verify_clean`.

=== CROSS-REPO SITING NOTE -- A KNOWN AND ACCEPTED CONDITION ===

This record is filed in the BimodalLogic task space while its edit target resolves only under `/home/benjamin/.config/nvim/`. That mismatch is the same deliberate, previously approved condition carried by the sibling record `lean_plan_gate_collision_authoring_guidance`: the record sits beside the run that measured it. A migrator should treat it as a deliberate choice, not an authoring slip. Three records in the source-store repository's own task space bear on it and are named so a future reader finds them without a search: `migrate_mis_sited_agent_system_tasks` (the migration record for this class), `cross_repo_source_store_gate_blindness` (a prior conclusion-stage dispatch from this repository colliding with records filed in the source-store repository from identical issue entries), and `agent_system_task_siting_and_target_root` (which owns the authoring hole permitting this siting and the question of how a cross-repo record should declare file_scope). NO DEPENDENCY EDGE CAN EXPRESS ANY OF THIS -- those records live in a different repository's task space, so no dependency edge and no file_scope overlap gate spans the two systems. The coordination is a manual read.

=== DEPENDENCY EDGE, AND WHY IT IS AN EDGE RATHER THAN AN EXCLUSION ===

`agent-system/extensions/core/index-entries.json` is claimed by two other open records in this task space: `jq_rewrite_reserializes_json_record_files` and `bounded_block_edit_index_and_assert`, which already form a chain (the latter depends on the former). This record's `line_count` update lands in that same file, an unordered overlap. Per this repository's batching discipline, shared file territory is serialized by an explicit edge rather than excluded: this record therefore depends on `bounded_block_edit_index_and_assert`, extending the existing chain to three rather than racing a third writer into the same JSON file. Note that `jq_rewrite_reserializes_json_record_files` concerns `jq` rewrites RESERIALIZING whole JSON record files -- directly relevant to how this record's own `line_count` edit should be performed, which is a further reason to let it land first rather than to exclude it.

=== DELIVERABLE HYGIENE ===

Every edited file lies outside `specs/**`, so its prose must carry no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). The script names (`check-evidence-probes.sh`, `validate-bounded-waiter.sh`, `lint-agent-contracts.sh`), the shell tokens (`setsid`, `nohup`, `exec`, `$!`, `kill -0`, `disown`), the rule numbers and the section headings of the edited file are durable anchors and may be cited freely. The originating task number, the issue entry_id, the measured PID values and the specific probe count from the measured run may NOT appear in the guidance prose -- they live in this record only. State the condition as what a caller does and what the shell does, never as a narration of a past run.

=== ACCEPTANCE ===

(1) The guidance states the detach-form condition as a positive property of the launch -- that `$!` must be the writer itself -- rather than as a list of banned wrapper names, and it is reachable from Rule 2, whose assumption it makes explicit.
(2) It names `setsid` as a concrete breaking instance WITH its mechanism (it forks to lead a new process group), and names `nohup` as PID-transparent WITH its mechanism (it `exec`s), so the two are not conflated.
(3) It states the failure's observable signature: the waiter resolves almost immediately against a still-running writer, and the early read looks like a real, successful outcome.
(4) Both `nohup`-bearing passages identified above are byte-identical to their current text in the landed result.
(5) The generated-copy contract bullet is byte-identical to its current text, and the 27 agent-file copies are untouched; `lint-agent-contracts.sh` Check H still passes.
(6) `external-process-wait.md` carries no restatement of the condition.
(7) `index-entries.json` reflects the landed file: `line_count` for every file whose length changed agrees with the file as landed, and the file remains valid JSON parseable by `jq`.
(8) The guidance carries no task-number references, no record-versioning language, and no measured PID or probe-count values from the originating run.
(9) `bash .claude/scripts/deploy-headless.sh` reports `RESULT=landed_verify_clean` afterwards.
(10) The completion summary states whether a mechanical hook backstop for the forking-wrapper shape is worth proposing as a follow-up.

=== PROVENANCE ===

Raised during orchestration of the ladder-cell presentation design-decision record and approved at the orchestrate-lead level as an agent-system change request, dispatched through the conclusion stage's agent-system channel. The originating entry is `specs/819_ladder_cell_presentation_design_decision/issues.jsonl`, entry_id `iss_1792337390065_iAkAgQ` (class `tooling`, severity minor, resolution `worked_around`). The four-form PID measurement in this record was performed fresh during task creation, not copied from the originating run, which measured only the failing form.

=== FOLDED-IN CHANGE REQUEST: THE PID MUST CROSS THE BASH-CALL BOUNDARY ===

Folded into this record by /orchestrate's conclusion stage (agent-system channel) during session
`sess_1793842874_bc66e8`, originating task 855, issue entry_id `iss_1793844057182_bHlVYf`, class
`tooling-friction`, severity `minor`. Folded here rather than filed as a fourth claimant because
this record already owns both edit targets in its `file_scope`
(`agent-system/extensions/core/context/patterns/bounded-build-waiter.md` and
`agent-system/extensions/core/index-entries.json`), is unstarted, and its subject IS the
launch-side fidelity of the captured PID. The addition below is the same `$!` capture followed one
step further: across a Bash-call boundary.

THE GAP, MEASURED BY READING THE FILE. `bounded-build-waiter.md`'s
`### Sizing a Wait Near the Per-Call Ceiling` section already prescribes the multi-call form in
full -- "launch once, capturing `pid`, then issue a *sequence* of separate bounded calls, each
gated on `kill -0 "$pid"` and sized safely under the ceiling" -- and `external-process-wait.md`
Rule 1's sub-case 3b already redirects to it by name. So the SEQUENCE rule is not missing and must
not be re-derived or restated. What is missing is the one mechanical step that makes the sequence
executable: HOW `$pid` reaches the second call. Bash-tool shell state does not persist across
calls, so a `pid=$!` captured in the launching call is simply gone by the next one, and the
section's own `kill -0 "$pid"` is unresolvable as literally written for any caller who follows it
across a real call boundary. The fix is to state the persistence step: redirect the writer's
stdout to a log, write `$!` to a PID file in the same command, and in each following call re-read
the PID from that file before the `kill -0` loop.

THE PRECEDENT IS ALREADY IN-TREE AND IS THE MODEL TO CITE. `skills/skill-orchestrate/SKILL.md`
Move 1 already implements exactly this, conformingly:

  nohup bash .claude/scripts/orchestrate-cycle-plan.sh ... >"$cycle_log" & echo $! > "$cycle_log.pid"
  pid=$(cat "$cycle_log.pid")
  timeout 540 bash -c 'while kill -0 "$1" 2>/dev/null; do sleep 10; done' _ "$pid"

and that file's Move 3 names it a reusable idiom ("Same nohup/pid-capture/bounded-kill-0 idiom").
Note for consistency with this record's own four-form measurement: that form's `nohup` is
PID-transparent (form (b)), so `echo $!` writes the writer's own PID to the file and the form is
correct. This is also why the two subjects belong in one record -- a PID file is only as good as
the `$!` that fed it, and a forking wrapper (form (c)/(d)) poisons the file just as it poisons an
in-shell `pid` variable, except that the PID file makes the wrong value durable and re-read on
every subsequent call.

=== A CLAIM IN THE CHANGE REQUEST THAT MUST NOT BE PROPAGATED: THERE IS NO 180s THRESHOLD ===

READ THIS BEFORE WRITING ANY PROSE. The originating issue entry states the gate "exceeds the Bash
tool's 180s auto-background threshold." MEASURED: that threshold does not exist. `grep` for
`180s` across the entire source store returns NOTHING, and the documented contract -- stated in
`external-process-wait.md` Rule 1 step (2) and again in this file's own canonical-idiom section --
is a Bash-tool `timeout` parameter DEFAULTING to `120000`ms (120s) with a CEILING of `600000`ms
(600s). The harness auto-backgrounds at whatever that parameter is set to, so the operative number
is 120s when the caller leaves the default alone and 600s when the caller raises it. 180 is
neither.

THE CONSEQUENCE IS SUBSTANTIVE, NOT PEDANTIC. The originating gate runs roughly 5 minutes (~300s).
That FITS under the 600s ceiling, so it is sub-case 3a in `external-process-wait.md` Rule 1's
terms -- "raising the parameter is sufficient" -- and is correctly resolved by ONE bounded
foreground call with the tool `timeout` parameter raised to `600000`, not by the two-call form at
all. The friction recorded in the originating entry is therefore best explained as the tool
`timeout` parameter being left at its `120000` default, which is precisely the failure step (2) of
that rule exists to prevent. The two-call sequence genuinely IS required only for a job that
cannot fit under 600s even once sized (sub-case 3b).

SO DO NOT WRITE THIS AS A THRESHOLD RULE. Specifically, the guidance MUST NOT say, in any phrasing,
that a gate exceeding some fixed number of seconds needs the multi-call form. That would (i)
enshrine a number the harness does not implement, (ii) contradict this file's and
`external-process-wait.md`'s own 120/600 arithmetic, and (iii) push callers toward the strictly
more complex detached form for jobs a single raised-parameter call handles correctly, which
inverts the canonical-idiom section's standing preference for the simpler foreground form. State
the PID-persistence step as a property of the multi-call sequence WHEREVER that sequence is
already warranted -- i.e. governed by the existing 3a/3b split -- and let the existing sub-case
split keep deciding when it is warranted.

=== THE "GATES VERSUS BUILDS" FRAMING IS ALSO NOT A REAL GAP ===

The change request argued the sequence rule is stated for long-running BUILDS but not for
long-running GATES. MEASURED: the section is already job-generic -- it opens on "A job whose
expected duration approaches the Bash tool's own per-call ceiling," and its second paragraph
explicitly names "a local verification/gate/build/test process." Gates are already inside its
scope. Do NOT add a gates-specific carve-out, a parallel gate paragraph, or a restatement scoped
to gates; that would create exactly the kind of second home this file's
`### Item 1 Ruling: One Shared Home, Rejected Candidates Recorded` section forbids. The addition
is one mechanism (PID persistence), not a new audience.

=== SCOPE BOUNDARIES INHERITED UNCHANGED ===

Every DO-NOT already in this record continues to bind this addition, and two bear on it directly:
  - The `## Canonical Agent-Contract Bullet (Generated-Copy Source)` section stays byte-identical.
    Its MUST half already names "a captured `pid=$!`, a `kill -0` liveness loop, and an outer
    `timeout N`" and binds its 27 carrier copies VERBATIM under `lint-agent-contracts.sh` Check H.
    Adding a PID-file clause there converts this into a 28-file synchronized edit. DO NOT.
  - `external-process-wait.md` carries no restatement. Its sub-case 3b already points here by
    name, so it inherits this addition automatically.
Edit target is the source store, never the deployed tree: `.claude/**` is a gitignored, disposable
deploy artifact regenerated from the store, so a hand edit there appears to succeed and is wiped
by the next regeneration (`.claude/rules/source-store-deploy-boundary.md`). `source_dir` resolves
per-extension from `<project-root>/.claude-extensions.json` at `.extensions.core.source_dir` --
re-derive with `jq -r '.extensions.core.source_dir' .claude-extensions.json`, currently
`/home/benjamin/.config/nvim/agent-system/extensions/core` -- so every edit lands under
`agent-system/extensions/core/**`.

=== ADDITIONAL ACCEPTANCE CRITERIA (joining this record's existing list) ===

(11) `bounded-build-waiter.md`'s `### Sizing a Wait Near the Per-Call Ceiling` section states the
     PID-persistence step for the multi-call sequence: stdout to a log, `$!` written to a PID file
     in the same command, and the PID re-read from that file in each following call before its
     `kill -0` loop -- with the reason stated (Bash-tool shell state does not survive a call
     boundary, so an in-shell `pid` variable is unavailable to the next call).
(12) The guidance names NO fixed auto-background threshold in seconds, and in particular does not
     mention 180s. Any number it cites for the tool `timeout` parameter is `120000`ms (default) or
     `600000`ms (ceiling), consistent with `external-process-wait.md` Rule 1 step (2).
(13) The existing 3a/3b sub-case split remains the sole arbiter of WHEN the multi-call sequence is
     warranted; the addition changes only HOW it is executed. No gates-specific carve-out is
     added.
(14) The interaction with this record's primary subject is stated once: the PID written to the
     file must be the writer's own, since a forking detach wrapper makes a wrong PID durable
     across every subsequent call.
(15) Guidance prose carries no task numbers, no entry ids, and no record-versioning language
     (`.claude/rules/no-task-references-in-deliverables.md`,
     `.claude/rules/no-record-versioning-in-deliverables.md`). Durable anchors -- section
     headings, `skill-orchestrate/SKILL.md`, the shell tokens, the rule numbers -- may be cited
     freely.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #822 (project_name `bounded_waiter_detach_form_pid_fidelity`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 2 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
PARENT: source-repository parent #819 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

---

### 540. Record five measured lean4 facts: the decide-synthesis working form, the axiom-free maxRecDepth remedy, the probe guard's total arithmetic, instance synthesis at a coerced carrier, and structural recursion not reducing by rfl
- **Effort**: low
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 399, Task 536, Task 539

**Description**: Record three measured Lean authoring and probe-guard facts from one evidence-probe implementation round: the working form for a `Decidable` instance under nested `Finset` binders, the axiom-free `set_option maxRecDepth` remedy and its first precedent in this probe collection, and the arithmetic behind the evidence-probe guard's printed probe total.

NOTHING IS BROKEN AND THIS IS NOT A DATA-REPAIR RECORD. All three facts were measured during one implementation round and all three were already handled in that round: the synthesis failure was resolved in the probe source, the recursion budget was raised in the probe file, and the off-by-one was in a plan's predicted output rather than in the guard. `scripts/check-evidence-probes.sh` is CORRECT as it stands -- its total is right and the prediction was wrong -- so do NOT change the script, its arrays, or any probe file. This record's entire deliverable is prose plus index wiring.

=== ITEM A -- `Decidable` SYNTHESIS UNDER NESTED Finset BINDERS (the first thing an implementer hits) ===

MEASURED. The first compile of a pinned Challenge block failed on exactly one `Decidable` synthesis. The box clause, written as a nested iff under two `Finset` binders, would not synthesize:

    decide (forall x in R, forall psi in closure, isBox psi -> (psi in x.2.1 <-> forall y in R, argOf psi in y.2.1))

Two changes resolved it and recompiled to exit 0: pushing the INNER universal into its own `decide` and comparing `Bool`s rather than leaving it inside the iff, and factoring the stab clause into a named `stabOk` helper rather than inlining it.

THE DURABLE LESSON TO RECORD. Capture the WORKING FORM, not merely the failure: a decidable clause of the shape "for every element of a Finset, a membership test iff a further Finset-quantified membership test" should be written with the inner quantifier decided separately and the two `Bool`s compared, and a multi-clause structure predicate should factor each clause into a named helper. The guidance should say WHY this is worth pre-empting rather than discovering: this shape is the first thing an implementer meets on the `stab`/`box` fields of a structure predicate over a closure, so a plan that pins such a predicate should pin the working form rather than the natural-looking nested-iff form.

=== ITEM B -- `set_option maxRecDepth` IS AXIOM-FREE, AND IS NOW PRECEDENTED HERE ===

MEASURED. Six component `decide`s of one certificate acceptance theorem (`certLoc`/`certBiInf`/`certFwd`/`certBwd`/`certStab`/`certBox` over a three-element candidate relation) all overran the default `maxRecDepth` of 512. The carrier was never enumerated -- the anticipated "`decide` over a 2^18 x 8 space" hazard did not fire at all; this was purely a kernel stack budget on reducing a closure literal and its membership tests. The remedy was a file-level `set_option maxRecDepth 20000` carrying a comment recording that it adds no axiom.

THE DURABLE LESSON TO RECORD, in two parts:

  - `set_option maxRecDepth <n>` is an AXIOM-FREE remedy: it raises an elaboration/kernel recursion budget and adds nothing to a declaration's axiom set, UNLIKE `native_decide`, which does. The contrast with `native_decide` is the load-bearing part and should be stated explicitly, because the two look like interchangeable "make `decide` finish" moves and are not: one is free, the other changes what the result certifies.
  - The hazard it addresses is DISTINCT from search-space size. A budget overrun on reducing a literal and its membership tests can fire even when the carrier is never enumerated, so a plan that has ruled out the large-search-space hazard has NOT thereby ruled out this one. Before this round no probe in the collection had a `maxRecDepth` precedent; it now has one, which is worth saying so a later author treats the option as established practice in this collection rather than a novel escape hatch.

A PLACEMENT NOTE, to check before writing: `context/project/lean4/domain/lean4-syntax.md` already mentions `set_option maxRecDepth` -- but only in the narrow context of where a docstring may sit relative to a `set_option ... in` prefix, which is a different subject. Decide whether item B lands in `patterns/tactic-patterns.md` beside the `### decide` material or beside that existing mention, and do not leave two divergent statements of the same fact in the two files; a pointer from one to the other is preferable to a second copy.

=== ITEM C -- THE EVIDENCE-PROBE GUARD'S PRINTED TOTAL IS THE SUM OF TWO ARRAYS ===

MEASURED. A phase's Scope Hypothesis predicted that the `WIRED` array in `scripts/check-evidence-probes.sh` would go from 37 to 38 entries (CONFIRMED by measurement) and inferred that the guard would therefore report "all 38 wired probe(s) compile". It reports "all 39": the script computes `wired_total` as `WIRED` plus the one-entry `WIRED_REPO` array (the archived fmp-hypothesis probe, cited by its task-directory path). The array figures were exactly as predicted; only the derived printed total was wrong, by exactly the size of `WIRED_REPO`.

THE DURABLE LESSON TO RECORD. State that the guard's printed "all N wired probe(s) compile" total is the SUM of the `WIRED` and `WIRED_REPO` arrays, so a prediction of the printed total from the `WIRED` count alone is short by the size of `WIRED_REPO`. Verify the current `WIRED_REPO` size against the script rather than carrying the figure from this record, and prefer stating the relationship (sum of both arrays) over any particular numbers, which drift as probes are added.

A SITING NOTE FOR THIS ITEM, which differs from A and B. The script is this repository's own (`scripts/check-evidence-probes.sh`), not an agent-system file, and `scripts/README.md` already carries a one-row description of it -- extending that row is the smallest edit that puts the fact where a reader of the script will find it, and it is an ORDINARY REPOSITORY EDIT with no source-store boundary implication. The alternative home is a lean-extension context file, serving the plan author who writes a Scope Hypothesis about the guard's output; `context/patterns/task-abandon-mode.md` and `skills/skill-todo/SKILL.md` already mention the `WIRED_REPO` form for a different purpose (re-pointing a guard that cites a file by its task-directory path) and are NOT the right home for counting semantics. Both candidate paths are in `file_scope`; choose one, or state the fact in the repository row and add a pointer from the lean side. If a third path is chosen, widen `file_scope` first.

=== WHY ONE RECORD RATHER THAN THREE ===

All three facts come from the same implementation round, all three are one-to-three-sentence additions to files that already exist, and each alone is far too small to carry a record's overhead. A and B share a single edit surface (the `### decide` material in `patterns/tactic-patterns.md`) and would collide there if filed separately with nothing to serialize them. C has a different edit surface and no overlap with A or B, but is a single clause. The guidance must state the three as three separately checkable facts, not blur them into one "watch out for `decide`" paragraph.

=== DEPENDENCY ===

This record depends on the lean plan-authoring Challenge-block contract record (task 813), for a mechanical reason: both edit the lean extension's `index-entries.json` (813 updates `challenge-snapshot.md`'s `line_count`, this record updates `tactic-patterns.md`'s), and an unordered overlap on that file is exactly the collision a dependency edge exists to serialize. There is no logical dependency between the two bodies of guidance.

=== SOURCE-STORE BOUNDARY, AND ITS RESOLUTION STEP ===

Items A and B are agent-system edits. `.claude/**` in this repository is a gitignored, regenerated deploy artifact: a hand edit there is wiped by the next deploy and will appear to succeed while having no lasting effect (`.claude/rules/source-store-deploy-boundary.md`). Those edits land in the source store at the path mirroring the deployed one, never under `.claude/**`.

RESOLVE THE SOURCE STORE BEFORE EDITING, AND DO NOT ASSUME A PATH. This repository's `<project-root>/.claude-extensions.json` has NO `source_dir` key at all -- its only top-level keys are `extensions` and `version` -- so the documented resolution step does not yield a path here. The convention adjacent records use, and which is present on this machine, is `/home/benjamin/.config/nvim/agent-system/extensions/lean`; confirm it holds before writing, and if the source store is unreachable or ambiguous, REPORT THAT AND STOP rather than falling back to editing the deploy tree. The owning extension for both agent-system paths in `file_scope` is `lean`, not `core`.

Item C's `scripts/README.md` option is a plain edit in THIS repository and carries no source-store implication; the boundary rule governs only the agent-system paths.

After the agent-system edits, redeploy via `bash .claude/scripts/deploy-headless.sh` and confirm `RESULT=landed_verify_clean`.

=== WIRING ===

`context/project/lean4/patterns/tactic-patterns.md` has an entry in the lean extension's `index-entries.json` carrying a `line_count` (and `keywords`), both of which must agree with the file as landed. If `lean4-syntax.md` is edited instead or as well, its entry needs the same treatment. No new context file is expected; if one is created, it needs its own entry plus at least one referrer reachable by a reader who does not already know its name.

=== DELIVERABLE HYGIENE ===

Every edited file lies outside `specs/**`, so its prose must carry no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). Durable anchors that MAY be cited freely: the option spelling `set_option maxRecDepth`, `native_decide`, `decide`, `Decidable`, `Finset`, `Bool`, the script name `scripts/check-evidence-probes.sh`, the array names `WIRED` and `WIRED_REPO`, the variable name `wired_total`, and the guard's printed string shape. The illustrative clause in item A may be shown as a generic shape with ordinary binder names; the run's own identifiers (`certLoc`/`certBiInf`/`certFwd`/`certBwd`/`certStab`/`certBox`, `stabOk` as a specific declaration, the specific closure and candidate-relation names) MUST NOT appear, nor may the measured array figures (37/38/39), the measured carrier-size hazard figure, the originating task numbers or the issue entry_ids -- those live in this record only. `set_option maxRecDepth 20000` may be cited as an illustrative value, stated as an example rather than as a required constant.

=== CROSS-REPO SITING NOTE ===

As with the companion record, this one is filed in the BimodalLogic task space while items A and B resolve only under `/home/benjamin/.config/nvim/`. That is a deliberate, known condition -- the record sits beside the run that measured the facts -- not an authoring slip. The source-store repository's own task space holds adjacent records on exactly this condition (`migrate_mis_sited_agent_system_tasks`, `agent_system_task_siting_and_target_root`, `cross_repo_source_store_gate_blindness`). No dependency edge can span the two task spaces; the coordination is a manual read. Item C, being a repository-local edit, is unaffected.

=== ACCEPTANCE ===

(1) Item A's guidance gives the WORKING form (inner quantifier decided separately with `Bool`s compared; each clause factored into a named helper) and says why it is worth pinning in advance, rather than only reporting that the nested-iff form fails.
(2) Item B's guidance states that `set_option maxRecDepth` adds no axiom, states the explicit contrast with `native_decide`, and states that a budget overrun is a distinct hazard from search-space size -- so ruling out a large enumeration does not rule it out.
(3) Item B's fact is stated in ONE place, with a pointer rather than a second copy if both `tactic-patterns.md` and `lean4-syntax.md` are reachable homes.
(4) Item C's text states that the guard's printed total is the sum of `WIRED` and `WIRED_REPO`, and states the relationship rather than relying on figures that drift; the current `WIRED_REPO` size was verified against the script.
(5) The three facts are presented as three separately checkable statements.
(6) `scripts/check-evidence-probes.sh`, its arrays and every probe file are unchanged.
(7) Agent-system edits landed in the resolved source store at mirroring paths; no file under `.claude/**` was hand-authored.
(8) Every edited indexed file's `index-entries.json` `line_count` (and `keywords`, where touched) agrees with the file as landed.
(9) The prose carries no task-number references, no record-versioning language, and none of the run-specific identifiers or figures listed under DELIVERABLE HYGIENE.
(10) `bash .claude/scripts/deploy-headless.sh` reports `RESULT=landed_verify_clean`.

=== PROVENANCE ===

Raised during orchestration of the realizable-type adequacy / countdown-profile probe (task 809) and approved at the orchestrate-lead level as an agent-system change request, dispatched through the conclusion stage's agent-system channel. All three originating entries are in `specs/809_realizable_type_adequacy_countdown_profile/issues.jsonl`: item A is entry_id `iss_1792222011856_qMPlOk` (class `lean-elaboration`, severity minor), item B is entry_id `iss_1792223234777_xNq0su` (class `tactic-budget`, severity minor), item C is entry_id `iss_1792224038265_EsUSH3` (class `scope-hypothesis-miss`, severity minor). The lead classified all three as knowledge-capture items; the aggregator supplied no `suggested_channel_hints` for any of them, so no hint was overridden.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #814 (project_name `lean_decide_authoring_and_probe_guard_facts`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 3 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
SCOPE ENTRIES NOT CARRIED (they resolve only in the source repository, and are FIXTURES rather than edit
targets here): scripts/README.md. Read them repo-qualified to /home/benjamin/Projects/BimodalLogic/.
PARENT: source-repository parent #809 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

=== ADDED SCOPE (2026-11-09): TWO FURTHER MEASURED ELABORATION FACTS, SAME FILES ===

Two more measured lean4 facts are folded into this record rather than filed separately. The
backlog-reconciliation audit returned `duplicate-of-open` against this record with mechanical class
EXACT -- the proposed file_scope was identical to this record's own, all three paths -- and this
record is the established record-the-measured-facts bucket for exactly these two context files. A
third record over the same file pair would race it, which is the hazard a sibling record in this
backlog already documents at length. Both facts were verified ABSENT from the whole source store
before folding, by searching every relevant term (`inferInstanceAs`, `reducible transparency`,
`discrimination tree`, `brecOn`, `equation compiler`, `equation lemma`), which returned nothing.

PROVENANCE. Completed Lean work in the consumer repository /home/benjamin/Projects/BimodalLogic,
task directory specs/897_universal_cover_oriented_forest_two_way_bounded, raised during an
orchestrate conclusion stage and approved at the lead level as an agent-system change request.
Citations by entry_id: iss_1794261778524_FaBz8T (fact 4), iss_1794264437834_r64t14 (fact 5).

FACT 4 -- A CLASS APPLIED AT A COERCED CARRIER DOES NOT SYNTHESISE; THE REMEDY IS POSITIONAL.
Instance search runs at REDUCIBLE transparency. When a structure's carrier field is not
SYNTACTICALLY the underlying type, the discrimination tree does not see through the projection, so
an instance of a class at that coerced carrier is invisible to instance search and does not
synthesise -- even though it is provably available and typechecks when supplied. Observed:
`SuccOrder (coe intOrder)` failed to synthesise because the order's carrier field is not
syntactically the integer type for discrimination-tree purposes (recorded at a declaration site in
FormalSystem/Semantics/ShiftSet.lean). The remedy is to pass the instances POSITIONALLY at the
application site via `inferInstanceAs`, which elaborates at default transparency. State the
consequence for a signature, not only the workaround: a theorem taking such classes as
instance-implicit binders cannot be applied at a coerced carrier by unification alone, so EVERY
application site at that carrier must supply them. Cite the existing worked call sites in the
consumer repository as the pattern rather than inventing an example, and name the diagnostic shape
-- a failed-to-synthesize error for an instance the reader knows exists -- so a reader recognises
the condition before reaching for a workaround.

FACT 5 -- A DEF BY STRUCTURAL RECURSION OVER A MULTI-INDEX INDUCTIVE DOES NOT REDUCE BY `rfl`.
The equation compiler routes such a definition through `brecOn`, so it does NOT reduce at its own
constructors by `rfl`, and every proof that assumed it would fails. The remedy is simp-tagged
equation lemmas, one per constructor, each proved by `simp` on the definition, which restores the
reductions; downstream proofs then use `simp` rather than `rfl` for every equation of that
definition. STATE THE DISCRIMINATING OBSERVATION, because it is what makes this checkable rather
than a vague warning: a NON-RECURSIVE sibling definition over the same inductive DOES still reduce
by `rfl`. The trigger is the recursion, not the inductive's shape, so a reader can tell which of
two neighbouring definitions is affected without experiment. Observed: a walk-length function by
structural recursion over a three-index inductive needed three such lemmas, while the
non-recursive parent function beside it reduced normally.

SITING FOR THESE TWO. Both are elaboration behaviour rather than tactic technique, which argues
for the lean4 syntax-and-elaboration file; fact 5's remedy and the `simp`-not-`rfl` discipline it
imposes downstream are tactic guidance, which argues for the tactic-patterns file. Decide the split
during planning and record the rejected alternative. Do not write the same fact into both files:
one carries it, the other points at it if it needs to.

NO SCOPE WIDENING. Both facts land inside this record's already-declared file_scope -- the two
context files plus the index -- so no file_scope change is required for this fold. The sibling
record `lean4_context_three_measured_gotchas` also claims the syntax file and the index; read its
landed state first and prefer adding to a section it has already created over opening a parallel
one about elaboration behaviour.

DELIVERABLE HYGIENE FOR THESE TWO, as for the rest of this record. The class names,
`inferInstanceAs`, `brecOn`, `rfl`, `simp` and the transparency setting are durable anchors and may
be cited in the guidance prose; the originating task number and the issue entry_ids may NOT -- they
live in this record only.

---

### 539. State the precedence and snapshot-prerequisite rules for a lean plan's pinned Challenge block
- **Effort**: low
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 399
- **Research**: [539_lean_plan_challenge_block_authoring_contract/reports/01_plan_challenge_block_authoring_contract.md]
- **Plan**: [539_lean_plan_challenge_block_authoring_contract/plans/01_plan-challenge-block-authoring-contract.md]
- **Summary**: [539_lean_plan_challenge_block_authoring_contract/summaries/01_plan-challenge-block-authoring-contract-summary.md]

**Description**: Close two plan-authoring contract gaps that a lean plan's pinned `## Lean Challenge Statements` block makes possible: that a plan may state a Verification criterion contradicting its own pinned block, and that a plan may name `lean-challenge-snapshot.sh --check` in a phase's Verification without ever scheduling the snapshot that check requires.

NOTHING IN EITHER REPOSITORY IS BROKEN, AND THIS IS NOT A DATA-REPAIR RECORD. Both gaps were observed during one implementation run and both were resolved inside that run -- the contradiction was resolved in favour of the pinned Challenge order, and the unrunnable advisory check was replaced by a stronger self-contained substitute. `lean-challenge-snapshot.sh`, `plan-compliance.md`, `plan-format.md` and the originating probe are all correct as they stand; do not re-edit the script and do not change its exit-code behaviour. This record's entire deliverable is plan-authoring prose plus its index wiring.

=== ITEM 1 -- A VERIFICATION CRITERION THAT CONTRADICTS THE PLAN'S OWN PINNED BLOCK ===

MEASURED. A plan's Phase 4 Verification required that `cert_accepts_Rchi` precede every theorem whose statement is a negation or an inequality, "checked by line number". That same plan's pinned `## Lean Challenge Statements` block itself ordered two negative statements BEFORE `cert_accepts_Rchi`: an inequality (`au_lfp_ne_eu_lfp_on_exit_graph`) and a `= false` conjunction (`chi_closure_box_snce_stab_free`). The two instructions could not both be satisfied. The implementer resolved it in favour of the pinned Challenge order, on the ground that Statement Fidelity governs the contract, and honoured the non-vacuity-before-negation discipline for every negative statement ABOUT the certificate and the candidate sets (`rev_eu_lfp_empty`, `cert_rejects_Rev`, `profR_separates_gate6_pair`), all of which follow `cert_accepts_Rchi`.

THE DURABLE LESSON TO RECORD, as two separately checkable conditions:

  (a) A PRECEDENCE RULE for the divergence case: when a plan's own Verification prose and its pinned `## Lean Challenge Statements` block disagree about declaration order (or about anything else the block fixes), the pinned block wins. The reason is mechanical rather than stylistic and the guidance should give it: the block is pinned before implementation and is immutable by design thereafter -- `plan-compliance.md`'s Statement Fidelity section already forbids quietly editing a recorded Challenge to match what was implemented -- whereas a Verification criterion is ordinary plan prose. An implementer who resolves such a divergence the other way has silently edited the contract.

  (b) AN AUTHORING PROHIBITION, so the divergence is not created in the first place: a plan author who pins a Challenge block MUST NOT then write an order-dependent Verification criterion (a "precedes", "follows", or "checked by line number" criterion) whose required order differs from the order of declarations in that block. The block is the order of record; a criterion restating it adds nothing and a criterion contradicting it is unsatisfiable as written.

The guidance should also say what an implementer does when it happens anyway, since this gap cannot be fully closed by authoring discipline alone: resolve in favour of the pinned block, and record the divergence rather than silently choosing. That is what the measured run did.

=== ITEM 2 -- `--check` NAMED IN A PHASE THAT HAS NO MANIFEST TO CHECK AGAINST ===

MEASURED. A plan's Phase 6 Verification named `lean-challenge-snapshot.sh --check {N} .` as an advisory step. The plan round had pinned its Challenge block in the plan file but had never taken a snapshot, so no manifest existed and the script exited 71 with "no manifest found at specs/{NNN}_{SLUG}/challenge/manifest.json -- run the snapshot (without --check) first". The criterion was therefore unmeetable exactly as written. The implementer substituted a stronger, self-contained check: a mechanical declaration-by-declaration diff of the probe against the plan's own `## Lean Challenge Statements` block, reporting every declaration present and zero signature mismatches. Because `--check` is advisory-only (`plan-compliance.md`, "Mechanical check"; `challenge-snapshot.md`, "Gate Strength: Advisory Only"), the substitution did not affect `verification_passed`.

THE DURABLE LESSON TO RECORD. Pinning a Challenge block in a plan file and taking a Challenge snapshot are two different acts, and only the second produces the manifest `--check` reads. State the rule in both directions so a plan author can satisfy it either way:

  - If any phase's Verification names `--check`, an earlier step in the same plan MUST run `lean-challenge-snapshot.sh` WITHOUT `--check` to create the manifest. That snapshot is an explicit plan step, not something the pinned block causes to happen.
  - Otherwise the plan MUST NOT name `--check` at all. A criterion naming a check that cannot run is not an advisory check, it is dead prose.

The guidance should also record the sanctioned fallback, since a plan that pins a block but takes no snapshot still has a verifiable statement contract: a declaration-by-declaration diff of the implemented declarations against the plan's own pinned block is a legitimate self-contained substitute for `--check`, with the same advisory standing.

=== ONE RESEARCH NOTE, TO CONFIRM RATHER THAN ASSUME ===

`challenge-snapshot.md`'s exit-code table gives `71` as "Config error -- identifier-set mismatch between `## Lean Challenge Statements` and `**Goals**:`, or an identifier resolvable by neither R1 nor R2". The observed no-manifest-under-`--check` case also exits `71` but is not among that row's named meanings. Confirm this against the script itself. If the case is genuinely unlisted, add it to the row's meanings -- a documentation addition only. Do NOT introduce a new exit code and do NOT otherwise change the script.

=== SITING, AND THE ONE OPEN QUESTION ===

The approved siting is the lean extension's source store, in the two files that already own this material:

  - `rules/plan-compliance.md`, whose "Statement Fidelity" section already states that a recorded Challenge's signatures are part of the contract and already forbids quietly editing the recorded Challenge. Item 1's precedence rule is the same principle applied to order, and belongs beside it.
  - `context/project/lean4/domain/challenge-snapshot.md`, which owns the snapshot/manifest mechanism, the `--check` mode and the exit-code vocabulary. Item 2's prerequisite and the research note above belong there.

THE OPEN QUESTION, to resolve in research rather than assume: the `## Lean Challenge Statements` section format itself is defined in CORE's `context/formats/plan-format.md`, and the plan author -- the reader item 1(b) and item 2 are written for -- is most likely to meet the rule there. That file is core-owned, and several core paths are claimed by other open records. If research concludes either item's natural home is `plan-format.md` (or core's `agents/planner-agent.md`), RAISE IT and widen `file_scope` via `update-task-status.sh` first; do NOT silently edit core. Writing the rule in the lean extension and adding a single pointer line from the core file is also acceptable, and is the cheaper option if it is available.

IF A DIFFERENT FILE PATH IS CHOSEN THAN THE ONES IN file_scope, WIDEN file_scope FIRST rather than writing into an unlisted location silently.

=== SOURCE-STORE BOUNDARY, AND ITS RESOLUTION STEP ===

`.claude/**` in this repository is a gitignored, regenerated deploy artifact: a hand edit there is wiped by the next deploy and will appear to succeed while having no lasting effect (`.claude/rules/source-store-deploy-boundary.md`). Every agent-system edit in this record lands in the source store at the path mirroring the deployed one, never under `.claude/**`.

RESOLVE THE SOURCE STORE BEFORE EDITING, AND DO NOT ASSUME A PATH. This repository's `<project-root>/.claude-extensions.json` has NO `source_dir` key at all -- its only top-level keys are `extensions` and `version` -- so the documented resolution step does not yield a path here. The convention adjacent records use, and which is present on this machine, is `/home/benjamin/.config/nvim/agent-system/extensions/lean` for the lean extension and `.../extensions/core` for core; confirm it holds before writing, and if the source store is unreachable or ambiguous, REPORT THAT AND STOP rather than falling back to editing the deploy tree. The owning extension for every path in `file_scope` is `lean`, not `core`.

After editing, redeploy via `bash .claude/scripts/deploy-headless.sh` and confirm `RESULT=landed_verify_clean`.

=== WIRING ===

`context/project/lean4/domain/challenge-snapshot.md` has an entry in the lean extension's `index-entries.json` carrying a `line_count`, which must agree with the file as landed; update it. `rules/plan-compliance.md` is a rule and has no index entry, so it needs none. No new context file is expected -- both items extend files that already exist and are already reachable -- but if a new file is created instead, it needs its own `index-entries.json` entry and at least one referrer, because an unreferenced guidance file is not guidance.

=== DELIVERABLE HYGIENE ===

Every edited file lies outside `specs/**`, so its prose must carry no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). Durable anchors that MAY be cited freely in the prose: the script name `lean-challenge-snapshot.sh`, the flag spellings (`--check`, `--force`), the exit codes (`65`, `71`, `73`), the section names (`## Lean Challenge Statements`, `**Goals**:`), the manifest path shape `specs/{NNN}_{SLUG}/challenge/manifest.json`, and the file names of the guidance's own neighbours. Things that MUST NOT appear in the prose: the originating task numbers, the issue entry_ids, the specific declaration names from the measured run (`cert_accepts_Rchi`, `au_lfp_ne_eu_lfp_on_exit_graph`, `chi_closure_box_snce_stab_free`, `rev_eu_lfp_empty`, `cert_rejects_Rev`, `profR_separates_gate6_pair`) and the measured declaration count -- those live in this record only. State the guidance as what a plan author does and what the implementer does on divergence, never as a narration of a past run.

=== CROSS-REPO SITING NOTE -- A KNOWN AND ACCEPTED CONDITION, NOT A DEFECT TO FIX HERE ===

This record is filed in the BimodalLogic task space while its edit target resolves only under `/home/benjamin/.config/nvim/`. That mismatch is deliberate: the record sits beside the run that measured the gaps. A migrator should treat it as a deliberate choice, not an authoring slip. The source-store repository's own task space holds adjacent records bearing on exactly this condition -- `migrate_mis_sited_agent_system_tasks`, `agent_system_task_siting_and_target_root`, and `cross_repo_source_store_gate_blindness` (the last documents a prior conclusion-stage dispatch from this repository colliding with records filed in the source-store repository from identical issue entries, and is worth reading before executing this record). NO DEPENDENCY EDGE EXPRESSES ANY OF THIS AND NONE CAN: those records live in a different repository's task space, so neither a dependency edge nor a file_scope overlap gate can span the two systems. The coordination is a manual read.

=== ACCEPTANCE ===

(1) The guidance states item 1's precedence rule (pinned block wins over contradicting Verification prose) WITH its mechanical reason, and states item 1(b)'s authoring prohibition against order-dependent criteria that contradict the pinned block, as two separately checkable conditions rather than one blurred paragraph.
(2) It states what an implementer does when the divergence occurs anyway: resolve in favour of the pinned block and record the divergence.
(3) It states item 2's rule in both directions -- snapshot scheduled as an explicit earlier step, or no `--check` criterion at all -- and names the declaration-by-declaration diff against the plan's own pinned block as the sanctioned self-contained substitute with the same advisory standing.
(4) The no-manifest-under-`--check` behaviour has been confirmed against the script, and if it was genuinely absent from the `71` row's named meanings it is now listed there. The script itself is unchanged.
(5) Every edit landed in the resolved source store at the mirroring path; no file under `.claude/**` was hand-authored.
(6) `challenge-snapshot.md`'s `index-entries.json` `line_count` agrees with the file as landed; any new file created instead carries its own entry plus at least one referrer.
(7) The prose carries no task-number references, no record-versioning language, and none of the run-specific declaration names or counts listed under DELIVERABLE HYGIENE.
(8) `bash .claude/scripts/deploy-headless.sh` reports `RESULT=landed_verify_clean`.
(9) If either item was relocated to a core home, that was raised and `file_scope` widened first, and the destination is stated in the completion summary.

=== PROVENANCE ===

Raised during orchestration of the realizable-type adequacy / countdown-profile probe (task 809) and approved at the orchestrate-lead level as an agent-system change request, dispatched through the conclusion stage's agent-system channel. Both originating entries are in `specs/809_realizable_type_adequacy_countdown_profile/issues.jsonl`: item 1 is entry_id `iss_1792222421761_2rrBDK` (class `plan-internal-tension`, severity minor), item 2 is entry_id `iss_1792223916681_ZOvV6R` (class `missing-prerequisite`, severity minor). The lead classified both as genuine agent-system contract gaps; the aggregator supplied no `suggested_channel_hints` for either, so no hint was overridden.

=== CORROBORATION FOR ITEM 2, FROM A SECOND INDEPENDENT RUN ===

ITEM 2 recurred independently during orchestration of the ladder-realization-theorem record: a phase named `lean-challenge-snapshot.sh --check` in its Verification, no snapshot had been taken at plan time, so no manifest existed and the script exited 71 and the advisory drift check could not run. The implementer fell back to exactly the substitute this record already sanctions -- a byte-for-byte diff of the implemented Goal signatures against the plan's own pinned Challenge block, which matched. That is a second, independent confirmation both of the gap and of the sanctioned fallback. Entry: `specs/761_ladder_realization_theorem/issues.jsonl`, entry_id `iss_1791770495965_TM78BN` (class `gate-baseline`, severity minor). Approved at the orchestrate-lead level and routed here, rather than filed as a duplicate record, because this record already owns the case.


=== ITEM 3 -- ITEM 2'S FIRST REMEDY BRANCH IS UNATTAINABLE AS WRITTEN: A PLAN STEP CANNOT TAKE THE SNAPSHOT AT ALL ===

THIS ITEM CORRECTS ITEM 2 AND MUST BE LANDED WITH IT, NOT AFTER IT. Item 2 above states the rule in two branches: either an earlier step in the same plan runs `lean-challenge-snapshot.sh` without `--check` to create the manifest, or the plan must not name `--check` at all. The SECOND branch is correct and unaffected. The FIRST branch cannot be satisfied by any step of an implementation plan, and writing it as though it can would land guidance that sends the next plan author into exactly the dead end measured below.

MEASURED, in a second, later run. A plan's Phase 1 task list contained, verbatim, the step item 2's first branch prescribes -- take the snapshot so that `--check` is available to later phases, scheduled as the earliest task of the earliest phase. It REFUSED with exit 73: "snapshot refused -- task {N}'s status is 'implementing' (past 'planned')". The plan had done precisely what item 2's first branch asks and the step was still unreachable.

THE REASON IS STRUCTURAL AND MECHANICAL, NOT A TUNING ACCIDENT. `lean-challenge-snapshot.sh` admits only the pre-implementation statuses -- `not_started`, `researching`, `researched`, `planning`, `planned` -- without `--force`, and refuses anything past them with exit 73, on the stated ground that a Challenge must predate implementation to certify anything. By the time ANY phase of an implementation plan executes, the task's status has already advanced to `implementing`. So the set of plan steps that can take a snapshot is empty by construction: "an earlier step in the same plan" is unreachable for every plan, in every phase, including the first task of Phase 1. No plan-authoring discipline can repair this, because the obstruction is the status gate, not the plan's ordering.

THE IMPLEMENTER DID NOT FORCE IT, AND THAT WAS RIGHT. `--force` exists and would have produced a manifest. It was not used, on the ground the tool's own incident banner states: a Challenge produced after implementation has started certifies nothing about what the implementation agent actually saw, so a forced manifest would have committed misleading provenance into git history to satisfy an advisory check. Record this as the sanctioned behaviour: an implementer meeting a plan-scheduled snapshot step that the status gate refuses MUST NOT reach for `--force`, and falls back to item 2's sanctioned self-contained substitute (the declaration-by-declaration diff against the plan's own pinned block) instead. That is what the measured run did.

THE CORRECTED RULE TO WRITE. The act of taking a Challenge snapshot belongs to the PLAN phase, not to the implementation plan: it must happen while the task's status is still `planning` or `planned` -- by the planner, or in plan postflight -- and it is therefore an obligation on whoever produces the plan, never a task inside it. Restate item 2's branches accordingly:

  - If any phase's Verification names `--check`, the snapshot MUST already have been taken before the plan's status leaves `planned`. State it as a plan-phase obligation of the plan's author, and do not describe it as a step the plan schedules for the implementer.
  - Otherwise the plan MUST NOT name `--check` at all. (Unchanged from item 2.)
  - A plan that schedules the snapshot as one of its own phase tasks is DEFECTIVE, and the guidance should say so explicitly with the exit code, so a reader who meets exit 73 recognises it as this defect rather than as a broken tool.

WHETHER THE PLANNER SIDE ALSO NEEDS A CHANGE IS AN OPEN QUESTION FOR RESEARCH, NOT A PRE-COMMITTED EDIT. Stating the obligation in prose is this record's floor. If research finds there is no plan-phase carrier that would actually cause the snapshot to be taken -- so that the prose obligation has no executor -- RAISE IT and say so in the completion summary rather than silently widening this record into a plan-postflight mechanism change. Do NOT change `lean-challenge-snapshot.sh`, its status gate or its exit codes; the gate is correct and is the thing that revealed the defect.

ADDITIONAL ACCEPTANCE FOR ITEM 3:

(10) Item 2's first branch is stated as a plan-phase obligation discharged before the task's status leaves `planned`, NOT as a step an implementation plan schedules; the guidance names exit 73 and the pre-implementation status set so a reader meeting the refusal recognises the defect; it states that a plan scheduling the snapshot as a phase task is defective; and it states that an implementer meeting such a step does not use `--force` and falls back to the declaration-by-declaration diff. If research concluded the prose obligation has no executor on the plan side, that is raised in the completion summary rather than silently absorbed.

ITEM 3 PROVENANCE. Raised during orchestration of the ladder-realization-theorem record (task 761) and approved at the orchestrate-lead level as an agent-system change request, dispatched through the conclusion stage's agent-system channel. Entry: `specs/761_ladder_realization_theorem/issues.jsonl`, entry_id `iss_1792362555851_OvmVEP`. Routed into this record rather than filed as a separate task because it lands in the identical two files as item 2 and corrects item 2's own prescribed remedy -- landing them separately would write guidance that is wrong on arrival and then correct it in a second pass over the same prose, which the batching guardrail in `.claude/CLAUDE.md` names as the case to batch rather than separate.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #813 (project_name `lean_plan_challenge_block_authoring_contract`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 4 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
DEPENDENCY EDGES (procedure step 8): dropped edge(s) on source-repository task(s) 785 -- each referent is completed, archived, or stays behind, so the edge cannot be expressed in this
repository numbering space and is recorded here as provenance.
PARENT: source-repository parent #809 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

---

### 536. Source-store-aware commit path and plan-time registration-description review
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 524

**Description**: Two gaps surfaced when a lean implementation task edited the agent-system source store (~/.config/nvim) from this repository. (1) COMMIT SCOPING: git-commit-scoped.sh (source: agent-system/extensions/core/scripts/git-commit-scoped.sh) resolves PROJECT_ROOT from its own BASH_SOURCE location (SCRIPT_DIR/common_repo_root, near line 233) and cd's there before staging, so it can only commit in the repository whose deploy tree it lives in; it also stages whole files. A task editing agent-system/extensions/lean/index-entries.json and context/project/lean4/domain/ladder-counter-observables.md in the source store hit a pre-existing uncommitted FOREIGN hunk in the same JSON file (an unrelated line_count bump), and had to hand-stage a HEAD-derived blob carrying only its own edits (git hash-object + git update-index --cacheinfo) and then run plain `git commit` with the session trailer by hand -- bypassing the whole scoped-commit contract (commit-lock mutex serialization, ephemeral-exclusion injection, the V3 degenerate-pathspec gate, the session-trailer convention). Deliverable: EITHER a source-store-aware commit path (e.g. an opt-in --repo-root parameter whose default remains today's BASH_SOURCE-derived resolution so every existing caller is byte-identical, which also forces a decision on where the commit-lock mutex and claim leases live when the committed repo is not the calling repo), OR -- if a second repository root is judged out of scope for that script -- a hunk-scoped staging procedure documented verbatim in the source-store/deploy boundary narrative (.claude/context/standards/source-store-deploy-boundary-narrative.md, source under agent-system/extensions/core/context/standards/) so an agent follows a sanctioned recipe instead of improvising git plumbing. (2) REGISTRATION-DESCRIPTION REVIEW: when the CONTENT of a registered context note is rewritten, two registration DESCRIPTIONS of that note -- the extension's source-store README.md row and the index-entries.json summary -- can still assert claims the rewrite overturns. In the observed case both carried a sentence the task's result refuted, and the plan's explicit 'no registration change required' item did not anticipate it. Deliverable: a plan-time check (planner-agent and/or the plan-format standard) that whenever a plan rewrites the content of a registered context note, that note's registration descriptions are enumerated as review targets rather than assumed stable. Originating observation: specs/775_residue_index_factorization_lemma/issues.jsonl entry iss_1791841137268_YNCuUv (class: cross-task ownership/territory, severity minor, resolution worked_around). SCOPE NOTE: all edits land in the source store under ~/.config/nvim/agent-system/, never in a deployed .claude/ tree (see .claude/rules/source-store-deploy-boundary.md).

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #779 (project_name `source_store_commit_and_registration_review`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 6, DERIVED): this record declared none, or declared only deployed paths. The scope
above was derived from the edit targets its own text names, and each path was verified to exist in this
repository before being written.
PARENT: source-repository parent #775 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.


RE-MEASURED AND RULED (commit-layer cluster ordering, specs/decisions/commit-layer-cluster-ordering.md): Ruling: NEEDS REVISION. Part (1) of this description predates scripts/commit-source-store-path.sh, which already commits a source-store path in its own repository and is called from git-commit-phase.sh at phase closure. A --repo-root option on git-commit-scoped.sh is therefore not the default candidate. OPEN REMAINDER OF PART (1): the foreign-hunk case (the helper stages a whole file, so a co-located foreign edit rides along) and any commit made outside phase closure. Decide both only after scoped_commit_staged_vs_worktree_divergence (524) has ruled on sub-file staging; this task now depends on it. Part (2), the registration-description review, is unchanged. RULING ON THE BRANCH FEATURE: source-store commit scoping is not a prerequisite for branch-aware orchestration. The branch a commit lands on is fixed by HEAD in the repository where git commit runs, and this task changes neither. git_commit_scoped_gate_refusal_diagnostic (553) now depends on this task.

---

### 533. lake-build-guard replays stale result for env lean FILE
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 410

**Description**: Stop `lake-build-guard.sh` from replaying a stale shared result when the verified unit is a single file passed through to `env lean`.

OBSERVED LIVE, NOT HYPOTHESIZED. `bash .claude/scripts/lake-build-guard.sh build -- env lean FILE` REPLAYED the previous invocation's captured output -- errors citing line numbers of the OLD contents of FILE -- after FILE had been rewritten at the same path. The run was worked around with `--no-share`. The staleness fingerprint evidently does not cover an arbitrary file argument forwarded to `env lean`.

WHY THIS IS THE HIGHEST-VALUE ITEM IN ITS BATCH. A guard that silently replays a stale result undermines EVERY single-file verification in the system, including verifications later cited as evidence in reports, summaries and gate decisions. A stale green replay is indistinguishable from a fresh green run to the caller unless the caller inspects stderr for the `lake-build-guard: REPLAY:` marker -- the script's own usage text says exactly this under `--no-share`. The failure mode is silent acceptance of an obsolete result, not a crash, so nothing downstream flags it.

WHERE TO LOOK -- RE-DERIVE RATHER THAN TRUST; the following is a snapshot of a ~1242-line script. `collect_fingerprint_files()` documents itself as listing every `*.lean` source under the project tree. `compute_fingerprint()` defaults to `stat` mode (file METADATA), with content hashing available only opt-in via `LAKE_BUILD_GUARD_FINGERPRINT=hash`; the header notes hash mode exists specifically to close a gap stat mode leaves open. `compute_scope_key()` keys sharing on scope, and `decide_sharing()` gates the replay. The header's own list of known limitations ALREADY concedes that a caller "cannot distinguish a replay from a fresh run without passing --no-share". `LAKE_SUBCOMMANDS` includes `env` and `lean`, so an `env lean FILE` invocation passes the subcommand allowlist unremarked.

DISCRIMINATE BETWEEN TWO CANDIDATE MECHANISMS BEFORE FIXING ANYTHING -- they have different remedies and only measurement settles which occurred. (i) The rewritten FILE is not a member of the fingerprinted set at all -- it lies outside the collected root, or outside the `*.lean` glob -- so rewriting it CANNOT move the fingerprint, and no amount of strengthening the hash helps. (ii) FILE is in the set, but stat-mode metadata did not change discernibly between the two runs, in which case content hashing for named file arguments is sufficient. Reproduce the replay mechanically first; do not infer the mechanism from the header's prose.

DECIDE AND LAND ONE OF TWO. The originating request names both and they are NOT equivalent. (a) Extend the fingerprint and/or the scope key to cover the explicit file arguments of the forwarded command, so an `env lean FILE` invocation's shareability tracks FILE's own content. (b) Refuse to share a result for an `env lean ...` invocation at all -- treat it as implicitly `--no-share`. Option (b) is strictly safer and much cheaper to reason about, at the cost of giving up sharing for a real use case. Option (a) preserves sharing but must be shown correct for a file lying OUTSIDE the fingerprinted tree, which is the harder case and the one mechanism (i) above describes. If (a) is chosen, prefer content hashing over stat metadata for explicitly named file arguments regardless of the ambient `LAKE_BUILD_GUARD_FINGERPRINT` mode: stat-mode equality is the weaker predicate and this is precisely where it failed.

ACCEPTANCE -- A FAILING-FIRST REGRESSION TEST IN `tests/test-lake-build-guard.sh`, WHICH ALREADY EXISTS AND MUST BE EXTENDED RATHER THAN REPLACED. The test must: (1) run `build -- env lean FILE`; (2) rewrite FILE at the SAME path so its compile outcome changes; (3) re-run the identical command WITHOUT `--no-share`; (4) assert the second run reports the NEW outcome. Demonstrate the test fails against the unmodified script before landing the fix. Additionally, the script's documented STALENESS POLICY -- the numbered conditions in its header, which include "the record's POST-build fingerprint equals the WAITER's CURRENT fingerprint" and "a missing or empty recorded scope_key is treated as NOT shareable (fail closed)" -- MUST end up agreeing in writing with whatever behavior is landed. The acceptance condition for the documentation half is that a reader of the header alone can predict the file-argument case.

SOURCE-STORE BOUNDARY. `.claude/**` is a gitignored, regenerated deploy artifact; a hand edit there is wiped by the next deploy and will appear to succeed while having no lasting effect. Resolve `source_dir` from `<project-root>/.claude-extensions.json` for the owning extension (`core`, whose source store is `/home/benjamin/.config/nvim/agent-system/extensions/core`) and edit at the mirroring path there, per `.claude/rules/source-store-deploy-boundary.md`. Then redeploy via `bash .claude/scripts/deploy-headless.sh` and confirm `RESULT=landed_verify_clean`. The `.claude/**` paths in file_scope are declared only so the admission overlap gate can see the collision surface; they are NOT the edit target.

DELIVERABLE HYGIENE. Every edited file is outside `specs/**`, so its prose must carry no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). Cite durable anchors -- file names, function names, section headings, flag names -- only.

PROVENANCE. Raised during orchestration of the ladder-model cell-stabilization work and approved at the lead level as an agent-system change request. The originating issue-log entry is in `specs/760_ladder_model_cell_stabilization_lemma/issues.jsonl`, entry_id `iss_1791710205724_8rTs68` (the change request also referenced it as `iss_1791711671927_8rTs68`), severity minor, class "tooling bug or gap", resolution worked_around, hinted channel `agent_system` (hint not overridden).

RELATED RECORDS, FOR ORIENTATION ONLY -- NO DEPENDENCY EDGES. The `lean-challenge-snapshot.sh` declaration-chunk and Unicode-identifier record came out of the same orchestration and is the sibling Lean-extension script defect; the plan-format decision-gate record covers the contract-prose surface from the same batch. Nothing here blocks on either, and the three touch disjoint files.

=== SECOND INDEPENDENT REPRODUCTION, AND ONE MECHANISM CLAIM TO CONFIRM RATHER THAN TRUST ===

This defect was re-observed independently during orchestration of the ladder-realization-theorem record and approved at the orchestrate-lead level through the conclusion stage's agent-system change-request channel. The citation is recorded here rather than filed as a duplicate record because this record already owns the defect and already carries both candidate remedies. Entry: `specs/761_ladder_realization_theorem/issues.jsonl`, entry_id `iss_1792362861192_o99zDu` (class `tooling-trap`, severity `costly`, phase `implement`).

NOTHING IN THIS RECORD'S SCOPE, REMEDY SET OR ACCEPTANCE CONDITIONS CHANGES. The second observation matches the account above in every structural respect: a repeated `build -- env lean <same path>` invocation replayed the previous run's captured output after the file at that path had been corrected on disk, and the run was worked around with `--no-share`. Two things it adds are worth carrying into the fix.

  (1) A MECHANISM CLAIM BEARING ON THE (i)/(ii) DISCRIMINATION ABOVE, WHICH IT DOES NOT SETTLE. The second observation reports that the `scope_key` is the lake ARGUMENT VECTOR and that the project inputs were unchanged between the two runs. That is consistent with candidate mechanism (i) -- the rewritten file is not a member of the fingerprinted set at all -- and inconsistent with (ii). It is NOT a measurement of set membership; it is an inference from reading the script, which is exactly what this record already forbids relying on ("Reproduce the replay mechanically first; do not infer the mechanism from the header's prose"). Treat it as a prior that makes (i) the first hypothesis to test, never as the finding itself.

  (2) THE SEVERITY IS NOW EXHIBITED, NOT ONLY ARGUED. This record argues that a silent stale replay "undermines EVERY single-file verification in the system". The second run supplies a concrete instance in the opposite polarity from the one the prose above imagines: two successive signature-fidelity diffs reported a phantom `end Generic` syntax error that no longer existed on disk, so a CORRECT file was made to look broken. A stale replay therefore produces false negatives as readily as false greens, and the caller cannot distinguish either from a fresh run without inspecting stderr for the `lake-build-guard: REPLAY:` marker. This strengthens the case for remedy (b) -- refuse to share for an `env lean ...` invocation at all -- on the ground that the failure is silent in both directions, and it supplies a second regression-test polarity worth asserting: a run whose second outcome is PASS after a first outcome of FAIL, not only the reverse.

ONE ATTRIBUTION CORRECTION, SO IT IS NOT RE-INTRODUCED FROM THE CHANGE REQUEST. The dispatching change request attributed `lake-build-guard.sh` to the `lean` extension. VERIFIED DURING THE CREATION OF THIS NOTE, two ways: the script exists in the source store only at `/home/benjamin/.config/nvim/agent-system/extensions/core/scripts/lake-build-guard.sh`, and `<project-root>/.claude-extensions.json` attributes the deployed `.claude/scripts/lake-build-guard.sh` to the `core` extension. The owning extension is `core`, which agrees with this record's existing `file_scope`; no `file_scope` change is required.


=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #767 (project_name `lake_build_guard_stale_replay_env_lean_file`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 3 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.

---

### 530. Land the three agent-system context extensions recorded by the cslib omega-automata survey
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None

**Description**: Land the three agent-system context extensions recorded by the cslib omega-automata survey

WHY THIS EXISTS. The cslib omega-automata survey (task 736, completed) closed with an operator hand-off list of six findings it deliberately did not act on, stating in its own summary: "This task spawns no follow-on tasks of its own; filing any of these is the operator's call." Five of the six are now discharged or owned: (a) the falsified `Nat.nth` note in FormalSystem/ForMathlib/Combinatorics/InfiniteRamseyPairs.lean was corrected by task 711 (the module now reads "available in this project's..."); (b) the two stale statements in specs/ROADMAP.md's E3 section are gone; (d) the Hodkinson-Reynolds Handbook sections are owned by task 734; (e) "port nothing, treat cslib as a read-only reference" is settled and relitigates nothing; (f) the 736 file_scope drift is descriptive and was flagged rather than fixed by design. Item (c) -- three context-extension recommendations -- was NEVER FILED. Verified 2026-10-08 against every non-terminal meta and markdown record (729, 730, 731, 738): none covers any of the three. This task is that filing.

THE EDIT TARGET IS THE SOURCE STORE, NOT `.claude/**`. `.claude/` here is a gitignored, disposable deploy artifact; a hand-authored file landing there is silently wiped by the next regeneration. Resolved 2026-10-08 from .claude-extensions.json: the source store is `/home/benjamin/.config/nvim/agent-system/extensions/<name>/`, and each deployed path mirrors a path under it. Re-resolve before editing rather than trusting this note. Task 736 recorded `.claude/` as STALE for `core filetypes lean typst` at its own dispatch; a 2026-10-08 orchestration re-observed STALE for `core` and `typst`. Remedy is `bash .claude/scripts/deploy-headless.sh`, never a hand-patch of a deployed file, which would mask the divergence instead of fixing it.

WHAT IS OWED, three items, each independently completable. A partial outcome (two landed, one recorded as declined with a reason) is complete and valid.

(1) `proof_wanted` AS A TRUST SURFACE DISTINCT FROM `sorry`, in the lean extension's metadata-trust-surfaces.md. Source file verified present at `lean/context/project/lean4/domain/metadata-trust-surfaces.md`. The substance, from 736's own Decisions section item 1: a `sorry`-grep returned 0 across all 54 surveyed cslib files while 8 main theorems were unproved, because `proof_wanted` emits NO declaration at all -- so `#print axioms` on such a name returns "unknown constant" rather than a `sorryAx` line, and both the grep and the axiom probe read as clean. 736 logged this as a `false-negative-verification` issue at severity `costly`. The document already catalogues what Lean metadata rows are NOT checked by; this adds the `proof_wanted` row to that catalogue. State the detection method that does work (a `proof_wanted` census per file) alongside the two that do not.

(2) A NEW `external-library-port-assessment.md` PATTERN. Verified absent from the entire source store 2026-10-08; the name implies `lean/context/project/lean4/patterns/`, which exists. The content is 736's own assessment method, which produced a defensible "port nothing" verdict and should be reusable rather than re-derived: toolchain and Mathlib-pin distance as the first gate (76 commits apart was the decisive figure); a `proof_wanted`/`sorry` census of the candidate declarations before treating any as a resource; fork-versus-upstream divergence (the local fork was 155 commits behind, and several files the consuming description listed as upstream were absent from it); the cost of a Lake `require` edge stated as a concrete consequence for the consuming tree rather than as a preference; and the read-only-reference verdict as the default. Record the dissent-and-rejection shape too: 736 reported the dependency alternative the dispatch invited, and rejected it on a stated ground, rather than silently omitting it.

(3) A STEM-COLLISION PASS FOR THE LITERATURE AUDIT. Candidate hosts verified 2026-10-08 under `literature/scripts/`: literature-audit.sh, literature-fidelity-audit.sh, literature-combining-audit.sh; choose by reading them, do not assume. The substance: ids must be matched WHOLE against the global index, never by author-year stem. 736 ran this pass by hand over one sub-index and found THREE unrecorded collisions -- `piterman_2007` (two directories for apparently one paper, divergent fidelity, one `verified_conversion` and one unset); `vardi_1996` (`vardi_1996_automata_ltl` `verified_conversion` versus `vardi_1996_automata-theoretic-ltl` `no_source_pdf`, OPPOSITE fidelity verdicts, and the pre-existing entry carried no hazard); and `vardi_wolper_1986` (file-level versus directory-level records in the same directory, both `verified_conversion`, no fidelity divergence but not interchangeable). The pre-existing `thomas_1997` / `thomas_1997_languages_automata` hazard is the precedent the pass generalizes: one stem, two papers, one of them `no_source_pdf`. A hand pass finding three unrecorded instances in one sub-index is the argument for mechanizing it.

CONSTRAINTS. No Lean, no proofs, no edits under FormalSystem/ or Tests/. Make no claim about cslib's mathematical correctness: the deliverable is agent-system context about how to ASSESS such a library, not a verdict on one. Do not relitigate the "port nothing" recommendation -- it is settled and item (2) documents the method that reached it, not the question. Do not weaken the identity-hazard convention to make a mechanized pass easier; if whole-id matching cannot be mechanized without loosening it, record that as the finding and leave the pass unimplemented. Each of the three items is in a DIFFERENT extension (lean, lean, literature), so expect three separate source-store trees and do not collapse them into one file.

ACCEPTANCE. For each of the three: either the content landed in the named source-store file (new or extended), the deployed tree regenerated via deploy-headless.sh so the deployed copy matches, and a one-line record of what was added; or a recorded reason for declining it, naming what made it not worth doing. Mixed outcomes across the three are expected. The acceptance signal is that the source store, not `.claude/**`, carries every edit -- a change visible only in the deployed tree has not landed.

SCOPE. Source-store files under /home/benjamin/.config/nvim/agent-system/extensions/{lean,literature}/ plus the regenerated deployed copies. SET file_scope AT PLAN TIME, after reading the three candidate literature-audit scripts to decide which hosts the pass. Do not edit specs/archive/** and do not edit task 736's records: they are the historical source being acted on.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #741 (project_name `agent_system_context_extensions_cslib_survey`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3): no iss_* ids cited; nothing to re-point.
FILE SCOPE (procedure step 6, DERIVED): this record declared none, or declared only deployed paths. The scope
above was derived from the edit targets its own text names, and each path was verified to exist in this
repository before being written.
DEPENDENCY EDGES (procedure step 8): dropped edge(s) on source-repository task(s) 736 -- each referent is completed, archived, or stays behind, so the edge cannot be expressed in this
repository numbering space and is recorded here as provenance.

---

### 529. Evaluate whether formal:logic implement routing should resolve to a Lean-capable agent
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None

**Description**: Evaluate whether the formal:logic implement-phase routing should resolve to a Lean-capable agent when the plan touches .lean files.

EVIDENCE. The formal extension's manifest declares, explicitly and not as a fallback, `routing_agents.implement["formal:logic"] = "general-implementation-agent"` (confirmed by `command-route-agent.sh implement formal:logic`, which resolves `via=noncore-exact`). The task_type `formal:logic` therefore never reaches `lean-implementation-agent`, which the lean extension reserves for `lean4`, `lean4:lake` and `lean4:version`. A formal:logic task whose work is substantially Lean runs without the lean-lsp MCP path, the Lean-specific implementation contracts, and the lake build guidance that a lean4-typed task receives.

OBSERVED CASE. A completed formal:logic task ran its implement phase under general-implementation-agent across seven files, four of them requiring new Lean theorems in `FormalSystem/Metalogic/Decidability/PlusWitnessFamily/Incompleteness.lean`, a `#print axioms` baseline probe in `scripts/check-module-invariants.sh`, scoped and full `lake build` runs, and `lake build BimodalTest`. It completed successfully, so this is a potential improvement rather than a defect report — but it did the Lean work without Lean tooling.

FRAME THIS AS AN EVALUATION, NOT A PREDETERMINED CHANGE. `formal:logic` legitimately covers modal-logic research, proof theory and Kripke-semantics work that touches no Lean at all; the research phase already routes it to `logic-research-agent` rather than `lean-research-agent` for exactly that reason. A blanket reroute of the implement phase to `lean-implementation-agent` would therefore be wrong for part of the population. The question to answer is whether routing should become conditional on the plan's harvested `file_scope` containing `.lean` paths, and if so, where that conditional belongs: in the manifest schema (which today maps task_type to agent name with no predicate), in `command-route-agent.sh`, or in the orchestrator's dispatch composition.

SCOPE. (1) Determine how many non-terminal and recently-completed formal / formal:logic / formal:math / formal:physics tasks declare or harvest `.lean` paths in file_scope, to size the affected population rather than generalizing from one case. (2) Decide among: leave as is and document the rationale; reroute formal:logic wholesale; or introduce a file_scope-conditional routing predicate. (3) If a conditional is chosen, specify where it lives and what it does when file_scope is absent (29 non-terminal tasks currently have no file_scope key at all, so the predicate must have a defined behavior for the unknown case, and must not silently pick the heavier agent on no evidence). (4) Apply the resulting decision in the SOURCE STORE (`~/.config/nvim/agent-system/extensions/formal/manifest.json` or the routing library), never by hand-patching the deployed `.claude/` tree, then redeploy via `deploy-headless.sh`.

NON-GOALS: no change to research-phase or plan-phase routing, both of which are working as intended; no change to the lean extension's own `lean4*` routing; no new agent definitions.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #730 (project_name `formal_logic_implement_routing_lean_capable_agent`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3): no iss_* ids cited; nothing to re-point.
FILE SCOPE (procedure step 6, DERIVED): this record declared none, or declared only deployed paths. The scope
above was derived from the edit targets its own text names, and each path was verified to exist in this
repository before being written.

---

### 525. Repair the always-failing extensions-directory fallback in the task-type detection suite
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Parent**: Task 418
- **Research**: [525_task_type_detect_ext_root_dir_fallback/reports/01_ext-root-dir-fallback-status.md]
- **Plan**: [525_task_type_detect_ext_root_dir_fallback/plans/01_ext-root-dir-fallback-guard.md]
- **Summary**: [525_task_type_detect_ext_root_dir_fallback/summaries/01_ext-root-dir-fallback-guard-summary.md]

**Description**: Repair the always-failing extensions-directory fallback in the task-type detection suite

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). REDEPLOY AFTERWARDS via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted in this description.

--- MEASURED EVIDENCE ---

scripts/tests/test-task-type-detect.sh resolves its real-manifest root in two branches. The first detects the source-store shape directly and is correct. The second -- the fallback, reached whenever the first does not match, which is precisely when the suite runs from the DEPLOYED copy -- cannot ever succeed:

    REAL_EXT_ROOT="$(common_test_resolve_candidate "real extensions directory" \
      "$(cd "$SCRIPT_DIR/../.." && pwd)/extensions")" || exit 2

common_test_resolve_candidate (scripts/lib/common.sh) selects the first candidate satisfying
[ -f "$_common_candidate" ]. The single candidate passed here is an extensions DIRECTORY, so the
[ -f ] test fails against it unconditionally, the helper falls through to its own not-found error,
and the suite exits 2 before reaching the real-manifest case the variable exists to serve.

Confirmed structurally: the helper's loop body tests [ -f ] and nothing else; the candidate path
ends in a directory component by construction. Confirmed historically: this branch is byte-identical
before and after the subject-resolution migration that surfaced it, so the migration neither caused
nor touched it. The branch was deliberately left on the older candidate helper by that migration's
own plan, which is why the mismatch survived.

--- THE CONSEQUENCE ---

Gate 8 runs the deployed copy, which is exactly the shape that takes the failing branch. The
real-manifest case guarded by REAL_EXT_ROOT -- the one asserting a bare "literature" mention no
longer force-routes to meta -- therefore never runs under Gate 8. This is a silent coverage hole,
not merely a red suite: the assertion that regression test exists to make is not being made.

--- REQUIRED DIRECTION ---

Resolve a DIRECTORY with a directory-appropriate test rather than passing one to a file-only
helper. Research must settle which of these the tree's own conventions favour, with evidence
rather than preference:

- A directory-mode selector on the shared helper, if one already exists or if other callers need it.
- A plain inline [ -d ] check in this suite, if this is the only site that resolves a directory.

Prefer whichever option leaves exactly one home for the behaviour. If the shared helper gains a
directory mode, research must enumerate every existing common_test_resolve_candidate call site and
confirm none of them silently changes meaning.

Research must also settle whether other suites pass a directory to this file-only helper. A single
grep over the call sites answers it, and an unfixed sibling would be the same silent hole.

--- VERIFICATION ---

- A fixture proving the fallback branch resolves the real extensions directory when it is taken --
  exercised by running the suite from the DEPLOYED copy, which is the shape that takes it. A fixture
  that only ever runs the source-store shape cannot reach the branch under repair and does not count
  as evidence.
- A fixture proving the first branch still wins when the source-store shape matches, so the repair
  does not silently reroute the source-store path through the fallback.
- The real-manifest assertion (bare "literature" no longer force-routes to meta) is observed actually
  executing under the deployed shape, not merely not-failing. A skipped assertion and a passing one
  are indistinguishable in the suite's current output, which is how this hole stayed open.
- Final phase declares the complete gate set with an explicit source-store TARGET (the bare form
  silently skips the source-store-only gates).

Known-unrelated pre-existing failures: Gate 3 lean4 doc-lint missing index.json entry; Gate 20
eager-load budget over baseline; Gate 22 shellcheck SC2155 in the lean extension's
lean-plan-compliance-check.sh; Gate 24 two /ide references in the memory extension's docs; Gate 8
suites test-detect-noop-bash.sh, test-four-tier-conflict.sh, test-guard-git-push.sh. Do not
attribute these to this work and do not fix them here.
--- AUDIT DISPOSITION (mechanically corroborated overlaps, each disposed of rather than inherited) ---

The proposal audit returned two mechanically corroborated overlaps against open records. Both are
coarse-declaration artifacts, not genuine duplicates, and neither owns the defect above:

- Record 435 (reword_dead_lifecycle_command_prose_per_class), verdict subset-of-open, shared paths
  scripts/lib/common.sh and scripts/tests/test-task-type-detect.sh. That record's file_scope declares
  whole DIRECTORIES (agent-system/extensions/core/scripts/ among roughly eighty entries), so it
  mechanically contains every file under them. Its subject is rewording prose that names three deleted
  lifecycle commands, per site and per class. It does not touch candidate resolution, directory-versus-file
  tests, or REAL_EXT_ROOT. The overlap is an artifact of directory-level declaration.

- Record 448 (contain_deliberate_break_source_mutations), verdict duplicate-of-open, shared path
  scripts/tests/test-task-type-detect.sh. That record likewise declares scripts/tests/ as a directory.
  Its subject is containing a regression-anchor source-store mutation so a concurrent session cannot
  observe or inherit it. That is a test-isolation concern about deliberate mutation; this record is a
  resolution-helper type mismatch. Disjoint mechanisms.

Both records were open and not_started at this record's creation. If either is dispatched concurrently
with this one, the shared file is scripts/tests/test-task-type-detect.sh and the two must be serialized
rather than run in parallel; add a dependencies[] edge at that point rather than widening either scope.

ORIGIN: /orchestrate conclusion stage, channel (c) follow-up task.
CITATION: {task 418, iss_1794028461910_9Z5Zqz}, class "test-resolution-quirk". That entry recorded the
defect as one of several pre-existing failures observed but deliberately not fixed in its own dispatch.
The entry carried no suggested_channel; channel (c) was chosen because the repair needs its own research
into the shared helper's call sites rather than an inline patch.

---

### 524. Rule on a staged-vs-working-tree divergence signal for a pathspec commit, and name the partial-stage trap in the staging-scope standard
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 461, Task 484, Task 501, Task 717
- **Parent**: Task 418
- **Research**: [524_scoped_commit_staged_vs_worktree_divergence/reports/01_scoped-commit-divergence.md]
- **Plan**: [524_scoped_commit_staged_vs_worktree_divergence/plans/01_scoped-commit-divergence-ruling.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: Conclusion stage (channel b, agent-system changes) of an /orchestrate invocation, session sess_1794023900_f4ac5a. User-approved at the lead level and dispatched to the meta builder for task creation only.

CITATIONS: #418:iss_1794001639995_QvyIy9 (the near-miss itself, severity costly); #418:iss_1794001112756_1CPE72 (the partial-stage attempt and its motivation); #418:iss_1794001757595_GJUSiy (a live concurrent sibling writer observed in the same working tree during the same dispatch); #418:iss_1793989293251_3pfJ9z (a plan-time territory collision with a concurrent sibling over a shared file). None of the four carried a suggested_channel hint; routing them to the agent-system channel is the orchestrator's own classification, on the grounds that the hazard lives in shared commit tooling and its governing standard. Severity of the primary entry: costly.

PROVENANCE: every file, line number, and quoted string below was re-derived by direct read of the source store at creation time (2026-11-06), not copied from the cited entries. Line numbers move -- re-derive before editing. The incident narrative itself is CARRIED-UNVERIFIED from the cited entries; the mechanism it turns on was independently re-confirmed against the script, as recorded below.

LIVE SYMPTOM. A hand-built partial patch was staged with `git apply --cached` against agent-system/extensions/core/manifest.json, specifically so that one task's own two hunks would be committed and a concurrent sibling's uncommitted lib/gate-store-fixture-lib.sh provides.scripts line would be left untouched. The subsequent `git commit -- <pathspec>` nevertheless committed the WORKING-TREE content for that path, sweeping the sibling's unrelated uncommitted line into the commit. It was caught immediately via `git show --stat` and corrected with a second narrow commit removing that line from HEAD, after which the sibling's line was restored into the working tree uncommitted so their in-progress work survived exactly as found. No work was lost. The report is the near-miss and the standing unsoundness, not a live breakage.

ROOT CAUSE IS KNOWN GIT SEMANTICS, ALREADY DOCUMENTED IN THE SCRIPT. scripts/git-commit-scoped.sh's header carries a dedicated block (the "Git semantics discovered empirically while diagnosing V8" note, around lines 259-270) stating that `git commit -- <pathspec>` RE-READS the current working-tree content fresh for each named path AT COMMIT TIME and does not commit whatever `git add` most recently staged. The index is therefore not the authority for a pathspec commit, and any partial stage of a named path is discarded by the commit that follows. The defect is not that this is unknown; it is that nothing refuses, warns about, or documents the partial-stage idiom that the semantics silently defeat.

WHY NO EXISTING GATE CATCHES IT -- VERIFIED, AND THE CRUX TO RULE ON. The V8 post-commit integrity gate (header around lines 164-207; implementation around lines 780-828) takes its PRE-COMMIT INTENT SNAPSHOT as `git hash-object -- "$v8_f"` of each enumerated path's WORKING-TREE content, with an explicit "absent" sentinel when the file is not on disk. V8's operative definition of intent IS therefore the working tree. In the cited incident the working tree held the sibling's line, the commit landed exactly that content, and V8 compared a MATCH -- correctly, by its own contract. V8 structurally cannot see index-vs-working-tree divergence because it never reads the index. The V7 verification loop does read the index, but only for PRESENCE of a path, never for its content. So no gate in the script notices that the caller staged a subset and git committed the superset, and the script exits 0 with nothing printed.

THE QUESTION TO RULE ON, NOT A PRESCRIPTION. A defensible outcome here is option (2) -- no code change, documentation only. Do not assume a code change is required.
  (1) Add a PRE-COMMIT divergence check inside git-commit-scoped.sh: for each surviving positive pathspec, compare the staged content against the working-tree content (per-file index blob vs. `git hash-object`, or `git diff --cached --name-only -- <p>` against `git diff --name-only -- <p>`) and REFUSE, or WARN, when they differ. Refusal is the stronger posture but will also fire on the ordinary and entirely legitimate case of a file edited further after it was staged; decide whether that case is a real population in this pipeline or only an artifact of hand workflows, and record the evidence for whichever answer is given.
  (2) Change nothing in the script and treat sub-file partial staging as simply UNSUPPORTED, documented as such -- the script's contract then being stated plainly as "for every named path you get the working tree as it stands at commit time".
  (3) A narrower middle: detect only the specific shape where the index holds a STRICT SUBSET of the working-tree changes for a named path (the partial-stage signature) and warn on that alone, leaving a plain edited-after-staging file unflagged.
Options (1) and (3) both interact with V8: if a pre-commit divergence signal exists, V8's own snapshot choice becomes a deliberate, stated decision rather than an unexamined one, and the header must then say which authority each gate consults and why they differ.

DOCUMENTATION OBLIGATION, INDEPENDENT OF WHICH OPTION WINS. context/standards/git-staging-scope.md's "Concurrency Qualifier: Targeted Staging Is Necessary But Not Sufficient" section (around lines 223-258) states that "Path granularity is the file -- an explicit-path `git add` cannot subdivide a file by author", then routes the reader to the two sanctioned remedies (the first-claim contended-path lease inside git-commit-scoped.sh, and per-dispatch working-tree isolation). It does NOT name the partial-stage attempt anywhere. A reader who has just been told that granularity is the file will reach for `git apply --cached` as the obvious sub-file workaround, and that reach is silently unsound under `git commit -- <pathspec>`. The section MUST name the trap explicitly: sub-file staging does not survive a pathspec commit, so it is not an available remedy, and the lease and tree isolation remain the only sanctioned ones.

WHY THIS IS NOT HYPOTHETICAL. The same dispatch separately observed a concurrent sibling editing scripts/verify-deploy.sh live, mid-dispatch, in the same working tree (#418:iss_1794001757595_GJUSiy), and a plan-time territory collision with a concurrent sibling over a shared file (#418:iss_1793989293251_3pfJ9z). Concurrent writers in one shared working tree are this repository's normal operating condition, not an exceptional state, which is precisely what makes a silently-unsound narrowing idiom worth closing or naming.

DO NOT RE-LITIGATE any of the following: V5's contended-path lease and its first-claim posture; V8's existence, its working-tree snapshot being valuable on its own mechanism-agnostic terms, or its dedicated exit code 5; the prohibition on a bare `git commit`; the settled bare-directory-pathspec policy and its lint. Note also that the incident's own commit was a HAND-RUN `git commit --`, not a git-commit-scoped.sh invocation, so "the script was not involved" is a point for the planner to weigh, not a reason to close the record -- the standard it governs is read by the humans and agents who run git by hand.

DEPENDENCY RATIONALE (file territory, not a sequencing preference). Three open records already declare scripts/git-commit-scoped.sh and scripts/tests/test-git-commit-scoped.sh in their file_scope: task 461 (the V7 refusal of a positive directory pathspec for a `git rm --cached` untracking), whose declared three-file scope is identical to this record's; task 484 (collapsing per-path scope-excursion issue rows); and task 501 (cycle-postflight containment predicate parity). Because this repository runs concurrent writers in one shared working tree -- the very hazard this record reports -- the overlap is sequenced by dependency edges rather than left unordered. Tasks 430, 446 and 486 additionally declare context/standards/git-staging-scope.md but none of the two scripts; that overlap is documentation-only and is deliberately left unsequenced rather than chained, to avoid over-constraining the backlog.

PRIOR ART -- DISPOSED OF EXPLICITLY AT CREATION TIME, DO NOT REDISCOVER OR RE-LITIGATE.
  - Task 374 (completed) is the closest prior art and shares this record's exact three-file scope: it diagnosed and fixed the silent staging drop in git-commit-scoped.sh, and its product IS the V8 gate. It does NOT cover this case, and that distinction is the whole substance of this record. V8's intent authority is the WORKING TREE (`git hash-object` of each enumerated path), so it catches a divergence arising BETWEEN its snapshot and the commit -- a concurrent writer changing the file after staging -- and compares a correct MATCH when the index held a narrower subset than the working tree all along. Read that record's outcome before planning, then state in the plan which authority each gate consults and why.
  - Task 461 (open) declares a scope identical to this record's three files, for a different defect: the V7 refusal of a positive directory pathspec for a `git rm --cached` untracking whose content is still on disk. Sequenced here by dependency edge.
  - Task 484 (open) and task 501 (open) both declare git-commit-scoped.sh and its suite -- 484 collapsing per-path scope-excursion issue rows, 501 giving the cycle-postflight containment site predicate parity. Both sequenced by dependency edge for file territory, not for any logical ordering between the subjects.
  - Tasks 430, 446 and 486 (all open) declare context/standards/git-staging-scope.md but neither script. Documentation-only overlap on one shared file, deliberately left unsequenced.
  - Task 435 (open) declares agent-system/extensions/core/scripts/ and agent-system/extensions/core/context/ as whole directories for a repo-wide prose reword; that declaration overlaps essentially every agent-system record and is left unsequenced on the same grounds the rest of the backlog leaves it unsequenced.
  - Closed and settled -- do not reopen: task 302 (the scoped-commit directory pathspec and first-claim task lease), task 199 (the concurrent-dispatch isolation posture decision record, which context/standards/git-staging-scope.md already cites as the home of both sanctioned remedies), task 277 (an unresolvable pathspec made a hard error), task 304 (an out-of-repository pathspec aborting the whole commit, V9), task 226 (staged deletions dropped by the V2 gate).
  - The creation-time backlog audit returned a cluster of roughly 0.4-to-0.5-scored duplicate-of-open and covered-by-closed verdicts carrying mechanical_class=none against unrelated records. Those are uncorroborated Pass-2 shortlist entries, inflated by this description's length -- the exact condition task 491 (open) exists to fix. They were checked, not accepted.
  - Task 448 (open) declares agent-system/extensions/core/scripts/tests/ as a whole directory, which covers this record's test suite but neither of its other two files. Its subject -- containing a test harness's deliberate-break mutation of the shared source store -- is unrelated to this one. A single-file overlap inside a broad directory declaration, deliberately left unsequenced: the dependency edges above already serialize this record against every open task that names git-commit-scoped.sh itself.

---

### 523. Make Gate 27 MISSING_DECLARATION count call sites, not whole-file substring mentions
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 448, Task 511
- **Parent**: Task 418

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: Conclusion stage (channel b, agent-system changes) of an /orchestrate invocation, session sess_1794023900_f4ac5a. User-approved at the lead level and dispatched to the meta builder for task creation only.

CITATION: #418:iss_1794024837652_7HqnmR. The entry carried no suggested_channel hint; routing it to the agent-system channel is the orchestrator's own classification, on the grounds that the defect is in a lint this system owns rather than in any task's work product. Severity: recurring minor -- a workaround exists and nothing is blocked, but it fired three separate times inside a single migration phase, each time costing a diagnosis pass.

PROVENANCE: every file, line number, and quoted string below was re-derived by direct read of the source store at creation time (2026-11-06), not copied from the cited entry. Line numbers move -- re-derive before editing.

LIVE SYMPTOM. Gate 27's MISSING_DECLARATION check reports a violation against a suite that is in fact fully compliant, whenever a header comment or explanatory prose in that suite names the resolver helper by its literal identifier without an equal number of mentions of the declarer helper. Observed three times inside one migration phase, on scripts/tests/test-force-phases.sh, scripts/tests/test-lint-json-channel-discipline.sh, and scripts/tests/test-orchestrate-build-dispatch.sh.

ROOT CAUSE, VERIFIED AGAINST THE SCRIPT. scripts/lint/lint-subject-resolution-declaration.sh's classify_file(), around lines 232-239:

    resolve_subject_count="$(grep -c 'common_test_resolve_subject' "$f" 2>/dev/null || true)"
    declare_subject_count="$(grep -c 'common_test_declare_subject' "$f" 2>/dev/null || true)"
    ...
    if [[ "$resolve_subject_count" -gt "$declare_subject_count" ]]; then
        hits="$hits MISSING_DECLARATION"
    fi

Both figures are whole-file, unanchored `grep -c` SUBSTRING counts over every line of the file -- comments, heredoc bodies, and string literals included, with no call-shape anchoring and no comment stripping. Any line that names the resolver identifier without also naming the declarer identifier adds one to the resolve side only, and a single such line is enough to make a compliant file count resolve > declare.

LATENT FRAGILITY, VERIFIED LIVE -- cited because it shows the trap is not confined to the three files already reworded. scripts/tests/test-dispatch-metrics.sh has four genuine common_test_resolve_subject call sites (lines 47, 51, 55, 59) and four genuine common_test_declare_subject call sites (lines 50, 54, 58, 62), yet the lint counts 5 and 5 -- balanced only because its line 43 comment happens to name BOTH identifiers on one line. Had that comment named only the resolver, which is the natural phrasing for explaining why lib/common.sh is sourced, the file would count 5 against 4 and the lint would flag a suite that is entirely correct. The same accidental balance holds in scripts/tests/test-common-lib.sh, test-lint-test-harness-adoption.sh, and test-validate-state.sh, each of which also carries a comment mentioning the identifiers.

THE WORKAROUND IN PLACE IS THE DEFECT BEING REPORTED. The fix applied at the time was to reword prose so it says "the shared resolve-subject helper" rather than naming the function. Five suites now carry such de-identified prose: test-force-phases.sh (lines 25, 50, 90), test-lint-json-channel-discipline.sh (line 18), test-orchestrate-build-dispatch.sh (line 9, hyphenated as "resolve-subject-helper"), test-orchestrate-suggest-next-batch.sh (line 68), and test-reconcile-demote-stranded.sh (line 33). The cited entry attributes three of these to this workaround; the other two may predate it for unrelated reasons, so re-derive the set by grep rather than trusting this enumeration. Either way the standing cost is the same: the next author who writes the identifier in a comment, which is the natural thing to do, trips a gate for no reason.

SCOPE -- rule on the counting predicate explicitly and record the reasoning. Candidate directions, offered as starting points and NOT as a prescription:
  (1) Strip comment lines before counting. Cheap and closes the observed cases, but a heredoc-embedded fixture or a string literal naming the identifier still counts.
  (2) Anchor on a call-shaped pattern (the identifier at a command or command-substitution position, followed by whitespace or a quote) rather than a bare substring. This closes the heredoc and string-literal cases too.
  (3) Both: count only lines that are neither comments nor inside a quoted fixture body AND that match a call shape.
Whichever is chosen, the KNOWN LIMITATION header block (around lines 42-51) MUST be rewritten to state what the new predicate can and cannot see. It currently claims file-level regex matching as its precedent and names the limitations that follow from that; it must not keep claiming a limitation it no longer has, nor quietly retain one it still does.

DO NOT RE-LITIGATE any of the following -- they are settled and out of scope: the three bad shapes themselves (HAND_DUP, INLINE_LOOP, UNMIGRATED_IMPLICIT_ORDER); the Layer-2 file allowlist mechanism and its existing permanent entries; the deliberately narrow scripts/tests/ scan corpus and the documented reason it does not use lint_corpus_scan_collect_files's shared-corpus path; and the mandatory-declaration contract itself. Only check 3's counting predicate is in question.

VERIFICATION OBLIGATION.
  - scripts/tests/test-lint-subject-resolution-declaration.sh Case 3 (around lines 110-133) already seeds a genuine missing-declaration file and asserts a non-zero exit whose message names the seeded file. That case MUST stay green: the fix must not blind the check to the real defect it exists to catch.
  - Add a new case that is RED before the fix and GREEN after: a fully compliant suite whose comment names the resolver identifier without naming the declarer. This is the regression anchor for the false positive.
  - Gate 27 in scripts/verify-deploy.sh (around line 1980) runs this lint with --verbose over the source store and must stay green.
  - Restoring the de-identified prose in the five suites above to name the identifier directly is the natural end-to-end confirmation, and is what actually removes the standing trap for the next author. Decide whether to do that here or to leave it as follow-up, and say which.

DOCUMENTATION. context/standards/shell-script-testing.md (around lines 153-168) states the mandatory-declaration contract and describes this lint as detecting "a common_test_resolve_subject call with no paired common_test_declare_subject". That description is currently aspirational rather than accurate -- the implementation counts mentions, not calls. If the predicate becomes call-shaped, the description becomes true as written; if it stays count-based, the doc must say so plainly. Either way the doc must not leave a reader believing comments are exempt from the count when they are not.

DEPENDENCY RATIONALE (file territory, not a sequencing preference). Task 448 declares agent-system/extensions/core/scripts/lint/ and agent-system/extensions/core/scripts/tests/ as whole directories in its file_scope, plus context/standards/shell-script-testing.md -- every file this record edits falls inside that declaration. This repository runs concurrent writers in one shared working tree, so an unordered overlap is sequenced by a dependency edge rather than left to chance.

PRIOR ART -- DISPOSED OF EXPLICITLY AT CREATION TIME, DO NOT REDISCOVER OR RE-LITIGATE.
  - Task 418 (completed) is this record's parent. It created this lint, the explicit common_test_resolve_subject/common_test_declare_subject pair, the mandatory-declaration contract, and Gate 27 itself -- and it applied the prose-rewording workaround described above. The defect reported here is in what that work shipped, not a gap it left unexplored. The relationship is parent_task, not duplication.
  - Task 448 (open) declares scripts/lint/ and scripts/tests/ as whole directories plus context/standards/shell-script-testing.md. Its subject is containing a test harness's deliberate-break mutation of the shared source store -- a different defect in overlapping territory. Sequenced here by dependency edge; nothing in its scope is re-litigated.
  - Task 445 (open) and task 511 (open) both declare context/standards/shell-script-testing.md. 445 is the Gate 8 expected-versus-new failure distinction; 511 is an enumeration grep sweeping a gitignored venv. Both are documentation-only overlaps on one shared file and are deliberately left unsequenced rather than chained, to avoid over-constraining the backlog.
  - Task 435 (open) declares agent-system/extensions/core/scripts/ and agent-system/extensions/core/context/ as whole directories, for a repo-wide per-class prose reword of three deleted lifecycle command names. That declaration overlaps essentially every agent-system record and is deliberately left unsequenced on the same grounds the rest of the backlog leaves it unsequenced.
  - The creation-time backlog audit returned a cluster of roughly 0.5-scored duplicate-of-open and covered-by-closed verdicts carrying mechanical_class=none against unrelated records. Those are uncorroborated Pass-2 shortlist entries, inflated by this description's length -- the exact condition task 491 (open) exists to fix. They were checked, not accepted, and are not evidence of duplication.

---

### 522. Fix report/summary heading-skeleton conformance across agents
- **Effort**: medium
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: None
- **Parent**: Task 495
- **Research**: [522_report_summary_skeleton_conformance_across_extensions/reports/01_report-summary-skeleton-conformance.md]
- **Plan**: [522_report_summary_skeleton_conformance_across_extensions/plans/01_skeleton-conformance-remediation.md]
- **Summary**: [522_report_summary_skeleton_conformance_across_extensions/summaries/01_skeleton-conformance-remediation-summary.md]

**Description**: Report and summary heading skeletons are nonconformant across fifteen agents beyond the four already remediated.

A mechanical sweep against validate-artifact.sh's own REPORT_SECTIONS and SUMMARY_SECTIONS lists, using the validator's own regex, found heading-contract gaps well beyond the four formal research agents whose conformance work produced this finding:

CONFIRMED FAIL, summary skeleton missing Impacts, Follow-ups and References:
  agent-system/extensions/nix/agents/nix-implementation-agent.md
  agent-system/extensions/nvim/agents/neovim-implementation-agent.md
  agent-system/extensions/web/agents/web-implementation-agent.md
CONFIRMED FAIL, report skeleton missing Context and Scope:
  agent-system/extensions/web/agents/web-research-agent.md
DOMAIN-SHAPED, larger pre-existing cluster (ten founder, three present, two epidemiology agents): skeletons use domain-customised headings such as Summary in place of Executive Summary, yet still write into specs report directories subject to the generic check.
NO SKELETON AT ALL: seven agents across typst, z3, books, latex, python, rust and cslib carry neither an embedded report skeleton nor a pointer to the canonical contract.

The authoritative enumeration is specs/495_formal_research_agents_report_section_conformance/fixtures/sweep-baseline.txt, produced and re-run by the formal-agent conformance work. It is explicitly authoritative over that work's own research report, which undercounted the founder-extension list (the sweep found ten founder agents failing; the report described eight while listing nine).

The canonical required-heading contract now lives once in report-format.md and summary-format.md, with general-research-agent.md and the four formal agents pointing at it rather than carrying their own copies. That pointer-not-copy pattern is the template to follow here; do not reintroduce per-agent verbatim copies.

Decide per cluster rather than uniformly: the four confirmed FAILs are straightforward remediation, while the domain-shaped cluster needs a ruling on whether a domain-customised skeleton should conform to the generic contract or whether the validator should recognise a declared domain shape. Resolve that ruling before editing fifteen files.

CHANNEL: /orchestrate conclusion channel (c), follow-up task, session sess_1793993117_98582a.
CITATIONS: {task 495, iss_1793997449338_BjRvG0} class artifact-format-gap, and {task 495, iss_1794018627494_M2yr6l} class measurement discrepancy.

BACKLOG RECONCILIATION: the audit returned one real mechanical hit, subset-of-open against reword_dead_lifecycle_command_prose_per_class, which shares the three implementation-agent paths above. That record rewords dead lifecycle-command prose per class and site; this one fixes report and summary heading skeletons. The shared paths are a coarse footprint match, not intent overlap, so no dependency edge is asserted here. If the two are ever dispatched concurrently, batch admission's own file_scope overlap check will serialize them. Every other duplicate-of-open verdict carries shared_paths null and mechanical_class none, i.e. semantic threshold noise.

---

### 521. Fix the agent glob to match the -implement-agent.md variant
- **Effort**: low
- **Status**: [PARTIAL]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Parent**: Task 478
- **Research**: [521_check_n_completeness_net_glob_misses_implement_variant/reports/01_check-n-glob-implement-variant.md]
- **Plan**: [521_check_n_completeness_net_glob_misses_implement_variant/plans/01_check-n-implement-glob.md]
- **Summary**: [521_check_n_completeness_net_glob_misses_implement_variant/summaries/01_check-n-implement-glob-summary.md]

**Description**: lint-agent-contracts.sh Check N completeness-net glob does not match the -implement-agent.md naming variant.

Check N (Net 1/Net 2) enumerates the agents its completeness net must cover with the glob '*implementation*agent.md'. That pattern does not match the '*-implement-agent.md' variant, so epi-implement-agent.md and founder-implement-agent.md fall outside the net entirely. One consequence is already observable: CHECK_G_EXCLUDED_RELATIVE_PATHS lists epi-implement-agent.md, but because the glob never reaches that file, the exclusion entry is dead code that can never fire.

Found mechanically while redesigning Check J as fail-closed, and deliberately left unfixed there because it falls outside that work's declared file_scope.

Deciding between widening the glob, sourcing Net 1/Net 2 from enumerate_dispatchable_agents(), and normalising the agent filename convention is the substance of this task. Prefer the enumerate_dispatchable_agents() route if it holds up: the Check J fix established that sourcing a check's universe from a filename glob is itself the trap, and Check J now iterates that function directly.

CHANNEL: /orchestrate conclusion channel (c), follow-up task, session sess_1793993117_98582a.
CITATIONS: {task 478, iss_1793993679918_nAiaZ8}, class COVERAGE_GAP, severity minor.

BACKLOG RECONCILIATION: three open records name lint-agent-contracts.sh in their own file_scope (audit_cross_extension_bounded_wait_duplication, durable_record_for_gate_enforced_verbatim_fragments, rebase_bounded_wait_guidance_on_180s_ceiling), but all three concern bounded-wait prose and verbatim-fragment enforcement, not Check N's enumeration source. No intent overlap, so no dependency edge is asserted. Every duplicate-of-open verdict the audit returned for this proposal carries shared_paths null and mechanical_class none, i.e. semantic threshold noise rather than real territory overlap.

---

### 518. State the blockers[] admission contract and continuation-on-partial requirement at every handoff-authoring site
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 435, Task 472, Task 473
- **Research**: [518_handoff_blockers_admission_contract_at_authoring_sites/reports/01_handoff-blockers-admission-contract.md]
- **Plan**: [518_handoff_blockers_admission_contract_at_authoring_sites/plans/01_handoff-blockers-admission-contract.md]
- **Summary**: [518_handoff_blockers_admission_contract_at_authoring_sites/summaries/01_handoff-blockers-admission-contract-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Resolve source_dir from <project-root>/.claude-extensions.json and edit at the path mirroring the deployed one. REDEPLOY AFTERWARDS via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

## Goal

Every handoff-authoring site must state two facts it currently states nowhere: that the base orchestrate engine LENGTH-COUNTS `blockers[]` and therefore admits no non-blocking entry, and that a continuation pointer is required when `status = "partial"`. A resolved retrospective note placed in `blockers[]` must be recognizable as the defect it is at the moment of authoring, not after it has already stranded a task.

## Provenance

Observed in session sess_1793988163_b25d4a, 2026-11-06, on task 418 (explicit_lint_fixture_test_subject_resolution). Phases 1-3 completed cleanly, were committed, and verified green. The implement dispatch's wrap-up then wrote a handoff that hard-blocked the task from any further dispatch. The defect was in the ARTIFACT, not in the implementation:

  1. The wrap-up placed an already-RESOLVED retrospective note into `blockers[]`. The note concerned transient API transport instability and its own text ended "No blocker prevents resuming phases 4-8 in a normal dispatch". Per docs/architecture/handoff-schema.md's `blockers` field definition, the base engine "only ever reads `blockers | length`, never individual" field content -- so a self-described non-blocker is structurally indistinguishable from a live one.
  2. The same write omitted `continuation_path`, which the validator expects when status is `partial`.

The orchestrator's own postflight independently raised HANDOFF_VALIDATION_FAILED and attributed it to agent-system/extensions/core/agents/general-implementation-agent.md.

## The gate, and its asymmetry

scripts/orchestrate-triage-classify.sh's `partial` branch (verified 2026-11-06, the `elif $status == "partial"` block) evaluates in this order:

  - `if $cont` -> group "implement" (routes to implement EVEN WITH blockers present)
  - `elif ($bc > 0)` -> group "needs_human"
  - `else` -> group "implement"

With `cont=false` and `bc=1`, only needs_human is reachable. Note the asymmetry the authoring sites never mention: a continuation pointer ALONE would have routed to implement with the blocker entry still present. Two independent omissions were each individually sufficient to avoid the strand, and the authoring instruction makes neither salient.

## MEASURED SCOPE -- the gap is systemic, not one agent's

The change request scoped this to general-implementation-agent.md. Measurement (2026-11-06) shows the gap is universal and the instruction is duplicated verbatim:

  - 43 files under agent-system/extensions/*/ carry the identical boilerplate paragraph beginning "`summary` and `blockers` are BOTH required top-level fields." Enumerated: core/agents/{general-implementation,planner,reviser}-agent.md plus 40 extension agents across books, cslib, email, epidemiology, filetypes, founder, latex, lean, nix, nvim, present, python, rust, typst, web, z3.
  - ZERO of them contain the string `continuation_path`. Verified by grep across every handoff-writing agent including general-research-agent.md.
  - ZERO of them state that `blockers[]` is length-counted, or that an entry is admissible only when progress is genuinely prevented.
  - What the paragraph DOES say is entirely about not OMITTING the fields: "`[]` is normal and expected on a clean researched/planned/implemented return. The handoff validator FAILS on either one missing, so write both every time." It is an anti-omission instruction with no admission criterion, which is the precise hole that admits a resolved note.

## A CONTRADICTION in the shared hard-mode contract

context/contracts/wrap-up.md (the H9 contract, `--hard`-only by its own header, loaded by ~48 agents) is the one place that discusses a blocker-bearing partial, and it instructs the exact shape that strands a task. Its "`blocked` vs. `partial`-with-`blockers`" subsection reads: "Use `partial` with a populated `blockers[]` entry AND NO `continuation_path` when some phases completed successfully but a specific remaining phase is blocked by a cause outside the agent's control".

For the case that subsection describes -- a genuinely external, unclosable blocker -- needs_human is the INTENDED routing, and the subsection even says so ("stops same-run redispatch ... routes the task to a visible human-escalation row"). So this is not simply wrong. But it is the only prose an agent has to pattern-match against, it never states that the omission of the pointer is what does the routing, and it was not loaded at all in the observed run (standard mode never loads this file). An agent in standard mode has no guidance whatsoever; an agent in hard mode has guidance that reads as a template for "blockers plus no continuation".

Also note: `summary` is the correct home for a resolved retrospective note. The engine does not count it.

## WHAT TASK 472 ALREADY OWNS -- read before planning, do not re-litigate

472 (handoff_validator_crash_and_defect_record_gap, not_started) is the sibling record and already owns two items that would otherwise be in scope here. This record is deliberately scoped to the DELTA.

  - 472 acceptance item 3 owns "The blockers element shape is stated at the authoring site(s), alongside the existing `artifacts[]` object-shape sentence." That is element SHAPE -- object versus bare string. THIS record is about ADMISSION SEMANTICS: whether an entry belongs in the array at all. Both are holes in the same paragraph and the fixes land in the same sentences, which is why the dependency edge below exists.
  - 472 acceptance item 4 owns "The Check 5 partial/continuation question has an explicit recorded verdict, and the validator, the schema document and the authoring instruction state the same thing", and its body instructs the implementer to establish whether the advisory WARN was a deliberate ruling. THE MECHANICAL-GUARD QUESTION FOR continuation-on-partial IS THEREFORE 472'S TO RULE ON, NOT THIS RECORD'S. Do not independently decide to make validate-handoff.sh's Check 5 blocking; read 472's landed verdict and conform the prose to it.
  - 472 names only THREE authoring sites (core/agents/general-implementation-agent.md, lean/agents/lean-implementation-agent.md, lean/agents/lean-implementation-hard-agent.md). As scoped it would fix 3 of the 43 sites carrying the paragraph. The remaining 40 are this record's territory.
  - 472 does NOT include context/contracts/wrap-up.md in its file_scope at all, so the contradiction above is unowned.

## CANDIDATE APPROACHES -- weigh, do not assume

Presented as candidates with tradeoffs. The plan must choose and record why.

(A) PROSE AT EVERY SITE. Extend the existing boilerplate paragraph in all 43 files with an admission criterion ("an entry here asserts that progress is PREVENTED; the engine counts entries and does not read them, so a resolved or informational note belongs in `summary`") and a continuation-on-partial sentence.
    + Reaches every authoring site, including standard mode where no contract file loads.
    + Matches the precedent 472 cites: the closed record pin_handoff_artifacts_element_shape fixed the adjacent `artifacts[]` hole by pinning prose at the authoring sites.
    - 43-file edit, which is the kind of duplicated-prose sweep that keeps recurring. 435 (reword_dead_lifecycle_command_prose_per_class) is already an in-flight sweep over this same corpus for a different reason.

(B) CENTRALIZE, THEN POINT. Move the handoff-authoring paragraph into one shared context file loaded in BOTH modes (wrap-up.md cannot serve: it is `--hard`-only) and replace the 43 copies with a reference. context/contracts/phase-closure.md is already cited by wrap-up.md as "the universal recording site ... loaded in both modes" and is a candidate host.
    + Removes the duplication that is the root cause of this class of gap recurring, and fixes the next such gap once instead of 43 times.
    - Larger blast radius; changes what every handoff-writing agent loads. Must verify the host file is genuinely loaded on every handoff-writing dispatch (research, plan, implement, standard and hard) before relying on it -- an unverified assumption here silently removes the instruction from some sites.

(C) MECHANICAL GUARD ON ADMISSION. Have validate-handoff.sh (or hooks/validate-handoff-location.sh, which already gates every handoff Write/Edit) reject a `blockers[]` entry that is self-evidently non-blocking, or require a continuation pointer whenever blockers are present on a `partial`.
    + Catches the defect at write time regardless of what prose the agent loaded, which is the only approach that does not depend on the agent having read anything.
    - "Self-evidently non-blocking" is not mechanically decidable from entry text; a guard would have to key on something coarser. The continuation-pointer half of this is 472's call per the note above. A guard that forces a continuation pointer whenever blockers exist would also break the legitimate external-blocker case wrap-up.md describes, where needs_human IS the wanted outcome.
    NOTE the existing enforcement asymmetry worth stating in whichever direction is chosen: hooks/validate-handoff-location.sh rejects an ABSENT `blockers` key with exit 2 at write time, but nothing checks what an entry asserts.

(D) COMPLEMENT, NOT ALTERNATIVE. (A or B) for the admission criterion, plus whatever 472 rules for the continuation pointer. Probably the intended shape, but the plan must say so explicitly rather than inherit it.

Also in scope either way: resolve the wrap-up.md subsection so it states WHY the pointer's absence routes to human escalation, rather than presenting "blockers and no continuation_path" as a bare template.

## Acceptance

  1. Every handoff-authoring site reachable by a standard-mode implement dispatch states that `blockers[]` is length-counted by the engine and that an entry asserts progress is prevented, with `summary` named as the home for resolved or informational notes. "Every site" means all 43 measured files, or a verified-loaded shared host plus references, per the chosen approach.
  2. The continuation-on-partial requirement is stated at the authoring sites, conforming to 472's recorded Check 5 verdict rather than re-deciding it.
  3. context/contracts/wrap-up.md's "`blocked` vs. `partial`-with-`blockers`" subsection explains the routing consequence of omitting the continuation pointer instead of presenting the shape as a template.
  4. A fixture test asserts the admission criterion is enforced, if and only if approach (C) is adopted for it; if the chosen approach is prose-only, record explicitly that no mechanical check is added and why.
  5. The asymmetry is stated once at whichever site is authoritative: a continuation pointer routes a blocker-bearing partial to implement, its absence routes to human escalation.

## Backlog reconciliation

Audited against the full backlog corpus via audit-task-proposals.sh before creation. Recall-biased by design; returned covered-by-closed 73, duplicate-of-open 14, overlaps-open 3, scope-blind 41, subset-of-open 1. The discriminations that matter:

  - 472 -- the sibling record. NOT a duplicate but a genuine partial overlap, handled by scoping this record to the delta and by the serializing edge. See the dedicated section above for the item-by-item split. If an operator prefers, the two could be merged; they were kept separate because 472 is a validator-crash-and-recorder-attribution record whose prose items are secondary, while this record's whole subject is the authoring contract across 43 sites.
  - 435 -- shares the entire agent corpus (it declares core/agents/ and 16 extension agents/ directories wholesale) for an unrelated prose-rewording sweep. Concurrent edits to the same 43 files are a live conflict risk. Serializing edge declared. 472 declares the same edge for the same reason.
  - 430, 446, 486, 515, 517 -- each shares only general-implementation-agent.md and concerns phase-commit staging, file_scope reconciliation, or rebase-wait guidance. Different subjects; rejected as covering. No edges declared: single-file overlap on a large file, and over-serializing on it would stall this record behind five unrelated records.
  - 378 -- reviser-agent handoff contract contradiction, defect class HANDOFF_STALE_OR_ABSENT (a writer emitting NO handoff). This record is about a handoff that was written and admitted a bad entry. Rejected as covering; already an edge-predecessor of 472, so it is serialized transitively.

Dependency edges are SERIALIZING, on shared file territory and on 472's Check 5 ruling:

  - 472 -- shares the authoring sites and owns the element-shape and Check 5 items this record must conform to rather than duplicate. This is the one edge with a genuine logical component: acceptance item 2 cannot be discharged before 472's verdict lands.
  - 435 -- shares the whole agent corpus for an unrelated sweep.

## Why this is worth fixing

The observed run lost nothing recoverable -- phases 1-3 were committed and green -- but the task could not be re-dispatched by any ordinary path, and the only thing wrong was two fields in a wrap-up artifact. The cost is paid by an operator diagnosing a strand by hand, and the trigger is an instruction paragraph that tells 43 agents to always write a field while telling none of them what the field means.

=== SECOND INDEPENDENT OCCURRENCE (appended) ===

This record's Provenance section names one observation. A second, independent occurrence has since been measured, from a DIFFERENT implementation agent on a different task: an implement dispatch closed its final phase [PARTIAL] having written a populated blockers[] entry and omitted continuation_path, and the task routed to needs_human exactly as this record's "The gate, and its asymmetry" section predicts. The strand reproduced with no new mechanism and no new mitigation in between, which makes this defect recurrent rather than a one-off and raises the expected value of the 43-site sweep. Session sess_1795662456_de6235, 2026-11-26.

Note additionally that the entry in the second occurrence carried a third element shape, {description, resolution} -- relevant to the element-shape item this record defers to its sibling record.

---

### 516. Stop the Lean plan compliance check failing on not-yet-reached end-state deliverables
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: lean-extension
- **Dependencies**: Task 493, Task 504, Task 515, Task 579
- **Research**: [516_lean_compliance_check_end_state_goal_polarity/reports/01_end-state-goal-polarity.md]
- **Plan**: [516_lean_compliance_check_end_state_goal_polarity/plans/01_end-state-goal-polarity.md]
- **Summary**: [516_lean_compliance_check_end_state_goal_polarity/summaries/01_end-state-goal-polarity-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: `agent-system/extensions/lean/**` and `agent-system/extensions/core/**` in THIS repository (never a deployed `.claude/**` tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see `rules/source-store-deploy-boundary.md`). Re-derive the store rather than trusting this note: `source_dir` lives PER-EXTENSION at `.extensions.<name>.source_dir` in a consumer repo's `<project-root>/.claude-extensions.json`, NOT as a top-level key. Edit at the path mirroring the deployed one, then REDEPLOY via `deploy-headless.sh`. No task-number references and no record-versioning language in any file landing under `agent-system/**`; both are permitted in this description and elsewhere in `specs/**`.

ORIGIN: conclusion stage (channel b, agent-system changes) of an `/orchestrate` invocation over task 867 in `~/Projects/BimodalLogic`, session `sess_1793993028_251d86`, user-approved at the orchestrate-lead level and dispatched to the meta builder for task creation only. FILED HERE, NOT IN BimodalLogic, per the mis-siting correction under #390. The identifier 867 is a BimodalLogic number and does NOT resolve in this repository.

CITATION, reproducible against the consumer repository where it was observed -- `BimodalLogic:867:iss_1793993819916_UOHnrR` (class `costly`):

  jq -c 'select(.entry_id=="iss_1793993819916_UOHnrR")' \
    ~/Projects/BimodalLogic/specs/867_formalize_gabbay_separation_ztime/issues.jsonl

========================================================================
THE DEFECT, in one sentence: `scripts/lean-plan-compliance-check.sh` returns `COMPLIANCE_CHECK: failed` whenever a plan's MISSING list consists of the task's END-STATE DELIVERABLES -- declarations that only the plan's FINAL phases produce and that no earlier phase can possibly reach -- because its single global `**Goal Polarity**` field cannot express a plan-end-state goal, and so cannot distinguish "this declaration is missing because the plan diverged" from "this declaration is missing because its phase has not run yet".

MEASURED, carried-unverified from the cited entry. At Phase 22.1 of 28 the ENTIRE missing list was `sepZ`, `sepZ_sepClauses`, `separationOver_ztime`, `trZ`, `openTruthAt_iff_trZ`, `openValidIn_ztime_iff_trZ`, `plusTruthAt_sepZ_iff` -- every one of them produced by Phases 25-26. The verdict was IDENTICAL against two different plan revisions of the same task, which is the evidence that this is a property of the script and not of either plan. A gate that is red by construction for 24 of a 28-phase plan's phases teaches implementers to ignore it, which is the real cost.

=== VERIFY THE MECHANISM FIRST, do not trust this summary ===
In the source store, `extensions/lean/scripts/lean-plan-compliance-check.sh` resolves `**Goal Polarity**` with a single `grep -oP` over the whole plan file, lowercases it, and then branches three ways (re-derive; line numbers move):
- polarity set and NOT `refutation` -> `COMPLIANCE_CHECK: skipped`, with a message conceding that "a mixed or otherwise non-refutation polarity cannot be expressed by this single global field";
- polarity `refutation` -> every harvested name must be ABSENT;
- polarity absent (the default) -> MUST-EXIST: every harvested name must be PRESENT, and any `[MISSING]` fails the whole check.
The field is therefore already admitted to be an inexpressive single global switch. This record is the third call on that inexpressiveness, after the keyword-exclusion and colon-optional narrowings the script's own header records -- which is itself evidence about where the contract belongs.

=== THE DECISION THIS RECORD OWES, with alternatives recorded on their own merits ===
  (a) PER-PHASE REACHABILITY. Teach the check which phase introduces each goal name, so a name whose introducing phase has not run is reported as `[PENDING]` and does not fail the check. Strongest verdict, and the only one that distinguishes real divergence from normal progress -- but it needs a per-goal phase attribution the plan format does not carry today, so it implies a `plan-format.md` change and a new authoring obligation on every Lean plan.
  (b) A PLAN-END-STATE POLARITY VALUE. Add a third polarity (e.g. `end-state`) meaning "these names are expected only once the final phase lands", under which a MISSING list is reported but not failed before the plan is complete. Cheapest, and expressible in the existing single global field -- but it buys leniency by discarding the divergence signal for the whole plan, so a genuinely diverged plan also stops failing.
  (c) GATE THE CHECK ON PLAN COMPLETION. Run the MUST-EXIST branch only at the plan's final phase and `skipped` before it. Preserves the signal exactly where it is sound and needs no format change -- but it means the check contributes nothing for most of a long plan's life, which may be the honest answer rather than a defect.
Weigh (b) and (c) against the `skipped` precedent the script ALREADY sets for an inexpressible polarity: that precedent chose honest abstention over a wrong verdict, which is an argument for (c). Weigh (a) against the authoring cost it pushes onto every plan. Whichever is chosen, "strip the end-state names out of the Goals block" must NOT be the settled answer -- that is the same readability-destroying workaround pattern a sibling record already rejected for this script.

=== SCOPE BOUNDARY, binding ===
This record owns ONLY the phase-reachability-versus-divergence question. It does NOT own WHICH backticked tokens in the `**Goals**` block count as goal declarations -- that is #504's territory (over-broad harvest picking up prose binder names and pre-existing cross-referenced lemmas). The two are genuinely disjoint: narrowing the harvest to leading identifiers would NOT fix this defect, because every name in the measured missing list above IS a leading identifier and a genuine plan deliverable. #504 must land first (edge declared below) so this record reasons over a settled name set.

=== VERIFICATION ===
Extend `scripts/tests/test-lean-plan-compliance-check.sh` and the `scripts/tests/fixtures/challenge/` fixture set rather than replacing them. The minimum bar is a regression fixture that is a multi-phase plan whose Goals block declares end-state deliverables, evaluated at a non-final phase, which the check does NOT fail on -- plus a companion fixture of a genuinely DIVERGED plan at the same phase which it still DOES fail on. Without that second fixture the change is indistinguishable from disabling the check. The script's own header warns that two Goals-block readers must not drift apart on which header shapes they accept; find the second reader (`scripts/lean-challenge-snapshot.sh` is the likely one) before changing either.

=== TERRITORY EDGES, declared with rationale rather than as bare numbers ===
- #504 (`lean_goals_block_harvest_contract`, not_started): SEMANTIC predecessor, declares all three of this record's primary files. Owns the harvest contract this record's verdict logic sits downstream of. Not liftable.
- #493 (`plan_format_tier_justification_fixes`, researching): declares `core/context/formats/plan-format.md`, which options (a) and (b) above would also edit. SERIALIZATION-only but currently IN FLIGHT -- reconcile by hand rather than assuming the file is free.
- The predecessor named in this record's `dependencies` alongside those two shares `lean/agents/lean-implementation-agent.md` (the check's invocation site) and is SERIALIZATION-only, operator-liftable with `update-task-status.sh --depends-on-remove` if research confirms this record does not need to touch that agent file at all.
- #813 and #824 (in the originating repository's numbering, migrated or not) own the Challenge block's precedence/snapshot-prerequisite rules and the fixture-dependent gate statement. Do not edit those contracts here.
- #385 (`lean4_plan_with_zero_lean_goals`, completed) and #360 (`validate_carried_unverified_names_a_source`, not_started) are adjacent; read #385's artifacts, since a zero-goals plan and an all-pending-goals plan are near neighbours in this script's branch structure.

DUPLICATE CHECK PERFORMED against the full open backlog and the closed corpus via `scripts/audit-task-proposals.sh` (verdict document recorded on this entry's own `audit_verdict` field). The matcher returned a large `duplicate-of-open` set with no mechanical corroboration -- Pass-2 semantic shortlist output, explicitly not a certified finding -- and it was ruled against: #504 is the one real neighbour and is handled above as a dependency plus an explicit scope boundary, not as absorption.

---

### 513. Mechanically detect a plan phase that closed without its own commit
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 418, Task 446, Task 449, Task 479
- **Research**: [513_phase_commit_boundary_mechanical_check/reports/01_phase_commit_boundary_detection.md]
- **Plan**: [513_phase_commit_boundary_mechanical_check/plans/01_phase-commit-boundary-detector.md]
- **Summary**: [513_phase_commit_boundary_mechanical_check/summaries/01_phase-commit-boundary-detector-summary.md]

**Description**: ONE gap: the phase-checkpoint protocol's one-commit-per-phase rule is a behavioral requirement
with NO mechanical check anywhere. A phase can close without its own commit and nothing notices --
the deviation surfaces only if the implementing agent volunteers it to its own issue log. The
deliverable is the DETECTION, not a change to the rule.

=== MEASURED EVIDENCE -- READ VERBATIM BEFORE COMPOSING ANYTHING ===

CROSS-REPO CITATION, resolvable against the consumer repository where it was observed:
`~/Projects/BimodalLogic/specs/867_formalize_gabbay_separation_ztime/issues.jsonl`, entry_id
`iss_1793965680021_wzYrvU` (class `process`, severity `minor`, resolution `null`,
`suggested_channel: null`). Reproduce with:

  jq -c 'select(.entry_id=="iss_1793965680021_wzYrvU")' \
    ~/Projects/BimodalLogic/specs/867_formalize_gabbay_separation_ztime/issues.jsonl

Its `what_happened` field, verbatim:

  "Phases 18 and 19 both land in ElimHard.lean and were committed together rather than one commit
  per phase. Phase 18 was build-verified green on its own (scoped guarded build, exit 0) before
  Phase 19 began, but no commit was fired at that boundary, so the two cannot now be separated
  without rewriting the file. Deviation from the phase-checkpoint protocol's one-commit-per-phase
  rule."

SILENT is the operative word: Phase 18 was green on its own and a commit was owed at that
boundary; none fired; no gate, script or postflight check registered anything.

=== THE RULE THIS CHECKS ALREADY EXISTS AND IS NOT IN SCOPE TO CHANGE ===

`context/standards/git-staging-scope.md`'s `### implement` section states it outright: "A plan
phase closes with exactly one commit." `context/contracts/phase-closure.md`'s "Marker/commit
synchrony is bidirectional" section states both directions of the companion marker requirement
(promotion-on-commit, and no-promotion-without-evidence) and records that the over-claim incident
"was caught only because the orchestrator cross-checked the marker count against the working
tree" -- i.e. by an ad hoc human cross-check, not by a mechanism.

THE OBSERVED SHAPE IS A THIRD ONE THAT NEITHER DIRECTION COVERS, and saying so is the point of
this record. Promotion-on-commit requires a phase's marker promotion to ride in the same commit as
that phase's final work; a commit carrying phase 18's promotion AND phase 19's work satisfies that
sentence literally while still violating one-commit-per-phase. No existing contract sentence,
script or test in this source store addresses phase COALESCING. Verified by reading the store:
`skill_corroborate_phase_counts` counts phase headings only, and no script correlates a phase
heading with the existence of that phase's own commit.

=== RECURRENCE -- MEASURED IN THE CONSUMER REPO, RE-DERIVABLE, AND FAR BROADER THAN THE SELF-REPORT ===

The deviation is routine rather than exceptional, and in its commonest form it self-declares in
the commit message. Measured 2026-11-06 in `~/Projects/BimodalLogic` (NOT in this store -- this
store's own history has its own, different population, and the check must be validated against
both). Re-derive rather than trusting these figures:

  git -C ~/Projects/BimodalLogic log --oneline --all --grep="phase [0-9]\+-[0-9]\+" | wc -l
  git -C ~/Projects/BimodalLogic log --format=%s --all --grep="phase [0-9]\+-[0-9]\+" \
    | grep -oE '^task [0-9]+' | sort -u | wc -l

110 commits across 82 DISTINCT tasks carry a coalesced `phase N-M` message, against 6697 total
`phase` commits -- about 1.6%. The originating entry's commit is `8bd45b6ea` ("task 867 phase
18-19: ..."). Coalescing is not limited to adjacent pairs: `9c212620c` coalesces three phases
(`phase 2-4`) and `0688a7a3c` coalesces five (`phase 2-6`). Exactly ONE of those 110 produced an
issue-log entry -- the one cited above. The self-report is the outlier, not the violation. That is
the whole argument for a mechanism, and the reason the per-instance `minor` severity must not be
read as "rare".

=== TWO SHAPES, AND AN HONEST STATEMENT OF WHAT A CHEAP CHECK CATCHES ===

  SHAPE 1, DECLARED. The commit message itself names a range (`task {N} phase 18-19: ...`),
  deviating from the `task {N} phase {P}: {phase_name}` convention in `rules/git-workflow.md`.
  Detectable by reading messages alone -- the signal is already sitting in the data and nothing
  reads it. All 110 measured instances are this shape.

  SHAPE 2, UNDECLARED AND STRICTLY WORSE. A commit names ONE phase while carrying two phases'
  work, or a phase marked `[COMPLETED]` has no `phase {P}` commit at all. A message scan cannot
  see this; it needs the completed-phase markers in the plan cross-checked against the set of
  per-phase commits for that task. Research MUST state which shapes the delivered check covers,
  and MUST NOT let Shape 1 coverage be reported as coverage of the rule.

A plausible economical design, TO BE CONFIRMED OR REJECTED RATHER THAN ASSUMED: the ingredients
already exist and are already called at postflight. `skill_corroborate_phase_counts` (defined in
`scripts/skill-base.sh`, tested by `scripts/tests/test-corroborate-phase-counts.sh`) already
counts conforming phase headings in a plan, and `scripts/orchestrate-cycle-postflight.sh` already
counts a task's commits in a dispatch window via `git log --since` scoped to the task directory
(its `stall_commit_count` derivation). A per-phase commit-existence cross-check -- for every phase
heading marked complete, assert a commit matching `task {N} phase {P}` exists -- reuses both and
catches Shape 2 as well as Shape 1.

=== WHERE THE CHECK BELONGS -- TO BE DECIDED, WITH THE TERRITORY CONSTRAINT STATED ===

  (a) `skill_corroborate_phase_counts` in `scripts/skill-base.sh`. PREFERRED STARTING HYPOTHESIS:
      it already owns plan-phase-heading accounting and already has a dedicated test suite, so the
      check lands beside the data it needs.
  (b) `scripts/orchestrate-cycle-postflight.sh`. The natural surfacing point, but the MOST
      CONTENDED file in this store -- open records #472, #476 and #501 all claim it and its test
      suite, and #501 already carries nine dependency edges. If research concludes a call-site
      edit there is unavoidable, declare the edges on those contenders AT THAT POINT rather than
      editing concurrently; per the batching guardrail an unordered overlap gets an edge, never a
      bare exclusion. Prefer a design where the function's existing output line carries the new
      finding so NO postflight edit is needed -- confirm whether that is possible before assuming
      it.
  (c) The phase-closure contract's own gate sequence. Prose only; carries no detection by itself,
      so it is a complement to (a) or (b), never a substitute.

Prefer the cheapest site that catches both shapes. A detection firing only at task postflight is
still worth building even though it cannot un-coalesce an already-landed commit: the measured cost
of the observed instance is irreversibility (the two phases "cannot now be separated without
rewriting the file"), so the realistic value is a named, counted deviation the next dispatch and
the operator can see -- NOT prevention. Do not design for a blocking refusal at the phase-commit
boundary unless research shows it is as cheap AND cannot strand verified-green work; stranding
green work is a worse failure than the deviation it would prevent.

=== TERRITORY -- WHY THE DEPENDENCY EDGES EXIST ===

This record's declared files are claimed by four open records, so it SEQUENCES rather than
excludes (batching guardrail):
  - `scripts/skill-base.sh` and `context/contracts/phase-closure.md` -- claimed by #446 (close the
    plan-to-file_scope reconciliation gap and make a containment drop non-advisory).
  - `scripts/tests/test-corroborate-phase-counts.sh` -- claimed by #418 (make the
    lint-fixture-test family subject resolution explicit and self-declaring), which is `planned`
    and will move that suite's fixture conventions; authoring a new case before that lands means
    writing it twice.
  - `context/contracts/phase-closure.md` -- additionally claimed by #449 (site the Batch Gate
    Deferral directive where it is read before the phase's verification is launched) and #479
    (require every task to name a landing target).
Read each one's CURRENT text before editing a shared file; do not reintroduce or re-correct
anything they fix. If the implementer finds the `phase-closure.md` edit can be deferred to a
follow-up without losing the third-direction statement, the edges carried solely for that file
(#449, #479) may be dropped at that point, with the reasoning recorded.

=== THE NEAREST ADJACENT MECHANISM, AND WHY IT DOES NOT COVER THIS ===

A closed record already surfaces a per-cycle scoped commit that was ATTEMPTED AND FAILED
(`git-commit-scoped.sh` exiting a loud, attributable code at the cycle-postflight commit call
site) into the dispatched task's own status. That is the opposite input: a commit that fired and
returned an error, which the system already sees. This record's shape is a commit that was never
attempted at all, so no exit code, no error and no issue entry exists to surface -- the boundary
simply passed in silence. A reader who finds that record should not read it as coverage here.

=== NON-GOALS ===

(1) NO change to the one-commit-per-phase rule itself, in either
    `context/standards/git-staging-scope.md` or `rules/git-workflow.md`. The rule is correct; it
    is unchecked. Adding the check must not restate, relax or re-derive the rule.
(2) No history rewrite to separate already-coalesced commits, in the originating task or in any of
    the 81 other affected tasks in that repository. History rewrites are barred while other
    writers are live (`rules/git-workflow.md`).
(3) No retroactive issue-log backfill for the 109 unreported instances.
(4) No change to the marker-promotion contract's two existing directions, and no change to the
    `[PARTIAL]`/`[BLOCKED]` status machinery.
(5) NOT the adjacent generated-surface question. The per-phase generated-surface regeneration
    obligation and the Batch Gate Deferral narrowing are owned by #449, which already carries the
    sibling citation from this same consumer-repo issue log (`{867,
    iss_1793914994233_yAr1ND}`) in its FOLDED IN section. This record owns commit-boundary
    ACCOUNTING only; do not write into #449's subject.

=== ACCEPTANCE ===

(1) A check exists that, given a task with a coalesced phase commit, names the deviation
    mechanically -- without any agent self-report.
(2) Run against `~/Projects/BimodalLogic`'s existing history, the check reports that repository's
    measured population (re-derived at implementation time rather than trusted from this record),
    and does NOT fire on a conforming `task {N} phase {P}:` commit nor on the sanctioned
    per-objective substep form `task {N} phase {P}.{O}: {objective}`.
(3) The delivered coverage is stated explicitly against Shape 1 and Shape 2, with any uncovered
    shape named rather than left implied.
(4) If a blocking refusal is introduced anywhere, the research record states why it cannot strand
    verified-green work.
(5) A case in the chosen site's existing test suite (EXTEND it, do not replace existing cases)
    that fixtures a coalesced phase boundary and FAILS against the unmodified code before the fix
    lands -- the suites are green while the gap is live, so a case that cannot fail first proves
    nothing.
(6) The deploy verification this store already requires reports clean afterwards.

=== DELIVERABLE HYGIENE ===

Every edited file lies outside `specs/**`, so its prose and any new message string must carry no
task-number references (`rules/no-task-references-in-deliverables.md`) and no record-versioning
language (`rules/no-record-versioning-in-deliverables.md`). Durable anchors that MAY be cited
freely: the file names (`skill-base.sh`, `orchestrate-cycle-postflight.sh`, `phase-closure.md`,
`git-staging-scope.md`), the function name `skill_corroborate_phase_counts`, the variable name
`stall_commit_count`, the commit-message conventions `task {N} phase {P}: {phase_name}` and
`task {N} phase {P}.{O}: {objective}`, and section headings. The originating task number, the
issue entry_id, the adjacent record numbers, the specific commit shas and the measured counts may
NOT appear in any deliverable -- they live in this record only.

=== SITING NOTE -- WHY THIS RECORD IS HERE AND NOT IN THE CONSUMER REPO ===

The defect was observed in `~/Projects/BimodalLogic`, but its edit targets resolve only under this
source store. That consumer repository carries only a deployed, disposable `.claude/` tree
regenerated from here (`rules/source-store-deploy-boundary.md`), and it already carries a
frozen-record tracker counting 32 non-terminal `meta` records that name source-store paths and
therefore cannot be worked there -- a dispatch picking one up there can read nothing it is meant
to edit and commit nothing it manages to write. A sibling record filed there from this same issue
log was abandoned on that exact ground, with its work folded into #449 here. This record is
therefore filed at the store from the outset rather than filed there and migrated.

=== PROVENANCE ===

Raised by /orchestrate's conclusion stage, channel (b) agent-system changes, user-approved at the
orchestrate-lead level for session `sess_1793989212_34b9e4` while orchestrating the originating
task in the consumer repository. Originating entry cited verbatim above; it records
`suggested_channel: null`, so the channel classification is the conclusion stage's own.

RE-MEASURED AND RULED (commit-layer cluster ordering, specs/decisions/commit-layer-cluster-ordering.md): Ruling: NEEDS REVISION. The check covers commit BRANCH TARGET in the same pass as commit existence; there is one detector, not two. (1) It takes an expected-ref parameter, default HEAD, and reports "commit exists but is not on the expected ref" as a finding class distinct from "no commit". A commit visible under --all but not reachable from the expected ref is the wrong-branch finding. (2) It runs before any squash landing, or reads the pre-squash ref: after a squash, per-phase commits are absent from the integration branch by design. (3) Matching is on the commit subject only. This description's own repro uses git log --grep, which also searches bodies, and a squash commit that lists phases in its body would match falsely. (4) A phase whose only changes were gitignored specs/ paths has no commit by design (git-commit-scoped.sh exit 8) and must not be counted as a missing commit. Item (4) is read from the code and rules/git-workflow.md, not reproduced in a fixture. ORDERING: branch_aware_orchestration_and_squash_landing (655) now depends on this task and passes the resolved work branch as the expected ref.

---

### 511. Require git grep, not plain grep, for scope-hypothesis counts
- **Effort**: small
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Parent**: Task 419

**Description**: A plain recursive grep used to enumerate a corpus transiently swept in 24+ vendored third-party package files from the literature extension's gitignored, environment-local venv, inflating a measured scope hypothesis from 3 expected files to a count including files nothing tracks. The measurement was corrected by re-running under git grep, which respects gitignore. Establish the enumeration standard so the next measurement does not repeat it: prefer git grep, or an explicit prune of gitignored and vendored paths, wherever a count or file set is measured for a scope hypothesis, an audit-result table, or a verification criterion; and record where that rule lives so it is discoverable from the testing standard. Evidence: specs/419_enforce_state_write_convention_python_channel/issues.jsonl entry iss_1793956472656_kB4iUI.

---

### 510. Fix a missing lib dependency in the predispatch-review test fixture
- **Effort**: small
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Parent**: Task 401
- **Research**: [510_predispatch_review_test_temp_lib_incomplete/reports/01_fixture-lib-derive-mechanism.md]
- **Plan**: [510_predispatch_review_test_temp_lib_incomplete/plans/01_fixture-drift-guard-already-discharged.md]
- **Summary**: [510_predispatch_review_test_temp_lib_incomplete/summaries/01_fixture-drift-guard-already-discharged-summary.md]

**Description**: test-orchestrate-predispatch-review.sh scenario 10 (the --repair write path) fails 2 of 34 assertions. The suite builds a throwaway temp .claude/scripts/lib/ holding only common.sh, task-lookup-lib.sh and file-scope-overlap.sh, but state-write.sh also sources lib/project-number-inuse.sh, which the fixture omits. Make the fixture's lib/ set complete, preferably by deriving it from what state-write.sh actually sources so it cannot drift again, and confirm scenario 10 goes green. Prior art: the closed record fix_test_fixtures_missing_task_lookup_lib fixed this same defect class in the same fixture for a different missing lib, so a derive-rather-than-enumerate fix is what stops a third recurrence. Evidence: specs/401_cross_repo_source_store_gate_blindness/issues.jsonl entry iss_1793953314830_G6QG5A, recorded while verifying the parent record's own covering suite; the failure is pre-existing and was not introduced by the parent's edits.

---

### 509. Make a redeploy phase declarable without polluting file_scope, and bar a pre-redeploy phase from asserting a deployed-vs-source drift gate
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: file-scope-lifecycle
- **Dependencies**: Task 446, Task 452, Task 575
- **Research**: [509_redeploy_phase_declaration_and_gate_criterion/reports/01_redeploy-phase-gate-criterion.md]
- **Plan**: [509_redeploy_phase_declaration_and_gate_criterion/plans/01_redeploy-phase-gate-criterion.md]
- **Summary**: [509_redeploy_phase_declaration_and_gate_criterion/summaries/01_redeploy-phase-gate-criterion-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: Conclusion stage (channel b, agent-system change request) of an /orchestrate invocation that drove seven tasks to completion, session sess_1793947646_0784d9. User-approved at the lead level and dispatched to the meta builder for task creation only. All three citing entries come from one task, which hit both halves of this defect inside a single plan.

CITATIONS -- specs/494_phase_commit_task_own_artifact_scope_carveout/issues.jsonl:
  {task 494, iss_1793948939447_o36RLL} -- class "scope declaration", severity minor, plan phase. Half (i).
  {task 494, iss_1793959179573_3BHjT4} -- class "gate collision", severity minor, implement phase. Half (ii).
  {task 494, iss_1793961716350_rmdGtR} -- class "gate collision", severity minor, implement phase. Supporting evidence for half (ii); its Batch-Gate-Deferral half belongs to an existing record, named under TERRITORY below.

SEVERITY: minor per the entries. Both halves are plan-format and harvest-contract gaps, not script bugs -- state them as such and resist the pull toward a code fix that pins a rule nobody wrote down.

=== HALF (i): AN HONEST REDEPLOY PHASE POLLUTES ITS OWN file_scope ===

As recorded: "The redeploy phase must declare the regenerated deployed .claude/** paths in its Files to modify block for honesty, which makes them land in this task's harvested file_scope alongside the __WHOLE_TREE__ sentinel. A future consumer of that file_scope could misread those three .claude/** entries as declared hand-edit targets, which rules/source-store-deploy-boundary.md forbids. Confirmed by a harvest dry-run: file_scope ends up carrying both the source-store triple and its deployed mirror."

The bind is real in both directions and must not be resolved by making the declaration dishonest. A redeploy phase genuinely does change those paths, and a Files-to-modify block that omits them understates what the phase does. But file_scope is simultaneously the phase-commit containment input and the batch-admission territory contract between concurrently dispatched tasks, and a deployed .claude/** path appearing there reads as a declared hand-edit target -- the exact thing the source-store/deploy boundary rule forbids.

THE ASK for half (i) -- decide and implement one rule, recording the reasoning:
  (1) Distinguish the two kinds of entry at the harvest, so a deploy-OUTPUT path is recorded as such rather than as a declared edit target. Weigh what every downstream consumer does with the field before choosing a representation; a shape change to file_scope is not free.
  (2) Keep file_scope as a flat list of hand-edit targets only, and give the redeploy phase a different, stated way to be honest about its regenerated output -- for instance declaring the deploy as its product in prose while the Files-to-modify block names only the source-store paths and the sentinel, with the convention written down so the next author does not re-derive it from a refusal.
  (3) Rule that the __WHOLE_TREE__ sentinel already carries this and the enumerated .claude/** paths are redundant -- if so, say so in the plan format AND make the harvest drop them, so honesty and the field's meaning stop pulling against each other.
Whichever is chosen, the rule must be stated where a plan author reads it before writing a redeploy phase, not only where a harvest implementer reads it.

=== HALF (ii): A PRE-REDEPLOY PHASE CANNOT ASSERT A DRIFT GATE ===

As recorded: "Phase 3's own verification criterion demanded a clean verify-deploy.sh --skip-slow --only-gate 3,4 pass, but gate 3 (doc-lint) structurally cannot pass until Phase 4's redeploy: it reports deployed-vs-source drift for Phase 1/2's already-committed, not-yet-deployed script changes, plus an index-entries.json line-count mismatch for this phase's own doc edit whose fix script refuses to run outside a deployed tree. Gate 4 (task-reference lint) passes cleanly now. Deferred to Phase 4's redeploy and full gate run, recorded as a deviation in the phase-3 progress file and annotated in the plan."

This is a SELF-DEFEATING criterion, not a flaky gate: the phase's own committed-but-not-yet-deployed work is what makes the gate red, so the criterion is unsatisfiable by construction for every phase that precedes the plan's own redeploy phase. A plan can be internally correct in every other respect and still contain a criterion no implementer can discharge, which forces a recorded deviation on a phase that in fact passed everything it could.

WHY THE EXISTING BASELINE-RELATIVE RECORD DOES NOT COVER IT: the open record baseline_relative_gate_criteria requires a baseline-relative verdict, and its WHEN clause binds "whenever a phase's verification criterion invokes a gate whose scope exceeds the phase's edit scope AND that gate is not green at the task's starting commit". Verified by direct read of that record at creation time. Here the gate may well be green at the starting commit -- it goes red BECAUSE of this task's own in-flight, correctly-committed, not-yet-deployed changes. The trigger is different, so the rule does not reach the case. This half is the SIBLING rule, to be sited beside it rather than folded into it, and this record must be read against whatever that record actually lands rather than against its description.

THE ASK for half (ii) -- add the sibling rule to plan-format.md, sited with the baseline-relative criterion rule and the existing rule on naming a tool's entry point in verification criteria, and propagate it to the planner's own contract. The rule must state at least:
  - WHEN it binds: a phase whose verification criterion invokes a gate that compares the deployed tree against the source store, where the same plan contains a later redeploy phase.
  - WHAT the criterion must say instead: a verdict the phase can actually discharge -- its own scoped suites, plus the drift gate deferred by name to the redeploy phase -- never an absolute clean pass on a drift gate that the phase's own undeployed work makes red.
  - WHERE the drift gate IS legitimately asserted: at or after the redeploy phase, which is also the phase that can run a fix script requiring a deployed tree.
  - That a deferral stated up front in the plan is not a deviation. The cited incident had to record a deviation for a phase that passed everything it could, which mislabels a correct outcome.

HARD CONSTRAINTS:
- Do not weaken gate 3. It reported real drift correctly; the defect is a criterion that demanded an impossible result from it.
- Do not make the plan format longer than it has to be. It is already a long standard whose requirements compete for an author's attention -- site the new rule as a sibling of the existing criterion rules and reuse their framing instead of restating it.
- Any mechanical enforcement is a ruling to make, not an assumption: decide whether validate-artifact.sh can flag a pre-redeploy drift-gate criterion without false-flagging the legitimate post-redeploy assertion, and record the ruling either way. An advisory rule is an acceptable outcome if a check would misfire.
- Half (i) must not be resolved by making a declaration dishonest, and must not silently change what any existing file_scope consumer receives.

VERIFY: for half (i), a harvest dry-run over a plan containing a redeploy phase, pinned in tests/test-plan-file-scope-harvest.sh, showing the chosen representation and showing that a non-redeploy plan's harvest is byte-for-byte unchanged. For half (ii), the documentary check plus whatever validate-artifact.sh ruling lands; if a check is built, pin both the flagged pre-redeploy case and the unflagged post-redeploy case.

TERRITORY EDGES -- both declared files are SHARED FILE TERRITORY, so edges are declared rather than raced:
- close_the_plan_to_file_scope_reconciliation_gap declares plan-file-scope-harvest.sh, its test, and plan-format.md, and owns the plan-to-file_scope reconciliation this record's half (i) modifies. Filed as a dependency.
- baseline_relative_gate_criteria declares plan-format.md and planner-agent.md and owns the criterion-rule section half (ii) extends. Filed as a dependency.
- Also declaring plan-format.md, with no edge filed because the sections are disjoint -- re-check at plan time and add an edge if they have converged (plan_cross_phase_line_budget_consistency also declares validate-artifact.sh): plan_format_tier_justification_fixes, plan_cross_phase_line_budget_consistency, validate_carried_unverified_names_a_source, cross_task_traceability_and_changelog_verdict, and lean_goals_block_harvest_contract.
- hoist_batch_gate_deferral_directive owns the third citation's other half -- the conflict between a plan's literal instruction to run the full gate set and a dispatch-level deferral directive added after the plan was authored. That half is NOT this record's subject; it is cited here only as corroborating evidence that this plan's gate criteria were unsatisfiable as written.

MECHANICAL OVERLAP FROM BROAD-PREFIX DECLARATIONS, no edge filed: reword_dead_lifecycle_command_prose_per_class declares whole directory prefixes (core/agents/, core/commands/, core/context/, core/hooks/, core/index-entries.json, core/manifest.json) and contain_deliberate_break_source_mutations declares core/scripts/tests/ and core/scripts/lint/ as prefixes, so the directory-prefix overlap predicate reports both against most agent-system records, including every record created in this batch. No dependency edge is filed, matching how the rest of this backlog treats those two blanket declarations. Re-check at admission time and file an edge if either has narrowed to a concrete file this record also touches.

---

### 508. Rule on where shared extension metadata belongs in the containment allowlist, and narrow the repo-wide sync tools' writes
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: file-scope-lifecycle
- **Dependencies**: Task 486
- **Research**: [508_shared_extension_metadata_commit_containment/reports/01_shared-extension-metadata-containment.md]
- **Plan**: [508_shared_extension_metadata_commit_containment/plans/01_shared-extension-metadata-containment.md]
- **Summary**: [508_shared_extension_metadata_commit_containment/summaries/01_shared-extension-metadata-containment-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: Conclusion stage (channel b, agent-system change request) of an /orchestrate invocation that drove seven tasks to completion, session sess_1793947646_0784d9. User-approved at the lead level and dispatched to the meta builder for task creation only. This was the single largest recurring class in that batch -- eleven entries across three tasks -- and it is invisible from any one task's log, visible only once aggregated.

CITATIONS -- eleven entries, all class "scope excursion", severity minor:
  specs/385_lean4_plan_with_zero_lean_goals/issues.jsonl:
    {task 385, iss_1793950513319_uMXkii} -- agent-system/extensions/core/index-entries.json dropped from a phase commit
    {task 385, iss_1793950708481_Uk6joN}
    {task 385, iss_1793952380113_ikARDl} -- agent-system/extensions/lean/index-entries.json dropped
    {task 385, iss_1793952380242_kYKfUz}
    {task 385, iss_1793952413096_GGYyJS} -- agent-system/extensions/lean/manifest.json dropped by git-commit-scoped.sh
    {task 385, iss_1793952413197_lRqjJy}
  specs/401_cross_repo_source_store_gate_blindness/issues.jsonl:
    {task 401, iss_1793953195611_UFJK9U} -- agent-system/extensions/core/index-entries.json dropped
  specs/029_generate_mcp_json_from_extension_manifests/issues.jsonl:
    {task 29, iss_1793951224816_tSSXWU} -- agent-system/extensions/core/index-entries.json dropped
    {task 29, iss_1793951224948_ISWwb2}
    {task 29, iss_1793951677110_EGKmHv} -- agent-system/extensions/memory/index-entries.json dropped
    {task 29, iss_1793951759427_sMN8fo} -- the provenance half, quoted below

SEVERITY: costly in aggregate, though each entry is minor. RECURRING across three independent tasks within one batch.

=== SCOPE NOTE: THIS RECORD IS THE UNCOVERED REMAINDER ===

A duplicate check was performed against the open backlog at creation time, using the ownership map an existing record (cycle_postflight_containment_parity) already states for this problem family. That map is accurate and is reproduced here so this record is not re-litigated:
- feed_undeclared_implement_paths_into_file_scope owns the GENERAL in-dispatch file_scope extension channel.
- manifest_registration_dropped_from_phase_commit owns the EXTENSION-MANIFEST half, including the option of treating the touched extension's own manifest.json as implicitly in scope when the same phase adds a file under that extension's scripts/ tree. Its three options -- implicit widening, a pre-commit obligation, or subsumption by the general mechanism -- are the vocabulary this record's half (1) must choose from rather than reinvent.
- close_the_plan_to_file_scope_reconciliation_gap owns the plan-to-file_scope harvest reconciliation and makes a containment drop non-advisory.
- collapse_perpath_scope_excursion_issue_rows_into_o owns the per-path issue-row fan-out that inflates these counts.
- cycle_postflight_containment_parity owns the cycle-postflight site and the recovery commit.
- The completed record phase_commit_task_own_artifact_scope_carveout landed the ADJACENT case -- admitting a task's own artifact directory as an implicit containment member, as a per-site splice.
- The completed record allowlist_infrastructure_paths_in_scoped_commits landed the shared engine-written-state allowlist that the three containment sites consult.

What is NOT owned by any of the above, and is this record's subject:

HALF (1) -- WHERE DOES SHARED EXTENSION METADATA BELONG? The dominant path in the citations above is index-entries.json, in three different extensions, NOT manifest.json. The manifest half's narrow option is keyed on a phase adding a file under that extension's scripts/ tree; index-entries.json is written by scripts/generate-context-line-counts.sh --write as a repo-wide line_count sync over CONTEXT files, so that key does not reach it. The obvious candidate home is the engine-written-state allowlist, and the question is genuinely open because that library's own admission bar appears to refuse it. Verified by direct read of agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh at creation time, the bar requires a candidate to be BOTH (a) engine-written on behalf of every/many tasks, not authored by one task's own dispatch, AND (b) never legitimately declarable in any one task's own file_scope. Shared extension metadata satisfies (a) and appears to FAIL (b): a task that adds a context file or a script legitimately declares that extension's index-entries.json or manifest.json in its own file_scope, and several open records do exactly that. The same header's rejected-candidates list refuses task-owned specs/ paths on precisely this reasoning. So decide, with the reasoning recorded:
  (1a) Admit agent-system/extensions/*/index-entries.json (and manifest.json, if the manifest-half record's ruling has not already placed it) to the allowlist, and AMEND the stated admission bar to say why a path that is sometimes legitimately declared still belongs -- do not add a member while leaving a bar that forbids it, which would leave the next author with a contradictory rule.
  (1b) Leave the allowlist alone and resolve this at the sync tool instead: have the tool declare what it touched so the obligation surfaces before the commit rather than as a drop.
  (1c) Rule that the general in-dispatch extension channel subsumes it, record that explicitly, and close half (1) rather than leaving it open.
Read the manifest-half record's ruling first if it has landed; this record's half (1) must agree with it or state why it diverges.

HALF (2) -- THE PROVENANCE HAZARD, unowned by anything above. Quoted from {task 29, iss_1793951759427_sMN8fo}: a commit "staged the WHOLE agent-system/extensions/core/index-entries.json file via a jq-rewrite-then-commit, which incidentally also committed three unrelated line_count corrections (plan-format.md 882->910, progress-file.md 270->268, metadata-file-return.md 147->143) that reflected OTHER agents' edits to those files, not mine. Verified all three values are objectively correct (wc -l matches). No content harm; only a provenance/attribution imprecision -- those corrections landed in this task's commit instead of their own authors'." The entry's own lesson: "never jq-rewrite-and-commit an entire shared index file while other writers may be concurrently dirtying unrelated entries in it; prefer a narrower, single-entry jq filter applied immediately before commit." Verified at creation time by direct read: generate-context-line-counts.sh --write "rewrite[s] each index-entries.json in place with corrected line_count values", iterating every extension directory, with no flag to narrow which extension or which entries it writes. sync-manifest-scripts.sh --write is NOT whole-document -- its own header documents a deliberately surgical, line-oriented rewrite of the provides.scripts array block only, precisely to avoid reformatting two manifests that are not jq-canonical elsewhere in the file -- but it too iterates every extension directory with no narrowing flag, so a per-task invocation can still insert entries into an extension a concurrent sibling owns. Two further consequences of the same driver were observed in the same batch and are recorded here as context: one task had to hand-revert foreign hunks a repo-wide tool wrote into a concurrent sibling's territory, and another had a sibling's foreign hunk swept into its own commit anyway.
  THE ASK for half (2): give the repo-wide --write sync tools a narrowing mode -- correct and write only the entries the caller names (or only the entries whose source files the caller touched) -- so a per-task invocation cannot rewrite, stage, or sweep a concurrent sibling's unrelated entries. The unnarrowed whole-corpus --write stays available for a deliberate repo-wide sweep run on its own. Apply the same narrowing to sync-manifest-scripts.sh --write, whose per-block rewrite is already surgical but whose extension iteration is not narrowed; keep its surgical line-oriented mechanics intact rather than replacing them with a jq round-trip.

HARD CONSTRAINTS:
- Do NOT weaken the containment predicate for a genuine excursion. Drop-and-warn for an out-of-territory source edit is correct and must survive intact, pinned by a test.
- Do NOT make any containment check fatal. Fail-open on a missing, empty, or malformed file_scope must stay.
- Preserve the allowlist library's fail-open posture: a failed source, or an empty/unparseable result, must never narrow a site's admitted scope below today's hardcoded two-literal fallback.
- The library is sourced, never executed; keep it setting no shell options a caller inherits.
- --check mode of both sync tools must keep reporting the whole corpus. Narrowing is a --write concern only; a narrowed check would hide real drift.
- If half (1) lands as (1a), do not hand-copy the literal path list into any consumer; the library is the one place the set is defined.

VERIFY: extend tests/test-engine-written-state-paths-lib.sh for the chosen half-(1) ruling and for the unchanged fail-open fallback. For half (2), pin: a narrowed --write correcting only the named entry and leaving a concurrently-wrong sibling entry untouched; an unnarrowed --write still correcting the whole corpus; --check unchanged in both modes; and a malformed narrowing argument refused rather than silently widening to the whole corpus. generate-context-line-counts.sh has no dedicated suite today -- create one, or extend the nearest existing suite and say which, rather than leaving half (2) unpinned.

TERRITORY: this record deliberately declares the allowlist library and the two sync tools, NOT git-commit-phase.sh or git-commit-scoped.sh -- those two files are declared by five other open records between them, and the completed allowlist record already wired all three containment sites to consult the library, so the library is the available lever. If the chosen ruling turns out to require editing a containment site directly, declare the edge to the records holding it and widen the declaration then; do not race it.

DEPENDENCY EDGE: manifest_registration_dropped_from_phase_commit. Its ruling is the direct input to half (1), and a divergent answer here would leave two incompatible rules for one mechanism.

MECHANICAL OVERLAP FROM BROAD-PREFIX DECLARATIONS, no edge filed: reword_dead_lifecycle_command_prose_per_class declares whole directory prefixes (core/agents/, core/commands/, core/context/, core/hooks/, core/index-entries.json, core/manifest.json) and contain_deliberate_break_source_mutations declares core/scripts/tests/ and core/scripts/lint/ as prefixes, so the directory-prefix overlap predicate reports both against most agent-system records, including every record created in this batch. No dependency edge is filed, matching how the rest of this backlog treats those two blanket declarations. Re-check at admission time and file an edge if either has narrowed to a concrete file this record also touches.

---

### 506. Stop the bounded-waiter hook refusing a write whose prose documents the anti-pattern the hook enforces
- **Status**: [PLANNED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Research**: [506_bounded_waiter_hook_fires_on_documenting_prose/reports/01_heredoc-aware-hook-detector.md]
- **Plan**: [506_bounded_waiter_hook_fires_on_documenting_prose/plans/01_heredoc-aware-waiter-detector.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: Conclusion stage (channel b, agent-system change request) of an /orchestrate invocation that drove seven tasks to completion, session sess_1793947646_0784d9. User-approved at the lead level and dispatched to the meta builder for task creation only.

CITATIONS -- {task 415, iss_1793949006050_VDJRUK} in specs/415_exact_pid_process_check_standard/issues.jsonl (class "tooling friction", severity minor, plan phase, suggested_channel null).

SEVERITY: minor per the entry, but self-reinforcing: the content class that trips the hook is exactly the content class that teaches the rule the hook enforces, so the obstruction recurs every time the standard is extended or restated.

LIVE SYMPTOM, as recorded: writing a plan file via a Bash heredoc was refused by the PreToolUse hook hooks/validate-bounded-waiter.sh. The plan's PROSE quoted the process-name-match anti-pattern it was documenting, and the hook's textual shape detection fired on the heredoc command text. Worked around by using the Write tool instead. The same dispatch's implement phase -- authoring a standard whose whole subject is this anti-pattern -- had to be warned in advance to author with Write/Edit rather than a shell heredoc, and that hazard was carried as a risk row in the plan. The hook's own header already concedes the governing principle: "A false positive here is treated as worse than no hook."

ROOT CAUSE (verified by direct read of the source store at creation time; line numbers move, re-derive before editing): the hook blocks on a three-leg conjunction over the raw Bash command text -- (a) an `until` or `while` keyword, (b) a `sleep` call, (c) a name-match liveness test. A heredoc that writes a document ABOUT the forbidden shape puts all three legs into the command text as data, not as a command the shell will run as control flow. A grep of the hook for heredoc, here-doc, prose, or comment handling returns nothing: there is no redirection-aware or quoted-data-aware exclusion anywhere in it, so the detector cannot presently distinguish a live waiter from a file being written that describes one.

THE ASK -- close the false-positive surface without weakening the block on a live waiter. Decide and implement ONE coherent rule, recording the reasoning:
(1) Make the detector heredoc-aware: strip heredoc bodies (and other data-only regions the hook can identify reliably, such as a single-quoted argument to a file-writing redirection) from the text the three-leg conjunction is tested against, then apply the existing conjunction unchanged to what remains. Weigh honestly: shell heredoc quoting has enough variants (<<, <<-, quoted vs unquoted delimiters, nested cases) that a parser pretending to be complete is its own hazard; a deliberately conservative stripper that bails to today's behaviour on anything it cannot parse confidently is the safer shape.
(2) Narrow leg (a) or leg (b) so a data-bearing command cannot satisfy the conjunction -- for instance, requiring the loop keyword to appear in command position rather than anywhere in the text. Weigh against the hook's existing bare-word ruling, which is deliberately stricter than a flag-narrowed match and must not be silently relaxed.
(3) Neither: declare that authoring documentation about this anti-pattern must use Write/Edit, and site that instruction where an agent reads it BEFORE it writes such a file rather than discovering it from a refusal. If this is the ruling, record it in the hook's own header AND in the pattern document the hook enforces, and make the refusal message say so explicitly, so the next author is redirected in one step instead of debugging the block.

HARD CONSTRAINTS:
- The hook must keep blocking a genuine live self-match waiter, pinned by a test. The motivating incident (a name-matching wait loop that matched its own command line and never resolved) must stay refused.
- Keep the fail-OPEN posture on every internal error: a broken guard that blocks every Bash call in the repo is worse than no guard.
- Keep blocking via exit code 2 plus a stderr message; never switch to permissionDecision deny, which is documented-buggy for allow-listed Bash tool calls.
- Keep the hook registered BARE in settings.json: a `2>/dev/null || echo '{}'` wrapper converts exit 2 into exit 0 and silently disables the block.
- Do not introduce a shared library between this hook and its pattern document; the header records that the drift path there is deliberately closed by duplication.

VERIFY: extend agent-system/extensions/core/scripts/tests/test-validate-bounded-waiter.sh with fixtures pinning (a) a heredoc writing prose that quotes all three legs -- ALLOWED, (b) the motivating live waiter -- still BLOCKED, (c) a one-shot name-match conditional outside a loop -- still allowed, (d) a bare name-match and a bare process-list-pipe-grep -- still allowed, and (e) malformed or truncated heredoc input -- fails open to today's verdict rather than erroring.

TERRITORY: hooks/validate-bounded-waiter.sh and tests/test-validate-bounded-waiter.sh are declared by no other open record -- this task holds them alone.

ORDERING NOTE, NOT A DEPENDENCY: the open record same_turn_gate_runs_foreground delivers guidance prose into context/patterns/bounded-build-waiter.md and context/patterns/external-process-wait.md -- precisely the documentation class that trips this hook. No file overlap exists, so no dependency edge is filed; if both are admitted to one batch, land this one first, and until it lands, author that prose with Write/Edit.

MECHANICAL OVERLAP FROM BROAD-PREFIX DECLARATIONS, no edge filed: reword_dead_lifecycle_command_prose_per_class declares whole directory prefixes (core/agents/, core/commands/, core/context/, core/hooks/, core/index-entries.json, core/manifest.json) and contain_deliberate_break_source_mutations declares core/scripts/tests/ and core/scripts/lint/ as prefixes, so the directory-prefix overlap predicate reports both against most agent-system records, including every record created in this batch. No dependency edge is filed, matching how the rest of this backlog treats those two blanket declarations. Re-check at admission time and file an edge if either has narrowed to a concrete file this record also touches.

---

### 502. Require research reports to enumerate generated doc-sync surfaces
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None

**Description**: MIGRATED FROM BimodalLogic 2026-11-05. This record was filed into ~/Projects/BimodalLogic/specs/
by an /orchestrate conclusion-stage channel-(b) dispatch, which files into the repository it runs
in. Its edit targets resolve only under this repository's agent-system/** source store, so it
could neither be read nor committed where it was filed. Moved here under the migrate-mis-sited
record's nine numbered constraints; description body below is preserved verbatim, every iss_*
citation id intact. file_scope has been rewritten to source-store-only paths, which is constraint
(7) and NOT a defect repair.

CROSS-REPO REFERENCE MAP, required by constraint (3). The body below cites BimodalLogic record
numbers, which do not resolve in this repository. Read them as: BimodalLogic #839 ->
plan_contingency_file_scope_and_containment_drop; #785 -> lean_plan_gate_collision_authoring_guidance;
#840 -> lean_unusedarguments_narrow_remedy_route; #847 -> file_scope_external_source_store_containment
-- all four still sited in BimodalLogic and themselves pending the same migration ruling. The
{task, entry_id} citations resolve against ~/Projects/BimodalLogic/specs/{NNN}_{SLUG}/issues.jsonl
and remain readable cross-repo with: jq -c 'select(.entry_id=="<id>")' <that path>.

Its "NOTE ON file_scope AND THE EXTERNAL STORE" paragraph below is now INVERTED and must be read
as history, not instruction: sited here, the agent-system/** paths resolve natively and a phase
commit CAN carry them. Expect no containment drops on those paths from this repository.

========================================================================
META TASK. ONE gap, ONE record: the research phase has no obligation to enumerate the GENERATED
doc-sync companion surface a `.lean` edit forces, so that surface is discovered at plan time -- by
running the file-scope harvester against a draft plan -- or later, by a gate firing
mid-implementation. Two entries from the same task record the same cause.

MEASURED {871, iss_1793913951546_jLdhm5} (class `scope-discovery`, phase `plan`): "The research
report did not cover the generated doc-sync surface at all." Running
`plan-file-scope-harvest.sh` against the DRAFT plan surfaced four companion paths the harvester
augments for any `.lean` edit -- `typst/generated/status.typ` plus three registered README
inventory blocks -- each separately gated by `typst-sync-check.sh` and
`check-module-invariants.sh --emit-inventory --check`. They had to be retrofitted into a late
phase as explicit regeneration tasks, declared files, verification criteria, and two Risks rows.

MEASURED {871, iss_1793927811619_YMJoHw} (class `scope-delta`, phase `implement`): a phase's Scope
Hypothesis predicted zero mentions of a renamed construct in any README; grep found a fourth
surface inside a GENERATED inventory block. Inspection of
`scripts/check-module-invariants.sh`'s `render_block` established that the Description column is
PRESERVED from the existing block (only Lines are refreshed), so that cell is hand-authored and a
hand edit SURVIVES regeneration. That is a non-obvious fact about a generated surface, and the
scope hypothesis predicted its opposite.

WHY THESE ARE ONE GAP. The harvester's own header (`scripts/plan-file-scope-harvest.sh`,
"Generated-surface appending") already documents the augmentation, its `.lean` trigger, its
capability guard (both generator scripts must exist under the resolved repo root, else the whole
addition is inert), and the fact that a plan omitting these "either blocks on the pre-commit
`typst-sync-check.sh` gate or fails `check-module-invariants.sh`'s INV check mid-implementation --
this has happened twice independently." The capability probe that decides whether the augmentation
applies is therefore ALREADY mechanized and already repo-agnostic. Nothing in the research-phase
contract consults it, so the research report can be complete on its own terms and still hand the
planner a surface inventory that is short by four paths.

THE DELIVERABLE is the research-phase contract: `context/processes/research-workflow.md` and the
research agent's own instructions should require a report whose scope inventory names the
generated/derived companion surface for every source file class it expects to be edited, together
with which generator owns each surface and whether any column or region of it is hand-authored
rather than regenerated. Decide deliberately whether the obligation is discharged by prose, by
invoking the existing harvester capability probe at research time, or by both; record the rejected
alternative on its own merits. A research phase cannot be asked to enumerate a repository-specific
generator set from nothing -- so weigh resolving it from the repository's own declarations
(`context/standards/repo-level-declarations.md` is the existing surface) against reusing the
harvester's probe directly.

SCOPE BOUNDARIES, binding. This record does NOT own the harvester's augmentation SET, nor the
containment behavior of a path it fails to augment: open record #839 owns both (its Item 1 settles
whether Scope Hypothesis contingency paths become a second harvest source, and its Item 1 Extended
owns the companion-surface rule keyed on "the phase touches any `.lean` file"). Do not change
`plan-file-scope-harvest.sh`'s augmentation set here. This record also does not own the LEAN
extension's plan-authoring prose record (#785) or its `plan-authoring-gate-collisions.md`
(#785, #840) -- if the `render_block` Description-preservation fact needs a durable home in a
lean-specific pattern note rather than in the core research contract, say so and propose adding it
to that record instead of writing into its declared files.

NOT a repair of this repository's generators. `scripts/check-module-invariants.sh`,
`scripts/typst-sync-check.sh`, `typst/generated/status.typ` and every inventory block are correct
as they stand; the Description-column preservation is deliberate behavior to be DOCUMENTED, not
changed.

EDIT TARGET, binding. Per `rules/source-store-deploy-boundary.md` this repository's `.claude/`
tree is a gitignored, disposable deploy artifact regenerated from a source store; a hand-authored
file under `.claude/**` is silently wiped by the next regeneration -- the edit appears to succeed
and has no lasting effect. Make every edit under the source store at the path mirroring the
deployed one. RE-DERIVE the store rather than trusting this note: `source_dir` lives PER-EXTENSION
at `.extensions.<name>.source_dir` in `<project-root>/.claude-extensions.json`, not as a
top-level key, so a top-level `jq -r '.source_dir'` returning null must NOT be read as the key
being absent. Re-derive with, for example:

  jq -r '.extensions.core.source_dir' .claude-extensions.json

which currently yields `/home/benjamin/.config/nvim/agent-system/extensions/core`. If `source_dir`
is absent or its path does not exist when this task runs, record that as an observation of its own
rather than silently hand-authoring under `.claude/**`.

NOTE ON file_scope AND THE EXTERNAL STORE. The store is a DIFFERENT git repository
(`/home/benjamin/.config/nvim/agent-system`), so the `agent-system/extensions/**` entries in this
task's declared `file_scope` do not resolve inside this repository and a phase commit here cannot
carry them. That mismatch is a known, separately-recorded defect (open backlog record #847) --
expect containment drops on those paths and do not treat them as this task's own defect.

PROVENANCE. The citations below are {task number, entry_id} pairs into
`specs/{NNN}_{SLUG}/issues.jsonl`, readable by `entry_id`; each is reproducible with
`jq -c 'select(.entry_id=="<id>")' specs/{NNN}_{SLUG}/issues.jsonl`. These defects were derived
from the aggregated issue logs of a five-task `/orchestrate` batch run and grouped by class across
tasks. The orchestrator's conclusion stage classified this record to channel (b) (agent-system
change); NO cited entry carries a contrary `suggested_channel` hint -- every one records
`suggested_channel: null`, verified directly.

---

### 501. Give the cycle-postflight containment site predicate parity and a guarded recovery route for a dropped path
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: file-scope-lifecycle
- **Dependencies**: Task 328, Task 430, Task 435, Task 448, Task 461, Task 472, Task 476, Task 484, Task 486, Task 570
- **Research**: [501_cycle_postflight_containment_parity/reports/01_containment-predicate-parity-and-recovery.md]
- **Plan**: [501_cycle_postflight_containment_parity/plans/01_containment-predicate-parity.md]
- **Summary**: [501_cycle_postflight_containment_parity/summaries/01_containment-predicate-parity-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Resolve the extension's own source_dir from <project-root>/.claude-extensions.json (that file carries NO top-level source_dir, only per-extension entries) and edit at the path mirroring the deployed one. REDEPLOY AFTERWARDS via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: conclusion stage (channel b, agent-system change request) of an /orchestrate invocation over task 328, session sess_1793904029_00a39c. User-approved at the lead level.

SEVERITY: minor per drop, but the aggregate effect is that a legitimately-discovered path is first silently omitted from a cycle commit and then recovered by a commit that carries NO containment guarantee at all.

=== SCOPE NOTE: THIS RECORD IS THE UNCOVERED REMAINDER, NOT THE GENERAL PROBLEM ===

The originating change request was framed as the general file_scope-staleness problem with two candidate resolutions (a sanctioned in-dispatch file_scope extension path, versus a containment predicate that accepts a newly-created file under an already-declared parent). A duplicate check performed at creation time established that BOTH framings are already owned, and that three of the four issue ids the request cited are already cited by an existing record:

- #430 (feed_undeclared_implement_paths_into_file_scope) owns the general in-dispatch extension channel, including the proposed_file_scope-extended-to-implement option, the auto-merge-versus-operator-confirmation ruling, and the concurrent-territory-contract constraint. It already cites iss_1792191089627_HbXkDD.
- #486 (stop a required extension manifest.json registration being dropped) owns the extension-manifest half, including the "treat the touched extension's own manifest.json as implicitly in scope" option. It already cites iss_1793841635583_gpNhE6, iss_1793847274112_byw6XR and iss_1793848518784_26KAZz, and it already records the typst-phase recurrence.
- #446 owns the plan-to-file_scope harvest reconciliation and the unread-warning half; #484 owns the per-path issue-row fan-out that produces the large "scope excursion" counts; #494 owns the own-artifact-directory member at the phase-commit site; completed #469 landed the shared engine-written-state allowlist.

No new record was created for the general problem. What remains genuinely unowned is below: it is specific to the CYCLE-POSTFLIGHT containment site and to the recovery commit, neither of which any record above names.

=== EVIDENCE (this run, cycle 1, dispatch_seq 24) ===

orchestrate-cycle-postflight.sh emitted EXCURSION DROPPED for two paths and reported "2 of 11 reported modified_files entries were dropped from this cycle's commit as file_scope excursions":

    agent-system/extensions/literature/manifest.json
    agent-system/extensions/literature/scripts/lib/literature_search_pylib.py

Both were real, chartered work: the phase extracted a shared python library and registered it in that extension's manifest. The dispatch recovered them in a separate labeled follow-up commit, ff880f77259fffd64836f373350710e0b5d1d7b0 ("task 328 phase 11: collapse literature-search.sh's self-internal repetition (follow-up commit)"), which carries exactly those two files and 334 insertions.

SCOPING ACCURACY, STATED SO IT IS NOT OVERSTATED LATER: the 127 entries of class "scope excursion" in specs/328_systematic_script_and_test_corpus_efficiency/issues.jsonl are CUMULATIVE across that task's whole history, not from this run. In this run only cycle 1 hit the condition; cycles 2 and 3 both reported clean containment. This is a recurring structural gap, not an every-phase failure.

=== MECHANICS VERIFIED IN THE SOURCE STORE AT CREATION TIME (re-derive before editing; line numbers move) ===

FINDING 1 -- THE DROP FIRED AT A SITE NO OPEN RECORD OWNS. context/standards/git-staging-scope.md's "Three Containment sites, not one" section (around line 342) names site 1 as orchestrate-cycle-postflight.sh's WORK (h)/(i) filter, site 2 as git-commit-phase.sh's Phase-Commit Containment Self-Check, and site 3 as V10 inside git-commit-scoped.sh. The EXCURSION DROPPED string exists at exactly one place in the corpus, orchestrate-cycle-postflight.sh (WORK (i), around line 1954), so the observed drop is a SITE 1 event. Every open record listed in the scope note above declares git-commit-phase.sh (site 2) and/or git-commit-scoped.sh (site 3) in its file_scope; NONE declares orchestrate-cycle-postflight.sh. #486's file_scope is exactly four paths -- git-commit-phase.sh, its test, general-implementation-agent.md, git-staging-scope.md -- and its VERIFY section extends only test-git-commit-phase.sh. So whatever manifest-registration rule #486 lands will NOT reach the site where this drop actually happened.

FINDING 2 -- THE TWO SITES DO NOT RUN THE SAME PREDICATE, THOUGH THE STANDARD SAYS THEY DO. git-staging-scope.md calls it "the same Containment predicate ... checked at three independent sites". It is not the same predicate:
- Site 1 (orchestrate-cycle-postflight.sh, around lines 1689-1690) tests `$p == $f or ($p | startswith($f))`. Bare startswith, with no path-boundary check and no trailing-slash normalization.
- Site 2 (git-commit-phase.sh's is_contained(), around lines 272-305) normalizes a trailing-slash entry down to a bare directory via a `while [ "${entry%/}" != "$entry" ]` loop and then composes a `"${entry}/*"` glob.
Two consequences follow, in OPPOSITE directions, and both are live today. Site 1 OVER-matches: a declared entry `agent-system/extensions/core/scripts` admits `agent-system/extensions/core/scripts-archive/x.sh`, because startswith has no `/` boundary. Site 1 also does not share site 2's trailing-slash normalization, so the two sites can disagree about the same path against the same declaration. Task 328's own declaration is the worked example: it holds `agent-system/extensions/literature/scripts/tests/` (trailing slash, matched at site 1 only by accident of startswith) and `agent-system/extensions/literature/scripts/literature-search.sh`, but neither `.../scripts/lib/` nor `.../manifest.json` -- so the two dropped paths are genuine non-members at both sites, while the predicates' agreement on OTHER paths is coincidental rather than guaranteed.

FINDING 3 -- THE RECOVERY ROUTE HAS NO CONTAINMENT GUARANTEE. Site 3 (V10 inside git-commit-scoped.sh) is `--task <N>` opt-in only. Its own header (around lines 461-472) states that `containment_scope_arr` is left EMPTY -- "the single disable switch every downstream V10 check consults, never a second flag" -- on any of: --task omitted; no specs/state.json; the task's entry not found; a missing, empty, null or malformed file_scope; or an internal resolution error. Both recovered paths are absent from task 328's declared file_scope (128 entries, checked at creation time, neither path present), yet both landed in ff880f772. So the follow-up commit reached HEAD past all three sites. Establish WHICH mechanism allowed it -- candidates to TEST, not to assume: --task was omitted on the recovery call, so V10 was disabled outright; or --task was supplied and V10's drop-and-warn posture with exit code 7 ("Observability, not a refusal", per that script's header around line 82) still let the commit stand; or the recovery used a route that does not pass through git-commit-scoped.sh at all. Record the verdict. The structural point survives whichever answer lands: the only route available for recovering a path the containment predicate correctly dropped is a commit that re-asserts no containment.

=== REQUIRED OUTCOMES -- decide and implement ONE coherent rule for each, recording the reasoning ===

1. PREDICATE PARITY AT SITE 1. Site 1 and site 2 test a candidate path by the same rule, with a path-boundary-correct containment test and trailing-slash normalization, so the two sites cannot disagree about the same path against the same declaration. Decide WHERE that rule lives: a shared library function both sites source (the precedent is scripts/lib/engine-written-state-paths-lib.sh, which all three sites already share for the allowlist), or a corrected per-site implementation. Weigh honestly -- the allowlist was consolidated into one library precisely because it had been hand-copied at three sites, and this is the same shape of problem one layer down; but a shared function must preserve each site's own fail-open posture, which differs in detail.

2. SITE 1 INHERITS WHATEVER RULE THE EXTENSION-MANIFEST RECORD LANDS. Once #486 settles its manifest-registration question at site 2, site 1 must reach the same verdict rather than keeping the old behaviour. Decide whether that inheritance is structural (because outcome 1 put the rule in one shared place) or a second explicit edit here. If #486 rules for its own option (3) -- close without a rule, on the grounding that #430's general mechanism subsumes it -- record that site 1 needs nothing on this axis and say so explicitly.

3. A GUARDED RECOVERY ROUTE. Give a dispatch one sanctioned way to land a path the predicate correctly dropped, in which the declaration is extended through the existing mutex-guarded state-write.sh path and the extension is itself recorded, so the recovery commit is checked by the same predicate as the commit that dropped the path. This is the half of the originating change request that #430 does NOT own: #430 decides whether and how a dispatch PROPOSES an addition to its own file_scope; this decides what a dispatch may legitimately COMMIT in the window before that proposal has merged. If the ruling is that the two are inseparable and the recovery route is wholly #430's territory, record that and reduce this record to outcomes 1, 2 and 4 rather than leaving the question open.

4. THE STANDARD STOPS MISDESCRIBING ITSELF. git-staging-scope.md's "Three Containment sites, not one" section no longer claims the three sites run the same predicate when they do not, and records whatever parity outcome 1 lands plus the recovery route outcome 3 lands.

=== HARD CONSTRAINTS ===
- The containment check exists to stop a concurrently dispatched session's uncommitted edits being swept into the wrong task's commit (git-staging-scope.md's "Concurrency Qualifier: Targeted Staging Is Necessary But Not Sufficient" section, around lines 223-243, records that hazard as observed in production). NO outcome here may weaken it. In particular, fixing site 1's over-matching must TIGHTEN that site, and a guarded recovery route must not become a general bypass.
- Do NOT make any site fatal. Fail-open on a missing, empty or malformed file_scope is deliberate at all three sites and must stay, as must site 1's detection-only, no-exit-code posture for the WORK (h) advisory itself.
- Do NOT weaken drop-and-warn for a genuine excursion. An out-of-territory source edit must still be dropped, warned, and recorded, pinned by a test.
- Do NOT re-introduce or disturb site 2's trailing-slash normalization or the shared engine-written-state allowlist; both are present and working.
- Do NOT widen a task's declared file_scope by hand as the fix, and do not treat the per-task widening used as a workaround elsewhere as a precedent.
- Any state.json write goes through the mutex-guarded state-write.sh path, never a second writer.

=== ACCEPTANCE ===
- A fixture in test-orchestrate-cycle-postflight.sh proves site 1 and site 2 agree on a shared battery of (declaration, candidate path) pairs, including the trailing-slash directory entry, the boundary case where a declared entry is a string prefix of a NON-child sibling path, and a newly created file under a declared parent directory.
- A fixture proves a genuinely out-of-territory path is still dropped, still warned, and still recorded at site 1.
- A fixture preserves fail-open for a missing, empty and malformed file_scope at site 1.
- The verdict on how ff880f772 landed two non-member paths past all three sites is recorded, with whatever follow-on it implies either fixed here or filed.
- git-staging-scope.md's three-sites section is truthful about the predicates and carries the recovery-route ruling.

=== TERRITORY EDGES -- SEQUENCE, DO NOT PARALLELIZE ===
Dependency edges are declared rather than racing shared files (context/patterns/batch-orchestration-guardrails.md: shared territory is serialized with an edge, never a bare exclusion).
- #486 and #430: this record's outcome 2 consumes #486's ruling, which in turn depends on #430's general mechanism. Both must settle first; neither reaches site 1.
- #461 and #484: both declare git-commit-scoped.sh (#484 also its test), the surface outcome 3 touches. #484 additionally rewrites the per-path issue-record emission that site 1's sibling sites call.
- #494: the nearest neighbour in SHAPE -- it propagates an own-artifact-directory member that sites 1 and 3 already have to site 2 which never received it. This record is the mirror image, propagating to site 1 what sites 2 and 3 have. Neither subsumes the other and their file_scopes are disjoint, but read it before scoping: its account of the three-site propagation gap is the same account, in the opposite direction.
- #435 (82-path lifecycle-prose sweep) is a strict SUPERSET of this record's declared scope: every path here is already in its file_scope. #448, #472, #476 and in-flight #328 each declare test-orchestrate-cycle-postflight.sh and/or test-git-commit-scoped.sh.

=== BACKLOG AUDIT PERFORMED AT CREATION TIME (scripts/audit-task-proposals.sh, full corpus) ===
The matcher's highest-scoring mechanically-overlapping open records were #486 (semantic 0.69), #494 (0.64), #484 (0.57), #430 (0.51) and #446 (0.50) -- precisely the records read and disclaimed in the scope note above. Ruling rendered by the creating surface, not by the script (which never decides duplication): NOT a duplicate. For #486, #494, #430 and #446 the ONLY mechanically shared path is context/standards/git-staging-scope.md, the standard every containment record necessarily amends; none of the four declares orchestrate-cycle-postflight.sh, the site where the cited drop fired. #494 is the closest in shape and is the mirror image rather than the same work: it carries a member sites 1 and 3 already have to site 2, where this record carries to site 1 what sites 2 and 3 have. Every remaining non-trivial verdict was a territory overlap on git-commit-scoped.sh, its suite, or test-orchestrate-cycle-postflight.sh, and is discharged by a dependency edge above rather than a merge. The matcher additionally emitted 41 scope-blind degradations (corpus records declaring no file_scope, emitted unconditionally per that script's documented noise trade-off) and a long tail of semantic-only verdicts in the 0.40-0.53 band against substantively unrelated records; neither class was treated as a duplication signal.

=== ADDED EVIDENCE (2026-11-10): THREE MORE IN-WINDOW RECOVERIES, AT SITE 2, IN THE CORE REPOSITORY ===

Source: conclusion stage (channel b) of an /orchestrate invocation, session sess_1794367153_fe56ab, user-approved at the lead level. Audited against this backlog at creation time; no separate record was created, because outcome 3 of this record already owns the question. Filed here as evidence that outcome 3's window is paid for repeatedly.

CITATIONS -- specs/587_error_logging_contract_and_central_log/issues.jsonl, class "scope excursion":
  iss_1794370223132_3sfBaB, iss_1794375709818_V6uFbt, iss_1794375710170_CXRtB9 -- three legitimate, necessary edits (a runtime-file-pattern doc row, an eager-load budget file pushed over threshold, and a suite count the same change invalidated) dropped from three separate phase commits in ONE task's implement phase, each recovered by hand afterwards.

RELEVANCE TO OUTCOME 3, stated without overstating it: these are SITE 2 drops (git-commit-phase.sh), not the site 1 event this record's findings are built on, so they do not bear on outcome 1's predicate-parity question. What they do establish is that the window outcome 3 addresses -- between a correct drop and the postflight merge of the proposed addition -- costs one incomplete commit per occurrence at site 2 as well, three times in one task, and that the only route available for recovering those paths was again a commit outside the containment contract. The deposit channel closed feed_undeclared_implement_paths_into_file_scope landed did fire for all three paths; it simply resolved after the commits it would have saved. Whatever outcome 3 rules must therefore be stated so that site 2's window is covered by it or explicitly excluded from it, not left ambiguous.

---

### 498. Replace the email preference harvest tally substrate
- **Status**: [HOLD]
- **Held**: 2026-11-10
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 496

**Description**: Port `skill-email-cleanup`'s Stage 7 sender/domain preference harvest off the local knowledge vault, so the memory extension can be retired without breaking email triage. This is the hardest break in the migration and it BLOCKS retirement.

SOURCE STORE IS THE EDIT TARGET: `agent-system/extensions/email/**`, never a deployed `.claude/**` tree, which is a gitignored disposable deploy artifact regenerated from the source store (see `rules/source-store-deploy-boundary.md`). Resolve `source_dir` from `<project-root>/.claude-extensions.json` and edit at the path mirroring the deployed one. REDEPLOY AFTERWARDS via `deploy-headless.sh`.

== WHAT CURRENTLY DEPENDS ON THE LOCAL VAULT ==

Stage 7 of `skill-email-cleanup` is live, executable prose, not a design sketch. It calls `email-preference-harvest.sh dedup .memory/memory-index.json "email/preferences/${ACCOUNT}/${KEY}"` to decide CREATE vs EXTEND vs UPDATE, then applies tally arithmetic via that script's `tally-op` subcommand, gates on its `threshold` subcommand, and resolves mixed senders via `dominant`. It depends on four things the local store provides and the hosted store does not:

1. NAMESPACE-SCOPED TALLY ARITHMETIC -- CREATE once, then UPDATE/EXTEND an accumulating per-sender action count, never one record per message.
2. EXACT-KEY DEDUP FOR RESERVED NAMESPACES -- an exact hit/miss lookup on the key `email/preferences/{account}/{key}`, not a fuzzy or semantic match.
3. ARCHIVE-SCOPE TALLY ISOLATION -- an archive-scope pass records its delta in a separate sub-section and must never merge into the inbox-scope tally.
4. A READABLE INDEX -- the ground-truth tally is read back from the record body before each update.

The hosted store offers none of these. Its write tool is a freeform note with no tally arithmetic, no exact-key namespace dedup, and no local index to read back; and as established in the sapience per-repo storage task, there is no delete API, so a mis-accumulated tally cannot be removed.

== WHAT THIS TASK MUST SETTLE ==

The ruling is deliberately NOT pre-made and is the first thing to decide at plan time: whether the tally substrate becomes (a) a small local state file owned by the email extension itself, with the hosted store receiving only the settled preference as a durable note, or (b) a fully hosted representation read back through repo-filtered search. Argue it both ways and record the verdict with its reason.

Considerations for (a): tally accumulation is high-frequency, low-value intermediate state -- exactly what should NOT go to a store with permanent, undeletable, unreviewed writes. The hosted store's noise gate would also judge most intermediate tally updates operational chatter. Considerations for (b): a second local store is the substrate the migration exists to remove, and reintroducing one under a different name needs justifying.

Whichever is chosen, preserve: the exact-key (not fuzzy) dedup semantics for the reserved namespace, archive-scope isolation as a first-class separate accumulator, the evidentiary threshold gate (uniform-batch this round, or rolling N>=3 at >=80% against the post-update tally), the mixed-sender branch that splits or declines rather than averaging into a false scalar action, and the single consolidated never-silent approval gate.

== CONSTRAINTS ==

- Stage 7 must keep firing ONLY after Stage 6, reading ONLY the Stage 6 executed diff -- never the Stage 2 candidate manifest and never an approved-but-not-yet-executed manifest. The migration must not relax this.
- `.memory/` is READ-ONLY for the duration of the whole migration. This task may read the existing tallies to carry them forward; it must not write to them.
- The deterministic subcommands of `email-preference-harvest.sh` (`normalize`, `freemail`, `identity`, `tally-op`, `dominant`, `threshold`) are pure and should be REUSED unchanged wherever possible. Only `dedup`'s substrate changes. Do not fork the tally arithmetic.

== VERIFICATION ==

- A uniform-batch pass over a fixture produces a CREATE, and a second pass over the same sender produces an EXTEND or UPDATE with a correctly accumulated count -- never a second parallel record.
- An archive-scope pass's delta lands in the archive accumulator and does not perturb the inbox tally.
- A mixed-sender group with no uniform majority either splits by token into distinct keys or declines to aggregate, and never averages.
- A sender below both evidentiary bars is tallied but NOT presented as a strong preference.
- The existing tallies in `.memory/` are carried forward without loss, and `.memory/` is not written to.

---

### 481. Rule on and migrate the 32-record mis-sited agent-system task delta accumulated since the first migration record
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 390
- **Research**: [481_migrate_mis_sited_agent_system_task_delta/reports/01_migration-delta-already-discharged.md]
- **Plan**: [481_migrate_mis_sited_agent_system_task_delta/plans/01_disposition-and-outstanding-fold.md]

**Description**: GOAL. The mis-sited-agent-system-task migration owned by nvim #390 covers EIGHT BimodalLogic records. Thirty-two more non-terminal `task_type: meta` records have accumulated in BimodalLogic's task space since #390 was authored on 2026-10-11, all filing work against the shared source store under ~/.config/nvim/agent-system/**. This record rules on each of the 32 and then migrates or retires them accordingly.

READ #390 IN FULL BEFORE ACTING, AND REUSE ITS CONSTRAINTS BY REFERENCE RATHER THAN RESTATING THEM. #390 carries nine numbered constraints that are the authored contract for HOW a record is moved: (1) renumbering, not copying, since the two repositories keep independent numbering spaces; (2) descriptions preserved verbatim including every iss_* citation id; (3) citations must stay resolvable cross-repo; (4) terminal disposition for each vacated BimodalLogic entry, each with a durable pointer to where the work went; (5) measured git-trackability of the vacated directories; (6) deriving a file_scope for records that declare none; (7) rewriting each file_scope to source-store paths only, which is NOT a defect repair; (8) resolving a dangling dependency edge to an archived task; (9) supplying titles where they are null. Do not re-derive or duplicate these. Where this record needs them, cite them as the predecessor record's numbered constraints.

#390'S OWN MEASUREMENTS ARE STALE AND MUST NOT BE INHERITED. Its task-directory emptiness readings, file_scope contents and record counts were taken 2026-10-11, nearly a month before this record was filed. Re-measure everything this record acts on.

=== THE 32 RECORDS, AND WHY THEY SPLIT FOUR WAYS ===

Measured 2026-11-04 against BimodalLogic's specs/state.json; re-derive every figure before acting. #390 names 767, 768, 769, 770, 730, 741, 752 to move plus 753 as transplant-then-abandon. The remaining 32 non-terminal `meta` records are: 729, 751, 772, 774, 777, 779, 780, 783, 784, 785, 810, 813, 814, 816, 822, 823, 824, 825, 826, 827, 834, 835, 839, 840, 841, 842, 843, 845, 847, 848, 857, 858.

They do not take one uniform treatment. Classified by declared file_scope:

GROUP A -- 19 declare ONLY agent-system/** source-store paths and are unambiguously mis-sited: 785, 810, 813, 822, 823, 824, 825, 826, 827, 834, 835, 839, 840, 841, 842, 843, 845, 857, 858. These are the straightforward moves under #390's constraints.

GROUP B -- 5 are MIXED, declaring both agent-system/** and BimodalLogic-local paths: 772, 777, 783, 814, 816. A mixed record cannot simply move. Either its BimodalLogic-local obligations are split into a separate local record, or the migrated record must state how a cross-repo file_scope is declared at all. That second option is the open question nvim #401 cross_repo_source_store_gate_blindness already owns, so CROSS-REFERENCE #401 AND DO NOT RE-DECIDE IT HERE; if the ruling for a mixed record turns on #401's unanswered question, say so and leave that record pending rather than forcing a disposition.

GROUP C -- 3 declare only BimodalLogic-local or .claude/** paths: 751, 774, 784. These are candidates to STAY. But a .claude/** path is a deploy-artifact path whose real edit target is the source store, so each record's declared scope must be re-read before its siting is settled; a .claude/** declaration is weak evidence of local siting, not proof of it.

GROUP D -- 5 declare NO file_scope at all: 729, 779, 780, 847, 848. This is exactly the condition #390's constraint (6) handles for its own two no-scope records, so reuse that constraint's derive-a-file_scope procedure rather than inventing a second one.

Verify the exact membership of every group against the tree; the four counts above sum to 32 but the classification was made from declared file_scope alone and a re-read may move a record between groups.

=== PHASE 1 IS THE RULING PASS, AND IT GATES EVERYTHING ELSE ===

The per-record covered-versus-not ruling is this record's first phase and no record may be moved, folded or abandoned before it is done. Each of the 32 gets a STATED DISPOSITION with its grounds: `move` (no nvim record covers it), `fold-into-#NNN` (an open nvim record covers it; transplant anything the absorbing record lacks first, per the pattern #390 already uses for its own transplant-then-abandon case), or `abandon-as-covered` (a closed nvim record already covered it). A BULK VERDICT OVER A GROUP IS NOT ACCEPTABLE OUTPUT -- the ruling is per record, by name, each with its grounds.

THE EVIDENCE AVAILABLE, AND ITS MEASURED LIMITS. audit-task-proposals.sh was run over all 40 BimodalLogic meta records against nvim's full corpus (115 active including 44 completed, plus 332 archived). The mechanical Pass-1 file_scope-overlap output was written to a session-scoped scratchpad path that will be gone by the time this record runs, so re-run the audit rather than depending on it. Two limits are load-bearing and must shape how the ruling pass uses the tool:

  (a) MECHANICAL OVERLAP IS NOT COVERAGE. Every one of the 28 source-store-scoped records overlaps some open nvim record, but nvim #328 systematic_script_and_test_corpus_efficiency and #435 reword_dead_lifecycle_command_prose_per_class appear in nearly every shortlist because they are broad-territory sweep records. An overlap verdict naming only a sweep record is not evidence of coverage.

  (b) THE SEMANTIC PASS IS NOISE AT THIS CORPUS SIZE. One proposal drew 110 verdicts. Per context/patterns/backlog-reconciliation.md the script never decides duplication and Pass 2 is an explicitly recall-biased shortlist; at this corpus size it shortlists nearly the whole backlog. The ruling must be made by reading the candidate records, using the shortlist only to bound what gets read.

TWO TOOLING CONSTRAINTS THE RULING PASS MUST RESPECT, BOTH MEASURED. audit-task-proposals.sh dies with `jq: Argument list too long` on batches above roughly two proposals, because these descriptions are very large -- that failure is nvim #858 state_write_audit_verdict_argv_overflow, ALREADY OPEN, so cross-reference it and chunk the audit rather than treating it as a new defect to fix here. And truncating descriptions to fit degrades Pass-2 recall, so truncation is NOT a sound workaround for a ruling pass whose false-abandonment cost is losing a real record: truncation was used only to obtain the mechanical overlap figures cited above, never for a disposition.

=== RECONCILE THE LOCAL COUNTERPART, DO NOT DUPLICATE IT ===

BimodalLogic #784 retire_migrated_source_store_bound_records is status BLOCKED and is the retire-side counterpart on the BimodalLogic side. It sits in Group C of the 32 above, so it is simultaneously a record this task rules on AND a record whose own subject matter overlaps #390's constraint (4) on terminal dispositions for vacated entries. Reconcile the two rather than migrating #784 blindly or duplicating its content; if #784's blocker is what prevents its own disposition, record that and leave it blocked.

=== ADJACENT RECORDS TO CROSS-REFERENCE WITHOUT ABSORBING ===

nvim #391 agent_system_task_siting_and_target_root owns the authoring hole that files these records into the wrong repository in the first place. THIS RECORD IS REMEDIATION, NOT PREVENTION, AND MUST SAY SO: it clears an accumulated backlog and does nothing to stop the next one, which is #391's job. nvim #401 owns cross-repo overlap and dependency blindness (see Group B above). nvim #457 repo_specific_content_in_shared_source_store owns the converse defect -- repo-specific content leaking INTO the shared store -- and is the record that an /orchestrate conclusion-stage dispatch recently discovered had contradicted its own siting assumption.

=== PROVENANCE ===

Raised by the repository owner immediately after an /orchestrate conclusion-stage channel-(b) dispatch folded five proposals into four existing nvim records (#452, #455, #360, #450) and reported that its own siting assumption had been contradicted by #457. The cross-repo siting confusion is therefore recurring in live runs rather than being a historical artifact, which is the argument for ruling on the delta now rather than letting it grow a third time.

=== DEPENDENCY NOTE ===

dependencies: [390] is a user ruling recorded for shared-file-territory serialization: both this record and #390 write ~/.config/nvim/specs/state.json, and the edge serializes them rather than racing a concurrent writer on one file. It carries NO claim that this record needs #390's conclusions.

=== DELIVERABLE HYGIENE ===

This record's own description lives in specs/** and may cite task numbers freely. Any file this record causes to land under agent-system/** must carry no task-number references (rules/no-task-references-in-deliverables.md) and no record-versioning language (rules/no-record-versioning-in-deliverables.md). Note that this record's primary deliverable is task-space mutation (moving and retiring records), not source-store prose, so it may land no agent-system/** files at all.

=== ACCEPTANCE ===

(1) Every one of the 32 records carries a stated disposition with its grounds -- move, fold-into-a-named-nvim-record, or abandon-as-covered -- and no disposition rests on a sweep-record overlap or on a truncated-description semantic verdict alone.
(2) Group membership was re-verified against the tree rather than inherited from this description, and any record that moved between groups is named with the reason.
(3) Each moved record was moved under the predecessor record's nine numbered constraints, cited rather than restated, with its citation ids intact and its vacated BimodalLogic entry given a terminal disposition carrying a durable pointer.
(4) Each Group B mixed record either had its local obligations split out or is recorded as pending on #401's unanswered question; none was force-fitted to a disposition.
(5) BimodalLogic #784 was reconciled with constraint (4) rather than duplicated or blindly migrated.
(6) The record states explicitly that it is remediation and that prevention belongs to #391.
(7) The audit was chunked rather than run in batches large enough to trip the argv overflow, and #858 is cross-referenced rather than re-filed.


========================================================================
AMENDED 2026-11-04 -- FOUR RULINGS PERFORMED AHEAD OF PHASE 1, AND ONE
BLOCKER THIS RECORD MUST SETTLE
========================================================================

The repository owner asked which BimodalLogic records could be abandoned immediately. Four pairs
were read in full ahead of Phase 1. One disposition was executed, one is BLOCKED on a question
this record must now answer, and two are recorded as corrections to assumptions Phase 1 would
otherwise have made. Every figure below was measured 2026-11-04; re-derive before acting.

--- (i) EXECUTED: BimodalLogic #835 is abandoned-as-covered. The delta is now 31, not 32. ---

BimodalLogic:#835 plan_format_baseline_relative_gate_criteria was abandoned on 2026-11-04 and
archived, after transplanting its one unique section into this repository's #452
baseline_relative_gate_criteria under a "FOLDED IN 2026-11-04" heading. Grounds: #452 cites all
three of #835's originating entry_ids, declares a superset file_scope, and had been amended twice
since #835 was filed.

CONSEQUENCES FOR THIS RECORD'S OWN SCOPE, which must be corrected rather than re-measured into:
the 32-record delta is now 31, and Group A is 18 records, not 19. #835 must be struck from the
Group A list. SEPARATELY, A COUNT ERROR IN THIS RECORD'S OWN TEXT: the Group A paragraph above
says "17 of the 32" while listing 19 numbers. Neither figure was ever right; the correct count was
19 before #835's abandonment and is 18 after it. This is exactly why that paragraph instructs
re-verifying group membership against the tree rather than trusting the description.

--- (ii) BLOCKED, AND THIS RECORD MUST SETTLE IT: the absorbing record for BimodalLogic #753 is
CLOSED, so the predecessor's transplant instruction cannot be followed as written. ---

#390 ruled that abandoning BimodalLogic:#753 conclusion_stage_drops_null_resolution_entries is
correct, conditional on first transplanting two items it holds into the absorbing record, and it
added an explicit fail-safe: if the transplant is not possible for any reason encountered, do NOT
abandon #753 -- report it and leave it open.

THE TRANSPLANT IS NOT POSSIBLE AS INSTRUCTED. The absorbing record is this repository's #373
null_resolution_entries_unreachable_by_conclusion_stage, which is status `completed` with 3
artifacts and lives in specs/archive/state.json, not active_projects. #390 was authored assuming
an amendable open record. Checked 2026-11-04: #373 carries no "FOLDED IN" marker, so the
transplant has never happened; the three BimodalLogic mentions in its description are its own
provenance, not an absorption of #753.

WHAT IS NOT IN DOUBT: #373's WORK LANDED, and #753's underlying defect no longer exists. Verified
in BimodalLogic's own deployed tree on 2026-11-04 -- context/contracts/conclusion-stage.md now
states that a null or omitted `resolution` is read identically to `open`, and
`implicit_open_count` is present in both that contract and the live output of
orchestrate-conclusion-aggregate.sh --aggregate (observed returning 6 during an /orchestrate run
that same day). So #753 is not an unfixed defect; its two items are forward-looking notes about
options that were weighed.

THE QUESTION THIS RECORD MUST ANSWER, and it generalizes well beyond #753: where does a transplant
go when the absorbing record is already closed? Amending an archived, completed record is not
obviously right -- it rewrites a settled history and the amendment reaches no future reader of the
live backlog. The candidate routes are (a) amend the archived record anyway, (b) carry the items
on this record instead, as the live record that performed the disposition, (c) file them as a
small open record of their own if they still name actionable work, or (d) abandon #753 with the
items preserved in its own abandonment note and no transplant at all, on the grounds that the
defect is fixed and the notes are no longer load-bearing. DECIDE THIS EXPLICITLY AND IN WRITING;
Phase 1 will meet the same shape again, because 44 of this repository's 115 active records are
`completed` and any of them may turn out to be an absorbing record. Until it is decided, #753
STAYS OPEN per #390's fail-safe.

--- (iii) CORRECTION: BimodalLogic #826's fold direction is INVERTED from the expected one. ---

BimodalLogic:#826 literature_search_zero_result_degraded_contract and this repository's #453
degraded_retrieval_zero_result_directive share the SAME originating entry_id,
iss_1791766528048_mRmvAU, and are the same defect. But #826 is the LARGER record: 12,222
characters against #453's 8,124. So this pair is NOT an abandon-as-covered -- it is a fold of the
BimodalLogic record INTO #453, and roughly 4 KB of content must move before #826 can be retired.
Phase 1 must not read "covered by an open record" as "safe to abandon" here. Treat record SIZE as
a signal worth checking on every pair, in both directions.

--- (iv) CANDIDATE PAIR, NOT YET RULED: BimodalLogic #857 and this repository's #472. ---

BimodalLogic:#857 validate_handoff_crash_and_blockers_shape and #472
handoff_validator_crash_and_defect_record_gap address the same validate-handoff.sh crash. #472 is
15,791 characters against #857's 8,752 and adds a second half (the defect recorder refusing every
consumer-repo attribution) that #857 does not carry. #857's own title additionally promises to
"settle the canonical blockers shape", which may or may not be inside #472's scope. Neither
record cites an entry_id, so there is no provenance shortcut. THIS PAIR REQUIRES READING BOTH IN
FULL and was deliberately left unruled rather than guessed from titles.

--- A BOUNDED READING LIST FOR PHASE 1 ---

Phase 1 does not need to read the whole backlog. 22 of this repository's OPEN records name
BimodalLogic in their own description, which makes them the plausible absorbing records, and the
ruling pass can be bounded to these plus any record a mechanical file_scope overlap adds:
#360, #390, #391, #397, #398, #399, #401, #412, #438, #450, #451, #452, #453, #454, #455, #457,
#462, #463, #464, #472, #479, #481. Note #452 and #481 are this list's own already-disposed and
self entries. This list is a STARTING BOUND, not a closed set: a BimodalLogic record may be
covered by a record that never mentions BimodalLogic, and 44 closed records are outside it
entirely -- see (ii) above for why closed records matter here.


========================================================================
AMENDED 2026-11-05 -- THE DELTA GREW AGAIN DURING AN /orchestrate RUN.
FIVE MORE RULINGS PERFORMED AHEAD OF PHASE 1; THREE RECORDS MOVED.
========================================================================

THIS RECORD'S OWN DELTA IS STALE, AND THE MECHANISM THAT STALED IT IS STILL LIVE. The 2026-11-04
amendment above put the delta at 31. Measured 2026-11-05 against BimodalLogic's specs/state.json
with this record's own two derivation queries, the non-terminal `meta` frozen set is 33:

  group (a), declares at least one agent-system/** path -- 31 records:
    767, 770, 772, 777, 783, 785, 813, 814, 816, 822, 823, 824, 825, 826, 827, 834, 839, 840,
    841, 842, 843, 845, 857, 858, 863, 882, 883, 885, 886, 887, 888
  group (b), declares only .claude/** paths -- 2 of the 5 that query returns are in this set:
    753, 774   (the query also returns 751, 752 and 784, whose declarations are
                BimodalLogic-local -- specs/state.json, specs/ROADMAP.md -- so they are group C
                candidates-to-stay, not group B)

SEVEN RECORDS ARE NEW SINCE THE 2026-11-04 MEASUREMENT: 863, 882, 883, 885, 886, 887, 888. Four of
those seven -- 885, 886, 887, 888 -- were filed on 2026-11-05 by a single /orchestrate
conclusion-stage channel-(b) dispatch, during a six-task batch run in BimodalLogic, WHILE THIS
MIGRATION RECORD WAS ALREADY OPEN. That is the second confirmed instance of the mechanism this
record's PROVENANCE section describes, and it is now measured rather than inferred: the
conclusion stage files channel-(b) tasks into whichever repository the batch ran in, and its
meta-builder dispatch ran a backlog audit that caught a duplicate but had no check for whether a
proposed record's edit target resolves in the repository receiving it.

THE PREVENTION REMAINS #391's, NOT THIS RECORD'S -- but the measurement sharpens what #391 needs
to cover: not only task AUTHORING siting, but the conclusion stage's channel-(b) FILING site
specifically, including the meta-builder's own audit step. Cross-reference #391 and #402
(conclusion_channels_become_evidence_only) and do not re-decide either here.

--- FIVE RULINGS, EACH PER RECORD WITH ITS GROUNDS ---

(i) MOVED: BimodalLogic #886 research_phase_doc_sync_companion_surface -> this repository's #502,
same slug. Grounds for `move` rather than `fold`: its claim is that the RESEARCH phase must
enumerate the generated doc-sync companion surface, and its declared targets are
context/processes/research-workflow.md and agents/general-research-agent.md. No record here
declares either path. The adjacent records own the harvester, not the research contract: #446
close_the_plan_to_file_scope_reconciliation_gap and #455 preflag_module_wiring_invariant_failures
both declare plan-file-scope-harvest.sh and neither reaches the research phase. Not a sweep-record
overlap.

(ii) MOVED: BimodalLogic #887 revise_unavailable_to_dispatched_agent -> #503, same slug. Grounds:
no record here declares commands/revise.md or skills/skill-reviser/SKILL.md. Searched by declared
path, not by name similarity.

(iii) MOVED: BimodalLogic #888 lean_goals_block_harvest_contract -> #504, same slug. Grounds: its
subject is lean-plan-compliance-check.sh's Goals-block token harvest. The two adjacent lean
records, #462 lean_challenge_check_scope_limit and #451 snapshot_lean_challenge_at_plan_time, both
declare lean-challenge-snapshot.sh -- A DIFFERENT SCRIPT. Distinguished by reading the declared
paths, exactly as this record's limit (a) requires. Cross-reference #462; do not merge.

(iv) FOLDED: BimodalLogic #885 per_phase_generated_surface_gates_and_batch_defer -> folded into
#449 hoist_batch_gate_deferral_directive under a "FOLDED IN 2026-11-05" heading, with its five
citations and its measured status.typ line-count drift transplanted first, per the transplant
pattern the predecessor record uses. Grounds: #449 already declares batch-gate-stage.md AND
orchestrate-build-dispatch.sh, which are #885's own declared paths for the deferral half of its
subject; the per-phase sequencing half belongs to #455, which owns the harvester, and the fold note
cross-references it rather than editing it. #885 also declared plan-format.md and planner-agent.md,
which #449 does not -- the sequencing obligation those two paths would carry is stated explicitly
in the fold note so it is not lost.

(v) ABANDON-AS-COVERED: BimodalLogic #858 state_write_audit_verdict_argv_overflow is covered by
this repository's #475 audit_evidence_gate_internal_argjson_spill_bypass, which is OPEN and carries
the more precise diagnosis: the audit-evidence gate's own internal jq invocations pass the whole
verdict as a single --argjson, bypassing the transparent spill the same script implements for
caller-supplied values. A CORRECTION TO THIS RECORD'S OWN TEXT: its "TWO TOOLING CONSTRAINTS"
paragraph calls that defect "nvim #858", but 858 is the BimodalLogic number; the record here is
#475. Fix that reference when Phase 1 runs.
  THE DEFECT WAS RE-OBSERVED LIVE on 2026-11-05 in BimodalLogic, independently of its record:
  state-write.sh --audit-verdict died with `jq: Argument list too long` on a 145KB audit file, and
  the write only succeeded after the verdict array was hand-trimmed to 7KB. So #475 is reproducing,
  not historical, and the trimming workaround degrades exactly the Pass-2 recall this record warns
  against.

--- WHAT THIS AMENDMENT DELIBERATELY DID NOT DO ---

The remaining 28 group-(a) records and both group-(b) records carry NO disposition and were NOT
abandoned. The repository owner asked for the mis-sited records to be abandoned in BimodalLogic;
only the five ruled above were, each paired with a durable pointer per constraint (4). A blanket
abandonment was declined on this record's own terms: Phase 1 gates every disposition, a bulk
verdict over a group is not acceptable output, the false-abandonment cost is losing a real record,
group B mixed records must not be force-fitted while #401's question is open, and #753 carries the
predecessor's standing fail-safe keeping it OPEN until the closed-absorbing-record question in the
2026-11-04 amendment above is settled. Phase 1 still has 30 records to rule on.

---

### 480. Advisory detector for research tasks stranded at RESEARCHED with artifacts but no named landing target
- **Effort**: low
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 479

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Resolve source_dir from <project-root>/.claude-extensions.json and edit at the path mirroring the deployed one. REDEPLOY AFTERWARDS via deploy-headless.sh using the bounded-wait idiom (timeout 540, Bash tool timeout 600000). The originating repo's .claude/ currently reports STALE against its source store, so do NOT read a deployed file as authoritative -- re-derive every line number and every quoted clause from the source store before citing it. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

=== WHAT THIS BUILDS ===

A periodic check that flags any task resting at [RESEARCHED] which carries report or probe artifacts but names NO LANDING TARGET -- surfaced the way the backlog audit surfaces duplicate proposals: advisory and loud, listing each stranded task together with WHAT IT WOULD LOSE ON ARCHIVAL (the specific report and probe paths that leave version control when /todo moves the task directory into the gitignored specs/archive/).

The output's job is to make the loss concrete before it happens. "Task X is stranded" is a line nobody acts on; "Task X is stranded; archiving it removes these 3 files from version control, including a probe no Lake target reaches" is.

=== ADVISORY, NEVER BLOCKING -- THIS IS A HARD CONSTRAINT ===

A stranded task is an OBSERVATION ABOUT THE BACKLOG, not a failure of any build. The check must never fail a build, never block an admission, never gate a commit, and never change an exit code that something else consumes. Ship it advisory, state the promotion criterion if one is even conceivable, and say explicitly in the deliverable that promotion to blocking is NOT part of this change. A loud advisory that an operator reads is worth more than a gate an operator disables.

=== DEFINITION DEPENDENCY ===

"Names no landing target" is defined by the task_landing_target_requirement record, not here. That record defines a landing target as a durable artifact outside specs/ -- a library module, a theorem-index or ledger row, a document or manual section, or a tracked probe under specs/evidence/ -- and establishes both where a task records one and what a research dispatch must emit. This detector DETECTS AGAINST THAT DEFINITION, so it cannot be specified before that record lands. The dependency edge is a genuine content dependency, not a serialization edge: building the detector first would mean inventing a second, drifting definition of the thing being detected.

=== WIRING ===

Wire the check where the other repo-health probes are wired, rather than inventing a new invocation surface. Candidates to evaluate, in writing, before choosing:
  - scripts/validate-state.sh, which already carries a numbered sequence of state.json-level checks and already distinguishes advisory findings from failures. Its per-check conventions are the ones to follow.
  - scripts/assess-repo-health.sh, which emits the repository_health object consumed by /todo's "Sync Repository Metrics" stage. A stranded-task count is plausibly a repository_health metric; note that assess-repo-health.sh's header records `manageable` and `concerning` as deliberately-reserved status values for a future graded metric, so decide whether a stranded count is that metric or a separate advisory entirely.
Rule on which surface owns the check and why; do not wire it into both.

Note the natural adjacency to /todo: archival is the moment the loss becomes real, so an advisory surfaced at /todo time has the best chance of being acted on. The task-abandon-mode.md pattern already states the related obligation for abandonment -- that a guard citing a file by its task-directory path "must be re-pointed, or the file promoted into specs/evidence/, before the task is archived". Re-read that section and make the new check consistent with it rather than duplicating it.

=== FILE SCOPE (re-derive before editing; the planner may narrow or widen with cause) ===

  agent-system/extensions/core/scripts/check-stranded-research.sh   -- new: the detector itself
  agent-system/extensions/core/scripts/validate-state.sh            -- candidate wiring site
  agent-system/extensions/core/context/standards/task-creation-standard.md  -- where the detector's relationship to the landing-target definition is recorded

=== ACCEPTANCE ===

- A task at [RESEARCHED] with report or probe artifacts and no landing target is flagged, by number and name, with the concrete list of paths it would lose on archival.
- A task at [RESEARCHED] that names a landing target is NOT flagged; a task at any other status is not flagged.
- The check's exit code is unaffected by any finding it emits, demonstrated by a fixture test in both the fires and does-not-fire directions.
- The wiring-site decision is recorded with its reasoning, and the check is wired to exactly one surface.
- Run against the real backlog and report the flag count; if it is large, that is a finding about the backlog, not a defect in the check.
- The new script is shellcheck clean per context/standards/shell-strict-mode.md, no task-number references and no record-versioning language land under agent-system/**, and the tree is redeployed and no longer STALE.

---

### 475. Close the audit-evidence gate internal --argjson hole: a large verdict dies with Argument list too long
- **Status**: [COMPLETED]
- **Task Type**: general
- **Topic**: core-agent-system
- **Dependencies**: Task 435
- **Research**: [475_audit_evidence_gate_internal_argjson_spill_bypass/reports/01_argjson-spill-already-fixed.md]
- **Plan**: [475_audit_evidence_gate_internal_argjson_spill_bypass/plans/01_audit-verdict-regression-test.md]
- **Summary**: [475_audit_evidence_gate_internal_argjson_spill_bypass/summaries/01_audit-verdict-regression-test-summary.md]

**Description**: The audit-evidence gate's own internal jq invocations pass the whole audit verdict as a single --argjson argument, bypassing the transparent spill the same script implements for caller-supplied values. A large verdict therefore kills the write with "Argument list too long", and no task can be created.

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/scripts/state-write.sh, never a deployed .claude/** tree (a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Redeploy afterwards via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted in this description.

--- THE DEFECT, verified by reading the source store ---

state-write.sh implements a transparent spill for oversized --argjson values. Its own header states the intent as universal: any --argjson value at or under SPILL_THRESHOLD bytes is forwarded to jq exactly as before, and no existing or future --argjson call site has to change.

That spill covers CALLER-SUPPLIED --arg/--argjson passthrough. It does NOT cover the script's own internal jq invocations. The audit-evidence gate makes two, and both pass a potentially very large script-constructed value directly:

- the live branch: jq -c -n --argjson newnums "$AUDIT_NEW_NUMBERS" --slurpfile stagearr "$STAGE_FILE" --argjson verdicts "$AUDIT_VERDICT_JSON" ...
- the dry-run branch: the same --argjson verdicts "$AUDIT_VERDICT_JSON" pattern

AUDIT_VERDICT_JSON is built earlier by slurping the whole --audit-verdict FILE into a shell variable (jq -c -s normalizing NDJSON to a JSON array), then handed to jq as one argument.

WHY THE CEILING BITES HERE AND NOT AT LAUNCH. MAX_ARG_STRLEN (131,072 bytes) applies to each OS-level execve, as the large-payload test suite already records for the caller-facing case. Passing --audit-verdict FILE is safe at launch because a path is a short argv token. The failure is one level in: the gate's own internal jq is a fresh execve, and the verdict arrives there as a single oversized argument.

OBSERVED, not hypothesized: a meta-builder dispatch hit this with a 150KB verdict file produced by audit-task-proposals.sh over 11 declared file_scope paths. It could only file its task by trimming the verdict to 135 high-signal rows, retaining all discriminating rows and recording the trim in the stored audit_verdict. The perverse incentive is the point: the louder and more thorough the audit evidence, the likelier the write fails. The gate penalizes exactly the thorough audits it exists to require.

--- THE FIX IS ALREADY PRESENT IN THE SAME EXPRESSION ---

That same jq call reads the staged state via --slurpfile stagearr "$STAGE_FILE". The verdict should be read the same way -- from the --audit-verdict file, or from a normalized temp file derived from it, since the script already does the NDJSON normalization -- bound with --slurpfile instead of materialized into a shell variable and passed as --argjson. The filter body currently references $verdicts and would instead read the slurped array's first element, in the same shape $stagearr[0] is already used.

--- SCOPE ---

Fix BOTH call sites. They are the dry-run and live halves of one gate; fixing only the live one leaves --dry-run failing on exactly the inputs the real write now accepts, which is worse than the current symmetric failure.

A sweep for other internal jq invocations in this script passing large script-constructed values as --argjson is in scope. A blind refactor of unrelated call sites is not. The two named above are the confirmed ones.

Do NOT weaken or remove the audit-evidence gate. The gate is correct; only its argument-passing mechanism is wrong. Trimming verdicts to fit is a workaround and should stop being necessary.

--- VERIFICATION ---

Neither existing spill suite covers this path: a grep for audit-verdict in test-state-write-large-payload.sh and test-state-write-spill-names.sh returns zero hits in both. The regression test belongs in the large-payload suite, which already establishes the isolated-temp-root pattern (throwaway TMPROOT, state-write.sh copied byte-for-byte and never told it is under test, no testability hooks in production code).

Construct a verdict file comfortably over the ceiling -- the observed failure was at 150KB against a ~131KB per-argument limit -- and confirm that BOTH a live write and a --dry-run succeed with it, failing before the change and passing after.

--- DEPENDENCY EDGE (serializing only, not a logical prerequisite) ---

dependencies: [435] exists purely to serialize file territory. Task 435
(reword_dead_lifecycle_command_prose_per_class) is a prose pass whose declared file_scope
includes agent-system/extensions/core/scripts/, the directory holding BOTH files this task
edits (state-write.sh and test-state-write-large-payload.sh). The backlog audit classified the
overlap subset-of-open (mech=subset, both declared paths shared, semantic score 0.32): shared
territory, unsafe to edit concurrently, but no content dependency. Nothing 435 produces is
needed by this fix. Once 435 is complete, or its file_scope no longer covers
core/scripts/, this edge can be dropped safely without re-planning this task.

---

### 474. Repair the broken relative links in agent-frontmatter-standard.md
- **Effort**: small
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 431
- **Parent**: Task 468
- **Plan**: [474_repair_agent_frontmatter_standard_links/plans/01_repair-agent-frontmatter-links.md]
- **Summary**: [474_repair_agent_frontmatter_standard_links/summaries/01_repair-agent-frontmatter-links-summary.md]

**Description**: Repair the three broken relative links in reference/standards/agent-frontmatter-standard.md, which an earlier audit could not reach because that file is excluded from its file_scope.

CITATION: {task 468, iss_1793771223560_gro6fv}, class "register delta": "reference/standards/agent-frontmatter-standard.md:352-354 carry 3 broken relative links of their own. The file is excluded from file_scope entirely (record 431), so these cannot be fixed; recorded as a second, file-scope-driven exclusion class for the relative-link resolver alongside the documented CLAUDE.md exclusion."

The three links were found by a relative-link resolver run across the core docs corpus during that audit's Phase 1. The audit repaired 19 such links across 10 other files; these three were the only ones it had to leave behind, and the reason was ownership, not difficulty.

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/. Resolve source_dir from <project-root>/.claude-extensions.json and edit at the path mirroring the deployed one. NEVER hand-author under .claude/**, which is a gitignored, disposable deploy artifact regenerated from the source store -- an edit there appears to succeed and is silently wiped by the next regeneration (rules/source-store-deploy-boundary.md). REDEPLOY AFTERWARDS via agent-system/extensions/core/scripts/deploy-headless.sh using the bounded-wait idiom (timeout 540, Bash tool timeout raised to 600000) to RESULT=landed_verify_clean.

--- REQUIRED OUTCOMES ---

1. Re-derive the broken-link set rather than trusting the line numbers above. The file may have moved since the resolver ran; "lines 352-354" is a snapshot. Resolve every relative link in the file from the file's own directory and report which ones actually fail to resolve now, in both the source store and the deployed tree.

2. Repair each genuinely broken link by finding its real target. Two resolution traps are already documented from the audit that found these and must not be re-stumbled into: (a) a link to ../README.md may be correct -- the core docs hub is docs-README.md, but core/README.md also exists, so ../README.md resolves correctly from some locations and is broken from others; verify per occurrence rather than sweeping. (b) A link to CLAUDE.md inside the core tree resolves only in the DEPLOYED tree, because core/CLAUDE.md is a deploy-generated artifact absent from the source store by design -- that is not a broken link and must be left alone. Classify before editing.

3. Confirm the ownership conflict is actually clear before editing. The exclusion that blocked the earlier fix came from another record's declared file_scope, not from a property of the file. Check whether that record is still open and still claims this file; if it is, either take a dependency edge on it or hand the three links to it rather than editing underneath it, and record which choice was made and why.

4. Verify with the same resolver approach over the whole file, showing zero unexplained unresolved links -- each remaining one classified as a permitted deploy-artifact reference or an explicitly deferred, attributed exclusion.

Do not introduce record-versioning language ("previously", "no longer", "used to", "supersedes") while editing; rules/no-record-versioning-in-deliverables.md forbids it in deliverables, and a link repair gives no reason to narrate the old target.

CONCURRENT TERRITORY NOTE: agent-frontmatter-standard.md is claimed by at least one other open record (431 at the time this was recorded), which is the reason the original fix was blocked. No dependency edge was added at creation time -- outcome 3 above exists precisely to resolve that question against the record set open when this task runs. A batch co-scheduling this task with that record must serialize them rather than run them as parallel siblings.

---

### 473. Strip record-versioning language from the boundary-owned architecture docs
- **Effort**: medium
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 472
- **Parent**: Task 468
- **Plan**: [473_strip_record_versioning_from_architecture_docs/plans/01_strip-record-versioning-architecture-docs.md]
- **Summary**: [473_strip_record_versioning_from_architecture_docs/summaries/01_strip-record-versioning-architecture-docs-summary.md]

**Description**: Strip record-versioning language from the boundary-owned architecture docs that task 468's plan declared out of scope.

CITATION: {task 468, iss_1793770694906_KA3RHa}, class "research_gap": planning re-derivation found that agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md:948-955 and :1393-1397 carry record-versioning prose ("used to", "is retired", "unchanged from before this design existed"). Task 468's plan then recorded a declared boundary adjustment: a corpus-wide sweep is out of scope because roughly 56 forbidden-vocabulary occurrences exist, roughly 53 of them inside architecture files whose territory is owned by other open records, where remediation means restating the protected assertions rather than deleting a phrase. 468 narrowed itself to touched hunks plus three named sites and recorded the remainder for follow-up. This task is that follow-up.

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/. Resolve source_dir from <project-root>/.claude-extensions.json and edit at the path mirroring the deployed one. NEVER hand-author under .claude/**, which is a gitignored, disposable deploy artifact regenerated from the source store -- an edit there appears to succeed and is silently wiped by the next regeneration (rules/source-store-deploy-boundary.md). REDEPLOY AFTERWARDS via agent-system/extensions/core/scripts/deploy-headless.sh using the bounded-wait idiom (timeout 540, Bash tool timeout raised to 600000) to RESULT=landed_verify_clean.

--- WHY THIS IS NOT A FIND-AND-REPLACE ---

The forbidden vocabulary in rules/no-record-versioning-in-deliverables.md ("no longer", "previously", "formerly", "used to", "supersedes", "was retired", "were deleted") is forbidden because it phrases a deliverable relative to an unstated past a future reader cannot verify. In these architecture files the offending phrases are frequently load-bearing: they are attached to a real assertion about how the engine behaves, and deleting the phrase deletes the assertion. Each occurrence therefore needs a rewrite that states the CURRENT design on its own terms, keeping whatever the sentence actually asserts.

Three durable, PERMITTED version axes must not be swept: software/toolchain pins (Lean v4.31.0), file-format and schema versions (schema = 2, book-cert-v2.md), and CI cache-key epoch segments (pnpm-v1-, lake-recheck-v3-). A dated cross-document amendment note on a decision a record OWNS is also permitted. Load context/standards/record-version-exemptions.md for the full exemption taxonomy and the version-ok marker convention BEFORE editing, and use scripts/lib/record-version-patterns.sh as the mechanical source of truth for detection and durable-axis discrimination rather than writing a fresh grep.

--- REQUIRED OUTCOMES ---

1. Re-enumerate the occurrence set first and work from what the enumeration returns, not from the counts above. The "roughly 56 / roughly 53" figures are a research-time snapshot taken before task 468's own edits landed and before three later tasks were created; treat them as an order-of-magnitude expectation only. Report the real current count.

2. Rewrite each in-scope occurrence so the surrounding assertion survives intact. Where a sentence's only content IS the draft history ("this replaces an earlier version"), delete it; where the phrase qualifies a live assertion, restate the assertion in the present tense. Do not introduce a supersession table, a disposition mapping, or a "(v1 Decision N)" attribution while fixing -- those are forbidden by the same rule.

3. Resolve the territory question explicitly before editing. The architecture files carrying the bulk of the occurrences are owned by other open records. Establish which occurrences this task may edit and which must be deferred to the owning record, and record the verdict per file as a boundary register in the plan, the way task 468 did. A deferred occurrence is recorded with its owning record number, never silently skipped.

4. Verify by re-running the mechanical detection over the touched files and showing it clean for every occurrence this task claimed, with each deferral named and attributed. A reduced-but-nonzero count is an acceptable outcome ONLY when every remaining occurrence is an explicit, attributed deferral or a permitted durable axis.

CONCURRENT TERRITORY NOTE: orchestrate-state-machine.md and the surrounding architecture/ docs are claimed by several open records (378, 387, 420, 428, 431, 438, 450 were the boundary-owned set at 468's planning time, and 274 claims batch-admit-schema.md). No dependency edge was added at creation time. A batch co-scheduling any of those with this task must serialize them rather than run them as parallel siblings, and the territory verdict in outcome 3 should be re-derived against the record set that is actually open when this task runs.

---

### 472. Stop validate-handoff.sh aborting on a string-shaped blockers array, and stop the defect recorder refusing every consumer-repo attribution
- **Effort**: 4 hours
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 328, Task 378, Task 428, Task 435, Task 556, Task 570
- **Research**: [472_handoff_validator_crash_and_defect_record_gap/reports/01_validator_crash_and_defect_record_gap.md]
- **Plan**: [472_handoff_validator_crash_and_defect_record_gap/plans/01_validator-crash-and-defect-record-gap.md]
- **Summary**: [472_handoff_validator_crash_and_defect_record_gap/summaries/01_validator_crash_and_defect_record_gap-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/ and agent-system/extensions/lean/ (never .claude/**, a gitignored disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Resolve source_dir from <project-root>/.claude-extensions.json and edit at the path mirroring the deployed one. REDEPLOY AFTERWARDS via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted in this description.

## Goal

A partial-status handoff carrying a non-empty `blockers` array must not crash the handoff validator, must not be reported as a required-field failure it is not, and must not be attributed to the wrong owner. Separately, the system-defect recorder must not refuse every handoff-validation defect raised from a consumer repository.

## Provenance: one dispatch, two coupled defects

Both sub-problems below were observed together in a single dispatch: session sess_1793770123_ca991a, task 761 in the BimodalLogic consumer repo, dispatch_seq 26, agent lean-implementation-agent, phase implement, 2026-11-04. The run recorded defect_class HANDOFF_VALIDATION_FAILED with attributed_path agent-system/extensions/core/skills/skill-orchestrate/SKILL.md and detecting_site skill-orchestrate/SKILL.md:cycle-postflight-handoff-validation. Postflight recovered and persisted `partial` correctly, so no task status was lost.

Sub-problem 2 is what makes sub-problem 1 hard to study after the fact: because the durable append failed, the only record of the firing was this run's in-memory multi-task state, and specs/events.jsonl carries no entry for it. The diagnosis below therefore had to be reconstructed by re-running the validator by hand against the surviving handoff rather than read out of the durable record, and that reconstruction is the only reason the original premise (below) could be corrected at all.

## PREMISE CORRECTION -- read before planning

The change request that produced this record stated that the validator's `partial`-without-continuation WARNING escalated into the postflight ERROR. THAT IS NOT WHAT HAPPENED, and planning against it would send the implementer after a non-defect. Verified by re-running the deployed validator against the surviving handoff at specs/761_ladder_realization_theorem/.orchestrator-handoff.json:

  - validate-handoff.sh exit code was 5, not 0 and not 1.
  - Its output stops after `[PASS] Blockers array present with 4 entry(s)`. The Validation Summary block never printed, so neither of the script's own `exit 0` / `exit 1` summary paths was ever reached.
  - The deployed copy at .claude/scripts/validate-handoff.sh is byte-identical to the source-store copy (diff clean), so a stale deploy tree is excluded as a cause.
  - The warning path is confirmed non-escalating on its own merits: Check 5 calls log_warn, and the summary block maps warnings-only to `exit 0` with `HANDOFF VALIDATION PASSED WITH WARNINGS`.

## Sub-problem 1 (verified root cause): Check 7 aborts under `set -euo pipefail`

The handoff's `blockers` is an array of four PLAIN STRINGS. The schema requires objects. context/schemas/orchestrator-handoff-schema.json defines `blockers.items` as `{"type":"object","required":["phase","target"]}`, and docs/architecture/handoff-schema.md's `blockers` field definition says each entry uses the canonical object shape.

validate-handoff.sh Check 7 iterates the array and evaluates `jq -r ".blockers[$i].phase // \"__MISSING__\""`. Against a string element jq fails with `Cannot index string with string ("phase")` and exits 5. The call suppresses the message with `2>/dev/null` but NOT the exit status, and with `set -euo pipefail` in force (validate-handoff.sh:19) the failed command substitution aborts the whole script with jq's 5. Note the contrast one line earlier: the `blockers_count` assignment is guarded with `|| echo "0"`; the two per-element assignments inside the loop carry no such guard.

Consequences, all three to be addressed:

  (a) A real schema violation is reported as something it is not. orchestrate-cycle-postflight.sh's handoff-validation block treats any nonzero exit as `ERROR: HANDOFF VALIDATION FAILED -- ... fails validate-handoff.sh's required-field checks`. No required-field check failed; every one passed. The block then derives `failing_fields` by grepping the output for `^[FAIL]` lines, finds none, and omits the flag -- so the recorded defect carries no detail naming the actual problem.
  (b) The defect is attributed to the wrong owner. The postflight attributes to skill-orchestrate/SKILL.md (or, via its local resolver, the dispatched agent's file), when the mechanical fault is validate-handoff.sh's own unguarded indexing.
  (c) The authoring site never told the agent the shape. agent-system/extensions/lean/agents/lean-implementation-agent.md's handoff block (around line 216) states explicitly that `artifacts[]` entries "MUST use that schema's `{type, path, summary}` object shape, never a bare path string", and for `blockers` says only that it "is a JSON array, and `[]` is normal and expected". An agent writing a NON-EMPTY blockers array is given no element shape at all, which is exactly the hole that produced a string array here. The same gap should be checked in lean-implementation-hard-agent.md and core/agents/general-implementation-agent.md.

Also determine why the write-time gate did not catch it: hooks/validate-handoff-location.sh is documented as rejecting a write whose `blockers` key is absent, but it evidently does not check element shape, so a string-shaped array passes the write-time gate and only detonates in postflight.

Required outcome for sub-problem 1: a string-shaped (or otherwise non-object) blockers element yields a clean, deterministic FAIL naming the offending index and the expected shape, with the summary block reached and the exit code being the validator's own, never jq's. The authoring instruction and the validator must agree on the element shape, and the authoring site must state it at the point of authoring.

INHERITED NON-GOAL, carried forward from the closed record handoff_required_fields_and_dropped_failure and binding here: DO NOT resolve this by relaxing or deleting Check 7 so the failure stops appearing. A string-shaped blockers array is a real schema violation and must be reported as one. The defect is that it aborts instead of reporting, not that it is checked.

REUSE THE EXISTING FIX PATTERN, DO NOT INVENT ONE. The closed record pin_handoff_artifacts_element_shape solved the identical problem one field over: research dispatches were writing `artifacts` as an array of bare path strings, the consumer's indexing raised the same "Cannot index string" class of error, and the remedy was to pin the element shape unambiguously in the agent contracts. That record's scope covered the research agents and the `artifacts[]` field only. It is the direct reason the implementation-agent instruction carries an explicit `artifacts[]` object-shape sentence and no `blockers[]` equivalent: the earlier work pinned one field at the research sites and stopped there. Follow its shape for `blockers[]` at the implementation sites.

Separately, and NOT the cause of this firing: Check 5's `partial`-without-continuation inconsistency. START BY READING WHAT WAS ALREADY RULED, rather than re-opening it blind. The closed record handoff_required_fields_and_dropped_failure explicitly put this in scope -- "Rule on `sorry_inventory` and `continuation_path` in the same pass: either they are genuinely optional and the WARN should go, or they are expected and belong in whichever mechanism (i)/(ii) establishes." The WARN is still present and still non-escalating, which is consistent with a deliberate ruling that the field is optional and the warning stays advisory. Establish which it was. If it was settled, record that the contract is already coherent and close this item without a change; if the ruling never landed, settle it so the validator, the schema document and the authoring instruction state the same thing. Do not treat it as the explanation for the ERROR under any outcome.

## Sub-problem 2 (verified root cause): the recorder refuses in every consumer repo

The postflight printed `Note: system-defect recording failed (non-fatal)` and the durable specs/events.jsonl record was never written. Reproduced directly: invoking system-defect-record.sh from BimodalLogic with exactly the arguments the postflight call site passes exits 3 with

  [SYSTEM-DEFECT RECORDER] REFUSING: Signal B attribution unresolvable (attributed-path='' dispatched-agent='lean-implementation-agent' did not resolve to a path under agent-system/extensions/**). Log only, no record.

The mechanism: system-defect-record.sh resolves `--dispatched-agent` by globbing "$PROJECT_ROOT"/agent-system/extensions/*/agents/NAME.md. That tree exists only in the source-store repo, never in a consumer repo, so the glob cannot match and the path-prefix case refuses. The handoff-validation call site (orchestrate-cycle-postflight.sh around line 795) passes `--dispatched-agent "$agent_name"` and NO `--attributed-path`, so there is nothing else to resolve from. THIS IS STRUCTURAL, NOT INCIDENTAL: from any consumer repository this call site can never produce a durable record.

Compounding it, the refusal is loud by design but silenced in practice. The recorder writes its REFUSING line to stderr, the call site redirects `2>/dev/null`, and only the generic non-fatal note survives. The operator sees that recording failed but never why.

Note the near-miss in the same block: the postflight DOES compute an `hv_agent_path` fallback to `$attributed_path`, using the same glob -- but it computes it AFTER the recorder call, and passes it only to the in-memory append, never to the recorder.

Scope the fix across call sites rather than patching one. orchestrate-cycle-postflight.sh makes 15 system-defect-record.sh invocations; three pass only `--dispatched-agent` with no `--attributed-path` (around lines 552, 795, 1087) and are therefore subject to the same structural refusal, while the remaining sites do pass `--attributed-path`.

Required outcome for sub-problem 2: either the attribution is resolvable from a consumer repo (e.g. hoist the existing fallback above the call and pass `--attributed-path`), or the refusal is surfaced loudly enough that an operator can act on it. A defect-recording path that fails silently-but-non-fatally defeats the durable-record guarantee the System Defects Detected output section promises, namely that the durable record of each firing is already in specs/events.jsonl. Whichever direction is chosen, the `2>/dev/null` that swallows the recorder's own reason must be reconsidered.

## Acceptance

  1. A fixture handoff whose `blockers` is an array of strings produces a reported FAIL (not an abort, not exit 5), reaches the Validation Summary, and names the offending index -- added to scripts/tests/test-validate-handoff.sh.
  2. A postflight test asserts that a handoff-validation defect raised with only a dispatched-agent name, from a repo with no agent-system/ tree, either records durably or emits a reason the operator can read -- added to scripts/tests/test-orchestrate-cycle-postflight.sh.
  3. The blockers element shape is stated at the authoring site(s), alongside the existing `artifacts[]` object-shape sentence.
  4. The Check 5 partial/continuation question has an explicit recorded verdict, and the validator, the schema document and the authoring instruction state the same thing.

## Backlog reconciliation

Audited against the full backlog corpus via audit-task-proposals.sh (11 declared file_scope paths) before creation, and checked by title and description text. The audit is recall-biased by design and returned 182 covered-by-closed, 24 duplicate-of-open, 6 overlaps-open and 37 scope-blind verdicts; the discriminations that actually matter are below.

TWO CLOSED RECORDS IN THE SAME FAMILY, both checked and both rejected as covering this:

  - pin_handoff_artifacts_element_shape (closed; semantic 0.49) -- REJECTED as covering, ACCEPTED as the pattern to follow. It pinned the `artifacts[]` element shape at the RESEARCH agent sites. This record pins the `blockers[]` element shape at the IMPLEMENTATION agent sites, and additionally fixes the validator's abort, which that record did not touch. A legitimate recurrence of one class at a different field and different sites, not re-litigation.
  - handoff_required_fields_and_dropped_failure (closed; semantic 0.50; shares nearly this record's whole file_scope) -- REJECTED as covering, on two discriminating facts. (1) It addressed a required key being ABSENT; this record addresses a required key being PRESENT with the wrong element type, which is a different failure mode and, unlike absence, aborts the validator rather than failing it. (2) It established the durable-trace requirement that a failed handoff validation leave an events.jsonl row and a detected_defects entry. Sub-problem 2 is that very guarantee not being delivered from a consumer repo -- a shortfall in the mechanism that record built, discovered by exercising it, rather than a new feature request. Any plan here should read that record's (i)/(ii) ruling before touching the validator or the recorder.

Nearest open misses, each checked and rejected as a duplicate:

  - 378 (reviser-agent handoff contract contradiction) -- REJECTED: a different defect class, HANDOFF_STALE_OR_ABSENT, about a writer emitting no handoff at all on a plan dispatch. This record is about a handoff that WAS written and then crashed the validator. Shares docs/architecture/handoff-schema.md, hence the dependency edge.
  - 428 (planner-agent terminal return-meta write) -- REJECTED on intent: return-meta enforcement, not handoff element shape or defect-recorder attribution. Shares three paths (orchestrate-cycle-postflight.sh, its test, handoff-schema.md), hence the dependency edge.
  - 410 (lake-build-guard result-sharing replay) and 430/446 (--file-scope-add restriction) -- unrelated; named here only because they were the two candidates the dispatching stage dropped as already covered.
  - 402 proposes converting the orchestration conclusion stage's channels (b) and (c) from task-creating to evidence-contributing. If that lands first, a record of this shape would arrive as evidence rather than as a task. It does not make this record a duplicate, and this record was created under the contract in force at the time.

Dependency edges are SERIALIZING ONLY, on shared file territory, with no logical dependency in either direction -- nothing here blocks on any of their findings, and an operator who wants this sooner can drop any or all of them:

  - 428 shares three paths (orchestrate-cycle-postflight.sh, its test, handoff-schema.md).
  - 435 shares ten paths; it is a prose-rewording pass across the agent and script corpus, so concurrent edits to the same files are a live conflict risk even though the intents do not overlap.
  - 328 shares seven paths and declares scripts/tests/ and docs/ wholesale, matching the precedent set by the other recently filed lint-defect records.
  - 378 shares handoff-schema.md and is the sibling handoff-contract record.

## Why this is worth fixing despite the clean recovery

Nothing was lost in the observed run, and that is precisely the risk: the failure mode is a correct-outcome run that emits a misattributed defect and then fails to record it. Every future instance costs an operator the same hand reconstruction performed to write this record, and in a consumer repo -- which is where orchestration normally runs -- the durable record will be absent every time.

---

### 462. Give lean-challenge-snapshot.sh --check a scope limit so a research prototype under specs/ stops forcing a false ambiguity failure
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: lean-extension
- **Dependencies**: Task 385, Task 451, Task 539
- **Research**: [462_lean_challenge_check_scope_limit/reports/01_check_scope_limit.md]
- **Plan**: [462_lean_challenge_check_scope_limit/plans/01_check-scope-limit.md]
- **Summary**: [462_lean_challenge_check_scope_limit/summaries/01_check-scope-limit-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: resolve `source_dir` from <project-root>/.claude-extensions.json and edit at the path mirroring the deployed one. Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY AFTERWARDS. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description, which lives under specs/**.

CROSS-REPO CITATION CAVEAT: the issue identifier cited below is an entry in a DIFFERENT repository's issue log -- BimodalLogic, at specs/849_forward_slack_discharge_and_exact_shift_iteration/issues.jsonl. The number 849 is a BimodalLogic task number and does NOT resolve in this repository's state.json; do not try to look it up here. This record is filed here, not in BimodalLogic, because an agent-system change belongs in the repository that owns the source store. Cross-repo overlap has no mechanical representation today; that gap is itself tracked by this repo's cross_repo_source_store_gate_blindness task.

CITATION: BimodalLogic:849:iss_1793754709802_bWVZnZ (class `tooling`, severity minor, implement phase).

=== THE DEFECT ===
`lean-challenge-snapshot.sh --check` has no scope limit, so a compiled research prototype parked under `specs/**` -- the sanctioned place for one -- forces a false ambiguity failure and exit 71 on a tree that is in fact correct.

=== ROOT CAUSE, RE-DERIVED BY DIRECT READ OF THE SOURCE STORE AT FILING (line numbers drift; re-derive before editing) ===
`do_check()` begins ~L198. It resolves each pinned identifier by walking the entire project root:
  - `find_lean_files(root)` (~L273-279) is `os.walk(root)` with `dirnames` filtered to exclude only the directory names ".git", ".lake" and "lake-packages".
  - The comparison loop (~L282-294) iterates that walk over `project_root` and skips exactly one further path, the pinned Challenge artifact itself (`challenge_abs`).
Any other `.lean` file anywhere in the tree is therefore a comparison target, including `specs/{NNN}_{slug}/prototype/*.lean`. When such a prototype declares a pinned name, `ambiguous` (~L297) is non-empty and the branch at ~L306-310 writes "ERROR: '{n}' resolves to more than one declaration in the current tree: {files}" and exits 71.

=== A SECOND ENUMERATION SITE -- DERIVED HERE, DO NOT FIX ONLY ONE ===
The R2 fallback path has its own independent enumeration and its own ambiguity hard-exit:
  - ~L602: `tree = git("ls-tree", "-r", "--name-only", commit)`; ~L605: `lean_files = [p for p in tree.stdout.splitlines() if p.endswith(".lean")]`. That is every `.lean` path in the repo tree at that commit with NO exclusions at all -- not `.lake`, not the Challenge.
  - ~L652-660: `ambiguous` non-empty writes "ERROR: R2 fallback found more than one declaration named '{n}' at commit {commit[:12]}: {files}. Extraction ambiguity is a hard error, never a best-effort guess." and exits 71.
So a COMMITTED prototype under `specs/` reaches the same defect by the second path. If a scope notion is introduced, both sites should consume it rather than diverging; if only `--check` is fixed, the record must say why. The R2 site's "hard error, never a best-effort guess" stance is deliberate and must be preserved for genuine ambiguity.

=== MEASURED INCIDENT (carried from the originating repo's record; CARRIED-UNVERIFIED in this repository -- re-derive or re-cite at plan time) ===
Five of seven pinned names resolved to two declarations each: the landed declaration in `FormalSystem/Metalogic/Decidability/RaySummary/LadderChain.lean` and the research prototype `specs/849_.../prototype/helpers-compiled.lean`. The implementer checked drift independently (whitespace-normalized header diff of all seven against Challenge.lean: MATCH 7/7) and did NOT edit the prototype, correctly treating it as the research record. The verdict is advisory by the script's own header, so nothing was blocked. The loss is that a mechanical check was silently replaced by a manual one.

=== DESIGN QUESTION -- DELIBERATELY NOT PRE-DECIDED ===
Candidate mechanisms, each with a real cost to weigh:
  (a) Exclude `specs/` in the enumeration. Cheapest, but hard-codes a repository-layout assumption and would also hide a genuine duplicate that some task legitimately parks under `specs/`.
  (b) An explicit `--scope` / `--include` flag. Pushes the decision out to every call site, and the call sites include a hook.
  (c) Read the task's own `file_scope`. Couples the script to state.json's `file_scope`, whose lifecycle is owned elsewhere in this repo (see the file-scope-lifecycle topic).
Research picks one and says why the others lose.

=== INVARIANT TO PRESERVE ===
Two declarations of a pinned name in the LIBRARY is a real finding and must remain a hard failure. The deliverable narrows WHERE the script looks, never WHETHER genuine ambiguity fails.

=== EXIT-CODE CAUTION ===
Prefer not to overload 71 further. This script's exit-code vocabulary is already being revised by the zero-goal task named in dependencies, which observes that 71 is documented as "Config error" in the script's own header while carrying several distinct conditions. Adopt whatever that task settles rather than inventing a parallel code.

=== DEPENDENCIES AND WHY (serialization against shared file territory, NOT absorption) ===
Both descriptions were read in full at filing; neither covers `--check`'s identifier resolution or its tree-walk scope, so this is a sibling record, not a duplicate.
  - `lean4_plan_with_zero_lean_goals`: same two lean files. Owns the exit-71 vocabulary for the EXTRACT step and the zero-theorem plan shape. A new scope mechanism must not reintroduce a 71 collision that task is in the middle of untangling.
  - `snapshot_lean_challenge_at_plan_time`: same two lean files plus the test suite. Owns WHEN the snapshot is invoked (moving it to plan time). Changing where `--check` looks while the invocation point is moving would land two uncoordinated edits in one script.

=== ACCEPTANCE ===
(a) A `--check` run in a tree containing a `.lean` prototype under `specs/{NNN}_{slug}/` that declares a pinned name resolves to the library declaration and exits 0.
(b) Two declarations of a pinned name in library source still fails hard.
(c) Both enumeration sites either share the scope notion, or the record states why only one is in scope.
(d) The chosen mechanism documented in `challenge-snapshot.md` and in the script's own exit-code header.
(e) Test coverage in `scripts/tests/test-lean-challenge-snapshot.sh` for both (a) and (b).

=== NON-GOALS ===
Do not relitigate the advisory-vs-blocking status of the `--check` verdict. Do not change drift detection (the whitespace-normalized header comparison) itself. Do not touch a deployed `.claude/` tree.

---

### 457. Repo-specific content has leaked into the shared agent-system source store
- **Effort**: medium
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 446, Task 455
- **Research**: [457_repo_specific_content_in_shared_source_store/reports/01_repo-specific-content-triage.md]
- **Plan**: [457_repo_specific_content_in_shared_source_store/plans/01_repo-specific-content-resolution.md]
- **Summary**: [457_repo_specific_content_in_shared_source_store/summaries/01_repo-specific-content-resolution-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/{formal,lean}/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Resolve source_dir from <project-root>/.claude-extensions.json and edit at the path mirroring the deployed one. REDEPLOY AFTERWARDS via deploy-headless.sh to RESULT=landed_verify_clean. No task-number references in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md) and no record-versioning language (rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

GOAL. Repository-specific content from one consuming Lean project has leaked into the SHARED agent-system source store, so every other repository deploying the formal or lean extension receives context files asserting facts about a Lean tree it does not have. Resolve the four affected files, choosing PER FILE between relocation and de-specialization, and record the grounds that settled each choice.

THE ROUTE DECISION IS DELIBERATELY NOT PRE-MADE. See the PER-FILE ROUTE DECISION section below. A dispatch that quietly defaults to one route for all files has not done the work this record asks for.

STANDING INSTRUCTION: re-verify every path, line number and hit count below against the tree before citing it again. They were measured at filing and they drift.

=== WHAT WAS MEASURED (2026-11-02, at HEAD 86b8fc759) ===

Pattern `FormalSystem|BimodalLogic|BimodalTools|ProofChecker|PlusLanguage`, counted over TRACKED files in the source store (`git ls-files agent-system/`). Hit counts are matching LINES, not occurrences.

The four substantive files:

- agent-system/extensions/formal/context/project/logic/domain/frame-constraint-landscape.md -- 37 hits. Line 5 states the coupling outright, verbatim: "Every Lean name below is fully qualified and lives in the ProofChecker (BimodalLogic) tree."
- agent-system/extensions/formal/context/project/logic/domain/ztime-no-finite-carrier-fmp.md -- 26 hits. The same coupling is stated at line 16: "qualified and lives in the ProofChecker (BimodalLogic) tree or in the named probe file."
- agent-system/extensions/lean/context/project/lean4/domain/sentence-translation-contract.md -- 17 hits. Hardcodes FormalSystem/SourceLanguage/Sentence.lean, BimodalTools/SentenceExport.lean and Tests/BimodalTest/ paths.
- agent-system/extensions/lean/context/project/lean4/domain/ladder-counter-observables.md -- 1 hit, at line 10, naming FormalSystem/Metalogic/Decidability/RaySummary/LadderModel.lean. Likely a trivial de-specialization.

CONSEQUENCE: the formal and lean extensions ship these files to every consumer. A repository with no such Lean tree receives domain context whose named declarations and paths do not exist for it, and nothing currently detects this.

=== PER-FILE ROUTE DECISION -- NOT PRE-DECIDED, BY EXPLICIT RULING AT FILING ===

Two routes are on the table for each of the three substantive files. The implementer must choose PER FILE and record the grounds that settled it. The choice may legitimately differ per file.

ROUTE A -- RELOCATE. Move the file out of the shared store into the consuming repository's own per-repo context location, context/repo/, which is never overwritten by a deploy and is protected by that repository's .syncprotect (which already protects context/repo/project-overview.md). COST: whatever generic value the file carries for other Lean projects is lost to them.

ROUTE B -- DE-SPECIALIZE IN PLACE. Keep the file in the shared store, strip repository names and hardcoded paths, rewrite as generic guidance. COST: more work, and it risks discarding the concrete grounding that makes the file useful at all. A file whose every claim is a specific Lean declaration may not survive de-specialization as anything a reader can use.

Neither route is pre-selected and neither is the default. For frame-constraint-landscape.md and ztime-no-finite-carrier-fmp.md in particular, note that their own opening lines ANNOUNCE the coupling rather than hiding it -- weigh whether that is a file honestly declaring its scope (favouring Route A) or a fixable framing (favouring Route B).

=== TRIAGE INVENTORY -- THE FULL SWEEP, NOT JUST THE FOUR ===

The same sweep found 24 tracked files with at least one hit. The acceptance clause below is stated over the whole sweep, so the rest must be triaged, not ignored. Measured counts at filing:

EXPLICITLY LEGITIMATE, DO NOT TOUCH:
- agent-system/extensions/lean/scripts/tests/test-lean-src-roots.sh -- 11 hits. Lines 63-95 build a deliberate "BimodalLogic-shaped lakefile.toml" fixture (srcDir = "Tests" on one lib, several libs) and are correctly repo-named: the fixture's whole purpose is to exercise that shape.
- agent-system/extensions/core/context/reference/known-consumer-repos.json -- 2 hits, lines 18-19. A registry of consumer repositories; naming them is the file's function.

COSMETIC, DECIDE SEPARATELY WHETHER IT IS WORTH TOUCHING AT ALL:
- agent-system/extensions/core/scripts/plan-file-scope-harvest.sh -- 7 hits, including lines 85, 88, 309 and 325, which embed FormalSystem/, Tests/ and BimodalTools/ in explanatory comments only. No behavioral coupling: the script does not branch on these names.
- agent-system/extensions/core/scripts/tests/test-plan-file-scope-harvest.sh -- 36 hits, the single largest count in the sweep. This is the harvest script's test, so its fixtures mirror those same comments; it is listed here rather than above only because its disposition follows whatever is decided for the script, and a 36-hit file should not be discovered unmentioned.

PLAUSIBLY LEGITIMATE, CONFIRM RATHER THAN ASSUME (spot-checked at filing; each looked like illustrative-example or provenance-comment use, which is the "consciously retained" class the acceptance clause allows):
- agent-system/extensions/literature/context/guides/literature-organization.md -- 8 hits, example filenames (Brastmckie_2024_BimodalLogic.pdf/.md) in a directory-layout illustration.
- agent-system/extensions/core/scripts/validate-state.sh -- 4 hits, lines 167, 1015, 1025 and 1032: measurement provenance in comments (where a historical count or a one-off repair was observed).
- agent-system/extensions/core/context/contracts/territory.md -- 2 hits, lines 66 and 70, an illustrative file_scope example.
- agent-system/extensions/typst/context/project/typst/standards/notation-conventions.md -- 1 hit, line 92, an illustrative repo-root-relative path.
- The remainder, each 1-4 hits: agent-system/extensions/literature/agents/literature-agent.md (4); agent-system/extensions/literature/context/project/literature/patterns/literature-rebuild-mode.md (3); agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh (3); agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh (2); agent-system/extensions/core/context/patterns/mcp-server-ownership.md (2); agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md (2); agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh (1); agent-system/extensions/core/scripts/check-extension-docs.sh (1); agent-system/extensions/core/scripts/backfill-file-scope.sh (1); agent-system/extensions/core/context/guides/hard-mode-routing.md (1); agent-system/extensions/core/context/contracts/anti-analysis.md (1); agent-system/extensions/literature/scripts/literature-audit.sh (1).

=== NOT A BOUNDARY-VIOLATION RECORD -- VERIFIED CLEAN IN THE OTHER DIRECTION ===

This is pollution of the shared store by repo-specific CONTENT. It is NOT an instance of hand-authoring under a deploy tree. Verified at filing: diff -rq found byte-exact matches between the BimodalLogic deploy tree and the source store for .claude/context/project/lean4/, .claude/context/project/logic/, and all six deployed skill-lean-*/skill-lake-repair skills. There is no hand-authored local content under that repository's .claude/**. Do not re-frame this record as a source-store/deploy boundary violation.

=== DETECTION GAP -- RECORDED HERE, OWNED ELSEWHERE ===

Nothing currently catches repo-specific content entering the shared store. A second task for a detection gate was explicitly DECLINED at filing, so this record does not own one and must not grow one.

The adjacent open record is cross_repo_source_store_gate_blindness (numbered 401 in this task space at filing; re-resolve it by description rather than trusting the number). That record covers the cross-repo overlap/dependency gate being blind when two repositories file work against ONE shared store -- which is DUPLICATE-WORK detection, a different problem from content pollution. Any gate proposal belongs there, after that record's own owner-adjudication escalation is answered, and not as a third overlapping record.

=== DO NOT DUPLICATE -- EACH CHECKED AT FILING ===

- cross_repo_source_store_gate_blindness (401) -- cross-repo duplicate-work detection, as above.
- migrate_mis_sited_agent_system_tasks (390) -- owns moving mis-sited RECORDS into this task space. A data migration of task records, not of content.
- agent_system_task_siting_and_target_root (391) -- owns record siting and target-root resolution.

None of the three addresses repo-coupled CONTENT inside a shared store. NO DEPENDENCY EDGES were added to any of them, deliberately: they are adjacent, not blocking, and none of them has to land before this one can.

=== NOTE AT FILING -- DIRTY WORKING TREE ===

The source store's working tree was dirty at filing, including agent-system/extensions/lean/context/project/lean4/domain/ladder-counter-observables.md -- one of the four files above -- as well as agent-system/extensions/lean/manifest.json, agent-system/extensions/lean/index-entries.json, agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh and two of its tests, plus agent-system/extensions/core/scripts/lake-build-guard.sh and its test. Re-check that file's state before editing it; the 1-hit measurement above was taken against the working tree, not against HEAD.

=== ACCEPTANCE ===

1. Each of the three substantive files (frame-constraint-landscape.md, ztime-no-finite-carrier-fmp.md, sentence-translation-contract.md) has a RECORDED route decision with the grounds that settled it, and has been relocated or de-specialized accordingly.
2. The 1-hit file (ladder-counter-observables.md) is resolved.
3. A grep for the five repo identifiers over tracked shared-store content returns only the self-labelled fixture, the consumer registry, and whatever comments were consciously retained -- each retention being a decision someone made, not a file that was never looked at.
4. The store is redeployed to a clean verify.

=== PROVENANCE ===

specs/reviews/review-2026-11-02.md in ~/Projects/BimodalLogic, High Priority Issues section. That review separately confirmed that BimodalLogic's own agent-system defects are already tracked by its frozen-record tracker, which is why this record belongs in the source store's task space and not in that repository's.

---

### 456. Exempt private npm/Cargo manifests from /tag's version gate
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Research**: [456_tag_version_gate_unpassable_for_private_manifest/reports/01_version_gate_private_manifest.md]
- **Plan**: [456_tag_version_gate_unpassable_for_private_manifest/plans/01_version_gate_private_manifest.md]

**Description**: /tag's version-consistency gate is unpassable when a manifest version intentionally does not track release tags

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never .claude/**, a disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). REDEPLOY AFTERWARDS via deploy-headless.sh.

ORIGIN: hit live on 2026-10-19 while tagging v0.4.32 in the PersonalWebsite repo. Duplicate check performed at creation time: a TODO.md + state.json scan for /tag and version-consistency returned only false positives (the substring "tag" inside "stage"). No existing task covers this.

== PROBLEM (reproducible on EVERY /tag invocation in PersonalWebsite) ==

skill-tag Step 3.5 "Validate Version Consistency" (SKILL.md line ~184) discovers any
pyproject.toml / setup.cfg / setup.py / package.json / Cargo.toml within maxdepth 3 of the repo
root, extracts its declared `version`, and HARD-FAILS when any one of them differs from the
computed tag. The gate has NO notion of a manifest whose version field is not the release version.

In PersonalWebsite, package.json is
  {"name":"benbrastmckie-website","version":"0.1.0","private":true}
-- an unpublished Astro site deployed to Cloudflare Pages. Under npm's own semantics a
`private: true` package is never published, so its `version` is inert: no consumer reads it.
Meanwhile that repo's vX.Y.Z tags are DEPLOYMENT markers (v0.4.32 reached today, 32 patch
deploys).

Evidence the two axes were never coupled (measured, re-verify before planning): iterating
`git show $c:package.json | jq -r .version` over every commit returned by
`git log --format=%h -- package.json` yields 0.1.0 for EVERY such commit. The declared version has
never once equaled a tag.

Consequence: the gate can never pass there, and BOTH resolutions it prints are wrong.
  - "Update the mismatched manifest(s) to 0.4.32, commit, then re-run /tag" invents a
    version-tracking convention for a field no consumer reads, and demands a dummy commit before
    every single deploy.
  - "--skip-version-check" must then be passed on every tag forever. A gate that permanently
    requires its own override carries zero signal and trains the user to pass the override
    reflexively -- which also disarms it in the repos where it WOULD be a real catch (a genuinely
    published package whose manifest drifted).

== ROOT FIXES TO EVALUATE -- research/plan must RULE on these, not assume ==

1. PREFERRED: treat `"private": true` in package.json as "this manifest declares no release
   version" and exclude it from the gate. Principled (it is npm's own semantics), needs zero
   configuration, and fixes the whole class of private-site repos at once. Handle the analogous
   idiom in the same pass: Cargo.toml `publish = false`.
   DO NOT "FIX" THESE -- already correct: pyproject.toml `dynamic = ["version"]` and Cargo
   `version.workspace = true` ALREADY yield empty from the existing extractors and are therefore
   already handled; SKILL.md's own inline comments say so explicitly.

2. GENERAL ESCAPE HATCH, complementary to 1 (NOT a substitute): an explicit per-repo opt-out for a
   manifest that intentionally diverges, since a NON-private manifest can still legitimately not
   track tags. Follow the existing `.syncprotect` precedent documented in CLAUDE.md (project root,
   one relative path per line, `#` comments, blank lines ignored) rather than inventing a new
   config shape.

3. WEAKER -- record as considered-and-rejected unless 1 and 2 both prove insufficient: infer intent
   from history, i.e. if the declared version has never equaled any existing tag, downgrade the
   gate from fatal to a warning. Rejected by default because it is implicit and silently weakens a
   real gate.

HARD CONSTRAINT on any chosen design: a genuinely published (non-private) manifest whose version
really HAS drifted from the computed tag MUST still hard-fail. Do not soften the gate into a
universal warning.

== SECONDARY DEFECT (same file, folded into this task deliberately -- shares one plan) ==

Step 3.6's changelog extraction (SKILL.md line ~344) is
  changelog_section=$(awk -v ver="$new_version_bare" '$0 ~ "^## \\[" ver "\\]" {found=1; next} ...')
The on-disk source store is CORRECT (verified: it reads `$0 ~ ...`). But when the skill body is
loaded WITH invocation arguments, the bare `$0` token is interpolated with those args -- the copy
actually executed on 2026-10-19 literally read
  --patch ~ "^## \\[" ver "\\]"
a corrupt awk program. `$*` and `$1` elsewhere in the same file survived intact, so the hazard is
specific to bare `$0`.

Any agent executing that snippet verbatim in a repo that DOES have a CHANGELOG.md would
mis-extract the section or error outright. PersonalWebsite only dodged it because it has no
CHANGELOG.md, so that branch never ran.

Fix direction: rewrite so no bare `$0` appears in skill-embedded bash. Note `index($0,...)` and
`match($0,...)` are equally exposed -- prefer a grep+sed formulation, or `{line=$0}` ONLY if that
form is itself verified safe under argument interpolation. Then audit the rest of the core
extension's skill-embedded bash for the same `$0` interpolation hazard.

Why this is one task, not two: both defects live in the same file (skill-tag/SKILL.md), both are in
the same /tag invocation path, both were found in one diagnosis, and both require the same
redeploy + the same single /tag verification run. Splitting them would mean two plans touching the
same file -- a serialized pair with no parallelism gained.

== EDIT TARGETS (source-store-deploy-boundary rule applies) ==

  agent-system/extensions/core/skills/skill-tag/SKILL.md
      Step 3.5 (line ~184), Step 3.6 (line ~344), and the Error Handling examples that mirror
      their output verbatim
  agent-system/extensions/core/commands/tag.md
      flag table + Requirements section, kept in sync with the skill

Confirmed at creation time: `grep -rln "skip-version-check"` over the source store matches exactly
these two files. The gate is inline bash in SKILL.md, not a separate script, so there is NO
scripts/ file to change.

== ACCEPTANCE CRITERIA ==

- `/tag --patch` in PersonalWebsite passes the version-consistency gate with NO override flag and
  NO package.json edit.
- A mismatch in a genuinely published (non-private) manifest still fails fatally.
- The gate's informational "no declared version found" path and both `--skip-*` disclosure paths
  keep working, including under `--dry-run` (all three sit before the dry-run exit).
- commands/tag.md documents whatever new opt-out mechanism lands.
- No bare `$0` remains in skill-embedded bash in skill-tag/SKILL.md; the rest of the core
  extension's skills are audited for the same hazard and findings recorded.

Severity: blocking-in-practice for /tag in any private-manifest repo (the gate cannot pass without
a permanent override), plus a latent correctness bug in Step 3.6 for any repo with a CHANGELOG.md.

---

### 454. State the result-needed-this-turn criterion for choosing the foreground form, and name the arrived-but-unconsumed notification as its own wait failure shape
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 328, Task 435, Task 439, Task 515, Task 561

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: Conclusion stage (channel b, agent-system changes) of an /orchestrate invocation over BimodalLogic:#761 (ladder realization theorem), user-approved at the lead level and dispatched to the meta builder for task creation only. FILED HERE, NOT IN BIMODALLOGIC: an agent-system change belongs in the repository that owns the source store, per the mis-siting correction recorded under this repo's #390 and the authoring hole recorded under #391. All issue-log citations below are entry_ids in the ORIGINATING repository's log, BimodalLogic:specs/761_ladder_realization_theorem/issues.jsonl -- the identifier #761 is a BimodalLogic number and does NOT resolve in this repository's state.json. Cross-repo overlap has no mechanical representation today (#401); where it matters below it is stated in prose.

CITATION: BimodalLogic:#761:iss_1791769683332_IvywxW -- class process, severity minor, phase implement, dispatch_seq 3, 2026-10-12.

PROVENANCE OF THE FIGURES BELOW: every file, line number, and quoted string in the ROOT CAUSE sections was re-derived by direct read of the source store at creation time (2026-10-18), not copied from the originating report. Line numbers move -- re-derive before editing. The incident narratives and measured costs are CARRIED-UNVERIFIED from the cited issues.jsonl entries; they are not re-measurable from this repository, since the incidents happened in BimodalLogic.

LIVE SYMPTOM -- a detached evidence-gate run COMPLETED SUCCESSFULLY (exit 0, 31 PASS) and its completion notification was not acted on before the turn ended. The team lead flagged a stall and the gate was re-run in the foreground, producing the identical result (exit 0, 31 PASS) at a MEASURED cost of about 5 minutes plus the stall triage. The implementer recorded the lesson in the entry itself: for a gate whose result is needed in the same turn, run it in the foreground within the tool timeout.

FIRST OBLIGATION OF THIS RECORD: DETERMINE WHETHER IT IS ALREADY FIXED, AND CLOSE AS NO-CHANGE IF SO. The incident is dated 2026-10-12. This repository's #376 -- "Lean implementation agents mandate the detach-then-await-notification path core forbids, stranding dispatches mid-phase" -- is COMPLETED, with a last_updated of 2026-10-17, and its file_scope includes context/patterns/bounded-build-waiter.md and all four lean agent definitions. So the cited incident PREDATES that fix by five days, and the agent that hit it was running the pre-fix lean contract. Research MUST first establish whether the landed wording already governs this case. If it does, close this record as no-change with the finding recorded -- that is a successful outcome here, not a failure.

WHAT IS NEVERTHELESS NOT COVERED, AS FAR AS A SOURCE-STORE READ AT CREATION TIME CAN TELL (re-derive; line numbers move):
- The existing foreground-preference rule is keyed on DURATION, not on when the result is needed. context/patterns/bounded-build-waiter.md's `## The Canonical Idiom` (around line 99) says "Prefer the simpler foreground form, `timeout 3000 cmd`, whenever the command fits within the" per-call ceiling, and goes on (around lines 103-106) to warn that preferring the foreground form for anything longer than two minutes REQUIRES raising that timeout, since otherwise it reproduces the very failure the file's idiom exists to avoid. That is a cost-and-fit test. The cited lesson is a DIFFERENT test -- do I need this answer before this turn ends -- and it can select the foreground form even for a command whose duration would otherwise argue for detaching.
- The forbidden path is stated as ending a turn on an UNRESOLVED wait. The canonical agent-contract bullet (around lines 201-207) forbids using run_in_background or a Monitor to watch a local gate from within a dispatched subagent, and forbids ever ending "the turn on an unresolved local background wait", on the ground that the harness's asynchronous detach-then-await-notification path hands the dispatch back unfinished. In the cited incident the wait RESOLVED and the notification ARRIVED -- the failure was that it was not CONSUMED before the turn ended. A strict reading of 'unresolved' does not cover that.
- bounded-build-waiter.md carries a `## Shape Taxonomy: Three Ways a Wait Goes Wrong, Distinguished by Trigger` section (around line 440) enumerating three shapes, the third being harness-initiated backgrounding of an ordinary foreground call. An arrived-but-unconsumed completion notification is a candidate FOURTH shape, distinguished by its own trigger, and the taxonomy is the natural home for it.
- context/patterns/external-process-wait.md's six Required Rules and its `## Local vs. Remote Waits` section (around line 162) govern long remote waits (its rule 3 already forbids run_in_background and Monitor for CI waits inside a subagent). A grep of that file for 'same turn' / 'this turn' returns nothing.

SCOPE -- deliberately small, and prose-only:
(1) State the result-needed-this-turn criterion where the foreground/detach choice is actually made, as an ADDITIONAL and independent reason to take the foreground form, alongside the existing fits-the-ceiling reason. Make clear it can override the duration-based preference, and say what to do when the command genuinely cannot fit the ceiling AND the result is needed this turn (the honest answer is probably: raise the timeout per the existing guidance, or restructure so the result is not needed this turn -- never detach and hope).
(2) Add the arrived-but-unconsumed notification to the Shape Taxonomy as a fourth shape with its own trigger, so the diagnosis is nameable. One sentence of remedy, pointing at (1).
(3) Cross-reference from external-process-wait.md's `## Local vs. Remote Waits` so a reader who arrives at the remote-wait file first is not told a local same-turn gate may be detached.
NOTHING IS BROKEN IN ANY SCRIPT and this is not a data-repair record. The deliverable is guidance prose in the core source store plus any index wiring it needs.

HARD CONSTRAINTS:
- Do NOT weaken the livelock protection that detachment exists to provide. #376's own record is explicit that lean's underlying concern -- a killed build caches no artifact, so retries restart at the same module and livelock -- may well be sound, and that the correct shape keeps detachment while fixing the WAIT step. Adding a same-turn criterion must not become a blanket 'always foreground'.
- Preserve the canonical idiom verbatim: captured `pid=$!`, a `kill -0 "$pid"` liveness loop, an outer `timeout N`, all inside ONE Bash call that does not return control until the wait resolves, never `ps | grep` or `pgrep -f`, one waiter per log.
- bounded-build-waiter.md is a GENERATED-COPY SOURCE, not an @-import: it carries a `### Canonical Agent-Contract Bullet (Generated-Copy Source)` section with a `### Copy this exact text` block and a `### Forbidden-Shape Lint Anchor` with a NOTIFICATION_PHRASE and a Check K predicate in scripts/lint/lint-agent-contracts.sh. IF the copied bullet text changes, every consuming agent file must be updated in the same change and the lint must still pass -- and note the file documents a deliberate self-trip exemption for the bullet pair's authoritative home. If the change can be made WITHOUT touching the copied bullet, prefer that and say so; it keeps this record to two files.
- Respect the file's own scoping rulings rather than silently widening them: hard variants do not inherit, research agents are out of scope there, and rule 5 does not propagate. Each has a recorded ruling section; do not re-litigate them in passing.

VERIFY:
- scripts/lint/lint-agent-contracts.sh must still pass, including Check K and its self-trip exemption. If the copied bullet text is unchanged, pin that it is byte-identical.
- If a validator exists for this corpus (scripts/tests/test-validate-bounded-waiter.sh was observed in another record's scope), run it and keep it green.
- Record the #376 determination explicitly in the research report: covered, or not covered, with the quoted landed wording either way. That finding is the primary deliverable even if the answer is 'no change needed'.
- Use the scoped narrowing, not the full aggregator, while other sessions are active.

TERRITORY EDGES:
- 328 (SERIALIZATION only, OPERATOR-LIFTABLE): covers core/context/ at DIRECTORY level as part of a net-deletion corpus consolidation that would churn these files. Liftable with update-task-status.sh --depends-on-remove.
- CROSS-REPOSITORY OVERLAP, NOT MECHANICALLY EXPRESSIBLE: the BimodalLogic repository carries a record of its own (BimodalLogic:#822, "Record the launch-side PID-fidelity condition on the bounded-waiter detach form", topic agent-system) whose deliverable is also guidance prose in THIS core extension's bounded-build-waiter.md -- specifically the launch-side condition that Rule 2 assumes but never states, that the detach form's `$!` must be the writer process itself. Same file, disjoint section, and it too declares nothing is broken in any script. Dependency numbers are repo-local so this cannot be an edge; #401 is the open record for that visibility gap, and #390 covers migrating mis-sited agent-system records out of BimodalLogic. RECONCILE BY HAND before editing: if both are open, land them as one change or sequence them deliberately.
- 376 (completed, NO EDGE): same file, and the determination above is a research obligation rather than a dependency. 359 and 405 (both completed) also touched this file.

DUPLICATE CHECK PERFORMED. 376 (completed) is the nearest neighbour and is handled as a first-order research obligation above rather than assumed disjoint -- this record may well close as no-change against it. 415 (not_started, exact-pid process checking as a parallelism-safety suite-authoring standard) is adjacent in subject but governs how a TEST SUITE checks a process, not how an agent chooses a wait form. BimodalLogic:#822 is the closest live overlap and is flagged above for manual reconciliation. No absorption candidate found in this repository.

ADDITIONAL TERRITORY EDGES, SURFACED MECHANICALLY BY validate-state.sh AFTER THIS RECORD WAS WRITTEN (declared with labelled rationale rather than as bare numbers, per the open concern that dependency edges conflate semantic and serialization rationale -- see #438):
- 435 (SERIALIZATION only, OPERATOR-LIFTABLE): declares agent-system/extensions/core/context/ coarsely, covering both pattern files this record edits.
ALL EDGES IN THIS PARAGRAPH ARE SERIALIZATION-ONLY AND OPERATOR-LIFTABLE. They exist because the OTHER record declares a coarse directory rather than because this record's targets are contested; validate-state.sh flags each as a "Coarse file_scope declaration" warning against that other record. An operator who confirms the predecessor does not touch this record's named files may lift any of them with update-task-status.sh --depends-on-remove.

---

### 453. Carry the degraded-retrieval signal into the zero-result case, where the briefing drops it and the agent is left to invent a fallback
- **Status**: [ABANDONED]
- **Task Type**: meta
- **Topic**: literature
- **Dependencies**: Task 328

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/literature/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: Conclusion stage (channel b, agent-system changes) of an /orchestrate invocation over BimodalLogic:#761 (ladder realization theorem), user-approved at the lead level and dispatched to the meta builder for task creation only. FILED HERE, NOT IN BIMODALLOGIC: an agent-system change belongs in the repository that owns the source store, per the mis-siting correction recorded under this repo's #390 and the authoring hole recorded under #391. All issue-log citations below are entry_ids in the ORIGINATING repository's log, BimodalLogic:specs/761_ladder_realization_theorem/issues.jsonl -- the identifier #761 is a BimodalLogic number and does NOT resolve in this repository's state.json. Cross-repo overlap has no mechanical representation today (#401); where it matters below it is stated in prose.

CITATION: BimodalLogic:#761:iss_1791766528048_mRmvAU -- class 'tooling bug or gap', severity minor, phase research, dispatch_seq 1, resolution 'worked_around'.

PROVENANCE OF THE FIGURES BELOW: every file, line number, and quoted string in the ROOT CAUSE sections was re-derived by direct read of the source store at creation time (2026-10-18), not copied from the originating report. Line numbers move -- re-derive before editing. The incident narratives and measured costs are CARRIED-UNVERIFIED from the cited issues.jsonl entries; they are not re-measurable from this repository, since the incidents happened in BimodalLogic.

LIVE SYMPTOM -- `literature-search.sh` returned degraded=true with NO results for a quasimodel query, and the research agent fell back to grepping the corpus source directory directly for the specific theorem and definition numbers it needed. The workaround succeeded, so nothing was lost on this run; what the entry records is that the agent had to invent the fallback, because the tool told it retrieval had degraded and then told it nothing about what to do next.

ROOT CAUSE -- the degraded signal is produced honestly and then dropped in exactly the case where it is most actionable. Verified in the source store at creation time:
- scripts/literature-search.sh computes `degraded = fallback_tier != 'bm25'` and emits it in the result envelope alongside fallback_tier and query_error. Its own comment states the intent precisely: degraded is "the honest, never-silent signal that distinguishes 'retrieval degraded' from 'genuine zero-result', which literature-briefing.sh consumes downstream". The producer is correct and this record does not fault it.
- When the merged result set is EMPTY, that same code sets `fallback_tier = 'none'`, which makes `degraded` TRUE. So the zero-result case is reported as degraded by construction -- which is the honest reading (no tier answered), but it also means degraded=true with zero results is the single most common degraded shape, not an edge case.
- scripts/literature-briefing.sh is the consumer, and its degraded banner is emitted under the guard `if [ "$degraded" = "true" ] && [ "${#briefing_lines[@]}" -gt 0 ]`. The second conjunct is the defect: the banner requires that there BE results. It carries three well-written variants -- a trigram-fallback warning, a phrase-retry warning after an FTS5 syntax error, and a generic fallback_tier warning -- and each ends by telling the agent to verify relevance itself, which is advice that only makes sense when rows exist.
- Net: in the cited case (degraded=true, fallback_tier='none', zero rows) the briefing emits NO banner and NO directive at all. The signal the producer went to trouble to make never-silent is silent precisely when the agent has nothing else to go on.

SCOPE -- give the zero-result degraded case its own banner and a usable directive, in literature-briefing.sh. The directive should say what the agent in the cited incident worked out by itself, so the next agent does not have to:
- distinguish 'the corpus has nothing on this' from 'the index did not answer this query', and say which one the tool can and cannot tell apart;
- name the sanctioned next steps rather than leaving them to invention -- at minimum re-querying with narrower or alternative terms (the --multi mode exists for per-term recall in one process), consulting --toc / --doc to navigate by document structure instead of ranking, and, as the explicit last resort, reading the corpus source directly;
- state whether an index-health problem is indicated and where that is checked (`/literature --validate`, and the index-health mode of `/literature`).
Also rule on whether `fallback_tier = 'none'` on an empty result set should remain folded into `degraded`, or be reported as its own distinguishable state. Do not change the producer's semantics without recording the reasoning: downstream consumers read the field, and the current definition is deliberate.

HARD CONSTRAINTS:
- Preserve the three existing banner variants verbatim in their current cases (trigram_fallback, phrase_retry, generic). This record ADDS a fourth case; it does not rewrite the working ones.
- Preserve backward compatibility of the envelope reader. literature-briefing.sh already accepts a legacy bare-array shape and two envelope shapes; whatever lands must keep all three readable and must not fail when degraded/fallback_tier/query_error are absent.
- `query_error` is a DIFFERENT condition from `degraded` -- the producer documents it as non-null only when every sub-query failed against every database that exists. A genuine query error must not be collapsed into the new zero-result banner; if anything it deserves a louder one.
- The banner is guidance, not a gate. Nothing here may make a research dispatch fail or block on degraded retrieval.
- No task-number references in the banner text or the context file -- it lands under agent-system/**.

VERIFY:
- Add a literature/scripts/tests/ case covering the cited shape: degraded=true, fallback_tier='none', zero rows -> a banner and a directive ARE emitted. Pin the negative too: a healthy bm25 answer with rows emits NO banner.
- Pin that each of the three existing variants still fires in its own case with its existing wording.
- Pin that all three accepted envelope shapes still parse, including the legacy bare array with no degraded field.
- Reproduce the cited case end-to-end if the corpus allows: a query that no tier answers should now produce actionable text rather than silence.

TERRITORY EDGES:
- 328 (SERIALIZATION, NOT liftable without a read): its file_scope names literature/scripts/literature-search.sh EXPLICITLY (not merely by directory) and also covers literature/scripts/tests/ at directory level, as part of a net-deletion corpus consolidation. This is a direct, named collision on one of this record's own files, so the edge stands until an operator reads 328's plan and confirms otherwise.
- 437 (NO EDGE, checked explicitly): also a literature-extension record, but its file_scope is the Zotero export/search path (zotero-generate-export.sh, zotero-search.sh, zotero-export-status.sh, zotero-export-freshness.sh, tools/zotero-scripts.md). Disjoint files and a disjoint mechanism -- a false-negative acquisition answer from a lossy sqlite reconstruction, not a dropped retrieval-health banner. Both concern honest reporting of a degraded literature answer, so keep the wording consistent, but neither blocks the other.

DUPLICATE CHECK PERFORMED. No open task names literature-briefing.sh. 404 (completed, literature) was checked. 437 is the only adjacent open literature record and is explicitly ruled disjoint above. No absorption candidate found.

=== ABANDONED 2026-12-01 -- FOLDED INTO #546 literature_search_zero_result_degraded_contract ===

Durable pointer: #546 literature_search_zero_result_degraded_contract, shared originating entry_id
iss_1791766528048_mRmvAU. This record's unique content -- the three named banner variants, the
candidate zero-result-banner directive, and the #328/#437 territory-edge findings -- was
transplanted into that record's "FOLDED IN 2026-12-01" heading before this record was retired.

This record's own proposed fix (add a fourth banner variant keyed directly on the current
`degraded` flag) was NOT adopted as written: #546's three-site measurement of
fallback_tier/degraded shows that flag is unconditionally true on every empty result set
regardless of true degradation, so keying a banner on it directly -- as this record proposed --
would fire on every ordinary zero-result query. The proposal is preserved in the surviving record
as a live disagreement, correctly sequenced to apply once `degraded`'s own contract is settled
there (#546's item 2).

Dependency `[328]` was already satisfied (#328 completed) at the time of this abandonment and does
not carry forward.

---

### 439. Rule on the propagation model for the bounded-wait agent contract
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 431, Task 515

**Description**: # Proposed task: audit cross-extension duplication of the bounded-wait agent contract

## GOAL

Rule on whether the bounded-wait MUST/MUST NOT bullet pair (the agent-contract prohibition
against ending a turn to await a harness completion notification for a backgrounded local
verification/gate/build/test process) should be inherited from one canonical place instead of
restated as a literal copy in every carrying implementation agent file, and -- separately --
confirm whether any carrying agent's own surrounding prose contradicts the bullet pair the way
the lean extension's two implementation agents previously did.

## CORRECTED FRAMING (settled by a prior task; do not re-litigate the premise)

A prior task fixed the lean extension's two implementation agents
(lean-implementation-agent.md, lean-implementation-hard-agent.md), which had instructed the
forbidden detach-then-await-a-notification shape in direct contradiction to
core/agents/general-implementation-agent.md's Local Long-Running Command Discipline. That task's
own research found the OTHER ~14 implementation agents already carry the canonical bounded-wait
bullet pair correctly and already PASS both of lint-agent-contracts.sh's relevant checks (Check H
for bullet-pair presence, Check K for absence of the forbidden shape in surrounding prose). So
the open question for THIS task is **propagation architecture** -- one canonical source kept in
sync by a lint versus 14+ independently-maintained literal copies -- not an unfixed defect
requiring per-file repair. Do not frame this task's starting point as "~18 files may each carry a
divergent copy of the wait rule"; that framing was the prior task's own starting assumption and
was falsified by its research.

## STANDING CONSTRAINT (why literal copies exist at all)

An `@`-reference inside an agent body does NOT auto-resolve when Claude Code spawns a subagent.
This is why `agent-system/extensions/core/context/patterns/bounded-build-waiter.md`'s own
"Canonical Agent-Contract Bullet (Generated-Copy Source)" section is a generated-copy source
read by a human or a lint script, not an `@`-import: each in-scope agent body must carry a
literal copy of the bullet text, and `lint-agent-contracts.sh` Check H keeps every copy in sync
by comparing it against that source file. Any inheritance design this task proposes must either
work within this constraint (e.g. a build/deploy-time text-injection step that still leaves a
literal copy in the file the subagent actually reads) or justify overriding it with evidence that
subagent spawning now resolves `@`-references (it does not, as of this writing).

## TWO DECISIONS THE PRIOR TASK ALREADY MADE (binding on this task)

- The two lean implementation agents now carry the canonical bullet pair verbatim and are listed
  in lint-agent-contracts.sh's `BOUNDED_WAIT_IN_SCOPE_RELATIVE_PATHS` (Check H) like every other
  in-scope agent. Do not propose removing them from that array.
- `lint-agent-contracts.sh`'s `CHECK_K_EXCLUDED_RELATIVE_PATHS` array is now EMPTY (previously
  held the two lean paths as a time-boxed, now-discharged exclusion). The
  `is_excluded_from_await_notification` helper and the empty array remain in place so a future,
  differently-reasoned exclusion has a home -- this task may add a new exclusion to it if it
  finds a genuine case, but must not treat the empty array itself as unfinished work.

## REPRODUCE COMMANDS (carried forward so this task never re-derives them)

Check H's own re-audit command (from its comment block (c) in lint-agent-contracts.sh):
```
cd agent-system/extensions && for f in $(find . -name '*implementation*agent.md' | sort); do
  echo "$(grep -c run_in_background "$f") $(grep -c bounded-build-waiter "$f") $f"; done
```

Check K's own occurrence-set command (from its comment block in lint-agent-contracts.sh):
```
grep -rc 'completion notification' agent-system/extensions/*/agents/*.md
```

## WHAT THIS TASK SHOULD PRODUCE

- A ruling, recorded as a decision with rationale, on whether to keep the literal-copy-plus-lint
  model as-is, add a build/deploy-time generation step that still lands a literal copy, or some
  other mechanism -- not a vague "investigate" outcome.
- If the ruling changes the propagation mechanism: an implementation plan is a separate,
  subsequent step; this task's own scope is the ruling plus whatever minimal demonstration proves
  the chosen mechanism works for at least one agent file, not a full ~14-file migration in one
  pass.
- Confirmation (via the reproduce commands above, re-run fresh rather than trusted from this
  description) of which agents currently carry the bullet pair and which do not, since the set
  may have drifted since this description was written.

## NON-GOALS

- Re-litigating the lean extension's own fix (already completed, already verified green via
  lint-agent-contracts.sh and the regression suite `test-lint-agent-contracts-await-notification.sh`).
- Extending this contract to research agents -- `bounded-build-waiter.md`'s own "Item 4 Ruling:
  Research Agents Are Out of Scope Here, Not Dismissed" already rules that out of THIS
  mechanism's scope as a separate, explicitly deferred follow-up; this task may note it but
  should not fold it in.

## FILE SCOPE (expected; confirm and set precisely at plan time)

- agent-system/extensions/core/context/patterns/bounded-build-waiter.md
- agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh
- Whichever agent file(s) are chosen for the minimal demonstration, if the ruling changes the
  propagation mechanism.

---

### 437. Repair the Zotero sqlite-reconstruction export path: lost CSL fields and a shrink guard calibrated against a corrupt baseline
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: literature
- **Dependencies**: None

**Description**: CONTEXT. Three defects in the Zotero export/search path were found and partially worked around by hand. The immediate breakage is already repaired (a correct 1556-entry export is installed and `zotero-export-status.sh` reports it fresh); what remains is the underlying tooling, which will reproduce all three on the next regeneration. Every figure below was MEASURED, not inferred.

DEFECT 1 -- Path 3 (direct sqlite reconstruction) SILENTLY DROPS the CSL fields that container-level search depends on. Measured: an entry emitted by this path carries only `citation-key`, `title`, `author`, `issued`, `keyword`, `abstract`, `attachments`. It carries NO `type`, NO `container-title`, and NO `page`. Consequence, observed directly: a search of the export for "Handbook of Modal Logic" returns zero results, while the SAME query against the live sqlite finds two chapters of that book -- `Higher Order Modal Logic` (Muskens, pp. 621-653, `publicationTitle` = "Handbook of Modal Logic") and `6 Algebras and coalgebras` (pp. 331-426, `publicationTitle` = "Studies in Logic and Practical Reasoning", DOI 10.1016/s1570-2464(07)80009-7). So a chapter-level item is UNFINDABLE by its book or series title through the export, and a user can be told a work is absent from their library when it is present. That is the load-bearing failure: a false negative on an acquisition question. Fix by carrying `type` (from `itemTypes.typeName`), `container-title` (from the `publicationTitle`/`bookTitle` fields), `page`, and `DOI` through the reconstruction into the emitted entries.

DEFECT 2 -- the shrink guard is calibrated against a baseline that may itself be corrupt, and fires as a FALSE POSITIVE when a correct export replaces a bad one. Measured: the previous export held 4042 entries, which is EXACTLY the row count of the sqlite `items` table. It had enumerated every row -- including 1770 attachments, 670 annotations and 62 notes -- as top-level pseudo-entries; 716 of its entries had NO `title` at all. The true bibliographic count is 1556 (`items` minus attachment/annotation/note types, minus `deletedItems`), which is precisely what the reconstruction produced. The guard therefore blocked a CORRECTION as though it were data loss, and `--allow-shrink` -- whose own log line reads "shrink guard bypassed without evaluation" -- was the only way through, which discards the check entirely rather than evaluating it. Make the guard compare like with like: validate baseline quality (e.g. the fraction of entries lacking a title, or an entry count suspiciously equal to the raw `items` row count) before treating it as authoritative, and/or report WHICH items disappeared rather than only a count delta. A count-only comparison between a correct export and a corrupt one carries no information.

DEFECT 3 -- the fallback is reached silently and its degraded shape is not surfaced. The Zotero 7 local API probe returned HTTP 000 (no Zotero process running), so Path 3 was selected automatically. That is correct behaviour, but nothing downstream records that the resulting export is field-poor: `zotero-export-status.sh` reports it simply "fresh", and `zotero-search.sh` returns its zero-results with no indication that container-level fields were never present to match against. A freshness stamp that cannot distinguish "complete" from "reconstructed and field-poor" will keep producing confident false negatives. Record the generating path in `.zotero-library.meta.json` and have the search and status surfaces say so when the export came from reconstruction.

ACCEPTANCE: a reconstruction-path export carries `type`, `container-title`, `page` and `DOI`; searching that export for "Handbook of Modal Logic" finds both chapters named above; the shrink guard distinguishes a correction from a regression and does not require `--allow-shrink` to replace a baseline it can itself detect as corrupt; and the meta stamp plus the search/status surfaces name the generating path when it was reconstruction. Re-verify every measured figure above against the tree as it then stands rather than trusting this description.

NOTE for whoever picks this up: `/home/benjamin/Projects/Literature/zotero-library.json` currently holds the corrected 1556-entry export. A pre-repair copy of the corrupt 4042-entry file was kept only in a session scratchpad and should be assumed gone; the corruption is reproducible by running the generator before this fix lands.

EDIT TARGET. Per `.claude/rules/source-store-deploy-boundary.md`, a consumer repository's `.claude/` tree is a gitignored, disposable deploy artifact. Resolve `source_dir` from the consumer's `.claude-extensions.json` and make every change under the source store at the mirroring path -- `agent-system/extensions/literature/` for all of these. NEVER hand-author under `.claude/**`. Redeploy afterwards via the bounded-wait idiom (`timeout 540 bash .claude/scripts/deploy-headless.sh`, Bash tool `timeout` raised to 600000), never a hand-patch of a deployed file.

---

### 431. Record the gate-enforced verbatim-duplication exclusion class as durable agent-system context, derived from the lints own fragment paths
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 328, Task 409
- **Research**: [431_durable_record_for_gate_enforced_verbatim_fragments/reports/01_gate-enforced-fragment-duplication-record.md]
- **Plan**: [431_durable_record_for_gate_enforced_verbatim_fragments/plans/01_gate-enforced-duplication-record.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Resolve source_dir from <project-root>/.claude-extensions.json and edit at the path mirroring the deployed one. REDEPLOY AFTERWARDS via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: Conclusion stage (channel b) of an /orchestrate run over task 328, user-approved. CITATION: task 328, specs/328_systematic_script_and_test_corpus_efficiency/issues.jsonl entry_id iss_1792178040903_6ylkbB, class hidden-constraint, severity costly, phase plan, dispatch_seq 10. ATTRIBUTION NOTE: that entry carried no suggested_channel. Routing it to the agent-system channel is the orchestrate lead's own judgment, on the grounds that the deliverable is durable agent-system context rather than any task's own work.

THE CONSTRAINT TO BE MADE DURABLE: some markdown duplication in the agent/skill corpus is DELIBERATE and GATE-ENFORCED, and collapsing it changes a gate's finding set. A consolidation pass that treats the corpus as uniformly de-duplicable will break gates while appearing to succeed.

MECHANICS VERIFIED IN THE SOURCE STORE (re-derive before writing; line numbers move):
- agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh reads its expected bullet text from fragment files AT RUNTIME rather than hardcoding it -- deliberately, "so the fragment stays load-bearing rather than decorative" (its own header prose, around lines 14-15 and 35-36). It then FAILs any in-scope agent contract that does not carry a verbatim copy. Four fragment paths are resolved at lines 133-137: docs/reference/standards/agent-frontmatter-standard.md, context/contracts/no-task-references-bullet.md, context/contracts/return-meta-artifacts-template.md, context/contracts/plan-status-ownership.md, and context/patterns/bounded-build-waiter.md (five variables; confirm the exact in-scope set when writing, since one is the standard document itself rather than a bullet fragment).
- The lint carries an explicitly recorded exclusion list for agents that do not write .return-meta.json at all, classified by that fragment's own rule, plus a curated path-relative agent array around lines 302-320.
- agent-system/extensions/core/scripts/lint/lint-postflight-boundary.sh asserts a LITERAL heading, `## MUST NOT (Postflight Boundary)`, matched with `grep -qE '^## MUST NOT \(Postflight Boundary\)'` (around lines 76-82), and treats a missing one as a named violation (around line 169). Its header records that it is checking specifically that heading and not any `## MUST NOT` heading, because a skill may legitimately carry an unrelated MUST NOT section -- skill-orchestrate's "## MUST NOT (Context Flatness Constraint)" is the named example. A consolidation that renamed, merged or templated the heading would silently change what that gate finds.

MEASURED SIZE: roughly 3,997 of 16,851 otherwise-removable lines fall into this exclusion class -- just under a quarter of the apparent reduction opportunity in the corpus. That is large enough that a future consolidation pass will be strongly tempted by it and will not discover the constraint by accident.

THE GAP: the constraint was recorded as a hard exclusion class inside a single task's plan, together with the requirement that the exclusion list be DERIVED by reading the lints' own fragment paths rather than hardcoded. A task plan is not a discoverable surface. Any future consolidation, corpus-reduction, documentation-dedup or template-extraction pass that does not happen to read that one plan will not know the constraint exists, and the gates it breaks will not explain why.

SCOPE: give the constraint a durable, discoverable home in agent-system context, recording at minimum:
(1) WHAT the exclusion class is -- verbatim-duplicated markdown whose duplication a gate reads at runtime and enforces -- and why collapsing it is a behaviour change to the gate, not a cleanup.
(2) The DERIVATION RULE, which is the load-bearing part and must be stated as a rule rather than as a list: the exclusion set is obtained by reading the lints' own fragment-path variables and heading assertions, never by copying a path list into the record. A hardcoded list in the record would rot exactly as the plan-local note did, and would then be wrong in the more dangerous direction (claiming a fragment is safe to collapse after the lint started reading a different one).
(3) The two currently known enforcing gates and what each one enforces (a verbatim bullet/template copy; a literal heading), as worked examples of the class rather than as its definition.
(4) The DISCOVERY PATH: how a consolidation pass is expected to reach this record before planning. This is the component that decides whether the task actually closes the gap, and it is the part most likely to be under-done -- a correct record nobody loads is the same failure in a new location.

PLACEMENT -- decide, do not assume. Candidates to weigh explicitly: a new file under agent-system/extensions/core/context/standards/ (where documentation-standards.md and the sibling exemption-taxonomy records -- task-reference-exemptions.md, record-version-exemptions.md -- already live, and whose shape this record closely resembles: both of those pair a rule with an exemption taxonomy and name a single mechanical source of truth); a section inside docs/reference/standards/agent-frontmatter-standard.md (which already owns the agent-contract fragments and is itself one of the files the lint reads); or a pointer in each enforcing lint's header back to a single record. The two existing exemption-taxonomy records are the nearest precedent in this corpus and the chosen placement should be justified against them.

REGISTRATION: whatever the placement, the record must be reachable through the context index (agent-system/extensions/core/index-entries.json) so discovery does not depend on knowing the filename in advance.

HARD CONSTRAINTS:
- Do NOT change what either gate checks, and do NOT change any fragment's text, as part of this work. The deliverable is a record of an existing, deliberate constraint. A test or lint whose finding set moves means the scope was exceeded.
- Do NOT hardcode the exclusion list. See (2); this is the explicit requirement carried over from the originating plan.
- The record is a deliverable under agent-system/**, so it must cite durable anchors -- filenames, section headings, the lints' own variable names -- and must not cite task numbers or narrate its own drafting history.

VERIFY: (a) the record names the derivation rule and a reader can follow it to reproduce the current exclusion set from the lints themselves; (b) both enforcing gates still produce their existing finding sets, unchanged, after the record lands (run them before and after and diff); (c) the record is resolvable through the context index; (d) the full gate set is green and the deploy lands clean.

TERRITORY EDGE (ordering, declared per context/patterns/batch-orchestration-guardrails.md): the systematic script-and-test corpus-efficiency record is the origin of this constraint and claims agent-system/extensions/core/scripts/lint/ as a DIRECTORY entry in its own file_scope, which contains both enforcing lints. This record deliberately keeps scripts/lint/ out of its own file_scope -- the deliverable is context, not a lint change -- but if the chosen placement adds a pointer comment to either lint header, that edit lands inside the other record's declared territory. Ordered after it for that reason, and because the record should be written against settled exclusion handling rather than racing it.

DUPLICATE CHECK PERFORMED. No active or archived record covers a durable exclusion-class record for gate-enforced verbatim duplication. Neighbours read and rejected as absorption candidates: the agent-contract lint coverage-gap record (changes which agents the lint treats as in scope and how two bullet sets are normalized -- it moves the gate's finding set deliberately, which this record is forbidden to do); the books-extension context-corpus refactor (role-scoped loading and version-pinned files in a different extension's corpus); and the originating corpus-efficiency record itself (consumes the constraint during its own consolidation; it is the reason the constraint exists, not a home for it). An edge was declared instead of a merge.

FILE_SCOPE NOTE -- PLACEMENT NOT YET FIXED. Per docs/reference/standards/multi-task-creation-standard.md's Unknown-Footprint Convention, a directory root is NOT declared as a placeholder for the undecided placement (it manufactures false collisions against every record touching anything beneath it, and validate-state.sh Check 8 detects exactly that pattern). The declared scope names only the narrowest currently-known files, including ONE concrete candidate path for the new record. If the placement decision in SCOPE lands the record elsewhere, the chosen path is added through the research-postflight proposed_file_scope channel (additive union-merge, per context/formats/return-metadata-file.md and update-task-status.sh's --file-scope-add), not by widening the declaration to a directory.

INDEX CONTENTION -- NO SERIALIZING EDGE DECLARED, AND WHY. agent-system/extensions/core/index-entries.json is claimed by four other active records (the books-extension context-corpus refactor, which is on HOLD, and the three lean4 guidance records, which are already chained to one another). No edge is declared onto them: this record's change to that file is a single additive array append sharing no key with any other append, and an edge onto a HOLD-state record would block this one indefinitely, since HOLD is not resumable by an ordinary command. If a conflict does materialize at implement time, the correct response is an edge then, not a pre-emptive block now. The same reasoning covers docs/reference/standards/agent-frontmatter-standard.md, whose only other active claimant is that same HOLD record.

---

### 410. Close the result-sharing replay hole in lake-build-guard.sh: gate sharing on pre==post fingerprint
- **Effort**: small
- **Status**: [COMPLETED]
- **Task Type**: general
- **Topic**: core-agent-system
- **Dependencies**: Task 170
- **Research**: [410_close_result_sharing_replay_hole_build_guard/reports/01_result-sharing-replay-hole-fix.md]
- **Plan**: [410_close_result_sharing_replay_hole_build_guard/plans/01_result-sharing-replay-hole-fix.md]

**Description**: Close the result-sharing replay hole in `lake-build-guard.sh`: `decide_sharing()` never reads `pre_fingerprint`, so a build that races a mid-flight source edit can be replayed as green to a later waiter.

SOURCE STORE IS THE EDIT TARGET: `agent-system/extensions/core/scripts/` (never a deployed `.claude/**` tree). REDEPLOY AFTERWARDS so consumer repos pick the fix up — deployed and source were byte-identical when this task was filed. No task-number references in any file landing under `agent-system/**`.

THE DEFECT, VERIFIED IN SOURCE. `decide_sharing()` in `agent-system/extensions/core/scripts/lake-build-guard.sh` gates result sharing on four conditions: `state == complete`, `post_fingerprint == waiter_fp`, `scope_key` equality, and record age. It never reads `pre_fingerprint`, even though the result record already persists that field (written at the `echo "pre_fingerprint=$pre_fp"` sites, and read back via `get_record_field pre_fingerprint` elsewhere in the same file). The data needed to close the hole is already on disk and simply unconsulted.

WHY THAT IS A HOLE. The file header's STALENESS POLICY calls condition 2 the "result predates the waiter's own edits" guard, and describes the fingerprint asymmetry as conservative in only one direction: it must never report "unchanged" when content actually changed. That invariant holds for an edit made AFTER a build finishes, but NOT for an edit made WHILE the build is in flight. The post-build fingerprint is computed after the wrapped build exits, so it already incorporates any source file edited during the build. A later waiter whose current fingerprint also incorporates that same edit therefore SATISFIES condition 2, and replays a result produced by a build that never compiled the edited source. The replayed exit status and captured stdout are green; the tree they describe no longer exists.

OBSERVED IN THE FIELD, NOT HYPOTHETICAL. A Lean implementation dispatch edited a docstring while its acceptance build was in flight. The guard's exit code and its success line were both green while the corresponding `.olean` was still older than its source; only a separate `.olean`-newer-than-source check caught the discrepancy. The agent's re-run then returned green in seconds via the REPLAY path for exactly the reason above, and `--no-share` was required to force a real build (which was genuinely green: 2847 jobs, 0 errors). The documented `lake-build-guard: REPLAY:` marker did fire as designed — a replay WAS announced — but a caller reading only the exit status and the success line has no reason to distrust it.

THE FIX. Add a sharing condition to `decide_sharing()`: require the record's `pre_fingerprint` to equal its own `post_fingerprint`, i.e. the tree did not move across the build. If they differ, that build raced a concurrent write and its result MUST NOT be shared with any waiter — fall through to running a real build, which the header already states is always safe. This requires no new recorded data, no new fingerprint computation, and no change to the record schema. Fail closed on a missing or empty `pre_fingerprint`, matching the existing treatment of a missing `scope_key`.

ALSO UPDATE, so code and contract do not drift: the STALENESS POLICY block in the file header is the authoritative statement of the policy and currently enumerates five numbered conditions. Add the new condition there with its rationale, and correct condition 2's "result predates the waiter's own edits" gloss, which overstates what a post-only fingerprint comparison can establish.

TESTING. Both cases go in `agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh`. The race is deterministically reproducible without timing luck: drive a build whose wrapped command is slow enough to edit under, write to a fingerprinted `.lean` source mid-build, let the build finish, then invoke a second equivalently-scoped guard call and assert it runs a real build rather than emitting `lake-build-guard: REPLAY:`. Add the inverse case too — an unraced build followed by an unchanged-tree waiter must STILL replay — so the fix narrows sharing precisely rather than disabling it wholesale.

DEPENDENCY AND TERRITORY. Depends on the task that isolates shell test suites from host state, which names `test-lake-build-guard.sh` as its own "INSTANCE A" (it reads the real `/proc/pressure/memory`) but does not declare that file in its `file_scope`. Both tasks write that suite, so this one serializes behind it rather than racing; settled at task creation, do not re-litigate. Note when picking the task up that the predecessor's own `file_scope` understates its real footprint.

SEVERITY. This can mask a broken build for any Lean task that edits sources while a build runs, which is a normal pattern in an agent edit-then-verify loop. It converts a red build into an apparently green verification — the one failure mode a build guard exists to prevent.

ACCEPTANCE. `decide_sharing()` refuses to share a raced record and still shares an unraced one; the header's STALENESS POLICY enumerates the new condition and condition 2's gloss is corrected; both regression cases pass in `test-lake-build-guard.sh`; the suite as a whole is no more host-dependent than the predecessor task left it; a redeploy is performed or explicitly handed off.

NON-GOALS: no change to the fingerprint computation itself (`stat` vs `hash` modes stay as they are); no change to the record schema or to the `REPLAY:`/`STATUS:` marker formats, which callers already grep; no attempt to make the guard detect mid-build edits as they happen — the fix is to refuse to SHARE a raced result, not to prevent the race.

---

### 399. Record three measured lean4 gotchas: IO-forced timing harnesses, docstring/set_option order, and shadowed decide
- **Effort**: small
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: lean-extension
- **Dependencies**: Task 398
- **Research**: [399_lean4_context_three_measured_gotchas/reports/01_three-measured-gotchas-status.md]
- **Plan**: [399_lean4_context_three_measured_gotchas/plans/01_profile-proof-pointer-index-sync.md]
- **Summary**: [399_lean4_context_three_measured_gotchas/summaries/01_profile-proof-pointer-index-sync-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/lean/** (never a deployed .claude/** tree
-- see rules/source-store-deploy-boundary.md). REDEPLOY AFTERWARDS via deploy-headless.sh. No
task-number references in any file landing under agent-system/**
(rules/no-task-references-in-deliverables.md); they are permitted in this description and elsewhere
in specs/**.

PROVENANCE. Three gotchas distilled from one lean4 orchestration run in ~/Projects/BimodalLogic,
all from specs/716_sliced_certificate_liveat_nontermination/issues.jsonl:
 - GOTCHA 1: iss_1791886589088_do8mDR (class measurement, severity COSTLY, phase research,
   dispatch_seq 5)
 - GOTCHA 2: iss_1791914943297_AoBxvm (class syntax, severity minor, phase implement,
   dispatch_seq 8)
 - GOTCHA 3: iss_1791928136829_T0iDVg (class syntax, severity minor, phase implement,
   dispatch_seq 8)

GOAL. Record three concrete, measured Lean 4 gotchas in the lean4 context so the next agent does not
re-pay for them. Each already has a verified fix; this record is about SITING and WORDING them so
they are reachable, not about rediscovering them.

MEASURED, AND THE REASON THIS RECORD EXISTS: all three are genuinely absent from the lean extension
today. A grep across agent-system/extensions/lean/ finds NO occurrence of any Lean timing primitive
(monoMsNow, monoNanosNow, elapsed), and context/project/lean4/domain/lean4-syntax.md contains NO
occurrence of 'set_option', 'maxHeartbeats' or 'decide'. Re-verify before planning.

=== GOTCHA 1 -- A LEAN TIMING HARNESS MUST FORCE THE VALUE THROUGH IO BEFORE READING THE CLOCK ===
What happened: the first timing harness bound the measured value with a pure 'let' and read the
clock before any IO forced it. Lean floated the computation past the second clock read, so EVERY
STAGE REPORTED 0 ms and five probe rounds chased phantom hangs. Fixed by emitting the value through
an IO write before reading the clock.

This is the costly one of the three, and the only one whose cost was paid in wasted probe rounds
rather than a single failed build. The guidance should state the mechanism (a pure let is not a
forcing point; the clock reads straddle nothing) and the fix (force through IO -- e.g. an IO write
of the value -- between the two clock reads), because an agent that knows only "add an IO write"
without the mechanism will omit it the moment the harness shape changes.

ALSO WORTH DECIDING, BUT DO NOT LET IT SWALLOW THIS RECORD: the deeper lesson may be that a
hand-rolled harness was the wrong instrument at all, since the lean-lsp MCP server exposes
lean_profile_proof for per-theorem tactic profiling. MEASURED: neither lean_profile_proof nor
lean_run_code appears anywhere in context/project/lean4/tools/mcp-tools-guide.md, so that guide is
behind the server's actual tool set. Note this, and decide whether a one-line "prefer
lean_profile_proof for proof-cost questions" pointer belongs alongside GOTCHA 1. A general
reconciliation of mcp-tools-guide.md against the live MCP tool set is a SEPARATE, larger piece of
work -- record it as a follow-up rather than absorbing it here.

=== GOTCHA 2 -- DOCSTRING AFTER set_option ... in, NOT BEFORE; AND THE LINTER WANTS A REASON ===
What happened: a build failed because a docstring placed BEFORE 'set_option maxRecDepth ... in /
set_option maxHeartbeats ... in' is a parse error -- "unexpected token set_option; expected lemma".
The set_options must come first. Additionally, Mathlib's maxHeartbeats style linter requires an
explanatory comment between the set_option line and the declaration. Fixed in one edit; chained
'set_option ... in' lines are otherwise fine.

Record all three parts: the ordering, the exact parse error text (so the next agent recognises it
from the build log rather than re-deriving it), and the linter's explanatory-comment requirement.
The "chained set_option ... in lines are otherwise fine" clause is worth keeping -- it forecloses
the wrong over-correction.

=== GOTCHA 3 -- `decide` CAN BE SHADOWED, AND `_root_.decide` IS NOT THE ESCAPE HATCH ===
What happened: a plan's recorded body used 'decide (p.1 = t)', which does not elaborate inside
FormalSystem.Metalogic.Decidability, because DecisionProcedure.lean defines its own
'decide (phi : Formula)' in that namespace, shadowing core Decidable.decide. '_root_.decide' is NOT
a valid identifier either -- core decide is Decidable.decide, exported. The fix used 'p.1 == t'
(BEq on the integer type): same Boolean test, no statement change.

The generalisable content is the pair: (i) an exported core name can be shadowed by a
same-named definition in the local namespace, and (ii) '_root_.foo' does not recover an EXPORTED
name, because the name's real home is its defining namespace. That second half is the part an agent
will otherwise get wrong twice. Keep the concrete FormalSystem example as the illustration, but
state the general rule -- this file lives in a shared source store deployed to repositories that do
not have a FormalSystem namespace at all.

=== SITING: ASSESS AND DECIDE, DO NOT ASSUME ===
Three gotchas of two different natures, and there is no existing gotchas file in the extension.
 (a) GOTCHAS 2 and 3 are syntax/elaboration and have an obvious home in
     context/project/lean4/domain/lean4-syntax.md, whose index entry already declares
     load_when.agents = ["lean-research-agent", "lean-implementation-agent"] -- i.e. it already
     reaches both agents that could trip these. Strong argument for putting them there.
 (b) GOTCHA 1 is measurement, not syntax, and does not belong in a syntax file.
     context/project/lean4/operations/long-builds.md is the nearest existing anchor but is a poor
     fit on inspection: it owns the EXTERNAL detach-and-guard contract for wall-clock build
     management, not in-Lean measurement harnesses. Forcing GOTCHA 1 in there would blur a file
     that currently has one clean responsibility.
 (c) A new context file under context/project/lean4/ for measurement gotchas. NOTE, in favour of
     feasibility: manifest.json's provides.context is DIRECTORY-level ("project/lean4",
     "contracts"), so a new file under that directory needs NO manifest change. It DOES need a new
     index-entries.json entry carrying path, line_count, load_when, domain, subdomain, summary and
     keywords -- match the shape of the existing entries exactly, and note that load_when's allowed
     keys are only agents, commands, task_types and always (core's check-extension-docs.sh Rule T
     rejects anything else).
 (d) One combined gotchas file for all three. Simplest to find; weakest cohesion.
Decide, and record why the rejected sitings were rejected. A split outcome -- (a) for two and (c)
for one -- is a perfectly acceptable answer and is the one the natures suggest.

=== WHAT IS OWED ===
- All three gotchas recorded with their MECHANISM and their verified FIX, not just the symptom.
- GOTCHA 2's exact parse-error text preserved verbatim, so it is greppable from a build log.
- GOTCHA 3 stated as a general rule about exported-name shadowing, with the concrete case as
  illustration -- not as a FormalSystem-specific note, since this source store deploys elsewhere.
- Siting decided per gotcha, with rejected options recorded.
- index-entries.json consistent afterwards: a new entry if a file was added, and a corrected
  line_count for every indexed file whose length changed.
- The mcp-tools-guide.md staleness either addressed by a one-line pointer or recorded as a
  follow-up, explicitly.

=== NOT IN SCOPE ===
No reconciliation of mcp-tools-guide.md against the full live MCP tool set (follow-up). No change to
long-builds.md's detach-and-guard contract. No change to the heartbeat or recursion-depth limits
themselves, nor any policy about when raising them is acceptable. No new scripts, hooks or linters:
this record adds context, not enforcement.

=== DEPENDENCY RATIONALE (ordering constraint, not a logical prerequisite -- do not drop the edge) ===
dependencies: [398]. This record and both siblings in the chain edit
agent-system/extensions/lean/index-entries.json, whose entries carry a recorded line_count that any
edit to an indexed file invalidates; this record may additionally ADD an entry there. The edge
serializes the writers on that one file rather than racing them. Nothing in this record's substance
waits on the siblings' conclusions.

=== FILE SCOPE ===
agent-system/extensions/lean/context/project/lean4/domain/lean4-syntax.md,
agent-system/extensions/lean/index-entries.json, plus any new context file created under
agent-system/extensions/lean/context/project/lean4/ should siting (c) be chosen. If
context/project/lean4/README.md indexes the new file, or a pointer lands in
context/project/lean4/tools/mcp-tools-guide.md, those join the scope -- WIDEN FILE SCOPE BEFORE THE
EDIT rather than writing outside it. NARROW AT PLAN TIME once siting is decided.


=== ALREADY LANDED IN THE SOURCE STORE -- RE-VERIFY BEFORE PLANNING (appended 2026-10-13) ===
All three gotchas are already committed, from the IDENTICAL three issue-log entries cited above.
Commit f49576632 ("lean: record four Lean 4 measurement and syntax gotchas") landed:
 - GOTCHA 1 (iss_1791886589088_do8mDR) in a NEW file,
   context/project/lean4/patterns/measurement-harness-strictness.md -- i.e. siting option (c) --
   registered in context/project/lean4/README.md.
 - GOTCHA 2 (iss_1791914943297_AoBxvm) as a "## Common Pitfalls" section in
   context/project/lean4/domain/lean4-syntax.md.
 - GOTCHA 3 (iss_1791928136829_T0iDVg) as a Pitfall callout under the existing decide entry in
   context/project/lean4/patterns/tactic-patterns.md -- a file NOT in this records file_scope.
THE "MEASURED" PREMISE ABOVE IS NO LONGER TRUE: lean4-syntax.md now DOES contain set_option,
maxHeartbeats and decide. Re-verify exactly as that paragraph already instructs rather than
trusting it. This record owned the SITING decision; that decision has been made as option (c).
What remains genuinely undone: the index-entries.json leg was NOT updated, and READMEs recorded
line_count there is now stale (claims 31, actual 32).

---

### 390. Migrate seven mis-sited agent-system tasks out of BimodalLogic and retire one duplicated upstream
- **Effort**: medium
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 391
- **Research**: [390_migrate_mis_sited_agent_system_tasks/reports/01_migration-already-complete.md]
- **Plan**: [390_migrate_mis_sited_agent_system_tasks/plans/01_verify-completion-document-outcome.md]
- **Summary**: [390_migrate_mis_sited_agent_system_tasks/summaries/01_verify-completion-document-outcome-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree
-- see rules/source-store-deploy-boundary.md). REDEPLOY AFTERWARDS via deploy-headless.sh. No
task-number references in any file landing under agent-system/**
(rules/no-task-references-in-deliverables.md); they are permitted in this description and elsewhere
in specs/**.

GOAL. Move seven task records out of ~/Projects/BimodalLogic/specs/ into this repo's own task space,
because their work targets the source store at ~/.config/nvim/agent-system/** and therefore cannot
be performed or committed from the repository they currently sit in. Then verify-and-abandon one
further BimodalLogic record that duplicates a record here, after transplanting the two things it
holds that the absorbing record does not.

=== WHY THESE RECORDS CANNOT STAY WHERE THEY ARE ===
Each of the seven names a source-store file as its edit target, and each says so itself: all seven
carry an explicit "SOURCE-STORE BOUNDARY" paragraph resolving source_dir from
<project-root>/.claude-extensions.json and naming the mirroring agent-system/** path as the real
edit target. Those paths resolve ONLY under ~/.config/nvim/. The directory agent-system/ does not
exist in BimodalLogic at all -- that repo carries only a deployed .claude/ tree plus a
.claude-extensions.json whose source_dir points back here
(/home/benjamin/.config/nvim/agent-system/extensions/core, with a sibling lean entry). A dispatch
picking up any of these records inside BimodalLogic can read nothing it is meant to edit and can
commit nothing it does manage to write.

=== THE SEVEN TO MOVE (all [NOT STARTED] in BimodalLogic; renumber from this repo's counter) ===
1. BimodalLogic #767 lake_build_guard_stale_replay_env_lean_file -- "lake-build-guard replays stale
   result for env lean FILE"; description 6319 chars; cites iss_1791710205724_8rTs68. Owning
   extension: core.
2. BimodalLogic #768 lean_challenge_snapshot_chunk_and_unicode_defects -- retitled and extended
   2026-10-13 to "fix THREE independent defects in lean-challenge-snapshot.sh", the third being
   the Goals-parser strictness defect, folded in rather than filed separately; 15938 chars, not
   the 5781 this entry recorded when written; cites iss_1791710205702_yQf0sD for defects (a) and
   (b) plus iss_1791911576304_KNI2OT for defect (c). Owning extension: LEAN, not core -- its
   source store is /home/benjamin/.config/nvim/agent-system/extensions/lean. It is the only one of
   the seven that is not a core-extension record; do not rewrite its scope to a core path.
   MIGRATION HAZARD: part of defect (c) is ALREADY LANDED and COMMITTED in the lean source store
   (42c23f442 -- the list-item Goals range anchor and the reserved-keyword denylist, suite 16/16
   green). The record carries its own "ALREADY-LANDED, UNCOMMITTED SOURCE-STORE WORK" section
   warning an implementer off duplicating or clobbering that work; the section must survive
   migration intact, and its "uncommitted" wording now needs correcting to "committed". Re-read
   the live record rather than this entry: its title and length have already drifted once.
3. BimodalLogic #769 plan_format_blocked_gate_and_status_ownership -- "plan-format: blocked decision
   gates and plan-level Status ownership"; 6701 chars; cites iss_1791710205747_08BVlu (Provision 1)
   and iss_1791711120761_z8uj5G (Provision 2). Owning extension: core.
4. BimodalLogic #770 postflight_detail_free_blocking_partial_issue_entry -- "postflight writes
   detail-free blocking issue entry on partial returns"; 10094 chars. Owning extension: core.
5. BimodalLogic #730 formal_logic_implement_routing_lean_capable_agent -- file_scope is EMPTY,
   title is null; 3144 chars.
6. BimodalLogic #741 agent_system_context_extensions_cslib_survey -- file_scope is EMPTY, title is
   null; 6715 chars; carries dependencies: [736].
7. BimodalLogic #752 roadmap_integration_regenerate_silent_abort -- file_scope names
   .claude/scripts/roadmap-integration.sh and specs/ROADMAP.md; title is null; 2911 chars. See the
   dedicated subsection below: this record is NOT covered by the completed
   roadmap_generator_stage_layout_and_silent_abort record here, and its opening premise is stale in
   a way the implementer must handle.

=== #752 IN PARTICULAR -- MIGRATE, DO NOT ABANDON (settled after full re-reading of its text) ===
An earlier reading of this record treated it as already fixed by this repo's completed
roadmap_generator_stage_layout_and_silent_abort. That reading was WRONG and is corrected here.

#752's own text carries a "BEHAVIOR UPDATE (observed after a `core` redeploy brought
.claude/scripts/roadmap-integration.sh up to the source store)" paragraph stating that its original
silent-abort premise "no longer reproduces as stated" -- but that a NARROWER defect remains live:
- --regenerate now exits 0 (not 1) and DOES write, but emits its only diagnostic to stderr as an
  HTML comment marker rather than a named message, so a caller still cannot distinguish outcomes
  from the message channel.
- It appends a `**Coverage appendix (uncovered tasks)**` fenced block into specs/ROADMAP.md -- a
  file whose own header declares it authored-and-not-generated -- while NOT assembling the
  `## Open work` / `## Next` layout and not touching the authored Stage prose. That is a
  half-application to an authored layout.
- The underlying authored-only-versus-teach-the-layout decision the record asks for is explicitly
  UNCHANGED and still unsettled.

Corroborated live in BimodalLogic on 2026-10-11: --regenerate exited 0 and emitted exactly
`<!-- roadmap-generation mode=regenerate tasks=62 topics=11 runs=21 pruned=0 retained=9 -->` on
stderr with nothing on stdout. NOTE the counts differ from the marker quoted inside #752's own text
(`tasks=52 topics=10 runs=20`) -- the task and topic totals simply grew between the two
observations. It is the SHAPE that corroborates (exit 0, marker-only on stderr, nothing on stdout),
not the numbers; do not treat either number set as a fixture.

A check of this repo's own records found no successor covering the residual: nothing here matches on
authored-only or authored-and-not-generated language. Abandoning #752 would therefore drop a live,
unsettled decision on the floor with nothing upstream picking it up.

CARRY THIS CAVEAT INTO THE MIGRATED RECORD: the exit-1/zero-output framing in #752's OPENING
paragraph predates the redeploy and must be re-verified against the live script before implementing.
The record says this of itself; preserve that instruction rather than silently rewriting the opening
to match the newer observation.

#752'S TWO SCOPE ENTRIES NEED DIFFERENT TREATMENT -- do not rewrite them uniformly. Its current
file_scope is .claude/scripts/roadmap-integration.sh plus specs/ROADMAP.md.
- The script entry rewrites to the source-store path
  agent-system/extensions/core/scripts/roadmap-integration.sh (owning extension: core). Check
  whether the record's residual also touches context/formats/roadmap-format.md, the generation
  contract the completed roadmap-generator record here updated to describe the stage-based layout
  -- an authored-only ruling would contradict that contract and would have to amend it.
- The specs/ROADMAP.md entry does NOT survive the move as written, and this is a cross-repo hazard
  of exactly the shape criterion (3) describes for the iss_* citations. Read from this repo,
  specs/ROADMAP.md resolves to THIS repo's roadmap. The file the record is actually about -- the
  authored, Stage-based document whose header declares it authored-and-not-generated, and into
  which --regenerate appends its Coverage appendix -- is BimodalLogic's
  /home/benjamin/Projects/BimodalLogic/specs/ROADMAP.md. That file is the REGRESSION FIXTURE, not
  an edit target, and the migrated record must say so in those terms with the path repo-qualified.
  Decide whether a fixture belongs in file_scope at all: it is not a file the task edits, and the
  completed roadmap-generator record here treated BimodalLogic's roadmap as a read-only fixture
  without declaring it in scope at all. Prefer that precedent unless there is a reason not to.

=== ACCEPTANCE CRITERIA ===

(1) RENUMBERING, NOT COPYING. The two repositories keep independent numbering spaces. Allocate each
migrated record from this repo's next_project_number and advance that counter correctly afterwards.
Do NOT assume a helper advances it for you, and do NOT trust a counter value read earlier in the
same session. MEASURED THIS SESSION, TWICE: a hand-created task in BimodalLogic needed an explicit
counter bump afterwards; and the two records filing this migration work read next_project_number as
387, were written as 387 and 388, and collided with 387/388/389 created by a concurrent writer in
the window between the read and the write -- the write also clobbered that writer's own correct
counter bump. Both were renumbered to 390 and 391 in repair. Re-read the counter immediately before
writing, re-check for duplicate project_number values immediately after, and verify the counter's
post-migration value explicitly.

(2) DESCRIPTIONS PRESERVED VERBATIM, including every iss_* citation id. The five descriptions in the
5-10k character range carry measured evidence (line numbers, reproduction commands, enumerated
sub-faults) that is the entire value of the record; paraphrasing destroys it. The one permitted
addition is a note recording how criterion (3) was discharged.

(3) CITATIONS MUST STAY RESOLVABLE CROSS-REPO. All four iss_* ids were confirmed present in
/home/benjamin/Projects/BimodalLogic/specs/760_ladder_model_cell_stabilization_lemma/issues.jsonl
and nowhere else outside that repo's own TODO.md and state.json. Read from inside this repo, a bare
specs/760_... path resolves to the wrong repo or to nothing. DECIDE AND APPLY one approach --
repo-qualified absolute path, a copied evidence excerpt carried into the migrated description, or
another -- and state in the migrated records which approach was used. Do not leave a bare relative
path standing.

(4) TERMINAL DISPOSITION FOR THE VACATED BimodalLogic ENTRIES, each with a durable pointer to where
the work went. Choose between ABANDONED and EXPANDED deliberately and record the reasoning rather
than defaulting. POINTER HAZARD: rules/no-task-references-in-deliverables.md permits task numbers
only under specs/**, and cross-repo numbers are especially unstable under vault renumbering, so a
bare "moved to #NNN" pointer may not survive -- pair any number with a durable anchor (the
project_name slug, the named source-store file, the iss_* id).

(5) GIT-TRACKABILITY OF THE VACATED DIRECTORIES -- measured, not assumed. Checked 2026-10-11:
BimodalLogic #730, #741 and #752 have NO task directory on disk at all; #753, #767, #768, #769 and
#770 each have a directory containing ZERO files (#753 holds four empty subdirectories, the other
four hold one each). An all-empty task directory is not git-trackable -- a commit was refused this
session for exactly that reason. Re-check each directory's actual population at implementation time
rather than trusting this snapshot, and omit any empty directory from the commit path list.

(6) DERIVE A file_scope FOR THE TWO RECORDS THAT HAVE NONE. BimodalLogic #730 and #741 both declare
file_scope: []. An absent file_scope is itself a defect the pre-dispatch review flags (Class F), so
migrating them unchanged would carry that defect across. Derive a scope from each description's
named files before writing the migrated record.

(7) REWRITE EACH file_scope TO SOURCE-STORE PATHS ONLY, AND UNDERSTAND WHY. This is NOT a defect
repair -- do not approach it as one. Measured 2026-10-11: #752, #753 and all four of #767-#770
declare their deployed .claude/** path DELIBERATELY, each with an explicit paragraph stating that
the .claude/** paths "are declared only so the admission overlap gate can see the collision
surface; they are NOT the edit target." That convention is coherent in BimodalLogic, where the
overlap gate runs over a tree in which the deployed paths are the only ones that exist -- declaring
the source path alone would make the record invisible to that repo's gate.

The declarations must still be stripped, because that rationale does NOT survive the move: this
repo's overlap gate runs over this repo's tree, where agent-system/** is the real path and
.claude/** is this repo's OWN deploy tree, unrelated to BimodalLogic's. A carried-over .claude/**
declaration would name a path that exists here but is not the one the record touches. Strip it as a
consequence of migration, not as a correction of an authoring error.

HOUSE STYLE, OBSERVED RATHER THAN ASSUMED: this repo's own comparable records
(roadmap_generator_stage_layout_and_silent_abort, conclusion_stage_report_block_and_caller_split,
null_resolution_entries_unreachable_by_conclusion_stage) declare source-store paths ONLY, with no
deploy-path entry of any kind. Match that. Whether the BimodalLogic convention of declaring the
deploy path for gate visibility is the better one is a live open question, and it belongs to the
sibling record agent_system_task_siting_and_target_root -- do not settle it here.

(8) RESOLVE #741'S DANGLING DEPENDENCY EDGE. BimodalLogic #741 carries dependencies: [736], and
BimodalLogic #736 is no longer in that repo's active_projects -- it was completed and archived (its
own description text survives in sibling records as "omega-automata survey (task 736, completed)").
A number from the source repo's space is meaningless in this repo's space regardless. Decide
explicitly whether the edge is already satisfied and can be dropped, or must be re-pointed at a
record here, and record which.

(9) SUPPLY TITLES WHERE THEY ARE NULL. BimodalLogic #730, #741 and #752 all have title: null.
Derive a title for each migrated record from its description rather than carrying the null across.

=== ALSO OWED: TRANSPLANT-THEN-ABANDON BimodalLogic #753 ===
BimodalLogic #753 conclusion_stage_drops_null_resolution_entries duplicates this repo's
null_resolution_entries_unreachable_by_conclusion_stage, which is already [planned] and further
along. The duplication is genuine and deep: both analyse the identical defect down to line level
across the same four files -- issue-record.sh's optional --resolution and its
`if [ -n "$resolution_arg" ]` guard, issue-log.md's "no (nullable)" row with an empty notes column,
orchestrate-conclusion-aggregate.sh's filter coercing null to "", and conclusion-stage.md's Filter
Predicate leaving null unaddressed. Both were also found in the BimodalLogic repo, the absorbing
record on 2026-10-08. ABANDONING #753 IS CORRECT.

But #753 holds two things the absorbing record does NOT, and they must not be lost. BEFORE marking
#753 abandoned, amend the absorbing record's description to absorb both:

(i) INDEPENDENT CORROBORATION FROM A DIFFERENT RUN. #753 records
    specs/749_c_bound_half_model_a_presentation_size/issues.jsonl: 11 entries, every one
    resolution: null and suggested_channel: null; the aggregator returned proposals 0 / wins 4 /
    unknown_classes 6; of the 11, 7 were kind: "issue" and all were dropped -- six at
    severity: minor (classes stale-citation, plan-deviation, plan-gap, plan-gap, plan-gap,
    build-failure) and one at severity: costly (class plan-deviation). The absorbing record's own
    evidence is a DIFFERENT run (six dropped entries from an /orchestrate 739,740 --lit --fable
    run). A second independent reproduction, including one entry at costly severity, strengthens the
    case materially -- and #753 notes that option (b) alone would have pushed 7 entries from ONE
    task into classification, which is a proposal-volume datum the absorbing record's remedy choice
    should weigh. CARRY #753'S OWN CAVEAT ACROSS TOO: it says to re-derive these counts from the
    live log rather than trusting them, as they are a snapshot.

(ii) A LIVE DISAGREEMENT, NOT MERELY EXTRA EVIDENCE. On suggested_channel being null, the two
     records reach OPPOSITE conclusions. The absorbing record states that suggested_channel "does
     NOT have the same shape, and is benign", because the aggregator's
     `suggested_channel_hints: (map(.suggested_channel) | map(select(. != null)) | unique)` filters
     nulls harmlessly, and it files this under sub-questions already answered. #753's "ALSO IN
     SCOPE" paragraph instead asks whether a null hint is acceptable at all or whether the writer
     should require one, observing that the Hint-Versus-Decision Rule "treats that field as a hint
     the orchestrator may override visibly, which presumes a hint exists", and says the answer must
     be recorded in the same place as the resolution decision. That is a real open question the
     absorbing record currently treats as settled. Surface it there as open rather than discarding
     it with #753.

#753's abandonment note must point at the absorbing record as the record that took the work, using
a durable anchor per the criterion (4) pointer hazard. IF AMENDING THE ABSORBING RECORD IS NOT
POSSIBLE for any reason encountered, do NOT abandon #753 -- report it and leave it open.

=== MECHANISM: A ONE-SHOT DOCUMENTED PROCEDURE, NOT A REUSABLE SCRIPT ===
USER RULING, settled 2026-10-11, DO NOT RE-LITIGATE. Cross-repo task migration has happened once.
Building a general-purpose migration script now would be speculative generality against an unproven
need. Write the procedure to
agent-system/extensions/core/context/patterns/cross-repo-task-migration.md in the source store and
perform this migration by following it. Do NOT build a migrate-task script.

=== FILE SCOPE LIMITATION, STATED EXPLICITLY ===
The declared file_scope names context/patterns/cross-repo-task-migration.md (the procedure document
this record writes) plus this repo's specs/state.json and specs/TODO.md. It CANNOT cover the other
half of the work: this record also mutates
/home/benjamin/Projects/BimodalLogic/specs/state.json and that repo's specs/TODO.md, which lie
outside this repository entirely and are therefore invisible to any local file_scope overlap check.
That is a real blindness, not an exemption -- a concurrent dispatch touching BimodalLogic's task
state will not be detected as colliding with this one. Serialize manually if that risk is live.

A SECOND, NARROWER OVERLAP: the #753 transplant edits the description of this repo's
null_resolution_entries_unreachable_by_conclusion_stage record. That is a specs/state.json mutation
already covered by the declared scope, but it touches another record's row while that record is
[planned] and dispatchable. Check its status before amending, and do not amend it mid-dispatch.

=== NOT IN SCOPE -- STAYS IN BimodalLogic ===
Its completed records #731, #754 and #755 (archival record, no migration value) and #771
task_reference_lint_debt_boneyard_tests, whose actual debt -- 198 unexempted task-number citations
under Boneyard/ and Tests/BimodalTest -- is genuinely local to that repository.

=== ACCEPTANCE SUMMARY ===
- Seven records exist in this repo's specs/ with verbatim descriptions, resolvable citations,
  source-store-only file_scope values, non-null titles, and a resolved dependency edge on the
  cslib-survey record.
- next_project_number here is correct and verified after the allocation, with no duplicate
  project_number values.
- Eight BimodalLogic records (the seven moved plus #753) carry a terminal status with a durable
  pointer, or are reported as still-open with the failed verification or blocked transplant named.
- The null-resolution record here carries #753's second reproduction and its open suggested_channel
  question.
- context/patterns/cross-repo-task-migration.md documents the procedure actually followed.

=== THREE MORE LEAKED IN AFTER THIS RECORD WAS WRITTEN -- ADD THEM TO THE SEVEN ===
Appended 2026-10-12 after a user ruling in BimodalLogic that agent-system tasks must exist only in
this repo. All three post-date this record's own creation (2026-10-11T17:51:06Z), so the list above
was complete when written and is now short by three. They migrate on identical grounds: each names
a source-store or deployed-tree path as its edit target, and neither path is editable from the
repository the record sits in.

8. BimodalLogic #772 jq_rewrite_reserializes_json_record_files -- created 2026-10-12T00:03:28Z;
   description 10015 chars; dependencies []. file_scope names
   agent-system/extensions/core/context/patterns/jq-escaping-workarounds.md,
   agent-system/extensions/core/index-entries.json and
   agent-system/extensions/core/merge-sources/claudemd.md alongside the deployed .claude/ mirror.
   Owning extension: core. Note it touches index-entries.json and a merge source, so its migration
   must not drop the regenerate/redeploy step those two imply.
9. BimodalLogic #774 refuted_predicted_reason_recording -- created 2026-10-12T05:22:05Z; 8293
   chars; dependencies []. file_scope names only DEPLOYED paths
   (.claude/context/formats/plan-format.md, .claude/context/contracts/phase-closure.md,
   .claude/context/formats/issue-log.md) and no agent-system/** mirror, so unlike the seven above
   it does not carry its own source-store paths and the implementer must resolve each to its
   core-extension mirror when rewriting the scope. Owning extension: core. Its plan-format.md and
   issue-log.md surfaces overlap items 3 and 8 and the transplant target below -- sequence, do not
   parallelise.
10. BimodalLogic #777 phase_commit_drops_own_plan_artifact -- created 2026-10-12T16:27:31Z; 17896
   chars; dependencies []. file_scope names
   agent-system/extensions/core/scripts/git-commit-phase.sh, its test suite and
   context/standards/git-staging-scope.md. Owning extension: core. TWO THINGS THE IMPLEMENTER MUST
   HANDLE. First, it carries an appended "ADJACENT OBSERVATION" section about an out-of-repo
   staging failure and the detached provenance it left behind; that subject overlaps this repo's
   own out_of_repo_pathspec_aborts_whole_commit record, which is already [IMPLEMENTING], so check
   that overlap before migrating and do not transplant the section blindly. Second, its body states
   an honest one-occurrence recurrence bound for the own-task-dir false-positive class and the
   appended section explicitly preserves that bound; a migration must not merge the two and
   falsify it.

=== WHY THE COUNT WILL KEEP DRIFTING UNTIL THE SITING RECORD LANDS ===
Item 10 was created by an orchestrate conclusion-stage channel (b) dispatch in BimodalLogic, which
is precisely the authoring path the siting-and-target-root record diagnoses as never resolving
target_root: that step dispatches meta-builder-agent directly rather than through /meta, so the
agent defaults to the session's working directory. That record is still [NOT STARTED] and carries a
serializing dependency edge, so the hole remains open and this list is stale-by-construction, not
merely incomplete. Sequencing consequence, recorded as a recommendation and not a decision: landing
the siting record first stops the inflow, after which this migration runs once against a list that
stays fixed; running this migration first leaves it to be re-run for every task the open hole
produces in the interim. The ruling on that order belongs to the user.

=== A FOURTH LEAKED IN, AND ONE THAT ONLY LOOKS LIKE IT DID (appended 2026-10-13) ===
Both assessed against this record's own criterion above -- that a dispatch picking the record up
in BimodalLogic "can read nothing it is meant to edit" -- rather than on the presence of an
agent-system path alone. One qualifies; one was proposed as an eleventh item and is refused here,
with the measurement that refuses it.

11. BimodalLogic #783 bounded_block_edit_index_and_assert -- created 2026-10-14T01:21:12Z; 17405
    chars; dependencies [772]. file_scope names
    agent-system/extensions/core/context/patterns/bounded-block-edit.md,
    agent-system/extensions/core/index-entries.json,
    agent-system/extensions/core/merge-sources/claudemd.md and
    agent-system/extensions/core/agents/general-implementation-agent.md, each paired with its
    deployed .claude/ mirror. Owning extension: core. Qualifies on identical grounds to items
    8-10: every edit target is a source-store path and none resolves from the repository it sits
    in. THE EDGE IS THE HAZARD HERE. Its dependency on #772 is item 8 of this list, so that edge
    is intra-repo today and survives migration ONLY if both records move together; migrating
    either alone breaks it silently. #783's own siting is undecided by design -- it branches on
    whether #772 extends the jq-escaping file or creates a new sibling pattern file -- so the two
    must be sequenced in that order, never parallelised.

NOT A MIGRATION CANDIDATE, DESPITE APPEARANCES: BimodalLogic #778
residue_index_modulus_convention_record [PLANNED], created 2026-10-12T22:10:50Z, 1087 chars.
MEASURED 2026-10-13: of its twelve file_scope entries, NINE resolve only in BimodalLogic and each
was confirmed to exist there (FormalSystem/Metalogic/Decidability/RaySummary/LadderModel.lean and
RaySummary/README.md, FormalSystem/Metalogic/README.md, FormalSystem/README.md, README.md,
docs/theorem-index.md, scripts/check-evidence-probes.sh,
specs/evidence/seam-gluing-ray-product/ladder-residue-index-refutation.lean and
typst/generated/status.typ). Only three point at the lean source store. Migrating it would leave
three quarters of its scope unresolvable -- this record's own defect, inverted. It is a
SPLIT-SCOPE record, a class migration cannot repair in either direction, and it belongs with the
records that stay rather than on this list.

TWO SCOPE-HYGIENE DEFECTS IN #778, recorded where they were found and NOT this record's to fix:
its file_scope carries the literal unresolved placeholder
"<lean source_dir>/context/project/lean4/domain/ladder-counter-observables.md" AND an absolute
path under /home/benjamin/.config/nvim/ naming the SAME file, plus a second placeholder
"<lean source_dir>/index-entries.json". A placeholder-shaped entry is invisible to the file_scope
overlap gate -- the pre-dispatch review reports that shape as a Class G finding -- so neither
entry protects that file from a concurrent writer, and the duplicate pair makes the scope read as
two files where there is one.

---

### 384. Adjudicate whether a books reconciliation postflight lifecycle hook is warranted, and add it only if the ruling is yes
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 383

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/books/** (never a deployed .claude/** tree -- see rules/source-store-deploy-boundary.md). REDEPLOY AFTERWARDS. No task-number references in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md).

GOAL. Rule on whether a lifecycle postflight hook is warranted for books reconciliation, and add one only if the ruling is yes. A reasoned NO, recorded so the question is not re-litigated, is an acceptable and complete outcome for this task.

VERIFIED STARTING FACTS (2026-10-10).
- agent-system/extensions/books/manifest.json has NO top-level `hooks` block at all today. It carries only provides.hooks (validate-evidence-append-only.sh, which is a file-copy target, NOT a lifecycle hook) and an `observers` block (books-observe). The two are distinct mechanisms and must not be conflated.
- The lean extension's hooks/ directory contains only lean-lsp-register-project.sh -- the sole in-repo lifecycle-hook precedent available to model against.
- The lifecycle hook schema (preflight, context_injection, verification, postflight stages, dispatched by skill-base.sh) is documented in docs/guides/creating-extensions.md#lifecycle-hooks.
- The books extension already has an advisory, non-blocking telemetry path: books-observe (scripts/books-observe.sh) writes one OBSERVATION record per books-topic task to specs/{NNN}_{SLUG}/book.observation.json, per context/project/books/standards/observation-record.md.
- The reconciliation probes themselves are books/tool/docs-stage.sh --json and books/tool/book-health.sh --json, both strictly read-only, stdout-only and build-free.

ADJUDICATION CRITERIA to settle during research.
- Does a postflight reconciliation hook add signal the books-observe observer does not already capture? If the observation record can carry the drift signals instead, the hook is redundant.
- Must such a hook stay advisory/non-blocking (the observers posture), or could it block? A blocking postflight gate over a whole-graph drift probe risks failing postflight on pre-existing drift wholly unrelated to the task that triggered it.
- Does it duplicate what an explicit on-demand /reconcile invocation already gives the user?
- Cost: a postflight hook runs on every books-topic task completion. Both probes are build-free but not free.

SCOPE. If the ruling is YES: add the top-level `hooks` block to agent-system/extensions/books/manifest.json, add the hook script under agent-system/extensions/books/hooks/, and document the stage and its posture in agent-system/extensions/books/merge-sources/claudemd.md. If the ruling is NO: record the ruling and its reasoning in merge-sources/claudemd.md (or the book convention record, whichever the research argues is the durable home) and change nothing else.

SERIALIZATION. This task is sequenced after the /reconcile command task: both edit agent-system/extensions/books/manifest.json, and the hook ruling depends on the command surface existing first.

ACCEPTANCE. A written ruling with reasoning grounded in the verified facts above. If YES, deploy succeeds and the hook fires at books postflight without blocking on pre-existing drift.

---

### 383. Add a /reconcile command to the books extension: aggregate docs-stage.sh and book-health.sh --json drift into one report, then propose follow-up tasks
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: None
- **Research**: [383_add_reconcile_command_to_books_extension/reports/01_reconcile-command-books-extension.md]
- **Plan**: [383_add_reconcile_command_to_books_extension/plans/01_reconcile-command-books-extension.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/books/** (never a deployed .claude/** tree -- see rules/source-store-deploy-boundary.md). REDEPLOY AFTERWARDS. No task-number references in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md).

GOAL. Add a /reconcile command to the books extension that aggregates the two as-built read-only reconciliation probes into a single report, then interactively proposes follow-up tasks for the drift it finds.

VERIFIED STARTING FACTS (2026-10-10).
- agent-system/extensions/books/commands/ contains exactly book.md, books.md, certify.md -- there is no reconcile.md.
- agent-system/extensions/books/skills/ contains skill-books-build, skill-books-certify, skill-books-implementation, skill-books-implementation-hard, skill-books-research, skill-books-research-hard, skill-books-review -- there is no reconcile skill.
- books/tool/book-health.sh header states: "READ-ONLY, STDOUT-ONLY, BUILD-FREE. This script writes nothing anywhere -- no file, no certificate, no evidence log -- and triggers no build, no certifier run and no docs-stage.sh invocation." It implements the twelve enumerated signals of the book convention's Decision 17 clause 10, and has a --json mode.
- books/tool/docs-stage.sh header states its report "is stdout, NEVER committed -- the same posture as typst/scripts/chapter-drift.sh --json", implementing Decision 17 clauses 6 and 8. It also has a --json mode.
- The design record that defines reconciliation is Decision 17 in the book convention. That record predates the 2026-10-08 books relocation and still cites docs/book-convention.md; the live location is books/convention.md.

CONFIRMED BEHAVIOR DECISION (settled with the user at creation time; do not re-litigate). /reconcile reads `books/tool/docs-stage.sh --json` and `books/tool/book-health.sh --json`, aggregates their output into one reconciliation report, and then interactively proposes follow-up tasks for the drift it finds -- the same shape /books --revise and /fix-it already use. It is NOT a pure read-only passthrough (that role is already filled by /certify), and it does NOT write a committed reconciled record. Both underlying tools are strictly read-only/stdout-only and MUST stay that way: /reconcile adds no write path to either, and must trigger no build and no certifier run.

SCOPE.
1. Author agent-system/extensions/books/commands/reconcile.md per the command-definition conventions in docs/guides/creating-commands.md, modeled on the existing books.md two-mode (--review / --revise) command shape.
2. Author agent-system/extensions/books/skills/skill-books-reconcile/SKILL.md as a direct-execution skill. No new agent: skill-books-review is the in-extension precedent for an interactive, direct-execution review-and-propose skill.
3. Register both the command and the skill in agent-system/extensions/books/manifest.json (provides.commands, provides.skills).
4. Add the command row to the Commands table and the skill row to the Skill-Agent Mapping table in agent-system/extensions/books/merge-sources/claudemd.md.

ACCEPTANCE. Deploy succeeds; /reconcile appears in the generated CLAUDE.md Commands table and the skill is listed by the harness; a run against a book with known drift produces one aggregated report plus an interactive task proposal; neither underlying tool writes any file during the run.

---

### 342. Refactor the books extension's context corpus against the settled convention: role-scoped loading, agent-set review, version-pinned files
- **Effort**: 2-3 days
- **Status**: [HOLD]
- **Held**: 2026-10-05
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 340, Task 341, Task 346
- **Research**: [342_refactor_books_context_corpus_role_scoped/reports/01_seed-books-context-engineering.md]

**Description**: SOURCE STORE IS THE EDIT TARGET (agent-system/extensions/books/..., never .claude/**). `.claude/` is a
gitignored, disposable deploy artifact regenerated from the source store; a file hand-authored there
is silently wiped by the next deploy. See rules/source-store-deploy-boundary.md.

No task-number references in any file written into the source store
(rules/no-task-references-in-deliverables.md). Cite durable anchors -- filenames, section headings,
decision numbers -- instead. Task numbers are permitted in this description and in specs/**.

== PROSE PRECONDITION (not a dependency edge) ==

This task refactors against the SETTLED record, not the one in flight. Before it runs, the consuming
repository ~/Projects/Logos/Verification must have landed its alpha review of the book convention WITH
THE VERSION STAMPED. If the review has not landed, this task waits -- refactoring the corpus against a
record still being revised buys a second refactor.

== GOAL ==

The books context corpus is 21 files, about 4,450 lines, WRITTEN BEFORE THE SPLIT AND BEFORE THE ALPHA
REVIEW. Review it against the settled record and refactor it so each books agent loads EXACTLY THE CONTEXT
ITS JOB NEEDS, with the AGENT SET ITSELF reviewed and EVERY FILE PINNED to the convention version.

== THE MEASURED STARTING POINT ==

  - `index-entries.json` (538 lines, 21 entries): only `project/books/README.md` and
    `patterns/signal-tagging.md` carry `load_when.task_types: ["books"]` -- AND NO REAL CONSUMING-REPO TASK
    CARRIES TYPE `books` (measured: fourteen books-topic tasks are `lean4`, two `general`, one `typst`).
    The other 19 entries are on-demand with empty `task_types`. NOTHING IS KEYED BY ROLE.
  - Corpus line counts: `README.md` 88; `domain/` known-gap-register 275, layer-vocabulary-and-matrix 230,
    book-toml-v2 187, certificate-ledger-and-records 275, identity-and-versioning 237,
    status-and-trust-vocabularies 163, gate-tiers 194; `patterns/` authoring-workflow 213,
    warning-driven-convergence 174, gate-collision-ledger 198, signal-tagging 204, books-review-submode 219,
    books-revise-submode 288; `standards/` metadata-split 180, forgery-probe-discipline 171,
    reconciliation-contract 231, observation-record 249; `tools/` tooling-inventory 213,
    typst-template-contract 244, certify-guide 214.
  - FIVE domain files restate Decisions 2, 3, 7, 8, 9, 11 and 12, which after the split are SINGLE FILES OF
    70 TO 330 LINES WITH STABLE ANCHORS. Before the split, restating Decision 7 saved an agent from
    ingesting a 359 KB file; after it, that decision is a short file at a stable path, so the
    restatement's REMAINING value is only whatever it ADDS.
  - FOUR agents split by LIFECYCLE PHASE (research 188, research-hard 295, implementation 294,
    implementation-hard 285 lines), NOT BY JOB.

== THE FIVE JOBS, MEASURED ==

| Job | Files needed today | Lines |
|---|---|---|
| Author a book | layer-vocabulary-and-matrix, metadata-split, book-toml-v2, authoring-workflow, warning-driven-convergence, rules/books.md | ~1,050 |
| Certify / diagnose | gate-tiers, gate-collision-ledger, certify-guide, tooling-inventory, forgery-probe-discipline | ~990 |
| Document a book | typst-template-contract, reconciliation-contract, status-and-trust-vocabularies | ~640 |
| Maintain the record | the record-editing guardrail rule and maintenance pointer, identity-and-versioning, known-gap-register | ~580 |
| Review / revise the convention | observation-record, signal-tagging, books-review-submode, books-revise-submode | ~960 |

Nothing in the extension selects by job. A research dispatch that reads the corpus README is pointed at all
of it.

== FIVE DELIVERABLES ==

(1) A PER-FILE REVIEW TABLE, all 21 files: what it RESTATES, what it ADDS BEYOND THE DECISION FILE MEASURED
IN LINES, which job needs it, and a disposition -- KEEP / TRIM TO THE DELTA / MERGE / RETIRE INTO THE RECORD
/ SPLIT BY ROLE. "Lines that are not in the decision file" is a measurement, not a judgement; make it.

(2) A LOADING MATRIX for the five jobs, giving each agent and skill an EAGER SET and an ON-DEMAND SET,
expressed in `index-entries.json` `load_when` keys and in each agent's context references, with a
PER-DISPATCH EAGER BUDGET MEASURED BEFORE AND AFTER.

(3) THE AGENT-SET RULING: which jobs need their own agent and which are served by EXISTING agents given a
role-specific context slice -- including whether the existing typst and planner agents already cover
documenting and planning -- with the frontmatter and routing-table changes that implement it.

(4) A `- **Reviewed against convention version**:` HEADER ON EVERY CORPUS FILE, matching the extension pin,
plus THE RULE THAT A BUMP OBLIGES RE-REVIEW of every file whose header is BELOW the pin. This turns "update
all the parts" from a search into a list.

(5) Registration (`README.md`, `EXTENSION.md`, `index-entries.json`, `manifest.json`), the gate suite green,
and A STATED MEASUREMENT THAT NO DISPATCH KIND'S EAGER CONTEXT GREW.

== BINDING PREFERENCES AND PROTECTED FILES ==

PREFER TRIMMING TO THE DELTA over retiring a file, unless the delta is empty. PREFER A ROLE-SPECIFIC
CONTEXT SLICE over a new agent, unless the slice would exceed the budget for an existing agent's other jobs.

These carry MEASURED FAILURE MODES THE RECORD DOES NOT HAVE and MUST SURVIVE: `gate-collision-ledger`
(the six gate collisions), `forgery-probe-discipline`, `warning-driven-convergence` (the `book_requires`
loop), and `certify-guide` (the certifier's economical operation) -- along with the `Books.+` glob failure
and the `certificate/` directory discovery corruption these files record.

Deleting the corpus and pointing agents at the record directly was considered; it is REJECTED AS AN
ASSUMPTION and must instead be MEASURED per file, precisely because of those failure modes.

== OWNER GATE ==

The owner looks at THE LOADING MATRIX DURING PLANNING, BEFORE the rewrite. Role separation is a design
choice, not a mechanical consequence of the measurements.

== SCOPE BOUNDARY ==

NO change to the record. NO change to `/books` sub-mode SEMANTICS beyond their context references. NO
repo-side files. Applying the same loading-matrix method to the lean4 and typst corpora is a possible later
task, NOT this one.

== ACCEPTANCE ==

The review table covers all 21 files with measured deltas and a disposition each; the loading matrix names
an eager and on-demand set per job with before/after budgets; the agent-set ruling is recorded with reasons;
every corpus file carries the version header and the bump rule is stated; the four protected files survive;
no dispatch kind's eager context grew, stated as a measurement. Gate: `verify-deploy.sh`,
`check-extension-docs.sh`, `check-task-references.sh`, and the books test suites.

== DEPENDENCIES ==

Depends on the books-extension split-retarget task (the retargeted anchors and the version pin every corpus
header must match) and on the record-editing guardrails task (the rule and maintenance pointer that the
"maintain the record" job's eager set loads).

Seed report: specs/342_refactor_books_context_corpus_role_scoped/reports/01_seed-books-context-engineering.md

---

### 338. Classify every task-support file as tracked or ignored
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 275, Task 618
- **Research**: [338_sweep_task_support_file_tracked_or_ignored/reports/01_task_support_file_sweep.md]
- **Plan**: [338_sweep_task_support_file_tracked_or_ignored/plans/01_task-support-file-classification.md]
- **Summary**: [338_sweep_task_support_file_tracked_or_ignored/summaries/01_task-support-file-classification-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never .claude/**), per rules/source-store-deploy-boundary.md.

Sweep every task-support file a producer writes under specs/ and classify each as tracked or ignored, so support artifacts stop dirtying the git tree for no reason

--- WHY ---

context/standards/orchestrator-runtime-files.md defines a two-class split (Ephemeral/gitignored vs. Durable provenance/tracked) and scripts/lib/runtime-file-patterns.sh renders the ephemeral half into each repo's specs/.gitignore. The split is sound. The ENUMERATION is not: it was grown file-by-file as each defect surfaced, never swept, so whole artifact families a producer writes today appear in neither class. The consequence is support files showing permanently in `git status` for no reason, which trains a reader to ignore the residue channel entirely.

MEASURED 2026-10-04 across the two consumer repos (~/.config/nvim and ~/Projects/Logos/Verification):

1. `progress/phase-N-progress.json` -- ZERO mentions in the standard, ZERO in runtime-file-patterns.sh, yet roughly 2,000 such files are TRACKED in nvim's history (391 `phase-1-progress.json`, 382 `phase-2`, 367 `phase-3`, 339 `phase-4`, 276 `phase-5`, 196 `phase-6`, 121 `phase-7`, 60 `phase-8`, and more), plus ~580 in Verification. This is the dominant volume in the whole question and is entirely unpoliced. By its own description it is crash-recovery scratch, which would put it in the ephemeral class -- but it is committed thousands of times over. Settle it.
2. `.blocker-research.json` -- ZERO mentions in the standard, ZERO in the lib, yet FOUR live scripts write or read it (orchestrate-build-aux-dispatch.sh, orchestrate-cycle-plan.sh, orchestrate-cycle-postflight.sh, lib/territory-contention-lib.sh) and three docs describe it. One instance (specs/187_prove_crc8_detection_and_record_limit/) has sat untracked and unignored in Verification across multiple sessions, reported as residue by every run's own end-of-batch check.
3. `tools/` under a task directory -- ZERO mentions in either. A task wrote specs/193_improve_docs_presentation/tools/{reflow.py,before-after.md,gates-after.txt} and the postflight's own excursion advisory listed them as out-of-scope writes.
4. Whole UNTRACKED TASK DIRECTORIES: `specs/335_gate_modified_files_excursion_at_staging/` is untracked in nvim right now because its producer never staged it. Adjacent to the existing vacated-source-never-staged task; coordinate rather than duplicate.

Already correctly covered, as evidence the mechanism works when a name is in it: metrics.jsonl, issues.jsonl, and the 42-pattern enumeration the lib already renders.

--- SCOPE ---

1. ENUMERATE, by grep over the source store rather than from this list, every file and directory any producer writes under `specs/` -- dot-prefixed and plain alike, per-task and specs/-root alike. The deliverable is the inventory itself: producer, reader, lifetime, current git disposition (tracked / ignored / neither).
2. CLASSIFY each against the two-class split, applying the standard's own freshness-gate test: a file a resume/read site trusts with NO freshness check is ephemeral, because a stale git-restored copy would silently corrupt live state. A per-dispatch audit trail a later reader needs is durable provenance.
3. RULE EXPLICITLY on the `progress/` family. It is the one case where the current behaviour (thousands of tracked files) and the likely correct class (scratch) disagree at scale, so it needs a stated decision with its reason, not a quiet pattern addition. If it becomes ignored, say what happens to the thousands already in history -- leaving them tracked while ignoring new ones is a legitimate answer, but it must be the recorded answer rather than an accident.
4. APPLY: add every ephemeral name to runtime-file-patterns.sh's enumeration (the canonical generator; specs/.gitignore is rendered from it by init-specs.sh and must never be hand-edited), and for every durable name confirm its producer actually stages and commits it rather than leaving it untracked.
5. RECORD the result in context/standards/orchestrator-runtime-files.md's per-file table, including any artifact deliberately left in neither class -- that document already carries two such carve-outs (the deploy ledger, and the stray-handoff/stale-guard trio), so a third is permitted but must be argued, not implied by omission.
6. Leave a CHECK so the enumeration cannot silently fall behind again: the recurring failure mode is a new producer writing a new artifact name with nothing noticing it belongs in neither class.

--- CONSTRAINTS ---

- Do not collapse the bare-vs-suffixed `.return-meta.json` distinction. The standard states explicitly that it must never be collapsed: bare `.return-meta.json` is tracked durable provenance, `.return-meta-*.json` is ignored.
- `.orchestrator-handoff.json` and `.return-meta.json` stay tracked. The managed block's own comment names them as deliberate exclusions from the ephemeral class.
- Verify every claim in the WHY section by grep before acting on it; the counts above were measured on one day in two repos and are a starting point, not the inventory.

--- DEPENDENCY NOTE (added by a sibling task) ---

This task now depends on an additional, already-completed task (dependency edge added, not scope-merged) that also touched scripts/lib/runtime-file-patterns.sh and context/standards/orchestrator-runtime-files.md this cycle: it added one new ephemeral class member (.plan-revised.json, the 29th) and two new durable-provenance Class Table rows. Re-read both files fresh before re-deriving this task's own enumeration -- the member count and table shape have moved since this task was drafted.
