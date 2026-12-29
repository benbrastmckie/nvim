---
next_project_number: 938
---

# TODO

## Task Order

*Updated 2026-12-29. Generated from state.json dependency graph.*

**Goal**: Make specs/ROADMAP.md generated (306, 307, 308, 313) so planning stops drifting, then push consent and admission posture.

**Dependency Waves**:
| Wave | Tasks | Blocked by | Topics |
|------|-------|------------|--------|
| 1 | 718,808,813,815,887,934,935,936,937 | -- | extensions, neovim, orchestrator, ... |
| 2 | 883 | 887 | cloud-offload |

**Grouped by Topic** (indented = depends on parent):

### Extensions

935 [NOT STARTED] — Make the vacuous-definition check distinguish a load-bearing...

### Neovim

718 [NOT STARTED] — Move local email from the Himalaya CLI to notmuch.nvim:...

### Orchestrator

815 [NOT STARTED] — Local build safety: refuse to start under a memory threshold,...
934 [NOT STARTED] — Give the owed-verification ledger a resolver for the eight...

### Cloud Offload

808 [PARTIAL] — Account for the rented machine solving one control nearly...
887 [NOT STARTED] — Rebuild the stale warm image that blocks every offload build,...
  └─ 883 [NOT STARTED] — Offload run mechanics: replay gate follows the batch list,...

### Nix Extension

813 [NOT STARTED] — Recommend a clean git tree before a NixOS rebuild in the nix...

### Per Task Challenge Snapshot Slots

936 [NOT STARTED] — Give each task its own challenge snapshot slot

### Push Grant Wrapper/Guard Class Parity

937 [IMPLEMENTING] — Give git-push-granted.sh the push\_slice\_stack fallback arm...

## Tasks

### 937. Give git-push-granted.sh the push_slice_stack fallback arm the push guard already has
- **Status**: [IMPLEMENTING]
- **Task Type**: meta
- **Topic**: push-grant wrapper/guard class parity
- **Dependencies**: None
- **Research**: [937_give_gitpushgrantedsh_the_push_slice_stack_fallbac/reports/01_push-slice-stack-wrapper-fallback.md]
- **Plan**: [937_give_gitpushgrantedsh_the_push_slice_stack_fallbac/plans/01_push-slice-stack-wrapper-fallback.md]

**Description**: `scripts/git-push-granted.sh` cannot spend a `push_slice_stack` grant, so the landing push a typed `/slice --stack` is designed to perform is always refused — even though that same typed invocation just minted the covering grant.

**Measured evidence (both files read in the source store at `extensions/core/`):**

- `hooks/guard-git-push.sh` lines 257-268 carry the arm: after the class-specific `push_branch` lookup and the `push_slice_series` lookup have both failed, it tries `pg_grant_consume push_slice_stack "$REMOTE" "$MATCH_REF" "$FORCE"`, gated only on `ACTION_CLASS = push_branch`. Its own header comment states the rationale: a landing-line push is "an ordinary, non-slice-shaped ref" and this class's bound FORCE is always `0` at mint time, so no force form can match here whatever is live.
- `scripts/git-push-granted.sh` contains NO occurrence of `push_slice_stack` at all. Its only fallback arm (lines 173-180) consumes `push_slice_series`, and that arm is gated on `pg_series_id_from_ref "$ref"` succeeding — which requires a `slice/<series>/<id>`-shaped ref. A landing-line ref is a plain branch name, so the gate fails and the stack class is never tried.

**Consequence.** A bare `git push` of the landing line WOULD be admitted by the guard under the live stack grant, while the sanctioned wrapper — the only form the command record tells the operator to use — refuses it. The two enforcement surfaces disagree about the same grant, and the sanctioned path is the stricter one.

**Observed failure.** With a live grant reported as minted (`class=push_slice_stack remote=origin ref=integration/dev`, non-force), `git-push-granted.sh --remote origin --ref integration/dev` exited 2 with:

```
ERROR: no matching, fresh, verifying grant for push_branch origin integration/dev (force=0). Run /please push origin integration/dev first.
```

The refusal text names `push_branch` because that is the only class the wrapper ever looked up. The operator cleared it by typing `/please push origin integration/dev` to mint a `push_branch` grant instead — a hand-typed fallback for a push the command was supposed to perform itself.

**Scope confirmed with the user — two changes, one file:**

1. Add a third fallback arm to `scripts/git-push-granted.sh`, mirroring `guard-git-push.sh`'s own arm: tried only AFTER both the `push_branch` lookup and the existing `push_slice_series` arm have failed, gated on `ACTION_CLASS = push_branch`, so neither existing lookup's matching behaviour changes. Carry through the `--repo-dir` / `target_repo` branch split the two existing consume call sites already use. The categorical-exclusion check runs unconditionally before any lookup and is not to be moved or weakened.

2. Extend the refusal message so a ref that is NOT slice-shaped names `/slice --stack` as the mint path for a landing-line push, alongside the existing `/please push` line. Today the `else` branch of the refusal only ever names `/please push`, which is why the operator's own remedy was the hand-typed fallback rather than the designed one.

**Out of scope, decided with the user:** no documentation change. Once the arm lands, `/slice --stack` performs its own landing push exactly as `commands/slice.md` STEP 6 item 6 already describes, so that record stays accurate and needs no amendment. The wider wrapper/guard parity audit across every other grant class (`git_command`, `task_status_write`) was also considered and deliberately left out of this task.

**Research should settle** whether `pg_categorical_excluded`'s `push_slice_stack` handling needs anything at the wrapper's call site that the guard's own path does not (the guard calls it with a different argument vector), and whether `pg_grant_consume`'s singleton-bucket behaviour for this class interacts with the wrapper's consume-once contract in any way the guard's call site does not already exercise.

---

### 936. Give each task its own challenge snapshot slot
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: Per-task challenge snapshot slots
- **Dependencies**: None

**Description**: lean-challenge-snapshot.sh writes every task's challenge statements into ONE shared repo-root Challenge.lean, committed under an attributed 'task {N}: snapshot lean challenge statements' subject. Because the path is shared, each later task's snapshot deletes the earlier task's added lines. task-landing-verify.sh's V4 check tests blob equality for intactness, and a wholesale-replaced shared slot denies that exemption, so the landing verification refuses with exit 12 and the completion status write is withheld from tasks whose implementations are complete and verified green. Three tasks in a consumer repository are refused this way today; their work is landed and green in git, and the refusal's named remedy cannot be taken honestly, because restoring one task's Challenge.lean bytes clobbers the next task's in-flight snapshot and moves the identical refusal onto it. Give each task its own snapshot slot (a per-task CHALLENGE_MODULE) so that no snapshot ever overwrites another's, which removes the cause rather than excusing its effect. Establish first which readers resolve the challenge module path and what naming scheme keeps a per-task slot discoverable to each of them, then change the writer and every reader together. Primary edit target: agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh. Read, and change only if the per-task scheme requires it: agent-system/extensions/core/scripts/task-landing-verify.sh, the V4 consumer whose blob-equality check the collision trips. Out of scope: clearing the three tasks already refused, which the operator handles with single-use task_status_write grants.

---

### 935. Make the vacuous-definition check distinguish a load-bearing trivial proof from a placeholder
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: None

**Description**: Replace the vacuous-definition hard-zero requirement with a check that can tell a load-bearing trivial proof from a papered-over placeholder, because no grep over the body text can.

THE CHECK. The Lean implementation agent's Final Verification Stage greps for a declaration whose body is True, Unit, trivial or Trivial and requires vacuous_count to be 0 for an implemented status, on the stated ground that such a definition is semantically equivalent to sorry.

MEASURED FALSE POSITIVE, 2026-12-28. The term 'theorem envAssumed : (Sys).assumptions env := trivial' was flagged in a book whose Veil model declares no assumption. The proposition genuinely IS True there, confirmed by True.intro type-checking against it, and the term is load-bearing because modelOf consumes the proof. The dispatched agent handled it correctly, by naming the term after the proposition it inhabits rather than restating the body, and recorded the flag as a verification gap rather than suppressing it. The case recurs for every book whose model declares no assumption, so it is structural rather than a one-off.

WHY A PATTERN CHANGE ALONE DOES NOT SETTLE IT. What distinguishes the two cases is whether the proposition is genuinely True at that instantiation and whether anything consumes the proof. Neither fact is visible in the body text the grep reads, so narrowing the alternation can only move the boundary, never remove the ambiguity.

WHAT TO SETTLE. Decide the contract: keep the detection but require a per-site recorded justification naming the proposition inhabited and its consumer, surfaced to postflight rather than blocking; or narrow by the declared type where that is decidable; or both. Make the correct handling the sanctioned path rather than a deviation an agent has to argue for. A genuinely vacuous placeholder must still block.

Done when: a load-bearing trivial proof can reach implemented status with its justification recorded and visible to postflight; a genuinely vacuous placeholder still blocks; the two are separated by something checkable rather than the agent's assertion alone; and the agent file states the rule it now follows.

---

### 934. Give the owed-verification ledger a resolver for the eight non-Lean path classes
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: None

**Description**: Give verify-touched.sh a real coverage answer for the non-Lean path classes, so a task touching documentation, certificates, Typst, TSV, shell, Python or YAML stops leaving a standing owed obligation. This is the same gap verify_touched_lean_path_coverage closed for Lean paths, for the classes that work did not cover, and it should follow that task's own settled pattern rather than re-deciding it.

MEASURED, 2026-12-28, two repositories. A consumer repository carries 260 rows across 28 task directories in records/full-sweep-owed.jsonl with a null discharged_ts, and the source store itself carries 325. Across both, the number of rows ever discharged is ZERO. Zero of the 260 name a .lean path, which is the positive evidence that the Lean resolver works; the residual is 126 .md, 89 .json, 15 .typ, 13 .tsv, 10 .sh, 3 .py, 2 .yml, 1 .txt and one directory path. Every one of the 260 carries the identical reason string: 'no map row and no class row; ran the --cost-class free fallback set'.

THE NARROWING IS NOT THE CAUSE, AND MUST NOT BE RE-OPENED HERE. orchestrate-batch-gate.sh narrows to --only-gate 10 when no task touched agent-system/** or .claude/**, and that predicate was built deliberately by narrow_batch_gate_stage_verify_deploy_invocation and made honest in a deploy consumer by the task titled 'Make the core gate suite and the batch-gate narrowing honest in a deploy consumer'. The source store is where narrowing cannot fire, and it discharges nothing either, so the discharge path is broken independently of narrowing. Treat the narrowing as settled and out of scope; the subject here is the resolver and the discharge write.

WHAT TO SETTLE. For each of the eight classes above, either a resolver that maps the path to a gate the repository already declares (verification_scope in .claude-extensions.json is the existing declaration point) and discharges the row when that gate passes, or an explicit no-suite-by-class row so the path never enters the owed ledger in the first place. A path that genuinely has no gate should be recorded as having none, not as owed forever.

Done when: a task touching only non-Lean paths either discharges its owed rows against a gate that genuinely inspects them, or records per class that no gate exists and leaves no owed row; at least one row somewhere in the tree carries a non-null discharged_ts, demonstrating the write path works end to end; the identical-reason-string fallback no longer fires for a class that has a declared gate; and a test pins both the discharge path and the no-gate path. Never close the gap by writing discharged_ts without running a gate.

---

### 933. Let a typed /slice push what it just built
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 916, Task 926, Task 932
- **Research**: [933_slice_typed_invocation_pushes_what_it_built/reports/01_slice-stack-push-grant.md]
- **Plan**: [933_slice_typed_invocation_pushes_what_it_built/plans/01_slice-typed-push-execution.md]
- **Summary**: [933_slice_typed_invocation_pushes_what_it_built/summaries/01_slice-typed-push-execution-summary.md]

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

### 929. Declare each extension's documentation layers in its manifest
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: scribe
- **Dependencies**: Task 926, Task 928
- **Research**: [929_declare_each_extensions_documentation_layers_in_it/reports/01_declare_extension_documentation_layers.md]
- **Plan**: [929_declare_each_extensions_documentation_layers_in_it/plans/01_declare-extension-documentation-layers.md]
- **Summary**: [929_declare_each_extensions_documentation_layers_in_it/summaries/01_declare-extension-documentation-layers-summary.md]

**Description**: With the manifest `documentation` block in place, the extensions that own documentation must declare it, or the scribe sees only core's layers.

WHAT. For each extension that maintains documentation of its own, add its `documentation` block to its `manifest.json`: every layer's paths, governing standard, lint with its tier, and trigger. Each declaration cites a standard and a check that ALREADY exist in that extension; a layer with no written standard is declared with the gap named, never with an invented one.

KNOWN LAYERS AT FILING, to be confirmed per extension by research: books -- `book.typ` beside `book.toml`, governed by the convention record and `rules/books.md`, checked by `docs-stage.sh` and `book-health.sh`; typst -- chapter and manual prose, governed by `standards/chapter-quality.md` and `standards/semantic-element-usage.md`, checked by `chapter-quality-check.sh` and `typst-element-lint.sh`; lean -- the copyright-header `Authors:` line under `rules/authorship-attribution.md` (a header, not a docstring; docstrings stay out of scope); literature -- the sub-index and its citations, checked by `/cite`; git -- the pull-request body files `/slice` writes; sapience -- the orientation documents under `context/project/sapience/`. Research sweeps the remaining extensions in `agent-system/extensions/` and adds any that own a layer; an extension that owns none declares nothing.

SCOPE. Declarations only. No extension's standards or lints are rewritten here, and no new lint is added.

DONE WHEN: every extension that owns a documentation layer declares it; every declared standard path and lint command resolves; `scripts/check-extension-docs.sh` passes over every declared block; a consumer repository loading a subset of extensions lists exactly that subset's layers plus core's; `docs/guides/creating-extensions.md` shows one worked declaration from a real extension; and `bash .claude/scripts/verify-deploy.sh` is no worse than its pre-change baseline, measured and recorded before any edit.

---

### 928. Add scribe-agent and a per-task postflight documentation pass
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: scribe
- **Dependencies**: Task 926, Task 927
- **Research**: [928_add_scribeagent_and_a_pertask_postflight_documenta/reports/01_scribe-agent-postflight-pass.md]
- **Plan**: [928_add_scribeagent_and_a_pertask_postflight_documenta/plans/01_scribe-agent-postflight-pass.md]
- **Summary**: [928_add_scribeagent_and_a_pertask_postflight_documenta/summaries/01_scribe-agent-postflight-pass-summary.md]

**Description**: Add the scribe itself: one agent that looks after every declared documentation layer and drafts the prose that leaves the repository, dispatched once per task rather than once per commit.

DESIGN DECIDED BY THE OWNER, 2026-12-24. Contract + gate + postflight pass. The scribe is a core dimension, always on. Its scope for 'comments' is pull-request, review and issue comments -- text published to GitHub -- and NOT in-source comments or docstrings.

THE PASS. At the `[IMPLEMENTING]` -> `[COMPLETED]` transition, on both completion paths, a mechanical pre-check matches the task's changed paths against the doc-layer registry. If no layer is due, nothing is dispatched and the pass costs no agent call. Otherwise `scribe-agent` is dispatched once with the due layers and: reconciles each due layer against the standard the layer declares; runs the layer's own lint; commits the documentation changes through `scripts/git-commit-scoped.sh`; and writes DRAFT pull-request-body and comment text as task artifacts under the prose contract. The anchoring is mechanical, not instruction-dependent -- the same property `scripts/postflight-sapience-notes.sh` has in the sapience extension, and `scripts/run-task-observers.sh` has from `scripts/orchestrate-cycle-postflight.sh`.

ON DEMAND. A `/scribe` command and `skill-scribe`: `/scribe N` runs the pass for one task; `/scribe` with no argument reports, read-only, which declared layers are stale against the working tree.

HARD BOUNDARIES. The scribe never publishes: `rules/pr-prohibition.md` holds, submission is blocked by `hooks/guard-gh-write.sh` and editing a published comment is blocked unconditionally. Drafts are files a human or `/slice` picks up; research settles how a draft reaches `/slice`'s own body files under `specs/.orchestration/slices/` without a second source of truth. The scribe writes to the layer's declared paths only, and a layer whose paths resolve under a deployed `.claude/**` tree is edited at its source store per `rules/source-store-deploy-boundary.md`. A failed or timed-out scribe pass never blocks a task's completion; it is logged through `issue-record.sh` and reported.

OPEN FOR RESEARCH: where in the postflight sequence the pass sits relative to the observers and the sapience notes; the agent's model tier under `docs/reference/standards/agent-frontmatter-standard.md`; the draft artifact's path and format under `rules/artifact-formats.md`; and the per-task cost ceiling.

DONE WHEN: `scribe-agent`, `skill-scribe` and `/scribe` exist and are registered in core's manifest and CLAUDE.md merge source; a completing task whose changed paths make a layer due gets exactly one scribe dispatch, and one that makes none due gets zero; the pass runs on both completion paths; drafts land as artifacts and nothing is published; a failing pass leaves the task completed with a logged issue; tests cover the due/not-due pre-check and the failure path; and `bash .claude/scripts/verify-deploy.sh` is no worse than its pre-change baseline, measured and recorded before any edit.

---

### 926. Add a manifest documentation block and a doc-layer registry
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: scribe
- **Dependencies**: None
- **Research**: [926_add_a_manifest_documentation_block_and_a_doclayer_/reports/01_manifest_documentation_block_and_doc_layer_registry.md]
- **Plan**: [926_add_a_manifest_documentation_block_and_a_doclayer_/plans/01_manifest-documentation-block-doc-layers.md]
- **Summary**: [926_add_a_manifest_documentation_block_and_a_doclayer_/summaries/01_manifest-documentation-block-doc-layers-summary.md]

**Description**: Documentation in the agent system has no single owner, and an extension has no way to say which documentation it is responsible for. This task adds the seam a scribe stands on: a `documentation` block in an extension's `manifest.json` declaring that extension's documentation layers, and one library that resolves the declared layers of every loaded extension into a registry.

DESIGN DECIDED BY THE OWNER, 2026-12-24. The scribe is a core dimension, always on; extensions only ADD layers. The declaration follows the precedent of the `observers` block, which `scripts/run-task-observers.sh` reads at run time from the deployed `.claude/extensions/*/manifest.json`, so the extension loader needs no new merge target. In-source comments, script headers and docstrings are OUT OF SCOPE as layers.

WHAT A LAYER DECLARES. Each entry names: an id; the paths or globs it covers, and whether they are relative to the consuming repository or to the source store; the standard that governs it, as a context-file path; an optional lint or check command with its blocking or advisory tier; and its trigger -- which changed paths make the layer due for reconciliation. Research settles the exact field set against the existing `observers` and `hooks` blocks and `docs/reference/standards/extension-slim-standard.md`; the fields above are the minimum the registry's consumers need.

CORE'S OWN LAYERS. Core declares the layers it already maintains without a declaration: the per-extension README.md / EXTENSION.md pair that `scripts/check-extension-docs.sh` lints, `docs/**`, the context tree with its `index-entries.json`, the generated CLAUDE.md sections, and `specs/**` artifacts as the layer the two no-citation rules exempt.

SURFACES, all in the core extension source store (`agent-system/extensions/core/`), never the deployed `.claude/` mirror: a new `scripts/lib/doc-layers-lib.sh` (resolve the registry, list layers, match a set of changed paths to the layers they make due -- sourced by every consumer, never redefined); `scripts/check-extension-docs.sh`, which gains schema validation of the block (unknown field, missing standard file, unresolvable lint command); `manifest.json` (core's own block, and the new library in `provides.scripts`); and the three authoring documents plus the standard that must state the block: `docs/guides/creating-extensions.md`, `context/guides/extension-development.md`, `docs/architecture/extension-system.md`, `context/standards/documentation-standards.md`.

DONE WHEN: an extension can declare its layers, and a consumer repository's registry lists them only while that extension is loaded; core's own layers are declared; a malformed block fails `check-extension-docs.sh`; the library has a test suite covering resolution across loaded and unloaded extensions and changed-path matching; the authoring documents state the block; and `bash .claude/scripts/verify-deploy.sh` is no worse than its pre-change baseline, measured and recorded before any edit.

---

### 925. Suggest the dependency-closed sequence batch, not only the ready-now pool
- **Status**: [COMPLETED]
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
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 919
- **Plan**: [924_next_batch_surfaces_lead_with_milestone_aim/plans/01_next-batch-aim-led-render.md]
- **Summary**: [924_next_batch_surfaces_lead_with_milestone_aim/summaries/01_next-batch-aim-led-render-summary.md]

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

### 916. Make the completion-consent path clearable in-session: /please executes the task-status class, and one grant covers one invocation
- **Status**: [COMPLETED]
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

### 905. Lean challenge snapshot dotted and variable
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 533
- **Research**: [905_lean_challenge_snapshot_dotted_and_variable/reports/01_dotted_variable_fixes.md]
- **Plan**: [905_lean_challenge_snapshot_dotted_and_variable/plans/01_dotted-name-variable-block-fixes.md]
- **Summary**: [905_lean_challenge_snapshot_dotted_and_variable/summaries/01_dotted-name-variable-block-fixes-summary.md]

**Description**: Make lean-challenge-snapshot.sh able to carry a dotted declaration name, a variable-based Challenge block, and a variable line between two declarations. Three measured defects in agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh, all reached during one run and each stopping the tool before a verdict. First, LEAN_IDENT_PATTERN is dot-free, so a declaration named Ok.adj harvests as the bare Ok on the declaration side and a backticked dotted token terminates a Goals bullet leading identifier run; --check then refuses with "Ok resolves to more than one declaration in the current tree", naming one file twice, which is a false ambiguity rather than a real collision. Second, --dry-run --compile exits 74 on any variable-based Challenge block: the assembler truncates each forced declaration chunk at its top-level :=, so a mid-block variable line or structure is deleted outright. Third, the R1 extractor keeps the preamble up to the first declaration and then only declaration chunks, so a variable line sitting between two declarations is silently dropped from the assembled Challenge module. Land the three fixes in that script plus a test for each, so --check gives a verdict on a tree holding a dotted name and --compile assembles a variable-based block unchanged.

EFFICIENCY CLASS: (c) recurring per-cycle cost -- the Lean observer calls `--check`, which walks the project tree, from `orchestrate-cycle-postflight.sh` on each cycle of a `lean4` task. Also owed: before-and-after timings of `--check` on one real tree, and a check that its verdicts on a tree with no dotted name are unchanged.

---

### 891. Translation extension: validator, layering lint, verify hook, agents and skills, then load, redeploy and verify end to end
- **Status**: [COMPLETED]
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

### 830. Create a logos extension on top of typst: house rules, conventions and lints for Logos manuals
- **Status**: [COMPLETED]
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
