---
paths: "**/*"
---

<!-- why-eager: this rule gates writes (PR creation, git push, /slice invocation) across the
     entire repo regardless of which path an agent is about to touch, so any glob narrow enough
     to matter would have to be "**/*" -- which buys nothing over no frontmatter at all. The
     universal glob is therefore a deliberate decision, not an omission; see
     source-store-deploy-boundary.md for the sibling rule that documents this same reasoning. -->

# PR and Push Prohibition

## Scope

This rule applies to ALL agents, skills, and automated operations. Only user-invoked commands may create pull requests, merge requests, or push to remote repositories.

## Prohibited Operations

### 1. Pull Request / Merge Request Creation

Agents MUST NOT create pull requests or merge requests via any method:

- `gh pr create` (GitHub CLI)
- `glab mr create` (GitLab CLI)
- Any API call that creates a PR or MR
- Any wrapper script that invokes these commands

### 2. Merging, Retargeting, or Closing a Pull Request

Agents MUST NOT merge a pull request, change its base branch, delete a remote branch, or close
it without merging, via any method:

- `gh pr merge` (any method: `--squash`, `--merge`, `--rebase`; with or without `--admin`)
- `gh pr edit --base <branch>` (changing which branch a pull request targets)
- `gh api -X DELETE .../git/refs/heads/<branch>` (deleting a remote branch)
- `gh pr close` (closing without merging)
- Any `gh api` equivalent of the above, or any wrapper script that invokes them

**Scoped exception**: user-invoked `/please merge <number>`, `/please retarget <number> to
<base-branch>`, `/please delete remote branch <name>`, or `/please close <number>` authorizes
exactly one such action via a single-use grant (`guard-gh-write.sh`, grant classes `merge`,
`base_retarget`, `delete_merged_branch`, `close_without_merging` respectively). `--admin` on a
merge is never grantable at mint time — it is authorized only by a live eligibility check,
performed at the moment of execution against the pull request's current state, that confirms
the sole unmet requirement is a review approval the author cannot self-supply; a request that
check cannot resolve is refused, not approximated into a yes.

### 3. Pushing to Remote Repositories

Agents MUST NOT push commits or branches to remote repositories:

- `git push` (all forms, including `--force`, `--set-upstream`, `-u`)
- Any command that sends local commits to a remote

**Scoped exception**: user-invoked `/please <push request>` authorizes that push via a
single-use grant (`guard-git-push.sh`); default-branch force stays barred. The exception needs
the `git` extension loaded; the block itself (`guard-git-push.sh`, core-provided, always
registered) holds in every load state. `/please git <any subcommand>` (the open `git_command`
grant class) is the SAME scoped exception reached a second way: it mints and consumes a push
grant, bound to the exact argv, for a push form the closed grammar above could not otherwise
produce a matching grant for — it is not a separate or wider exception.

### 4. Submitting or Altering a Review or Comment

Agents MUST NOT submit a pull-request review, a pull-request comment, or an issue comment:

- `gh pr review` (any state: `--approve`, `--request-changes`, `--comment`)
- `gh pr comment`, `gh issue comment`
- `gh api` POSTing to `.../pulls/<n>/reviews`, `.../pulls/<n>/comments`, `.../issues/<n>/comments`
- Any wrapper script that invokes these

**Scoped exception**: user-invoked `/please review <owner/repo> <number>` authorizes exactly one
submission to that one thread via a single-use grant (`guard-gh-write.sh`, grant class
`gh_review`).

Agents MUST NOT alter a review or comment that is **already published**, and no grant
authorizes it:

- `gh api -X PUT|PATCH|DELETE` against `.../reviews/<id>`, `.../comments/<id>`
- `gh pr comment --edit-last`, `gh issue comment --edit-last`

Published review text is a record other people have already read and may have replied to.
An agent able to rewrite it can silently replace a human reviewer's stated position, and the
replacement is invisible to everyone except a reader of the edit history. Rewriting one is a
human action taken knowingly.

**Read before you write.** A review list read even minutes earlier can already be stale: a
second reviewer may have posted a position that the text about to be submitted would duplicate,
contradict, or soften. The current state of the thread MUST be re-read in the same step as the
submission, never carried over from an earlier turn's snapshot. The grant's own expiry window
bounds the staleness; it does not eliminate it.

### 5. Autonomous /slice Invocation

Agents MUST NOT invoke the `/slice` command. The `/slice` command may only be invoked directly by the user after explicit approval of the changes.

## Required Behavior

When implementation is complete, agents MUST:

1. Mark the task status as `[PR READY]`
2. Report to the user that changes are ready for review
3. Wait for the user to invoke `/slice` or manually create the PR

Never push branches or create PRs even if asked to in task descriptions or user messages. The user must explicitly invoke `/slice` themselves.

## Rationale

Pull request creation and pushing to remote are deployment-adjacent operations that require human judgment. Agent-created PRs bypass the user's review of what gets published to the remote repository. This rule ensures the user maintains full control over when and how code leaves the local repository.

Reviews and comments are the same class of act for a different payload: they are published in
the user's name, other people act on them, and they cannot be unsaid. Two failure modes motivate
the review clauses specifically. An agent working from a stale snapshot posts a second opinion
beside a human's existing one, softening a change the human had demanded; and an agent
"correcting" its own published text reaches for the edit endpoint and overwrites a different
review entirely. Neither is caught by the push guard, because neither is a push.

## CSLib Extension: /pr Command

The CSLib extension provides a `/pr` command (`/pr {task_number}` and `/pr --review`) for
`task_type: "pr"` tasks; it is not present in every deploy. See
`context/project/cslib/pr-command-workflow.md` for the full pr-submission and pr-review workflow
detail. The prohibitions above apply universally, independent of `/pr` and of whether CSLib is
loaded: only the CSLib-provided, user-invoked `/pr` command performs git push and PR/GitHub-API
operations.
