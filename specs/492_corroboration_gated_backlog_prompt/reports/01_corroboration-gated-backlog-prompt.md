# Research Report: Task #492

**Task**: 492 - Corroboration-gated backlog prompt
**Started**: 2026-11-29T10:21:00Z
**Completed**: 2026-11-29T10:42:00Z
**Effort**: ~2.5 hours (research only)
**Dependencies**: None declared
**Sources/Inputs**:
- Live re-measurement: `REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/audit-task-proposals.sh` run three times against the current `specs/state.json` + `specs/archive/state.json` corpus (159 open + 44 completed-live + 552 completed-archived + 48 archived-non-completed records)
- `agent-system/extensions/core/scripts/audit-task-proposals.sh` (full header + jq program)
- `agent-system/extensions/core/context/patterns/backlog-reconciliation.md` (canonical vocabulary doc)
- `agent-system/extensions/core/commands/task.md`, `commands/review.md` (Section 3.5 / Step 5.5)
- `agent-system/extensions/core/skills/skill-fix-it/SKILL.md`, `skills/skill-spawn/SKILL.md`, `context/workflows/meta-interview.md`
- `agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md` (Component 4b/7)
- `specs/state.json` task records 559, 580, 581 (and 580's own report/plan artifacts)
- `specs/archive/591_retire_errors_json_triage_surface/summaries/01_retire-errors-triage-surface-summary.md`
- `git log --follow` on `commands/errors.md`
**Artifacts**:
- This report: `specs/492_corroboration_gated_backlog_prompt/reports/01_corroboration-gated-backlog-prompt.md`
**Standards**: report-format.md, subagent-return.md, source-store-deploy-boundary.md

## Executive Summary

- **The precondition's own hypothesis is half right and half wrong.** The task 491 scorer fix
  (corrected IDF-weighted Jaccard) appears to have genuinely eliminated the *semantic-only*
  false-positive flood the dispatch cites (56/20 verdicts pre-fix) — a repro with no `file_scope`
  returned **zero** non-`genuinely-new`/non-`scope-blind` verdicts. But wiring Outcome 1 (passing
  `file_scope`) opens a **second, unrelated** noise channel: the mechanical Pass 1's
  directory-prefix overlap predicate treats any shared path — including one shared with a
  historical whole-directory or whole-sweep `file_scope` declaration — as "corroboration",
  producing 13–28 spurious `covered-by-closed`/`overlaps-open` verdicts per proposal in
  reproducible live tests. **Outcome 2's bar, as literally worded, does not fix the volume
  problem — it relocates it.**
- **One of the three named call sites no longer exists.** `commands/errors.md` (the `/errors`
  command) was deleted outright by task 591 on 2026-11-16, eleven days after this record's
  description was written, with no functional replacement. Outcomes 1 and 3 must drop it.
- **The COMPANION DEFECT is already half-fixed.** `skills/skill-fix-it/SKILL.md`,
  `skills/skill-spawn/SKILL.md`, and `context/workflows/meta-interview.md` (both invocations)
  already pass a populated `file_scope` per proposal via the `--proposals-file` set-call shape —
  contradicting the dispatch's "NO CALLER PASSES IT" claim for those three. Only
  `commands/task.md` and `commands/review.md` (the single-proposal flag-mode calls) still omit it.
- **A live, undeclared territory collision exists with task 559** (`not_started`), which claims
  the identical three edit targets (`audit-task-proposals.sh`, `backlog-reconciliation.md`,
  `multi-task-creation-standard.md`) and asks its own research phase to settle essentially the
  same mechanical-corroboration-vs-label question this task's Outcome 2 owns, from the
  `duplicate-of-open`-mislabeling angle. Neither task declares an edge on the other. This must be
  resolved before planning proceeds.
- **Outcome 3's scope is one file too narrow in the other direction.** `skills/skill-fix-it/SKILL.md`,
  `skills/skill-spawn/SKILL.md`, and `context/workflows/meta-interview.md` each carry their own
  inline prose restatement of the identical label-only non-silence rule the dispatch targets in
  `task.md`/`review.md`. If only `task.md`/`review.md` are repointed at the new corroboration bar,
  these three siblings go out of sync with it immediately.
- Task 580 (`interactive_selection_option_ceiling`, **completed**) already settled the >4-option
  model Outcome 7 is told to design against: a **triage-gate + packing hybrid** — see Findings
  for the concrete tiers.

## Context & Scope

This is a research dispatch for a `meta` task whose description carries an explicit
re-measurement precondition: the task was filed against the pre-fix semantic scorer, and task 491
(which fixed that scorer) has since been **completed** (see git log: `task 491: complete
implementation`, `task 491 phase 4: redeploy...`). Per the dispatch's own instruction, nothing
below assumes the originally-cited 56/20 figures still hold; every claim about current behavior
in this report was re-derived against the live corpus and the deployed-equivalent source-store
script (via `REPO_ROOT` override, since the source store cannot run in place — see
`rules/source-store-deploy-boundary.md`).

All edit targets for a future plan/implement phase live under
`agent-system/extensions/core/` (confirmed via
`jq -r '.extensions.core.source_dir' .claude-extensions.json` ->
`/home/benjamin/.config/nvim/agent-system/extensions/core`), never under a deployed `.claude/**`
tree.

## Findings

### Codebase Patterns

**The two-pass matcher and vocabulary (`backlog-reconciliation.md`) is already fully built and
current.** It defines the corpus union, both passes, the closed verdict enum, the
false-negative posture (0.4 threshold, kept unchanged per task 491), and the Non-Goals
(no suppression, no auto-mutation beyond `overlaps-open` edges, no embeddings). It does **not**
yet define a prompt-worthiness bar distinguishing mechanically-corroborated from Pass-2-only
verdicts — that is genuinely new content Outcome 2 must add, there is no existing section to
reconcile it against inside this file.

**`audit-task-proposals.sh`'s own header is the authoritative source for the dispatch's framing
quotes** ("a recall-biased, over-inclusive SHORTLIST"; a Pass-2-only verdict "is not a certified
fact") — both confirmed verbatim at lines ~20-26. `--file-scope JSON_ARRAY` is confirmed at the
flag-parsing block (`--file-scope` case, ~line 118) and in the set-mode proposal object shape
(`"file_scope": [...]` <optional>).

**Live call-site audit (re-derived, not assumed):**

| Site | Passes `file_scope` today? | Prompt gate today |
|------|---|---|
| `commands/task.md` (Step 5.5, `backlog_audit=$(...)`) | **No** — explicitly documented inline: "Create Task Mode never sets `file_scope` for the task it creates, so the mechanical pass is necessarily blind here" | Label-only: `select(.verdict != "genuinely-new" and .verdict != "scope-blind")` |
| `commands/review.md` (Section 3.5, `backlog_audit=$(...)`) | **No** — `review.md` has no `file_scope` concept anywhere in the file (zero occurrences); there is no per-candidate-task scope to pass | Identical label-only jq predicate, verbatim |
| `commands/errors.md` | **N/A — file does not exist.** Deleted by task 591 (`163c296f7`, 2026-11-16, "delete the surface files and deregister them"); `/errors` was retired outright with zero functional replacement (confirmed via task 591's summary: "zero production write-path callers"). | N/A |
| `skills/skill-fix-it/SKILL.md` | **Yes already** — builds `proposals_json` with `file_scope: .file_scope` per group, piped via `--proposals-file -` | Label-only prose: "a verdict other than `genuinely-new` or an auto-applied `overlaps-open` edge" |
| `skills/skill-spawn/SKILL.md` | **Yes already** — `file_scope: (.file_scope // [])` per spawned task | Identical label-only prose |
| `context/workflows/meta-interview.md` (×2 invocations) | **Yes already** — `file_scope: .file_scope` at both the interactive-batch call and the earlier stage | Identical label-only prose, both sites |

The dispatch's COMPANION DEFECT claim ("NO CALLER PASSES IT", naming all six sites) is stale for
four of the six. Only `task.md` and `review.md` genuinely lack `file_scope`, and for a concrete,
structural reason at each: neither command derives a per-task `file_scope` anywhere before this
check runs (unlike `skill-fix-it`/`skill-spawn`/`meta-interview.md`, which each already derive
one — from `file:line` groupings or a keyword-to-directory heuristic — for their own Component 4a
in-batch overlap check, and simply reuse it here).

**Re-measurement results (the precondition), three live runs:**

1. *No `file_scope`* (matching the pre-491-fix call shape), proposal = the dispatch's own
   demonstrated example ("fix `--depends-on-add` not_started gap"): **45 verdicts, all
   `scope-blind`, zero semantic matches.** Pre-fix this same shape of proposal reportedly drew
   56/20 non-`genuinely-new` verdicts. This is strong evidence the scorer fix alone resolved the
   semantic-only flood.
2. *With `file_scope` = `["agent-system/extensions/core/scripts/update-task-status.sh",
   "agent-system/extensions/core/scripts/tests/test-update-task-status.sh"]`*, same title/
   description: **73 verdicts — 45 `scope-blind`, 26 `covered-by-closed`, 1 `overlaps-open`, 1
   `subset-of-open`.** The genuinely-relevant match (task 500,
   `edge_backfill_unreachable_for_not_started`, cited by the dispatch as the near-duplicate Pass 1
   should have caught) **is now correctly caught** as `covered-by-closed` /
   `mechanical_class: subset` once `file_scope` is supplied — confirming Outcome 1's premise is
   still live and the fix still works. But **25 of the other 27 mechanically-"corroborated"
   matches are unrelated historical tasks** (e.g. `add_shellcheck_gate_to_agent_system`,
   `reduce_process_spawn_amplification_in_tests`, `fix_todo_metrics_sync_precommit_phantom_paths`)
   whose only connection to the proposal is that their own declared `file_scope` happened to
   include `update-task-status.sh` among dozens (in one case, 85) of otherwise-unrelated files.
3. *A second, semantically unrelated proposal* ("add piper voice selection flag to recap skill",
   `file_scope` = two narrow recap-specific paths): **58 verdicts — 45 `scope-blind`, 13
   `covered-by-closed`, all `mechanical_class: overlap`/`subset`.** One match (task 644,
   `orchestration_recap_spoken_on_demand`) is a genuine true positive (it really did touch
   `skill-recap/SKILL.md`). The other 12 are false positives traced to corpus records that
   declare a **bare directory-prefix scope entry** (e.g. task 261's entire `file_scope` is just
   `"agent-system/extensions/core/scripts/tests/"`) which trivially "overlaps" or "subsets" any
   proposal touching anything under that directory, regardless of subject matter.

**Mechanism of the new noise channel**: `file-footprint-overlap.md`'s directory-prefix
`scopes_overlap()` predicate and this script's exact/subset/superset/overlap classification are
sound and deliberately scope-agnostic (per `backlog-reconciliation.md`'s own Non-Goals, "No
rework of the Pass 1 predicate" — out of scope here and for this task). The residual is that
`mechanical_class != none` is being read, in Outcome 2's literal wording, as a uniform strength
signal, when a single shared path inside a historical whole-directory or whole-sweep declaration
is far weaker evidence than an exact/subset match against a narrow, task-specific scope — and the
current classification does not distinguish the two. Consistent with `backlog-reconciliation.md`'s
disclosed-residual conventions (the 40x-verbosity-asymmetry note already present for Pass 2 has
the identical shape), this is a residual to **disclose**, not a defect this task's script change
is asked to repair.

**Component 4b restatement in the standard (Outcome 6's actual target):**
`docs/reference/standards/multi-task-creation-standard.md`'s "Non-Silence Obligation" paragraph
and its worked-example "Backlog Check column" table (~lines 376-490) currently state the
identical label-only posture ("every verdict other than `genuinely-new` ... MUST appear") that
the three consumer sites implement. This is the live restatement Outcome 6 targets; it is
substantial (a full paragraph plus a worked table), not a one-line fix.

**Outcome 8 (retire 5.6.4) is straightforward and well-isolated.** `commands/review.md`
Section 5.6.4 is an 11-line `jq` snippet that substring-matches `project_name` against only the
**open** `active_projects` array (never closed/archived), and on a hit only echoes a message —
it does not even block creation. It sits a few lines below Section 3.5's full audit call on the
same file. Deletion is low-risk and already well-justified by the dispatch.

### External Resources / Cross-Task Context

**Task 580 (`interactive_selection_option_ceiling`) — completed, directly informs Outcome 7.**
Its report (`specs/580_interactive_selection_option_ceiling/reports/01_interactive-selection-ceiling.md`)
measured the real `ask_user_question` tool schema directly from the installed Claude Code package
and settled a **triage-gate + packing hybrid** model for N > 4 options:
- N <= 4: ordinary single `AskUserQuestion` (today's 3-option gate already fits here).
- 5 <= N <= 16: single-call packing — one `AskUserQuestion` carrying up to 4 independent
  `multiSelect` questions (up to 4 options each), answered in one round.
- N > 16 with a grouping axis: narrowing-first — a single-select <=4-option triage gate picks a
  bucket, then recurse into the packing tier.
- N > 16, no grouping axis: batched successive calls, each itself using the packing tier, with an
  explicit "N of M" progress indicator.
This is "the interactive-selection threshold-model record" the dispatch tells Outcome 7 to stay
consistent with. Since the existing gate already has 3 options, Outcome 7's fold action has two
compliant shapes: (a) one additional "Address the match..." option (4 total, still within the
plain <=4 ceiling, with per-verdict-class branching happening *after* selection, not as separate
UI options), or (b) a two-stage triage gate (first pick: proceed / address / cancel; a *second*
`AskUserQuestion` then offers up to 4 class-specific fold actions). Both are consistent with
task 580's settled model; the dispatch explicitly leaves the choice between them to planning.

**Task 559 (`backlog_audit_duplicate_predicate_component7`) — not_started, `dependencies: []` —
is "the backlog-audit predicate record" the dispatch references for Outcome 7's Component 7
pre-authorization collision, and it is also a direct territory collision on Outcomes 1/2/6.**
Full read of its description shows it is a META task bundling two items against the **identical
three files** this task edits (`audit-task-proposals.sh`, `backlog-reconciliation.md`,
`multi-task-creation-standard.md`, plus `test-audit-task-proposals.sh`):
- *Item 1*: a measured defect where `duplicate-of-open` fires on a single shared catch-all path
  (a `README.md`) or even on **zero** mechanical overlap at semantic scores 0.41-0.48 — and
  explicitly asks "the research phase" to choose between (a) requiring mechanical corroboration
  before the `duplicate-of-open` *label* may be used, (b) weighting shared-path specificity
  (down-weighting catch-all paths like `README.md`/`index.json`/`manifest.json`/directory
  entries), or (c) raising the semantic threshold only for the uncorroborated case. Option (a) is
  essentially Outcome 2's bar, from the opposite direction (which *label* a corroborated vs.
  uncorroborated match may carry, vs. which verdicts a *consumer* may prompt on). Option (b) is
  directly responsive to the new noise channel measured above (finding #2/#3 in this report):
  specificity-weighting a shared path would suppress exactly the `README.md`/directory-prefix/
  whole-sweep false positives this report's re-measurement reproduced.
- *Item 2*: the unresolved Component 7 "no foreground operator under `/orchestrate`"
  pre-authorization contract — the same collision Outcome 7 is told to "stay consistent with
  whatever it settles."
- Provenance: migrated from another repository on 2026-11-08 (three days after this task's
  description was written), so 492 could not have known of 559 at filing time. This is not a
  pre-existing oversight in the dispatch — it is a genuinely new collision that only became
  visible once both records existed side by side in this repository's `state.json`.
- **No dependency edge exists in either direction.** This is squarely the "unordered overlap"
  case `context/patterns/batch-orchestration-guardrails.md` and CLAUDE.md's Batching section
  require an edge for, not a bare exclusion.

**Task 581 (`shared_askuserquestion_option_renderer`) — not_started — already declares
`dependencies: [580, 438, 479, 492]`**, confirming the dispatch's "PATH OVERLAP" claim from 581's
side: it already serializes itself behind this task. No action needed on that edge; it is
correctly recorded already.

**`agents/meta-builder-agent.md` and `skills/skill-meta/SKILL.md`** do not carry their own copy
of the label-only predicate — they only forward `meta-interview.md`'s already-computed audit
result (`backlog_audit_result`) to `state-write.sh`. They are consumers of the *output*, not
independent sites needing repointing.

## Recommendations

1. **Narrow Outcome 1's scope to the two live, unwired command-layer sites**: `commands/task.md`
   and `commands/review.md`. Drop `commands/errors.md` (does not exist). For the four already-
   wired sites (`skill-fix-it`, `skill-spawn`, `meta-interview.md` ×2), Outcome 1 is already
   satisfied — no further wiring work needed there, only (per Recommendation 3) a repoint of their
   *prompt gate* onto the new bar.
2. **Resolve the territory collision with task 559 before planning proceeds.** Candidate
   resolutions, in order of how little rework each costs given 492 is already mid-research:
   (a) record a dependency edge with 559 depending on 492 (492 settles the bar first, since its
   research is already underway; 559's Item 1 option (a) becomes largely subsumed, leaving 559
   with only Item 2's Component 7 pre-authorization contract and perhaps a
   specificity-weighting refinement as its residual scope), or (b) merge 559's Item 1 evidence
   (the `README.md`/zero-mechanical-overlap `duplicate-of-open` mislabeling, and candidate (b)
   specificity-weighting) directly into this task's plan phase as a concrete worked example for
   Outcome 2's bar, since it is the same underlying defect this report's own re-measurement
   reproduced structurally. Either way, this is a decision for the operator/planner, not
   something to leave silently unresolved — proceeding without an edge risks two tasks editing
   the same three files' same sections independently.
3. **Design Outcome 2's bar to account for shared-path specificity, not just presence/absence of
   a mechanical match.** The re-measured noise channel (13-28 spurious "corroborated" matches
   per proposal, traced concretely to directory-prefix and whole-sweep historical `file_scope`
   declarations) means a bar of the literal form "`mechanical_class` != none/scope-blind OR
   non-null `shared_paths`" will not deliver the dispatch's own stated goal ("must never add
   friction to the common genuinely-new case") once Outcome 1 is wired in. Task 559's candidate
   (b) — down-weighting catch-all/directory-level paths — is the most directly responsive
   option measured so far; a `shared_paths` count relative to each side's total `file_scope` size
   (a narrow 2-of-2 exact match vs. a 1-of-85 incidental overlap) is a second, simpler proxy worth
   weighing in the plan phase. This does **not** require reworking the Pass 1 predicate itself
   (which `backlog-reconciliation.md`'s Non-Goals correctly protects) — it only requires the new
   *bar* (a function of the predicate's output) to weight its inputs, which is new content this
   task's Outcome 2 already owns.
4. **Widen Outcome 3's consolidation target by three files**: `skills/skill-fix-it/SKILL.md`,
   `skills/skill-spawn/SKILL.md`, and `context/workflows/meta-interview.md` each carry an inline
   prose restatement of the identical label-only rule the dispatch asks `task.md`/`review.md` to
   stop restating. Repointing only two of five sites at the new single rule leaves three
   out-of-sync siblings — the exact duplication-reforming pattern the dispatch cites the
   topic-assignment-pattern precedent to avoid.
5. **For Outcome 7's design**, prefer shape (a) from Findings (one additional "Address the
   match..." option inside the existing <=4-option gate, branching on verdict class
   programmatically after selection) over a two-stage triage gate, since the existing gate
   already sits at 3 options and the fold action only needs to add one — reserve the two-stage
   triage-gate shape for if/when a future outcome needs more than one additional top-level choice.
   This is a recommendation, not a decision; either shape is consistent with task 580's settled
   model.
6. **Outcome 8 can proceed essentially as specified** — low risk, already well-scoped, no new
   findings change its shape.

## Decisions

- None made in this research phase beyond the re-measurement itself. Outcome 2's bar shape,
  the task-559 collision resolution, and the Outcome 7 option-rendering shape are all left to the
  plan phase per the dispatch's own framing ("Research/plan owns whether...").
- Confirmed (not merely assumed): the task 491 scorer fix is live and committed (`git log` shows
  `task 491: complete implementation` as the current branch tip's recent history), and this
  report's re-measurement used that corrected scorer throughout.

## Risks & Mitigations

- **Risk**: planning or implementation proceeds on Outcome 1's original three-site list without
  noticing `commands/errors.md` no longer exists, producing a plan phase that targets a
  nonexistent file. *Mitigation*: this report states the deletion with its commit hash
  (`163c296f7`) and retirement summary path; the plan should cite this report rather than the
  original dispatch text for the call-site list.
- **Risk**: task 559 and this task edit `backlog-reconciliation.md`/`audit-task-proposals.sh`
  concurrently, producing a merge conflict or two incompatible bar definitions. *Mitigation*:
  Recommendation 2 above; the operator should add a dependency edge (or merge the scope) before
  either task's plan phase authors specific diffs to those files.
- **Risk**: Outcome 2's bar is implemented exactly as the dispatch phrases it (mechanical_class
  presence alone) without the specificity-weighting consideration, reproducing the volume problem
  via the mechanical channel instead of the semantic one. *Mitigation*: Recommendation 3 and the
  three concrete repro runs in Findings give the plan phase a measured baseline to test any
  chosen design against before calling it done.

## Context Extension Recommendations

- **Topic**: Mechanical-pass specificity/breadth residual.
  **Gap**: `backlog-reconciliation.md`'s disclosed-residual conventions (e.g. the Pass 2
  verbosity-asymmetry note) have no equivalent entry for Pass 1 — the directory-prefix/whole-sweep
  false-positive shape measured in this report is a structurally identical kind of disclosed
  residual but currently undocumented anywhere.
  **Recommendation**: once Outcome 2's bar design is settled (this task or its plan phase),
  add a matching "Disclosed Residual" note to `backlog-reconciliation.md`'s Pass 1 section
  describing the directory-prefix/whole-sweep shared-path shape, mirroring the existing Pass 2
  residual note's structure, so a future reader does not need to re-derive this finding from
  scratch.

## Appendix

**Search queries / commands used**:
- `jq -r '.extensions.core.source_dir' .claude-extensions.json`
- `jq` corpus-size counts over `specs/state.json` and `specs/archive/state.json`
- `git log --follow --diff-filter=D --summary -- agent-system/extensions/core/commands/errors.md`
- `git log --oneline --follow -- agent-system/extensions/core/commands/errors.md`
- Three `REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/audit-task-proposals.sh ...`
  invocations (documented inline in Findings), analyzed via inline `python3 -c` `Counter` summaries
- `grep -n "genuinely-new\|scope-blind\|audit-task-proposals\|file_scope"` across
  `commands/task.md`, `commands/review.md`, `skills/skill-fix-it/SKILL.md`,
  `skills/skill-spawn/SKILL.md`, `context/workflows/meta-interview.md`,
  `agents/meta-builder-agent.md`, `skills/skill-meta/SKILL.md`
- `jq` lookups against `specs/state.json` for task records 559, 580, 581 (status, dependencies,
  description, artifacts)

**References**:
- `agent-system/extensions/core/context/patterns/backlog-reconciliation.md`
- `agent-system/extensions/core/scripts/audit-task-proposals.sh`
- `specs/580_interactive_selection_option_ceiling/reports/01_interactive-selection-ceiling.md`
- `specs/archive/591_retire_errors_json_triage_surface/summaries/01_retire-errors-triage-surface-summary.md`
- `specs/491_fix_backlog_audit_semantic_scorer/` (scorer-fix precondition this task depends on)
