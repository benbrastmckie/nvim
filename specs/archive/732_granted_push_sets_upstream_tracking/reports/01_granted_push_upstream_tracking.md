# Research Report: Task #732

**Task**: 732 - Granted push sets upstream tracking
**Started**: 2026-11-25T00:00:00Z
**Completed**: 2026-11-25T00:00:00Z
**Effort**: small (single-function change to one script, plus adjacent test additions)
**Dependencies**: None blocking; shares two files with other in-flight/open records (see Risks)
**Sources/Inputs**: Codebase read — `agent-system/extensions/core/scripts/git-push-granted.sh`,
`scripts/lib/push-grant-lib.sh`, `hooks/guard-git-push.sh`, `commands/please.md`,
`scripts/tests/test-guard-git-push.sh`, `scripts/tests/test-please-grant.sh`, `.claude-extensions.json`,
`specs/state.json`
**Artifacts**: — this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- `git-push-granted.sh` builds `PUSH_ARGS=(push "$remote" "$ref")` with no `-u`/`--set-upstream`
  and no follow-up tracking call, so every granted branch push lands with
  `branch.<name>.remote`/`branch.<name>.merge` unset — confirmed by direct reading of the file;
  this matches the dispatch's own root-cause finding exactly.
- `is_tag`/`ACTION_CLASS` already fully discriminates branch vs. tag pushes before `PUSH_ARGS`
  is built; no new detection logic is needed to withhold tracking from a tag push.
- The grant-minting precondition (`pg_grant_find_match` requires `refs/heads/${ref}` to resolve
  for `ACTION_CLASS=push_branch`) already guarantees `ref` names an existing local branch
  whenever a branch grant is consumed — there is no third ref-form reachable through `/please`'s
  grammar that needs an extra guard beyond the existing `is_tag` check (settles dispatch item 4).
- `guard-git-push.sh`'s own argv scanner (line ~129) already treats `-u`/`--set-upstream` as a
  no-op token when parsing a directly-typed `git push`, so adding `-u` inside the wrapper's
  internal `git push` call is invisible to — and requires no change in — that hook; the hook
  only pattern-matches literal `git push` text in a Bash tool-call string, never the wrapper's
  own internal subprocess invocation.
- Two viable implementation shapes exist (argv `-u` vs. a separate post-push
  `git branch --set-upstream-to`); recommendation below leans toward the separate-call form
  because it is the only one that can implement dispatch item 2's policy choice (what happens to
  an already-different upstream) without extra state-probing complexity, while keeping the
  consumed-grant invariant intact either way.
- `commands/please.md`'s STEP 2 display block already carries task 707's remote/local-SHA probe
  (completed); a one-line addition naming the tracking effect fits in the `Display:` section
  without touching 707's probe logic, which lives in a separate bash block above it.

## Context & Scope

Researched the exact mechanism by which `/please push <remote> <branch>` pushes a branch
without ever establishing `git`'s upstream-tracking configuration for that branch, and the
options for closing that gap for branch pushes while leaving tag pushes untouched. Scope is
confined to `agent-system/extensions/core/scripts/git-push-granted.sh` (the edit site) and its
immediate collaborators (`push-grant-lib.sh`, `guard-git-push.sh`, `commands/please.md`,
the two existing test suites) — consistent with the dispatch's explicit
"no widening into grant minting or consumption" and "no new outward-facing capability"
constraints. Did not touch `hooks/please-grant.sh`'s minting grammar or
`push-grant-lib.sh`'s verify/consume primitives; confirmed by reading both that neither
currently references tracking at all, so there is nothing in them to reconcile.

## Findings

### Codebase Patterns

**Root cause, confirmed by direct read.** `scripts/git-push-granted.sh` (current content, lines
~110-118):

```bash
PUSH_ARGS=(push "$remote" "$ref")
[ "$force" = "lease" ] && PUSH_ARGS+=(--force-with-lease)

if ! git "${PUSH_ARGS[@]}"; then
  echo "ERROR: git push failed after the grant was already consumed. The grant is gone; a new" >&2
  echo "/please request is required to retry." >&2
  exit 2
fi

echo "git-push-granted.sh: pushed ${remote} ${ref} (force=${force})."
exit 0
```

`is_tag` is parsed from the `--tag` CLI flag (set by `please.md`'s STEP 4 only for the tag
grammar form) and drives `ACTION_CLASS` (`push_branch` vs. `push_tag`) and `MATCH_REF`
(`refs/tags/${ref}` for tags) well before `PUSH_ARGS` is ever built. This value is available,
unused, and exactly the discriminator the dispatch says must be reused rather than re-derived.

**Grant-minting precondition already restricts `ref` to a real local branch for
`push_branch`.** In `push-grant-lib.sh`, `pg_grant_find_match()`:

```bash
if [ "$action_class" = "push_branch" ]; then
  head_sha="$(git rev-parse --verify --quiet "refs/heads/${ref}" 2>/dev/null)" || return 1
```

A branch grant simply cannot be minted or matched unless `refs/heads/${ref}` resolves at mint
time. Combined with `pg_categorical_excluded`'s blanket refusal of `:ref` deletion forms,
multi-refspec pushes, `--mirror`/`--all`/`--tags`/`--prune`, this means every `ACTION_CLASS=push_branch`
grant the wrapper ever consumes names a plain, existing local branch — never a SHA, a `src:dst`
refspec, or `HEAD`. **This settles dispatch item 4**: no additional ref-form guard beyond the
existing `is_tag` check is needed; the grammar reachable through `/please` cannot produce a
third case.

**`guard-git-push.sh` already tolerates `-u`/`--set-upstream` as inert tokens** (its own argv
scanner, ~line 129, for when a human types `git push -u ...` directly rather than through the
wrapper):

```bash
-u|--set-upstream|--dry-run|-n|-v|--verbose|-q|--quiet|--follow-tags|--atomic|--no-verify) continue ;;
```

More importantly: this hook is a `PreToolUse` hook that pattern-matches the **literal Bash
tool-call command string** for `git push` (`grep -oE '...git[[:space:]]+push[^;&|]*'` against
`COMMAND_SCAN`). The wrapper's own internal `git "${PUSH_ARGS[@]}"` call happens as a subprocess
*inside* `git-push-granted.sh`'s own already-approved execution — the Bash tool call the agent
issues is `bash .claude/scripts/git-push-granted.sh --remote ... --ref ...`, which contains no
literal `git push` substring and is never intercepted by this hook at all. **Adding `-u` (or any
other flag) to the wrapper's internal `PUSH_ARGS` requires zero changes to `guard-git-push.sh`**
— confirmed by reading the hook's full matching logic, not inferred.

**`commands/please.md`'s STEP 2 already carries task 707's remote/local-SHA probe** (that task
is `completed` per `specs/state.json`, so there is no live concurrency collision on this file
right now — only an ordering note for future edits). The probe block (git fetch, `local_sha`,
`remote_sha`, `ahead_line` computation) is a self-contained bash block; the `Display:` block
immediately below it renders four lines (`Action:`, `Local SHA:`, `Remote SHA:`, `Commits:`).
A fifth line (e.g. `Tracking:`) can be appended to that same `Display:` block without touching
a single line of 707's probe logic above it — the two are structurally separate, so "different
lines" from the dispatch's coordination note is concretely true, not just nominally so.

**Existing test fixture already drives the wrapper against a real bare-remote push.**
`scripts/tests/test-guard-git-push.sh`'s "Item 5: valid-grant success case" section builds a
real `git init --bare` remote via `make_push_fixture`, mints a grant, invokes the deployed-shaped
wrapper (`deployify` + `bash .claude/scripts/git-push-granted.sh --remote origin --ref feature-x`),
and asserts `remote_sha == local_sha` plus grant consumption and the audit event. This is the
exact fixture shape a new upstream-tracking assertion slots into: after the wrapper call,
`git -C "$repo" config --get branch.feature-x.remote` and `branch.feature-x.merge` can be
asserted directly, and `make_push_fixture`'s `checkout -q -b feature-x` already leaves
`feature-x` untracked at fixture-build time, so a "first push creates tracking" case needs no
new fixture variant. A "branch already tracks something different" case needs one new helper
(e.g. `git -C "$repo" branch --set-upstream-to=origin/other-branch feature-x` after creating a
second remote branch) rather than a new fixture function from scratch.

### External Resources

Not applicable — this is a pure local-script, local-git-semantics change; no external library
or API is involved. `git push -u`'s semantics (silently repoints `branch.<name>.remote`/`.merge`
to the pushed target with no diff/warning of the prior value, whether or not one existed) is
standard, long-stable Git behavior, not something to verify against a changing external source.

## Recommendations

**Decision-point 1 (argv `-u` vs. separate post-push call)**: favor the **separate call**
form — `git branch --set-upstream-to="${remote}/${ref}" "${ref}"` executed only after the `git
push` in `PUSH_ARGS` has already returned success, guarded `|| true` (or an explicit non-fatal
warning on stderr) so a tracking-config failure can never flip an already-landed push into a
reported failure. Rationale:
- It is the only shape that can implement whatever decision item 2 settles on (overwrite /
  leave-alone / report-the-change) without first probing `${ref}@{u}` *before* deciding whether
  to even attempt `-u` — which is itself a second git call, so the "argv is one line" simplicity
  argument for `-u` mostly evaporates once item 2 requires a pre-check anyway.
- It keeps the first existing failure path (`git push` itself fails → `exit 2`, grant already
  consumed, no retry) completely unchanged — the new call sits strictly after that check, never
  interacts with it.
- `please.md`'s STEP 2 already computes an analogous "does the ref exist / what does it track"
  probe (707's remote-sha block) using `git rev-parse --abbrev-ref --symbolic-full-name
  "${ref}@{u}"` — the exact primitive needed to detect a pre-existing, possibly-different
  upstream before deciding what to do in item 2. Reusing that same primitive inside the wrapper
  keeps the codebase's one way of asking "what does this branch track" rather than inventing a
  second.

**Decision-point 2 (repoint policy)**: of the three options the dispatch names (silently
overwrite / leave alone / report), "report" is the most defensible read of
`push-grant-lib.sh`'s own stated design posture (fail-closed, never silently surprising, "one
surface built for checking an irreversible action" per the dispatch's own item 2 framing) without
being a behavior change beyond this record's stated scope (it does not touch what is pushed or
to where — it only adds an informational line to stdout naming the prior and new upstream when
they differ). A plain `-u`-always approach silently repoints with zero indication, which is the
one branch of this choice that most directly reproduces a smaller version of the original
complaint (an operator surprised about tracking state). Final choice is explicitly left open for
planning per the dispatch's "do not pre-decide" instruction — this is a recommendation, not a
foreclosure.

**Decision-point 4 settled**: no additional ref-form guard is needed (see Findings above); carry
the existing `is_tag` check forward unchanged as the sole discriminator.

**please.md STEP 2**: add one `Tracking:` line to the existing `Display:` block (not to 707's
probe bash block), computed from the same `upstream`/`remote_sha`/`local_sha` variables 707's
block already establishes — e.g. "will be set to `${remote}/${ref}`" for a new branch, or a
repoint notice when `upstream` already resolves to something else. This is additive to that
block, not a rewrite of it.

**Test additions**: extend `scripts/tests/test-guard-git-push.sh`'s existing Item 5 fixture
family (not a new file) with: (a) a new-branch push asserting `branch.<name>.remote`/`.merge`
now set and `git branch -vv`/`git status` reflect the tracking relationship; (b) a tag push
through the wrapper asserting neither config key is set (negative case, using the existing
`--tag` invocation path); (c) a `--force-with-lease` push of an already-tracking branch behaving
identically to current behavior; (d) a push of a branch already tracking a *different* upstream,
asserting whichever policy decision-point 2 settles on. `scripts/tests/test-please-grant.sh`
needs no changes — it tests the mint/grammar side only, which this record does not touch.

## Decisions

- Confirmed: no change needed to `hooks/please-grant.sh`, `push-grant-lib.sh`'s mint/verify/
  consume functions, or `hooks/guard-git-push.sh` — the entire change is containable inside
  `git-push-granted.sh` (plus an optional `please.md` STEP 2 display line), as the dispatch's
  own "no widening" constraint anticipates.
- Confirmed (dispatch item 4): the existing `is_tag` discriminator is sufficient; no further ref-
  form guard is needed, because the grant-minting precondition already restricts `push_branch`
  grants to names that resolve as existing local branches.
- Confirmed: adding `-u`/`--set-upstream` to the wrapper's internal `git push` invocation (if
  that shape were chosen) requires no change to `guard-git-push.sh`, since that hook never sees
  the wrapper's internal subprocess call, only the literal Bash tool-call text that invokes the
  wrapper itself.

## Risks & Mitigations

- **File-sharing with task 727** (`git_extension_extraction`, status `not_started`, which MOVES
  `git-push-granted.sh` into a new extension): mitigate by landing this record first, per the
  dispatch's own ordering note, or by re-resolving the file's path through
  `.claude-extensions.json` at implementation time if 727 has landed first in the interim.
- **File-sharing with task 707** on `commands/please.md`: 707 is already `completed`, so there
  is no live concurrency hazard at research time; the risk is purely editorial (don't touch
  707's probe block) and is addressed by the "append one `Display:` line" recommendation above.
- **Non-fatal tracking-call failure reporting**: if the separate-call shape is chosen, ensure the
  non-fatal path still surfaces *something* observable (a stderr note) rather than swallowing
  the failure silently — a silent swallow would reintroduce a smaller version of the same
  "untracked and nobody told me" problem this record exists to close, just for the rarer case of
  the tracking call itself failing after a successful push.

## Context Extension Recommendations

None. This system's own convention for this exact file pair is inline header documentation
(both `git-push-granted.sh` and `push-grant-lib.sh` carry extensive design-rationale comments
directly in the script, not a separate `context/` doc), and `index.json` shows no dedicated
git-push-grant context file to extend. The implementation should extend `git-push-granted.sh`'s
own header comment to describe the new tracking behavior and the chosen policy for decision-
point 2, consistent with that existing convention, rather than creating a new context file.

## Appendix

- Files read in full or in relevant part: `agent-system/extensions/core/scripts/git-push-granted.sh`,
  `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` (full), `agent-system/extensions/core/hooks/guard-git-push.sh`
  (header + argv-scan section), `agent-system/extensions/core/commands/please.md` (full),
  `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` (setup + Items 4-7 sections),
  `.claude-extensions.json` (core extension's `source_dir`), `specs/state.json` (status of tasks 707/727/702).
- Searches run: `grep` for `set-upstream-to`/`git branch -vv`/`--set-upstream` across
  `agent-system/extensions/core`; `jq` query of `.claude/context/index.json` for git/push/
  upstream/tracking topic coverage (one unrelated hit: `project/neovim/patterns/merge-tracking-contract.md`).
