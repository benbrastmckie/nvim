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
`mode=<pr|squash> source=<last-used|declared|last-used-legacy|default>`:

1. `.lines["<ref>|<remote>/<branch>"]` — `source=last-used`.
2. The matching `landing_lines` repo-level declaration entry's own `mode`
   (`../../../core/context/standards/repo-level-declarations.md`) — `source=declared`.
3. The legacy top-level `.mode` key — `source=last-used-legacy`.
4. `pr` — `source=default`.

`landing-mode set --work-ref <ref> --target <remote>/<branch> <mode>` writes ONLY that one
`.lines` entry, read-modify-write, leaving the legacy `.mode` key and every other `.lines` entry
untouched. This is what lets a `pr` series against one target and a `squash` series against
another coexist from the same work ref: each landing line's remembered mode is independent, and
neither the lookup (`series-find --work-ref <ref> --target <remote>/<branch>`) nor the
remembered-mode record binds the other line's series.

## Finding "The" In-Flight Series Before a Target Is Chosen

`/slice` is multi-landing-line-aware: a repository can declare more than one landing line (the
`landing_lines` repo-level declaration, `../../../core/context/standards/repo-level-declarations.md`),
and the in-flight-series candidate set offered at STEP 2's target prompt is built by PROBING
every declared line, never by a single work-ref-only glob:

1. Enumerate `batch_admission_landing_lines .` — the declared array of `{id, remote, branch,
   mode}` entries, with `mode` already canonicalized `"stack"` -> `"squash"` on read.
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
<remote>/<branch>`'s four-step order (`last-used` -> `declared` -> `last-used-legacy` ->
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

**The cut is from the pinned work commit.** `check` and `build` resolve `work_ref.commit` — the
commit fixed when the series was approved — before `work_ref.name`, so a commit landing on the
work ref mid-run changes nothing about an already-approved series. `status`, `next` and
`reconcile` resolve the moving tip instead: they report current reality.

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
| What marks a slice merged | The same `reconcile` content test as `--stack`, plus the forge's own state once a request is opened. |
| Requests opened | One per pushed slice, in the same run. `gh pr create` / `glab mr create` are not hook-guarded, so no grant is consumed when a request is opened — the prohibition on an agent opening one holds by rule, not by hook. |

**The grant.** `push_slice_series` is a new action class, not a new grammar form on an existing
one. Its stored `REF` is the wildcard pattern `slice/<series_id>/*`, matched against a concrete
ref at consume time; its `HEAD_SHA` binds to the series' PINNED WORK COMMIT, resolved from that
series' own document by `pg_series_pinned_commit`, identically at mint and match time.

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
