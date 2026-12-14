# Plan-Revision Notification Pattern

**Created**: 2026-10-09
**Purpose**: Define, once, how a live `implement` dispatch becomes aware that the plan file it is
reading was rewritten in place by a concurrently co-dispatched `plan-revision` aux row — and what
each side of that race is obligated to do about it.
**Audience**: `reviser-agent` (the sentinel writer), `general-implementation-agent` and
`lean-implementation-agent` (the sentinel/re-read readers)
**Related**: `../contracts/pre-edit-gate.md`, `../contracts/territory.md` (Plan-Section
Territory), `file-metadata-exchange.md`

---

## The hazard

`orchestrate-cycle-plan.sh` can emit a `plan-revision` aux row for the same task and the same
cycle as that task's own `implement` row: mutual exclusion is asserted between aux *kinds*
(`drift-inspection` vs. `divergence-audit`), never between an aux row and the implement row for
the same task, and `skill-orchestrate/SKILL.md`'s Move 2 requires every `dispatch[]` and
`aux_dispatch[]` row be issued in one message. So `reviser-agent` can revise the plan the
implement agent is reading while that agent keeps working from it, with nothing in either
contract making the implement agent aware of the revision. The revision's effect on
`plans/*.md` is not uniform across the two revision call paths, which matters for any mechanism
keyed on the plan path rather than the sentinel: the `/revise N` path (`skill-reviser/SKILL.md`
Stage 3a) takes `next_artifact_number` directly and increments it, so it always writes a NEW plan
path; the aux-row `plan-revision` prompt (`orchestrate-build-aux-dispatch.sh`) supplies no
`artifact_number` at all, leaving that path's numbering agent-derived and unspecified -- it may
land as a new path or as an in-place rewrite of the existing one. This is why the commit-time
mechanism below (the third guarantee layer) keys on the sentinel's freshness rather than on
whether the plan path changed: a path-identity test would miss the aux-row path, which is also
the actual hazard this note's "Observed cost" paragraph below was filed against. Observed cost: a
production implement dispatch excerpted one phase from the post-revision file and another from
the pre-revision file, reported an already-corrected plan bullet as uncorrected, and propagated
that false claim into its phase handoff and round summary before a retraction and two further
plan revisions unwound it.

## The sentinel

Path: `{task_dir}/.plan-revised.json` (`{task_dir}` is the same absolute task directory every
dispatch file already carries as `task_dir`/`TASK_DIR_ABS`).

Fields:
- `revised_at` (integer, epoch seconds) — when the revision was written
- `dispatch_seq` (integer) — the revising aux dispatch's own `dispatch_seq`
- `reason` (string) — `blocker` or `drift`
- `plan_path` (string) — the plan file that was revised
- `summary` (string) — one sentence naming what changed

## The freshness rule

A sentinel is relevant to a reading dispatch if and only if `revised_at >= dispatch_start_ts`,
where `dispatch_start_ts` is that reading dispatch's own `## Identity` block value. Existence
alone is never the test. There is deliberately **no** consume-and-clear, acknowledgement, or
deletion step for this sentinel: an older sentinel (`revised_at < dispatch_start_ts`) is inert by
construction and so can never be forgotten into a false positive. Contrast this with
`orchestrate-cycle-plan.sh`'s `aux_consume_blocker_file` / `aux_consume_drift_file` pattern, which
is cross-cycle and orchestrator-mediated — this sentinel is intra-cycle and reader-mediated, so
the discipline that pattern needs (consuming a value exactly once before the next cycle can
re-decide on it) does not apply here.

## Writer obligation (reviser-agent)

After the revised plan is written and before returning, `reviser-agent` writes the sentinel. This
is unconditional: it is inert whenever no implement dispatch for the same task is live this
cycle, so the writer needs no knowledge of whether a sibling implement row exists. See
`reviser-agent.md`'s Stage 5c and `orchestrate-build-aux-dispatch.sh`'s `plan-revision` prompt arm
for the two sites that carry this obligation.

## Reader obligation (implementation agents)

Immediately before writing the first edit of a phase, re-read that phase's own section of the
plan file and check the sentinel for a relevant hit (per the freshness rule above). This is
narrowly scoped, deliberately: that phase's section only, once per phase, never the full plan — it
is not a license to re-read the whole plan on every step. On a hit, re-derive that phase's steps
and file list from the freshly re-read text rather than the earlier excerpt, and record the
observation (what changed, which phase) in the handoff and summary rather than silently
proceeding as if nothing happened. See `general-implementation-agent.md`'s Stage 4 and
`lean-implementation-agent.md`'s "Before Starting a Phase" section for the two sites that carry
this obligation.

## Which remedy carries which guarantee

The pre-write re-read is the **correctness guarantee**: it catches a tear that lands between two
reads before any sentinel is even written, which is exactly the failure mode the sentinel alone
cannot catch (the sentinel is write-after-the-fact; a read-then-write race can still complete
entirely inside the window before it exists). The sentinel is the **awareness/latency layer**: it
explains *why* the text changed and lets a reader who re-reads attribute the change to a specific
revision rather than wondering if it misread the file. Neither substitutes for the other, and the
sentinel by itself cannot prevent a stale write — only the re-read can.

A third layer closes the gap neither of the above reaches: a dispatch that began BEFORE the first
revision and never re-reads mid-run (the pre-write re-read is prose, and a dispatch that skips or
forgets it has no other check). `git-commit-phase.sh`'s **Plan Linkage Self-Check** is the
**mechanized backstop**: every phase and sub-step commit a `general-implementation-agent.md`
dispatch lands already calls `git-commit-phase.sh`, so the check runs there — at the one place
sub-step work actually lands in git — rather than only at postflight, which runs once, long after
every sub-step has already landed. It reads the identical sentinel and the identical freshness
rule (`revised_at >= dispatch_start_ts`) this note already defines, so it is a mechanization of
the existing rule, not a second, competing one. On a fire it returns a distinct, non-blocking
exit status (7) rather than refusing the commit — the work is green by construction and
`../rules/git-workflow.md` bars a HEAD-moving reset or bare `--amend` while another writer may be
live, so there is no safe way to retract a landed commit even if refusal were desired (see
"Decision record" below). What this layer covers that the per-sub-step re-read does not: a
dispatch that skipped, forgot, or began before the re-read obligation could ever fire at all,
caught the moment that dispatch's own next sub-step commits. What it does NOT cover: it fires at
the commit, after the sub-step's edits are already written, so it is strictly a backstop, never a
substitute for the earlier, cheaper pre-write re-read. Its own accepted limitation is identical
in kind to the sibling Phase-Commit Containment Self-Check it mirrors structurally: a caller that
omits `--dispatch-seq`, or whose dispatch file or sentinel is missing or malformed, gets no
coverage from it at all, silently (fail-open, not a refusal) — see
`git-commit-phase.sh`'s own "PLAN LINKAGE SELF-CHECK" header subsection for the full mechanism.
This layer is specific to the `git-commit-phase.sh` call path: a dispatch that commits through
`git-commit-scoped.sh` directly (`lean-implementation-agent.md`'s own Phase Checkpoint Protocol)
carries no mechanized backstop of its own today, so the per-sub-step pre-write re-read is that
agent's ONLY guarantee — see that agent's own "Before Starting a Phase" section.

### Decision record: proceed-and-invalidate, commit-time keying, and commit-lands

Three decisions govern this third layer, settled once here so a later reader does not have to
re-derive them:

1. **Proceed and invalidate, not refuse.** A revision is never blocked merely because a same-task
   `implement` dispatch is live. The deliberate absence of mutual exclusion between a
   `plan-revision` aux row and a same-task `implement` row (documented above) exists so a
   blocker- or drift-driven correction can land *while* a long implement dispatch is still in
   flight; refusing the revision instead would cost exactly what that design was chosen to buy —
   a correction would queue behind an arbitrarily long build or solve step. Refusal is also not
   cheaply enforceable on the path that matters: the aux row and the implement row are issued in
   one message, so there is no point at which one can observe the other and decline.
2. **A commit-time check inside `git-commit-phase.sh`, keyed on the sentinel's freshness rule.**
   Commit-time rather than postflight-only, because sub-step work is already in git before
   postflight ever runs. Inside the existing wrapper rather than a new sibling script, because
   every implement commit call site already invokes it and it already derives the phase's touched
   paths. Keyed on `revised_at >= dispatch_start_ts` rather than on a plan-path comparison,
   because of the two revision-call-path asymmetries "## The hazard" documents above: a caller's
   `--plan-path` is not passed at every call site, and a revision on the aux-row path is not
   guaranteed to change the path at all. The sentinel rule covers both revision shapes (a
   new-path revision and an in-place rewrite) and is already this note's own canonical freshness
   test, so the check mechanizes an existing rule rather than inventing a second one.
3. **The commit lands; the dispatch stops taking new sub-steps — nothing already committed is
   reverted, amended, or retracted.** Three reasons: `../rules/git-workflow.md` bars a
   HEAD-moving reset or bare `--amend` while another writer is live in the repo, which under a
   co-dispatched aux row is exactly the condition; the work is green by construction (a sub-step
   commit only fires once its own verification passed); and `git-commit-phase.sh`'s own sibling
   Containment Self-Check already establishes the precedent of never refusing a commit over a
   scope finding. What changes instead is forward motion: the check surfaces exit 7, the commit
   is already in history, and the agent is required to re-brief from the now-linked plan and
   return `partial` rather than beginning another sub-step from the stale excerpt.

## Adjacent mechanisms that are NOT coverage

- **The `--territory` payload's generic re-read-before-editing note**
  (`orchestrate-build-dispatch.sh`): governs re-reading the *target* files an agent is about to
  edit (the codebase it is implementing into), not the plan file that is instructing it. A plan
  revision changes the instructions, not a target file.
- **`../contracts/pre-edit-gate.md`**: validates a plan's *claims about the codebase* (a file
  list, a candidate count) against the tree at edit time. It never validates the plan file against
  its own later revision — the plan itself is its input, not its subject.
- **`../contracts/territory.md`'s Plan-Section Territory section**: governs concurrent *writers*
  splitting phases of one plan file between themselves. This hazard is one writer (`reviser-agent`)
  racing one stale *reader* (the implement agent), not two writers contending for the same section.
- **`file-metadata-exchange.md`**: the agent-to-orchestrator `.return-meta.json` return channel,
  consumed by postflight after a dispatch ends. It carries no live, within-cycle signal between two
  dispatches that are both still running.
- **The `dispatch_seq` superseded-seq guard** (`invalidate_superseded_inflight_dispatch`,
  consulted via `orchestrate-check-dispatch-fresh.sh`'s counter axis): makes a dispatch whose own
  `dispatch_seq` has been superseded by a NEWER dispatch undeliverable, keyed on the loop guard's
  `dispatch_seq_counter` having advanced past it. This structurally cannot fire on a plan
  revision: a revision mints no new dispatch and advances no `dispatch_seq` at all (the revising
  aux row's own `dispatch_seq` is unrelated to the implement row's), and the counter-axis
  precheck is read once, at a dispatch's own Stage 0, so it can never reach an already-running
  dispatch mid-phase. The two mechanisms close two different hazards — a stale `dispatch_seq`
  versus a stale PLAN under a current, still-valid `dispatch_seq` — and are never a substitute
  for one another.

## Design invariant for future edits

A dispatch-file line that carries plan freshness information MUST NOT be per-cycle-varying.
`orchestrate-cycle-plan.sh`'s `cycle_plan_dispatch_hash()` normalizes a composed implement
dispatch file by stripping exactly three known per-cycle-varying lines before hashing it, so the
IDENTICAL DISPATCH HALT can recognize two truly identical dispatches; a new varying line not added
to that strip pattern in the same change silently renders the halt inert (this already happened
once, between 2026-10-03 and its later repair, pinned by
`scripts/tests/test-orchestrate-cycle-plan.sh`'s "Group 27 Case F"). The reading agent's own first
read is therefore the correct freshness baseline, never dispatch-build time: the race window this
pattern closes is between the agent's own read and its own write, not between dispatch-build and
the read. The implement dispatch's `## Plan` block accordingly emits only a static
`revision_sentinel` path (a fixed interpolation of `TASK_DIR_ABS`, constant across cycles for a
given task) and fixed pointer prose — nothing derived from the plan file's content, mtime, size,
or hash.
