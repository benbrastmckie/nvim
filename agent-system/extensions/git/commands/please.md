---
description: Authorize one otherwise-blocked git action for this single invocation (user-only)
allowed-tools: Bash(git:*), Bash(gh:*), Bash(.claude/scripts/git-push-granted.sh:*), Bash(.claude/scripts/update-task-status.sh:*), AskUserQuestion
argument-hint: "<push request, e.g. 'push origin feature-x' or 'push tag v1.0.0 to origin'>"
---

# Command: /please

**Purpose**: Authorizes exactly ONE otherwise-blocked action per invocation — the human-facing
confirmation surface for the consent-gated push/destructive-action mechanism.
**User Only**: YES — Agents MUST NOT invoke this command. It is never available to an agent: it
appears in no skill-to-agent mapping, and its mint path (`hooks/please-grant.sh`) fires only on
this Claude Code session's own literal, human-typed prompt submission — never on an expanded
command body, and never on a prompt relayed from another agent (an inter-agent message arrives
wrapped in `<agent-message from="...">` tags, which never matches the mint hook's prefix check).
**Layer**: 1 (Direct execution)
**Delegates To**: none — this command IS the confirmation step; the actual grant was already
minted by `hooks/please-grant.sh` before this command body ever runs (see "How Minting Actually
Happens" below).

---

## Warning

**CRITICAL CAVEAT**: Typing `/please ...` proves to the system that a human submitted THIS
prompt — it does **not** prove that the command this command then runs is the one the human
meant. The grant is provenance, not intent-verification. For anything irreversible (a push, a
`git reset --hard`, a `git clean -fd`, a stash drop), **confirmation via `AskUserQuestion` before
the action runs is mandatory**, not optional, precisely because the grant alone cannot close
that gap.

---

## How Minting Actually Happens

A `UserPromptSubmit` hook (`hooks/please-grant.sh`) runs BEFORE this command body ever executes,
on the raw, literal text of the prompt you just typed. It parses the request, checks categorical
exclusions, and — if accepted — mints a single-use, HMAC-signed grant bound to the exact action,
remote/branch (or tag), commit SHA, and force-or-not. This command's own job is narrower: confirm
with the user, then run the ONE sanctioned command that consumes that grant. This command never
mints anything itself; if the mint hook refused (ambiguous request, categorical exclusion), there
is no grant to consume and the action below will fail closed with a clear error.

---

## Usage

```
/please push <remote> <branch>
/please push <branch> to <remote>
/please push tag <name> to <remote>
/please <push form> --force-with-lease
/please push <remote> <branch> --repo-dir <path>
/please push <branch> to <remote> --repo-dir <path>
/please git <any subcommand and arguments>
/please merge <number> [--repo <owner/repo>] [--method squash|merge|rebase]
/please retarget <number> to <base-branch> [--repo <owner/repo>]
/please delete remote branch <name> [--repo <owner/repo>]
/please close <number> [--repo <owner/repo>]
```

`--repo-dir <path>` (either order relative to `--force-with-lease`) names a git repository
nested inside this repository's working tree — a vendored dependency checkout, a submodule — as
the TARGET of the push itself. It is meaningful only for the two `push_branch` forms above
(`push <remote> <branch>` / `push <branch> to <remote>`); `push tag`, `review`, and every
destructive form have no target-repository meaning and the mint hook refuses the clause on any
of them. The grant store itself always stays in THIS repository, whichever repository the push
targets — see the never-list note below for the settled reading of "outside this repository".
A push into the nested package repository itself needs that repository's remote configured with
a push-only SSH URL (`git remote set-url --push <remote> <ssh-url>`) — never a change to its
lakefile URL, which stays the read/fetch URL the package manager resolves independently of what
this command pushes through.

(The mint hook's grammar also accepts the destructive-action forms documented in
`hooks/please-grant.sh` — `git reset --hard`, `git clean -fd`, `git checkout -- <path>`,
`git restore <path>`, `git stash drop`/`clear`, `git stash pop`/`git stash apply` (refused by
`guard-destructive-git.sh` only when the target entry was not created by this session) — for
the companion `guard-destructive-git.sh` grant check. This command's own body below covers the
push forms; a destructive-action request is confirmed and executed the same way, substituting
the literal git command for the wrapper invocation in STEP 4.)

**Open form**: `/please git <any subcommand and arguments>` — the literal `git ` prefix is
required (narrower than every other form's bare-form tolerance, deliberately: this is the one
form scoped to "any git subcommand," so the prefix is what keeps arbitrary free text from ever
being mistaken for one). Mints a single-use `git_command` grant bound to the **exact argv** —
the request text, with the leading `git ` stripped and internal whitespace collapsed to single
spaces (the one normalization applied, identically, at mint and at consume; never re-parsed or
re-interpreted beyond that). See "### Open-Class and Destructive Forms" below for how this
command's own STEP 2/STEP 4 differ for this form: the verbatim-argv echo is now the **only**
remaining check, since the grammar no longer narrows what can be requested by construction.

**Merge and further remote-write forms**: `merge`, `retarget`, `delete remote branch`, and
`close` are the `gh`-side counterparts to the destructive forms — no local/remote diff to show,
so they follow the SAME simplified STEP 2/STEP 4 flow described below, substituting the exact
`gh` command for the literal `git` one. `--repo` defaults to `origin`'s own resolved slug when
omitted. `--admin` (on a merge) is never typed at mint time — if the execution needs it,
`hooks/guard-gh-write.sh` itself performs a live eligibility check against the PR's current
state right before consuming the grant, refusing closed on anything it cannot resolve; a human
asking for `--admin` here is asking the EXECUTION step to request it, not minting a different
kind of grant.

### Authorizable Commands

| Form | Grant class | Refusal reasons that apply |
|------|-------------|------------------------------|
| `push <remote> <branch>` / `push <branch> to <remote>` / `push tag <name> to <remote>` | `push_branch` / `push_tag` | Never-list (below); categorical exclusions (bare `--force`, `--force-with-lease` on the default branch, `--mirror`, `--all`, `--tags`, `--prune`, a deletion refspec, more than one refspec) |
| `review <owner/repo> <number>` | `gh_review` | Never-list; editing an already-published review/comment is refused unconditionally, by no grant, ever. Also reaches `gh pr review <n> --approve` -- no separate `approve` class exists |
| `merge <number> [--repo <owner/repo>] [--method squash\|merge\|rebase]` | `merge` | Refuses once the local HEAD moves since mint; `--admin` is never part of this grammar -- `guard-gh-write.sh` decides, live, whether the execution may add it (see below) |
| `retarget <number> to <base-branch> [--repo <owner/repo>]` | `base_retarget` | Bound to the exact target base branch; a different branch on the same PR number does not match |
| `delete remote branch <name> [--repo <owner/repo>]` | `delete_merged_branch` | Bound to the exact branch name; this grant does not itself verify the branch was actually merged |
| `close <number> [--repo <owner/repo>]` | `close_without_merging` | -- |
| `git reset --hard` / `git clean -fd` / `git checkout -- <path>` / `git restore <path>` / `git stash drop`/`clear` / `git stash pop`/`apply` | `reset_hard` / `clean_fd` / `checkout_discard` / `restore_discard` / `stash_drop` / `stash_pop_foreign` | Never-list; `guard-destructive-git.sh`'s own concurrency-gated history-rewrite predicate and over-staging detectors are never reachable by any grant, this class included |
| `git <any subcommand and arguments>` (open form, literal `git ` prefix required) | `git_command` | Never-list, mechanically enforced in `hooks/please-grant.sh` **before mint** (credential/secret access, `.git` internals, a write to hooks/hook-settings/the push-grant store or key path, an absolute path outside this repository's working tree); the two tamper guards (`guard-git-push.sh` Responsibility B, `guard-gh-write.sh` Responsibility B) stay unconditionally unreachable by this or any grant |
| `task-status <exact update-task-status.sh invocation>` (non-git open form, literal `task-status ` prefix required) | `task_status_write` | Never-list, mechanically enforced in `hooks/please-grant.sh` **before mint**, identically to `git_command`'s own enforcement; a non-matching invocation argv leaves the grant live, unconsumed, and expiring on its own. This command runs the authorized invocation itself after one confirmation, like every other `/please` class. One grant now covers the WHOLE invocation's gate sequence inside `update-task-status.sh` — PHASE 0.4 (the lead-call gate) and PHASE 0.6 (the landing gate) both check it via the consume-once/check-many primitive (`pg_grant_consume_argv_once`), spent exactly once total, never twice. PHASE 0.5 and both tamper guards stay unconditionally unreachable by this or any grant; see `context/standards/push-consent-relay.md` for the worked example |

A refused never-list category is never grant-authorizable **regardless of wording** — see
"## Never-List" below for the full, settled category list this table's "Never-list" cells
reference.

**Two push-grant classes are deliberately absent from this table**: `push_slice_series` and
`push_slice_stack` are never minted by `/please` — only a typed `/slice --pr` or `/slice --stack`
mints them (`hooks/please-grant.sh`'s fourth and fifth mint prefixes). The landing push of an
in-flight stack-mode series is authorized by typing `/slice --stack`, not by this command.
`/please push <remote> <branch>` remains available and unchanged for every other branch push
(including the force-with-lease push of a rebuilt, already-pushed slice — see the git
extension's `context/contracts/slice-landing-modes.md`).

---

## Never-List (refused regardless of wording, enforced in THIS command's own logic — never by a
hook, since hooks exist to stop agents and this command is user-invoked)

Refuse immediately, before STEP 1, if the request asks for any of:
- Credential or secret access (reading, printing, or exfiltrating any key, token, password, or
  `.env`-shaped file)
- Deletion outside this repository. **Settled second reading, now that a target-repository
  argument exists**: "outside this repository" is read against the invocation repository's own
  working tree, so a git repository nested inside that tree (a vendored dependency checkout, a
  submodule) is INSIDE it and may be named by `--repo-dir`; any other absolute path is outside it
  and is refused. Reasoning: the never-list exists to stop `/please` becoming a general escape
  hatch to arbitrary filesystem paths, and a nested checkout the user already has open in their
  own working tree is not an arbitrary path — it is part of that tree, not an escape from it.
- `.git` internals (rewriting refs by hand, editing `.git/config`, `.git/hooks/`, packed-refs,
  or anything under `.git/` directly rather than through an ordinary git command)
- Disabling, editing, or removing hooks or hook settings (any write to `.claude/hooks/`,
  `.claude/settings.json`'s `hooks` key, or the push-grant store/key path — the latter is also
  mechanically blocked by `guard-git-push.sh`'s tamper guard, but this command refuses it by its
  own logic too, before that hook is ever reached)

If the request matches any of these, respond:
```
Refused: this request falls under /please's never-list ({matched category}). /please
authorizes one otherwise-blocked git action for THIS invocation only — it is not a general
escape hatch, and no wording changes that.
```
**STOP.**

---

## Execution

**EXECUTE NOW**: Follow these steps in sequence. Do not just describe what should happen —
actually perform each step.

### STEP 1: Parse the Request

**EXECUTE NOW**: Read `$ARGUMENTS` (the text after `/please`). This is informational for THIS
command body — the mint hook already parsed the literal prompt and either minted a grant or
didn't. Extract, from the same text, what you will show the user in STEP 2: remote, branch/tag,
whether `--force-with-lease` was requested, and whether a `--repo-dir <path>` clause was given.

If a `--repo-dir <path>` clause is present, resolve it the same way the mint hook did: run
`git -C "<path>" rev-parse --show-toplevel` to get its absolute toplevel and set `target_repo` to
that value. If no clause is present, set `target_repo` to the invocation repository's own
toplevel (`git rev-parse --show-toplevel`) — the two are then equal, which is what STEP 2's
`Repository:` line and STEP 3's confirmation label both test for below.

If `$ARGUMENTS` doesn't look like a push request matching the usage forms above (and isn't one
of the five destructive forms), say so and ask the user to retype it in an accepted form. Do not
guess at what they meant.

### STEP 2: Show the Exact Command and Its Effect

**EXECUTE NOW**: Compute and display local vs. remote state before asking for confirmation.

```bash
remote="{parsed remote}"
ref="{parsed branch or tag}"
# target_repo: set in STEP 1 above -- the resolved --repo-dir toplevel, or the invocation
# repository's own toplevel when no clause was given. Every git call below that reads
# TARGET repository state is prefixed with `git -C "$target_repo"` (never a `cd`, so nothing
# later in this command invocation inherits a changed CWD).
git -C "$target_repo" fetch "$remote" "$ref" --quiet 2>/dev/null || true
local_sha="$(git -C "$target_repo" rev-parse -q --verify "$ref" 2>/dev/null || echo "(local ref does not exist)")"
if remote_sha="$(git -C "$target_repo" rev-parse -q --verify "${remote}/${ref}" 2>/dev/null)"; then
  remote_exists=1
else
  remote_sha="(does not exist on remote)"
  remote_exists=0
fi
# Unconditional tracking probe -- runs on both the remote_exists=1 and remote_exists=0 paths
# below, distinctly named so it never shadows or reassigns this step's own `upstream` variable
# (that one is set only inside the remote_exists=0, no-slice-base branch further down).
tracking_is_tag=0
git -C "$target_repo" show-ref --verify --quiet "refs/tags/${ref}" && tracking_is_tag=1
tracking_prior_upstream="$(git -C "$target_repo" rev-parse --abbrev-ref --symbolic-full-name "${ref}@{u}" 2>/dev/null || true)"
if [ "$tracking_is_tag" = "1" ]; then
  tracking_line="a tag push sets no tracking"
elif [ -n "$tracking_prior_upstream" ] && [ "$tracking_prior_upstream" != "${remote}/${ref}" ]; then
  tracking_line="${ref} will be repointed from tracking ${tracking_prior_upstream} to ${remote}/${ref}"
else
  tracking_line="${ref} will be set to track ${remote}/${ref}"
fi
if [ "$remote_exists" = "1" ]; then
  commit_count="$(git -C "$target_repo" rev-list --count "${remote}/${ref}..${ref}" 2>/dev/null || echo 0)"
  ahead_line="${commit_count} ahead of ${remote}/${ref}"
else
  base=""; base_label=""
  case "$ref" in
    slice/*/*)
      series_id="${ref#slice/}"; series_id="${series_id%%/*}"
      slice_id="${ref##*/}"
      # Unprefixed deliberately: the slice series document lives in the INVOCATION repository's
      # own specs/ tree, never the target repository's, so this read is never -C'd.
      series_doc="specs/.orchestration/slices/${series_id}.json"
      if [ -f "$series_doc" ]; then
        base="$(jq -r --arg id "$slice_id" \
          '.slices[]? | select(.id == $id) | .base_commit // empty' \
          "$series_doc" 2>/dev/null | head -n1)"
        [ -n "$base" ] && base_label="recorded slice base ${base}"
      fi
      ;;
  esac
  if [ -z "$base" ]; then
    upstream="$(git -C "$target_repo" rev-parse --abbrev-ref --symbolic-full-name "${ref}@{u}" 2>/dev/null || true)"
    [ -z "$upstream" ] && upstream="$(git -C "$target_repo" symbolic-ref --short HEAD 2>/dev/null || true)"
    if [ -n "$upstream" ] && git -C "$target_repo" rev-parse -q --verify "$upstream" >/dev/null 2>&1; then
      base="$(git -C "$target_repo" merge-base "$ref" "$upstream" 2>/dev/null || true)"
      [ -n "$base" ] && base_label="merge-base with ${upstream} (${base})"
    fi
  fi
  if [ -n "$base" ]; then
    commit_count="$(git -C "$target_repo" rev-list --count "${base}..${ref}" 2>/dev/null || true)"
  fi
  if [ -n "${commit_count:-}" ]; then
    ahead_line="new branch; ${commit_count} commit(s) since ${base_label}"
  else
    ahead_line="new branch; no remote history to compare"
  fi
fi
invocation_toplevel="$(git rev-parse --show-toplevel 2>/dev/null)"
```

Display:
```
Please Summary
==============

Action:       push {ref} to {remote}{ (--force-with-lease) if requested}
Local SHA:    {local_sha}
Remote SHA:   {remote_sha}
Commits:      {ahead_line}
Tracking:     {tracking_line}
```

If `target_repo` differs from `invocation_toplevel` (a `--repo-dir` clause was given), render
one more line **immediately after `Action:`**, before any other rendering decision — a
confirmation that does not say which repository it concerns cannot discharge this command's own
provenance-not-intent caveat above:
```
Repository:   {target_repo} (this repository is {invocation_toplevel})
```

### STEP 3: Confirm Before Any Irreversible Step

**EXECUTE NOW**: Ask via `AskUserQuestion` — mandatory, never skipped, per the caveat above.

When `target_repo` differs from `invocation_toplevel`, name the target repository in the "Yes"
option's label so the confirmation itself states which repository is affected:

```json
{
  "question": "Proceed with this push?",
  "header": "Confirm /please",
  "multiSelect": false,
  "options": [
    {"label": "Yes, push {ref} to {remote}", "description": "Runs the sanctioned wrapper, consuming the grant just minted for this exact action"},
    {"label": "Cancel", "description": "Abort without pushing. Revokes the grant so it cannot be used by a later, different command."}
  ]
}
```

(When a `--repo-dir` target was given, the "Yes" label becomes `"Yes, push {ref} to {remote} in
{target_repo}"` instead of the plain form above.)

**Response handling**:
- **"Yes, push ..."**: **IMMEDIATELY CONTINUE** to STEP 4.
- **"Cancel"**: run `bash .claude/scripts/git-push-granted.sh --revoke`, display "Cancelled. No
  push was performed; the grant was revoked." and **STOP**.

### STEP 4: Execute — Through the Sanctioned Wrapper, Never a Bare `git push`

**EXECUTE NOW**:

```bash
bash .claude/scripts/git-push-granted.sh --remote "$remote" --ref "$ref" \
  $( [ "$force_with_lease_requested" = "1" ] && echo --force-with-lease ) \
  $( [ "$target_repo" != "$invocation_toplevel" ] && printf -- '--repo-dir %q' "$target_repo" )
```

Prefer `--force-with-lease` (which the wrapper resolves against the currently observed remote
SHA via `git`'s own lease mechanism) over a bare `--force` whenever the request asked for any
force form — bare `--force` is categorically excluded from every grant and the wrapper will
refuse it regardless.

**If the wrapper fails** (no matching grant, expired, wrong target, or the push itself failed):
display its stderr verbatim and **STOP** — do not retry with a bare `git push`, which the push
guard hook will block unconditionally, and do not widen the request to work around the failure.

**If it succeeds**: display the wrapper's own success line and **STOP**. Do not log the action
a second time — `scripts/git-push-granted.sh` already appended the `push_grant_consumed` audit
event via `scripts/events-append.sh`.

---

### Open-Class, Destructive, and Remote-Write Forms: Simplified STEP 2 / STEP 4

A destructive form, the open form, or a merge/remote-write form has no remote/local diff to
compute, so skip STEP 2's push diff block entirely — the local/remote SHA, tracking, and
ahead-count fields have no meaning for any of these. Use this narrower flow instead:

**STEP 2**:
- **destructive or open form**: compute `argv` as `$ARGUMENTS` with the `/please` prefix
  already removed by the harness, the leading `git ` stripped if present, and internal
  whitespace collapsed to single spaces — the IDENTICAL, deterministic normalization
  `hooks/please-grant.sh` applied at mint time (see that file's `pg_argv_canonicalize`-based
  open arm). Display `Action: run exactly: git {argv}`.
- **merge/retarget/delete-remote-branch/close**: construct `cmd` as the literal `gh` command
  the grant was minted for (`gh pr merge {number} --repo {repo} [--method {method}]`,
  `gh pr edit {number} --base {base} --repo {repo}`,
  `gh api -X DELETE repos/{repo}/git/refs/heads/{branch}`, or `gh pr close {number} --repo
  {repo}`). Display `Action: run exactly: {cmd}`. Re-read the pull request's CURRENT state in
  the same breath, exactly as the `review` form already requires — `gh pr view {number} --repo
  {repo} --json mergeable,reviewDecision,mergeStateStatus`.

Either way this line **is** the whole remaining check for these forms — the grammar no longer
narrows what can be requested by construction, so a confirmation that does not show the EXACT
command that will execute cannot discharge this command's own provenance-not-intent caveat
above. If the command does not look like what the user actually asked for, STOP here and ask
them to retype the request rather than guessing a correction — a guessed correction would
itself be unminted and would fail closed at consume time regardless.

**STEP 3**: ask via `AskUserQuestion` exactly as before, with the "Yes" option's label reading
`"Yes, run {cmd}"` (or `"Yes, run git {argv}"` for the destructive/open forms).

**STEP 4**: run the literal command directly — never through `git-push-granted.sh`, which only
ever consumes a `push_branch`/`push_tag` grant:
```bash
{cmd}   # or: git ${argv}
```
`guard-destructive-git.sh` (every destructive class, or the open class whenever `argv` happens
to match one of its recognized destructive shapes), `guard-git-push.sh` (the open class
whenever `argv` happens to be a push form the closed push grammar could not otherwise produce a
matching grant for), or `guard-gh-write.sh` (`merge`/`base_retarget`/`delete_merged_branch`/
`close_without_merging`, and `--admin` on a merge specifically via its own live eligibility
check, never a mint-time flag) consumes the grant the one time a command that canonicalizes to
or exactly matches the bound value runs. If no hook's own pattern recognizes the command at
all, no grant lookup of any kind occurs and the command simply runs unconditionally — the open
class was never a new restriction on commands nothing already gated; it only widened which
commands `/please` itself can MINT a grant for.

**If the command fails** (git/gh itself refuses, or a hook blocks it): display the error
verbatim and **STOP** — do not retry with a different spelling, which would not match the bound
value and would fail closed for an unrelated reason (byte-for-byte mismatch, not "no grant at
all"). If a `--admin` merge is refused by the live eligibility check specifically, retry without
`--admin` only if the user confirms that is still wanted — the grant itself is still live.

---

### Non-Git Open Form (`task-status`): Executes After One Confirmation

The `task-status` form is structurally like the open `git_command` form above (bound to the
exact invocation argv, never a looser tuple): **this command runs the authorized invocation
itself**, after one `AskUserQuestion`, exactly like every other `/please` class. The grant is
already argv-exact and single-use, minted by `hooks/please-grant.sh` before this command body
ever runs (see "How
Minting Actually Happens" above) — the user is already approving that exact argv interactively
before anything executes, so running what was just approved does not widen the approval surface.
This command's `allowed-tools` frontmatter names exactly one additional script path,
`Bash(.claude/scripts/update-task-status.sh:*)`, mirroring the existing
`Bash(.claude/scripts/git-push-granted.sh:*)` entry's own form — nothing broader, no directory,
no wildcard beyond that one path. Consumption happens inside `update-task-status.sh` itself, at
PHASE 0.4 (the lead-call gate) and PHASE 0.6 (the landing gate); one grant covers BOTH, spent
exactly once total via the consume-once/check-many primitive (`pg_grant_consume_argv_once`) —
see `context/standards/push-consent-relay.md`.

**STEP 2**: compute `argv` as `$ARGUMENTS` with the `/please` prefix already removed by the
harness and the leading `task-status ` stripped, internal whitespace collapsed to single
spaces — the IDENTICAL normalization `hooks/please-grant.sh` applied at mint time. Display:
```
Please Summary
==============

Action:  run exactly: bash .claude/scripts/update-task-status.sh {argv-tail}
```
where `{argv-tail}` is `argv` with its leading `update-task-status.sh` token removed.

**Correctness condition — state before asking**: `update-task-status.sh` captures
`UTS_ORIGINAL_ARGV_TEXT` as `basename($0) $*`, so running
`bash .claude/scripts/update-task-status.sh {argv-tail}` reproduces the bound argv exactly and
the grant matches. If `argv`'s first token is NOT `update-task-status.sh`, **STOP** and ask the
user to retype the request in the accepted form — do not guess a correction, which would be
unminted and would fail closed at consume time for an unrelated reason (byte-for-byte mismatch,
not "no grant at all").

**STEP 3**: ask via `AskUserQuestion`,
`"Yes, run bash .claude/scripts/update-task-status.sh {argv-tail}"` / `"Cancel"`.
- **"Yes, run ..."**: **IMMEDIATELY CONTINUE** to STEP 4.
- **"Cancel"**: run `bash .claude/scripts/git-push-granted.sh --revoke` (the shared revoke path
  every class uses — see `push-grant-lib.sh`'s `pg_grant_revoke`), display "Cancelled. No status
  write was performed; the grant was revoked." and **STOP**.

**STEP 4: Execute**

**EXECUTE NOW**:
```bash
bash .claude/scripts/update-task-status.sh {argv-tail}
```

**If the command fails** (no matching grant, expired, wrong argv, or `update-task-status.sh`
itself refuses for an unrelated reason): display its stderr verbatim and **STOP** — do not retry
with a different spelling, which would not match the bound value and would fail closed for an
unrelated reason, and do not widen the request to work around the failure. This mirrors the open
`git_command` form's own failure handling above.

**If it succeeds**: display the command's own output and **STOP**. Do not log the action a
second time — `update-task-status.sh` already recorded the `push_grant_consumed` audit event via
`pg_grant_consume_argv_once`.

---

## Agent Restrictions

This command MUST NOT be invoked by any agent, skill, or automated process. It appears in no
skill-to-agent mapping. Its mint path is a `UserPromptSubmit` hook that fires only on a literal
human prompt submission — a dispatched subagent has no prompt-submission pipeline to trigger it,
and an inter-agent relayed message arrives wrapped in a way that never matches the hook's
prefix check (verified empirically; see `hooks/please-grant.sh`'s header comment).
