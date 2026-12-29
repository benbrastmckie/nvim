# Research Report: Task #938

**Task**: 938 - Let /slice --pr open a request series from a stack line's own landed commits
**Started**: 2026-12-29T17:44:00Z
**Completed**: 2026-12-29T18:02:00Z
**Effort**: ~650 net lines across two extensions (see "Size" under Recommendations); 5 phases
**Dependencies**: None
**Sources/Inputs**: - Source store (`agent-system/extensions/git/`, `agent-system/extensions/core/`); a read-only re-measurement of the consumer repository; a throwaway git fixture under the session scratchpad running the live `slice-series.sh`; GitHub Docs (merge methods, branch deletion and retargeting)
**Artifacts**: - specs/938_let_slice_pr_open_a_request_series_from_a_stack_lines_own_landed_commits/reports/01_slice-pr-promote-path.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- All four measured premises hold on re-measurement. The stack line is still 16 linear commits
  ahead of the pr line (no merges, the pr line an ancestor of it); the work ref's first-parent
  walk has grown from 405 to 439 and still contains none of them.
- The promote path is much smaller than "a new kind of series". A promoted slice is an existing
  `cut_commit` slice whose built commit IS its `cut_commit`. The live `check` already accepts
  such a document unchanged; only `build` (adopt instead of `commit-tree`), `status`/`reconcile`
  (ancestry instead of content) and the declaration reader need new arms.
- **Field shape**: one `landing_lines` entry per branch. `mode` becomes "one mode or a list of
  modes"; a new optional `source` names another declared line's `id`. One branch targeted by both
  modes is then one entry, one `id`, one line for milestone closing. No flag is added, so the
  command's usage line and argument hint do not change at all.
- **`work_ref` keeps its one lookup meaning** — the branch `/slice` is typed on — and a promoted
  series document gains a top-level `source` object shaped like `target`. Every lookup keyed on
  the work ref (`series-find`, the mint arm, `reconcile`'s currency test) then works untouched,
  and `please-grant.sh` needs no functional change: the grant mints and matches from the
  integration branch by construction (verified).
- **Bases**: keep the existing dependent chain. It is what the commit-cut build arm already
  produces, each request shows exactly its own commit, and GitHub retargets a dependent request
  automatically when the merged predecessor's head branch is deleted.
- **Merge method**: verified in the fixture. A merge commit or a true fast-forward keeps promoted
  commits in the target's ancestry; a squash (and GitHub's rebase-merge, which always writes new
  SHAs) leaves the lines content-equal and divergent, and the next promote re-proposes the same
  commits. `/slice` cannot enforce this; it can state it, write it into the request body, and
  name the squash case when it sees one.
- Three pre-existing defects surfaced that a promoted series would inherit or expose; see
  "Defects found on the way".

## Context & Scope

The task adds a promote path to `/slice --pr`: a request series whose slices are an upstream
line's existing commits, so that the commits a stack line tested are the commits a release line
reviews. Research was asked to settle the declaration's field shape, what `work_ref` and the
pinned commit mean for a promoted series, how the mint finds it, request bases, the merge-method
constraint, and reuse of the stack series' ids, titles and bodies. The user's stated focus is a
natural, elegant command and flag surface with no needless complexity.

Out of scope and untouched: `--stack`'s own mechanics, the merge-up, the path-grain `narrow`
route, and anything that merges or retargets a request.

All edit targets are source-store paths under `agent-system/extensions/`; the deployed
`.claude/**` mirror is regenerated and is never edited directly.

## Findings

### Premises re-measured (2026-12-29)

Read-only, in the consumer repository (work ref `integration/work`, stack line
`integration/dev`, pr line `integration/release-line`, git 2.54.0):

| Premise | Described | Re-measured | Verdict |
|---|---|---|---|
| (1) STEP 1 refuses any branch but `integration_branch` | refusal | `commands/slice.md` STEP 1's admission check, unchanged | confirmed |
| (2a) `release-line..dev` | 16 commits | 16, first-parent 16, merges 0; `dev..release-line` = 0 | confirmed |
| (2b) `release-line..work` first-parent | 405 | 439 (455 in all) | drifted, conclusion unchanged |
| (2c) dev's commits on the work ref's first-parent walk | none | 0 of 16 | confirmed |
| (3) all 13 milestones closed on their dev landing | closed | closed, each with one `landed[]` entry naming `origin/integration/dev` | confirmed; see cause below |
| (4) no subcommand takes an existing commit as a slice | none | `build` on a `cut_commit` document makes new commit objects (fixture, below) | confirmed |

Two facts behind (3) that the description does not state, and that change the design:

- The consumer repository declares **no `landing_lines` at all** (`landing_lines: null`). With
  nothing declared, `milestone_landed_on_every_line` is skipped and every candidate closes on
  its first landing. Declaring the two lines — which the promote path requires, since the
  declaration is its only trigger — switches closing to "landed on every declared line".
- Local and remote tips agree for both lines (`origin/integration/dev..integration/dev` = 0), so
  "dev's commits" are already published objects; a promoted push only creates refs.

### The existing commit-cut machinery already fits (fixture)

A throwaway repository was built by object plumbing: a pr line `release`, a stack line `dev` of
three single-parent commits, and a work ref holding a tree-preserving merge-up of `dev`. The live
`slice-series.sh` was run against a document whose `work_ref` is `dev` and whose slices each
declare `cut_commit` = one of dev's commits.

| Step | Result |
|---|---|
| `check` | `OK`, sizes reported per slice, nothing refused |
| `build` | 3 slice refs, **3 new commit objects** (16 -> 19); each tree-identical to its source commit, none the same commit |
| adopt: `git update-ref refs/heads/slice/<s>/<id> <existing commit> <zero>` | 3 refs, **0 new objects** (19 -> 19); a second create of the same ref is refused by the compare-and-swap |

So the validation half is reusable as it stands; the only reason today's `build` cannot promote
is that it always runs `git commit-tree`. `cut_commit`'s own refusals carry over verbatim:
`37 cut_commit_off_history`, `38 cut_commit_out_of_order`, `39 mixed_series_cut_commit`, and
`29 locked_slice_paths` — the last of which makes a pushed promoted slice's commit immutable for
free.

### What the merge method does to the two lines (fixture)

Slice `a` (dev's first commit) was landed on `release` three ways:

| Landing | `release..dev` first-parent | first commit in `release`'s ancestry | `release` an ancestor of `dev` | A request for the next commit shows |
|---|---|---|---|---|
| merge commit | the 2 remaining commits | yes | **no** | 1 commit |
| squash | **all 3 again** | no | no | 2 commits |
| fast-forward | the 2 remaining commits | yes | yes | 1 commit |

Consequences:

- `git rev-list --first-parent <target>..<source>` is the right proposal walk: on git 2.54 the
  excluded side follows every parent, so a commit that reached the target through a merge
  commit's second parent is correctly dropped.
- After a merge-commit landing the target is **no longer an ancestor of the source**. The live
  `check` then refuses `22 target_not_ancestor` (reproduced). A promoted series must not run that
  test: on GitHub the divergence is the normal, healthy state.
- A squash lands the content (the first commit's own paths are byte-identical at the target) but
  not the commit, so the lines never reconverge and every later promote re-proposes it.
- GitHub's "Rebase and merge" is the same as squash for this purpose: it "always updates the
  committer information and creates new commit SHAs". Only "Create a merge commit" (GitHub) or a
  fast-forward merge (GitLab) keeps a promoted commit in the target's ancestry.

### Request bases

| | Dependent chain (each on its predecessor's branch) | Every request on the target |
|---|---|---|
| What request *k* shows before anything merges | its own commit | commits 1..*k*, cumulatively (fixture: 1, 2, 3) |
| Retargets over the series' life | up to N-1; zero where the merged head branch is deleted, since GitHub then retargets open dependents to the merged request's base | none |
| Merging out of order | lands slice *k* into slice *k-1*'s remote branch, creating a merge commit there that is not on the source line | merging *k* lands 1..*k* at once |
| New code | none — the commit-cut build arm already chains positionally and writes `base_slice` | a second base policy, a field to record it, and a branch in STEP 7 |

At the measured sizes the cumulative view is unreviewable: one of the 16 commits adds 100,704
lines and another removes 101,987, so every later request would carry them until they merge.

### What `work_ref` is read for

Search patterns: `\.work_ref` (jq reads) and
`ss_resolve_work_ref_(pin|commit)|ss_resolve_commits|pg_series_pinned_commit|_ss_reconcile_series_is_current`
(resolver callers), over `agent-system/extensions/**/*.{sh,md}` excluding tests. Both patterns
agree on the same four files.

| Reader | Uses `work_ref` for | Promoted series needs |
|---|---|---|
| `check` / `build` (`ss_resolve_commits pin`) | the commit content is validated against | the SOURCE pin |
| `status` (`ss_resolve_commits`) | drift against the moving tip | nothing — an adopted commit cannot drift |
| `reconcile` (`_ss_reconcile_series_is_current`) | "does this series belong to this checkout", by branch identity | the invocation branch |
| `series-find` | the `(work ref, target)` key | the invocation branch |
| `please-grant.sh` mint arm | "the one `pr` series on the current branch" | the invocation branch |
| `pg_series_pinned_commit` | a document-derived value compared for equality at mint and at match | any value both sides derive identically |
| `merge-up` | the ref to move | not reachable in `pr` mode |

Four readers want identity (the branch the command runs on) and one wants content. That split
decides the question: keep `work_ref` as identity, and give the content reader a `source`.

The grant binding was checked directly: with the fixture checked out on `work` and a document
whose slices are dev's commits, `pg_series_pinned_commit 'slice/<series>/*'` resolves the
document's recorded commit. `pg_grant_find_match` compares that value, the remote, the force
flag and the `slice/<series>/*` pattern; it never inspects the pushed commit.

### Reuse of ids, titles and bodies (consumer repository)

| Fact | Measured |
|---|---|
| Stack slice commit subject = the slice's title | by construction (`build` pipes the title to `commit-tree`) |
| Commit subjects matching exactly one `roadmap_milestones[].title` | 13 of 16 |
| Commit subjects matching a stack body's first heading | 15 of 16 |
| Stack series documents still on disk | **none** — `work-to-dev-1.json` and `work-to-dev-2.json` are gone; only their body directories remain |
| Local `slice/work-to-dev*` refs | none |
| A milestone's `landed[]` entry names the series that landed it | yes (`"series": "work-to-dev-1"`) |

So the commit itself is the only durable carrier: the title is always recoverable from it, the
id usually through the milestone whose title it is, and a commit-keyed lookup against series
documents cannot be relied on because those documents do not outlive their series.

### Defects found on the way

Each is pre-existing and was verified, not inferred.

1. **`status` reports `rebuild_due=yes` for every non-first slice of a freshly built commit-cut
   chain** (reproduced in the fixture immediately after `build`). `status` derives a slice's base
   from `depends_on`; `build` chains commit-cut slices positionally and such slices declare no
   `depends_on`, so the recorded base (the predecessor) never equals the computed one (the
   target). STEP 6 item 4 answers `rebuild_due` with `build --only <id>`, which re-commits at a
   new SHA. A promoted series reuses `cut_commit` and must not inherit this.
2. **The keyed `landing-mode get`'s `source=declared` step is an empty branch.**
   `ss_cmd_landing_mode` carries `:` where the declared line's mode should be read, while
   `slice-landing-modes.md`, `repo-level-declarations.md` and `commands/slice.md` all state the
   four-step order as live. A declared line's mode therefore never reaches a bare `/slice`.
3. **A request body renders empty bullets for archived members.** `ss_write_pr_body_if_absent`
   reads `.title`; the consumer repository's archived entries carry `title: null` and only
   `project_name`, so "What this request carries" is a list of bare dashes there. Harmless in
   stack mode, which sends no body anywhere; a promoted series would send it to a forge.

Also observed, from the command text rather than a run: `commands/slice.md` STEP 4 drafts every
non-closed ready milestone and names no subtraction of units already landed on the chosen line
(the file never mentions `landed`), although `milestone-maturity-lib.sh` states that subtraction
is the caller's job. Once a repository declares two lines, a milestone landed on the stack line
stays open until it lands on the pr line, and STEP 4 as written would draft it for the stack
line again.

### Generated/Derived Companion Surfaces

- `.claude/**` in this repository is the deployed mirror of the source store and is regenerated
  by a deploy; every edit below lands under `agent-system/extensions/` and the mirror follows.
- `.claude/CLAUDE.md` is generated from each extension's `EXTENSION.md`. It is **not** forced
  stale: no flag is added, so `/slice`'s usage row and argument hint are unchanged.
- `.claude-extensions.json` declares no `coupled_generated_surfaces` (`undeclared`).
- The `landing_lines` entry schema is documented in
  `agent-system/extensions/core/context/standards/repo-level-declarations.md`, hand-authored and
  NOT among the task's listed edit targets; a reader change without it leaves the two out of
  step. Its suite, `core/scripts/tests/test-batch-admission-lib.sh`, is likewise unlisted.
- No other generated surface identified.

### External Resources

- GitHub Docs, "About merge methods on GitHub": rebase-merge always rewrites committer
  information and produces new SHAs.
  https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/configuring-pull-request-merges/about-merge-methods-on-github
- GitHub Docs, "Managing the automatic deletion of branches", and the 2020 changelog entry
  "Pull Request Retargeting": deleting a merged request's head branch retargets open requests
  based on it to the merged request's base.
  https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/configuring-pull-request-merges/managing-the-automatic-deletion-of-branches
  https://github.blog/changelog/2020-05-19-pull-request-retargeting/
- `gh repo view --json` exposes `mergeCommitAllowed`, `squashMergeAllowed`,
  `rebaseMergeAllowed` and `deleteBranchOnMerge` (field list read locally).
- Not verified: whether current GitHub still passes `--no-ff` for "Create a merge commit" when a
  fast-forward is possible. Only an old Enterprise Server page says so. The design does not
  depend on it — both outcomes keep the commits in ancestry.

## Decisions

**D1. One entry per branch; `mode` is a mode or a list; `source` is another line's `id`.**

```json
"landing_lines": [
  { "id": "dev",     "remote": "origin", "branch": "integration/dev",          "mode": "stack" },
  { "id": "release", "remote": "origin", "branch": "integration/release-line", "mode": "pr", "source": "dev" }
]
```
```json
"landing_lines": [ { "id": "main", "remote": "origin", "branch": "main", "mode": ["stack", "pr"] } ]
```

- A line is a branch. The `id` is what a milestone's `landed[]` names, so one branch serving
  both modes counts once in the closing quantifier.
- `mode` lists the modes this line is the declared target of. The first member is the default a
  bare `/slice` resolves for that line, so a single-string `mode` means exactly what it means
  today.
- `source` is read only when the resolved mode is `pr`. Absent means the work ref.
- Rejected, two entries for one branch (one per mode): `reconcile` resolves a target to
  `map(select(.remote == $r and .branch == $b)) | .[0].id`, so the second entry never receives a
  `landed[]` entry and the milestone never closes.
- Rejected, a separate mode-to-line map beside `landing_lines`: two declarations that must agree.
- Rejected, a literal `<remote>/<branch>` as `source`: it would admit a source the closing
  quantifier has never heard of.
- Rejected, a `--from <line>` flag: excluded by the task, and it would make the two typed
  commands differ between repositories.

**D2. The declaration gives each mode its target.** When the invocation names a flag and exactly
one declared line lists that mode, STEP 2 prints that line as the target instead of asking. Zero
or several such lines fall through to today's candidate set unchanged. A repository declaring
nothing behaves as today.

**D3. The promote trigger is the resolved target's own entry.** Resolved mode `pr` and a target
whose declared entry carries `source` means a promoted series, however the target was chosen. An
unresolvable `source` (unknown id, or the line's own id) is a named refusal, never a silent
fall-back to a work-ref cut — the fall-back would open a 439-commit cut against a release line.

**D4. A promoted series document adds one top-level object, `source`, shaped like `target`.**

```json
"target":   { "remote": "origin", "branch": "integration/release-line", "commit": "…" },
"source":   { "line": "dev", "remote": "origin", "branch": "integration/dev", "commit": "<pin>" },
"work_ref": { "name": "integration/work", "commit": "…" },
"landing_mode": "pr", "not_landing": [],
"slices": [ { "id": "W1", "title": "<commit subject>", "cut_commit": "<dev's own sha>", "state": "proposed" } ]
```

- `source` is written once, at the first durable write, on the same footing as `landing_mode`. A
  document is self-describing: `build`, `status` and `reconcile` never re-read the declaration.
- `work_ref` means, for every series, **the branch `/slice` was typed on**. For a cut series it
  is also where content is read. For a promoted series its tree is never read.
- **The pinned commit of a promoted series is `source.commit`**: the source line's tip when the
  series was approved. `check` and `build` validate against the pin; `status` and `reconcile`
  read the live line. A commit landing on the source line mid-run belongs to the next series.
- A source line resolves exactly as a target does: remote-tracking ref first, then the local
  branch, then the recorded commit. What is promoted is therefore what was pushed.
- Rejected, `work_ref` = the source line: true to the vocabulary's "where content is read from",
  but it breaks four lookups in three files (one of them a security hook) to serve one reader.

**D5. A promoted slice is a `cut_commit` slice in a document that declares `source`.** No new
slice field. In such a document `cut_commit` is the commit to adopt rather than a tree to cut:
`build` sets `commit = cut_commit` and moves the ref there by compare-and-swap. Slices may be any
ordered subsequence of the source's first-parent chain, so folding two adjacent commits into one
request, or promoting only a prefix, needs no extra mechanism.

**D6. The ancestry refusal does not apply to a promoted series.** It is replaced by first-parent
membership of each `cut_commit` in the source pin, plus a disclosed count of target-only commits
split into "merge commits whose tree equals a promoted commit" (expected) and "others" (the
merge result will differ from what the source line tested).

**D7. Dependent chain, unchanged.** No second base policy.

**D8. `merged` means "in the target's ancestry" for a promoted slice — nothing else.** A slice
whose content is on the target but whose commit is not is reported by name on every `status` and
`reconcile` run, is not marked merged, and writes no `landed[]` entry. The path's whole claim is
commit identity; recording a squash as landed would assert the one thing that did not happen. The
remedy is stated with it: merging any later slice of the series (or the source tip) with a merge
commit puts every earlier commit back in ancestry, after which they all mark merged.

**D9. Titles from the commit, ids from the milestone, bodies regenerated.** Title: the commit
subject. Id, first match: a durable series document slice whose `commit` equals the sha; the one
milestone whose `title` equals the subject; `c<7 hex>`. Body: assembled mechanically by a
promoted variant of the existing template — not copied from a stack body. A stack body was never
sent anywhere, so it holds no hand edits worth carrying, and the promoted body needs two lines a
stack body lacks.

**D10. No user decision is required.** Every question the task put to research has an answer
derivable from the artifacts.

## Recommendations

### 1. Declaration reader (`core/scripts/lib/batch-admission-lib.sh`)

- Accept `mode` as a string or a non-empty array of `pr`/`squash`/`stack`. Emit both `mode` (the
  first member, canonicalized — every existing consumer keeps reading it) and `modes`.
- Pass `source` through when it is a non-empty string; do not resolve it here, so a mistyped
  source cannot drop a line from the closing quantifier.
- Drop, with the existing named warning, an entry repeating an earlier entry's `id` or
  `(remote, branch)`. This is what enforces "one branch, one line".
- Update `repo-level-declarations.md`'s `landing_lines` section and
  `test-batch-admission-lib.sh` in the same phase.

### 2. `slice-series.sh`

| Site | Change |
|---|---|
| new `promote --work-ref <ref> --target <remote>/<branch> --source <remote>/<branch> [--source-line <id>]` | Read-only, mirroring `narrow`: prints `{"document": …, "report": …}` and writes nothing. Walks `git rev-list --first-parent --reverse <target>..<source>`, resolves each id per D9, and reports per-commit size, id provenance, and the target-only count. Zero commits prints `nothing to promote`. |
| `ss_resolve_commits` | When the document has `source`, set `SS_WORK_COMMIT` from it (`pin`: recorded commit first; default: live line first). Share `ss_resolve_target_commit`'s body through one parameterized helper. The two `work_ref` resolvers stay untouched. |
| `check` / `build` validation | With `source`: skip `ss_check_ancestor`; add one function that requires every slice to declare `cut_commit` on the pin's first-parent chain, no `paths`, no `content_commit`, and an empty `not_landing` — one new refusal, `44 promoted_series_shape` — and prints the target-only disclosure. Everything else runs as it does for any commit-cut document. |
| `build` | In the existing commit-cut arm, when the document has `source`: `new_commit=<cut_commit>`, no `ss_cut_commit_tree`, no `commit-tree`. The compare-and-swap, the document update, `base_slice` and the body write are shared. A ref already at that commit is a reported no-op. |
| `status` | With `source`: `merged` by `git merge-base --is-ancestor`; `rebuild_due=no` and `own_path_drift=no` always; one new trailing field `landed=<ancestry|content|no>`, where `content` with `merged=no` is the squash case. |
| `reconcile` | With `source`: the same ancestry test in place of the two content routes; the squash case prints `SLICE <series> <id> content on <target>, commit not in its ancestry (squash or rebase merge)` and writes nothing. Write `landed[]` for a merged id whose milestone is already closed too — only the close transition stays gated on `progress.status`. `validate-state.sh` already reports a closed milestone whose `landed[]` misses a declared line as stale, so the store expects this. |
| `ss_write_pr_body_if_absent` | A promoted variant: replace the "No per-slice check ran" line with `This request's head is <sha>, a commit already on <source branch>; nothing was rebuilt for it.` and add `Merge with a merge commit. A squash or rebase merge lands this content but not this commit.` Skip a member whose title is empty (defect 3). |

The forbidden-verb assertion is unaffected: the additions use `rev-list`, `merge-base` and
`update-ref` only.

### 3. `commands/slice.md`

- **Vocabulary**: add *Source* ("the declared line a `--pr` series takes its commits from;
  absent, the work ref") and restate *Work ref* as the branch the command runs on.
- **STEP 1**: unchanged. The admission check is no longer an obstacle — the source line is never
  checked out.
- **STEP 2**: add the declared-target rule (D2) ahead of the candidate set; measure a promoted
  target against its source, not the work ref; print one line,
  `source     <line id> (<remote>/<branch>) at <sha>` or `source     the work ref`.
- **STEP 3**: for a promoted run print `review skipped: a promoted series carries existing
  commits; nothing here can be revised` — the pass's fixes commit to the work ref and cannot
  change what is promoted.
- **STEP 4**: a promoted run replaces the unit-set walk with one `promote` call, then `check`,
  then the same proposal table (`cut_commit` column reading `adopts <short sha>`). "revise"
  accepts folding adjacent commits or dropping a tail, nothing else.
- **STEP 5**: unchanged flow. Print the merge-method constraint beside the retarget cost, and
  one advisory line from `gh repo view --json mergeCommitAllowed,deleteBranchOnMerge` when the
  forge is GitHub.
- **STEP 6**: item 4 cannot fire; item 10's "stale target" line is suppressed for a promoted
  series (divergence after a merge commit is expected); add the squash line from `status`.
- **STEP 7**: unchanged.

### 4. Grant surface

- `hooks/please-grant.sh`: no functional change. Its mint arm finds the document by
  `work_ref.name` = the current branch and `landing_mode` = `pr`, both true of a promoted series
  under D4. Add a `test-please-grant.sh` case that mints and matches for a `source`-bearing
  document from the integration branch.
- `core/scripts/lib/push-grant-lib.sh`, recommended and separable: have
  `pg_series_pinned_commit` prefer `.source.commit` when present (about six lines). Mint and
  match both call it, so they stay consistent, and the contract sentence "the grant binds to the
  commit `check`/`build` validated against" stays true without an exception clause. Leaving it
  out still mints and matches (verified); it only leaves that sentence inexact.

### 5. Contracts

- `slice-landing-modes.md`: a "Promoted series" section — the trigger, the `source` object, the
  pin, adopt-not-build, ancestry-not-content, the merge-method table from the fixture, and the
  dependent-chain cost with the branch-deletion retarget.
- `slice-pr-body-contract.md`: the promoted variant's two lines and the empty-title skip.

### Suggested phases

1. Reader, its doc and its suite (core).
2. `slice-series.sh`: `promote`, resolver, validation, `build` adopt arm; Fixture A and B tests.
3. `slice-series.sh`: `status`, `reconcile`, body variant; ancestry, squash and `landed[]` tests.
4. `commands/slice.md` and both contracts; static assertions re-synchronized.
5. Grant test, the optional pin preference, and the full suites.

Phase 2 depends on 1; 3 and 4 depend on 2; 5 is last.

### Size

The description's "+400" is the description's own figure [CARRIED-UNVERIFIED: task 938
description]. Counted against the sites above: reader about 35, `slice-series.sh` about 230,
`commands/slice.md` about 60, contracts about 55, declaration doc about 25, tests about 240,
grant lib about 6 — roughly 650 net, of which about 410 is not test code.

### Test cases the DONE-WHEN list implies

| DONE-WHEN | Assertion |
|---|---|
| Fixture A | A declaration with no `source`: `--stack` and `--pr` documents against one target `check` and `build` byte-identically to today |
| Fixture B | N first-parent commits ahead: `promote` emits N slices whose `cut_commit` are the line's own shas; after `build`, each ref equals its sha and the object count is unchanged |
| Grant | With HEAD on the integration branch, the mint arm selects the promoted document and `pg_grant_find_match` matches a `slice/<series>/<id>` push |
| Ancestry | After a merge-commit landing: `status` `merged=yes landed=ancestry`, `reconcile` marks it and writes the pr line's `landed[]` |
| Squash | After a squash landing: `merged=no landed=content`, the named line, no write |
| Static | The existing forbidden-verb grep, re-run |

## Risks & Mitigations

- **Declaring the lines changes closing semantics in the consumer repository, and the stack
  line's `id` matters.** Thirteen closed milestones (re-counted) carry a `landed[]` entry for the
  stack line only, keyed by the literal `origin/integration/dev` in both `line` and `target`.
  `milestone_landed_on_line` matches a declared `id` against `line` or `target`, so those entries
  count for the stack line only if its declared `id` IS that literal; under a short id such as
  `dev` all thirteen would read as landed on no declared line. Mitigation: declare the stack line
  with `"id": "origin/integration/dev"` in that repository, or rewrite the thirteen `line` values
  once. Either way `validate-state.sh` will report the thirteen as stale against the pr line until
  they land there; the `reconcile` change in Recommendation 2 writes that entry as each promoted
  slice merges.
- **STEP 4 may re-draft, for the stack line, a milestone already landed there** once two lines
  are declared (read from the command text, not run). Mitigation: decide in planning whether the
  per-line subtraction belongs to this task or a follow-up; it is a precondition for using the
  promote path in a two-line repository without noise.
- **Nothing can stop a squash.** `/please merge <n>` grants any method. Mitigation: the body
  line, the STEP 5 statement, the advisory merge-settings read, and the named squash line with
  its remedy.
- **Two `pr` series in flight from one work ref mint nothing** (the arm requires exactly one).
  Pre-existing; a cut series against another target beside a promoted one would hit it.
  Unchanged here; name it in the contract.
- **A merged predecessor's remote branch left undeleted** leaves dependents pointing at it until
  STEP 6 item 10's retarget. Mitigation: the advisory `deleteBranchOnMerge` read, and the
  existing `/please delete remote branch` grant.
- **GitHub's native stacked-request feature rebases the next request after a merge**, which
  would rewrite a promoted commit. The series must stay ordinary requests with explicit bases;
  nothing here registers a native stack.
- **`--local-greenness` over adopted commits is unexamined.** `slice-greenness.sh` was not read
  this round; confirm it takes a slice's recorded commit as given before relying on it.
- **Defect 1 (`rebuild_due` on commit-cut chains) is live for today's default `--pr` grain.** The
  promoted arm sidesteps it; the general fix is outside this task and worth its own.

## Context Extension Recommendations

none (meta task)

## Appendix

**Fixture scripts** (session scratchpad, disposable):
`/tmp/claude-1000/-home-benjamin--config-nvim/aaf26aeb-df03-4d57-8ec9-f7b15469fb85/scratchpad/fixture.sh`,
`.../scratchpad/exp1.sh`, `.../scratchpad/exp2.sh`.

**Files read**: `git/commands/slice.md` (whole); `git/scripts/slice-series.sh` (header, schema,
resolvers, `check`, commit-cut tree, body writer, `merge-up`, `build`, content tests, `status`,
`reconcile`, `landing-mode`); `git/hooks/please-grant.sh` (mint arms, pin binding);
`git/context/contracts/slice-landing-modes.md`, `slice-pr-body-contract.md` (whole);
`core/scripts/lib/batch-admission-lib.sh` (`landing_lines` reader);
`core/scripts/lib/push-grant-lib.sh` (series helpers, matcher);
`core/scripts/lib/milestone-maturity-lib.sh` (per-line predicates);
`core/context/standards/repo-level-declarations.md` (`integration_branch`, `landing_lines`, the
landing-mode record).

**Not read**: `slice-greenness.sh`, `slice-ci-tracker.sh`, `slice-gate-forecast.sh`,
`guard-git-push.sh`, `git-push-granted.sh` beyond a grep.

**Web queries**: GitHub merge methods and new SHAs under rebase-merge; base retargeting when a
merged request's head branch is deleted.
