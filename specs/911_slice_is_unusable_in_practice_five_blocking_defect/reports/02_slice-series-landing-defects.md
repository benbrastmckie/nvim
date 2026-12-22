# Research Report: Task #911

**Task**: 911 - /slice is unusable in practice: five blocking defects measured in one session
**Started**: 2026-12-21T23:12:00Z
**Completed**: 2026-12-21T23:48:00Z
**Effort**: medium-large (four source files carry the behavioural change; two hooks and one
library carry the grant change; two test suites and one pattern file are coupled)
**Dependencies**: None
**Sources/Inputs**:
- Codebase (source store, `agent-system/extensions/`):
  `git/commands/slice.md`, `git/scripts/slice-series.sh`,
  `core/scripts/lib/milestone-maturity-lib.sh`, `core/hooks/guard-git-push.sh`,
  `git/hooks/please-grant.sh`, `core/scripts/lib/push-grant-lib.sh`,
  `core/hooks/guard-gh-write.sh`, `core/rules/pr-prohibition.md`,
  `core/context/patterns/ref-plumbing-landing.md`, `git/README.md`,
  `git/scripts/tests/test-slice-series.sh`
- Live state of the measurement repository `/home/benjamin/Projects/Sapience/lean-agents`
  (branch `integration/work`, target `origin/main`), read-only
- Prior artifact: `specs/911_slice_is_unusable_in_practice_five_blocking_defect/reports/01_manual-slice-run-seed.md`
- Two probes written for this round (see Appendix)
**Artifacts**:
- `specs/911_slice_is_unusable_in_practice_five_blocking_defect/reports/02_slice-series-landing-defects.md` (this report)
- `specs/911_slice_is_unusable_in_practice_five_blocking_defect/probes/push-guard-tokenization.sh`
**Standards**: report-format.md, subagent-return.md, source-store-deploy-boundary.md

## Executive Summary

- All ten numbered items in the task description are confirmed against live code. Nothing in the
  description was found to be wrong about the mechanism; one sub-claim in defect 5 is refuted
  (see Premise Re-Validation) and two measurements are no longer observable in the measurement
  repository because the operator's hand run already resolved them.
- **The governing requirement is 6 (all ready, not next), and items 1, 2 and 4 largely dissolve
  into it.** The one-slice-per-invocation shape is enforced in three independent places, each of
  which must change: the candidate resolver (`head -1`), the drafter's contiguous-ready-run
  (stops at the first refuse), and `build`'s squash-mode no-stack gate (refuses a dependent
  until its predecessor is `merged`).
- **A sixth, previously unnamed blocking gap was found**: `reconcile` can only mark a slice
  merged when a **local slice ref exists**. The live `work-to-main` series has nine
  content-landed slices sitting at `state: "proposed"` with zero local refs, so no code path in
  the command can ever advance it past 1 of 10. This is the mechanism behind the description's
  "also observed, undiagnosed" note, and it is strictly worse than described: not merely
  "bookkeeping and no progress", but an unrecoverable series document.
- **`--stack` needs no grant work at all** and is the cheap half: the command pushes nothing, so
  nothing in `pr-prohibition.md` or the push guard is engaged. **`--pr`'s series-scoped mint is
  the expensive half**, and it is harder than the seed anticipated: `push_branch` grants bind a
  per-ref `head_sha` resolved from `refs/heads/<ref>` at both mint and consume time, so a
  wildcard `slice/<series>/*` grant is *unsatisfiable* under the existing class — the `/tag`
  wildcard precedent works only because `push_tag` resolves `head_sha` from `HEAD` instead. A new
  action class is required, not a new grammar form on an existing one.
- **A latent silent-drop hazard constrains defect 3's remedy**: `check` matches a slice's `paths`
  with a bash `[[ == ]]` pattern (where `*` crosses `/`), while `build` and the merged test
  match the same entries as git `:(glob)` pathspecs (where `*` does **not** cross `/`). A
  trailing-slash entry (`dir/`) agrees in both; an explicit `dir/*` does not. The drafter's glob
  emission must therefore emit `dir/`, never `dir/*`, or paths vanish from the built tree while
  `check` reports a complete partition.
- `gh pr create` is **not** hook-guarded; only the N pushes in `--pr` mode need a grant. The
  open-request half of `--pr` costs no mint.

## Premise Re-Validation

The dispatch flagged seven description lines as carried-figure trigger shapes. Each was checked
against live code and, where the claim was about external state, against the live measurement
repository. Results, stated whether or not they changed anything:

| Description line | Verdict | Evidence |
|---|---|---|
| Defect 1's milestone table (M2/M5/M8/M9/M11 refuse `member_not_done`, M6 READY, M7/M10 refuse `milestone_not_dispatched`) | **Confirmed unchanged, re-derived live** | `milestone_maturity_candidate` returns `M2`; per-id `milestone_maturity_evaluate` over the eight open entries reproduces the table exactly, including M6 ready behind four refusing entries |
| Defect 2 (STEP 2's milestone-refuse branch STOPs on a zero-match plan lookup before STEP 4a can write) | **Confirmed unchanged** | `slice.md` STEP 2, "Zero matches" bullet: "print `$admission_message` and **STOP**, exactly as today"; STEP 4a is reached only from STEP 4's approve |
| Defect 3 (STEP 4's narrowing produces the literal form; exit 23 `path_unassigned` on a concurrent commit) | **Mechanism confirmed; the 260-literal figure is no longer observable** | `slice.md` STEP 4: "intersect it with the live `git diff --find-renames --name-only` path set and declare only the surviving entries as the slice's `paths`". The plan on disk now carries 155 paths across 10 slices with three trailing-slash globs — the hand-converted state the seed describes, not the pre-conversion form |
| Defect 4 (`ss_check_ancestor` refuses exit 22 for every later cut after a squash landing) | **Code confirmed unchanged; the condition is no longer live in the measurement repository** | `ss_check_ancestor` (slice-series.sh:491) is called unconditionally by both `check` (:1298) and `build` (:1651), with no landing-mode exemption. But `origin/main` is now an ancestor of `integration/work` (`work..main` = 0 commits) — the operator's hand merge-up already cleared it |
| Defect 5 (the printed push line trips its own guard via whitespace tokenization) | **Confirmed for redirections; the "or pipe" sub-claim is REFUTED** | Probe `probes/push-guard-tokenization.sh`. A pipe does **not** trip it: the segment regex `[^;&|]*` truncates before the pipeline's words. See Findings F5 |
| "Also observed, undiagnosed: STEP 6 never builds a declared-but-unbuilt proposed slice" | **Confirmed, and worse than stated** | STEP 6's only build arm is the `rebuild_due` bullet, which presupposes a built commit; its squash landing bullet gates on `remote_matches_recorded=yes`. Additionally `reconcile` gates on a local ref existing. See Findings F8 |
| Requirement 9 (30 files carried finished work under an in-progress task's later commits; `not_landing` can only withhold the whole file) | **Mechanism confirmed; the count has grown** | `not_landing` is a path-glob array only (slice-series.sh schema, :144). 35 paths now differ between `origin/main` and `integration/work` (18 `LeanAgentsBook/`, 9 `books/`, 6 `docs/`, the plan file, `Challenge.lean`) — consistent with an in-progress task still committing since the seed's count of 30 + 2 |
| Requirement 10 (a plain merge conflicted on 15 files) | **Not re-derivable; not re-attempted** | The merge-up has since been made, so the conflicting pair no longer exists to re-run. No merge was attempted during this round. The remedy's *shape* is independently confirmed sound — see F10 |

**One structural note on the two "no longer live" rows**: neither weakens the defect. The code
paths are byte-unchanged; what changed is that the operator's hand run already paid the cost the
defects impose. Defect 4 will recur on the next squash landing in that repository exactly as
described.

## Context & Scope

Researched: whether each of the ten numbered requirements names a real, locatable gap; where in
the source store each gap lives; what already exists that a fix can reuse; and what constraints
(hook prohibitions, test assertions, matcher asymmetries) bound the possible fixes. Not
researched: the forge-side behaviour of a stack of ten simultaneously-opened pull requests, and
the UX of the single approval prompt — both are design questions for the plan, not facts to
discover.

All edit targets resolve under `agent-system/extensions/` per `.claude-extensions.json`'s
`source_dir` entries; `.claude/**` is the deploy mirror and was read only for the rule text the
harness injects.

## Findings

### F1. Admission resolves one candidate, the wrong one (description item 1)

Three separate single-candidate chokepoints, all of which the all-ready requirement must open:

1. `milestone_maturity_candidate` (`core/scripts/lib/milestone-maturity-lib.sh:228-234`) is
   literally `jq ... | head -1` over non-closed `roadmap_milestones` in array order. No ranking,
   no scoring — and no caller-visible way to ask for the rest.
2. `slice.md` STEP 1 calls it once and evaluates that one id. On `refuse` it records
   `admission_verdict="refuse"` and defers the STOP to STEP 2.
3. `slice.md` STEP 4's milestone drafter: "Starting at `candidate` ... include the contiguous
   run of entries `milestone_maturity_evaluate` returns `ready` for, **stopping at the first
   `refuse`**."

Live verification in the measurement repository reproduces the description exactly:

```
candidate=M2
M2  refuse  member_not_done        M6   ready
M9  refuse  member_not_done        M7   refuse  milestone_not_dispatched
M8  refuse  member_not_done        M10  refuse  milestone_not_dispatched
M11 refuse  member_not_done
M5  refuse  member_not_done
```

The contiguous-run rule means the drafter stops immediately at M2 and produces a **zero-slice**
draft — M6 is unreachable by any path. Note the consequence for item 2 below: even if admission
stopped binding, the drafter would still produce nothing.

The library's own doc comment already frames `milestone_maturity_candidate` as
"the first ... entry in array ORDER (no ranking, no scoring)", so a sibling
`milestone_maturity_candidates` returning the whole open set is additive and leaves the existing
function's contract untouched. `milestone_maturity_evaluate` is already per-id and needs no
change.

### F2. `--plan` cannot bootstrap past a refusal (description item 2)

Confirmed at `slice.md` STEP 2's four-outcome plan lookup. The "Zero matches" outcome prints the
admission message and STOPs unconditionally, with no `--plan` branch. STEP 4a (the only writer of
`<plan_dir>/<series_id>.json`) is reached only from STEP 4's approve, which is downstream of that
STOP. The description's "only hand-authoring the plan, then `slice-series.sh check`, works" is
accurate: `check` is a pure validator that reads a candidate document from a path or stdin and
never consults admission at all.

**The remedy is one bullet, but it has a dependency.** Branching "Zero matches" on `--plan`
(continue to STEP 2.5/4/4a; STOP only without the flag) is surgical. But the drafter it would
then reach is F1's contiguous-run drafter, which yields zero slices on a refusing first
candidate. **Item 2's fix is therefore not independently landable: it requires item 1/6's
drafter change first.** The description's own escape clause ("or says plainly it will not")
remains available as a cheaper alternative if the ordering is unwelcome.

### F3. Literal-path plans go stale on every parallel commit (description item 3)

Confirmed at `slice.md` STEP 4: `milestone_maturity_member_file_scope`'s union is narrowed by
intersection with the live `git diff --find-renames --name-only <target> <work_ref>` path set,
and "only the surviving entries" become `paths` — a literal enumeration by construction. Any path
the work ref gains afterwards matches no slice and no `not_landing` entry, so
`ss_check_assignment_and_globs` refuses `23 path_unassigned`.

**The manual remedy works and is the safe form.** `_ss_path_matches_glob`
(slice-series.sh:579-586) normalizes a trailing-slash pattern to `dir/*` and matches with bash
`[[ "$path" == $pat ]]`, where `*` crosses `/` — so `LeanAgentsBook/` claims every path beneath
it at any depth. The live plan's three converted slices use exactly this form
(`LeanAgentsBook/`, `LeanAgents/`, `stacks/`).

**A constraint the remedy must respect — two matchers, one field.** The same `paths` entries are
consumed a second time as **git `:(glob)` pathspecs**, by `ss_slice_diff_entries` (:1355, feeding
`ss_overlay_slice_tree`'s build) and by `ss_slice_content_matches_target` (:1861, the merged
test). Git's glob magic does not let `*` cross `/`. Measured:

| Entry | `check` (bash `[[ == ]]`) claims `docs/sub/b.md` | `build` (`:(glob)`) includes `docs/sub/b.md` | Agree? |
|---|---|---|---|
| `docs/` | yes | yes | yes |
| `docs/**` | yes | yes | yes |
| `docs/*` | **yes** | **no** | **no** |

So a drafter emitting `dir/*` would produce a document that `check` validates as a complete
partition while `build` silently drops every nested path from the slice's tree. **The fix must
emit the trailing-slash form** (or `dir/**`). This asymmetry is latent today only because the
operator converted by hand to the trailing-slash form; it becomes live the moment a generator
emits globs. The `_ss_path_matches_glob` header already notes that `dir/*` "behaves exactly as it
always has" — true, and that is precisely the problem, since "as it always has" differs from the
build side.

### F4. Squash mode self-blocks after every landing (description item 4)

`ss_check_ancestor` (slice-series.sh:490-495) refuses `22 target_not_ancestor` unless
`SS_TARGET_COMMIT` is an ancestor of `SS_WORK_COMMIT`. It is called unconditionally by
`ss_cmd_check` (:1298) and `ss_cmd_build` (:1651); `landing_mode` gates nothing here. The
description's observation that other PR-only bullets are skipped by name in squash mode while
this one is not is confirmed — STEP 6's squash landing bullet explicitly names the eligible-to-
open selection, reviewer pool, body gate and base-retarget bullet as replaced, and says nothing
about ancestry.

Of the three remedies the description leaves open, the second is already half-built:
`ss_slice_content_matches_target` is a **content** test over a slice's declared paths
(`git diff --name-only <slice_commit> <target> -- :(glob)...`), written precisely so "a squash
merge (no shared history, identical resulting content) is recognised". A content-containment
relaxation of `ss_check_ancestor` would reuse that idiom rather than invent one. The third
remedy (name the merge-up) is what item 10 supersedes.

Under item 6 + item 10, this defect becomes once-per-series rather than once-per-landing, which
is the cheapest resolution: one merge-up made by the command, not a relaxed ancestry test.

### F5. The printed push line trips its own guard (description item 5) — with one refutation

The mechanism is confirmed, and is **more general than the description states**: it is not
specific to the colon-bearing slice refspec. `guard-git-push.sh` builds `PUSH_SEGMENTS` with
`grep -oE '(^|[;&|][[:space:]]*)git[[:space:]]+push[^;&|]*'`, strips the `git push` prefix, and
`read -ra TOKENS <<< "$SEG_REST"`. Every non-flag token beyond the remote becomes a refspec;
`pg_categorical_excluded` (push-grant-lib.sh:474-482) refuses `refspec_count > 1` as "never
grant-authorizable", **before** any grant lookup (guard-git-push.sh's explicit "exclusion before
grant lookup" ordering). The grant survives because `pg_grant_consume` is never reached.

Measured (`probes/push-guard-tokenization.sh`):

```
git push origin slice/s/a:main                   refspecs=1  reaches grant lookup
git push origin slice/s/a:main 2>&1              refspecs=2  REFUSED
git push origin slice/s/a:main 2>/tmp/e          refspecs=2  REFUSED
git push origin slice/s/a:main >>/tmp/o          refspecs=2  REFUSED
git push origin slice/s/a:main &>/tmp/o          refspecs=1  reaches grant lookup
git push origin slice/s/a:main | tee /tmp/l      refspecs=1  reaches grant lookup
git push origin slice/s/a:main 2>&1 | tee /tmp/l refspecs=2  REFUSED
git push origin main 2>&1                        refspecs=2  REFUSED
```

**Refuted**: a bare pipe does **not** trip the guard. `[^;&|]*` terminates the segment at the
`|`, so the pipeline's own words never enter `SEG_REST`. The description's "an appended `2>&1`
**or pipe**" is correct only for the first disjunct.

**Refined**: what trips it is a redirection token that survives segment extraction —
`2>&1` (the `&` truncates mid-token, leaving a bare `2>`), and any `>file` / `>>file` / `2>file`.
`&>file` is harmless for the same truncation reason as the pipe. And the last row shows this
affects **every** decorated push in the repository, not just `/slice`'s printed line.

Two independent remedies exist and are not exclusive: a token filter in the hook's argv loop
(drop `>`/`>>`/`2>`-shaped and bare-`N>` tokens before refspec classification — a `continue`
arm beside the existing `-*` arm), and a warning on the printed line in `slice.md` STEP 5/STEP 6.
The hook fix is the one that generalises.

### F6. All ready, not next (description item 6) — the governing requirement

Three chokepoints, named in F1, plus one in the script: the **squash-mode no-stack gate**
(slice-series.sh:1747-1751), added deliberately so that "no stack and no force push can arise in
that mode" (schema comment, :137-141). It reports `waiting unmerged_depends_on=<id>` and skips
the slice whenever a dependency's `state` is not `merged`. Since squash-mode `merged` requires a
push and a landing, a dependent can never be built before its predecessor is pushed — batching is
impossible in principle, exactly as the seed states.

The `pr` path already has the primitive the stack needs: `ss_resolve_unmerged_base` plus the
`base_slice`/`base_commit` fields chain a slice onto its predecessor's **built commit**. The
`--stack` requirement is therefore to *admit* that chaining in the new mode, not to build it.
Note the commit-cut arm (:1707-1723) already chains on the predecessor's built commit this way,
so a worked precedent exists inside the same function.

**Already satisfied, no work needed**: the seed's F7 commit-message observation. `build` composes
each commit as `printf '%s\n' "$title" | git commit-tree "$tree" -p "$parent"` (:1780) — title
only, no trailer, no body. The attribution trailers the operator had to strip came from the hand
run, not from the command.

### F7. Two modes, one approval each while running (description item 7)

**`--stack` needs no grant work.** The command pushes nothing: slice branches stay local, the
local target is advanced by ref plumbing, and the single printed push line is the operator's.
`pr-prohibition.md` §3 is not engaged, `guard-git-push.sh` is never reached, and
`please-grant.sh` needs no new prefix. The one new capability is advancing the local target ref —
see F10 for the sanctioned mechanism and its prohibition.

**`--pr`'s series-scoped mint is harder than the seed's "precedent exists" reading.** Three
findings:

1. **The wildcard precedent does not transfer.** `pg_grant_find_match`
   (push-grant-lib.sh:643-700) resolves `head_sha` from `refs/heads/${ref}` when
   `action_class = push_branch`, and from `git rev-parse HEAD` for every other class, at both mint
   and consume time; a candidate grant must match `PG_F_HEAD_SHA = head_sha` exactly. `/tag`'s
   `refs/tags/*` wildcard works only because `push_tag` takes the `HEAD` branch of that
   conditional. A hypothetical `push_branch` grant with `REF=slice/<series>/*` would try
   `git rev-parse refs/heads/slice/<series>/*`, which resolves to nothing, and would fail to mint
   at all — and even if it minted, each slice branch carries a *different* commit, so one
   `head_sha` cannot cover N of them. **A new action class is required** (resolving `head_sha`
   the `push_tag` way), not a new grammar form on `push_branch`.
2. **Binding to `HEAD` collides with item 8.** A `HEAD`-resolved grant dies the moment a
   concurrent commit moves the work ref — which is the very scenario item 8 exists to tolerate. The
   plan must choose: bind the grant to the **pinned** work commit (consistent with item 8, and
   stable across a concurrent commit), or accept that a mid-run commit invalidates the series
   grant. Binding to the pin is the coherent choice and is a new kind of binding for this library.
3. **Single-use is enforced twice over.** `pg_grant_consume` both deletes the file and appends the
   HMAC to a `.consumed` ledger (`pg_hmac_already_consumed`), explicitly so that re-materialising
   the bytes cannot re-authorize. N pushes therefore need either a counted-uses field (a schema
   widening on a file whose every field is "required exactly once", with HMAC implications) or N
   grants minted from one prompt. `PG_EXPIRY_WINDOW` defaults to 600s measured from the prompt —
   a run with a review pass plus an approval plus ten pushes can exceed it.

**`gh pr create` is not hook-guarded.** `core/hooks/guard-gh-write.sh` covers `gh pr merge`,
`gh pr edit --base`, the branch-delete API call, `gh pr close`, and `gh pr review`/`comment`
(classes `merge`, `base_retarget`, `delete_merged_branch`, `close_without_merging`, `gh_review`).
There is no `pr create` match anywhere in it. So the N *opens* in `--pr` mode are governed by rule
text only — `pr-prohibition.md` §1 plus §5's user-only `/slice` clause — and cost no mint. Only
the N *pushes* do. This usefully halves the grant problem.

**Naming (`--squash` -> `--stack`).** The token appears in 8 files; the `"squash"` *value* in 5.
The value is persisted in two durable places — in-flight series documents' `landing_mode` and the
per-repo record `specs/.orchestration/slice-landing-mode.json` — and `ss_check_landing_mode`
(:436-443) refuses `10 document_invalid` on an unrecognised value, with `slice.md` STEP 1's
series-lock refusal reading the same field. A rename must accept both spellings on read or
migrate both stores; a flag-only rename that leaves the stored value as `"squash"` is the smaller
change.

### F8. Pinned work commit, and the reconcile coupling (description item 8)

`ss_resolve_work_ref_commit` (slice-series.sh:467-478) resolves `.work_ref.name` first and falls
back to `.work_ref.commit` only when the name does not resolve. Measured live:

```
work_ref.name   = integration/work -> fcf7565  (the moving tip)
work_ref.commit = b6cf96e                      (the pin, 174 commits behind)
```

Every `check` and `build` therefore reads `fcf7565`, not the pin — exactly the root of F3.

**A coupled surface the obvious fix breaks.** `ss_cmd_reconcile` (:2280) guards with
`[ "$work_commit" = "$current_commit" ] || continue`, using the same resolver to decide "is this
document about the branch I am on". Today that passes because resolution prefers the live name.
**Swapping the preference inside `ss_resolve_work_ref_commit` would make `reconcile` skip every
series as soon as one commit lands on the work ref** — silently, since `continue` produces no
report line. Pinning must therefore be added as a *separate* resolution (a new function, or a
mode flag on the existing one) consumed by `check`/`build`, with `reconcile`'s identity test
reworked to compare the branch ref rather than the resolved commit.

### F9. Hold back by commit, not only by path (description item 9)

Confirmed exactly as described. `not_landing` (schema, :144) is a path-glob array; there is no
per-path content-source field. `cut_commit` (:201-219) is the nearest existing field and is
explicitly wrong for this: it is used "IN PLACE OF `paths`", a slice declaring both refuses
`39 mixed_series_cut_commit`, and a document mixing a `cut_commit` slice with a `paths` slice
refuses the same code.

**The change is narrower than it looks.** A per-slice (or series-wide) `content_commit` field
would need exactly two call-site changes in the build path:
`ss_slice_diff_entries` (:1362) diffs `SS_TARGET_COMMIT..SS_WORK_COMMIT`, and
`ss_overlay_slice_tree` (:1384) reads each path's mode/oid via
`git ls-tree "$SS_WORK_COMMIT" -- "$path"`. Substituting the slice's own content commit for
`SS_WORK_COMMIT` at both points yields precisely "a path-grain slice whose content is read from a
named earlier commit", with no new tree primitive.

**Two coupled consequences to plan for**: `ss_check_assignment_and_globs` measures the partition
against `target..work`, so a slice reading from an earlier commit can leave the *work-ref* version
of those paths unassigned (the held-back residue — which is correct, and is what `not_landing`
should then carry); and the soundness precondition the seed names (post-pin commits must be
separable) is an operator-facing check the command must make and print, not something the script
can infer.

### F10. One merge-up per series, made by the command (description item 10)

Nothing in `slice-series.sh` merges, and nothing advances the target: the subcommand set is
`check, build, status, next, defer, abandon, reconcile, landing-mode`. `slice.md` STEP 6's "A
stale target" bullet prints the needed merge-up and does nothing else; STEP 2 excludes a
non-ancestor candidate from selection with the same note. The command's never-merges property is
stated in four places.

**The sanctioned mechanism is already specified, and it is the only permitted one.**
`core/context/patterns/ref-plumbing-landing.md` requires `git commit-tree` plus three-argument
compare-and-swap `git update-ref`, and its Prohibition section states that a script implementing
the idiom "MUST contain no `git checkout`, `git switch`, `git merge`, `git push`, or `git reset`
invocation", asserted by static grep. `test-slice-series.sh:266-271` implements exactly that
assertion over `slice-series.sh`.

Both new capabilities satisfy it without amendment:

- **The merge-up**: `git commit-tree <work>^{tree} -p <work> -p <target>` then
  `git update-ref refs/heads/<work> <new> <old>`. Contains no forbidden token. Tree-preserving by
  construction, which is also what makes it safe on the **checked-out** branch: the new commit's
  tree equals the old one, so index and working tree stay consistent across the ref move. A plain
  `git merge` is both prohibited and, per the seed, conflicting.
- **`--stack`'s target advance**: `git update-ref refs/heads/<target-local> <last-slice-commit>
  <old>`. Also clean. The guard the seed names (refuse when the target branch is checked out in
  some worktree) is real and has no existing implementation in this script —
  `git worktree list --porcelain` is the cheap test.

The pattern file's compare-and-swap obligations (read the tip immediately before, three-argument
form, retry on failure never force, serialize under `task-lock.sh commit-acquire`) apply to both
and are not currently satisfied by anything in the script beyond the per-slice-ref swap at :1792.

### F11. A sixth blocking gap: content-landed slices are unreconcilable

Not named in the description. Found while verifying the "also observed, undiagnosed" note.

`ss_cmd_reconcile` (:2298-2308) reads the slice's local ref
(`git rev-parse -q --verify refs/heads/slice/<series>/<id>`) and **only calls the content test if
that ref resolves**. A slice whose content is demonstrably on the target but which was never
built locally — or whose branch was deleted after landing — can never be marked `merged` by any
code path.

Measured live in the measurement repository:

```
series=work-to-main mode=squash slices=merged,proposed,proposed,proposed,...  (1 merged, 9 proposed)
local slice refs matching refs/heads/slice/**: 0
paths differing origin/main..integration/work: 35 (the held-back set)
```

Nine slices whose content is on `origin/main` sit at `proposed` with no ref. `reconcile` reports
`nothing stale`; STEP 6 has no bullet that builds a `proposed` slice (its only build arm,
`rebuild_due`, presupposes a built commit, and its squash landing bullet gates on
`remote_matches_recorded=yes`); STEP 5's `build --only` is reachable only via the fresh-target
path. **The series document is stuck at 1 of 10 with no command-driven exit.** `abandon` would
delete it, discarding the record of what landed.

Two sub-gaps, both needing a remedy:
- STEP 6 needs a build arm for a declared-but-unbuilt `proposed` slice (the description's own
  undiagnosed item).
- `reconcile` needs a ref-independent content test. `ss_slice_content_matches_target` compares a
  *slice commit* against the target; the ref-less case needs the slice's paths compared between
  the work ref (or pin) and the target instead. Note also that the function returns false for a
  slice with no `paths`, so a `cut_commit` slice is never reconcilable either.

### Generated/Derived Companion Surfaces

`.claude-extensions.json` declares **no** `coupled_generated_surfaces` array, so the advisory
baseline consult is a no-op here. Investigated by hand:

- **`.claude/**` is a full deploy mirror of the source store**, regenerated by
  `deploy-headless.sh` / the picker. Every edit lands under `agent-system/extensions/<ext>/...`;
  the mirrored `.claude/...` copy is regenerated, never hand-edited
  (`rules/source-store-deploy-boundary.md`). Not a hand-authored sub-region.
- **`.claude/CLAUDE.md` is generated from loaded extensions' merge sources** ("This file is
  generated automatically from loaded extensions. Do not edit directly."). A change to the
  `/slice` row or the git-extension section must be made in
  `agent-system/extensions/git/merge-sources/claudemd.md`, not in the rendered file.
- **`.claude/context/index.json`** carries the context-file registry; adding a contract or
  pattern file requires a corresponding entry (generated at deploy from each extension's own
  index fragment).
- **`specs/TODO.md`** is generated from `specs/state.json` by `generate-todo.sh` — relevant only
  to this task's own status writes, not to the deliverable.
- **No hand-authored sub-region was found** in any of the above that survives regeneration.

Non-generated but tightly coupled, and requiring edits in the same change:
`git/scripts/tests/test-slice-series.sh` (4272 lines; carries the static no-push/checkout/merge
assertion the new ref-moving code must keep passing, plus the exit-code refusal table),
`git/scripts/tests/test-please-grant.sh` (901 lines), `git/README.md`'s landing-mode paragraph,
`core/rules/pr-prohibition.md` §3 and §5, `core/context/standards/repo-level-declarations.md`'s
two `--squash` mentions, and `core/context/standards/git-workflow-narrative.md`.

## Recommendations

Ordered by dependency, not by description number. The description's numbering is not a build
order — items 1, 2 and 4 each depend on 6.

1. **Start with the drafter and the candidate set (items 1 + 6).** Add
   `milestone_maturity_candidates` (whole open set, array order) beside the existing singular
   function; change `slice.md` STEP 1 to evaluate every candidate and print a verdict line each;
   change STEP 4's drafter from "contiguous ready run" to "every ready candidate, refusing ones
   listed with their clause and blocking nothing". Nothing else can be tested until a multi-slice
   draft exists.
2. **Then remove `build`'s squash no-stack gate (item 6, script half).** Replace the
   `landing_mode = squash && unmerged_deps` skip (slice-series.sh:1747-1751) with the `pr` path's
   own `ss_resolve_unmerged_base` chaining, so slice *k* is one commit on slice *k-1* and the
   first is on the target tip. The commit-cut arm above it is the in-file precedent for the
   chaining shape. Keep the schema comment honest about why the gate existed (no force push) and
   state what now prevents one.
3. **Then item 2's one-bullet change**, which is only meaningful once step 1 lands: branch STEP
   2's "Zero matches" on `--plan` — continue to STEP 2.5/4/4a with the refusal text still printed,
   STOP only without the flag.
4. **Add the pin as a separate resolution, never a swapped preference (item 8).** A new
   `ss_resolve_work_ref_pin` (or a mode argument) consumed by `check`/`build`; rework
   `ss_cmd_reconcile`'s `work_commit = current_commit` identity guard to compare the branch *ref*
   instead, or it will silently skip every series. Verify by landing a commit on the work ref
   mid-run and confirming `reconcile` still reports.
5. **Emit trailing-slash globs, never `dir/*` (item 3).** Change STEP 4's narrowing to emit the
   directory form where a slice's territory is a directory. The `:(glob)` asymmetry measured in F3
   makes `dir/*` a silent-drop bug, so the plan should add a `check`-time refusal (or a drafter
   prohibition) on a `paths` entry of the form `dir/*` — a cheap guard that closes the hazard for
   hand-authored plans too. Once pinning (step 4) lands, the staleness pressure drops sharply and
   the glob becomes an ergonomic improvement rather than a workaround.
6. **Filter redirection tokens in the push guard (item 5).** Add a `continue` arm in
   `guard-git-push.sh`'s token loop for `>`/`>>`/`N>`-shaped tokens, beside the existing `-*` arm.
   This is independent of everything else, small, and fixes every decorated push in the repository
   — not just `/slice`'s line. Add the warning to the printed line as belt-and-braces. Cover both
   in `test-please-grant.sh` (or a new guard test) with the probe's own table as the fixture.
7. **Build `--stack` before `--pr`.** `--stack` needs no grant work at all: local slice branches,
   a compare-and-swap target advance (with a `git worktree list` guard against advancing a
   checked-out branch), one printed push line for the target. It delivers the whole measured
   win — one invocation, one approval, ten slices — with none of F7's grant complexity. Ship it
   first and measure.
8. **Treat `--pr`'s series-scoped grant as its own phase, and scope it to pushes only.** The
   opens need no mint (`gh pr create` is unguarded). The pushes need a **new action class** whose
   `head_sha` binds the pinned work commit rather than a per-slice `refs/heads/<ref>` tip, plus
   either a counted-uses field or N-grants-per-prompt, plus an expiry window longer than 600s for
   this class. `pr-prohibition.md` §3's scoped-exception text and `please-grant.sh`'s "exactly
   three prefixes" header both need to name the new source. This is the largest single piece of
   the task and is severable.
9. **Fix F11 alongside item 6**, since both are about a series the command cannot advance: add a
   STEP 6 build arm for a `proposed` slice, and give `reconcile` a ref-independent content test
   (compare the slice's paths between work ref/pin and target, not between a built commit and the
   target), which also makes `cut_commit` slices reconcilable.
10. **Add `content_commit` as a path-grain field, not via `cut_commit` (item 9).** Two call-site
    substitutions (`ss_slice_diff_entries`'s diff endpoints, `ss_overlay_slice_tree`'s `ls-tree`
    source). Do not extend `cut_commit`, whose whole contract is "in place of `paths`".
11. **Implement the merge-up with `commit-tree -p -p` + compare-and-swap `update-ref` (item 10).**
    Never `git merge` — both prohibited by `ref-plumbing-landing.md` and asserted against by
    `test-slice-series.sh`'s static grep. Observe that file's compare-and-swap obligations
    (read-immediately-before, three-argument form, retry never force, serialize under the commit
    mutex). Make it after the target is on the remote, or print the stale-history caveat.
12. **Rename `--squash` to `--stack` as a flag-only change**, accepting `"squash"` as the stored
    value on read, or migrate both durable stores (series documents and
    `specs/.orchestration/slice-landing-mode.json`) — `ss_check_landing_mode` refuses an
    unrecognised value with exit 10, so a half-rename bricks every in-flight series.

**On phase sizing**: items 1+6+2 form one coherent first phase (the all-ready drafter); items
5-alone and 7 are each independently landable; item 8 is a phase of its own and should not block
the rest.

## Decisions

- **Treated the description's numbering as a requirements list, not a build order.** Items 1, 2
  and 4 each depend on item 6's drafter change, so the recommendations are re-ordered by
  dependency and the dependency is stated explicitly rather than left for the planner to discover.
- **Re-derived defect 1's measurement live rather than carrying it.** The measurement repository
  was reachable on this machine, so the Carried-Figure obligation was discharged by re-running
  `milestone_maturity_evaluate` over every open entry, not by citing the description.
- **Wrote a durable probe for defect 5** rather than reporting a one-off shell experiment, so the
  refutation of the "or pipe" sub-claim has an artifact a later reader can re-run.
- **Did not attempt the merge-up or any write in the measurement repository.** Item 10's "15
  conflicting files" figure is reported as not re-derivable rather than re-measured, because the
  merge has since been made and re-creating the pre-merge state would mean writing to a
  repository this dispatch has no mandate over.
- **Reported F11 as a finding rather than filing it as a separate task.** It is the same series
  document, the same two files, and the same invocation shape as the description's own
  "undiagnosed" note; splitting it would separate a gap from its fix.

## Risks & Mitigations

| Risk | Mitigation |
|---|---|
| Swapping `ss_resolve_work_ref_commit`'s preference silently disables `reconcile` for every series with a moved tip (`continue`, no report line) | Add the pin as a separate resolution; rework `reconcile`'s identity guard to compare the branch ref. Regression test: land a commit on the work ref, confirm `reconcile` still reports |
| A drafter emitting `dir/*` passes `check` and silently drops nested paths from the built tree | Emit the trailing-slash form; add a `check`-time refusal on a `dir/*`-shaped `paths` entry, which protects hand-authored plans too |
| Removing `build`'s squash no-stack gate reintroduces the force-push hazard it was added to prevent | `--stack` pushes nothing at all, so there is no push to force. State the new reason in the schema comment; keep the static no-push assertion green |
| A half-done `--squash` -> `--stack` rename bricks in-flight series (`ss_check_landing_mode` exit 10) | Flag-only rename accepting `"squash"` on read, or migrate both durable stores in the same commit |
| The `--pr` series grant widens the push-grant schema (a counted-uses field on a file whose every field is "required exactly once", with HMAC implications) | Prefer N grants minted from one prompt over a counted field; if a counted field is unavoidable, treat the schema widening and its HMAC coverage as its own phase with its own tests |
| A `HEAD`-bound series grant dies on any concurrent commit — the exact case item 8 exists to tolerate | Bind the new class's `head_sha` to the pinned work commit, so items 7 and 8 are designed together rather than in conflict |
| Advancing the local target ref desynchronises a worktree that has it checked out | Guard with `git worktree list --porcelain` and refuse by name; the merge-up's tree-preserving property makes the work-ref move safe for the same reason |
| Ten simultaneously-opened pull requests in `--pr` mode produce a visible `base_slice` stack with the retarget cost `slice.md` already documents | Independent slices base on the target and carry none of it; the plan should state the stack cost for dependent chains rather than discover it at open time |

## Context Extension Recommendations

- **Topic**: The series-landing model (`/slice`'s two landing modes, what each pushes, and how a
  slice is recognised as landed).
  **Gap**: `.claude/context/index.json` registers only two slice-topic files
  (`contracts/slice-greenness-check.md`, `contracts/slice-ci-tracker.md`), both about
  verification. The landing model itself lives only in `slice.md`'s 1887 lines and
  `slice-series.sh`'s 260-line schema comment, so a reader must reconstruct it from two large
  files.
  **Recommendation**: a `git/context/contracts/slice-landing-modes.md`, written as part of the
  `--stack`/`--pr` split, naming for each mode what is pushed, by whom, under what grant, and
  what marks a slice merged.
- **Topic**: The `paths` two-matcher asymmetry (bash `[[ == ]]` at check time, git `:(glob)` at
  build time).
  **Gap**: documented nowhere. `_ss_path_matches_glob`'s header documents the trailing-slash
  normalization but not that `dir/*` diverges from the build-side matcher.
  **Recommendation**: record it in that function's header and in the schema comment for `paths`,
  with the measured three-row table from F3.
- **Topic**: Push-grant action classes — what each binds `head_sha` to, and why `push_tag`'s
  wildcard works where `push_branch`'s could not.
  **Gap**: the fact is derivable only by reading `pg_grant_find_match`'s conditional; the
  `PG_ACTION_CLASSES` comment does not state the per-class binding difference.
  **Recommendation**: state the per-class `head_sha` binding in `push-grant-lib.sh`'s own class
  comment — it is the fact that decides whether any future wildcard class is possible.

## Appendix

### Probes written for this round

- `specs/911_slice_is_unusable_in_practice_five_blocking_defect/probes/push-guard-tokenization.sh`
  — reproduces `guard-git-push.sh`'s refspec counting against eight decorated push forms, using
  the hook's own scan verbatim. Read-only; mints, looks up and consumes nothing.
- An ad-hoc `git ls-files -- ':(glob)...'` comparison in a throwaway repository under the session
  scratchpad, establishing the `dir/` vs `dir/*` vs `dir/**` matcher table in F3. Not retained as
  a file; the three-row result is reproduced in F3 and is a one-command re-check.

### Live re-derivations (read-only, in `/home/benjamin/Projects/Sapience/lean-agents`)

- `milestone_maturity_candidate specs/state.json` -> `M2`
- `milestone_maturity_evaluate` over all eight open `roadmap_milestones` entries -> the F1 table
- `git merge-base --is-ancestor origin/main integration/work` -> ancestor; `work..main` = 0 commits
- `git diff --name-only origin/main integration/work | wc -l` -> 35
- `jq '.work_ref' specs/.orchestration/slices/work-to-main.json` -> name resolves `fcf7565`,
  recorded commit `b6cf96e`
- `git for-each-ref 'refs/heads/slice/**'` -> 0 refs
- `jq '[.slices[].state]' specs/.orchestration/slices/work-to-main.json` ->
  `merged` + 9 × `proposed`

### Key code citations

| Claim | Location |
|---|---|
| First-open-entry candidate resolution | `core/scripts/lib/milestone-maturity-lib.sh:228-234` |
| Contiguous-ready-run drafter, stops at first refuse | `git/commands/slice.md` STEP 4, milestone branch |
| `--plan` STOP on zero plan matches | `git/commands/slice.md` STEP 2, "Zero matches" bullet |
| Literal-path narrowing | `git/commands/slice.md` STEP 4, "Narrow that union to the live difference" |
| Unconditional ancestry refusal | `git/scripts/slice-series.sh:490-495`, called at `:1298` and `:1651` |
| Squash no-stack gate | `git/scripts/slice-series.sh:1747-1751` |
| Work-ref resolution prefers the live name | `git/scripts/slice-series.sh:467-478` |
| Reconcile's HEAD-equality guard | `git/scripts/slice-series.sh:2280` |
| Reconcile requires a local slice ref | `git/scripts/slice-series.sh:2298-2308` |
| Title-only commit composition | `git/scripts/slice-series.sh:1780` |
| Two matchers over one `paths` field | `git/scripts/slice-series.sh:579-586` (bash) vs `:1355`, `:1861` (`:(glob)`) |
| `cut_commit` is "in place of `paths`"; exit 39 on a mix | `git/scripts/slice-series.sh:201-219` |
| Refspec tokenization and multi-refspec exclusion | `core/hooks/guard-git-push.sh` (segment regex, token loop); `core/scripts/lib/push-grant-lib.sh:474-482` |
| Per-class `head_sha` binding | `core/scripts/lib/push-grant-lib.sh:643-700` |
| Exactly three mint prefixes | `git/hooks/please-grant.sh:146-165` |
| Single-use: delete-on-use plus HMAC ledger; 600s window | `core/scripts/lib/push-grant-lib.sh:127`, `:346-368`, `:852-868` |
| `gh pr create` unguarded | `core/hooks/guard-gh-write.sh` (no `pr create` match) |
| Ref-plumbing idiom and its prohibition | `core/context/patterns/ref-plumbing-landing.md` |
| Static no-push/checkout/merge assertion | `git/scripts/tests/test-slice-series.sh:266-271` |
