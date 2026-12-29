# Slice Landing Modes

**Purpose**: State, once and in one place, the landing model both `/slice` modes implement — for
each mode, what is pushed, by whom, under what grant, and what marks a slice merged. Before this
note the model lived only inside `commands/slice.md` and `scripts/slice-series.sh`'s own schema
comment, and had to be reconstructed by reading both.
**Audience**: anyone changing `/slice`, the push-grant surface, or the series-document schema.
**Related**: `context/patterns/ref-plumbing-landing.md` (the `commit-tree` + compare-and-swap
idiom both modes build refs with), `../../../core/rules/pr-prohibition.md` (the prohibition and
its scoped exceptions), `../../../core/context/standards/push-consent-relay.md` (how a dispatched
agent relays a push that needs a human's typed line),
`../../../core/context/standards/repo-level-declarations.md` (the per-repo landing-mode record).

---

## The Flag, the Stored Value, and Why They Differ

| | `--pr` | `--stack` |
|---|---|---|
| Flag typed by the operator | `--pr` | `--stack` |
| Value stored in the series document's `landing_mode` | `"pr"` | `"squash"` |
| Value stored in `specs/.orchestration/slice-landing-mode.json` | `"pr"` | `"squash"` |
| Also accepted on read | — | `"stack"` |
| Value stored at a `.lines["<work ref>\|<remote>/<branch>"]` key (per landing line) | `"pr"` | `"squash"` |

The non-request mode's flag and stored value read differently on purpose.
`ss_check_landing_mode` refuses an unrecognised `landing_mode` outright (exit `10`), so changing
the stored value would make every series document and preference record written before the
rename unloadable — a worse failure than two spellings. `slice-series.sh` accepts `"stack"` on
read and canonicalizes it to `"squash"` on write, so a hand-written record using the flag's
spelling loads rather than bricking.

Both values resolve to one canonical internal mode (`SS_LANDING_MODE`), and an unrecognised
value is still a named refusal rather than a silent default to `pr`.

### The Keyed Record: One File, Two Independent Stores

`specs/.orchestration/slice-landing-mode.json` carries two independent stores inside one JSON
object, since the landing line — the `(work ref, target)` pair — is now the key for "which mode
was last used here", not the work ref alone:

- **The legacy top-level `.mode` key.** Read and written only by the bare
  `slice-series.sh landing-mode get` / `landing-mode set <mode>` forms, byte-identical to before
  the per-line keying landed. No existing record bricks and no migration pass is needed.
- **The `.lines` map**, keyed `"<work ref>|<remote>/<branch>"`, one entry per landing line. Read
  and written only by the `--work-ref <ref> --target <remote>/<branch>`-qualified forms.

`landing-mode get --work-ref <ref> --target <remote>/<branch>` resolves in this order, printing
`mode=<pr|squash> source=<declared|last-used|last-used-legacy|default>`:

1. The matching `landing_lines` repo-level declaration entry's own `mode`
   (`../../../core/context/standards/repo-level-declarations.md`) — `source=declared`.
2. `.lines["<ref>|<remote>/<branch>"]` — `source=last-used`.
3. The legacy top-level `.mode` key — `source=last-used-legacy`.
4. `pr` — `source=default`.

A declared line outranks a last-used record for the same line: the declaration is the
repository's stated answer, the record only what was typed last. A stale record therefore
cannot override a configured line; it still decides for a target no line declares.

`landing-mode set --work-ref <ref> --target <remote>/<branch> <mode>` writes ONLY that one
`.lines` entry, read-modify-write, leaving the legacy `.mode` key and every other `.lines` entry
untouched. This is what lets a `pr` series against one target and a `squash` series against
another coexist from the same work ref: each landing line's remembered mode is independent, and
neither the lookup (`series-find --work-ref <ref> --target <remote>/<branch>`) nor the
remembered-mode record binds the other line's series.

## Configured Lines

Where each mode draws from and lands is a declared pair, read on every flagged invocation and
asked for once.

| Mode | Draws from | Lands on |
|---|---|---|
| `--stack` | The declared `integration_branch`, the only branch `/slice` admits. Printed, never asked. | The one declared line listing `stack`. |
| `--pr` | The work ref, or the `--stack` line when the request line's entry names it as `source`. | The one declared line listing `pr`. |

**`/slice --config` asks three questions in one pass**: the line `--stack` lands on, where
`--pr` takes its commits from, and the line `--pr` submits to. Each target question offers `not
used here`, which leaves that mode undeclared. With nothing to change it prints the current
pairs. A `/slice --pr` or `/slice --stack` whose mode is undeclared runs the same step before
its target is resolved, asking only the questions not yet answered, then saves and continues.
Once a mode is declared its target is printed, never asked. A description naming another branch
beside the flag is that invocation's target only: neither the declaration nor the per-line
record is written for it. An invocation naming neither flag names no mode, so it keeps the
candidate question.

**What is written.** `slice-series.sh config set` writes the answers into the `landing_lines`
member of `.claude-extensions.json`, the store `reconcile` and the target resolution read.
There is no second store. One branch serving both modes is one entry; a stack line feeding a
request line is two:

```json
"landing_lines": [
  { "id": "origin/integration/dev", "remote": "origin", "branch": "integration/dev", "mode": ["stack", "pr"] }
]
```

```json
"landing_lines": [
  { "id": "origin/integration/dev", "remote": "origin", "branch": "integration/dev", "mode": "stack" },
  { "id": "origin/integration/release-line", "remote": "origin", "branch": "integration/release-line", "mode": "pr", "source": "origin/integration/dev" }
]
```

A line the step creates takes the literal `<remote>/<branch>` as its `id`, the value `reconcile`
records in `landed[]` for a target no line declares, so declaring a line this way orphans no
existing entry. An entry that already exists keeps its `id` and every key the step does not set,
which is how a hand-authored declaration stays valid. The write is a text splice over that one
member: the member's span is located by a JSON tokenizer, and nothing is renamed over the file
unless the result parses, equals the original with only that member reassigned, and is echoed
entry for entry by `batch_admission_landing_lines` with no warning. Every other byte of the file
is left as it was. The command then commits the file alone, by path, when it is tracked and was
clean before the write, and says so in one line when it leaves it uncommitted. Nothing is
pushed.

**Three refusals, each writing nothing.**

- `46 stack_target_is_integration_branch` — the `--stack` answer names the declared
  `integration_branch`. Stack mode moves the local ref of its target, which `build` refuses
  (`42`) while that branch is checked out.
- `47 pr_target_is_its_source` — `--pr` would take its commits from the line it submits to: its
  source is the `--stack` line and both answers name the same line.
- `48 declaration_unwritable` — no declaration file, a file that is not a JSON object, a failed
  check of the spliced result, or a file that changed while the write was prepared.

**The candidates are marked, and the marks are advisory.** The command reads the forge once —
the operator's permission on the repository and each branch's protection — and hands the raw
answer to `slice-series.sh config candidates`, which makes no forge call of its own. A branch is
withheld as the `--stack` target for one of three reasons: `integration-branch`,
`no-push-permission`, `no-direct-push`. When the forge cannot be asked, one line says so and
every branch is selectable, the integration branch excepted. `config set` consults none of this.

**A series in flight keeps its recorded target and mode.** No series document is rewritten when
a pair changes. `config get` and `config set` name each unfinished series that does not sit on
its mode's declared pair, as `SERIES <series_id> mode=<m> target=<remote>/<branch>
left_behind=yes`, and the command prints the typed line that continues it: `/slice --<mode>
<remote>/<branch>`. One series per mode per work ref can push at a time, since each mint
requires exactly one in-flight document of its mode.

**With a flag named, an unfinished series on the resolved line continues without a question.**
The target is resolved first — declared, just configured, or named in the description — then
`series-find` runs on that exact line, and a result with fewer merged than total goes straight
to the continue step. The second typed line of either workflow is therefore the same line as the
first. The series-lock refusal still fires when the flag disagrees with that series' mode.
Re-cutting an unfinished series is reached through `/slice` with neither flag.

**`--config` beside `--pr` or `--stack` is refused, and the refusal cannot un-mint.**
`hooks/please-grant.sh` runs when the line is typed and mints on the `--pr` or `--stack` word
before the command reads its arguments. `/slice --config` alone matches no mint prefix. The
refused combination may leave a grant behind; the command never spends it and it expires.

## Finding "The" In-Flight Series Before a Target Is Chosen

`/slice` is multi-landing-line-aware: a repository can declare more than one landing line (the
`landing_lines` repo-level declaration, `../../../core/context/standards/repo-level-declarations.md`),
and the in-flight-series candidate set offered at STEP 2's target prompt — the prompt an
invocation naming neither flag reaches — is built by PROBING every declared line, never by a
single work-ref-only glob:

1. Enumerate `batch_admission_landing_lines .` — the declared array, one entry per branch:
   `{id, remote, branch, mode, modes}` and, on a request line that takes another line's
   commits, `source`. `modes` is the canonical list of modes the branch is the declared target
   of (`"stack"` read as `"squash"`), and `mode` is its first member.
2. For each declared `(remote, branch)` pair, run
   `slice-series.sh series-find --work-ref <work_ref> --target <remote>/<branch>`. Every result
   other than `series=none` is offered as its own `continue <series_id>` candidate, one per
   landing line that actually has a series in flight for this work ref.
3. **Fail-open degrade for an undeclaring repository.** A repository declaring no
   `landing_lines` at all — `batch_admission_landing_lines` then echoes nothing — degrades by
   construction to the single-match detection `/slice` has always used: list
   `specs/.orchestration/slices/*.json`, keep the one whose `.work_ref.name` resolves live to the
   work ref and whose series is not fully `merged`/closed. No undeclaring repository regresses.

**The series-lock refusal keys on the `(work ref, target)` survivor, never on the work ref
alone.** Once a fresh target is chosen (not a `continue` candidate), the mode is resolved in
order — the invocation's own named flag; else that exact target's own `series-find` result's
`mode=` field, when a series is in flight on it; else `landing-mode get --work-ref <ref> --target
<remote>/<branch>`'s four-step order (`declared` -> `last-used` -> `last-used-legacy` ->
`default`) — and the refusal fires only when a flag disagrees with the in-flight series found AT
THAT EXACT TARGET. This is what makes a `pr` series on one line and a `--stack` cut against
another coexist: a series locked to a mode on landing line A never refuses a flag choice made
against landing line B, because the lookup that could refuse it was never run against B's
target at all.

## What Both Modes Share

**The tree cut is identical.** Slice *k* is built as one commit on slice *k-1*'s own built
commit, the first of a chain on the target tip, by `git commit-tree` over a tree
`ss_overlay_slice_tree` assembles in a private index. Every slice ref is moved by the
three-argument compare-and-swap `git update-ref` — never `-f`, never the two-argument form.
`slice-series.sh` calls no `git push`, `checkout`, `switch`, `merge`, `rebase`, or forge write
verb at all, and its own suite asserts that statically over the file's non-comment lines.

**One invocation evaluates every candidate.** Every non-closed `roadmap_milestones` entry is
evaluated, every ready one is drafted as a slice, and a refusing candidate is reported with its
clause and blocks nothing. The modes differ in what is PUSHED, never in which content belongs to
which slice.

**The cut is from the pin.** `check` and `build` resolve `work_ref.commit` — the commit fixed
when the series was approved — before `work_ref.name`, so a commit landing on the work ref
mid-run changes nothing about an already-approved series. `status`, `next` and `reconcile`
resolve the moving tip instead: they report current reality. A promoted series (below) has the
same two resolutions over a different object: its pin is `source.commit`, the source line's tip
at approval, and its moving tip is the live source line. In every series the pin is the commit
`check` and `build` validated against, and it is what the `--pr` push grant binds to.

## `--stack`

| Question | Answer |
|---|---|
| What is pushed | The TARGET branch, once, for the whole series. No slice branch is ever pushed. |
| Who pushes it | The command itself, inside the NEXT typed `/slice --stack` invocation — the one that follows the build invocation which just advanced the target. |
| Under what grant | A dedicated `push_slice_stack` class, minted only by a typed `/slice --stack` (the ref is an ordinary branch name with no `src:dst` colon in it, which is why no wildcard-pattern class was needed here, unlike `push_slice_series`). |
| How many typed lines per series | ONE — `/slice --stack` itself, run again after the build, which mints the grant and performs the push in that same invocation. |
| What marks a slice merged | `reconcile`'s content test: the slice's declared paths are byte-identical at the target. With a local ref present the test runs at the slice's own built commit (`via=ref`); with no local ref it runs at the work ref over the same pathspec set (`via=content`). |
| Requests opened | None. The reviewer pool, the per-slice body gate, and the base-retarget step are all unreachable in this mode. |

**The local target advance.** After building every ready slice, `build` fast-forwards
`refs/heads/<target branch>` onto the LAST built slice's commit, by compare-and-swap, serialized
under `task-lock.sh`'s commit mutex. Three refusals, never a force:

- `42 target_checked_out_in_worktree` — the target branch is checked out in some worktree.
  Moving a ref under a checked-out branch makes every differing path read as an uncommitted
  change nobody made.
- `43 target_advance_not_fast_forward` — the local target has diverged from the resolved target.
- `30 ref_compare_and_swap_conflict` — the ref moved between the read and the write.

Skipped entirely under `build --only <id>`, which materializes one slice and must not imply the
whole chain has landed.

**Why no force push can arise.** Not because anything withholds a stacked base — the gate that
did that produced exactly one landed slice per invocation and is gone — but because the mode
pushes no slice branch at all, whoever or whatever performs the one push it does make. There is
no remote slice ref whose history a rebuilt predecessor could diverge from, and the
`push_slice_stack` grant itself is frozen at `FORCE="0"` at mint time, so even that one push
(the target) is never force-authorizable.

**The once-per-series merge-up.** A stack landing puts a new commit on the target that is a
content subset of the work ref and NOT in its ancestry, so `check`'s ancestry test refuses
(`22 target_not_ancestor`) every later cut until the target is absorbed back.
`slice-series.sh merge-up` performs that absorption, once per series:

```
git commit-tree <work>^{tree} -p <work> -p <target>
git update-ref refs/heads/<work> <new> <old>
```

Two parents, ONE tree — the work ref's own. It is not a content merge and cannot conflict; a
plain `git merge` of the same two commits conflicted on 15 files in the measured series, and
`git merge` is forbidden outright by `context/patterns/ref-plumbing-landing.md`. Keeping the work
ref's tree is also what makes the ref move safe while that branch is checked out, which it
normally is. A target already an ancestor of the work ref is a reported no-op that moves nothing.

## `--pr`

| Question | Answer |
|---|---|
| What is pushed | Every ready slice's own branch, `slice/<series_id>/<id>`. The target is never pushed by `/slice`. |
| Who pushes it | The command itself, inside the NEXT typed `/slice --pr` invocation — the one that follows the build invocation which minted this grant. |
| Under what grant | The series-scoped `push_slice_series` class, minted by a typed `/slice --pr`. |
| How many typed lines per series | ONE — `/slice --pr` itself, which mints one grant per unmerged slice and performs every one of those pushes in that same invocation. |
| What marks a slice merged | The same `reconcile` content test as `--stack`, plus the forge's own state once a request is opened. A promoted series is judged by ancestry instead; see "Promoted Series". |
| Requests opened | One per pushed slice, in the same run. `gh pr create` / `glab mr create` are not hook-guarded, so no grant is consumed when a request is opened — the prohibition on an agent opening one holds by rule, not by hook. |

**The grant.** `push_slice_series` is a new action class, not a new grammar form on an existing
one. Its stored `REF` is the wildcard pattern `slice/<series_id>/*`, matched against a concrete
ref at consume time; its `HEAD_SHA` binds to the series' PIN — the pinned work commit, or for a
promoted series the pinned source commit — resolved from that series' own document by
`pg_series_pinned_commit`, identically at mint and match time.

A `push_branch` grant could never have carried that wildcard, for two independent reasons:
`git rev-parse refs/heads/slice/<series>/*` resolves to nothing, so such a grant cannot mint at
all; and one bound `HEAD_SHA` cannot cover N differently-committed slice branches. `/tag`'s own
`refs/tags/*` wildcard works only because `push_tag` resolves `HEAD` instead.

Binding to the pin rather than to `HEAD` is what makes the grant survive the case it exists for:
a concurrent commit landing on the work ref moves `HEAD`, and a `HEAD`-bound grant would die on
exactly the invalidation the pin was introduced to tolerate.

**Multiplicity, and why it is still one authorization.** One typed `/slice --pr` mints one grant
per unmerged slice, each with its own file and its own HMAC. `pg_grant_consume` deletes each
grant and ledgers its HMAC, so N grants authorize at most N pushes and never N+1. A counted-uses
field was considered and rejected: it would widen a schema whose every field is "required exactly
once", with its own HMAC coverage to get right.

The per-grant ordinal written into `REQUEST_TEXT` is load-bearing, not decorative. The HMAC
covers the grant body's field content, so N grants with byte-identical fields would share ONE
HMAC and consuming the first would mark the whole set consumed. `REQUEST_TEXT` is HMAC-covered
and matched on by nothing, which is what lets the set be distinguished with no schema change.

**Bounds.** Every force form is categorically excluded for this class — not merely mismatched by
the `FORCE`-field equality the matcher already applies. The stored pattern admits only a concrete
slice ref inside its own series: never another series, never a nested id, never an ordinary
branch. The class's freshness window is its own (`PG_SERIES_EXPIRY_WINDOW`), longer than the
global default, because a review pass plus an approval plus ten pushes exceeds 600 seconds; the
global default is unchanged for every other class.

**The dependent-chain cost, stated up front.** A `--pr` series of dependent slices opens each
request against its predecessor's branch (`base_slice`), not against the target. Each time a
predecessor merges, its dependents' open requests must be retargeted to the target — STEP 6's
"A base retarget due" bullet offers it and STEP 7 performs it, only on an explicit yes. An
INDEPENDENT slice bases on the target directly and carries none of that cost. A ten-slice
dependent chain therefore costs up to nine retargets over the series' life; a ten-slice
independent set costs none.

## Promoted Series

A `--pr` series is *promoted* when its slices are another declared line's existing commits
rather than content cut from the work ref. It exists so that the commits a stack line tested are
the commits a release line reviews: the same objects, not a rebuild of their content.

**The trigger is the declaration, and only the declaration.** The target's own `landing_lines`
entry carries `source`, naming another declared line's `id`, and the resolved mode is `pr`.
No flag selects it, so `/slice --pr` and `/slice --stack` are the whole typed surface in a
repository with a source line and in one without. A `source` that is not a string, names no
declared line, or names its own line is refused by name at STEP 2 and never read as "no source":
the fall-back would open the work ref's whole history against a line declared to take another
line's commits.

**The series document says which kind it is.** A promoted document carries one more top-level
object, shaped like `target`:

```json
"target":   { "remote": "origin", "branch": "integration/release-line", "commit": "" },
"source":   { "line": "dev", "remote": "origin", "branch": "integration/dev", "commit": "<pin>" },
"work_ref": { "name": "integration/work", "commit": "<sha>" },
"landing_mode": "pr", "not_landing": [],
"slices": [ { "id": "W1", "title": "<commit subject>", "cut_commit": "<the source line's own sha>", "state": "proposed" } ]
```

`source` is written once, at the first durable write, on the same footing as `landing_mode`.
`build`, `status` and `reconcile` read the document and never re-read the declaration.

| Object | What it means in a promoted series |
|---|---|
| `work_ref` | The branch `/slice` was typed on — its meaning for identity in every series. `series-find`, `reconcile`'s currency test and the grant's mint key on it. Its tree is never read. |
| `source` | Where the commits come from. Resolved exactly as a target is: the remote-tracking ref, then the local branch, then the recorded commit. What is promoted is therefore what was pushed. |
| `source.commit` | The pin: the source line's tip when the series was approved. `check` and `build` validate against it; a commit landing on the source line afterwards belongs to the next series. |
| a slice's `cut_commit` | The commit the slice adopts. It must be on the pin's first-parent chain, so each slice was itself a tip of the source line. |

**Proposing.** `slice-series.sh promote` takes a skeleton (the document's top-level keys, a
`source`, no slices) and emits one slice per commit of
`git rev-list --first-parent --reverse <target>..<source>`. The excluded side follows every
parent, so a commit that reached the target through a merge commit's second parent is left out.
A title is the commit's subject. An id is the first of: the id a durable series document
recorded for that commit; the one roadmap milestone titled by that subject; `c` and seven hex
digits of the commit. Slices may be any ordered subsequence of the chain, so folding two
adjacent commits into one request, or promoting only a prefix, is an edit to the candidate and
needs no mechanism of its own.

**Adopt, not build.** `build` sets a promoted slice's `commit` to its `cut_commit` and creates
`slice/<series_id>/<id>` there by the same three-argument compare-and-swap every slice ref
moves by. No tree is cut and no commit object is written. Pushing such a branch sends a ref to
commits the remote already holds wherever the source line is itself pushed. A ref already at
its commit is a reported no-op. Nothing is held back from an adopted commit, which is why a
promoted document must declare an empty `not_landing` and no `paths`, `old_path_claims` or
`content_commit` (`44 promoted_series_shape`).

**The ancestry refusal does not apply.** A cut series refuses `22 target_not_ancestor` when the
target holds a commit the work ref does not. A promoted series reaches that state as soon as one
slice lands by a merge commit, and it is the healthy state, so neither that test nor the
matching arm of `37` runs. In its place `check` and `build` print one line, zeros shown as
zeros: `target_only=<n> promoted_merges=<m> other=<k>`. A promoted merge is a merge commit whose
tree equals the tree of a parent the source holds — what landing a slice by a merge commit
leaves. Every other target-only commit is counted under `other`, and a non-zero `other` means
the merged result will differ from what the source line tested.

**Ancestry, not content.** `merged` means, for a promoted slice, that its commit is in the
target's ancestry — nothing else. `status` reports it with one extra trailing field,
`landed=<ancestry|content|no>`, and `rebuild_due=no` and `own_path_drift=no` always: an adopted
commit is an existing object, so nothing can drift and there is nothing to re-derive.
`reconcile` marks such a slice merged `via=ancestry` and writes the request line's `landed[]`
entry. Where a milestone closed before the repository declared its second line, `reconcile`
writes that milestone's missing entry too, and nothing else about it.

**The merge method decides whether the lines reconverge.** Measured in a fixture: the first of a
source line's three commits, landed on the target three ways.

| Landing | `<target>..<source>`, first-parent, afterwards | The commit is in the target's ancestry | The target is an ancestor of the source | A request for the next commit shows |
|---|---|---|---|---|
| Merge commit | the 2 remaining commits | yes | no | 1 commit |
| Squash | all 3 again | no | no | 2 commits |
| Fast-forward | the 2 remaining commits | yes | yes | 1 commit |

A forge's rebase merge behaves as a squash does here: it writes new commits. Only a merge commit
(or a true fast-forward) keeps a promoted commit in the target's ancestry. `/slice` merges
nothing and cannot enforce the method, so it states it three times: in the request body, beside
the build output at STEP 5 (with an advisory read of the forge's merge settings where the forge
is GitHub), and by name when it sees the other outcome. A slice whose content is on the target
under a different commit reports `merged=no landed=content`; `reconcile` prints
`SLICE <series> <id> content on <target>, commit not in its ancestry (squash or rebase merge)`
on every run, marks nothing, and writes no `landed[]` entry — recording it as landed would
assert the one thing that did not happen. The remedy is stated with it: merging any later slice
of the series, or the source tip, with a merge commit puts every earlier commit back in
ancestry, after which they all mark merged.

**Bases: the dependent chain, with its cost.** A promoted series opens each request against its
predecessor's branch, as any chained `--pr` series does, so request *k* shows exactly its own
commit. Opening every request on the target instead would show commits 1..*k* cumulatively until
each merges. The chain costs up to one retarget per slice after the first as predecessors merge.
Where the forge deletes a merged request's head branch it retargets the open dependents to the
merged request's own base itself, and the cost is zero; STEP 5's advisory line reports whether
that setting is on.

**The grant.** A typed `/slice --pr` mints `push_slice_series` for a promoted series through the
lookup it uses for any `pr` series: the one `pr` document whose `work_ref.name` is the current
branch. The work tree stays on the integration branch throughout and the source line is never
checked out. The grant binds to `source.commit`.

**One `pr` series per work ref at a time.** That mint requires exactly one in-flight `pr`
document for the current branch and mints nothing when it finds two. A cut `pr` series against
one target and a promoted series against another, both in flight from one work ref, therefore
mint nothing until one of them finishes.

**A declared `id` must equal the `line` value existing `landed[]` entries carry.** A repository
that landed milestones before declaring its lines holds entries keyed by the literal
`<remote>/<branch>`. Declaring the source line under a different `id` reads every such milestone
as landed on no declared line. Declare it with the literal as its `id`, or rewrite the recorded
`line` values once. Either way each such milestone is missing the request line's entry until its
commit is promoted and merged there.

## What Neither Mode Does

- Neither pushes anything on the SAME invocation that built it — the mint hook fires before the
  build, so the push always waits for the next typed line. From there, each performs its own
  push itself, under its own grant: `/slice --pr` pushes every eligible slice; `/slice --stack`
  pushes the target once.
- Neither merges a request, retargets one without an explicit yes, or closes one.
- Neither rebases, restacks, or three-way-merges a slice commit. Every rebuild is a fresh overlay
  against the then-current base.
- Neither performs the target/work-ref reconciliation beyond the one tree-preserving merge-up
  above.
- `--config` is neither mode: it builds nothing, pushes nothing, opens nothing and mints no
  grant. Its one write is the `landing_lines` member, and its one commit is that file.
