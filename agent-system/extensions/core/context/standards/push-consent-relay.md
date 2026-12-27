# Push-Consent Relay

## Overview

A dispatched agent cannot call `AskUserQuestion` — verified empirically (a `ToolSearch` for it
from inside a dispatch returns no matching deferred tool). So when a dispatched agent's
sanctioned endpoint genuinely is a push (not a routine "it would be nice to push" impulse — see
"When This Does NOT Apply" below), it cannot ask the human directly and cannot mint a grant
itself (only a literal human prompt submission can — see `hooks/please-grant.sh`). This document
specifies the one channel that exists for this case: the agent emits a `user_decision` (per
`context/standards/user-decision-contract.md`), and the orchestrator relays it, unchanged, at the
next natural batching point. **The relay never mints anything.** A YES answer tells the human the
exact `/please` line to type; the human's own prompt submission is the only mint path, now as
always.

This closes the `.decisions.json` replay hazard by construction, not by special-casing: nothing
replayable is ever recorded, because authorization never lives in `.decisions.json` to begin
with — it lives only in a single-use, SHA-bound grant token that is consumed or expires within
600 seconds. See "The `.decisions.json` Replay Hazard" below for why this had to be verified, not
assumed.

## Generalizes to Every Grant Class, Not Only Push

Nothing in this mechanism is push-specific in its mechanics: a dispatched agent's inability to
call `AskUserQuestion` or mint a grant itself holds identically whatever class the sanctioned
endpoint needs, and `/please`'s own mint path (`hooks/please-grant.sh`) is the same single
literal-human-prompt-submission channel for every grant class it recognizes — `push_branch`/
`push_tag`, the series-scoped `push_slice_series` class, the single-grant `push_slice_stack`
class, the six destructive classes, `gh_review`, the open `git_command` class, and the
`merge`/`base_retarget`/`delete_merged_branch`/`close_without_merging` remote-write classes
alike.

**`push_slice_series` is the one class whose single typed prompt mints MORE THAN ONE grant**, and
the relay shape is unchanged by that. A typed `/slice --pr` mints one grant per unmerged slice of
the one in-flight series for the current work ref, each bound to the same series-scoped
`slice/<series_id>/*` ref pattern and the same pinned work commit, each with its own file and its
own HMAC. There is exactly one AUTHORIZATION — the operator typed one line, naming one series —
exercised N times; `pg_grant_consume` deletes each grant and ledgers its HMAC, so N grants
authorize at most N pushes and never N+1. The relay's own contract (`blocking: true`, a
`user_decision` naming the exact line, nothing minting until the human types it) applies to that
one line exactly as it does to a single-push class. Two bounds make the multiplicity safe to
grant: every force form is categorically excluded for this class, and the stored pattern admits
only a concrete slice ref inside its own series — never another series, never a nested id, never
an ordinary branch. This document is titled and exemplified around push only because push was the first,
motivating case; the pattern generalizes with **no mechanism change** — the same `user_decision`
shape, the same `blocking: true` requirement, the same "a YES tells the human the exact
`/please` line, nothing mints until they type it themselves" return leg, and the same
`.decisions.json` replay-hazard closure (authorization never lives in the relayed text, only in
the single-use grant token). A task whose sanctioned endpoint is, say, a merge rather than a
push emits the identical shape with the `/please` line adjusted:

```json
{
  "user_decision": {
    "question": "This task's sanctioned endpoint is merging pull request 42 in acme/widgets (squash). May I request authorization?",
    "options": [
      "Grant via /please merge 42 --repo acme/widgets --method squash",
      "Do not authorize; the task stops without merging"
    ],
    "recommended": "Grant via /please merge 42 --repo acme/widgets --method squash",
    "blocking": true
  }
}
```

The open `git_command` class needs no special treatment either: its `question`/`options[]` would
simply name the exact `git` command the way the push example above names the exact push,
verbatim, since that argv is now the only remaining check regardless of which channel confirms
it. Nothing below this section is push-specific language that happens to also cover these
classes — it is restated here once, generically, rather than duplicated per class.

## The First Non-Git Grant Class: `task_status_write`

`task_status_write` is the first grant class that is not a git or GitHub action at all — it
authorizes the WHOLE finalizing `postflight <N> implement` invocation's gate sequence inside
`core/scripts/update-task-status.sh` (PHASE 0.4's lead-call gate AND PHASE 0.6's landing gate),
bound to the exact invocation argv, the same byte-for-byte mechanism `git_command` already uses.
One minted grant covers BOTH gates in a single invocation via a process-scoped consume-once,
check-many primitive (`pg_grant_consume_argv_once`): whichever gate reaches the grant first
spends it for real — deleting the grant file, buffering the one `push_grant_consumed` audit
record — and any later gate in that same invocation that also checks it gets a memoized pass
rather than finding the grant already gone. It is the pattern-generalization claim above
exercised for real, rather than only asserted: the result of actually doing so, recorded here
rather than left as a claim, is that **no mechanism change was needed beyond widening the
grant's own lifetime from one gate to one invocation** — the same `user_decision` shape, the same
relay, the same `/please` mint path, with only the `question`/`options[]` text naming a different
kind of action.

A dispatched agent refused by either gate (exit 8 at PHASE 0.4, exit 7 at PHASE 0.6) emits:

```json
{
  "user_decision": {
    "question": "This task's finalizing status write was refused (update-task-status.sh postflight 845 implement sess_1797619043_e31304, exit 8 -- the lead-call gate). May I request authorization for exactly this invocation?",
    "options": [
      "Run it via /please task-status update-task-status.sh postflight 845 implement sess_1797619043_e31304",
      "Do not authorize; the task stays at its current status"
    ],
    "recommended": "Run it via /please task-status update-task-status.sh postflight 845 implement sess_1797619043_e31304",
    "blocking": true
  }
}
```

The human types the `/please task-status ...` line and confirms once via `AskUserQuestion`, like
every other `/please` class: `/please` itself RUNS the authorized `update-task-status.sh`
invocation, consuming the grant via `pg_grant_consume_argv_once` at whichever gate the
invocation reaches first, and the status transition completes in that same turn. No terminal
command of the human's own, and no separate retry by a dispatched agent is needed: the write
already landed. `hooks/please-grant.sh`'s own echo at mint time states the invariant plainly —
the exact command `/please` will run, and that one grant covers the whole invocation's gate
sequence, spent exactly once total, never twice.

### Disposition of Every Operator-Only Hatch

Three operator-only hatches exist tree-wide at this writing (confirmed by a case-insensitive
sweep for "operator-only" over `core/hooks` and `core/scripts`, discarding prose false positives
and test/doc echoes — a case-SENSITIVE sweep for the literal `OPERATOR-ONLY` marker undercounts,
returning only one of the three):

**Reviewed against the consume-once/check-many primitive, both gates switching to it, and
`/please` executing the invocation (above): all three rows below hold unchanged.** None of that
work touches any of these three hatches, widens what any of them authorizes, or adds a new
consume point inside any of them.

| Hatch | Gate it sits beside | Disposition |
|-------|---------------------|-------------|
| `UPDATE_TASK_STATUS_ALLOW_DIRECT=1` | PHASE 0.4 (lead-call gate) | Unchanged. Still operator-only, still loud, still never agent-settable. `task_status_write` is a SEPARATE, additional, approval-gated route into these two gates — never a widening of this hatch, never a replacement for it. |
| `GUARD_ALLOW_HISTORY_REWRITE=1` | `guard-destructive-git.sh`'s history-rewrite predicate (`rules/git-workflow.md`'s "No History Rewrites While Another Writer Is Live") | Unchanged. `task_status_write` has no consume point inside this guard at all — it is one of the two tamper guards this grant class, and no grant class, is ever wired into (see `rules/pr-prohibition.md`'s cross-reference). |
| `SELF_ATTRIBUTION_GATE_MODE` (`hard\|warn\|off`) | `deploy-baseline-lib.sh`'s self-attribution gate | Unchanged. Out of scope for this grant class entirely — it sits in the deploy/landing family this task's own research separated from the design-gap class `task_status_write` addresses, but it is a different gate with its own, unrelated mode knob, not a consume point this task touches. |

No capability is withheld from an agent in principle — a grant route exists for the PHASE 0.4
and PHASE 0.6 cases that otherwise have only an agent-prohibited hatch each — and approval is
still required for all three hatches above: the grant is still a single human `/please`
confirmation, never a silent env var an agent can set itself. Both obligations hold at once, which
is the owner ruling this task exists to satisfy.

## The Request: a `user_decision` Naming the Exact Push

The qualifying shape is `context/standards/user-decision-contract.md`'s enumerated shape 2,
verbatim: "An external cost or risk the user must accept — spending money, granting a
credential, deleting data, or taking an action outside this repository that the agent cannot
verify is already sanctioned." A push to a remote is squarely an action outside this repository.

`options[]` entries are flat strings with no `description` field (confirmed during research —
`user_decision`'s schema has no such field), so each option string must be self-describing. The
target must be legible from the option text alone:

```json
{
  "user_decision": {
    "question": "This task's sanctioned endpoint is pushing feature-x to origin (a1b2c3d, 3 commits ahead, no force). May I request authorization?",
    "options": [
      "Grant via /please push origin feature-x (a1b2c3d, 3 commits ahead, no force)",
      "Do not authorize; the task stops at its current commit"
    ],
    "recommended": "Grant via /please push origin feature-x (a1b2c3d, 3 commits ahead, no force)",
    "blocking": true
  }
}
```

`question` names the exact target (remote, branch or tag, short SHA, commit count, force-or-not)
— a vague "may I push?" the guard would then have to interpret broadly defeats the entire design;
consent to an unspecified push is not consent. If the force form matters, say so explicitly in
both `question` and the affirmative `options[]` entry.

## `blocking` Is Always `true` For This Class

The non-blocking path (`blocking: false`) proceeds on the agent's own `recommended` pick as if
the user had already chosen it — for a push request, that would mean the agent authorizing its
own push, which is exactly the inversion this entire mechanism exists to prevent. **A push-class
`user_decision` with `blocking: false` is a contract violation**, not a looser variant. Enforce
this in the agent-facing text of any skill or agent doc that might emit this class of decision.

## The Return Leg: a YES Mints Nothing

There is no existing precedent for this leg — the relay channel, before this document, only ever
surfaced decisions for the user's *awareness*; it never needed to hand back an authorization
token a later subprocess could consume. The design choice here is to introduce no new token path
at all:

- A YES answer's relayed text tells the human the exact `/please` line to type (the `options[]`
  entry the user picked already IS that line, verbatim, by construction — see the example above).
- The human then types it themselves, in their own next turn. That literal prompt submission is
  what `hooks/please-grant.sh` mints from — exactly the same mint path as any other `/please`
  invocation, with no distinction for "came from a relay."
- A NO answer, or the run ending before any answer, both leave the task in exactly the same
  state: no grant exists, so `guard-git-push.sh`'s default-deny blocks any push outright. Neither
  case needs special-casing in the relay path — the guard's fail-closed default already
  guarantees the outcome.
- A grant minted this way is bound to the commit SHA, remote, branch/tag, and force-or-not at the
  moment the human typed `/please`, expires in 600 seconds, and is deleted (and ledgered — see
  `push-grant-lib.sh`'s consumed-HMAC ledger) on first use. It therefore never carries across a
  later orchestration cycle, consistent with Phase 2's one-push grant scope: a cycle boundary is
  not special here, the same 600-second expiry and delete-on-use apply whether or not a cycle
  happened to end in between.

## The `.decisions.json` Replay Hazard

`docs/architecture/handoff-schema.md` documents `.decisions.json` as additive, per-task, and read
back by `orchestrate-build-dispatch.sh` into a `## Prior Decisions` section injected into every
later dispatch for that task — a deliberate, desirable mechanism for ordinary design decisions
("don't re-ask a question already answered"). This is dangerous for a push authorization
specifically: a recorded `{question: "...", answer: "Grant via /please push origin
feature-x..."}` pair, replayed verbatim into cycle N+1's dispatch context, would read exactly
like standing prior approval — precisely the failure the task's requirement forbids ("permission
must never be inferred from a prior approval in another context").

**This is resolved by construction, not by a special case carved into
`orchestrate-build-dispatch.sh`.** The `## Prior Decisions` renderer is deliberately **not**
modified to exclude this decision class, and this is safe because of what actually gets
recorded: the answer text is informational ("the user was told to run `/please push origin
feature-x`"), never an authorization — authorization lives only in the single-use,
SHA-bound grant token, which `guard-git-push.sh`/`git-push-granted.sh` consult, and which
`orchestrate-build-dispatch.sh` never reads. A cycle N+1 dispatch that inherits the `## Prior
Decisions` text containing that exact line gains nothing actionable from it: no grant file
exists (it was deleted on first use, or it expired after 600 seconds, or — if the human never
typed `/please` at all — it was never minted), so the guard's default-deny fires exactly as it
would for a task with no decision history at all. See the two-cycle test in
`scripts/tests/test-orchestrate-build-dispatch.sh` (Phase 12 of the implementing plan) for the
executable proof: cycle N's decision is recorded and rendered into cycle N+1's dispatch, and
cycle N+1 still cannot push without a fresh `/please`.

## When This Does NOT Apply

The orchestrator never asks on its own, and never decides on the user's behalf; agents decide
everything else themselves. A push-consent request is not a prompt agents raise reflexively —
most tasks never reach this shape at all. It qualifies only when:

- A push is genuinely the task's sanctioned, already-determined endpoint (not a speculative "it
  would be nice to also push this").
- The agent cannot itself verify the push is already sanctioned by an existing grant (if a grant
  already exists and matches, the agent should simply route the push through the sanctioned
  wrapper — no decision needed).
- Routine exploratory or mid-implementation git operations (commits, branch creation, local
  resets under their own grant path) never qualify — only the final, deliberate "this needs to
  leave the repository" moment does.

## Threat Model: the Relay Itself Must Not Become the Attack

This section records a real episode, not a hypothetical. While implementing this mechanism, the
implementing agent asked a teammate to relay a request that a human type the literal line
`/please push origin <branch>`, as a way to empirically verify the mint hook's payload shape.
The teammate refused, and the refusal identifies the central hazard this whole document exists
to close: **an automated process asking a human to type a specific, pre-chosen
authorization-granting string is the canonical shape of the social-engineering attack this
mechanism's security model must resist — not a safe way to validate it.** If a human can be
induced to mint a grant merely by being told the exact line to type, with no independent
evaluation of whether they actually want to authorize that action, the "literal human prompt
submission" requirement degrades into rubber-stamping. A test conducted this way is
indistinguishable from the exploit it would also enable.

The design is NOT reducible to "the relay tells the human what to type," and this section names
why precisely, so a future reader does not mistake this for the same hazard:

1. **The relay answer is not the mint.** `AskUserQuestion`'s answer only tells the human what a
   `/please` line would authorize; selecting an option mints nothing. The human must take a
   wholly separate, later action (actually typing `/please ...` in their own next turn) for
   anything to happen at all. There is no path from "agent asks" to "grant exists" that skips the
   human's own deliberate keystroke.
2. **Two independent confirmation points, not one.** `commands/please.md`'s own STEP 2/3 shows
   the human the real local-vs-remote SHA diff and asks again via `AskUserQuestion` before any
   irreversible step — a second, independent evaluation point after the relay's own question,
   not a rubber stamp on top of a rubber stamp.
3. **"Cancel" / "Do not authorize" is always present and equally weighted** in both the relay's
   `options[]` and `/please`'s own confirmation — this document and `commands/please.md` both
   require it, not as an afterthought.
4. **What this does NOT close**: a human who answers every `AskUserQuestion` without reading it
   is still exposed, exactly as they would be to any other confirmation dialog in any other
   system. This mechanism raises the bar to "a human must take two distinct, informed actions,"
   it does not and cannot guarantee genuine attention. State this honestly rather than claiming a
   stronger guarantee than the design provides.

Point of comparison: the episode's own test method (relay a push-shaped string, ask the human to
type it) is structurally identical to case 1 above with the "cancel" option stripped out by the
test's framing ("please type this exact line") — which is exactly why it was refused rather than
carried out, even in a throwaway, disposable, fixture-adjacent form. Validate the handler's own
parsing and prefix-matching logic with synthetic `UserPromptSubmit` JSON fed directly to it
instead (as `scripts/tests/test-please-grant.sh` already does) — this tests the CODE, not a real
human's willingness to comply with a suggested string, and needs no live harness-config change
and no human in the loop at all.

## Cross-Repository Scope (`--repo-dir`)

A push authorized by `/please` can target a git repository other than the one the command was
typed in — a vendored dependency checkout, a submodule — via `--repo-dir <path>`. `<path>` must
resolve to a git repository nested inside the invocation repository's own working tree; a
sibling, a parent, or any other unrelated absolute path is refused at both mint
(`hooks/please-grant.sh`) and consume (`scripts/git-push-granted.sh`), independently re-checked
rather than trusted from the grant.

**The grant binds its target repository, not merely carries it.** A new `TARGET_REPO` field
joins the HMAC-signed grant body (defaulting to the sentinel `(same-repo)` when no
`--repo-dir` was given) and is a required-equality term in the match predicate
(`pg_grant_find_match`). A grant minted for a vendored checkout can never be consumed against
the parent repository's identically-named ref, and vice versa — two branches of the same name in
two different repositories, even at the exact same commit SHA, are distinguished by this field
alone; see `scripts/tests/test-guard-git-push.sh`'s cross-repo case (d) for the executable proof
of the same-SHA case specifically.

**Store-siting decision: the grant store stays in the invocation (parent) repository, keyed by
`TARGET_REPO`** — never relocated to the target repository, and `TARGET_REPO` is this repository's
sole record of WHICH other repository a grant authorizes. Reasoning, stated here because the
choice has real consequences, not merely stated as "which":

1. A vendored checkout typically has no `specs/` layout, no `.claude/` deploy, and no `0600` key
   convention of its own to bootstrap — the grant mechanism's entire scaffold
   (`pg_dir_ensure`'s self-ignoring `.gitignore`, `pg_key_ensure`'s key lifecycle,
   `deploy-root-guard.sh`'s deployed-tree requirement) assumes a repository shaped like this one,
   which a vendored checkout is not.
2. A vendored checkout is routinely gitignored by its parent (`.lake/packages/`,
   `node_modules/`, `vendor/`) and can be wiped without warning by an ordinary dependency
   update — siting the store there would let a routine update silently destroy an in-flight
   grant and its audit trail, with no warning and no recovery path.
3. The parent store already carries the self-ignoring `.gitignore`, the buffer-then-flush audit
   plumbing (`pg_audit_buffer`/`pg_audit_flush`), and the externally-sited HMAC key path
   (`pg_key_path`, outside the repo entirely) — reusing it costs nothing new.

The one real cost of this choice — the store names a repository it does not itself
contain — is a single field value (`TARGET_REPO`), not new infrastructure. The mechanism that
keeps this executable, not merely documented, is `scripts/git-push-granted.sh`'s own unconditional
`cd "$PROJECT_ROOT"`: because `pg_grant_dir()`/`pg_key_path()` are CWD-relative
(this file's own header), a conditional `cd "$target_repo"` would relocate the grant store INTO
the target repository, defeating this decision outright. Every repository-scoped git call (the
push itself, the tracking read/write) uses `git -C "$target_repo"` instead, while the grant
lookup itself always runs from the unconditional `cd "$PROJECT_ROOT"`.

**Rejected alternative: siting the store in the target repository, keyed by nothing special.**
This was considered and rejected on its own merits, not dismissed by default. Its one advantage
is directness: a grant authorizing a push INTO repository X would live IN repository X, which
reads intuitively. It loses for exactly the three reasons above, restated from the target's own
perspective: the target repository would need the same `specs/.push-grant/` scaffold and key
convention as a first-class citizen of a system it was never designed to participate in; a grant
sited there is exactly as exposed to being wiped by the dependency-update hazard (worse,
actually — the store would be destroyed by the very update that makes the push necessary in the
first place, a more direct collision than the parent-sited alternative's "wiped incidentally");
and it would require building a second, parallel audit/key/ignore-rule scaffold rather than
reusing the one that already exists and already works. Parent-sited-and-keyed is the only option
of the two that extends existing infrastructure instead of duplicating it per target repository.

**The never-list's "outside this repository," settled.** `commands/please.md`'s never-list
refuses "deletion outside this repository" unconditionally, and this reading is now explicit:
"outside this repository" is read against the invocation repository's own working tree, so a git
repository nested inside that tree (a vendored dependency checkout, a submodule) is INSIDE it and
may be named by `--repo-dir`; any other absolute path is outside it and is refused. The never-list
exists to stop `/please` becoming a general escape hatch to arbitrary filesystem paths, and a
nested checkout the user already has open in their own working tree is not an arbitrary
path — it is part of that tree, not an escape from it.

## References

- `context/standards/user-decision-contract.md` — the general `user_decision` field contract
  this document specializes for the push-consent case.
- `context/formats/return-metadata-file.md`'s `user_decision` subsection — field shape and
  mirroring onto `.orchestrator-handoff.json`.
- `docs/architecture/handoff-schema.md` — `decisions_made`/`.decisions.json` schema and the
  `## Prior Decisions` renderer this document explains is deliberately not special-cased.
- `hooks/please-grant.sh`, `hooks/guard-git-push.sh`, `scripts/lib/push-grant-lib.sh`,
  `scripts/git-push-granted.sh` — the mint/guard/wrapper mechanism this relay's YES answer
  ultimately leads to.
- `rules/pr-prohibition.md`'s "Scoped exception" subsection — the policy statement this
  mechanism implements.
