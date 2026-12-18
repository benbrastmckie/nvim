# Research Report: Task #845

**Task**: 845 - Give /please a privileged-operation grant class, with an approver identity and a quorum class on every grant (845's own build scope: the task-status-write grant and the hatch inventory; the approver-identity/quorum-table work is a separate, archived follow-on task referenced only for context)
**Started**: 2026-12-18
**Completed**: 2026-12-18
**Effort**: research
**Dependencies**: Task 840 (please_open_git_command_grammar) -- completed, provides the grant mint/consume primitives this task extends
**Sources/Inputs**: Codebase (`agent-system/extensions/{git,core}/**`), `specs/central-errors.jsonl` (cross-repo telemetry), `specs/840_*` plan/summary, `specs/TODO.md`
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The grant mechanism built by task 840 (`/please` + `please-grant.sh` + `push-grant-lib.sh` +
  the guards) is git/gh-scoped by explicit design: its own plan names "opening a non-git
  channel" as a Non-Goal. Task 845's job is to open exactly that channel, for `update-task-status.sh`
  writes first.
- `update-task-status.sh` carries three unconditional gates on `postflight implement`: PHASE 0.4
  (lead-call gate, exit 8, **has** an operator-only hatch `UPDATE_TASK_STATUS_ALLOW_DIRECT=1`),
  PHASE 0.5 (completion-deploy gate, exit 6, **has no hatch but needs none** -- it is an ordering
  constraint cleared by redeploying), and PHASE 0.6 (landing gate, exit 7, **has no hatch of any
  kind, operator or agent**). Cross-repo telemetry in `specs/central-errors.jsonl` supplies four
  independent, live measured refusals of PHASE 0.6/landing-verify with no sanctioned route
  through any of them -- this is the "measured refusal" the task description refers to, and it
  is a genuine design gap, not a stale-deploy symptom.
- Exactly two mechanical operator-only hatches exist in the whole hook/script tree today:
  `UPDATE_TASK_STATUS_ALLOW_DIRECT=1` (`update-task-status.sh` PHASE 0.4) and
  `GUARD_ALLOW_HISTORY_REWRITE=1` (`guard-destructive-git.sh`'s history-rewrite predicate). Both
  are grep-confirmed as the only two "OPERATOR-ONLY"-labeled escape hatches in the codebase.
- Recommended approach: add one new, non-git `PG_ACTION_CLASSES` member (e.g. `task_status_write`)
  to `push-grant-lib.sh`, mintable via a new `/please` free-text form, bound to the exact
  `update-task-status.sh` invocation argv (operation, task number, target status, session id,
  flags) the same way `git_command` binds to the exact `git` argv -- the grant's echo is what the
  execution path then runs, verbatim. Consume it inside `update-task-status.sh` itself at PHASE
  0.4 and PHASE 0.6 (the two un-reachable-by-agent gates), never inside PHASE 0.5 (which needs no
  grant -- its own remedy, redeploying, is already agent-reachable).

## Context & Scope

Task 845's description asks for (a) a hatch inventory naming what each agent-system gate
protects, (b) a separation of the "stale-deploy" cause from the "design-gap" cause of a measured
refusal, and (c) a BUILD deliverable scoped narrowly to one grant class: a grant that mints and
is consumed for a task-status write no other route could reach, including a planned, dispatched
task refused by the landing gate. A second BUILD item (task 867, quorum table / approver
identity / ladder-amendment unanimity) is explicitly marked **archived** in the task's own BUILD
section and is recorded here only as forward context, not as research owed by this dispatch.

This research is scoped to (a) and (b), and to characterizing exactly what (c) needs to consume.
It does not design the quorum/approver-identity machinery (867's territory), and it does not
touch the git/gh grant classes task 840 already built and closed -- those stay as-is; this task's
own DONE WHEN requires "every existing grant class behaves identically under the existing suite".

## Findings

### Codebase Patterns

**The existing grant primitive (`push-grant-lib.sh`) is already generic in its storage/HMAC/
expiry mechanics, but its action-class vocabulary and consumption points are git/gh-specific.**
`PG_ACTION_CLASSES` (`agent-system/extensions/core/scripts/lib/push-grant-lib.sh:158`) currently
lists: `push_branch push_tag reset_hard clean_fd checkout_discard restore_discard stash_drop
stash_revert stash_pop_foreign gh_review git_command merge base_retarget delete_merged_branch
close_without_merging`. Every class is consumed by one of three hooks/scripts, all git/gh-scoped:
`guard-git-push.sh`, `guard-destructive-git.sh`, `guard-gh-write.sh`. No class, and no consumer,
touches `update-task-status.sh` or any other non-git agent-system script.

**Task 840's own plan explicitly scoped this out.** `specs/840_please_open_git_command_grammar/plans/01_please-open-git-grammar.md`'s
Non-Goals: "Opening a non-git channel. The open class covers git subcommands; `gh`-side
operations get their own named classes in Phase 3 precisely so the open class does not become a
general outward-write hatch." Task 845 is the deliberate next step past that boundary, for the
task-status-write case specifically (per its WHY: "ANY privileged agent-system operation,
task-status writes first").

**The `git_command` open class is the right structural precedent, not the `push_branch`/
`gh_review` closed-form precedent.** `git_command` binds a grant to the *exact argv* that will
execute (`pg_argv_canonicalize` / `pg_grant_consume_argv`, `push-grant-lib.sh`), and
`please-grant.sh`'s own `echo` for that class states the design principle verbatim: "the echo
above is the whole remaining check... any other command text leaves it live, unconsumed." Task
845's description reuses this exact phrase ("the echo is the value the execution path acts on"),
confirming the new class should bind to the literal `update-task-status.sh` invocation (operation,
task number, target status, session id, and whichever flags are in play), not to a looser
"authorize a status change for task N" tuple.

**`update-task-status.sh`'s three unconditional postflight/implement gates, inventoried:**

| Gate | Exit | What it protects | Existing hatch | Class |
|------|------|-------------------|----------------|-------|
| PHASE 0.4 Lead-call gate (`update-task-status.sh:1223`) | 8 | The finalizing `postflight <N> implement` write from being fired by a dispatched implementer directly (observed to complete a task mid-flight with phases still open) rather than by an enumerated lead-side caller | `UPDATE_TASK_STATUS_LEAD_CALL=1` (cooperative, lead-side) and `UPDATE_TASK_STATUS_ALLOW_DIRECT=1` (operator-only) | Agent-prohibited hatch (hatch exists, agent cannot set it) |
| PHASE 0.5 Completion-deploy gate (`update-task-status.sh:1265`) | 6 | Marking a source-store-touching task "completed" while the touched extension is provably stale relative to its source store | None -- by design an ordering constraint, not an exclusion; cleared by running the deploy/regeneration step (`context/patterns/regeneration-is-manual-only.md`), which an agent can already trigger through the two serialized call sites that script names | None needed |
| PHASE 0.6 Postflight landing gate (`update-task-status.sh:1431`) | 7 | Marking a task "completed" when `task-landing-verify.sh` cannot attribute its work to a landed commit on the integration branch, or finds working-tree work no commit carries | **None at all** -- not even operator-only | Doorless gate |

Only two mechanical "OPERATOR-ONLY"-labeled escape hatches exist anywhere in the hook/script
tree (`grep -rl` over `core/hooks` and `core/scripts` for the literal marker returns exactly two
files):

1. `UPDATE_TASK_STATUS_ALLOW_DIRECT=1` -- PHASE 0.4's lead-call gate, documented at
   `update-task-status.sh:80-87` and `:1223-1239`. An agent MUST NOT set it; the sanctioned
   in-flight remedy for a dispatched implementer is `preflight <N> implement --file-scope-add`,
   never this override.
2. `GUARD_ALLOW_HISTORY_REWRITE=1` -- `guard-destructive-git.sh`'s concurrency-gated
   history-rewrite predicate (bare `--amend`/HEAD-moving `reset` while another writer is live).
   Documented operator-only at `rules/git-workflow.md` and the hook's own header/line 316.

Both are distinct from, and must not be conflated with, "the two tamper guards" task 840's plan
and `please.md`'s Authorizable Commands table already name as permanently unreachable by *any*
grant: `guard-git-push.sh` Responsibility B (writes to the grant store/key path) and
`guard-gh-write.sh` Responsibility B (mutating an already-published review/comment). The tamper
guards have no hatch at all, by design, forever -- they are a fourth category, distinct from both
the two operator-only hatches and the doorless landing gate.

### External Resources (cross-repo telemetry: the measured refusal and its cause)

`specs/central-errors.jsonl` (this repository's aggregated cross-repo issue ledger) carries four
independent, live, dated entries that together constitute the "measured refusal" evidence the
task's RESEARCH OWED FIRST clause asks for, and they settle the stale-deploy-vs-design-gap
question decisively in favor of **design gap**:

- `cen_1795723986495_38a695` (2026-11-26, `sf1-engine`, task 92): PHASE 0.6 V2 attribution
  refuses because the task's entire output is under a gitignored `specs/` subtree, so no commit
  can ever carry the required `task 92:` subject -- "The gate's own stated remedy... is
  unreachable for any task whose whole work product is gitignored."
- `cen_1797294177156_3dfca7` (2026-12-15, `sf1-engine`, task 240): "No override flag or env var
  exists for that gate in update-task-status.sh or task-landing-verify.sh" -- resolved only by an
  operator bypassing the script entirely via a direct `state-write.sh` call, leaving the task
  `[COMPLETED]` with no attributed commit and the root conflict still open.
- `cen_1797303548219_de6c31` (2026-12-15, `.dotfiles`, task 125): PHASE 0.6 V4 blob-equality
  refuses because 16 unrelated, legitimate commits touched the task's three paths since its end
  commit. The script's own IDEMPOTENCE/exemption clause names this exact shape, but the exemption
  requires a landing proof recorded *at landing time*, and this task never reached a passing
  postflight to record one -- "The gate is documented unconditional with no override;
  `UPDATE_TASK_STATUS_ALLOW_DIRECT=1` bypasses only PHASE 0.4... and does not reach PHASE 0.6."
  Artifact-side closure is otherwise complete (8/8 phases, clean summary, handoff). Only the
  state.json status write remains blocked.
- `cen_1797379069062_aecd25` (2026-12-15, `sf1-engine`, task 259): PHASE 0.6 V2 refuses for the
  same gitignored-deliverable shape as task 92 (a slice ref plus gitignored `specs/.orchestration/`
  records) -- "V2 has no exemption branch, unlike V4's... PHASE 0.6... is documented as
  unconditional with no env bypass."

None of these four is resolved by redeploying anything: each is a repository whose deployed
`update-task-status.sh`/`task-landing-verify.sh` ran the predicate correctly and refused for
exactly the reason the predicate exists to check (no attributable commit, or a path that
genuinely diverged). This is the **design-gap** cause: the predicate is doing its job; what is
missing is any route -- agent or operator -- to say "yes, I accept this specific divergence/
non-attribution, land it anyway" the way `/please`'s git-side grants already let a human accept a
specific, named git risk. By contrast, PHASE 0.5 (exit 6) is the **stale-deploy** cause: its own
refusal text names the exact remedy (run the deploy/regeneration step) and an agent can already
trigger that remedy through the two serialized call sites `regeneration-is-manual-only.md` names
-- no new grant class is needed there, because the capability to clear it is not withheld from an
agent in principle; it is already reachable, just not automatic.

One measurement caveat: the `.dotfiles` entry (`cen_1797303548219_de6c31`) cites PHASE 0.4/0.6 at
source lines 1125/1329, while this repository's own deployed copy (and the source store read for
this report) has them at 1223/1431. This is deploy-version skew between repositories sharing the
same agent-system source store, not a different code path -- the cited behavior (operator-only
hatch reaches 0.4 only, never 0.6) is unchanged across both line sets, confirmed against this
repository's current text.

### Generated/Derived Companion Surfaces

None identified. `push-grant-lib.sh`'s `PG_ACTION_CLASSES` list and `please-grant.sh`'s
recognition grammar are hand-authored source, not generated from any other file; `please.md`'s
Authorizable Commands table is likewise hand-maintained prose, not a rendered output of a
generator. `specs/TODO.md` is generated from `specs/state.json` (ordinary task-management
machinery, unrelated to this task's edit targets).

## Recommendations

1. **Add one new, non-git action class** (working name `task_status_write`) to
   `PG_ACTION_CLASSES` in `push-grant-lib.sh`, following the `git_command` precedent exactly:
   bind the grant to the exact `update-task-status.sh` invocation argv that will run (operation,
   task number, target status, session id, and any flags), base64-encoded the same way `ARGV` is
   for `git_command`, not to a looser "authorize task N's status change" tuple. The grant's own
   echo at mint time is the whole remaining check at consume time, mirroring `git_command`'s own
   stated design principle.
2. **Mint it via a new `/please` free-text form** (e.g. `/please task-status <exact invocation>`
   or a form that names the task number and target status plainly), recognized in
   `please-grant.sh`'s grammar after every existing form fails to match, exactly where the open
   `git_command` arm sits today -- reached only after every more specific form, never widening
   any existing form's own assertions.
3. **Consume the grant inside `update-task-status.sh` itself**, at the two gates an agent cannot
   otherwise reach: PHASE 0.4 (as an alternative to, never a replacement for, the existing
   `UPDATE_TASK_STATUS_LEAD_CALL=1`/`UPDATE_TASK_STATUS_ALLOW_DIRECT=1` pair) and PHASE 0.6 (which
   has no existing hatch to sit beside). **Do not** wire a grant into PHASE 0.5 -- that gate's
   own remedy is already agent-reachable without a grant, and adding one there would blur the
   stale-deploy/design-gap distinction this research exists to draw.
4. **Record, rather than remove, the disposition of the two existing operator-only hatches.**
   `UPDATE_TASK_STATUS_ALLOW_DIRECT=1` and `GUARD_ALLOW_HISTORY_REWRITE=1` should stay exactly as
   documented -- operator-only, loud, never agent-settable -- while the new grant class gives an
   agent a *separate*, approval-gated route to the same outcome for PHASE 0.4 specifically. This
   keeps the owner's two obligations both true at once: no capability is withheld from an agent
   in principle (a grant route now exists), and approval is still required (the grant is still a
   single human `/please` confirmation, never a silent env var an agent can set itself).
5. **Extend `context/standards/push-consent-relay.md`** (the grant contract) with the same
   one-paragraph generalization it already uses for `merge`/`base_retarget`/etc.: a dispatched
   agent emits a `user_decision` naming the exact task-status write it needs, the human types the
   `/please` line, nothing mints until they do. The document's own "Generalizes to Every Grant
   Class, Not Only Push" section already states this pattern needs no mechanism change per class
   added -- this task is a clean instance of exercising that claim for a genuinely new,
   non-git-command class, and the plan should state the result of actually doing so rather than
   only asserting it generalizes.
6. **Extend `pr-prohibition.md`** only if the plan decides a task-status grant should be named
   among the rule's authorizable-but-restricted operations; the current file is scoped to git
   push/PR/review operations and a task-status write is not currently one of its five enumerated
   prohibited-operation classes, so this may be a no-op for that file depending on the plan's own
   scoping decision.

## Decisions

- Scope this dispatch's research to the task-status-write grant (845's own BUILD item) and the
  hatch inventory/cause-separation RESEARCH OWED FIRST clause; task 867's quorum/approver-identity
  work is out of scope (archived, context-only) and is not researched here.
- Treat the four `central-errors.jsonl` entries above as sufficient live evidence for the
  design-gap determination on PHASE 0.6, rather than constructing a fresh synthetic repro in this
  repository -- the entries are independently dated, from two different repositories, span three
  separate task numbers, and each names the exact predicate/exit code/line that refused, which
  is stronger evidence than a single fresh fixture would be and avoids spending this research
  dispatch's budget re-deriving what is already measured.
- Identify `task_status_write` as a working name only, not a settled identifier -- the
  implementation plan should confirm or rename it, consistent with `push-grant-lib.sh`'s own
  comment that a new class is registered at both `PG_ACTION_CLASSES` and `please-grant.sh`'s
  grammar, never only one.

## Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| A task-status grant minted against one invocation's argv could be replayed against a different task/status pair if the binding is loose | Bind to the exact argv byte-for-byte via the same `pg_argv_canonicalize`/base64 mechanism `git_command` already uses and tests against; do not invent a second, looser binding shape for this class |
| Wiring a grant check into PHASE 0.6 could weaken the landing gate for every other caller (cycle postflight, reconcile promotion, single-task gate-out) if the check is not scoped tightly to "a live, matching, single-use grant for this exact task/status" | Reuse `pg_grant_find_match`'s existing fail-closed verification path unmodified; add no new permissive default. The DONE WHEN criterion "no previously refused act becomes grantable" is the acceptance bar: run the existing `test-update-task-status.sh`/`test-task-landing-verify.sh` suites unmodified after the change and require identical pass/fail behavior for every case that carries no grant |
| Treating PHASE 0.5 as also needing a grant would blur the stale-deploy/design-gap distinction and add an unneeded bypass to a gate whose remedy is already agent-reachable | Explicitly exclude PHASE 0.5 from this task's consume points (Recommendation 3); state this exclusion in the plan so it is not silently revisited |
| The two existing operator-only hatches could be read as "superseded" by the new grant class and loosened or removed | State explicitly (Recommendation 4) that both stay unchanged, operator-only, and that the new grant is an additional route for PHASE 0.4 only, never a replacement for either hatch |

## Context Extension Recommendations

- **Topic**: non-git grant-class worked example. **Gap**: `context/standards/push-consent-relay.md`
  states the relay pattern generalizes to any grant class "with no mechanism change" but its own
  worked examples are all git/gh. **Recommendation**: once this task lands a real non-git class,
  add one worked example there (mirroring the existing `merge` example) so a future task adding a
  third non-git class has a second precedent to follow, not only the first.

## Appendix

- Search queries/commands used: `grep -n "landing gate\|PHASE 0.4\|agent-prohibited\|operator-only\|doorless"` over `update-task-status.sh`; `grep -rln "OPERATOR-ONLY\|operator-only escape hatch\|OPERATOR_ONLY"` over `core/hooks core/scripts`; `grep "PHASE 0.6"` over `specs/central-errors.jsonl` (parsed as JSON for provenance); `grep -n "non-git\|Non-Goal"` over task 840's plan.
- References: `agent-system/extensions/core/scripts/update-task-status.sh` (PHASE 0.4 `:1223`, 0.5 `:1265`, 0.6 `:1431`); `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` (`PG_ACTION_CLASSES` `:158`); `agent-system/extensions/git/hooks/please-grant.sh` (open-class arm); `agent-system/extensions/git/commands/please.md` (Authorizable Commands table, Never-List); `agent-system/extensions/core/hooks/guard-destructive-git.sh` (history-rewrite predicate, `GUARD_ALLOW_HISTORY_REWRITE=1`); `agent-system/extensions/core/context/standards/push-consent-relay.md`; `agent-system/extensions/core/rules/pr-prohibition.md`; `specs/840_please_open_git_command_grammar/plans/01_please-open-git-grammar.md` and its summary; `specs/central-errors.jsonl` entries `cen_1795723986495_38a695`, `cen_1797294177156_3dfca7`, `cen_1797303548219_de6c31`, `cen_1797379069062_aecd25`.
