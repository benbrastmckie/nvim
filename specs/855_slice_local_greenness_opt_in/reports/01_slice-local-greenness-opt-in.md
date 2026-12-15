# Research Report: Task #855

**Task**: 855 - slice_local_greenness_opt_in
**Started**: 2026-12-15T06:33:00Z
**Completed**: 2026-12-15T07:10:00Z
**Effort**: ~3-5 hours (prose-only command edit, one test-file extension, one doc-contract edit, redeploy)
**Dependencies**: None blocking. Shares the git extension's `commands/slice.md` /
`scripts/tests/test-slice-series.sh` territory with no other task's declared `file_scope` in
this cycle's Territory block (checked: 850/854/852/853/847/846 touch disjoint files).
**Sources/Inputs**: Codebase (`agent-system/extensions/git/commands/slice.md`,
`agent-system/extensions/git/scripts/slice-greenness.sh`,
`agent-system/extensions/git/scripts/tests/test-slice-greenness.sh`,
`agent-system/extensions/git/scripts/tests/test-slice-series.sh`,
`agent-system/extensions/git/context/contracts/slice-greenness-check.md`), the archived
completed record for the task that added STEP 3/STEP 4's greenness reporting.
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The two call sites are confirmed exactly as the dispatch names them: `commands/slice.md` STEP
  5 item 4 (`bash .claude/scripts/slice-greenness.sh check --only <id> ...`, run unconditionally
  right after every `build --only` and before the always-printed `/please push` line) and STEP
  6's "Per-slice greenness" bullet (one unconditional `slice-greenness.sh check` over the whole
  series, in the continue step). Both are prose instructions inside `commands/slice.md`, not
  code in `slice-greenness.sh` itself — `slice-greenness.sh` needs **no change**; only the
  command's own decision to call it does.
- The existing `--plan` / `--skip-review` argument-parsing convention (a documented paragraph
  before STEP 1 that strips a flag token "as its own word" from the invocation's free text) is
  the one and only parsing shape to extend. A third stripped token composes the same way.
- A real, independent gap surfaced during this research: `commands/slice.md`'s own
  `allowed-tools` frontmatter line does **not** currently grant
  `Bash(.claude/scripts/slice-greenness.sh:*)` at all, even though STEP 5 and STEP 6 call it
  today. This is pre-existing and outside this task's described scope, but the opt-in flag's
  path through STEP 5/STEP 6 is the same call this frontmatter gap already affects — the
  implementation should add the grant alongside the opt-in work rather than leave a flag whose
  "on" path cannot actually run without a tool-permission prompt.
- STEP 3's greenness-verifiability line (the proposal-time, pre-build statement) needs new
  wording only in its third branch (`closing_gate` declared) — the first two branches already
  state "no greenness claim" and need no change. Today's third-branch text unconditionally
  promises "post-build confirmation WILL run at STEP 5/STEP 6"; under the new default that
  promise is false, so the branch must itself fork on whether this invocation carries the new
  flag.
- `context/contracts/slice-greenness-check.md`'s "Integration Points" section states, as settled
  fact, that STEP 5 and STEP 6 run the check unconditionally — this goes stale the moment the
  default changes and should be updated in the same task, even though the dispatch's own SCOPE
  list does not name this file explicitly (see Context Extension Recommendations).

## Context & Scope

Researched: where `/slice`'s two unconditional `slice-greenness.sh check` call sites live, what
textual/control-flow shape governs them today, how the existing `--plan`/`--skip-review`
argument-parsing convention works so a third flag can reuse it without inventing a second
parsing shape, what STEP 3's three-state greenness-verifiability block says today and which
branch(es) need new text, what the one adjacent completed record (task 756, archived) did and
did not touch, and what the existing test suite (`test-slice-greenness.sh`) currently covers so
the new DONE-WHEN test obligations can be scoped accurately.

Out of scope (per the dispatch): removing or redesigning `slice-greenness.sh` itself; STEP 4's
predicted-gate forecast block (`slice-gate-forecast.sh`), which stays exactly as-is; anything in
the consuming repository (`sf1-engine`) that motivated this demotion — nothing there is
re-verified or touched here.

## Findings

### Codebase Patterns

**The two call sites, verbatim locations** (`agent-system/extensions/git/commands/slice.md`):

- STEP 5, item 4 (lines ~901-919): immediately after a successful `build --only <id>` and
  *before* item 5's always-printed `/please push ...` line, runs
  `slice-greenness.sh check --only <id> <series-path>` unconditionally and prints one of three
  named outcomes (clean / new-regression-or-undeclared-dependency / skipped-no-command-exit-20).
  The verdict is explicitly "printed, never gating" — the push line prints regardless.
- STEP 6 (lines ~1096-1107), the "Per-slice greenness" bullet inside the continue step: runs
  ONE `slice-greenness.sh check <series-path>` (no `--only`) over the whole series, "only when
  at least one slice in this series has a current, built `commit`" — this existing guard is a
  *readiness* gate (nothing to check yet), not an opt-in gate, and must stay independent of the
  new flag (i.e. the new flag governs whether the bullet's body ever runs at all; the existing
  built-commit guard still governs whether, having decided to run it, there is anything to call
  against).

**The argument-parsing convention** (lines 65-70, "Argument parsing (before STEP 1)"): a single
paragraph that, in order, (1) checks for a `--plan` token "as its own word" and strips it if
present, (2) checks for a `--skip-review` token the same way and strips it, (3) treats whatever
free text remains as the optional steering description for STEP 2. `argument-hint` in the
frontmatter (line 3) lists both flags in order:
`"[--plan] [--skip-review] [free-text description of what to slice]"`. A third flag extends this
paragraph with one more strip step (same "as its own word" mechanics, same ordering position —
after `--skip-review`, before the free-text fallback) and extends the `argument-hint` string
with one more bracketed token. This is exactly the shape the task's SCOPE item 2 requires
("follow the argument-parsing convention already stated ... Do not introduce a second parsing
shape") and the shape `test-slice-series.sh`'s own existing static assertion
(`arg_parsing_paragraph="$(grep -n -- '--skip-review.*invocation; strip that token too' "$CMD")"`,
~line 2049) already checks for `--skip-review`'s own addition — the same assertion shape will
need a sibling for the new flag, most naturally added to `test-slice-greenness.sh` per the
dispatch's own DONE WHEN wording (see Generated/Derived Companion Surfaces below for which file
actually owns this).

**STEP 3's three-state block** (lines 368-408): prints a `bar` line (unrelated), then exactly
one of three mutually exclusive branches selected by `(greenness_closing_gate,
greenness_project_gates_count)`:
1. Neither declared -> `UNVERIFIABLE` (verbatim-shared text with STEP 5's own skipped report).
2. `project_gates` present, `closing_gate` absent -> states no post-build confirmation will run
   (this is already honest and unaffected by the new flag — no `closing_gate` means STEP 5/STEP
   6 would hit exit-20 either way).
3. `closing_gate` present -> **this is the branch that needs new text**. Today: "post-build
   confirmation WILL run at STEP 5/STEP 6 (today's behavior, unchanged)". Under the new default
   this is no longer unconditionally true — it is true only when the invocation carries the new
   opt-in flag. This branch must fork into two renderings keyed on the flag, e.g.:
   - **flag present**: keep today's text (byte-identical is simplest, and matches DONE WHEN's
     "reproduces today's behaviour exactly").
   - **flag absent (the new default)**: a new sentence stating explicitly that no local verdict
     will be taken this invocation and that CI is the authority — this is the literal text the
     dispatch's SCOPE item 3 requires ("that line must state explicitly that NO local verdict
     was taken and that CI is the authority"). "Silence must never read as green" (SCOPE item 3)
     rules out simply omitting the branch's text when the flag is absent.

**The exit-20 skipped-no-command report must stay reachable and unchanged** whenever the flag
*is* passed but `closing_gate` is undeclared — this is already how `sg_cmd_check` behaves inside
`slice-greenness.sh` (exits 20 before ever materializing a worktree, per
`slice-greenness.sh:498-503`); nothing in that script needs to change for this invariant to
hold. The command-level change only decides *whether the call happens at all*, never how the
script itself behaves once called.

**`slice-greenness.sh` needs zero code changes.** Its own header already documents it as a
facility the caller opts into per invocation (there is no persistent on/off state inside the
script — every invocation is explicit, driven entirely by whatever `commands/slice.md` decides
to call). The demotion is entirely a `commands/slice.md` prose/control-flow change: when to
call, and what to print when not calling.

**Allowed-tools gap** (frontmatter line 3 of `commands/slice.md`): the current grant list is
`Bash(git:*), Bash(gh:*), Bash(glab:*), Bash(.claude/scripts/slice-series.sh:*),
Bash(.claude/scripts/slice-gate-forecast.sh:*), Bash(.claude/scripts/state-write.sh:*),
Bash(.claude/scripts/manage-topics.sh:*), Bash(.claude/scripts/audit-task-proposals.sh:*),
Bash(.claude/scripts/git-commit-scoped.sh:*), AskUserQuestion, Read, Write, Edit, Glob` — this
list has no entry for `.claude/scripts/slice-greenness.sh`, despite STEP 5 and STEP 6 already
calling it today. This predates this task (confirmed: no other open task's territory touches
this file) and is independent of the opt-in flag's own correctness, but the opt-in path's "on"
branch is the identical call that this gap already affects; leaving it unaddressed means the
newly-named opt-in flag's "run the check" branch is no more or less broken than today, but
fixing the grant is a one-line, obviously-in-scope companion fix worth doing in the same pass
(it touches the same frontmatter line the new flag's `argument-hint` edit already touches).

### External Resources

Not applicable — this is a pure in-repo prose/control-flow change to one command file, one
script's call sites (never the script itself), one test file, and one context-contract doc; no
external library, API, or documentation applies.

### Generated/Derived Companion Surfaces

- `.claude/commands/slice.md` (the deployed copy) is regenerated wholesale by
  `deploy-headless.sh` from the source-store `agent-system/extensions/git/commands/slice.md` —
  no hand-authored region to preserve; edit only the source-store copy, then redeploy, per
  `rules/source-store-deploy-boundary.md` and this dispatch's own Description preamble.
- `.claude/scripts/tests/test-slice-greenness.sh` (deployed) is likewise a flattened copy of the
  source-store original (`agent-system/extensions/git/scripts/tests/test-slice-greenness.sh`);
  same boundary, same remedy.
- `context/contracts/slice-greenness-check.md`'s "Integration Points" section is a **prose
  description of command behavior**, not a generator output, but it is a derived-in-spirit
  surface: it currently states, as settled fact, "STEP 5 ... runs `slice-greenness.sh check
  --only <id>` for the slice just built and prints its outcome" and "STEP 6 ... runs ONE
  `slice-greenness.sh check` over the whole series" with no mention of conditionality. Once STEP
  5/STEP 6 become flag-gated, this paragraph is simply false for the default (no-flag)
  invocation. No automated generator owns this drift — it is a hand-maintained contract doc that
  will go stale exactly as described unless edited in the same task. No column or region of it
  is machine-regenerated, so the entire "Integration Points" section's two sentences describing
  STEP 5/STEP 6 need manual revision alongside the command file.
- `agent-system/extensions/git/README.md` and `index-entries.json`'s summary line for
  `slice-greenness-check.md` were checked and contain only a file-inventory/topic-summary
  listing, no default-behavior claim that would go stale — no edit needed there.

## Recommendations

1. **Flag name**: recommend `--local-greenness`, matching this task's own directory slug
   (`slice_local_greenness_opt_in`) and reading naturally in the `argument-hint` line:
   `"[--plan] [--skip-review] [--local-greenness] [free-text description of what to slice]"`.
   (Any clear, unambiguous name the planner prefers is acceptable; this is the one concrete
   suggestion worth recording so the plan does not need to re-derive it from scratch.)
2. **Extend the argument-parsing paragraph** (lines 65-70) with one more strip step for the new
   flag, positioned after `--skip-review`'s strip and before the "whatever free text remains"
   sentence — mirroring `--skip-review`'s own addition exactly (same "as its own word" mechanics,
   same composition guarantee with the other two flags).
3. **STEP 3, third branch only**: fork the `closing_gate`-present branch's printed text on
   whether the new flag was stripped this invocation. Flag present: keep today's text verbatim.
   Flag absent (new default): new text stating plainly that no local verdict will be taken this
   invocation and that CI is the authority for this slice/series — reusing the "verbatim-shared"
   convention this block already uses elsewhere (the first branch already reuses STEP 5's own
   skipped-report phrase verbatim) so the proposal-time and post-build-time statements read as
   one fact, not two.
4. **STEP 5 item 4**: wrap the existing unconditional `slice-greenness.sh check --only <id> ...`
   call (and its three-outcome printing) in a condition on the new flag. On the new default
   (flag absent): print one explicit not-measured line instead of calling the script at all —
   e.g. naming that no worktree capture ran and that CI is authoritative for this slice — and
   skip straight to item 5's always-printed `/please push` line, which is unaffected either way.
5. **STEP 6's "Per-slice greenness" bullet**: same gating. When the flag is absent, replace the
   whole-series call with one explicit not-measured line (parallel phrasing to item 4's, scoped
   to "this series" rather than one slice) and omit the per-slice capture entirely — never a
   `git worktree add` originating from this bullet on the default path. The bullet's existing
   "only when at least one slice has a current, built commit" guard stays as an independent,
   unconditional precondition on top of the new flag gate (both must hold for the call to run).
6. **Fix the `allowed-tools` frontmatter gap** in the same pass: add
   `Bash(.claude/scripts/slice-greenness.sh:*)` to the grant list on line 3, alongside the
   `argument-hint` edit for the new flag. This is a pre-existing, independently-reachable defect
   (confirmed not owned by any other task's declared territory this cycle) that happens to sit
   on the exact line this task already needs to touch.
7. **Update `context/contracts/slice-greenness-check.md`'s "Integration Points" section** to
   state the new conditional behavior (flag required; default prints a not-measured statement
   instead) rather than leaving it asserting unconditional execution. This file is not named in
   the dispatch's SCOPE list, so flag it to the planner as an adjacent doc-consistency item
   rather than assuming it is silently in scope — see Context Extension Recommendations.
8. **Test additions to `scripts/tests/test-slice-greenness.sh`** (named explicitly by this
   dispatch's DONE WHEN, not `test-slice-series.sh`, even though the latter is where prior
   static assertions over `commands/slice.md` text currently live — e.g. the `--skip-review`
   argument-hint/argument-parsing-paragraph check at line ~2049, and the forge-body-path /
   `create prep task` / STEP 2.5-heading-ordering static checks). Concretely, add:
   - A `CMD="$(common_test_resolve_subject "commands/slice.md" ...)"` resolution mirroring
     `test-slice-series.sh`'s own existing `CMD` setup (that script currently has none).
   - A static assertion that the new flag is named in the `argument-hint` line **and** in the
     argument-parsing paragraph (same two-part check shape as the existing `--skip-review`
     assertion).
   - A static assertion that STEP 5 item 4's `slice-greenness.sh check --only` call site and
     STEP 6's whole-series call site are each reachable only through text that names the new
     flag (e.g. grep for the flag token appearing in the same step block as each call site, or
     for an explicit not-measured sentence appearing in each step block) — this is the
     mechanical proxy for "the default path takes no capture" that a markdown-prose command can
     be tested for, since there is no executable control flow to drive directly.
   - A static assertion that the exit-20 skipped-no-command phrase (or its STEP 3 verbatim-
     shared counterpart) still appears unchanged, so a future edit cannot silently drop the
     "never let absence read as green" guarantee.
   This keeps the existing `slice-greenness.sh` CLI/classification test cases (usage refusals,
   memoization, three-way classification, the exit-code-table cross-check at the file's tail)
   completely untouched — none of them exercise `commands/slice.md` at all today, and none of
   this task's changes alter `slice-greenness.sh`'s own behavior once called.
9. **Redeploy and verify**: run `deploy-headless.sh` after the source-store edits, then
   `verify-deploy.sh` (per DONE WHEN item 4) to confirm the deployed `.claude/commands/slice.md`
   and `.claude/scripts/tests/test-slice-greenness.sh` match their source-store originals with
   no drift.

## Decisions

- `slice-greenness.sh` itself is out of scope for code changes — confirmed by reading its full
  source; every three-state/exit-code/memoization behavior the task's DONE WHEN references
  ("exit-20 skipped-no-command reporting", "the opt-in path behaves as before") already exists
  there unconditionally and needs no modification, only gated invocation from the command file.
- `slice-gate-forecast.sh` and STEP 4's forecast block are confirmed untouched, per the
  dispatch's own instruction and independently verified by reading STEP 4 in full — no reference
  to the new flag belongs anywhere in STEP 4.
- The new flag's name is a recommendation (`--local-greenness`), not a hard requirement — nothing
  else in this research depends on the exact string chosen, only on it being a single
  `--`-prefixed token stripped by the same mechanism as `--plan`/`--skip-review`.

## Risks & Mitigations

- **Risk**: STEP 3's fork could accidentally change the first two branches' text (which do not
  need new wording) if the edit is made broadly rather than surgically to the third branch only.
  **Mitigation**: the plan should scope the STEP 3 edit to the third (`closing_gate`-present)
  branch's printed block alone; the other two branches are already correct under the new default
  and must be left byte-identical.
- **Risk**: gating STEP 6's bullet on the flag could be conflated with its existing, unrelated
  "only when at least one slice has a current, built commit" guard, accidentally collapsing two
  independent conditions into one and changing behavior for a flag-absent invocation with built
  slices (which should still print the not-measured line, not silently omit the whole bullet).
  **Mitigation**: keep the two guards explicitly separate in the implementation — one printed
  not-measured line per bullet, even when the built-commit precondition alone would have kept
  the bullet silent before this task.
- **Risk**: leaving the `allowed-tools` gap unfixed means even the new opt-in ("on") path cannot
  actually run `slice-greenness.sh` without an interactive tool-permission prompt, which could be
  mistaken during verification for a behavioral regression introduced by this task rather than a
  pre-existing gap. **Mitigation**: fix the grant in the same pass (Recommendation 6) so the
  opt-in path is verifiably equivalent to "today's behavior" as DONE WHEN item 2 requires.
- **Risk**: `context/contracts/slice-greenness-check.md` going stale is a documentation-accuracy
  risk, not a functional one, but it directly contradicts the new default if left unedited.
  **Mitigation**: treat Recommendation 7 as a real line item even though it is not named in the
  dispatch's SCOPE list, flagged explicitly to the planner rather than silently expanded or
  silently dropped.

## Context Extension Recommendations

- **Topic**: whether a hand-maintained `context/contracts/*.md` doc describing a command's
  runtime behavior is considered "landing" scope for a task that changes that behavior, when the
  dispatch's own SCOPE list does not name the doc.
- **Gap**: no existing standard states whether such contract docs are implicitly in scope for a
  behavior-changing task, or require an explicit mention to be touched. This task is the second
  observed instance (after task 756, which added STEP 3/STEP 4 without ever touching this same
  contract doc's Integration Points section, which already slightly pre-dates that addition) of
  a command-behavior change not co-updating this adjacent doc.
- **Recommendation**: no new context file is proposed here — this is flagged as an observation
  for the planner to make an explicit in/out-of-scope call (Recommendation 7 above), not as a
  standing policy gap worth its own documentation.

## Appendix

- Searches performed: `grep -n "^### STEP" commands/slice.md`; full reads of STEP 3, STEP 4,
  STEP 5, STEP 6 in `agent-system/extensions/git/commands/slice.md`; full read of
  `agent-system/extensions/git/scripts/slice-greenness.sh`; targeted reads of
  `agent-system/extensions/git/scripts/tests/test-slice-greenness.sh` (header/tail) and
  `agent-system/extensions/git/scripts/tests/test-slice-series.sh` (grep for
  `slice.md`/`DONE WHEN`/`--skip-review`/`--plan` static-assertion lines); full read of
  `agent-system/extensions/git/context/contracts/slice-greenness-check.md`; full read of the
  archived task-756 implementation summary; grep across `agent-system/extensions/git/` for other
  references to `slice-greenness`/`greenness` (README.md, manifest.json, index-entries.json) to
  confirm no other stale-behavior claim exists outside the files already named above.
- References: `agent-system/extensions/git/commands/slice.md`,
  `agent-system/extensions/git/scripts/slice-greenness.sh`,
  `agent-system/extensions/git/scripts/tests/test-slice-greenness.sh`,
  `agent-system/extensions/git/scripts/tests/test-slice-series.sh`,
  `agent-system/extensions/git/context/contracts/slice-greenness-check.md`,
  `specs/archive/756_slice_greenness_anticipated_at_proposal/summaries/01_slice-greenness-at-proposal-summary.md`.
