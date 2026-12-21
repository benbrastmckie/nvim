# Research Report: Task #909

**Task**: 909 - Reconcile landed slices and milestones when `/slice` starts
**Started**: 2026-12-21T17:00:00Z
**Completed**: 2026-12-21T17:00:23Z
**Effort**: medium (one new subcommand, one STEP 1 call site, one fixture-driven test addition)
**Dependencies**: None
**Sources/Inputs**: Codebase (`agent-system/extensions/git/commands/slice.md`,
`agent-system/extensions/git/scripts/slice-series.sh`,
`agent-system/extensions/git/scripts/tests/test-slice-series.sh`,
`agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`,
`agent-system/extensions/core/scripts/roadmap-integration.sh`,
`agent-system/extensions/core/scripts/state-write.sh`,
`agent-system/extensions/core/scripts/milestone-review-handoff.sh`,
`agent-system/extensions/core/commands/todo.md`,
`agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh`)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The measured defect has two independent causes that the one reconcile pass fixes together:
  (1) `ss_cmd_status`'s content-based `merged=yes` test is only ever applied to the series
  document on the `continue` path (STEP 6, item "A merged marking"), so a squash-landed slice's
  `state` stays `"proposed"`/`"built"` forever if `/slice` is never run again on that same
  in-flight branch; (2) nothing anywhere writes `roadmap_milestones[].review.state = "merged"`,
  so `roadmap-integration.sh`'s render keeps showing a fully-terminal, already-landed milestone
  as `"completed, ready to slice"` and `milestone_maturity_candidate` keeps naming it (it reads
  the authored `progress.status`, which also never gets set to `"closed"` by anything today).
- Recommended fix: add `ss_cmd_reconcile` (subcommand `reconcile`, no document-path argument) to
  `slice-series.sh`, called from `commands/slice.md` STEP 1 before the admission check. It (a)
  globs every `specs/.orchestration/slices/*.json`, keeps only documents whose `work_ref`
  resolves to the current `HEAD`, and marks `merged` any slice for which
  `ss_slice_content_matches_target` is true (the exact same content test `status` already uses);
  (b) for every slice now `merged` whose `id` matches a `roadmap_milestones[]` entry whose
  current declared members are ALL terminal (reusing `milestone_maturity_done_open` from
  `milestone-maturity-lib.sh` — never a fourth independently-derived done-ness rule), writes
  `progress.status = "closed"` and `review.state = "merged"` via `state-write.sh
  --regen-todo` (the existing caller contract that chains `roadmap-integration.sh
  --regenerate` automatically); (c) prints one line per changed slice/milestone, or one line
  stating nothing was stale, and makes **no write at all** when nothing changed (idempotency,
  and no spurious mutex/commit cost on the common no-op invocation).
- `commands/slice.md` STEP 1 commits `specs/state.json` + `specs/ROADMAP.md` together, once,
  only if `git status --porcelain` shows them dirty after the reconcile call — mirroring
  `commands/todo.md`'s Step 6.6.4 pattern exactly. The series documents under
  `specs/.orchestration/slices/` are gitignored (`specs/.gitignore` line 33,
  `**/.orchestration/`), so the per-slice `merged` marking needs no commit of its own.
- A milestone with any current open member is never closed (the "all terminal" test is computed
  against the CURRENT `batches[].task_ids`, not a snapshot), satisfying the "must stay open"
  requirement directly. A related but narrower edge case — a milestone closed by this pass that
  later gains a brand-new open member would stay excluded from `milestone_maturity_candidate`
  forever, since that predicate reads the authored `progress.status` literally — is flagged below
  as an identified, out-of-edit-target gap rather than solved here (see Risks & Mitigations).

## Context & Scope

The task asks for a reconciliation pass that runs first in `commands/slice.md` STEP 1, ahead of
the admission check, on every `/slice` invocation: mark any squash-landed slice `merged` in its
series document, close any milestone whose slice has landed and whose members are all terminal,
regenerate the roadmap, and report what changed (or that nothing was stale). It must never push,
never touch the forge, and commit only the local state/roadmap files it changes. Scope is local
reconciliation only; this report also investigated (per the description's own aside) how to keep
a milestone with open members from ever being treated as already-cut, and reports what the
codebase already guarantees versus what remains a genuine gap.

## Findings

### Codebase Patterns

**Where the merged-marking the fix must generalize already lives.**
`ss_cmd_status` (`slice-series.sh:1815`) runs the per-slice report `/slice` STEP 6 reads, and
computes, for each slice, `merged=yes` purely from content:
```
local merged="no"
if [ -n "$local_commit" ] && ss_slice_content_matches_target "$id" "$local_commit"; then
  merged="yes"
fi
```
`ss_slice_content_matches_target` (`slice-series.sh:1770`) diffs the slice's own declared
`paths` globs between the slice's built commit and the resolved target commit — empty diff means
landed, squash or otherwise. This is the exact "content test `status` already uses for
`merged=yes`" the task description points at reusing.

**Where that test result is currently persisted — and where it is NOT.**
`commands/slice.md` STEP 6, bullet "A merged marking" (line 1501), is the *only* place that
writes the result back into the series document:
```
- **A merged marking**: for each slice `status` reports `merged=yes`, mark its `state` as
  `merged` in the series document (a content test result, so a squash merge is recognised --
  no question needed, this is a factual update).
```
STEP 6 is reached only from the `continue` branch (STEP 2 item 1's in-flight-series detection,
or STEP 2's unambiguous-single-in-flight-series shortcut). A repository that finishes landing a
series and then runs `/slice` again for *unrelated* work (a different target state, a different
milestone grain, or simply after the series document falls out of "in-flight" because every
slice content-matches) never re-enters STEP 6 for that document, so the `state` field is frozen
at whatever it was when landing happened — exactly the measured defect's "all four record
`built`".

**Document mutation convention to reuse.** `ss_cmd_defer` (`slice-series.sh:2135`) is the closest
existing precedent for a read-modify-write over one series document: it loads the document via
`ss_load_document`, transforms with jq into `SS_OUT_DOC`, and writes straight back with
`printf '%s\n' "$SS_OUT_DOC" >"$input_path"` — no git-commit step, because
`specs/.orchestration/` is gitignored (confirmed: `specs/.gitignore:33` lists
`**/.orchestration/`). `ss_cmd_reconcile`'s per-document merged-marking should follow this same
pattern, once per matching document.

**Milestone closed-state vocabulary, already defined by two independent readers.**
- `milestone_maturity_candidate` (`milestone-maturity-lib.sh:227`) excludes any
  `roadmap_milestones[]` entry whose `progress.status == "closed"` from ever being offered as the
  cut candidate. This is the literal, AUTHORED field — never re-derived from member status.
- `roadmap-integration.sh`'s `MS_RENDER_JQ` (line 424) renders a milestone's body line as
  `"completed, ready to slice"` whenever `complete` is true (derived: every current member
  terminal) and leaves the milestone out of the file ENTIRELY only once `review.state == "merged"`
  (line 435: `select((.complete and .review_state == "merged") | not)`). `review.state`'s full
  enum (`roadmap-format.md:175`) is `none`/`prepared`/`in_review`/`changes_requested`/`approved`/
  `merged`.
- **Nothing today writes `review.state = "merged"` for a milestone.** A full search across
  `agent-system/` for `review.state`/`review_state` writers found exactly one writer,
  `milestone-review-handoff.sh`, and it only ever writes `review.state = "prepared"` (line 429,
  via `state-write.sh`'s established call shape — see below). This confirms the description's
  claim verbatim: "no script closes a milestone when its slice lands." The three
  `"completed, ready to slice"` renders and the stale `milestone_maturity_candidate` result in
  the measured defect are both direct, mechanical consequences of this one missing write.

**The exact `state-write.sh` call shape to reuse.** `milestone-review-handoff.sh:428-431`:
```bash
bash "$STATE_WRITE" \
  '(.roadmap_milestones[] | select(.id == $mid)).review = {"state": "prepared", "updated": $today}' \
  --session-id "$session_id" \
  --arg mid "$mid" --arg today "$today"
```
`ss_cmd_reconcile`'s milestone-closing write should follow this identical shape, setting both
`.progress.status = "closed"` and `.review = {"state": "merged", "updated": $today}` in one jq
filter, scoped to `select(.id == $mid)`.

**The roadmap-regeneration caller contract already exists and should not be re-implemented.**
`state-write.sh` (lines ~1248-1267) already chains `roadmap-integration.sh --regenerate`
automatically whenever `--regen-todo` is passed AND `roadmap_milestones` is non-empty — this is
the literal "existing caller contract" the task description names. Passing `--regen-todo` on the
milestone-closing `state-write.sh` call is sufficient; no separate explicit
`roadmap-integration.sh --regenerate` call is needed (unlike `commands/todo.md`'s Step 6.6.3,
which calls it standalone because that caller does not go through `state-write.sh` for its own
edit at all).

**Commit pattern to mirror.** `commands/todo.md` Step 6.6.4 commits the regenerated roadmap only
when something actually changed:
```bash
paths=("$roadmap_path")
...
if [ -n "$(git status --porcelain -- "${paths[@]}")" ]; then
  bash .claude/scripts/git-commit-scoped.sh \
    --message "todo: regenerate roadmap" \
    --session "${session_id}" \
    -- "${paths[@]}"
fi
```
`slice-series.sh` never calls `git-commit-scoped.sh` itself anywhere (confirmed by search; its
only `git commit` is the low-level `git commit-tree` plumbing used to build a slice's own
commit) — every existing git-commit call in this command's lifecycle is made by
`commands/slice.md`, not by the library script. `commands/slice.md` STEP 1 should follow the
same convention: call `slice-series.sh reconcile`, print its output, then — only if
`specs/state.json`/`specs/ROADMAP.md` are now dirty — run `git-commit-scoped.sh` once with a
message such as `slice: reconcile landed milestones` (consistent with this repository's existing
`slice: write plan {series_id}` / `slice: update plan {series_id}` convention for `/slice`-owned
commits).

**Shared "all members terminal" predicate — reuse, do not re-derive.**
`milestone-maturity-lib.sh` exports `MILESTONE_MATURITY_JQ_DEFS` containing
`milestone_maturity_done_open($archive_obj; $active; $terminal)`, with the shared terminal-status
literal `_mml_terminal='["completed","abandoned","expanded"]'`. This single definition already
backs `milestone_maturity_evaluate`'s member-done check (clause 4, line 303),
`roadmap-integration.sh`'s own `derived_complete` computation (line 412), and
`milestone-review-handoff.sh`'s own done-ness test — the comment at `milestone-maturity-lib.sh:500`
is explicit that every consumer reuses this one def "never a fourth independently-derived
done-ness rule." `ss_cmd_reconcile`'s "members are all terminal" test must source
`milestone-maturity-lib.sh` (as `commands/slice.md` STEP 1 already does today for the admission
check) and call this same function, not re-express the `["completed","abandoned","expanded"]`
literal independently.

**Milestone-grain-only scope.** `/slice` supports two grains, `milestone` (default) and `goal`
(`commands/slice.md:166` area). No `review.state`/`progress.status`-closing convention exists for
`primary_goals[]` entries anywhere in the codebase (confirmed by search: zero hits for any
goal-scoped review-state writer or reader). The task description's CHANGE paragraph and DONE WHEN
criteria both speak only of milestones. Recommend scoping the new `reconcile` subcommand's
milestone-closing half to `roadmap_milestones[]` entries only, leaving goal-grain series
reconciliation (merged-marking still applies; closing does not) as an explicit non-goal, noted
in the implementation plan rather than silently extended to goals with an unproven write shape.

### Generated/Derived Companion Surfaces

- `specs/ROADMAP.md` is the one generated companion surface this change's edits touch indirectly:
  it is entirely regenerated by `roadmap-integration.sh --regenerate` from `specs/state.json`,
  with no hand-authored region of its own (confirmed by that script's own header: "render the
  whole file ... every rendered value derives from stored state alone"). The new reconcile pass
  triggers its regeneration through the existing `state-write.sh --regen-todo` chain rather than
  a second, independent generator call — no new coupling is introduced.
- `specs/TODO.md` is also regenerated by the same `--regen-todo` chain (via `generate-todo.sh`)
  as an unavoidable side effect of using that flag; this is the established, already-adopted
  contract for every other `state-write.sh --regen-todo` caller and needs no special handling
  here.
- The series documents under `specs/.orchestration/slices/*.json` are themselves generated/
  mutated artifacts, but are gitignored and therefore outside any commit-scoping concern; no
  companion surface is derived FROM them.

## Recommendations

1. **Add `ss_cmd_reconcile` to `slice-series.sh`**, wired into `ss_main` as a new `reconcile`
   subcommand taking no document-path argument (unlike every existing subcommand). Structure:
   - Glob `specs/.orchestration/slices/*.json` (repo-root-relative, matching the existing
     hardcoded convention in `ss_cmd_next`'s `state_file="specs/state.json"`). Skip, rather than
     abort the whole pass on, any document that fails `ss_load_document` or whose `work_ref`/
     `target` fail to resolve — mirror `ss_cmd_status`'s "report, never refuse on a condition
     `build`/`check` would refuse on" philosophy, since one malformed or abandoned document must
     not block reconciliation of every other one.
   - Resolve the current work ref's commit once (`git rev-parse HEAD` or equivalent), and keep
     only documents whose own `ss_resolve_work_ref_commit` matches it — the "whose work ref is
     the current one" filter the description specifies.
   - For each kept document, for each slice not already `state == "merged"`: resolve its local
     ref's commit and test `ss_slice_content_matches_target`; on a match, rewrite `state` to
     `merged` in that document (same jq-transform-then-`printf`-write pattern as `ss_cmd_defer`)
     and record it for the per-slice report line.
   - Separately, load `specs/state.json`, and for every slice `id` across every document that is
     now (or was already) `merged`, look up a `roadmap_milestones[]` entry with that `id`. Skip
     if none, or if `progress.status` is already `"closed"`. Otherwise test "all current declared
     members terminal" via `milestone_maturity_done_open` (source `milestone-maturity-lib.sh`);
     if true, accumulate it into the state-write batch.
   - If the accumulated milestone-closing set is non-empty, issue ONE `state-write.sh
     --regen-todo` call (batching every milestone's `.progress.status`/`.review` update into a
     single jq filter, the same way a multi-entry `reduce` would, rather than one `state-write.sh`
     call per milestone — avoids N mutex acquisitions for N milestones in one invocation).
   - Print `SLICE <series_id> <id> marked merged` / `MILESTONE <id> closed` lines for everything
     changed; print exactly one `RECONCILE: nothing stale` line (or similar) when nothing changed
     across every document and every milestone. **Perform zero writes** (no document rewrite, no
     `state-write.sh` call) on the all-clean path — this is what makes the second, no-op
     invocation in DONE WHEN cheap and idempotent, and keeps the mutex/commit cost of this
     now-unconditional STEP 1 call at zero for the common case where nothing is stale.

2. **Wire it into `commands/slice.md` STEP 1**, as the very first executable step (ahead of the
   admission-check `source`/`batch_admission_integration_branch` block), unconditionally on
   every invocation:
   ```bash
   bash .claude/scripts/slice-series.sh reconcile
   ```
   Print its output verbatim. Immediately after, check
   `git status --porcelain -- specs/state.json specs/ROADMAP.md`; if non-empty, run
   `git-commit-scoped.sh --message "slice: reconcile landed milestones" --session "$session_id"
   -- specs/state.json specs/ROADMAP.md` (mirroring `commands/todo.md` Step 6.6.4's
   only-commit-if-dirty guard exactly). This keeps the admission check — and every refusal path
   that follows it — reading an already-reconciled `state.json`, so `milestone_maturity_candidate`
   can never again return an id whose slice has already landed and whose members are all done.

3. **Add fixture-driven cases to `tests/test-slice-series.sh`** covering the three DONE WHEN
   scenarios: (a) a series whose slice content is on the target gets marked `merged` and its
   fully-terminal milestone gets closed, with `specs/ROADMAP.md` regenerated and no longer
   showing it; (b) a second `reconcile` invocation against the same fixture prints the
   nothing-stale line and leaves both files untouched (verifiable via `git status --porcelain` or
   an unchanged mtime/hash); (c) a milestone with one open member stays open (`progress.status`
   unchanged, render unchanged) even though its slice content-matches the target. This requires
   extending `install_scripts`/adding a sibling `install_reconcile_scripts` helper (mirroring
   `install_sct_script`'s pattern) that additionally copies `state-write.sh`,
   `roadmap-integration.sh`, `generate-todo.sh`, and `task-lock.sh` from
   `agent-system/extensions/core/scripts/` into the sandbox's `.claude/scripts/` — none of these
   are installed by the existing `install_scripts` (confirmed by reading it: only
   `deploy-root-guard.sh` and `slice-series.sh` itself are copied, plus the shared `lib/`
   directory, which already contains `milestone-maturity-lib.sh` and every lib dependency
   `state-write.sh`/`roadmap-integration.sh`/`generate-todo.sh` themselves `source`). The
   existing `install_milestone_fixture` helper (used by the body-generation tests) is a usable
   template for seeding `specs/state.json`'s `roadmap_milestones`/`active_projects`/
   `specs/archive/state.json` for these new cases, extended to also seed a `review` field and to
   cover the open-member variant.

4. **Scope the milestone-closing half to `roadmap_milestones[]` only**, not `primary_goals[]` —
   no goal-level `review.state`/`progress.status`-closing convention exists anywhere in the
   codebase today, and the task's own CHANGE/DONE WHEN text names only milestones. Document this
   as an explicit non-goal in the plan rather than inventing an unproven goal-closing write
   shape under this dispatch's edit targets.

## Decisions

- The milestone-closing write sets BOTH `progress.status = "closed"` and
  `review = {"state": "merged", "updated": <date>}` in one `state-write.sh` call, matching the
  two closed-value readers found (`milestone_maturity_candidate` reads `progress.status`;
  `roadmap-integration.sh`'s file-exit test reads `review.state`) — setting only one of the two
  would leave the other reader's stale behavior (the description names both symptoms: stale
  `ready to slice` rendering AND stale `milestone_maturity_candidate` results).
- Roadmap regeneration is triggered via `state-write.sh --regen-todo` rather than a second,
  explicit `roadmap-integration.sh --regenerate` call, because that flag is the literal existing
  caller contract named in the task description and already used this way by every other
  `state-write.sh` caller that needs the roadmap kept current.
- The git commit for `specs/state.json`/`specs/ROADMAP.md` belongs in `commands/slice.md` (STEP
  1), not inside `slice-series.sh`, matching the established division of responsibility in this
  codebase: library scripts under `scripts/` never call `git-commit-scoped.sh` themselves;
  command files own every git-commit call in this command's lifecycle.
- The per-slice `merged` marking inside a series document needs no commit of its own, because
  `specs/.orchestration/` is gitignored.
- Goal-grain closing is explicitly out of scope for the milestone-closing half of this change.

## Risks & Mitigations

- **Risk**: making `ss_cmd_reconcile` unconditional on every `/slice` invocation could add mutex
  contention or noise commits even when nothing is stale. **Mitigation**: the subcommand must
  perform zero document rewrites and zero `state-write.sh` calls on the all-clean path (see
  Recommendation 1's last bullet), and STEP 1's commit is itself gated on `git status --porcelain`
  being non-empty — both paths degrade to "read, print, do nothing" when there is nothing to
  reconcile.
- **Risk**: a malformed or stale series document (e.g., one left over from an abandoned series,
  or one whose `work_ref`/`target` no longer resolve) could abort the whole reconcile pass for
  every other document if handled with `ss_refuse`-style hard failure. **Mitigation**: per-
  document degrade-and-skip, following `ss_cmd_status`'s existing never-refuse-on-report
  philosophy, rather than a shared early exit.
- **Risk (identified, not solved by this dispatch's edit targets)**: once this pass sets
  `progress.status = "closed"` for a milestone, a LATER edit (by `roadmap-agent`/`/roadmap`) that
  adds a brand-new open member to that same milestone id would leave it permanently excluded from
  `milestone_maturity_candidate` — which reads the authored `progress.status` literally and is
  never re-derived — even though `roadmap-integration.sh`'s render would correctly treat it as
  open again (its own completeness test is derived from current members, not the authored
  field). This is a genuine asymmetry between an authored closed flag and a derived-open render,
  but it is orthogonal to the measured defect (which is about a *never-closing* milestone, not a
  *reopened-after-closing* one) and outside this dispatch's declared edit targets
  (`commands/slice.md`, `scripts/slice-series.sh`, `tests/test-slice-series.sh`). The
  reconciliation pass this report recommends never closes a milestone that currently has an open
  member, which is the concrete, testable guarantee DONE WHEN asks for; the reopen-after-closing
  case is recorded as a follow-up research item (also logged via `issue-record.sh` against this
  task) rather than addressed here. A future fix would most naturally live in
  `roadmap-agent`/`/roadmap` (re-derive `progress.status` from current members whenever it adds a
  task to an existing milestone's batches) rather than in `/slice`'s own reconcile pass, which has
  no reason to run except at `/slice` invocation time.

## Context Extension Recommendations

- **Topic**: the `state-write.sh --regen-todo` roadmap-chaining contract.
- **Gap**: this mechanism (lines ~1248-1267 of `state-write.sh`) is documented only in an inline
  comment inside the script itself; no `context/standards/` or `context/patterns/` file names it
  as "the existing caller contract" a new `state-write.sh` consumer should reach for before
  writing its own explicit `roadmap-integration.sh --regenerate` call.
- **Recommendation**: add a short cross-reference (or a dedicated subsection) to
  `context/standards/git-staging-scope.md` or `context/reference/state-management-schema.md`
  naming `--regen-todo`'s roadmap-chaining behavior explicitly, so a future task researching "how
  do I make my `state-write.sh` edit also regenerate the roadmap" finds it without re-reading the
  script's own source.

## Appendix

### Search queries used

- `grep -rn "ss_cmd_\|ss_main\|function " slice-series.sh` — subcommand inventory
- `grep -n "merged\|STEP 6\|STEP 1" commands/slice.md` — merged-marking and admission call sites
- `grep -rn "review.state\|review_state" agent-system/` — every reader/writer of the milestone
  review-state field
- `grep -n "milestone_maturity_candidate\|progress.status\|closed" milestone-maturity-lib.sh`
- `grep -n "roadmap-integration.sh\|generate-roadmap" agent-system/extensions/*/{commands,scripts}/*`
  — every caller of the roadmap generator, to find the existing chaining contract
- `grep -n "install_scripts\|state-write.sh\|roadmap-integration.sh" test-milestone-review-handoff.sh`
  — sandbox dependency-installation precedent for the new test fixtures

### References

- `agent-system/extensions/git/commands/slice.md` (STEP 1 admission check: lines 76-260; STEP 6
  continue step and merged marking: lines 1339-1560)
- `agent-system/extensions/git/scripts/slice-series.sh` (`ss_cmd_status`: 1815; `ss_cmd_defer`:
  2135; `ss_slice_content_matches_target`: 1770; `ss_main` dispatch: 2160)
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` (`milestone_maturity_candidate`:
  227; `milestone_maturity_evaluate`: 237; `milestone_maturity_done_open`/`MILESTONE_MATURITY_JQ_DEFS`:
  193-208)
- `agent-system/extensions/core/scripts/roadmap-integration.sh` (`MS_RENDER_JQ`: 232-432, closed-
  milestone file-exit test at line 435)
- `agent-system/extensions/core/scripts/state-write.sh` (`--regen-todo` roadmap-chaining: lines
  ~1248-1267)
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` (the one existing
  `review.state` writer, as a call-shape precedent: lines 428-443)
- `agent-system/extensions/core/commands/todo.md` (Step 6.6.3/6.6.4, the only-commit-if-dirty
  roadmap-regeneration precedent: lines 937-955)
- `specs/.gitignore` (line 33: `**/.orchestration/` — why series documents need no commit)
