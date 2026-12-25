# Git Workflow Narrative and Elaboration

This is the lazily-loaded companion to `rules/git-workflow.md`. The eager core there carries
every forbidden-operation list and write-gating prohibition an agent must know **before**
committing or running a destructive git command; commit-message SHAPE itself (the subject
convention, length bound, and trailer rules) is owned by `context/contracts/scribe-prose.md`, not
by either of these two files. This file carries the reactive elaboration: mechanism detail,
lifecycle description, and narrative that is useful once an agent is already following the
core's rules, but is never itself a pre-action gate.

## Commit-Per-Green-Substep Mandate — Elaboration

The eager core states the mandate in one binding sentence. The mechanism detail behind it:

- **Sub-step granularity**: a "sub-step" is a `progress-file.md` objective transitioning to
  `status: "done"` — the same unit `files_touched` accumulates against (see
  `context/formats/progress-file.md`).
- **"Green" means verified, not merely attempted**: the objective's own verification criteria
  passed (a check ran and succeeded, files were confirmed to exist and be non-empty, or a
  build/test step passed where applicable) — per `checkpoint-before-overflow.md`'s green/RED
  distinction. "Some tool calls happened" is NOT green; an unverified edit is still
  partial/incomplete work per the "Do Not Commit" list and stays uncommitted until it can be
  confirmed green.
- **Atomic-batch objectives**: a plan may declare a phase `Commit Mode: atomic-batch` (see
  `context/formats/plan-format.md`'s `## Verification Tiers` section, the authoritative home of
  the `Commit Mode` field definition). When it does, the sub-step IS the whole batch: one
  `progress-file.md` objective spans the phase's declared file set, and intermediate per-file
  states are expected to be red and MUST NOT be committed. This is consistent with, not an
  exception to, the sub-step granularity definition above — "a `progress-file.md` objective
  transitioning to `status: "done"`" was already unit-agnostic; this bullet makes the
  multi-file case explicit rather than redefining it. The objective's own green criterion is the
  batch-level verification taken at the phase's declared tier; one commit then covers the whole
  batch. **Anti-abuse guard**: the batch must be declared in the plan in advance — an implementer
  may NOT retroactively widen a batch to avoid committing already-green work.
- **Staging reuses the existing `implement` scope verbatim** — task dir + `plan_path` + the
  agent's self-reported `modified_files` (`context/standards/git-staging-scope.md`) and
  `checkpoint-before-overflow.md`'s green-commit branch. This is NOT a second staging codepath:
  the same under-stage-never-over-stage discipline and the same forbidden `git add -A` /
  `git commit -am` operations apply identically to sub-step commits.
- **Message convention**: `task {N} phase {P}.{O}: {objective_description}` — a finer-grained
  subject than the whole-phase `task {N} phase {P}: {phase_name}` form, used specifically for a
  single objective's green commit within a phase still in progress. Both forms satisfy
  `context/contracts/scribe-prose.md` §1's task-scoped subject shape, which owns the convention
  now; this is the one surviving per-objective naming detail that contract's general shape rule
  does not spell out on its own.

## Never-Run Over-Staging Bullets — Full Per-Form Rationale

The eager core compacts the four over-staging forms into one bullet. The full per-form
rationale behind it:

- **`git add -A` (or `git add .`)** — stages the entire working tree, silently pulling in
  concurrent-session or unrelated stray edits; use targeted, work-scoped staging instead.
- **A directory or glob `git add` pathspec** (e.g. `git add -- some/dir/`, `git add some/dir`,
  `git add src/*.lean`) — stages every modified file the pathspec expands to, the identical
  over-staging harm as `git add -A`/`git add .` in a narrower disguise. The sanctioned explicit
  multi-file list (e.g. `git add -- a.lean b.lean`) is unaffected and remains permitted.
- **`git commit -am`** — implicitly stages all tracked-file modifications, the same
  over-staging problem as `git add -A`.

See `context/standards/git-staging-scope.md` for the per-operation commit-scope contract
these four forms all violate.

## No Destructive Git on Uncommitted Work — Snapshot Mode Detail

The eager core keeps the forbidden-operations list and the "snapshot first via
`git-snapshot.sh`" instruction in full. The mode-by-mode detail behind the snapshot exemption:

A snapshot was just taken via `bash .claude/scripts/git-snapshot.sh` (the sanctioned way to
snapshot). The helper writes a durable `.patch` under `specs/{NNN}_{SLUG}/` plus a
belt-and-suspenders `git stash` (default mode), a WIP commit on a scratch branch (`--branch`
mode), or a non-mutating stored stash plus an `untracked-backup-{ts}/` copy (`--no-revert` mode),
then refreshes a short-lived, single-use freshness marker that the hook consumes on the next
matching destructive command.

**The clean-tree exemption and the `/todo` safety-commit flow.** The other exemption — a working
tree that is already clean — is also how the sanctioned `/todo` safety-commit rollback flow (see
`context/standards/git-safety.md`) stays exempt: the safety commit makes the tree clean *before*
the `git reset --hard {sha}` / `git clean -fd` rollback runs, so it is never blocked.

**The default and `--branch` modes both REVERT the working tree.** Both leave it clean
at HEAD, with the uncommitted edits recoverable only from the reported patch, stash, or
branch; `--branch` changes the recovery handle, not whether the revert happens. That is
the intended behavior at this call site, because the snapshot sits immediately before an
already-decided destructive command. For a purely defensive checkpoint where work
continues afterwards, use `--no-revert`, which leaves the tree untouched.

**Rollback-procedure walkthrough.** Before any intentional rollback that would otherwise be
blocked by the dirty-tree guard, run `bash .claude/scripts/git-snapshot.sh <task-number>` first,
then retry the destructive command. Pass the task number explicitly — the no-argument form only
resolves when exactly one task in `specs/state.json` has status `implementing`, which does not
hold when several tasks are in flight at once. Default (and `--branch`) mode REFUSES this
invocation, naming every offending path, when the dirty tree carries tracked modifications
outside the task's declared `file_scope` (or when the task has no declared `file_scope` at all)
— see `git-snapshot.sh --help` and `context/contracts/recovery.md`'s rollback rung. A genuine
whole-tree rollback is exactly the deliberate scenario the guard's `--allow-out-of-scope`
override exists for: append it to the invocation above
(`bash .claude/scripts/git-snapshot.sh <task-number> --allow-out-of-scope`) to proceed.

**Why the default form is never a routine checkpoint.** `git-snapshot.sh`'s default (reverting)
form must never be emitted as a routine, non-rollback checkpoint — that idiom is exactly the
incident this guard and `agents/planner-agent.md`'s corresponding MUST NOT bullet exist to close.
An ordinary defensive checkpoint before risky work belongs to `--no-revert` instead (durable,
non-reverting; see `context/patterns/checkpoint-before-overflow.md`), never to a bare
default-mode call.

## No Destructive Git on Uncommitted Work — Bare `git stash` Incident and Full Detail

The eager core keeps the forbidden/not-blocked lists, the Item 7 and Item 8 verdicts, and the
one-paragraph concurrent-writer hazard statement in full. The mechanism detail, the measured
incident, the verdicts' extended reasoning, and the known residual risk behind it:

**Mechanism**. Under concurrent writers sharing one tree, `git stash` (bare, or `git stash
push` with no pathspec) reverts the working tree to HEAD, moving the uncommitted changes into a
stash entry. That is reversible on a solo tree: a later `git stash pop` restores them. Under
concurrent writers it is not reliably reversible: if a sibling writer commits a change to the
same path while the stash is outstanding, the later `git stash pop` can abort with "local
changes would be overwritten" — git correctly refusing to silently clobber the sibling's new
commit, but as a side effect leaving the original changes unapplied. At that moment the changes
are no longer recoverable *in place*; they exist only inside the stash entry and must be
extracted path-by-path (`git stash show -p stash@{0} -- <path>` or similar), which an agent
discovering this for the first time, mid-task, is unlikely to do before moving on or quietly
dropping the stash.

**Incident (observed 2026-10-07, re-derived at implementation time from the task record; every
figure below is a carried figure to re-confirm, not an established count)**. During a multi-task
`/orchestrate` batch of four tasks sharing one working tree in a separate consumer repository,
two independent implementation agents each ran a bare, whole-tree `git stash` for the same
legitimate purpose — isolating a pre-existing test failure from their own edit — and both passed
the guard correctly, per the rule as it was written at the time (`git stash` was listed
**Not blocked**). One stash spanned a build reported at roughly 375 seconds while sibling
agents kept committing; its `git stash pop` subsequently aborted and applied nothing. Roughly
thirty files of the user's pre-session uncommitted work — a freshly-deployed configuration tree
plus its extension-state file — were reverted out of the working tree by the first `git stash`
and captured by no commit, surviving only inside a 53-file stash entry; a second, 3-file stash
entry came from the other agent's independent stash. Sibling *commits* were unharmed throughout,
which is exactly why a commits-only verification pass cleared both incidents falsely; the
verification-scope half of that finding is filed and tracked separately and is not covered here.

**Item 7 verdict, extended reasoning (pathspec-scoped `git stash push -- <pathspec>` is blocked,
same as the whole-tree form)**. The hazard this detector exists to close is the *push* itself —
discarding working-tree content a concurrent writer may be mid-edit on — not the extent of the
tree it reverts. A pathspec push reverts fewer paths than a whole-tree push, but it reverts them
the same way: to HEAD, with the same stranding failure mode on a later `git stash pop` if a
sibling writer lands a commit on one of the named paths while the stash is outstanding. A
measured incident confirms the hazard is live at pathspec scope: an implementation dispatch ran
`git stash push --keep-index -- import_history.py` to diff a file's pre- and post-edit compiled
output, and the command reverted that file's working-tree content mid-phase. The agent noticed
and popped the stash, so nothing was lost — but nothing in the guard stopped it, warned about
it, or would have caught it had the agent not noticed; the recovery was the agent's own
attentiveness, not a control. `--keep-index` does not change this verdict: for a path with only
*unstaged* edits — the incident's own shape — the flagless and `--keep-index` forms both revert
the path to HEAD; `--keep-index` is protective only for an already-*staged* path. A repository
grep for a sanctioned consumer of the pathspec form found none: no script, hook, or rule invokes
it, and the only recorded uses are self-corrected near-misses. The non-destructive alternatives
this section's stderr guidance already names (`git show HEAD:<path>`, `git diff HEAD -- <path>`)
cover the comparison use case behind the measured incident, and `git-snapshot.sh` covers a
genuinely wanted stash.

**Rejected alternatives, on their own merits.**
- *Block only `--keep-index`.* Smallest diff; leaves the pre-existing pathspec exemption
  otherwise untouched. Rejected because its premise — that `--keep-index` is what makes the
  revert surprising — is false for the unstaged-edit case: the flag is inert there. It would
  block `git stash push --keep-index -- f.py` and permit `git stash push -- f.py`, which
  discards the same content, leaving a distinction a future reader cannot re-derive.
- *A path-content-aware predicate* (block only when the named path carries content the push
  would actually discard). The most precise option, and the only one of the three that would
  preserve the one case where `--keep-index` is genuinely protective (an already-staged path).
  Rejected on cost and shape: it needs pathspec resolution (globs, magic pathspecs) plus a `git
  diff` call inside a hook that runs on every Bash call, and it introduces path-level
  granularity into a hook whose every other predicate is tree-level. The case it preserves is
  rare and already reachable through the snapshot exemption.
- *Fix only the rule text, leave the guard unchanged.* Zero mechanical risk, zero workflow cost.
  Rejected because prose has already been measured failing as a control here: this is the
  pattern's second recorded incident under a rule that already named the hazard in prose for the
  whole-tree form.

**Item 8 verdict, extended reasoning (`git stash pop` / `git stash apply` stay permitted)**. The
data-loss moment in the measured incident is the *push* (the tree revert), not the recovery
step. A `pop` or `apply` that would overwrite a sibling's intervening write is refused by git
itself — it leaves the stash entry intact (`pop`'s failure mode) or leaves conflict markers for
manual resolution (`apply`'s), never a silent discard. This is the identical safe-failure shape
that already keeps non-forced `checkout`/`switch` permitted: the operation either succeeds
cleanly or refuses loudly, and the forbidden-list membership in this rule is reserved for
operations that can succeed while silently discarding something.

**Known residual risk — `git-snapshot.sh`'s own internal stash**. `scripts/git-snapshot.sh`'s
default mode internally runs `git stash push -u` as its own snapshot primitive before the
caller's destructive command proceeds. That internal call carries a narrower form of the exact
same concurrency hazard this section describes: a recovery `git stash pop` issued later against
that internal stash could itself be refused by an intervening sibling write. It is
subprocess-invisible to `guard-destructive-git.sh` — the identical invisibility precedent the
hook's own header already documents for `git-commit-scoped.sh`'s internal git calls — so the
`stash_revert` detector neither blocks nor needs to exempt it; snapshotting continues to work
exactly as before. The stash-provenance mechanism below resolves this invisibility gap for
SESSION-SCOPED pop authorization specifically: a pre-call snapshot plus a post-call diff
(across the whole Bash call that invokes `git-snapshot.sh`) correctly attributes the internally
created stash sha to the calling session, so the sanctioned rollback pop it prints still passes.
The CONCURRENT-WRITER hazard this paragraph originally described — a sibling's intervening
commit causing the pop itself to abort — is unchanged and still open; this is flagged here as a
known, accepted residual risk for a future task if it recurs in practice, and is deliberately
**not** fixed by this change — redesigning `git-snapshot.sh`'s internal mechanism remains out of
scope.

**Wrong-identity hazard (`git stash pop`/`apply` of a FOREIGN entry)**. A separate hazard from
the sibling-conflict one above, closed by a different mechanism: a `git stash pop`/`apply` with
NOTHING of the caller's own on the stack still succeeds — it simply applies whatever entry sits
at the named (or default `stash@{0}`) position — and silently DROPS that entry on success. This
is dangerous specifically because it needs no conflict and no concurrent writer at all: it fires
even on a solo tree, even on a CLEAN tree, whenever the caller's own preceding `git stash push`
saved nothing of its own ("No local changes to save") and the caller then pops anyway, assuming
the entry on the stack is its own. Evidence (consumer repository, 2026-10-09): while diagnosing
a test failure, an implementation agent ran `git stash push -- <path>` (which saved nothing) and
then `git stash pop`; with nothing of its own on the stack, the pop applied and DROPPED
`stash@{0}`, an unrelated pre-existing user WIP entry from another task. The net tree effect
happened to be zero in that incident, but the user's stash entry was permanently removed from
the list, recoverable only via `git fsck --unreachable`. This hazard is closed by SESSION
IDENTITY, not by the sibling-conflict safe-failure argument the Item 8 verdict above states —
that argument is still correct for the hazard it was written against (a pop that WOULD conflict
refuses loudly rather than silently discarding); it says nothing about a pop that conflicts with
NOTHING because the caller never put anything of its own on the stack in the first place. See
`guard-destructive-git.sh`'s tree-state-blind stash-provenance predicate, which refuses a
`pop`/`apply` whose target sha a per-session ledger
(`scripts/lib/stash-provenance-lib.sh`) does not record as created by the calling session,
pending a `stash_pop_foreign` grant.

## No History Rewrites While Another Writer Is Live — Incident and Full Detail

The eager core keeps the rule, the one-sentence dirtiness-vs-concurrency distinction, a brief
permitted-forms summary, and the enforcement pointer in full. The incident record and the
complete permitted/guidance detail behind it:

**Incident (observed 2026-09-02)**. During a multi-task `/orchestrate` run with five concurrent
implementation agents committing to master, one agent ran a bare `git commit --amend` intending
to add an attribution trailer to what it believed was its own most recent commit. Between its
commit and the amend, a sibling agent's commit had landed on top, so the amend rewrote the
sibling's commit instead — preserving that commit's tree content but overwriting its message.
The agent then ran `git reset --mixed <own-sha>` to undo the mistake, which rewound HEAD past
three further legitimate commits and intermingled their changes in the working tree. It caught
this and restored HEAD via the reflog. Verified afterward: the trees were identical throughout
and zero content was lost; the only residual damage is one commit left with a mislabeled message.
Reconstructible reflog evidence: `539561c39` (the correct commit), `9c5b790b6` (the orphaned
original), `fd50fabfd` (tree-identical to `9c5b790b6`, carrying the wrong message).

**What stays permitted, in full**:
- Every commit made through `.claude/scripts/git-commit-scoped.sh` — its internal git invocations
  run as a subprocess and are invisible at the hook's observation boundary; this is the
  sanctioned path and needs no special-casing.
- Solo interactive `git commit --amend` when no other writer is live — the discriminating
  variable is concurrency, not the command itself.
- Bare `git reset`, `git reset -- <path>`, and `git reset HEAD -- <path>` (pathspec-only
  unstaging; none of these move HEAD).
- A commit message that merely contains the literal text `--amend`.

**Practical guidance for the incident's actual motive**: if a commit already carries a missing
trailer or a wrong message, and other writers may be active, **leave it alone** — add a
follow-up commit or record the discrepancy. Never amend to fix it under concurrency; the fix is
not worth the risk of rewriting a sibling's history.

**The operator override in full**: `GUARD_ALLOW_HISTORY_REWRITE=1` prefixed onto the command
falls through `guard-destructive-git.sh`'s concurrency-gated predicate. It is detected in the
scanned command text only, never the hook's own environment, so any use stays visible in the
transcript. It exists solely for a human operator working the branch interactively —
**agents MUST NOT use it**.

## Session ID Lifecycle

**Generation**:
```bash
# Portable command (works on NixOS, macOS, Linux - no xxd dependency)
session_id="sess_$(date +%s)_$(od -An -N3 -tx1 /dev/urandom | tr -d ' ')"
```

1. Generated at CHECKPOINT 1 (GATE IN)
2. Passed through delegation to skill/agent
3. Included in error logs for traceability
4. Included in final git commit

## Branch Strategy

See `specs/decisions/branch-topology-and-landing-strategy.md` for the original ruling (R1-R8),
`specs/decisions/batch-worktree-isolation-and-task-squash-landing.md` for the amendment that
reopened worktree isolation at batch granularity, and
`specs/decisions/isolation-off-landing-verification-and-review-time-squash.md` for how landing
and review work in an isolation-off repository — the only path built today. This section states
that implemented contract; the batch-worktree design the second record describes is named below
as declared but not yet built.

### The Hot-Path Branch

The primary working tree stays on the declared integration branch and is never switched during
dispatch work. No branch is created at any granularity — not per invocation, per task, or per
milestone: `grep -rn "git checkout -b\|git switch -c" scripts/ hooks/` returns exactly one hit,
`git-snapshot.sh`'s `--branch` recovery path, a rollback feature rather than a workflow step.

Admission (`batch_admission_evaluate` in `scripts/lib/batch-admission-lib.sh`, called from
`scripts/orchestrate-cycle-plan.sh` before any dispatch is composed) refuses an invocation one
way: `off_integration_branch`, when the checked-out branch differs from the declared
`integration_branch` key (a `.claude-extensions.json` top-level string) or `HEAD` is detached. A
tracked path outside the state territory (`specs/`, `.claude-extensions.json`, `.memory`)
differing from `HEAD`, on the invocation's first cycle, is NOT a refusal: the invocation admits
and carries a non-blocking dirty-tree warning, computed once on the first cycle, persisted in
the batch record, and replayed (never re-derived) on every later cycle of the same invocation —
threaded into every dispatch file that invocation composes. The refusal and the warning both
arm ONLY when `integration_branch` is declared — an undeclaring repository gets one advisory per
session, no refusal, and no warning either, the same fail-open default this system applies to
every repo-level declaration left unset.

### Landing Is a Verification, Never `checkout` Or `git merge --squash`

Phase commits land on the integration branch as they are made and stay there — nothing is
picked, squashed, or rewritten there. "Landing" is `scripts/task-landing-verify.sh`'s
verification plus the proof it records, run from inside `scripts/update-task-status.sh`'s
postflight landing gate strictly before the completion status write; a refusal exits 7 and
writes no state, rather than skipping the check. See `context/patterns/ref-plumbing-landing.md`'s
"The Landing Mechanism" section for where the `git commit-tree`/compare-and-swap `git update-ref`
idiom is actually used today — building a slice ref on demand from the series document's declared
dependency graph, not the integration branch itself — and for the concurrency-safety property
that idiom rests on, kept there rather than repeated here. The idiom's compare-and-swap property
is exercised today by `scripts/slice-series.sh`'s `ss_cmd_build()`, which builds and advances
each slice ref using the same `git commit-tree` and three-argument compare-and-swap
`git update-ref` primitives.

### Merge Strategy

The reviewable unit of a completed task is its attributed commit set — the non-merge commits on
the integration branch that the task's own landing verification found and recorded, not a range
and not a single commit — carried in the task's landing proof together with its phase list, and
named in the body of the task's `task {N}: complete implementation` commit. Any squash that turns
a task's commit set into one review commit is a review-time act of human judgment, built on
demand from the recorded proofs; it is never an automated step performed against the integration
branch itself.

### Milestone Completion: Prepare, Never Push

When a milestone's batches are all done, `agent-system/extensions/core/scripts/milestone-review-handoff.sh`
resolves the integration branch (from the newest batch record listing one of the milestone's
tasks, else the declared `integration_branch`, else the branch `HEAD` names), lists each done
task by its landing proof's attributed commit count and end commit, and PREPARES the review
request — it drafts `specs/milestones/<id>-review-handoff.md`, records `review.state: "prepared"`
plus `review.updated` (no `review.ref` field at all), and prints the single literal `/slice`
command for the user to run. It never mints a push grant, never infers permission from
completion, and never calls `git push`, `git-push-granted.sh`, `gh`, or `glab` itself.
`rules/pr-prohibition.md`'s prohibition and `hooks/guard-git-push.sh`'s mechanical refusal apply
unconditionally regardless.

### Worktree Isolation: Declared But Not Yet Built at Batch Granularity

Per-dispatch/per-agent `git worktree` isolation stays a settled non-goal
(`specs/decisions/worktree-isolation-removal-verdict.md`,
`specs/decisions/worktree-isolation-removal-reaffirmation.md`), unaffected by anything below. A
separate mode at batch granularity — one worktree and one side branch per orchestrate invocation
— is ruled but not yet built: `worktree_isolation` (a `.claude-extensions.json` top-level string
key, `batch` or `off`) is `off` unless declared, and a declared `batch` is refused loudly
(`isolation_unimplemented`) rather than silently honored, because nothing builds it yet. Five
tasks carry that unbuilt design, on hold by operator direction and named here by slug rather than
number: `batch_worktree_creation_when_isolation_on`, `two_root_contract_dispatch_and_commit_scripts`,
`two_root_contract_in_hooks`, `two_root_classification_of_remaining_consumers`,
`batch_worktree_cleanup_retention_orphan_report`.

## Git Surface Boundary Map

Seven separate git-management surfaces exist in this codebase. Their count is a design
conclusion, not an accident: each occupies a distinct point in the trigger/caller/failure-posture
space below, and collapsing any pair would either blur a failure posture that must stay distinct
or hand one script two independent reasons to change. A future reader asking "why are there this
many git scripts" should find the answer here rather than re-deriving it from the scripts
themselves.

- **The base scoped-commit primitive (`git-commit-scoped.sh`)**: triggered by any caller needing
  one targeted, path-scoped commit; called directly by any dispatch-pipeline site and indirectly
  by every other commit-layer surface below. Serializes the stage-and-commit pair through the
  `specs/.commit-lock/` mutex and, when `--task` is given, through the per-path contended-claim
  check. Fails OPEN on a lock-acquire or manifest-read problem: a concurrency guard must never be
  the reason an agent cannot commit at all, so the worst residual it accepts is a safe
  `index.lock` race.
- **The phase commit layered above it (`git-commit-phase.sh`)**: triggered once per plan-phase
  closure; called by an implementation agent finishing a phase. Derives its stage list
  mechanically from the phase's own progress-file `files_touched` arrays rather than a hand-typed
  list, commits unpiped through the base primitive above, and then verifies every derived path is
  actually clean against HEAD. Fails toward a named, actionable mismatch report rather than a
  silent partial commit.
- **The second-repository single-path commit (`commit-source-store-path.sh`)**: triggered when a
  phase commit's own `file_scope` names a path classified SOURCE_STORE in a repository other than
  the one dispatching that phase commit; called by the phase-commit layer as a side commit into
  that second repository. Stages exactly the one named path there — never a directory, glob, or
  `-A` — and refuses (checked in a fixed order, before touching that repository's index) on a
  detached HEAD, an in-progress merge/rebase/cherry-pick/bisect, an existing `index.lock`, or a
  missing target path. An empty diff is a benign no-op, mirroring the base primitive's own
  "nothing to commit" convention.
- **The consent-gated push wrapper (`git-push-granted.sh`)**: triggered by the one-time grant
  `/please` mints; called directly, never through the commit layer. Every one of its own
  verification steps — grant lookup, HMAC check, categorical exclusion — FAILS CLOSED: a
  read/verify/lock problem refuses the push rather than proceeding, the deliberate opposite of the
  base primitive's fail-open mutex posture. The divergence exists because an unauthorized push has
  no safe residual the way a commit race does — a push leaves the local repository and cannot be
  silently absorbed the way a sequenced commit can. Consuming the grant spends it; `--revoke`
  deletes every live grant outright. A branch push (never a tag push) is left tracking the ref it
  was pushed to; an existing, different upstream is repointed to the new one and the repoint is
  named on stdout, while a tracking failure after the push has already landed is reported on
  stderr and is never fatal, since the push itself already succeeded and the grant is already
  consumed.
- **The pre-destructive snapshot and recovery mechanism (`git-snapshot.sh`)**: triggered before
  any operation that would discard working-tree changes; called by an agent about to run one of
  the commands `guard-destructive-git.sh` would otherwise block. Writes a durable, recoverable
  snapshot (stash, scratch branch, or patch file depending on mode) and refreshes a single-shot,
  120-second freshness marker the guard hook consumes to authorize exactly the one destructive
  command that follows. Failure posture is conservative by construction: no marker, no
  authorization, and the marker is deleted on first use regardless of outcome.
- **The after-the-fact landing verifier (`task-landing-verify.sh`)**: triggered once per task at
  orchestration close; called by the batch-closing stage to decide whether a task's work actually
  landed on the integration branch and nothing was left behind. Reads refs and the working tree,
  changes no ref, and on a pass writes exactly one proof into the batch record's
  `landing_proofs` array. A refusal writes nothing, leaving the task's landing status exactly as
  undetermined as it was before the check ran.
- **The slice-series ref builder (`slice-series.sh`, in the git extension)**: triggered by `/slice`
  over one series document; called directly by that command, never by the implement-phase commit
  pipeline. Pure git plumbing scoped to a private index overlay and compare-and-swap ref moves —
  it never touches HEAD, the shared index, or the working tree, and never calls `git push`, `git
  checkout`, `git switch`, `git merge`, `git rebase`, `git replay`, `gh`, or `glab`. `check`
  validates a series document without writing anything; `build` turns an approved document into
  one commit per buildable slice and is the only subcommand that writes.

The separation above is a design conclusion: the base primitive's fail-open mutex is correct for
an ordinary commit race, wrong for a push, and inapplicable to the second-repository or
landing-verification cases, each of which has its own refusal vocabulary and its own caller. No
later reader should re-open the question of whether these seven collapse into fewer surfaces
without first re-deriving why each failure posture above exists.

## Review and Comment Prohibition — Motivating Failure Modes

`rules/pr-prohibition.md` §4 carries the binding clauses (no agent-submitted review or comment
without a grant; published text is never altered; re-read the thread in the same step as the
submission). The rationale behind them:

Reviews and comments are the same class of act for a different payload: they are published in
the user's name, other people act on them, and they cannot be unsaid. Two failure modes motivate
the review clauses specifically. An agent working from a stale snapshot posts a second opinion
beside a human's existing one, softening a change the human had demanded; and an agent
"correcting" its own published text reaches for the edit endpoint and overwrites a different
review entirely. Neither is caught by the push guard, because neither is a push.

## Error Handling (Commit Failures)

### On Commit Failure
1. Log the failure
2. Do not block the operation
3. Preserve changes for manual commit
4. Report to user that commit failed

### On Pre-Commit Hook Failure
1. Do not use --no-verify
2. Fix the issue
3. Create new commit (never amend failed commits)
