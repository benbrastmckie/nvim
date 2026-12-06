# Research Report: Task #767

**Task**: 767 - Open /slice with a review-and-revise pass over the branch before any division
**Started**: 2026-12-05T20:53:00Z
**Completed**: 2026-12-05T21:40:00Z
**Effort**: Medium (new command step, no new script runtime needed beyond allowed-tools widening and a small skip/ordering mechanism)
**Dependencies**: Task 766 (completed — adds goal-grain entry point, STEP 4b preparation-task arm; already present in the live file read during this research)
**Sources/Inputs**: Codebase (`agent-system/extensions/git/commands/slice.md`, `scripts/slice-series.sh`, `scripts/lib/milestone-maturity-lib.sh`, `scripts/lib/batch-admission-lib.sh`, `context/standards/repo-level-declarations.md`, `context/standards/git-staging-scope.md`, `.claude/rules/git-workflow.md`), agent/skill registries (`code-reviewer-agent.md`, `commands/review.md`, `scout-agent.md`, the harness's built-in `code-review`/`simplify`/`security-review` skills), the already-installed Claude Code plugin marketplace (`~/.claude/plugins/marketplaces/claude-plugins-official/plugins/code-review/commands/code-review.md`)
**Artifacts**: - This report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Measured confirmed**: every `revise` arm in the live `commands/slice.md` (STEP 4's
  adjust-bar/revise/approve/cancel/create-prep-task loop, STEP 6's body-text revise arm) revises
  the *division* or the *request body* — never the branch's own diff. No step runs a code
  review over `git diff <target> <work_ref>` and no step applies a fix to it. This is confirmed
  new surface, exactly as the task description states.
- **Reuse is available and should be used**: `code-reviewer-agent` (Read/Glob/Grep only,
  dispatched via the `Agent` tool) is the same mechanism `commands/review.md` already uses for
  `scout-agent` — a proven, already-live pattern in this codebase. A new bespoke reviewer agent
  is **not justified**. `code-reviewer-agent` cannot apply a fix itself (no Edit/Write/Bash in
  its documented contract); the fix-application step belongs to `/slice`'s own execution, not to
  the dispatched agent.
- **Allowed-tools gap**: `/slice`'s frontmatter today has no `Agent`, no `Edit`, and no
  `Bash(.claude/scripts/git-commit-scoped.sh:*)` grant. All three are well-precedented elsewhere
  (`/review` already carries `Edit, ... Agent`; `/revise`, `/spawn`, `/todo` already carry
  `Edit`). Adding them is the only frontmatter change this reuse path requires.
- **Insertion point**: the review pass needs a resolved *target* to diff against, so it cannot
  run before STEP 2 (target resolution) without either duplicating STEP 2's own
  candidate-resolution logic or diffing against a provisional/wrong target. The correct
  insertion point is immediately **after STEP 2, before STEP 3** (the bar line) — the earliest
  point in the existing control flow where `(work_ref, target)` is known and no division step has
  yet run. STEP 6's "continue" path (an already in-flight series) already bypasses STEP 1-4
  entirely, so a later `/slice` on an in-flight series skips the review pass "for free," with no
  extra mechanism — this satisfies half of the "must be skippable" requirement without new code.
- **Fix-before-division ordering is achievable with no slice-series.sh change**: STEP 4's
  authoritative diff (`git diff --name-status <target> ${work_ref}`) and STEP 5's build are both
  live reads of the working tree at the moment they run; `slice-series.sh` has no cached figure
  anywhere. Landing the review pass's fix commit(s) before STEP 3 runs is *sufficient* to
  guarantee "the division is provably computed from the post-fix ref" — no new plumbing is
  needed in `slice-series.sh` itself. The one stale artifact to correct is STEP 1's already-printed
  `work ref <work_ref> at <work_sha>` line, which must be reprinted (or the review step must print
  its own updated line) once a fix commits, since the sha printed in STEP 1 would otherwise be
  pre-fix.
- **No reachable test today exercises any of this.** `agent-system/extensions/git/scripts/tests/test-slice-series.sh` tests `slice-series.sh` as a script subject (fixture-driven, deploy-tree-or-source-store resolved); it has no awareness of a review pass because `slice-series.sh` has no review-related subcommand and none should be added — the review/fix logic belongs to the command layer (agent judgment + `git-commit-scoped.sh`), not to `slice-series.sh`'s plumbing.

## Context & Scope

Researched: the live text of `commands/slice.md` end to end (STEP 1 through STEP 7, the
cross-cutting "visible stack," "one invocation one target," and "hand-authored plans" sections,
and the Agent Restrictions section); the task-creation TODO.md entry for task 767 and its
completed predecessor (766, whose STEP 4b preparation-task arm is already live in the file,
confirming the "boundary against the preparation-task arm" referred to in the task description
is a *distinct, already-shipped* STEP 4b, not something this task also has to build); every
in-repo reviewer-shaped surface (`code-reviewer-agent.md`, `commands/review.md`,
`scout-agent.md`); the harness-level `code-review`/`simplify`/`security-review` skills listed in
this session's own skill registry; an installed Claude Code plugin marketplace copy of a
different, PR-oriented `code-review` command, to rule it out as a false-positive match; the
`allowed-tools` frontmatter convention across every command file in `agent-system/extensions/*`;
`git-commit-scoped.sh`'s own usage contract (task-number association is opt-in, so an
un-task-scoped commit is already well-formed); `context/standards/repo-level-declarations.md`
(no existing `/slice`-review declaration — `slice_plan_dir` is the nearest sibling pattern were
a new declaration needed); and the test-fixture convention `test-slice-series.sh` establishes
for any future script-level coverage.

Out of scope for this research pass (left to the plan phase, per the task's own "Rule on and
record" framing): the exact wording of the new step's `AskUserQuestion`; whether the skip
mechanism is a CLI flag, an `AskUserQuestion` option, or both; whether applied fixes land as one
commit or several; and the exact commit-message convention string.

## Findings

### Codebase Patterns

- **STEP 1** (`commands/slice.md:68-215`) resolves `work_ref`, the remote, and — new since task
  766 — a `slice_grain` of `"goal"` or `"milestone"` plus the corresponding `slice_target_id`.
  It prints `work ref <work_ref> at <work_sha>` using `git rev-parse --short HEAD` captured once.
  **No target branch is chosen here** — only a milestone/goal *candidate*, which is a
  *declaration-layer* id, not yet the chosen remote branch to diff against.
- **STEP 2** (`:219-281`) is the first point the *target branch* itself is resolved, via
  `AskUserQuestion` (or a free-text match). Only after STEP 2 returns is `(work_ref, target)`
  fully known. STEP 2's own candidate-measurement already runs
  `git merge-base --is-ancestor`, `git rev-list --count`, and `git diff --shortstat` per
  candidate target — informational, not authoritative; STEP 4's `check` validation is what
  actually gates the division.
- **STEP 3** (`:284-296`) is a two-line printed bar declaration with no computation at all —
  the cheapest possible insertion boundary.
- **STEP 4** (`:300-654`) is where division is actually computed and validated
  (`slice-series.sh check`) and is explicitly the step the task description says must run
  **after** any fix lands. STEP 4's own plan-lookup (Decision D4) already demonstrates the
  precedent for "resolve a candidate, validate it, then offer a four/five-armed
  `AskUserQuestion` loop (approve / adjust bar / revise / cancel / create prep task)" — the same
  prompt-loop shape a new review-and-revise step should reuse rather than inventing a second
  prompt shape (the dispatch's injected memory note on STEP 4's fresh-draft refusal makes exactly
  this "converge onto one shared loop" point for a different STEP 4 branch).
- **STEP 4b** (`:567-654`) — the sibling preparation-task arm referenced by the task
  description's "RELATIONSHIP TO THE PREPARATION-TASK OFFER" paragraph — is **already present
  and complete** in the live file. It answers "what to do when a milestone's declared
  `file_scope` data is bad enough to block cutting at all" (triggers A/B inside STEP 4, both
  about *declaration*-layer defects: `path_in_two_slices`, `glob_empty`, or a nonzero `defect`
  count from the diff-vs-declared-scope fold). This is categorically different from "the branch's
  own code has a bug/cleanup opportunity before it's cut" — confirming the task description's own
  framing. The two surfaces do not share code today and should not be merged; the new step
  should add one explicit sentence stating this boundary (most naturally placed in STEP 4's
  existing header prose, since that is where a reader already encounters STEP 4b).
- **STEP 6** (`:754-932`, the "continue" path) is reached either from STEP 2's `continue` choice
  or from unambiguous in-flight-series detection, and **skips STEP 1 through STEP 4 entirely**.
  Because the division was already computed and committed to a series document on a *prior*
  invocation, a later `/slice` call against the same in-flight series structurally never
  re-enters the review pass — it is "skippable" on every invocation after the first by the
  command's own existing control flow, with zero new code. This matters directly for the task's
  "an operator with an already-reviewed branch must not be forced through it" requirement: it is
  already true for every invocation *after* the one that created the series. The open design
  question is only about the *first* invocation of a fresh series.
- **`slice-series.sh`** (`agent-system/extensions/git/scripts/slice-series.sh`) has no
  review-shaped subcommand (`ss_cmd_check`, `ss_cmd_build`, `ss_cmd_status`, `ss_cmd_next`,
  `ss_cmd_abandon`, `ss_cmd_defer` is the complete command set) and should not gain one: its
  `check`/`build` computations are both **live** reads of the working tree at call time (no
  cached pre-fix figure stored anywhere in the series-document schema), so nothing in this
  script needs to change for "the division is provably computed from the post-fix ref" to hold —
  it already is, as long as the fix lands before STEP 4 runs `check`.
- **`/slice`'s `allowed-tools` frontmatter** (`commands/slice.md:3`) is currently:
  `Bash(git:*), Bash(gh:*), Bash(glab:*), Bash(.claude/scripts/slice-series.sh:*),
  Bash(.claude/scripts/state-write.sh:*), Bash(.claude/scripts/manage-topics.sh:*),
  Bash(.claude/scripts/audit-task-proposals.sh:*), AskUserQuestion, Read, Write, Glob`. There is
  **no `Agent` grant**, **no `Edit` grant**, and **no
  `Bash(.claude/scripts/git-commit-scoped.sh:*)` grant** — all three would be needed for the
  reuse-based design below. This is a one-line frontmatter edit, not a structural change: a
  repo-wide survey of every command's `allowed-tools` line shows `Edit` already granted to
  `/review`, `/revise`, `/spawn`, `/todo`, `/approve`, `/lean`, `/pr`, and every founder/present
  command; `Agent` already granted to `/review`, `/orchestrate`, `/meta`
  (`agent-system/extensions/core/commands/meta.md:251`), and `slides.md`. Nothing about adding
  `Agent`/`Edit`/the one extra `Bash(...)` grant to `/slice` is architecturally novel.
- **`/slice` today never commits to the live work branch at all.** Every existing write this
  command performs either targets `specs/.orchestration/slices/*.json` /
  `<plan_dir>/*.json` (series/plan documents, via `Write`), or a new task row
  (`state-write.sh`), or a ref built by `slice-series.sh build` (a plumbing overlay — explicitly
  "no checkout, no merge"). **Applying a review fix directly onto the checked-out work branch
  would be the first time `/slice` ever writes to the operator's own branch.** This is worth
  surfacing explicitly for the plan phase: it is a new category of mutation for this command, not
  an extension of an existing one, and should go through the one sanctioned committer,
  `.claude/scripts/git-commit-scoped.sh` (confirmed from its own header comment that `--task` is
  opt-in — an un-task-scoped commit, exactly this case, is already a first-class, supported call
  shape, matching how `/review`'s Section 7 and `/todo`'s archive commits already commit
  non-task-scoped work through the same script). `.claude/rules/git-workflow.md`'s commit-message
  table has no `/slice`-specific row today (only `task {N}: ...` task-scoped rows and a handful of
  System Operations rows like `review: {summary}` and `todo: archive {N} completed tasks`); a new
  row (e.g. `slice: {summary}` or `slice: apply review fix (<n> files)`) following that same
  System-Operations shape is the natural place to record whatever convention the plan phase picks
  — this file is additive-only and would need exactly one new row, not a restructuring.
- **No existing `/slice`-scoped repo-level declaration governs any of this.**
  `context/standards/repo-level-declarations.md` documents `integration_branch`,
  `worktree_isolation`, and `slice_plan_dir` as the three `/slice`-relevant declarations today.
  There is no `slice_review_required` / `slice_skip_review` sibling. If the plan phase decides
  the skip mechanism should be a durable, repo-wide default (rather than purely a per-invocation
  flag), `slice_plan_dir`'s own doc section is the template to follow (same doc file, same
  fail-open-on-absence guarantee, same `batch_admission_*` read-only consultation pattern from
  `scripts/lib/batch-admission-lib.sh`).
- **Argument-parsing precedent already exists for exactly this shape of addition.** STEP 1's
  "Argument parsing (before STEP 1)" section already strips a `--plan` token from the invocation
  text before any other resolution runs. A new `--skip-review` (or similarly named) flag would be
  parsed in the identical place, with identical mechanics — no new parsing infrastructure needed.

### External Resources

- **The harness's own built-in `code-review` skill** (listed in this session's skill registry,
  not a project file under `agent-system/`) is described as: "Review the current diff, or a PR
  number/branch/path target, for correctness bugs ... at the effort level given first, before
  any target ... Pass `--comment` to post findings as inline PR comments, or `--fix` to apply
  them to the working tree after the review." This is a stronger, more complete match for the
  task's SHAPE paragraph than anything in this repository: it already resolves a diff against an
  arbitrary branch target and already has a flag that performs exactly "surface findings, then
  (only with the flag) apply them to the working tree." However: **this repository's own command
  files never invoke a non-`skill-*`-prefixed, harness-level built-in skill from inside another
  command's execution** — every `Skill`-tool call documented in `agent-system/extensions/*` is a
  project skill (`skill-orchestrate`, `skill-meta`, `skill-roadmap`, etc.), never a bare
  `code-review`/`simplify`/`security-review` invocation. Whether the `Skill` tool mechanically
  supports a project command invoking a harness-level skill this way is not something file-reading
  in this repo can confirm or rule out — it would need a direct feasibility check at plan or
  implement time. Given that uncertainty, this is recorded as a **secondary, more powerful but
  unverified** reuse candidate, not the primary recommendation.
- **A distinct, already-installed plugin-marketplace command also named `code-review`**
  (`~/.claude/plugins/marketplaces/claude-plugins-official/plugins/code-review/commands/code-review.md`)
  was checked and ruled out: it is GitHub-PR-number-oriented (`gh pr view`, `gh pr diff`,
  `mcp__github_inline_comment__create_inline_comment`), requires an already-open pull request,
  and posts inline PR comments rather than touching the local working tree. `/slice` runs before
  any PR exists, so this specific plugin command cannot be the reuse target — it was investigated
  specifically to avoid conflating it with the harness-level `code-review` *skill* above, which is
  a different artifact with a materially different (local-diff, `--fix`-capable) contract.
- **`simplify`** (harness skill: "Review the changed code for reuse, simplification, efficiency,
  and altitude cleanups, then apply the fixes. Quality only — it does not hunt for bugs") and
  **`security-review`** ("Complete a security review of the pending changes on the current
  branch") are narrower, complementary surfaces — `simplify` in particular appears to apply its
  fixes unconditionally rather than behind a gate, which conflicts with this task's "never applies
  unprompted" requirement unless `/slice` only invokes it after its own explicit approval question
  (the same two-phase pattern needed for `code-review --fix`). Neither changes the primary
  recommendation below.

### Generated/Derived Companion Surfaces

- `.claude/commands/slice.md` (the deployed copy) is regenerated wholesale from
  `agent-system/extensions/git/commands/slice.md` by `deploy-headless.sh` — already named
  explicitly in the dispatch's own instructions ("REDEPLOY afterwards via deploy-headless.sh
  under the bounded-wait idiom"). No hand-authored region of the deployed copy survives
  regeneration; the entire file is derived.
- `.claude-extensions.json`'s `extensions.git.installed_files` array already lists
  `.claude/commands/slice.md` as an installed file from a prior load — editing the source-store
  file and redeploying does not require touching this manifest entry, since the file's identity
  (not its content) is what that array tracks.
- **No other generated/derived surface was found to go stale.** `test-slice-series.sh` tests
  `slice-series.sh` as a script subject and is unaffected unless the plan phase decides to add a
  new library function to `slice-series.sh` or a sibling library — in which case that new
  function's own test fixture would be the only new generated-adjacent surface, authored fresh
  rather than regenerated. `specs/ROADMAP.md`, `TODO.md`, and `state.json` are unaffected: this
  task edits a command definition, not task/roadmap data.

## Recommendations

1. **Insert the review-and-revise pass as a new step immediately after STEP 2 and before STEP 3**
   (e.g. "STEP 2.5" or renumber as a new STEP 3 and shift the rest down by one — a plan-phase
   choice, not a research one). This is the earliest point `(work_ref, target)` is known, and it
   runs before STEP 3's bar line and STEP 4's division computation, satisfying the "division
   computed after fixes land" requirement without any `slice-series.sh` change.
2. **Reuse `code-reviewer-agent` via the `Agent` tool**, mirroring `/review`'s own
   `scout-agent` dispatch pattern exactly: `/slice` itself computes
   `git diff <target> ${work_ref}` (it already has `Bash(git:*)`), hands the diff (or the changed
   file paths/contents) to `code-reviewer-agent` in the dispatch prompt, and renders the agent's
   returned structured findings (severity-tagged issues, per its documented Review Output format)
   to the operator. Do **not** author a new reviewer agent — the measurement above found an
   existing one that fits, and the task's REUSE BEFORE BUILDING directive is explicit that a new
   one is justified only if no existing surface fits.
3. **Keep fix-application inside `/slice`'s own execution, not inside the dispatched agent.**
   `code-reviewer-agent`'s documented contract is Read/Glob/Grep only (no frontmatter `tools:`
   key, so the harness technically grants it full tool access by default — a discrepancy worth
   flagging to whoever owns that agent file, but not something this task should rely on or
   silently exploit). Apply approved fixes via `/slice`'s own `Edit` calls (new grant needed) and
   commit them via `.claude/scripts/git-commit-scoped.sh` (new grant needed) with no `--task`
   argument, following the already-supported un-task-scoped call shape.
4. **Gate every application behind one `AskUserQuestion`**, converging onto the same "print
   findings, then approve/skip/cancel" shape STEP 4 already establishes, rather than inventing a
   second prompt style in the same file (consistent with the injected memory note on STEP 4's own
   internal convergence choice).
5. **Make the pass skippable two ways**: (a) implicitly, via STEP 6's existing continue-path
   bypass (already true, zero new code, covers every invocation after the series-creating one);
   (b) explicitly, via a new `--skip-review`-shaped argument parsed at the same point `--plan` is
   stripped today, for an operator on a *fresh* invocation who has already reviewed the branch by
   other means. Whether a third, durable `.claude-extensions.json` declaration (parallel to
   `slice_plan_dir`) is also warranted is a plan-phase call; this research found no existing
   precedent requiring one, only the `slice_plan_dir` template available if the plan phase wants
   it.
6. **Add exactly three `allowed-tools` grants** to `commands/slice.md`'s frontmatter: `Agent`,
   `Edit`, `Bash(.claude/scripts/git-commit-scoped.sh:*)`. Each is independently precedented
   elsewhere in this repo's command files (cited above), so this is a low-risk, narrow widening,
   not a new category of trust for this command.
7. **State the STEP 4b boundary in one added sentence**, most naturally in STEP 4's own header
   prose (where STEP 4b is already introduced): the new pass handles branch-level code defects
   before a division is proposed; STEP 4b handles declaration-layer `file_scope` defects
   discovered *while* computing a division. Do not merge the two question-shapes or share code
   between them.
8. **Defer, to the plan phase, exactly the three ruling questions the task description names**:
   the skip mechanism's exact shape (flag text, question wording, and whether a durable
   declaration is also added); whether approved fixes land as one commit or several (this
   research found no existing convention compelling either answer — `git-workflow.md`'s
   "Commit-Per-Green-Substep Mandate" argues for one commit per independently-verifiable fix, but
   a review-pass fix has no declared "green" verification step the way an implementation phase
   does, so a single commit per invocation is also defensible); and the exact new
   `git-workflow.md` commit-message row's wording.

## Decisions

- **Reuse, not rebuild, for the review surface itself**: `code-reviewer-agent` + the `Agent` tool
  is the measured answer to the REUSE BEFORE BUILDING directive. No new reviewer agent, skill, or
  script is warranted by anything found in this research pass.
- **The harness-level `code-review` skill is documented as a candidate but not adopted as the
  primary recommendation**, because this repository has no existing precedent demonstrating a
  project command can invoke it via the `Skill` tool, and this research pass cannot resolve that
  uncertainty by reading files alone.
- **`slice-series.sh` needs no new subcommand or schema field.** Its `check`/`build` are already
  live reads of the working tree; the ordering guarantee the task demands is a command-file
  sequencing fact (fix before STEP 3), not a script-level one.
- **STEP 4b (the preparation-task arm) is out of scope for this task** — it already exists in
  the live file (landed by its own, separate predecessor task) and answers a different question;
  this task adds one boundary-stating sentence near it, nothing else.

## Risks & Mitigations

- **Risk**: granting `/slice` its first-ever direct-commit-to-work-branch capability could be
  mistaken for, or accidentally extended into, a push/PR capability. **Mitigation**: the new
  grants (`Edit`, `git-commit-scoped.sh`) touch only local commits; `/slice`'s existing "Agent
  Restrictions" section and `.claude/rules/pr-prohibition.md` already establish that pushing and
  opening a request happen only via `/please` and STEP 7 respectively — the plan phase should add
  one explicit sentence confirming the new review-fix commit is local-only and participates in no
  new push/PR path, so a future reader does not conflate the two.
- **Risk**: if the skip mechanism is implemented only as STEP 6's implicit bypass, a user who
  wants to skip review on the *first* invocation of a fresh series has no way to do so except the
  new explicit flag — if the plan phase forgets to add that flag, the "must not be forced
  through it" requirement silently fails for exactly the first-invocation case. **Mitigation**:
  flagged explicitly in Recommendation 5 above; the plan artifact should carry this as an
  explicit acceptance-criterion line, not just prose.
- **Risk**: code-reviewer-agent's undocumented full tool access (no `tools:` frontmatter key)
  could tempt a future implementer to have the agent apply fixes directly, bypassing `/slice`'s
  own gate. **Mitigation**: call this out explicitly in the plan (as done in Recommendation 3)
  so the dispatch prompt never asks the agent to Edit/Write/Bash, only to report findings.

## Context Extension Recommendations

- **Topic**: `code-reviewer-agent`'s actual tool exposure.
- **Gap**: the agent's own markdown documents a Read/Glob/Grep-only contract, but it carries no
  `tools:` frontmatter key, so the harness's live Agent-tool registry reports "(Tools: All
  tools)" for it — a real, measured discrepancy between documentation and mechanical enforcement
  that this research surfaced incidentally while evaluating it as a reuse candidate.
- **Recommendation**: a follow-up task (not this one) could add an explicit `tools:` frontmatter
  key to `code-reviewer-agent.md` matching its documented Read/Glob/Grep contract, closing the
  gap between stated and actual capability. Out of scope here because task 767's own DONE WHEN
  clause does not ask for it and `agent-frontmatter-standard.md` governs that file independently
  of this command.

## Appendix

- Search queries / commands used: `grep -rln "code-review\|security-review\|simplify"`,
  `grep -n "^allowed-tools" agent-system/extensions/*/commands/*.md`, `find ... -iname
  "slice.md"`, `find / -ipath "*code-review*"`, `grep -n "^function\|^ss_"
  slice-series.sh`, `grep -n "^##" repo-level-declarations.md` / `git-staging-scope.md`.
- Files read in full: `agent-system/extensions/git/commands/slice.md` (1053 lines),
  `agent-system/extensions/core/agents/code-reviewer-agent.md`,
  `agent-system/extensions/core/commands/review.md` (965 lines),
  `/home/benjamin/.claude/plugins/marketplaces/claude-plugins-official/plugins/code-review/commands/code-review.md`.
- Files read in part: `scripts/slice-series.sh` (function index only),
  `scripts/git-commit-scoped.sh` (header contract), `context/standards/repo-level-declarations.md`
  (`/slice`-relevant sections), `context/standards/git-staging-scope.md` (section index),
  `test-slice-series.sh` (header + bootstrap only).
