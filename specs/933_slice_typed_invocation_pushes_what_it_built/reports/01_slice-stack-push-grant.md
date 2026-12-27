# Research Report: Task #933

**Task**: 933 - Let a typed /slice push what it just built
**Started**: 2026-12-27T07:14:00Z
**Completed**: 2026-12-27T07:25:00Z
**Effort**: medium
**Dependencies**: 932 (complete — re-authored commands/slice.md around the two `--pr`/`--stack`
workflows this task edits), 916 (serialization only)
**Sources/Inputs**: codebase (agent-system/extensions/git and agent-system/extensions/core)
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The push-grant mint path (`please-grant.sh`) already has a working precedent for exactly this
  shape — `/slice --pr`'s `push_slice_series` class — and the new `--stack` grant should mirror
  it closely, but with a single literal ref (the landing line's target branch) rather than a
  `slice/<series_id>/*` wildcard, and a single grant rather than N.
- **The task's premise needs one correction, load-bearing for scope**: neither landing mode's
  `/slice` command currently *executes* a push at all. STEP 5/6 of `commands/slice.md` only
  *print* a push line (`/please push <remote> <branch>` for `--stack`; the `/slice --pr`
  grant-mint instruction for `--pr`) and stop. Making "`/slice` performs the pushes under those
  grants in the same invocation" true is therefore not a pure grant-plumbing change for either
  mode — it requires adding real push execution to `commands/slice.md` itself (which the task's
  own edit-target list already includes: "`commands/slice.md` (the push step only)"), for BOTH
  `--pr` and `--stack`, not only `--stack`. Confirmed this is in scope by the task's own phrase
  "a `--pr` run prints one push line per slice" in the Description, which names the same gap.
- A **two-invocation pattern is structurally unavoidable** for a brand-new series, for both
  modes, because `hooks/please-grant.sh` runs as a `UserPromptSubmit` hook — it always fires and
  finishes *before* the agent's own turn (and thus before any `build`/fast-forward Bash call)
  begins. The commit a `--stack` grant must bind to ("the commit the invocation fast-forwarded it
  to") therefore cannot be known at mint time on the *same* typed prompt that performs the first
  build — exactly the constraint `push_slice_series` already works around (first `/slice --pr`
  builds and prints "then: /slice"; the *second* typed `/slice --pr` mints from the now-existing
  document and, per this task, should also push). The analogous flow for `--stack` is: build
  invocation advances `refs/heads/<target>` locally and ends by naming the next typed line
  (`/slice --stack` or bare `/slice`, not `/please push ...`); that next invocation's hook mint
  reads the *already-advanced* live branch tip and the agent then pushes in the same turn.
- `commands/slice.md` has `Bash(git:*)` in `allowed-tools` already — an ordinary `git push` is
  reachable from `/slice` without any frontmatter change, and `guard-git-push.sh` (a PreToolUse
  hook on `Bash`) intercepts it the same way regardless of which command issued it. The sanctioned
  wrapper `git-push-granted.sh` is NOT currently reachable from `/slice` (`allowed-tools` lacks
  it; today only `/please` has it) — the plan should decide between adding it to `/slice`'s
  `allowed-tools` (mirrors `/please`'s own STEP 4 pattern, gets the wrapper's nicer
  tracking-repoint/audit messaging for free) versus a bare `git push <remote> <ref>` call (works
  under the existing grant match at `guard-git-push.sh` line 241 with zero frontmatter change).
  Recommend the wrapper, for behavioral parity with `/please`'s own execution path and because
  `please.md`'s own STEP 4 comment already says a dispatched-adjacent bare `git push` should never
  be the retry path.
- A new `ACTION_CLASS` (not a reuse of `push_branch`) is the right design, per the task's own
  instruction ("Add the matching class"), and is also independently justified: `push_branch`'s
  provenance can't distinguish "minted by `/please push ...`" from "minted by `/slice --stack`"
  for the error-remedy text `guard-git-push.sh` prints on refusal, the same way
  `pg_series_id_from_ref` lets it recommend `/slice --pr` specifically for a slice-shaped ref
  today. A reused `push_branch` grant would also work mechanically (same FORCE/REF equality
  match), so if the planner wants the smaller diff, that is a documented, viable fallback — see
  Recommendations.

## Context & Scope

This is this repository's own agent-system source store
(`.claude-extensions.json`'s `git`/`core` extension entries both resolve `source_dir` to
`agent-system/extensions/{git,core}` inside this same working tree — confirmed directly), so
every edit target named in the dispatch is a source-store path, not a deployed-and-regenerated
mirror; no `.claude/**` redirection is needed.

Edit targets named by the dispatch, and what each currently contains relevant to this task:

- `agent-system/extensions/git/hooks/please-grant.sh` — the ONE mint path (`UserPromptSubmit`).
  Already recognizes `/slice[[:space:]]*` and, within it, a ` --pr ` word match that mints
  `push_slice_series`; every other `/slice` invocation (including today's `--stack`) exits with no
  grant (`exit_ok`), confirmed in the existing test fixture (see Findings).
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` (1352 lines) — covers
  `push_slice_series` mint/consume/pin/bucket-revocation exhaustively; the new class needs a
  parallel block.
- `agent-system/extensions/core/hooks/guard-git-push.sh` — the consume-side `PreToolUse` hook on
  `Bash`. Tries `push_branch` first (always, for any ref), then a `push_slice_series` fallback
  only for a slice-shaped ref, then the open `git_command` fallback. The new class needs its own
  fallback arm here, parallel to the `push_slice_series` one (lines 252-255), plus a remedy-text
  branch parallel to `pg_series_id_from_ref`'s (lines 271-278).
- `agent-system/extensions/core/rules/pr-prohibition.md` — §3's "Second scoped exception" names
  `push_slice_series`; needs a third bullet for the new class.
- `agent-system/extensions/core/context/standards/push-consent-relay.md` — the "Generalizes to
  Every Grant Class" section's enumeration needs the new class added; no mechanism change (the
  document's own thesis: push-consent relay is class-agnostic by construction).
- `agent-system/extensions/git/commands/slice.md` (the push step only, per the dispatch) — STEP 5
  item 5 (`--stack` first-build push line, lines 571-592) and STEP 6 item 6 (`--stack`
  continuation landing push, lines 635-645) are the direct `--stack` targets. STEP 5 item 5's
  `--pr` text (lines 557-569) and STEP 6's per-slice push execution (currently absent — only a
  rebuild-due *reprint* exists, STEP 6 item 4, lines 623-628) are the `--pr` side of the same gap;
  the dispatch Description's own second sentence ("`--pr` run prints one push line per slice")
  says this is in scope too, even though WHAT's four numbered items name `--stack` specifically
  for the new grant class.
- `agent-system/extensions/git/commands/please.md` — no existing text names `/slice` or
  `push_slice_series` directly (grepped); likely needs nothing beyond what pr-prohibition.md
  already states, unless the plan decides `/please push ...` should also recognize/describe the
  new class in its own accepted-forms help text (optional, not required by DONE WHEN).

Out of scope, confirmed by reading the surrounding text (stated explicitly so the plan does not
accidentally widen): the force-with-lease push of an already-pushed, rebuilt `--pr`-mode slice
(STEP 6 item 4) keeps its own typed `/please push ... --force-with-lease` line — WHAT item 3 says
this explicitly, and nothing in `push_slice_series`'s design changes for it. The once-per-series
merge-up (STEP 6 item 5) and the PR-open step (STEP 7) are untouched; both already run inside the
same invocation today and involve no push grant.

## Findings

### Codebase Patterns

**The `push_slice_series` precedent, read end to end** (`please-grant.sh` lines 158-227,
`push-grant-lib.sh` lines 196-232/593-630, `guard-git-push.sh` lines 245-255):

- Mint source detection is a plain word-match inside the whole `/slice ...` prompt text
  (`case " ${STRIPPED} " in *" --pr "*)`), not an argument parser — the same technique the new
  `--stack` arm should use (`*" --stack "*)`).
- The mint resolves the ONE in-flight series for the current branch by globbing
  `specs/.orchestration/slices/*.json` and keeping the doc whose `.work_ref.name` resolves live to
  `HEAD`'s branch; `SLICE_MATCHES != 1` mints nothing (fail-closed, not a guess). This loop has NO
  `landing_mode` filter — it will find (and refuse on) a `squash`-mode series on the same work ref
  too. **This is a real latent ambiguity** once a `--stack` mint arm exists: a repository running
  one `pr` series and one `squash` series against two different targets from the *same* branch
  (explicitly supported and documented in `context/contracts/slice-landing-modes.md`'s "Finding
  'The' In-Flight Series" section) would make *both* the existing `--pr` mint loop and the new
  `--stack` mint loop see 2 matches and refuse, unless each loop is scoped to its own
  `landing_mode` (`"pr"` vs `"squash"`/`"stack"` on read). The existing `--pr` loop's lack of this
  filter predates this task and is not itself broken (nothing currently depends on it being
  precise), but the new `--stack` loop should not simply copy the unfiltered version — it should
  filter on `landing_mode` from the start, and the plan may reasonably choose to tighten the `--pr`
  loop the same way for symmetry (not required by DONE WHEN, but cheap and closes a corner this
  task's own addition makes newly reachable).
- `HEAD_SHA` is bound to `pg_series_pinned_commit`, which reads `.work_ref.commit` (the WORK
  REF's commit, fixed at series approval) — **not** any per-slice-branch tip. It is a
  staleness/supersession check on the series document itself, not a push-target-tip pin. This
  matters because it means the "bound to the commit" language in `push-consent-relay.md` and the
  task description is, for `push_slice_series`, about the *document's* frozen pin, not the
  pushed ref's own tip.
- Multiplicity (N grants from one prompt) is handled by minting N files with otherwise-identical
  fields and a per-grant ordinal folded into `REQUEST_TEXT` (which is HMAC-covered) purely so each
  grant's HMAC differs — not applicable to `--stack`, which needs exactly one grant.
- `pg_categorical_excluded` has one class-specific rule (`push_slice_series` + any force form is
  always excluded); no other class has a force carve-out — ordinary `push_branch` force is
  excluded only on the default branch combined with `--force-with-lease`('s "lease" cases), and
  bare `--force` is excluded unconditionally for every class via a prior check. A `--stack` grant
  minted as FORCE="0" is therefore refused on any force-push attempt by the plain FORCE-field
  equality match alone, with or without a bespoke exclusion rule.
- `pg_grant_revoke_scoped` (`push-grant-lib.sh` lines 1220-1254) buckets grants into exactly two
  groups: `series` (the `push_slice_series` class alone) and `singleton` (every other class,
  *undifferentiated* — `push_branch`, `push_tag`, `gh_review`, every destructive class,
  `git_command`, `task_status_write`, `merge`, `base_retarget`, `delete_merged_branch`,
  `close_without_merging` all share ONE singleton bucket). Minting any singleton-bucket class
  revokes every other live singleton-bucket grant, regardless of class. **This means adding the
  new `--stack` class to the singleton bucket is consistent with the existing system-wide
  "at most one ad hoc grant live, ever" invariant** — it is not a new collision risk introduced by
  this task; the same bulldoze-everything-else behavior already exists for every non-series class
  today. (A `series`-style dedicated bucket for the new class is possible but not necessary, and
  would be a bigger diff than the task's "+120" line budget implies is intended.)
- `guard-git-push.sh`'s refusal-text dispatcher (lines 268-278) picks the remedy line
  (`/slice --pr` vs `/please push ...`) purely from the REF's shape (`pg_series_id_from_ref`
  recognizes `slice/*/*`). A `--stack` target branch has no distinguishing shape (it is an
  ordinary branch name, e.g. `dev`) — the remedy-text branch for the new class needs a different
  signal: whether this exact `(remote, ref)` pair equals the `.target.remote`/`.target.branch` of
  some in-flight `squash`-mode series whose `.work_ref.name` resolves to the current branch. This
  is a few extra lines, not a blocker, but it is a genuinely new helper (no existing function in
  `push-grant-lib.sh` answers "is this ref a stack landing target," unlike
  `pg_series_id_from_ref`'s ref-shape test).
- `slice-series.sh`'s `build` (lines 2775-2807) performs the stack-mode target advance via
  `ss_advance_ref` → `git update-ref refs/heads/<target_branch> <new> <old>` — a real, ordinary
  local branch ref move, immediately observable via `git rev-parse refs/heads/<target_branch>`
  after `build` returns. This is exactly the value a subsequent invocation's mint should read
  (live `refs/heads/<ref>` lookup, the same mechanism `push_branch`'s own match already uses at
  `push-grant-lib.sh` lines 821-823) — no document-field read analogous to
  `pg_series_pinned_commit` is needed for the commit binding itself, only for *finding* which
  series/target to mint against.
- `commands/slice.md`'s own `--stack` STEP 5 text (lines 571-592) and STEP 6 text (lines 635-645)
  both currently end in a printed `/please push <remote> <target-branch>` instruction with the
  "run UNDECORATED" warning — this is exactly the line the task wants removed, replaced by: (a) a
  short statement that the just-typed `/slice --stack`/`/slice` already authorizes this push, and
  (b) the agent-executed push attempt and its reported result (success / refused /
  non-fast-forward, with the first-build case explicitly naming the *next* line to type, since
  that first invocation cannot itself mint-and-push in one turn — see Executive Summary).
- `commands/slice.md`'s `--pr` STEP 5 text (lines 557-569) prints the grant-mint instruction and
  stops (`then: /slice`) with no push execution at all, and STEP 6 has no `git push`/wrapper call
  anywhere (confirmed by grep across the whole file) — only a reprinted push *line* on rebuild
  (item 4). Closing this for `--pr` requires STEP 6 to, for each eligible slice whose
  `push_slice_series` grant is live after this exact invocation's mint, actually push
  `slice/<series_id>/<id>` and report the result — the same "perform + report" pattern as
  `--stack`, scaled to N slices.
- `commands/please.md` STEP 4 (lines 293-315) is the one place in this codebase that already
  executes a grant-gated push from inside an agent turn — via the sanctioned wrapper
  `git-push-granted.sh`, never a bare `git push`, with explicit guidance not to retry with a bare
  push on wrapper failure. `commands/slice.md` has no `git-push-granted.sh` entry in its
  `allowed-tools` frontmatter today (only `Bash(git:*)`, `Bash(gh:*)`, `Bash(glab:*)`, and four
  `.claude/scripts/slice-*.sh`/`git-commit-scoped.sh` entries) — adding
  `Bash(.claude/scripts/git-push-granted.sh:*)` there is the natural parity move if the plan
  follows `/please`'s own execution pattern.

### External Resources

Not applicable — this is a pure in-repo mechanism change with no external library/API surface.

### Generated/Derived Companion Surfaces

None identified. The push-grant store (`specs/.push-grant/`) is runtime state, not a generated
documentation/index surface; no generator regenerates a derived file from
`please-grant.sh`/`guard-git-push.sh`/`push-grant-lib.sh`'s source. `push-grant-lib.sh`'s own
`PG_ACTION_CLASSES` registration string is hand-authored (not generated) and is itself one of the
two required wiring points for a new class (the other being the `/please`-grammar case block in
`please-grant.sh`, per that file's own cross-reference comment at lines 434-438) — the new
`--stack` class does NOT go through `/please`'s free-text grammar at all (it is a fourth
state-derived mint source exactly like `/slice --pr` already is), so only the
`PG_ACTION_CLASSES` registration applies, not the `please-grant.sh` destructive-forms case block.

## Recommendations

- **New class name**: something distinct from `push_slice_series` and `push_branch`, e.g.
  `push_stack_landing` or `push_slice_stack` (either reads clearly; pick whichever the plan's
  naming convention favors — `push_slice_stack` reads more consistently beside
  `push_slice_series`). Register it in `PG_ACTION_CLASSES`.
- **Mint logic** (new `elif` arm in `please-grant.sh`'s `/slice[[:space:]]*` case, parallel to the
  existing `slice_pr` arm): resolve the current branch, glob the series documents, keep the one
  whose `.work_ref.name` resolves to the current branch **and** whose `.landing_mode` is
  `"squash"` (the stored value for `--stack`) — the `landing_mode` filter is the one addition
  beyond mirroring the `--pr` arm, needed because of the dual-series-on-one-branch case found
  above. `SLICE_MATCHES != 1` mints nothing, same fail-closed posture. REMOTE/REF come from that
  document's `.target.remote`/`.target.branch` (both already written by `slice-series.sh`, no
  schema change needed); FORCE is always `"0"`. `HEAD_SHA` is the LIVE `refs/heads/<REF>` tip at
  mint time (reuse the exact `push_branch` resolution branch already in
  `pg_grant_find_match`/the mint-side `HEAD_SHA` block in `please-grant.sh`, lines 612-617 —
  no `pg_series_pinned_commit`-style helper needed for this class).
- **Consume logic** (`guard-git-push.sh`): add a fallback arm parallel to lines 252-255, tried
  after the plain `push_branch` lookup fails, that tries the new class with the SAME
  remote/ref/force the ordinary `push_branch` attempt already computed (no new ref-shape
  detection needed — a stack target branch is pushed with an ordinary `git push <remote>
  <branch>`, indistinguishable in form from any other branch push). Add a remedy-text branch
  parallel to the `pg_series_id_from_ref` check (lines 271-278): before falling back to the
  generic `/please push ...` text, check whether `(REMOTE, REF)` matches some in-flight
  `squash`-mode series' `.target`; if so, recommend `/slice --stack` instead. This is the one
  genuinely new helper function this task needs in `push-grant-lib.sh`.
- **`commands/slice.md` push-step rewrite** — treat this as the largest real piece of work, not
  an afterthought: for `--stack`, STEP 5/6's printed `/please push ...` instruction becomes (a) on
  a fresh build with no live matching grant yet: a short line naming the next typed line to run
  (`/slice --stack` or bare `/slice`) with no `/please` text at all; (b) on a continuation
  invocation where the hook already minted the grant for this exact turn: an actual attempted
  push (wrapper or bare `git push`, per the open sub-question above) with its result reported
  inline (success with new remote SHA; refused with the printed guard reason verbatim; non-fast-
  forward with the `slice-series.sh merge-up` remedy named, per WHAT item 2 — never retried with
  force). For `--pr`, STEP 6's "continue" step needs the same perform-and-report treatment added
  for each eligible, grant-covered slice (the mint side of this is unchanged — `push_slice_series`
  already exists — only the execution+reporting is new).
- **Wrapper vs. bare push**: recommend `git-push-granted.sh` (add
  `Bash(.claude/scripts/git-push-granted.sh:*)` to `commands/slice.md`'s `allowed-tools`) over a
  bare `git push`, for parity with `/please`'s own only precedent of agent-executed grant-gated
  pushing, and because the wrapper already handles the tracking-branch repoint message and the
  audit event emission that a bare push would otherwise need to be told to skip re-logging. A bare
  `git push <remote> <ref>` is mechanically sufficient (confirmed: `guard-git-push.sh` intercepts
  it identically) and is the lower-diff fallback if the plan prefers not to touch `allowed-tools`.
- **Rule-text additions**: `pr-prohibition.md` §3 gets a third scoped-exception bullet alongside
  the existing `push_slice_series` one, naming the new class, its mint prefix (`/slice --stack`),
  and its single-grant (not N-per-prompt) shape. `push-consent-relay.md`'s "Generalizes to Every
  Grant Class" enumeration gets the new class name added to its class list; no new section is
  needed since that document's own thesis is that the relay mechanism needs no per-class special
  case.
- **Test coverage** (`test-please-grant.sh`): mirror the `push_slice_series` block's structure
  (mint: correct class/remote/ref/force/HEAD_SHA, no-series-mints-nothing, ambiguous-mints-nothing
  — now also covering the two-landing-modes-on-one-branch case found above; consume: a live grant
  admits exactly one push and nothing more, a wrong branch is refused, a force form is refused;
  bucket revocation: mint interacts with the shared singleton bucket exactly as every other
  non-series class already does — this is a *regression* check, not new behavior, so word it as
  "the new class participates in the existing singleton bucket" rather than inventing a new
  bucket rule). The existing negative-control loop at test-please-grant.sh's `push_slice_series`
  section (`for prompt in "/slice" "/slice --stack" ...`) asserts `/slice --stack` mints nothing
  **of the `push_slice_series` class** in a fixture with only a `pr`-mode series in flight; this
  remains correct after the change (the new class still mints nothing there, since no `squash`-
  mode series exists for it to match) but should be read carefully, not assumed obsolete.
- **`guard-git-push.sh`'s own test file is not in the dispatch's edit-target list** despite
  `guard-git-push.sh` itself being named — flag this explicitly for the plan rather than silently
  working around it: `test-guard-git-push.sh` (`agent-system/extensions/core/scripts/tests/`)
  is the suite that exercises the hook's consume-side fallback arms end to end (its existing
  cross-repo and tag-vs-branch cases are the closest analogues to what a new fallback arm needs).
  DONE WHEN's "the grant suite covers all three" (force refused, other-branch refused, both
  refusals) most naturally lands partly in `test-please-grant.sh` (mint-side exclusion, already
  covered generically by `pg_categorical_excluded`/FORCE-field equality) and partly in
  `test-guard-git-push.sh` (consume-side fallback arm, which is new code with no existing test).
  The plan should either add `test-guard-git-push.sh` to its own touched-file list or state
  explicitly why `test-please-grant.sh` alone is judged sufficient.

## Decisions

- Scope includes making BOTH `--pr` and `--stack` actually execute their grant-covered pushes
  from inside `/slice`'s own turn, not only `--stack` — the Description's own second sentence
  names the `--pr` per-slice printed-line gap alongside the `--stack` one, and WHAT item 2's
  "`/slice` performs the pushes under those grants" is phrased mode-agnostically. The plan should
  treat this as in-scope rather than re-litigate it, but SHOULD size it as the larger of the two
  `commands/slice.md` edits (N-slice loop with per-result reporting, vs. a single push for
  `--stack`).
- A dedicated new `ACTION_CLASS` (not a reuse of `push_branch`) is the recommended design,
  following the task's own explicit instruction and for remedy-text/audit-provenance clarity —
  documented here as a judgment call made during research, not independently re-litigated, with
  the reuse alternative kept visible in Recommendations as a smaller-diff fallback if the planner
  weighs the tradeoff differently.
- The two-invocation structure (build invocation prints the next line to type; a second typed
  `/slice --stack`/`/slice --pr` both mints and pushes) is treated as a structural consequence of
  the `UserPromptSubmit`-hook-fires-before-the-agent-turn ordering, not a design choice this task
  can avoid — stated here so the plan does not attempt a single-invocation build-and-push design
  that the hook architecture cannot support.

## Risks & Mitigations

- **Risk**: the existing unfiltered-by-`landing_mode` series-discovery loop (shared pattern
  between the `--pr` mint arm and the new `--stack` arm) could refuse to mint for either mode the
  moment a repository runs both landing modes from the same work ref against two targets — a
  documented, supported scenario. **Mitigation**: filter the new `--stack` arm's discovery loop by
  `landing_mode` from the start (Recommendations, above); optionally tighten the existing `--pr`
  arm the same way in the same change for symmetry.
- **Risk**: `guard-git-push.sh`'s remedy-text dispatcher has no existing way to recognize a
  stack-landing target ref (unlike the slice-ref-shape test it already has for
  `push_slice_series`), so a careless implementation could either skip the nicer remedy message
  (functionally fine, just less helpful) or get the detection wrong and recommend `/slice --stack`
  for an unrelated ordinary branch push. **Mitigation**: scope the new helper narrowly — it must
  check against the SAME in-flight-series discovery the mint side uses (one in-flight `squash`
  series on the current branch whose `.target` equals this exact remote/ref), never a looser
  "any branch name that looks stack-like" heuristic.
- **Risk**: omitting `test-guard-git-push.sh` from the touched-file set (as the dispatch's own
  edit-target list does) could leave the consume-side fallback arm — genuinely new code —
  under-tested relative to DONE WHEN's "the grant suite covers all three" bar. **Mitigation**:
  flagged explicitly above; the plan should make an explicit call rather than let it fall through
  by omission.
- **Risk**: reporting a refused or non-fast-forward push from inside `commands/slice.md`'s own
  agent turn must not retry with force under any circumstance (WHAT item 2 states this
  explicitly) — an implementation that naively "fixes" a non-fast-forward by appending
  `--force-with-lease` to the SAME grant-covered push would both violate the task's own
  requirement and be refused anyway (the grant's FORCE field is frozen at `"0"`). **Mitigation**:
  the remedy for non-fast-forward is always `slice-series.sh merge-up` followed by a fresh typed
  line, exactly as STEP 5's existing warning text already states for the manual case — carry that
  same remedy text into the new agent-executed-push reporting, unchanged.

## Context Extension Recommendations

None — `context/contracts/slice-landing-modes.md`, `push-consent-relay.md`, and
`pr-prohibition.md` already document the relevant model precisely enough for this task; the gaps
found above are gaps in the *code* (an unfiltered discovery loop, a missing remedy-text helper,
an untouched test file), not gaps in documented context.

## Appendix

Search queries / commands used (codebase only — no web search was needed for this task):
- `grep -n "stack" agent-system/extensions/git/commands/slice.md`
- `grep -n "push_slice_series\|git-push-granted\|push_slice_stack\|push_stack" agent-system/extensions/git/commands/slice.md`
- `grep -n "pg_series_pinned_commit" -A 40 agent-system/extensions/core/scripts/lib/push-grant-lib.sh`
- `grep -n "pg_categorical_excluded" -A 90 .../push-grant-lib.sh`
- `grep -n "pg_grant_revoke_scoped" -A 50 .../push-grant-lib.sh` and its definition
- `grep -n "git push\|push_slice_series\|guard-git-push" agent-system/extensions/git/commands/slice.md` (confirmed zero push execution exists today)
- `grep -n "slice_pr\|slice --pr\|push_slice_series\|common_test_pass" agent-system/extensions/git/scripts/tests/test-please-grant.sh`
- `grep -n "\"target\"\|\.target\b\|landing_mode\|work_ref" agent-system/extensions/git/scripts/slice-series.sh`
- Read in full: `please-grant.sh`, `guard-git-push.sh`, `push-consent-relay.md`; read in part:
  `commands/slice.md` (STEP 1 header, STEP 5/6/7), `commands/please.md` (STEP 2-4), `pr-prohibition.md`,
  `slice-landing-modes.md`, relevant sections of `slice-series.sh` and `push-grant-lib.sh`.
- Verified `.claude-extensions.json`'s `git`/`core` entries resolve `source_dir` into this same
  working tree, confirming this repository is the authoritative source store for every edit target.
