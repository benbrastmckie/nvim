# Research Report: Give git-push-granted.sh the push_slice_stack Fallback

**Task**: 937 - Give git-push-granted.sh the push_slice_stack fallback
**Started**: 2026-12-28T00:00:00Z
**Completed**: 2026-12-28T00:40:00Z
**Effort**: Small (one file, two focused edits, one new test block)
**Dependencies**: None
**Sources/Inputs**: Codebase (source store: `agent-system/extensions/core/`)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- `scripts/git-push-granted.sh` is missing the `push_slice_stack` fallback arm that
  `hooks/guard-git-push.sh` already carries (`guard-git-push.sh:265-268`). The wrapper only
  tries `push_branch` then `push_slice_series`, so a live `push_slice_stack` grant minted by
  `/slice --stack` is never found and the sanctioned wrapper always refuses a landing-line push
  that a bare `git push` would be admitted for by the guard.
- Fixing this is a pure textual/structural mirror of the existing `push_slice_series` fallback
  arm already present in the wrapper (`git-push-granted.sh:165-180`) — same guard conditions
  (tried only after both prior lookups fail, `ACTION_CLASS = push_branch`), same `--repo-dir` /
  `target_repo` branch split, no change to the categorical-exclusion call or its argument vector.
- `pg_grant_consume`/`pg_grant_find_match` already resolve `push_slice_stack` identically for
  both call sites (same `refs/heads/<ref>` live-tip binding as `push_branch`,
  `push-grant-lib.sh:889-897`), and `push_slice_stack` already participates in the ordinary
  singleton revoke bucket with "no code change" per that bucket's own comment
  (`push-grant-lib.sh:1276-1282`). **No library change is needed** — only the two wrapper-side
  edits the task description already scoped.
- The refusal-message change (item 2) should literally add one more line naming `/slice --stack`
  in the wrapper's existing `else` branch, unconditionally alongside the `/please push` line —
  **not** reuse the guard's `pg_stack_target_matches` conditional dispatcher, which that helper's
  own doc comment (`push-grant-lib.sh:654-659`) declares is used ONLY by the guard's refusal
  dispatcher. This matches the task description's own phrasing ("alongside the existing
  `/please push` line") and keeps the wrapper's remedy text simpler than the guard's.
- There is **zero existing test coverage** of `push_slice_stack` against the wrapper
  (`git-push-granted.sh`) — every existing `push_slice_stack` test in
  `test-guard-git-push.sh` (lines 1098-1173) drives the hook (`run_hook_in`), never
  `bash .claude/scripts/git-push-granted.sh` directly. A new test block mirroring those three
  cases (one-then-blocked, force forms refused, wrong-branch refused) plus a refusal-message
  assertion is needed for the wrapper path specifically.

## Context & Scope

Scoped (per the dispatch's own "Scope confirmed with the user" section) to exactly two changes
in exactly one file, `agent-system/extensions/core/scripts/git-push-granted.sh`:

1. Add a third fallback arm consuming `push_slice_stack`, tried only after the `push_branch`
   lookup and the existing `push_slice_series` arm have both failed, gated on
   `ACTION_CLASS = push_branch`, mirroring `guard-git-push.sh`'s own arm, carrying through the
   `--repo-dir` / `target_repo` branch split the two existing consume call sites already use.
2. Extend the refusal message's `else` branch (the non-slice-shaped-ref case) to also name
   `/slice --stack` as a mint path, alongside the existing `/please push` line.

No documentation change and no wrapper/guard parity audit of other grant classes are in scope
(both explicitly excluded by the dispatch). This report additionally investigates the two
open questions the dispatch posed under "Research should settle".

## Findings

### Codebase Patterns

**Current wrapper fallback chain** (`agent-system/extensions/core/scripts/git-push-granted.sh:159-194`):

```
ACTION_CLASS="push_branch"; MATCH_REF="$ref" (or push_tag/refs/tags/* if --tag)
EXCLUDE_REASON="$(pg_categorical_excluded "$ACTION_CLASS" "$remote" "$MATCH_REF" "$force" 0 0 0 0 0 1)"
  -> refuse (exit 2) if non-empty, BEFORE any grant lookup
pg_grant_consume "$ACTION_CLASS" ...                      # push_branch (or push_tag) lookup
if not consumed AND ACTION_CLASS=push_branch AND force=0 AND pg_series_id_from_ref matches:
  pg_grant_consume push_slice_series ...                   # existing fallback arm
if still not consumed:
  refusal message (names /slice --pr if slice-shaped, else /please push)
```

**Guard's parallel chain** (`agent-system/extensions/core/hooks/guard-git-push.sh:241-297`) has
the identical two lookups PLUS a third:

```
pg_grant_consume "$ACTION_CLASS" ...                       # push_branch (or push_tag)
if ACTION_CLASS=push_branch: pg_grant_consume push_slice_series ...
if ACTION_CLASS=push_branch: pg_grant_consume push_slice_stack ...   # <-- missing in wrapper
pg_grant_consume_argv "$COMMAND" ...                        # open git_command class (wrapper has no equivalent; out of scope)
refusal: /slice --pr (slice-shaped) | /slice --stack (pg_stack_target_matches) | /please push
```

The guard's own comment at `guard-git-push.sh:257-264` states the exact rationale the task
description already quotes: `push_slice_stack`'s bound `FORCE` is always `"0"` at mint time, so
no force form can ever match, and it is "an ordinary, non-slice-shaped ref" — i.e. mutually
exclusive by ref shape with the `push_slice_series` arm, so insertion order (after
`push_slice_series`, same `ACTION_CLASS = push_branch` gate) is safe and non-interfering with
either existing lookup.

**The new arm to add** (mirrors `git-push-granted.sh:173-180` byte-for-byte in structure,
substituting the class name and the series-ref gate for an unconditional "still push_branch,
still non-force" gate):

```bash
if [ "$CONSUME_OK" -ne 1 ] && [ "$ACTION_CLASS" = "push_branch" ] && [ "$force" = "0" ]; then
  if [ -n "$target_repo" ]; then
    pg_grant_consume push_slice_stack "$remote" "$MATCH_REF" "$force" "git-push-granted.sh" "$target_repo" && CONSUME_OK=1
  else
    pg_grant_consume push_slice_stack "$remote" "$MATCH_REF" "$force" "git-push-granted.sh" && CONSUME_OK=1
  fi
fi
```

No `pg_series_id_from_ref` gate is needed here (unlike the `push_slice_series` arm) — a
`push_slice_stack` grant's own `REF` field is an ordinary concrete branch name
(`push-grant-lib.sh:196-204`), and `pg_grant_find_match` itself already requires an exact
`PG_F_REF == ref` match (`push-grant-lib.sh:927-929`) plus `PG_F_ACTION_CLASS == push_slice_stack`,
so no additional ref-shape pre-filter is required for correctness; the task description's own
framing ("an ordinary, non-slice-shaped ref") matches what the guard's comment says, and the
guard's own arm (`guard-git-push.sh:265-268`) likewise carries no ref-shape pre-filter beyond
`ACTION_CLASS`/force. Mirroring the guard exactly (no pre-filter) is both simplest and what the
dispatch's "mirroring guard-git-push.sh's own arm" instruction calls for.

**The refusal-message edit** (mirrors `git-push-granted.sh:188-192`'s `else` arm):

```bash
  else
    echo "ERROR: no matching, fresh, verifying grant for ${ACTION_CLASS} ${remote} ${MATCH_REF}" \
      "(force=${force})$( [ -n "$target_repo" ] && echo " in target repository ${target_repo}" )." \
      "Run /slice --stack (if this is a stack-landing push) or /please push ${remote} ${ref}" \
      "$( [ "$force" = lease ] && echo '--force-with-lease' )" \
      "$( [ -n "$target_repo" ] && echo "--repo-dir ${target_repo} " )first." >&2
  fi
```

(Exact wording is an implementation-phase decision — the research finding is that **both**
lines belong in the same `else` branch unconditionally, not behind a conditional dispatcher.)

### Two Questions the Dispatch Asked Research to Settle

**1. Does `pg_categorical_excluded`'s `push_slice_stack` handling need anything at the
wrapper's call site that the guard's own path does not (the guard calls it with a different
argument vector)?**

No. `pg_categorical_excluded` (`push-grant-lib.sh:499-559`) has **no `push_slice_stack`-specific
branch at all** — only `push_slice_series` gets one (the `[ "$force" != "0" ]` force-exclusion
at lines 508-515). Both the guard and the wrapper call `pg_categorical_excluded` exactly once,
**before** `ACTION_CLASS` is ever set to anything other than `push_branch`/`push_tag` — the
`push_slice_stack` fallback arm (both the guard's existing one and the wrapper's new one) is
tried only *after* that single exclusion check already ran, under `ACTION_CLASS = push_branch`.
The guard's wider argument vector (`$IS_MIRROR $IS_ALL $IS_TAGS_FLAG $IS_PRUNE
$IS_DELETE_REFSPEC $REFSPEC_COUNT`, all derived from its own argv parse) versus the wrapper's
fixed `0 0 0 0 0 1` literals is pre-existing, unrelated to `push_slice_stack`, and already
identical in effect for the single-clean-push case the wrapper only ever constructs — adding the
new fallback arm does not touch this call or its arguments at all. **No wrapper-side change to
the exclusion call is needed.**

**2. Does `pg_grant_consume`'s singleton-bucket behaviour for this class interact with the
wrapper's consume-once contract in any way the guard's call site does not already exercise?**

No. `push_slice_stack` is documented as participating in the ordinary SINGLETON revoke bucket
"with no code change" (`push-grant-lib.sh:1276-1282`) — the same bucket `push_branch` itself
is in. `pg_grant_consume` (`push-grant-lib.sh:1093-1109`) performs its own delete-on-use plus
HMAC-ledger-record unconditionally for every action class, including `push_slice_stack`; this is
identical regardless of which script (`guard-git-push.sh` or `git-push-granted.sh`) calls it.
`pg_grant_find_match` (`push-grant-lib.sh:875-941`) resolves `push_slice_stack`'s `HEAD_SHA`
binding identically to `push_branch` — `refs/heads/<ref>`'s live tip, via `target_repo`-aware
`git -C` when `target_repo` is non-sentinel (`push-grant-lib.sh:889-897`) — which is exactly the
same conditional the wrapper's two existing consume call sites (`push_branch` and
`push_slice_series`) already exercise for their own `target_repo` branching. The wrapper's own
consume-once contract is just "try `pg_grant_consume`, note success/failure in `CONSUME_OK`" —
there is no additional once-per-process memoization layer for this class (that exists only for
`pg_grant_consume_argv_once`, used by `update-task-status.sh`'s PHASE 0.4/0.6 gates, an unrelated
call path). **No interaction beyond what the existing `push_slice_series` arm already
exercises; no library change needed.**

### External Resources

None consulted — this is a self-contained shell-script change against code already read in
full; no external documentation applies.

### Generated/Derived Companion Surfaces

The deployed mirrors at `.claude/scripts/git-push-granted.sh` (and the equivalent
`.opencode/scripts/` tree, if present) are regenerated by `deploy-headless.sh` from this
source-store file and need no hand-edit — standard deploy-after-implement flow, not a
hand-authored companion surface. No other generated surface (no doc table, no schema, no index)
derives from this file's content. None identified beyond the standard deploy mirror.

## Recommendations

1. **Implement exactly the two edits the dispatch scoped**, in
   `agent-system/extensions/core/scripts/git-push-granted.sh`:
   - Add the `push_slice_stack` fallback arm immediately after the existing
     `push_slice_series` arm (after line 180), gated on `CONSUME_OK != 1`,
     `ACTION_CLASS = push_branch`, `force = 0` — no `pg_series_id_from_ref` gate, matching the
     guard's own arm shape — carrying the same `target_repo`-branched `pg_grant_consume` call
     pattern already used twice in this file.
   - Extend the refusal message's `else` branch to name `/slice --stack` **alongside** (not
     instead of) the existing `/please push ...` line. Do not introduce a
     `pg_stack_target_matches` call into the wrapper; that helper is documented as guard-only
     and reusing it would be an undeclared library-usage widening outside this task's two-edit
     scope.
2. **Add test coverage.** `test-guard-git-push.sh` is the single test file already covering
   both `guard-git-push.sh` and `git-push-granted.sh` (confirmed by its own header comment and
   by `grep`, which finds `git-push-granted.sh` invoked 14 times in that file, all via
   `bash .claude/scripts/git-push-granted.sh ...` inside a deployed fixture built by that file's
   own `deployify()`/`make_push_fixture()` helpers). Add a new block, placed after the existing
   `push_slice_stack` guard-path block (currently lines 1098-1173), mirroring its three
   `mint_grant_in ... push_slice_stack ...` cases but driving the wrapper instead of
   `run_hook_in`:
   - one non-force push of the bound branch admitted via the wrapper, grant consumed, a second
     wrapper invocation refused (exit 2);
   - `--force` and `--force-with-lease` both refused through the wrapper, grant still live;
   - a push of any other branch refused through the wrapper, grant still live;
   - a refusal-message assertion: with no live grant and a non-slice-shaped ref, the wrapper's
     stderr names both `/slice --stack` and `/please push`.
3. **No change needed** to `push-grant-lib.sh`, `guard-git-push.sh`, or `please-grant.sh` — both
   of the dispatch's open questions resolve to "already handled identically; no interaction".

## Decisions

- The new fallback arm omits a `pg_series_id_from_ref`-style ref-shape pre-filter, matching the
  guard's own arm exactly (which also has none) — `pg_grant_find_match`'s own exact-`REF`-match
  check already makes a pre-filter redundant for correctness.
- The refusal-message change adds a line, it does not replace the conditional-dispatcher
  pattern the guard uses (`pg_stack_target_matches`) — `pg_stack_target_matches` stays
  guard-only, per its own doc comment, and the task's own wording ("alongside the existing
  `/please push` line") already settles this choice.
- Test coverage lands in the existing `test-guard-git-push.sh` file (the established combined
  guard+wrapper test file), not a new file — consistent with how every other wrapper-path case
  in that file is already organized.

## Risks & Mitigations

- **Risk**: a careless implementation inserts the new arm before the `push_slice_series` arm,
  or re-guards the exclusion check — would change existing-lookup matching behavior, which the
  dispatch explicitly forbids ("so neither existing lookup's matching behaviour changes" /
  "never to be moved or weakened" for the exclusion check). **Mitigation**: place the new block
  strictly after the existing `push_slice_series` `if` block (after `git-push-granted.sh:180`,
  before the `if [ "$CONSUME_OK" -ne 1 ]; then` refusal block at line 182), and do not touch the
  `pg_categorical_excluded` call at line 148.
- **Risk**: the refusal message's string-building becomes ambiguous for the `target_repo` case
  (the existing `else` branch already conditionally appends `--repo-dir ${target_repo} ` before
  `first.`). **Mitigation**: `push_slice_stack` grants are always same-repo in current usage
  (`/slice --stack` operates against the invocation repository only, per `please-grant.sh`'s
  `--stack` mint arm `pg_project_root` resolution) — the new `/slice --stack` line needs no
  `target_repo` branching of its own; only the pre-existing `/please push` line's
  `--repo-dir` fragment is retained unchanged.

## Context Extension Recommendations

None — `context/contracts/slice-landing-modes.md` already documents the `push_slice_stack`
class and the guard/wrapper asymmetry this task closes is a bug, not an undocumented pattern
worth a new context file.

## Appendix

- Search queries / commands used: `find`/`grep` for `git-push-granted.sh`, `guard-git-push.sh`,
  `push_slice_stack` across `agent-system/extensions/core/`; full reads of
  `agent-system/extensions/core/scripts/git-push-granted.sh`,
  `agent-system/extensions/core/hooks/guard-git-push.sh` (lines 1-300),
  `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` (`pg_grant_consume`,
  `pg_grant_consume_argv`, `pg_grant_consume_argv_once`, `pg_grant_find_match`,
  `pg_categorical_excluded`, `pg_stack_target_matches`, `pg_grant_revoke_scoped`'s singleton-
  bucket comment); `grep` of `test-guard-git-push.sh` for existing `push_slice_stack` and
  `push_slice_series` test coverage and for every `git-push-granted.sh` invocation.
- References: `agent-system/extensions/core/scripts/git-push-granted.sh`,
  `agent-system/extensions/core/hooks/guard-git-push.sh`,
  `agent-system/extensions/core/scripts/lib/push-grant-lib.sh`,
  `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh`.
