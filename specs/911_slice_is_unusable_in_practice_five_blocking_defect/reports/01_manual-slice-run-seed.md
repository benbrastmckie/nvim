# Seed Report: Task #911

**Task**: 911 - /slice is unusable in practice: five blocking defects measured in one session
**Started**: 2026-12-21
**Completed**: 2026-12-21
**Kind**: seed, written before research from a manual run; it supplements the research report
and does not replace it
**Dependencies**: None
**Sources/Inputs**:
- A manual run of the same series the task measured: `lean-agents`, `integration/work` ->
  `main`, the `work-to-main` plan (`.slice-plans/work-to-main.json`), 2026-12-21
- Codebase: `agent-system/extensions/git/commands/slice.md`,
  `agent-system/extensions/git/scripts/slice-series.sh`,
  `agent-system/extensions/git/hooks/please-grant.sh`,
  `agent-system/extensions/core/hooks/guard-git-push.sh`,
  `agent-system/extensions/core/hooks/guard-gh-write.sh`,
  `agent-system/extensions/core/rules/pr-prohibition.md`
**Artifacts**: this report

## Executive Summary

- The series `/slice` could not land was landed by hand in one pass: 10 slices, 253 paths, one
  commit per slice on the target, zero conflicts, one push of the target at the end, and no
  slice branch ever pushed. The whole cut took a handful of git commands in a scratch worktree.
- The five defects in the task description are real, but fixing all five still leaves
  `/slice` a one-slice-per-invocation command: ten invocations, ten approvals and ten typed
  push lines for ten slices. The manual run worked because its unit of work was the whole
  series. That is the missing requirement, and the operator has stated it directly: the command
  must cut **every slice that is ready** in one run, not the next one.
- Two modes are wanted, each with **one approval while running**:
  `--stack` (local slice branches, landed on the local target, nothing pushed by the command)
  and `--pr` (every ready slice branch pushed and its request opened).
- `--stack` needs no new grant: the command pushes nothing. `--pr` needs one: the push guard
  admits a push only on a grant minted by `please-grant.sh`, and that hook mints for three typed
  prefixes only (`/please`, `/tag`, `/pr`), so N slice pushes cost N typed lines today.
- Three techniques from the manual run are not in the task description and each removed a
  failure the task lists or would have met next: cutting from a **pinned** work commit, holding
  in-progress work back **by commit** rather than by whole path, and one **tree-preserving
  merge-up** per series.

## What the manual run did

Starting state: `main` = `origin/main` = the already-landed `tooling` slice; `integration/work`
169 commits ahead, 257 paths different, a second session committing to it during the run (the
tip moved twice and an untracked file appeared), one task in progress whose commits were
interleaved at the tip.

1. **Found the last coherent commit.** Every commit after `b6cf96e` belonged to the in-progress
   task, to one finished task (6 files, disjoint from the in-progress task's 30), or to the
   slice plan itself. `b6cf96e` was also the plan's own recorded `work_ref.commit`.
2. **Classified the difference `main..b6cf96e` by path** into the plan's nine remaining slices
   (253 paths; one scratch file fell outside and was held back, as the plan's `not_landing`
   already said).
3. **Ordered the slices by dependency**, not by plan order: the plan listed the book modules
   before the model they import. Order used: model, book modules, shared template, book
   metadata, stack metadata, manual, convention record, foundation records, remaining records.
4. **Built in a scratch worktree on the target**, never touching the live checkout. Per slice:
   branch `slice/<series>/<id>` from the current local target, take the slice's paths from the
   pinned commit (`git checkout <commit> --pathspec-from-file`, `git rm` for deletions), one
   commit titled with the slice title, fast-forward the local target onto it.
5. **Added a tenth slice** for the finished task that sat above the pin: its six paths taken
   from the tip.
6. **Verified by tree equality**, the one check that proves the partition: the paths still
   different between the target and the work ref were exactly the in-progress task's 30 files
   plus the plan file, and before the tenth slice the target's tree equalled the pinned commit's
   tree. Then ran the repository's own cheap gates on the final tree.
7. **The operator pushed the target once.** Because each slice branch was one commit on the
   previous, every branch was an ancestor of the pushed target and `git branch -d` removed all
   of them with no force.
8. **One merge-up**: a merge of the target into the work ref whose tree is the work ref's own
   tree (`git commit-tree <work>^{tree} -p <work> -p <target>`, then a guarded `update-ref`).
   The live checkout and index did not change. A plain merge of the same two commits conflicted
   on 15 files.

## Findings

### F1. The unit of work must be the series: all ready, not next

`slice.md` STEP 5 selects with `slice-series.sh next` and builds with `build --only <id>`, then
stops with one typed push line; STEP 6 repeats that on the next invocation. Squash mode adds a
rule that makes batching impossible even in principle: `build` refuses a slice whose dependency
has not landed on the target (the `landing_mode` field's own header in `slice-series.sh`), so a
dependent cannot be built until its predecessor has been pushed.

The manual run stacked instead: slice k is one commit on slice k-1's commit, the first on the
target's tip. Pr mode already has this primitive (`base_slice`, `base_commit`); squash mode
forbids it. With stacking allowed locally, nothing forces a push between slices.

Defect 1 in the task is the admission-side face of the same thing: one candidate is resolved and
the drafter stops at the first refusal. The required behaviour is to evaluate every candidate,
cut all that are ready, and list the rest with their reasons without blocking.

### F2. `--stack`: no slice branch pushed, nothing pushed by the command

The manual run needed no grant and broke no clause of `rules/pr-prohibition.md`, because the
agent pushed nothing: slice branches were local, the target was advanced locally, and the one
push was the operator's. The same shape for the command:

- every ready slice built as a local branch, stacked in dependency order;
- the local target fast-forwarded to the last slice's commit (refuse if it is not a
  fast-forward, or if the target branch is checked out in some worktree, where a bare ref move
  would desynchronise that checkout);
- the run ends with **one** printed push line for the target, for the whole series, in place of
  today's one `slice/<series>/<id>:<target>` line per slice;
- the single approval is the proposal approval already in STEP 4.

The flag is `--squash` today; the operator's name for this mode is `--stack`.

A later `/slice` should finish the job the operator had to ask for by hand: once the remote
target contains a slice's commit, mark it `merged` and delete its local branch (`-d`, which
succeeds exactly when the branch is contained).

### F3. `--pr`: N pushes under one approval needs a series-scoped mint

`guard-git-push.sh` allows a push only against a live grant; `please-grant.sh` is the sole mint
path and fires only on a prompt the user typed, anchored at the start, for three prefixes. An
`AskUserQuestion` answer mints nothing, so the approval given while the command runs cannot by
itself authorise a push. `gh pr create` is not hook-guarded; it is governed by the rule text,
which already reserves it to the user-invoked `/slice`.

The typed `/slice --pr` prompt is therefore the only tamper-resistant consent available to the
run. Precedent exists in the same hook: `/tag` and `/pr` mint "from repo state at prompt time, no
free-text parsing", `/tag` with a wildcard ref (`refs/tags/*`). The matching shape for `/slice
--pr` is a grant bounded to non-force pushes of `refs/heads/slice/<series_id>/*` to the target's
remote. Open points for research:

- single-use is the store's present model; a series needs up to one use per slice, so either a
  counted grant or one grant per planned slice;
- `PG_EXPIRY_WINDOW` is 600 seconds, measured from the prompt, and a run with a review pass and
  a proposal approval can exceed it;
- the mint precedes the in-run approval, so the bound on what the grant can reach (slice
  namespace only, never the target, never force) is what keeps an unapproved run harmless;
- `rules/pr-prohibition.md` section 3's scoped-exception text and the hook's own "exactly three
  prefixes" header both need to name the new source.

Pushing every ready slice at once makes a visible stack of requests whenever slices depend on
one another (`base_slice` chains). `slice.md`'s "The visible stack and re-derive, never rebase"
section and STEP 7's retarget arm already describe that cost; independent slices all base on the
target and carry none of it.

### F4. Cut from a pinned commit

`ss_resolve_work_ref_commit` resolves `work_ref.name` first and falls back to the recorded
`work_ref.commit` only when the name does not resolve, so every `check` and `build` reads the
moving tip. That is the mechanism behind defect 3: a concurrent task lands a new file, the tip
moves, the path is unassigned, exit 23. Trailing-slash globs absorb new files but also absorb
whatever a concurrent task happens to commit into that directory mid-run.

The manual run read every path from one fixed commit while the tip moved twice underneath it,
and nothing went stale. Commits after the pin are simply the next series' material.

### F5. Hold in-progress work back by commit, not only by path

`not_landing` withholds whole paths. Here 30 files carried both finished work from earlier tasks
and the in-progress task's own later commits. Withholding the files would have left the target
with new model code beside old book modules that no longer match it. Taking those 30 files at
their state just before the in-progress task began kept every slice internally coherent and
landed everything that was finished.

`cut_commit` is the nearest existing field, but it replaces `paths` (the slice's tree is the
whole commit's tree) and a document may not mix it with path-grain slices (exit 39). What the
run needed is narrower: a path-grain slice whose content is read from a named earlier commit,
series-wide or per slice.

The pin is only sound when the commits above it are separable. The check that made it sound:
list the paths each post-pin task touched and confirm the sets are disjoint from each other and
that no other commit touched them.

### F6. One merge-up per series, tree-preserving, done by the command

Defect 4 (exit 22 after every landing) recurs per slice only because landing is per slice. With
the series landed in one pass it is needed once. The merge that works is the tree-preserving
one in step 8 above; it is correct exactly when every path that differs between target and work
ref holds, on the target, a version from the work ref's own history, which the partition check
already establishes. It changes no file in the live checkout, so it is safe beside a concurrent
session, and the `update-ref` carries the expected old value so a racing commit makes it fail
rather than lose work. The repository already has a merge of this shape in its history from an
earlier landing, made by hand.

The merge ties the work ref to the target's local commit hashes. It should be made after the
target is on the remote, or the run should say plainly that landing the same slices by another
route (squash-merged requests) leaves stale history behind.

### F7. Smaller observations

- **Squash is a fast-forward here.** A slice branch that is one commit on the previous needs no
  `merge --squash`; fast-forwarding the target gives one commit per slice and leaves each branch
  recognisably merged.
- **Commit messages.** The target's convention is the slice title alone. The operator had
  attribution trailers stripped after the fact, which meant rewriting ten commits and moving ten
  branch refs; the command should build title-only commits.
- **Plan order is not dependency order.** `depends_on` in the plan was a linear chain in an
  order that put a dependent first. The drafter's order should follow what imports what, or the
  chain should not be read as build order.
- **The plan file lives on the work ref.** A declared plan directory inside the repository puts
  the plan in the very difference being cut, so it must always be in `not_landing`, and each
  plan commit moves the tip (see F4).

## Recommendations for the task

1. Keep defects 1-5 as written; add the series-level requirement (F1) as the governing one,
   since 1, 3 and 4 are each largely dissolved by it together with F4 and F6.
2. Specify `--stack` as F2 and `--pr` as F3, each with one approval while running.
3. Extend the edit targets: `git/hooks/please-grant.sh`,
   `core/scripts/lib/push-grant-lib.sh` and `core/rules/pr-prohibition.md` for the mint;
   `git/scripts/tests/test-slice-series.sh` and `git/scripts/tests/test-please-grant.sh` for
   coverage.
4. Take the done-when from the manual run: one invocation and one approval cut every ready slice
   of a ten-slice series; `--stack` ends with the local target advanced and one push line;
   `--pr` ends with every ready slice pushed and opened; a commit landing on the work ref
   mid-run changes nothing; the paths left different afterwards are exactly the held-back set.

## Appendix: the run in numbers

| Measure | Value |
|---|---|
| Paths different, target vs work tip | 257 |
| Paths landed | 253 from the pin + 6 from the tip, in 10 slices |
| Paths held back | 30 (in-progress task) + plan file + one scratch file |
| Conflicts while cutting | 0 |
| Pushes | 1, by the operator, of the target |
| Slice branches pushed | 0 |
| Plain merge-up conflicts avoided | 15 files |
| Operator approvals needed, had it been one command | 1 |
