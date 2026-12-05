# Research Report: Task #748

**Task**: 748 - Offer to create a preparation task from /slice
**Started**: 2026-12-05T00:00:00Z
**Completed**: 2026-12-05T00:00:00Z
**Effort**: Not estimated
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/git/commands/slice.md`, `agent-system/extensions/git/scripts/slice-series.sh`, `agent-system/extensions/git/scripts/tests/test-slice-series.sh`
- Codebase: `agent-system/extensions/core/commands/task.md`, `agent-system/extensions/core/agents/spawn-agent.md`, `agent-system/extensions/core/commands/fix-it.md`
- Codebase: `agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md`, `agent-system/extensions/core/context/patterns/topic-assignment-pattern.md`
- Codebase: `agent-system/extensions/core/scripts/state-write.sh`
- Decision records: `specs/decisions/slice-command-one-path-to-review.md`, `specs/decisions/review-slices-are-declared-tasks.md`
**Artifacts**:
- `specs/748_slice_preparation_task_offer/reports/01_slice-preparation-task-offer.md` (this report)
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- `/slice` currently has exactly two points where a human would otherwise have to repair
  something by hand with no offered remedy: (A) a `check` refusal on a **freshly milestone-drafted**
  STEP 4 candidate document (the plan-sourced branch already has its own stale-plan/`--plan`
  handling; the fresh-draft branch has none), and (B) a non-zero **defect** count on a
  *succeeding* `check` — diff paths "attributable to no task" that the command currently only
  lists on request and lets the series ship with, permanently outside the task system.
- Both conditions are mechanically detectable from data `/slice` (and `slice-series.sh`) already
  compute: `check`'s own named refusal reasons `path_in_two_slices` (24) and `glob_empty` (25,
  slice-glob only) for (A) — `path_unassigned` (23) cannot actually occur on the fresh-draft
  branch because that branch's own "defect detector" step pre-declares every uncovered diff path
  into `not_landing` before calling `check`; `depends_on_unknown`/`depends_on_cycle` (26/27)
  cannot occur either, since STEP 4's drafter only ever declares a `depends_on` edge to the
  immediately preceding slice — and the printed `defect` count for (B), which is a STEP 4
  prompt-drafting computation, not a `slice-series.sh` field.
- The natural attachment point for the new offer is STEP 4's existing "Approve this proposal?"
  `AskUserQuestion` (approve / adjust bar / revise / cancel) — exactly as the task description
  directs. For (B) this is a direct fifth option on that same question. For (A), the fresh-draft
  branch has no table/question to attach a fifth option to today; the surgical fix is to route a
  fresh-draft refusal into the **same** refusal-handling loop the plan-sourced `--plan` branch
  already uses (print the refusal, offer adjust-bar / revise / **create task** / cancel), rather
  than inventing a second, parallel prompt shape.
- `/slice`'s `allowed-tools` frontmatter is statically asserted (`test-slice-series.sh`, lines
  ~1748-1757) to contain neither `Agent` nor `Skill`. A prep-task write therefore cannot go
  through `skill-status-sync`, `/task`'s own Create Task Mode, or an agent dispatch — it must call
  `.claude/scripts/state-write.sh` directly (`--allocate-into` for the task number, the same
  mutex-guarded writer `/task` Step 6 and every other direct-execution task-creation command use),
  which requires adding that script (and likely `manage-topics.sh`, `generate-todo.sh`) to
  `allowed-tools`.
- The created task's description needs the series identity (`target`, `work_ref`), the triggering
  condition verbatim (the refusal reason/message, or the defect path list), and — for the
  fresh-draft-refusal case — the implicated milestone/slice id(s), so a preparer never has to
  re-run `/slice` just to recover context already shown on screen.

## Context & Scope

Task 748 asks for a new `/slice` STEP 4 prompt arm: when "preparation is required" before a
reviewable series can be cut, offer to create an ordinary task (never dispatched by `/slice`
itself) that carries enough series state to be actionable. The task's own grounding paragraph
(DO NOT RE-DERIVE) establishes that the three originally-reported `/slice` defects (hub-file
fusion, `order_cycle` misdiagnosis, closed-milestone selection) were all properties of
`review-stack-prepare.sh`, deleted outright by `specs/decisions/slice-command-one-path-to-review.md`'s
successor work; the current builder (`slice-series.sh`) has no union-find/`shared_paths`
machinery to audit. This research instead reads the **current** `/slice`/`slice-series.sh`
surface to answer two questions the task poses directly:

1. What are the mechanical trigger conditions for "preparation required"?
2. How does the new arm fit into STEP 4's existing approve/adjust-bar/revise/cancel family, and
   what must a created task's description carry?

No web research was performed: this is entirely an internal-convention question (how this
repository's own task-creation and `/slice` mechanisms compose), not a question with an external
best-practices answer.

## Findings

### Codebase Patterns

**STEP 4's two existing refusal/defect surfaces (the only candidates for "preparation required")**

- `commands/slice.md` STEP 4 ("Prompt 2 — the proposal") validates the candidate document with
  `bash .claude/scripts/slice-series.sh check <candidate>` (line ~303). Three outcomes are
  documented today:
  - **Plan-sourced, `--plan` present on this invocation** (line ~320): a refusal is *already*
    folded into "the same adjust-bar / revise / approve / cancel loop STEP 4's response handling
    already offers" — this is the one place a refusal already reuses the approve-family prompt.
  - **Plan-sourced, no `--plan`** (line ~316): a refusal prints a fixed remedy line
    (`Stale plan: re-run /slice --plan to update it before continuing.`) and **STOP**s. Already
    has a named remedy; not a gap.
  - **Fresh-drafted (no plan matched)**: the "If `check` refuses, the reason tells you what to
    fix" bullet list (lines ~306-312) names the four fixable reasons but specifies **no documented
    behavior** — no STOP, no loop, no remedy line. This is the one genuinely undefined gap in the
    current spec, and squarely what "stopping at a refusal" in the task description names.
  - `slice-series.sh`'s refusal taxonomy (lines 153-172 of that script) that can fire inside
    `check`: `20 target_unresolvable`, `21 work_ref_unresolvable`, `22 target_not_ancestor`,
    `23 path_unassigned`, `24 path_in_two_slices`, `25 glob_empty`, `26 depends_on_unknown`,
    `27 depends_on_cycle`. Of these, 20/21/22 are already resolved by STEP 1/STEP 2 before STEP 4
    runs (the target was already proven an ancestor of the work ref at STEP 2) and should not
    recur here. `23 path_unassigned` cannot fire on the fresh-draft branch either: STEP 4's own
    "diff is a defect detector" paragraph (lines ~290-299) pre-declares every diff path matched by
    no included slice's `paths` into the candidate document's `not_landing` array *before* calling
    `check`, which is exactly what keeps `path_unassigned` from tripping. `26`/`27` cannot fire
    either, since the drafter only ever declares one `depends_on` edge, to the immediately
    preceding slice in series order (line ~283-284) — no cycle, no unknown id is possible by
    construction. That leaves exactly **`24 path_in_two_slices`** (two milestones' member tasks
    declared overlapping `file_scope`) and **`25 glob_empty`** restricted to a *slice* glob (a
    milestone's declared `file_scope` path is no longer present in the live diff — a stale
    declaration) as the only refusals actually reachable on the fresh-draft branch. Both are task
    *declaration* data-quality problems (`file_scope` on some other task), which is exactly the
    shape of thing "research and prepare" names: fixing a declaration is not something `/slice`
    itself can or should do.
  - This enumeration is reasoning from the code's own construction, not an empirical trace through
    a live refusal; treat it as a strong prior for planning, not a verified exhaustive fact.

- The **defect** count printed in STEP 4's proposal table (`commands/slice.md` line ~342:
  `defect <n> paths attributable to no task (listed on request)`) is **not** a `slice-series.sh`
  field at all — grepping `slice-series.sh`'s `ss_cmd_check`/`ss_check_assignment_and_globs`
  functions (lines 341-409) shows only `SS_ASSIGNED`, `SS_NOTLAND`, `SS_UNASSIGNED` (which, if
  nonzero, *refuses* as `path_unassigned` rather than being reported as a count) and
  `SS_STANDING_HITS`. "Defect" is a STEP 4 drafting-time concept: the "diff is a defect detector"
  paragraph folds every diff path unmatched by an included slice into the candidate document's
  `not_landing` array (excluding the standing `specs/**` holdback), and the printed `defect` line
  is simply that fold's own size. Because this fold happens *before* `check` runs, `check`
  succeeds — the series is proposed, approved, and built with those paths permanently and
  silently excluded from any task's attribution. This is precisely "emitting a series the user
  then has to repair by hand": today nothing but a printed number and "(listed on request)" marks
  that gap.

**The established attachment point: STEP 4's single `AskUserQuestion`**

The "Approve this proposal?" question (`commands/slice.md` lines ~370-383) already has four
options (`approve`, `adjust bar`, `revise`, `cancel`) and an established response-handling block
immediately below it (lines ~385-398). The task description's instruction to "add the
task-creation arm alongside those rather than introducing a separate prompt" points at this exact
question object — a fifth `{"label": ..., "description": ...}` entry plus one more response-
handling bullet, not a second `AskUserQuestion` call. For trigger (B) (defect > 0 on a succeeding
`check`), this is a direct, no-further-design-needed insertion: the table is already printed, the
question is already asked, add the fifth option.

For trigger (A) (a refusal on the fresh-draft branch), there is no table/question to attach a
fifth option to under the **current** spec, because a refusal normally means "no proposal was
produced." The repository already has the needed precedent one branch over, though: the
plan-sourced `--plan`-present branch already answers "what do we do when `check` refuses" by
reusing the *same* adjust-bar/revise/approve/cancel loop (just printing the refusal text above the
table instead of the table itself). The natural, non-duplicating design is to extend that existing
reuse to the fresh-draft branch too, adding the new task-creation arm to the one shared loop both
branches would then drive through — rather than building a second bespoke prompt just for the
fresh-draft refusal case.

**Why `/slice` must create the task directly, never via agent/skill dispatch**

`commands/slice.md`'s frontmatter `allowed-tools` line is `Bash(git:*), Bash(gh:*), Bash(glab:*),
Bash(.claude/scripts/slice-series.sh:*), AskUserQuestion, Read, Write, Glob` — no `Skill`, no
`Agent`, no `Bash(.claude/scripts/state-write.sh:*)`. `test-slice-series.sh` (lines ~1748-1757)
statically asserts the first two are absent and will keep doing so; the task description itself
restates this ("/slice never creates one on its own initiative and never dispatches work"). This
rules out delegating to `/task`'s Create Task Mode (which itself has no `Skill`/`Agent` dispatch
either, but is a *separate command*, not invocable from inside another command's own execution)
and rules out `skill-spawn`/`spawn-agent`'s pattern of writing a `.spawn-return.json` for a
skill's postflight to consume (that postflight pairing exists only for the `/spawn` skill
pipeline). The one directly reusable mechanism is `.claude/scripts/state-write.sh` — the
single mutex-guarded writer every other direct-execution task-creation surface (`/task` Step 6,
`/fix-it`'s Section 5) ultimately bottoms out in — called with its `--allocate-into NAME` flag
(allocates a fresh task number under the same write mutex) and a `jq` filter prepending one
`active_projects` entry, exactly as `commands/task.md`'s own Step 6 (lines ~296-314) does. This
requires adding `Bash(.claude/scripts/state-write.sh:*)` to `allowed-tools` (and, per
`task.md`'s Step 6, `Bash(.claude/scripts/manage-topics.sh:*)` for topic registration and
`--regen-todo`'s TODO.md sync, which `state-write.sh` can fold in directly rather than a separate
`generate-todo.sh` call).

**Which parts of `/task`'s Create Task Mode to reuse, and which to skip**

`/task`'s Create Task Mode (`commands/task.md` steps 1-8) is the fullest direct-execution
task-creation flow in the repository, but several of its steps are themselves interactive
(`AskUserQuestion` for backlog reconciliation at Step 5.5, for Landing Target Declaration at
Step 5.6, and Topic Assignment Mode A at Step 4.5) or heuristic (slug/type transformation at
Steps 3-4). Reusing the *whole* flow verbatim would add multiple new prompts inside the very
response-handling branch the task description says must stay a single added arm on the existing
question — directly contradicting "add alongside those rather than introducing a separate
prompt." The lighter, already-sanctioned precedent for a *single*, non-interactively-typed task
born from another command's own state is `topic-assignment-pattern.md`'s **Mode B: Inherit**
(used today by `/task --expand`, `/task --recover` follow-ups, and `/spawn`): take the topic from
a parent/source rather than asking, falling back to Mode A only when no parent topic exists. For
a `/slice` preparation task, the natural "parent" is the specific milestone(s) whose member
task(s) triggered the refusal (trigger A) or whose declared `file_scope` left defect paths
(trigger B) — those tasks already carry a topic in `active_projects`, so Mode B applies cleanly
with no new prompt. `task_type` can follow the same inherit-from-the-named-milestone's-member-task
convention `spawn-agent.md`'s Stage 3 already documents ("Inherit from parent task unless clearly
different") — though note the *preparation work itself* (editing a `file_scope` declaration, or
deciding how to dispose of defect paths) is itself `meta`-shaped work on `specs/state.json`,
regardless of what task type the triggering milestone's member task carries; this tension is
worth flagging to the planning phase rather than resolved here. `/task`'s Landing Target
Declaration gate (Step 5.6) is trivially satisfied either way: "fix task N's declared
`file_scope`" and "account for these N defect paths" are both concrete landing targets stated by
construction, not a bare report/verdict.

**The suite's existing static-assertion idiom**

`test-slice-series.sh` already runs plain `grep`-based structural assertions directly over
`commands/slice.md`'s text (not just over `slice-series.sh`'s bash) — e.g. the forge-body-file
check and the `Agent`/`Skill`-absence check at lines ~1729-1757, resolved via
`common_test_resolve_subject "commands/slice.md" "deploy-tree-first" ...` (line ~45-47) so the
same test covers whichever of the deployed `.claude/commands/slice.md` or the source-store
`agent-system/extensions/git/commands/slice.md` is live. "The suite covers the new arm" (the
task's DONE WHEN clause) has a direct, already-idiomatic implementation path: add one more
grep-based assertion of the same shape — e.g. asserting the fifth option's label text is present
in the STEP 4 question block, and that `allowed-tools` now contains `state-write.sh` while still
excluding `Agent`/`Skill` — rather than inventing a new test harness.

### External Resources

None consulted. This is an internal command-design and task-creation-convention question with no
external best-practices component; all grounding comes from this repository's own code and
decision records.

## Recommendations

- **Define "preparation required" as exactly two STEP 4 conditions**, both evaluated at the point
  STEP 4 already runs `check`: (A) `check` refuses on the fresh-draft branch (practically,
  `path_in_two_slices` or a slice-glob `glob_empty`, per the Findings reasoning above — the
  plan-sourced branches already have their own handling and should not be touched by this
  condition), and (B) `check` succeeds but the drafting step's own `defect` count (diff paths
  folded into `not_landing` by the "defect detector" paragraph, excluding the standing `specs/**`
  holdback) is nonzero. Do not extend the trigger to STEP 1's admission/maturity refusals: those
  already have their own named remedies (`/spawn`, `/roadmap`, continue-the-lifecycle) and the
  task description explicitly scopes the new arm to STEP 4's existing prompt family.
- **For (B)**, add a fifth option to STEP 4's existing "Approve this proposal?" question
  (`{"label": "create preparation task", "description": "File a task to account for the N defect
  paths before this series ships without them"}`), shown whenever `defect > 0`; route its response
  handling to a `state-write.sh` call, never to a new question.
- **For (A)**, extend the plan-sourced `--plan`-present branch's existing refusal-handling reuse
  (print refusal, offer adjust-bar/revise/approve/cancel) to the fresh-draft branch as well, and
  add the same fifth create-task option to that one shared loop, rather than building a second,
  parallel prompt shape solely for the fresh-draft case.
- **Create the task via `.claude/scripts/state-write.sh --allocate-into`**, mirroring
  `commands/task.md` Step 6's `jq` filter shape, directly inside `slice.md`'s own response
  handling — never via `Skill`/`Agent` (both statically forbidden) and never via a `/spawn`-style
  `.return.json` hand-off (that pairing is `skill-spawn`-specific). Add
  `Bash(.claude/scripts/state-write.sh:*)` and `Bash(.claude/scripts/manage-topics.sh:*)` to
  `slice.md`'s `allowed-tools`.
- **Assign topic and task_type by Mode-B inheritance** from the implicated milestone's member
  task(s) (the task(s) whose `file_scope` collided or went stale for trigger A; any member task of
  a milestone whose paths show up among the defect paths for trigger B), per
  `topic-assignment-pattern.md`'s Mode B — never a new `AskUserQuestion`, and never a bare default
  topic.
- **Populate the created task's description** with, at minimum: the series' `target`
  (remote/branch) and `work_ref` (name/sha) exactly as STEP 1 printed them; the triggering
  condition verbatim (the refusal's own reason/message string for trigger A, or the full defect
  path list plus the diff total for trigger B); and the implicated milestone/slice id(s) — enough
  that a preparer opens the task and already has every fact `/slice` itself had on screen, with no
  need to re-run `/slice` just to recover context (the task's own DONE WHEN clause for this point).
  The candidate document's own fields are not large enough to need a separate artifact file; a
  prose description carrying these facts inline matches this repository's existing task-
  description convention (seen throughout `specs/TODO.md`'s own entries) better than inventing a
  new per-task-artifact file.
- **Add one grep-based static assertion to `test-slice-series.sh`**, in the same idiom as the
  existing forge-body-file and `Agent`/`Skill`-absence checks (lines ~1729-1757): assert the new
  option's label text is present in STEP 4's question block, and assert `allowed-tools` gained
  `state-write.sh` (and whatever else is actually added) while still excluding `Agent` and
  `Skill`.

## Decisions

- Scoped the trigger-condition search to STEP 4 only, per the task description's explicit
  instruction that the new arm belongs in STEP 4's existing prompt family; STEP 1's
  admission/maturity refusals were read (and are summarized above) but excluded from the trigger
  set because they already have named remedies and are out of this task's stated scope.
- Treated the "two refusal-handling branches should converge into one shared loop with five
  options" framing as a recommendation, not a decision already made by this research — it is the
  option that avoids duplicating prompt logic and avoids introducing a second question, but the
  planning phase should confirm it against the plan-sourced-no-`--plan` branch's own existing
  "Stale plan" remedy line, which this research treats as already-handled and out of scope for
  the new arm.

## Risks & Mitigations

- **Risk**: Treating `path_unassigned` (23) as reachable on the fresh-draft branch when it is not
  (per the reasoning above) could lead planning to design a trigger condition that is dead code.
  **Mitigation**: the planner should verify this reasoning against `slice-series.sh`'s actual
  control flow (cited above by line range) before finalizing the trigger-code list, rather than
  re-deriving it from scratch or taking this report's claim as independently re-verified.
- **Risk**: Inheriting topic/task_type from "the implicated milestone's member task" is ambiguous
  when more than one member task is implicated (e.g. two different milestones' tasks collide on
  `path_in_two_slices`). **Mitigation**: the planning phase should pick a deterministic tie-break
  (e.g. the milestone earliest in `roadmap_milestones` order) rather than leaving it to
  implementation-time judgment.
- **Risk**: Adding `Bash(.claude/scripts/state-write.sh:*)` to `slice.md`'s `allowed-tools`
  widens what a user-only, foreground command can do without review of the full mutex/jq-filter
  surface that grant exposes. **Mitigation**: constrain the grant conversation in planning to the
  exact filter shape needed (one `active_projects` prepend, `--allocate-into`, `--regen-todo`),
  matching `/task` Step 6's own filter rather than an open-ended jq filter.

## Context Extension Recommendations

None — `task_type` for this task is `meta`, and per `general-research-agent`'s own Stage 4.5
guidance this section is omitted/`none` for meta tasks.

## Appendix

- Search/read commands used: `wc -l`/`Read` over `commands/slice.md`, `scripts/slice-series.sh`,
  `scripts/tests/test-slice-series.sh`; `grep -n` for exit-code table, `ss_check_*` function
  names, and `slice.md`/`task-creation` cross-references in
  `agent-system/extensions/core/context/` and `agent-system/extensions/core/commands/`;
  `grep -rn "Create a task\|create_task\|\"label\": \"[Cc]reate"` across `commands/*.md` and
  `agents/*.md` to confirm no existing precedent mixes a "create a task" option into a broader
  approval question.
- `jq` queries against `specs/state.json`/`specs/TODO.md` to re-confirm task 748's own current
  description and territory declaration before scoping this report.
- Key line references (source-store paths, current as of this research; cite by content, not by
  line number, if re-verifying after a later edit): `commands/slice.md` STEP 4 ~lines 239-398;
  `scripts/slice-series.sh` exit-code table ~lines 153-172, `ss_check_assignment_and_globs`
  ~lines 341-409; `scripts/tests/test-slice-series.sh` ~lines 42-47, 1729-1757.
