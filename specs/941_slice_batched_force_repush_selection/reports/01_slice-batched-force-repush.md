# Research Report: Task #941

**Task**: 941 - Give /slice a batched, operator-selected force-with-lease re-push path
**Started**: 2026-12-30T06:16:23Z
**Completed**: 2026-12-30T06:41:00Z
**Effort**: Medium-to-large (one new grant class across 2 hooks + 1 wrapper + 1 library, 1 command step, 4 doc surfaces, 1 test suite)
**Dependencies**: None (no blocking predecessors; the eager-context ceiling is a constraint, not a dependency)
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/lib/push-grant-lib.sh`, `agent-system/extensions/core/hooks/guard-git-push.sh`, `agent-system/extensions/core/scripts/git-push-granted.sh`, `agent-system/extensions/git/hooks/please-grant.sh`, `agent-system/extensions/git/commands/slice.md`, `agent-system/extensions/git/scripts/slice-series.sh`, `agent-system/extensions/git/context/contracts/slice-landing-modes.md`, `agent-system/extensions/core/rules/pr-prohibition.md`, `agent-system/extensions/core/context/standards/push-consent-relay.md`, `agent-system/extensions/core/context/standards/interactive-selection.md`, `agent-system/extensions/git/scripts/tests/test-please-grant.sh`
- Live measurement: `pg_categorical_excluded` probed directly against the source-store library; `measure-eager-context.sh --check`; `test-please-grant.sh` baseline run
- No web search was needed — this is entirely an in-repo design question
**Artifacts**: - `specs/941_slice_batched_force_repush_selection/reports/01_slice-batched-force-repush.md`
**Standards**: report-format.md, subagent-return.md, source-store-deploy-boundary.md

## Executive Summary

- **The capability is genuinely missing, not prohibited, and the measurement confirms it with
  zero library loosening required.** Probed live against `push-grant-lib.sh`:
  `pg_categorical_excluded push_slice_force origin slice/s1/a lease ...` returns *admitted*
  (empty reason, rc=1) with no change to that function, while a bare force on any ref, a
  `--force-with-lease` on the default branch, and every force form under `push_slice_series` all
  stay refused. The new class needs no exclusion narrowed.
- **The design is structurally two-invocation, and the existing contract already says so.** The
  mint hook is `UserPromptSubmit` and fires before the agent's turn, so a grant cannot bind to a
  commit the same invocation's rebuild is about to produce.
  `slice-landing-modes.md`'s "What Neither Mode Does" already states this for both existing
  modes. The rebuild invocation names the next typed line; that next invocation mints from the
  now-advanced document and performs the batched push.
- **The per-slice commit binding needs NO new library resolver.** After `build`, `slice-series.sh`
  writes the new commit to both `refs/heads/slice/<sid>/<id>` and the document's own
  `.slices[].commit`. Because the new class's stored `REF` is a *concrete* slice ref (not a
  wildcard, unlike `push_slice_series`), `pg_grant_find_match`'s existing `refs/heads/<ref>`
  binding — today used by `push_branch` and `push_slice_stack` — already resolves exactly the
  freshly built commit. The change is adding the class name to that one conditional, not writing
  a `pg_slice_recorded_commit` sibling of `pg_series_pinned_commit`.
- **Two library functions DO need per-class extension, and both are easy to miss**:
  `pg_grant_revoke_scoped`'s hardcoded two-bucket rule (a multi-grant class placed in the
  singleton bucket would be wiped by the next unrelated `/please` mint), and
  `pg_grant_expiry_window` (600 s is too short for a selection question plus eight pushes;
  `push_slice_series` already carries its own 5400 s window for exactly this reason).
- **Hard blocker to plan around: the eager-context ceiling has 2 bytes of headroom.** Measured
  live at 83,598 B against `orchestrator-context-budget.json`'s `baseline_bytes` of 83,600 B. The
  required fourth scoped exception in `rules/pr-prohibition.md` (an eager-loaded rule) costs
  roughly 250-300 B. Either compact that file under the "delete only if already stated" rule or
  make a reviewed, dated baseline move — this is not optional slack.
- **Recommended mint token: `--repush`**, a sixth `please-grant.sh` mint source gated inside the
  existing `/slice` prefix arm beside `--pr` and `--stack`. It collides with none of
  `slice.md`'s five parsed flags.
- **Green baseline established**: `test-please-grant.sh` passes 96/96 today.

## Context & Scope

Researched: whether a new `push_slice_force` action class carrying `FORCE=lease` can be added
beside `push_slice_series` without loosening any existing bound; which library functions, hooks,
wrappers, command steps, docs and tests it touches; what the mint token must be; and what the
selection surface in `slice.md` STEP 6 item 4 should look like.

Explicitly in scope per the task description: revisiting the prior force carve-out. That
carve-out is recorded in three places and all three were read:
`push-grant-lib.sh`'s `pg_categorical_excluded` comment, `slice-landing-modes.md`'s `--pr`
Bounds paragraph, and `slice.md` STEP 6 item 4's "Already pushed" bullet. The carve-out's
*stated ground* is specific to `push_slice_series` — "one series-scoped grant covers N pushes
from a single typed prompt so admitting force there multiplies blast radius" — and nothing in it
generalizes to a class whose grants are minted one per slice and bound per slice. The sentence
that overreaches is `slice.md` STEP 6 item 4's "A force form is never grant-authorizable
(`push-grant-lib.sh`'s categorical exclusions refuse it outright)", which is false as a general
claim: `pg_grant_write` accepts `FORCE=lease`, `/please push <remote> <branch>
--force-with-lease` mints it today, and the exclusion that refuses *bare* force is a different
rule from the one that refuses force *under `push_slice_series`*.

Out of scope: `--stack` mode. A stack-mode series pushes no slice branch at all, so
`remote_ref` is always `absent` for its slices and a rebuilt-and-already-pushed slice cannot
arise. Also out of scope: promoted series — `status` reports `rebuild_due=no` for every slice of
one by construction, so the class applies only to a cut `--pr` series.

Constraint observed throughout: every edit target named below is a source-store path under
`agent-system/extensions/`, per `rules/source-store-deploy-boundary.md`. Nothing under
`.claude/**` is hand-edited; the deployed tree is regenerated by `deploy-headless.sh`.

## Findings

### Codebase Patterns

**The grant library's per-class extension points.** A new action class is wired at five places
in `push-grant-lib.sh`, and the first two are the only ones whose omission fails *loudly*:

1. `PG_ACTION_CLASSES` (the space-delimited registry). `pg_grant_verify` rejects any
   `ACTION_CLASS` not in this list, so an unregistered class cannot mint or verify at all — the
   fail-closed guard that makes the other wiring points safe to get wrong in review.
2. `please-grant.sh`'s own mint arm — what makes a class actually *mintable*. The library's own
   comment beside `PG_ACTION_CLASSES` names this reverse pointer explicitly.
3. `pg_grant_find_match`'s `HEAD_SHA`-binding conditional. Today three branches:
   `refs/heads/<ref>` for `push_branch` and `push_slice_stack`; `pg_series_pinned_commit` for
   `push_slice_series`; bare `HEAD` for everything else. **A new class that omits itself here
   silently lands in the bare-`HEAD` branch**, which is wrong for a slice ref and dies on any
   concurrent commit — a quiet failure, not a loud one.
4. `pg_grant_revoke_scoped`'s bucket rule — hardcoded, two buckets, `push_slice_series` alone in
   the series (multi-grant) bucket and literally every other class in the singleton bucket.
5. `pg_grant_expiry_window` — a single `if` naming `push_slice_series`; every other class gets
   the 600 s global.

**`pg_categorical_excluded`'s structure is already exactly right for this class.** Measured, not
inferred — probed against the live source-store library:

| class | ref | force | result |
|---|---|---|---|
| `push_slice_force` | `slice/s1/a` | `lease` | **admitted** (empty reason, rc=1) |
| `push_slice_force` | `slice/s1/a` | `bare` | refused: "bare --force/-f is never grant-authorizable, on any ref" |
| `push_slice_force` | `master` | `lease` | refused: "any force form (including --force-with-lease) on the default branch is never grant-authorizable" |
| `push_slice_series` | `slice/s1/*` | `lease` | refused: "a force form is never grant-authorizable for a series-scoped slice-branch push (push_slice_series)" |

The bare-force rule is class-blind and comes first; the `push_slice_series` force rule is keyed
on that one class name; the default-branch rule is force-keyed and class-blind. A fourth class
slots in between them untouched. The function needs **no edit at all**.

One consequence worth naming: `pg_is_default_branch` fails *closed* when the default branch
cannot be determined by either tier (remote `HEAD` symbolic-ref, then `init.defaultBranch`). In a
test fixture with neither, a `lease` grant of the new class would be refused for want of a
resolvable default-branch name. `make_fixture` in `test-please-grant.sh` already sets
`git config init.defaultBranch master`, so the existing fixture is fine — but a new fixture
written from scratch must do the same or its lease cases will refuse for the wrong reason.

**The per-slice commit is already recorded, and the simple binding already resolves it.**
`slice-series.sh`'s `build` writes, in one `jq` update,
`.commit = $commit | .base_commit = $base | .base_slice = $base_slice | .ref = $ref | .state =
$state`, and creates/moves `refs/heads/slice/<sid>/<id>` to the same commit.
`status` then reports `local_commit`, `remote_commit`, `local_matches_recorded` and
`remote_matches_recorded` per slice — which is where the old and new short SHAs for the
selection surface come from (`remote_commit` is the old, the recorded `.commit` / `local_commit`
is the new). Because `refs/heads/slice/<sid>/<id>` resolves and equals the recorded commit after
a build, the existing `push_branch` binding is sufficient; no new resolver function is needed.

**`.work_ref.commit` is written exactly once, at the series document's first durable write**
(`slice-series.sh` line ~2535; `slice.md` STEP 5 item 1). `build` never rewrites it. This is why
`pg_series_pinned_commit` is stable across rebuilds — and also why it is the *wrong* binding for
this class: it would not change when a slice is rebuilt, so one pin could authorize pushing any
commit the slice later held.

**The push path is doubly gated, and both gates need the new arm.**
`hooks/guard-git-push.sh` (a raw `git push` the agent types) and
`scripts/git-push-granted.sh` (the sanctioned wrapper `slice.md` actually calls) each try
`push_branch`, then `push_slice_series`, then `push_slice_stack`, then the open-argv
`git_command` fallback. Both of the two slice arms in the wrapper are gated
`[ "$force" = "0" ]`, so a `--force-with-lease` invocation reaches neither. The wrapper already
accepts `--force-with-lease` and already sets `force=lease`, so the new arm is an added
`[ "$force" = "lease" ]` branch, not a new flag.

Note on which gate actually fires in practice: `slice.md` invokes the wrapper as
`bash .claude/scripts/git-push-granted.sh ...`, whose command text contains no `git push`
substring, so `guard-git-push.sh`'s `PUSH_SEGMENTS` extraction finds nothing and the hook exits
0. The wrapper's own `pg_grant_consume` is the operative check for this command's pushes. The
hook's arm still matters for symmetry and for a raw typed push, exactly as the two existing slice
arms do.

**The manual escape hatch that exists today, and its cost.**
`/please push origin slice/<sid>/<id> --force-with-lease` mints a `push_branch` grant with
`FORCE=lease` bound to `refs/heads/slice/<sid>/<id>`. It works — the free-text grammar's
"Remote-branch form" regex accepts an optional trailing `--force-with-lease`. That is precisely
the N-hand-typed-lines cost the task exists to remove, and it is also the reason the task's
framing is right: the capability is reachable, just not *batched*, *selectable*, or *approved
once*.

**The selection surface's existing neighbour, and a standards divergence.** STEP 6 item 7's open
question already uses `AskUserQuestion` with `multiSelect: true`, and describes itself as
"chunked to at most 4 options per question (the documented 2-4 ceiling)". That does not match
`context/standards/interactive-selection.md`'s actual threshold model, which keys on two axes
(4 options per question **and** 1-4 questions per call) and requires, for any `N > 4`, a
single-select triage gate first — "Select all N items" / "Narrow by {axis}" / "Choose specific
items" / "Cancel" — then the `5 <= N <= 16` single-call packing tier. The measured eight-slice
case sits squarely in that tier. `slice.md` is not named in
`specs/archive/580_interactive_selection_option_ceiling/records/consumer-handoff.md`'s consumer
list, so this is an unmigrated consumer rather than a deliberate exception. The new question
should follow the standard, and the "Select all N items" triage option is a direct answer to the
task's own motivating complaint — it makes eight pushes one keystroke.

The standard also carries two rules the new question must observe: the **Accumulation Rule**
(union keyed by a stable item identifier carried in the option `description`, never by array
position) and the **Answer-Map Constraint** (questions packed into one call must carry distinct
`question` text or one answer is silently dropped).

**Mint-token availability.** `slice.md`'s argument parsing strips exactly `--review`,
`--local-greenness`, `--pr`, `--stack`, then `--config`. `please-grant.sh` recognises `--pr` and
`--stack` as whole words inside the `/slice*` prefix arm and mints nothing for anything else.
`--repush` collides with none of them. The existing mutual-exclusion refusal (`--pr` vs
`--stack`) and the `--config` refusal both print a sentence about an already-minted grant
expiring unspent; a new flag needs its own place in that ordering.

### External Resources

None consulted. This is an entirely in-repo design question about this system's own grant
library, command contract, and documentation surfaces; no external documentation bears on it and
no web search was performed.

### Generated/Derived Companion Surfaces

- **`.claude/**` (the whole deployed tree)** — generated by
  `.claude/scripts/deploy-headless.sh` from `agent-system/extensions/`. Every file this task
  edits has a deployed mirror that goes stale on the edit and is regenerated, never hand-patched
  (`rules/source-store-deploy-boundary.md`). The dispatch's own deploy-freshness block already
  reports the `lean` extension stale; this task's edits add `core` and `git` to that set until a
  redeploy. Bounded-wait idiom required:
  `timeout 540 bash .claude/scripts/deploy-headless.sh` with the Bash tool `timeout` parameter
  raised to 600000.
- **`.claude/CLAUDE.md`** — assembled from loaded extensions' merged sections; its own header says
  "generated automatically from loaded extensions. Do not edit directly." It carries
  `rules/pr-prohibition.md` only by reference, not inline, so a §3 edit does not change it — but
  the eager-context measurement below counts both.
- **`agent-system/extensions/git/index-entries.json`** — the `contracts/slice-landing-modes.md`
  entry's `summary` field is a long hand-authored prose paragraph that names the existing grant
  classes explicitly. It is **hand-authored, not regenerated**: nothing derives that summary from
  the contract file's content, so documenting the new class in
  `slice-landing-modes.md` without updating this summary leaves the index describing a contract
  that no longer matches. This is the one surface in this task that a generator will *not* fix.
- **`agent-system/extensions/core/context/config/orchestrator-context-budget.json`** — not
  generated, but a derived *record* of a measurement. Its `eager_load.measured_bytes` /
  `measured_at` are stale the moment an eager-loaded rule changes size, and its
  `baseline_bytes` is explicitly "a fixed recorded ceiling [that] must never be silently
  re-derived from a fresh measurement".
- **`specs/ROADMAP.md`** — generated from `roadmap_milestones`/`primary_goals`; read-only for
  this task, listed only so it is not mistaken for a hand-edit target.

No other coupled surface was found. `.claude-extensions.json` declares no
`coupled_generated_surfaces` array at all, so that advisory consult was a no-op here, as
`context/standards/repo-level-declarations.md` provides for.

## Recommendations

**1. Name the class `push_slice_force` and the mint token `--repush`.** Gate `--repush` inside
`please-grant.sh`'s existing `/slice[[:space:]]*` prefix arm as a sixth `MINT_SOURCE`
(`slice_repush`), matched as its own space-delimited word exactly as `--pr` and `--stack` are.
Keep the match anchored `startswith` — the hook's whole security property is that an
agent-relayed `<agent-message ...>` wrapper can never match a prefix check.

**2. Reuse the `refs/heads/<ref>` binding rather than writing a new resolver.** Add
`push_slice_force` to `pg_grant_find_match`'s existing
`[ "$action_class" = "push_branch" ] || [ "$action_class" = "push_slice_stack" ]` condition, and
mirror that in `please-grant.sh`'s own `HEAD_SHA` resolution. Then, **at mint time only**, refuse
to mint for a slice whose live `refs/heads/slice/<sid>/<id>` commit does not equal the
document's recorded `.slices[].commit` — that check is what makes "bound to its freshly built
commit" true, and it costs one `jq` read per slice instead of a new `pg_slice_recorded_commit`
function and a fourth matcher branch. A `pg_series_pinned_commit`-style resolver is the
alternative if a reviewer prefers the document to be the sole authority; it is more code for the
same guarantee.

**3. Mint one grant per *rebuilt-and-already-pushed, unmerged* slice — not per unmerged slice.**
The discovery predicate at mint time is: the one in-flight `pr`-mode series for the current work
ref (the `--pr` arm's existing per-branch lookup, reused verbatim), restricted to slices whose
`state` is not `merged`, whose local slice ref exists, and whose
`refs/remotes/<remote>/slice/<sid>/<id>` exists and differs from the recorded commit. That last
clause is the `status` row's `remote_ref=exists` + `remote_matches_recorded=no` pair, computed
the same way. Minting for a never-pushed slice would be wrong (that slice belongs to
`push_slice_series`) and minting for a merged one pointless. As with `push_slice_series`, vary
`REQUEST_TEXT` per grant with an ordinal — N byte-identical grant bodies share one HMAC and
consuming the first would ledger the whole set as consumed.

**4. Put the new class in the multi-grant bucket, and say so in the bucket comment.**
`pg_grant_revoke_scoped` currently derives `want_bucket` from a literal `push_slice_series`
comparison on both the minting class and each on-disk grant's own class. Left alone, a
`push_slice_force` grant lands in the singleton bucket, which means (a) the next unrelated
`/please push` mint wipes all N live force grants mid-selection, and (b) a `/slice --pr` mint
does *not* wipe them, leaving stale force grants live for the remainder of the window.
Recommend: rename the bucket predicate to a small helper (`pg_class_bucket <class>`) returning
`series` for both slice-multi classes and `singleton` otherwise. The consequence — a typed
`/slice --repush` revokes a live `push_slice_series` grant and vice versa — is correct and worth
stating in the contract: one slice-push authorization is live per series at a time.

**5. Give the class the longer freshness window.** Extend `pg_grant_expiry_window`'s conditional
to return `PG_SERIES_EXPIRY_WINDOW` for `push_slice_force` too. 600 s does not cover printing a
status sweep, rendering a triage gate plus a packed multi-select, waiting on a human, and
performing eight pushes — which is the exact reason `PG_SERIES_EXPIRY_WINDOW` exists. Do not
widen the global default.

**6. Add the force arm to both consume sites, gated on `lease` and on slice shape.** In
`git-push-granted.sh`, a new arm after the three existing ones, conditioned
`[ "$CONSUME_OK" -ne 1 ] && [ "$ACTION_CLASS" = "push_branch" ] && [ "$force" = "lease" ] &&
pg_series_id_from_ref "$ref"`. In `guard-git-push.sh`, the symmetric arm after the
`push_slice_stack` one. Both keep `pg_categorical_excluded` running first, unconditionally,
before any lookup — that ordering is what keeps bare force and default-branch force unreachable
whatever is live.

**7. Rewrite `slice.md` STEP 6 item 4's "Already pushed" bullet as the selection surface,
following `interactive-selection.md`'s actual model.** Print every rebuilt-and-already-pushed
slice first, one line per slice with id, old short SHA (`remote_commit`) and new short SHA. Then
branch on this invocation's own named flag, exactly as items 6 and 7 already do:
- **Flag is `--repush`**: for `N > 4`, issue the single-select triage gate ("Re-push all N
  slices" / "Choose specific slices" / "Cancel"; no natural grouping axis exists here, so omit
  the "Narrow by" option per the standard's own parenthetical). On "all", treat the whole set as
  selected with no further question. On "choose specific", partition into up to 4 chunks of up to
  4 and issue ONE `AskUserQuestion` call carrying up to 4 distinct-text `multiSelect` questions.
  For `N <= 4`, one `multiSelect` question directly. Carry each slice's id in the option
  `description` as the stable key. Then push each selected slice one at a time via
  `bash .claude/scripts/git-push-granted.sh --remote <remote> --ref slice/<sid>/<id>
  --force-with-lease`, reporting each result inline — success with the new remote SHA; a guard
  refusal with the guard's own stderr verbatim, stopping that slice only and continuing the
  loop; **never appending a bare force on any refusal**, exactly as item 7 already requires.
  A lease refusal (the remote moved since the last fetch) is reported with its own remedy line:
  fetch, re-run `/slice`, re-select — never a force.
- **Flag is anything else** (a bare `/slice`, or `--pr`): skip every push attempt — each would
  certainly be refused for want of a grant — and print the typed line needed instead, once:
  `then: /slice --repush`. An unselected slice, and every slice on this branch, keeps its own
  manual `--force-with-lease` line, so the per-slice escape hatch is never lost.

**8. Correct, do not merely extend, the three prose surfaces that state the old ruling.** The
false general claim is "A force form is never grant-authorizable" in `slice.md` STEP 6 item 4.
The accurate statement is narrower and should replace it in all three places: *a bare force form
is never grant-authorizable on any ref; `--force-with-lease` is never grant-authorizable on the
default branch, and never under `push_slice_series`; a rebuilt, already-pushed slice's
`--force-with-lease` push is authorized by its own `push_slice_force` class, one grant per
slice, bound to that slice's own ref and its freshly built commit.*
- `rules/pr-prohibition.md` §3 — a fourth scoped exception beside the second and third. **See
  the eager-context risk below before writing it.**
- `context/contracts/slice-landing-modes.md` — document the class in the `--pr` section's grant
  subsection, amend the Bounds paragraph (which currently reads "Every force form is
  categorically excluded for this class" — true of `push_slice_series`, and it should say so
  explicitly rather than implying it of slice pushes generally), and amend "What Neither Mode
  Does", whose two-invocation statement now covers three typed lines.
- `context/standards/push-consent-relay.md` — its "Generalizes to Every Grant Class" section
  names `push_slice_series` as "**the one class whose single typed prompt mints MORE THAN ONE
  grant**". That becomes false. It also states, as one of the "two bounds [that] make the
  multiplicity safe to grant", that "every force form is categorically excluded for this class" —
  correct about `push_slice_series`, and the new class's own safety argument is different and
  must be stated on its own terms: the lease, plus per-slice commit binding, plus one grant per
  slice.
- `agent-system/extensions/git/README.md`'s grant paragraph and
  `agent-system/extensions/git/index-entries.json`'s `slice-landing-modes.md` summary, both of
  which enumerate the classes in hand-authored prose.

**9. Cover these cases under `agent-system/extensions/git/scripts/tests/`.** The existing
`test-please-grant.sh` already supplies every fixture primitive needed —
`make_series_fixture`, `deployify_series_fixture`, `run_mint_deployed_in`,
`run_guard_deployed_in`, `lib_call` — and passes 96/96 today, so the new cases extend a green
suite rather than standing up a harness. Minimum set, each mapping to a bound the task names:
- **Mint**: a typed `/slice --repush` mints exactly one grant per rebuilt-and-already-pushed
  unmerged slice, each with `ACTION_CLASS=push_slice_force`, `FORCE=lease`, the concrete
  `slice/<sid>/<id>` ref, and `HEAD_SHA` equal to that slice's own built commit (distinct SHAs
  across grants — the property `push_slice_series` cannot have).
- **Mint, negative**: a bare `/slice`, `/slice --pr`, `/slice --stack` and an
  `<agent-message>`-wrapped `/slice --repush` each mint nothing of this class; zero or two
  in-flight series mints nothing; a never-pushed slice and a `merged` slice are each excluded
  from the count.
- **Per-slice commit binding**: moving one slice's local ref after the mint kills that slice's
  grant and leaves the others live.
- **Lease refusal**: a slice whose remote advanced since the last fetch refuses at push time
  rather than overwriting, and the other selected slices still push. (Exercised against the
  fixture's bare remote by advancing the remote ref out of band.)
- **Retained exclusions, each still refused with the new class registered**: bare `--force`/`-f`
  on a slice ref; `--force-with-lease` on the default branch; every force form under
  `push_slice_series`; a ref outside the series pattern; an ordinary non-slice branch; `--mirror`
  / `--all` / `--tags` / `--prune` / a deletion refspec / a multi-refspec push.
- **Multiplicity**: N grants authorize exactly N pushes and the N+1-th is blocked.
- **Bucket**: a later `/please push` mint does NOT wipe live `push_slice_force` grants (the
  bucket fix), while a `/slice --pr` mint does.
- **Window**: the class resolves `PG_SERIES_EXPIRY_WINDOW`, and every other class keeps the
  global default.
- **Wrapper path**: `git-push-granted.sh --force-with-lease` on a slice ref consumes exactly one
  grant and lands the push on the fixture's bare remote.

**10. Phase the work so the eager-context ceiling is settled before the prose lands.** The
library + hook + wrapper changes are independently testable and cost no eager bytes. The
`pr-prohibition.md` edit is the one with a hard external constraint; sizing and resolving it
(compaction or a reviewed baseline move) should not be discovered at the end.

## Decisions

- **The prior carve-out is revisited, not overturned wholesale.** `push_slice_series` keeps
  refusing every force form, by its own name, on its own stated ground. The new class is added
  beside it. Verified by measurement that this is possible with no edit to
  `pg_categorical_excluded`.
- **Two-invocation design, not one.** The mint hook structurally cannot bind to a commit the
  same invocation is about to produce; the existing contract already states this for both modes.
  `/slice --repush` is therefore the invocation that mints *and* pushes, following a prior
  invocation that rebuilt.
- **Concrete ref, not a wildcard.** Unlike `push_slice_series`, the stored `REF` is
  `slice/<sid>/<id>`. This is what lets the existing `refs/heads/<ref>` binding and the existing
  exact-ref matcher branch serve the class with no new matching logic, and it is also a tighter
  bound: one grant authorizes one slice, not any slice in the series.
- **`--repush` as the token.** `please-grant.sh` mints only from a literally typed word and a
  bare `/slice` mints nothing, so riding on `--pr` is not an option; `--repush` collides with
  none of `slice.md`'s five parsed flags.
- **The selection surface follows `interactive-selection.md`'s real model** (triage gate for
  `N > 4`, then packed single call), not STEP 6 item 7's informal "2-4 ceiling" phrasing. The
  "Re-push all N slices" triage option is what actually delivers the task's goal of one approval
  for eight pushes.
- **Scope limited to cut `--pr` series.** `--stack` pushes no slice branch and a promoted series
  never reports `rebuild_due=yes`, so neither can reach this class.

## Risks & Mitigations

- **The eager-context ceiling is effectively exhausted (2 B headroom, measured).** Adding a
  fourth scoped exception to `rules/pr-prohibition.md` will exceed `baseline_bytes` by roughly
  250-300 B. *Mitigation*: resolve it deliberately and early — either compact `pr-prohibition.md`
  under the admissible-cut rule (a passage leaves an eager file only if a named non-eager note
  already states it, grep-confirmed, or it is moved verbatim in the same commit), or make a
  reviewed, dated `baseline_bytes` move with the rationale recorded in the budget file's own
  `note` field the way four prior new-capability moves already are. A cheaper variant worth
  considering: fold the new exception into the existing "Second scoped exception" paragraph (both
  are `/slice`-minted push classes), which saves the bold heading and a sentence of framing. Do
  not silently re-derive the baseline from a fresh measurement — the file forbids exactly that.
- **A rebuild inside the `--repush` invocation invalidates its own grants.** If the work ref moved
  again between the rebuild invocation and the `--repush` invocation, STEP 6 item 4 rebuilds
  again, the local slice refs move past what the mint bound, and every push refuses. This is
  fail-closed and correct, but it does not converge if the work ref keeps moving. *Mitigation*:
  state the remedy explicitly in the refusal path — run `/slice --repush` again, which mints
  against the now-current commits — and make STEP 6 print, before the question, whether this
  invocation itself rebuilt anything.
- **Mis-wiring `pg_grant_find_match` fails quietly.** Omitting the new class from the
  `HEAD_SHA`-binding conditional drops it into the bare-`HEAD` branch, where grants mint and
  verify fine but die on any concurrent commit. *Mitigation*: the per-slice-commit-binding test
  above (distinct `HEAD_SHA` per grant) catches exactly this; make it a required case, not an
  optional one.
- **The bucket rule is easy to leave alone and wrong either way.** *Mitigation*: Recommendation 4,
  plus the explicit bucket test.
- **A stale selection could in principle discard a reviewer's commit.** This is the hazard the
  lease exists for: a slice whose remote moved since the last fetch refuses rather than
  overwrites, per slice, so a stale selection fails closed one slice at a time. *Mitigation*: the
  lease-refusal test case; and STEP 6 should fetch (or report its last fetch) before printing the
  old SHAs, so the operator is selecting against current information.
- **`guard-git-push.sh`'s refusal dispatcher will name the wrong command.** Its final
  `pg_series_id_from_ref` branch tells the operator to type `/slice --pr` for any slice-shaped
  ref. For a lease push of a rebuilt slice that advice is now wrong. *Mitigation*: branch on
  `FORCE` there — `lease` on a slice-shaped ref names `/slice --repush`, `0` keeps `/slice --pr`.
- **`index-entries.json`'s hand-authored summary will silently drift.** Named in the
  companion-surfaces section above precisely because no generator will catch it.

## Context Extension Recommendations

- **Topic**: `interactive-selection.md`'s threshold model has at least one unmigrated consumer.
  **Gap**: `slice.md` STEP 6 item 7 describes a "documented 2-4 ceiling" that does not match the
  standard's two-axis model, and `slice.md` is absent from the archived consumer-handoff record
  that was supposed to enumerate every obliged consumer. **Recommendation**: a follow-up pass
  that re-greps the repository for consumers postdating that record, rather than trusting the
  record's list as closed. This task should bring its own new question into line with the
  standard; it should not silently fix item 7's existing text as a side effect.
- **Topic**: the grant library's per-class extension points are discoverable only by reading
  `push-grant-lib.sh` end to end. **Gap**: three of the five wiring points
  (`pg_grant_find_match`'s binding conditional, `pg_grant_revoke_scoped`'s bucket rule,
  `pg_grant_expiry_window`) have no cross-reference comment pointing at the others, unlike
  `PG_ACTION_CLASSES` and `please-grant.sh`'s mint block, which do point at each other.
  **Recommendation**: a short "adding a new action class" checklist in a non-eager context file
  (or as a comment block at the top of `push-grant-lib.sh`) naming all five. Four grant classes
  have now been added one at a time; the fifth should not have to re-derive the list.

## Appendix

**Searches and probes run** (no web search; all in-repo):
- `grep -rln "push_slice_series" --include=*.md --include=*.sh --include=*.json agent-system/` —
  the 14-file blast radius that anchored the companion-surface list.
- `grep -n "^pg_" push-grant-lib.sh` — the 36-function inventory, then targeted reads of
  `pg_categorical_excluded`, `pg_grant_write`, `pg_grant_verify`, `pg_grant_find_match`,
  `pg_grant_consume`, `pg_grant_revoke_scoped`, `pg_grant_expiry_window`,
  `pg_series_pinned_commit`, `pg_series_ref_matches_pattern`, `pg_stack_target_matches`.
- Direct function probe of `pg_categorical_excluded` under a hypothetical
  `push_slice_force` class — the four-row table in Findings is that probe's literal output.
- `bash agent-system/extensions/core/scripts/measure-eager-context.sh --check` — TOTAL 83,598 B
  / 20,899 tokens est., `pr-prohibition.md` contributing 6,969 B.
- `jq` over `orchestrator-context-budget.json` — `baseline_bytes` 83,600, `measured_bytes`
  83,513, `measured_at` 2026-12-27.
- `bash agent-system/extensions/git/scripts/tests/test-please-grant.sh` — 96 passed, 0 failed.
- `jq -r '.entries[] | select(.subdomain == "contracts")' .claude/context/index.json` and
  `jq '.coupled_generated_surfaces' .claude-extensions.json` (none declared).

**Primary files read**:
- `/home/benjamin/.config/nvim/agent-system/extensions/core/scripts/lib/push-grant-lib.sh`
- `/home/benjamin/.config/nvim/agent-system/extensions/core/hooks/guard-git-push.sh`
- `/home/benjamin/.config/nvim/agent-system/extensions/core/scripts/git-push-granted.sh`
- `/home/benjamin/.config/nvim/agent-system/extensions/git/hooks/please-grant.sh`
- `/home/benjamin/.config/nvim/agent-system/extensions/git/commands/slice.md` (STEP 1, STEP 5, STEP 6)
- `/home/benjamin/.config/nvim/agent-system/extensions/git/scripts/slice-series.sh` (`build` doc write, `status`)
- `/home/benjamin/.config/nvim/agent-system/extensions/git/context/contracts/slice-landing-modes.md`
- `/home/benjamin/.config/nvim/agent-system/extensions/core/rules/pr-prohibition.md`
- `/home/benjamin/.config/nvim/agent-system/extensions/core/context/standards/push-consent-relay.md`
- `/home/benjamin/.config/nvim/agent-system/extensions/core/context/standards/interactive-selection.md`
- `/home/benjamin/.config/nvim/agent-system/extensions/git/scripts/tests/test-please-grant.sh`
