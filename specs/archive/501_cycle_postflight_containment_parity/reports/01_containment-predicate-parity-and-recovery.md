# Research Report: Task #501

- **Task**: 501 - Give the cycle-postflight containment site predicate parity and a guarded
  recovery route for a dropped path
- **Started**: 2026-12-02T08:05:52Z
- **Completed**: 2026-12-02T09:30:00Z
- **Effort**: ~3 hours
- **Dependencies**: 328, 430, 435, 448, 461, 472, 476, 484, 486, 570 (all `[COMPLETED]`/archived
  at research time — every territory-edge precondition this record's dispatch declared has
  settled)
- **Sources/Inputs**: Live source read of `orchestrate-cycle-postflight.sh`, `git-commit-phase.sh`,
  `git-commit-scoped.sh`, `engine-written-state-paths-lib.sh`, `git-staging-scope.md`; git history
  for commit `ff880f772...`; archived summaries for tasks #430, #446, #486
- **Artifacts**: this report
- **Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Outcome 1 (predicate parity) is a real, currently-live gap.** Re-derivation in today's source
  (not the Nov-5 historical snapshot the task description cites) confirms site 1
  (`orchestrate-cycle-postflight.sh`'s `compute_scope_excursions`) still runs a bare
  `$p == $f or ($p | startswith($f))` jq test — no path-boundary check, no trailing-slash
  normalization — while sites 2 and 3 (`git-commit-phase.sh`'s `is_contained()`,
  `git-commit-scoped.sh`'s `is_contained_v10()`) run an identical, boundary-correct, normalized
  bash predicate. No shared containment-predicate library exists today (confirmed by corpus
  search); both bash copies are hand-duplicated, with site 3's own comment stating it is "ported,
  not reinvented" from site 2.
- **Outcome 2 (site 1 inherits the extension-manifest rule) is also a real, currently-live gap.**
  Task #486 landed a fourth per-site widening — the touched extension's own `manifest.json` is
  admitted when that extension's `scripts/` tree is also touched — at sites 2 and 3 only
  (2026-11-23). Site 1 was explicitly left out as "a different surface outside this widening's
  scope" per `git-staging-scope.md`'s own text, and it genuinely lacks the splice today.
- **Outcome 3 (a guarded recovery route) is substantially already solved for site 2**, by two
  prior, already-completed tasks: #430 (2026-11-08, the drop-time deposit into
  `.return-meta.json`'s `proposed_file_scope` plus the `implement`-phase `--file-scope-add`
  consumer) and #446 (2026-11-09, the "Mechanical follow-up-commit trigger" in
  `general-implementation-agent.md`, which replaced "read the WARNING output" with a mandatory
  before/after `proposed_file_scope` diff). Together these give a dispatch exactly the two-step,
  mutex-guarded, bounded route this outcome specifies: widen `file_scope` via
  `update-task-status.sh --file-scope-add` (additive-only, no-status-transition, resolves through
  the same `state-write.sh` mutex every other writer uses), then land the follow-up commit through
  `git-commit-scoped.sh`, now checked by the identical predicate rather than bypassed. Both landed
  *before* the task-587 "ADDED EVIDENCE" incidents (2026-11-11) this record's description cites as
  proof the window is "paid for repeatedly" — meaning those three recurrences are evidence the
  mandatory trigger step was not exercised (an adherence gap), not that the mechanism is missing.
  The 2026-11-05 `ff880f772` incident this record's primary evidence rests on predates both
  landings entirely and is explained the same way the mechanism's own absence would predict.
  Recommendation: rule, per the dispatch's own explicit off-ramp, that outcome 3 is #430/#446's
  territory and reduce this record to outcomes 1, 2, and 4 — with a disclosed, separately-scoped
  follow-up recommendation for the residual adherence gap (below), since the file that would need
  to change (`general-implementation-agent.md`) is outside this task's declared `file_scope`.
- **Outcome 4 (the standard stops misdescribing itself) is required and straightforward once 1-3
  are settled**: `git-staging-scope.md`'s "Three Containment sites, not one" section currently
  states outright that "the same Containment predicate ... is now checked at three independent
  sites" — false today for site 1 — and must be corrected to state the parity outcome 1 lands and
  cross-reference the already-documented site-2 recovery route (currently a separate heading,
  "A second, mid-dispatch consumer point exists...", not referenced from the three-sites section
  itself).

## Context & Scope

This is a research-phase dispatch producing recommendations for a later plan/implement cycle, not
an implementation. The task's declared `file_scope` is five paths:
`orchestrate-cycle-postflight.sh`, its test, `git-commit-scoped.sh`, its test, and
`git-staging-scope.md`. Notably, `git-commit-phase.sh` (site 2) and
`general-implementation-agent.md` (the agent protocol carrying the site-2 recovery trigger) are
**not** in scope — this materially affects the recommended shape of outcomes 1 and 3 (see below).

## Findings

### Codebase Patterns

**Site 1's predicate, verified live** (`orchestrate-cycle-postflight.sh`, `compute_scope_excursions`,
around line 1411-1412):
```
excursions_json=$(jq -c -n --argjson mf "$modified_files_json" --argjson fs "$effective_file_scope_json" \
  '[$mf[] | select(. as $p | any($fs[]; . as $f | $p == $f or ($p | startswith($f))) | not)]')
```
This single jq call also backs WORK (i)'s `EXCURSION DROPPED` lines (`$excursions_json` is read
with no `:-` default, load-bearingly order-dependent on this function having already run) and
`commit_leftover_work()`'s own quiet pass before the cycle's leftover-work commit. There is
exactly one predicate implementation at site 1.

**Sites 2/3's predicate, verified identical today** (`git-commit-phase.sh`'s `is_contained()`,
around line 758; `git-commit-scoped.sh`'s `is_contained_v10()`, around line 685, whose own comment
states it is "ported, not reinvented" from site 2): both normalize a trailing-slash entry down to
a bare directory first, then test exact match, a literal `/**`-suffix deep-glob prefix, a
`"$entry"/*` child-of-entry case, and (uniquely, not discussed further here since it is unrelated
to this record's four outcomes) an `"$entry"` in `"$path"/*` case. No shared library backs this
either; both are hand-written, independently.

**No shared containment-predicate library exists** — confirmed by `grep -rln` across
`scripts/*.sh` and `scripts/lib/*.sh`: only the two sites above define `is_contained`-shaped
functions. The one existing shared-library precedent for a containment-adjacent concern is
`scripts/lib/engine-written-state-paths-lib.sh`, sourced by all three sites for the
engine-written-state allowlist (`specs/TODO.md`, `specs/state.json`, `specs/events.jsonl`) — its
header is an explicit model for admission-bar language, fail-open-at-the-call-site convention
(the library itself implements no fallback; every consumer falls back to a hardcoded two-literal
pair on its own sourcing/resolution failure), and the "sourced, never executed" contract.

**Site 1 already carries three of the four documented per-site widenings** — confirmed at lines
~1380-1405 of `orchestrate-cycle-postflight.sh`: the derived-output-prefix splice, the
engine-written-state-paths splice (with its own documented hardcoded fallback), and (per
`git-staging-scope.md`) the own-task-directory member from its own original landing. It is
missing only the fourth, #486's extension-manifest widening — confirmed absent by reading the
function in full; nothing in `compute_scope_excursions` references extension/manifest/scripts
splicing.

**`git-staging-scope.md`'s "Three Containment sites, not one" section (line ~442) currently
states**: "the same Containment predicate — one concrete path tested against one task's own
declared `file_scope` — is now checked at three independent sites." This is the false claim
outcome 4 must correct; it was true of the engine-written-state allowlist (which genuinely is
one shared definition, per the later "one shared, canonical definition" paragraph) but was never
true of the containment predicate itself, which this report's Codebase Patterns findings show has
always been two independently-maintained implementations (site 1's jq test; sites 2/3's shared,
hand-copied bash function), not one.

### The ff880f772 recovery — verdict on Finding 3's three candidates

Git history confirms: `706c6ead2` (`task 328 phase 11: collapse literature-search.sh's
self-internal repetition`, 2026-11-05T10:59:17-08:00) is the phase-11 commit that dropped
`agent-system/extensions/literature/manifest.json` and
`.../scripts/lib/literature_search_pylib.py` at site 2. Exactly 25 seconds later,
`ff880f772...` (`... (follow-up commit)`) lands both files, with the `Session: ...` trailer
`git-commit-scoped.sh` itself appends to every message it composes — confirming the recovery went
through `git-commit-scoped.sh`, directly or via `git-commit-phase.sh`.

**Verdict: `--task` was omitted on the recovery call, disabling V10 outright** (Finding 3's first
candidate). Reasoning: `git-commit-phase.sh` *unconditionally* forwards `--task "$task_number"` to
`git-commit-scoped.sh` on every invocation (no conditional path omits it). Task 328's declared
`file_scope` had not changed in the 25 seconds between the two commits (no state.json write
exists between them, and in any case neither #430's deposit-and-merge nor #446's mechanical
trigger existed yet on 2026-11-05 — both landed three and four days later, respectively — so there
was no mechanism available at that date to have widened `file_scope` in that window even had one
been attempted). A second `git-commit-phase.sh --task 328` call would therefore have reproduced
the identical site-2 drop 25 seconds later, which did not happen. The only way the two files could
land unfiltered is a direct `git-commit-scoped.sh` invocation with `--task` omitted, leaving
`containment_scope_arr` empty — the documented "single disable switch" — and falling straight
through to the ordinary add/commit path. The structural point the task description draws from
this survives intact: on 2026-11-05, the only route available to recover a path the predicate had
correctly dropped was a commit outside the containment contract entirely.

### Outcome 3 — what already exists, and what is genuinely left

Reading `git-staging-scope.md` beyond the "Three Containment sites" section (headings "A second,
mid-dispatch consumer point exists..." and the cross-referenced "Mechanical follow-up-commit
trigger" in `general-implementation-agent.md`, lines ~486-515) surfaces a fully-built, already-
landed mechanism matching outcome 3's own specification almost verbatim:

1. **Deposit** (site 2, `git-commit-phase.sh`'s containment loop, landed by #430): every dropped
   path is appended into `.return-meta.json`'s `proposed_file_scope`, additively, idempotently,
   under `flock`.
2. **Mandatory within-dispatch trigger** (`general-implementation-agent.md`, landed by #446,
   explicitly "replaces 'read the WARNING output'"): immediately after every `git-commit-phase.sh`
   call, the agent diffs `proposed_file_scope` before/after that call. A newly-appeared entry
   triggers a mandatory two-step remedy: (a)
   `update-task-status.sh preflight <N> implement <session_id> --file-scope-add='["<path>"]'` — a
   no-status-transition, additive-only call that resolves through the task's existing
   `implementing` status to a pure `file_scope` union-merge (the same mutex-guarded
   `state-write.sh` path every other writer uses); then (b) a scoped follow-up commit of that one
   specific path via `git-commit-scoped.sh` directly (not a second `git-commit-phase.sh` call,
   which would re-run the now-redundant Containment Self-Check).
3. This is bounded, not a general bypass: it fires only on a path the Containment Self-Check
   itself just dropped (detected via the before/after diff), never on an arbitrary new addition,
   and the `WARNING:`/`issue-record.sh` drop row still fire unconditionally regardless of whether
   the trigger is exercised.

Both #430 (completed 2026-11-08) and #446 (completed 2026-11-09) were live *before* the task-587
"ADDED EVIDENCE" session (`sess_1794367153_fe56ab`, 2026-11-11T03:19:13Z). The task description's
own framing of that evidence — "the deposit channel ... did fire for all three paths; it simply
resolved after the commits it would have saved" — is consistent with the mandatory trigger step
in (2) above *not having been exercised* during that dispatch, not with any absence of the
mechanism. (The evidence available to this research round — the archived issues.jsonl rows and
the task description's own characterization — does not let this report determine *why* the
trigger was skipped; that is a separate question from whether the mechanism exists.)

**This genuinely leaves one thing unowned, and it sits outside this task's `file_scope`**: the
mechanism's correctness depends entirely on the dispatched agent actually performing the
before/after diff and the two-step remedy — there is no structural/mechanical enforcement that a
drop is followed by the trigger, only a documented obligation in the agent's own protocol file.
`general-implementation-agent.md` is not in task 501's declared `file_scope`, and widening scope
by hand to add it is explicitly prohibited by this record's own Hard Constraints. Recommendation:
file a new, narrowly-scoped follow-up task for an **adherence check** — for example, a postflight-
or audit-time cross-reference of a task's `issues.jsonl` "scope excursion" rows (recorded
unconditionally at drop time) against its eventual commit history / `file_scope` growth, flagging
a drop whose path never appears in a later commit and whose `file_scope` was never widened to
admit it. That is a materially different mechanism (detection/audit of a human-authored protocol's
adherence) from this record's four outcomes (predicate correctness and standard accuracy), and
should not be folded into this record's scope.

### Site 1's own analog already exists too

`commit_leftover_work()` (`orchestrate-cycle-postflight.sh`, called ahead of the cycle's own
per-task scoped commit) already performs the identical extend-then-commit pattern automatically,
with no agent adherence required: it merges `proposed_file_scope` into the task's declared
`file_scope` via `state-write.sh` *before* calling `compute_scope_excursions`, so a path proposed
earlier in the dispatch is already admitted by the time this function's own excursion check and
commit run. Fixing outcome 1's predicate (site 1) automatically improves this function's own
correctness too, since it calls the same `compute_scope_excursions`/`excursions_json` machinery
WORK (h)/(i) use — no separate edit is needed for `commit_leftover_work()` to inherit the parity
fix.

## Recommendations

**Outcome 1 — Predicate parity at site 1.** Extract a new shared library,
`scripts/lib/containment-predicate-lib.sh`, modelled on `engine-written-state-paths-lib.sh`'s
header conventions (contract statement, fail-open posture stated at the call site not the
library, consumer enumeration). Export one function performing the sites-2/3 bash predicate
(exact match, trailing-slash normalization, `/**`-suffix deep-glob prefix, `"$entry"/*`
child-of-entry), parameterized over the candidate path and a scope array (a bash nameref
parameter is the natural shape, mirroring how `is_contained()`/`is_contained_v10()` already close
over their own differently-named arrays). Refactor:
  - **Site 3** (`git-commit-scoped.sh`, in `file_scope`): replace the body of `is_contained_v10()`
    with a call into the shared library, removing that duplicate.
  - **Site 1** (`orchestrate-cycle-postflight.sh`, in `file_scope`): refactor
    `compute_scope_excursions` from its single jq filter into a bash loop over
    `modified_files_json`, calling the shared predicate per path against
    `effective_file_scope_json` converted to a bash array. This is the behavior change outcome 1
    requires — it both fixes the over-match (a declared `.../scripts` entry no longer silently
    admits `.../scripts-archive/x.sh`) and adds trailing-slash normalization, consistent with the
    Hard Constraint that fixing site 1 must *tighten* it, never loosen either of the other two
    sites.
  - **Site 2** (`git-commit-phase.sh`, *not* in `file_scope`): leave its own `is_contained()`
    untouched functionally — it is already correct — but record, explicitly and visibly in the
    plan this report feeds, that it is now the one remaining hand-copy once sites 1 and 3 share
    the library, and file a disclosed, separately-scoped follow-up to migrate it. Do not widen
    this task's `file_scope` to reach it.

**Outcome 2 — Site 1 inherits the extension-manifest rule.** Not structural (outcome 1's shared
predicate function is a pure path-vs-scope test; the manifest rule is a *data-level widening* of
the scope array fed into that test, the same category as the derived-output-prefix and
engine-written-state splices site 1 already carries individually). Port #486's derivation (a pure
string/case-pattern operation over `files_touched`/`modified_files`, no filesystem/git/jq call) as
a fourth explicit splice into `compute_scope_excursions`'s construction of
`effective_file_scope_json`, beside the three it already has — mirroring, not centralizing: per
`git-staging-scope.md`'s own existing text, this derivation is "duplicated inline rather than
factored into a shared library" at sites 2/3 already, since "there is no shared list for a library
to hold — only glue code" (a derivation, not a static list, unlike the engine-written-state
allowlist). Site 1 becomes a third hand-copy of that same glue code, consistent with the existing
two; consider, but do not require, factoring it into a library at this count — if the plan phase
judges three independent copies of ~5 lines of case-pattern glue not yet worth a library
indirection, say so explicitly rather than leaving it undecided.

**Outcome 3 — Guarded recovery route.** Rule, as the dispatch's own off-ramp permits, that the
mechanism already lands at #430/#446, and reduce this record to outcomes 1, 2, and 4. Record the
residual adherence gap identified above as a new backlog entry (not a dependency of this record,
and not implemented here), scoped to auditing/detecting an unexercised recovery trigger rather
than to the containment predicate itself.

**Outcome 4 — The standard stops misdescribing itself.** In `git-staging-scope.md`'s "Three
Containment sites, not one" section:
  - Replace the opening claim ("the same Containment predicate ... is now checked at three
    independent sites") with an accurate statement: the three sites test the *same containment
    intent*, backed by one shared predicate function (post-outcome-1) at sites 1 and 3, with site
    2 (out of this task's `file_scope`) still carrying an independent, behaviorally-identical copy
    pending its own migration.
  - Record outcome 2's parity (site 1 now carries the extension-manifest widening too, alongside
    the other three) in the existing "fourth per-site widening" paragraph, which currently states
    site 1 is "deliberately NOT covered" — that sentence becomes stale the moment outcome 2 lands
    and must be corrected in the same edit.
  - Add a one-line cross-reference from the "Three Containment sites, not one" section itself to
    the already-existing "A second, mid-dispatch consumer point exists..." heading (the site-2
    recovery route), so a reader of the three-sites overview is not left to discover the recovery
    mechanism only by reading further down the document — directly closing the ADDED EVIDENCE
    paragraph's own requirement that "site 2's window is covered by [outcome 3] or explicitly
    excluded from it, not left ambiguous."

## Decisions

- Outcome 3 is ruled substantially #430/#446's territory per the evidence above; this record's
  implementation scope is outcomes 1, 2, and 4.
- The shared containment-predicate library is scoped to sites 1 and 3 only (both in `file_scope`);
  site 2's migration to it is a disclosed, separately-filed follow-up, not in this task's scope.
- The extension-manifest widening is ported to site 1 as a third hand-copy of the existing glue
  code, with the plan phase free to decide whether three copies justifies a library at
  implementation time.
- A new backlog task should be filed for the site-2 recovery-trigger adherence gap; it is not a
  dependency of this record and should not be folded into its scope.

## Risks & Mitigations

- **Risk**: refactoring site 1 from a single jq call to a bash loop changes performance
  characteristics for a task with a very large `modified_files`/`file_scope` product. **Mitigation**:
  both are bounded by a single task's own reported file counts (realistically double-digit at
  most); the existing bash sites already use per-path loops at this same order of magnitude with
  no observed performance issue.
- **Risk**: tightening site 1's over-match could newly drop a path some existing task's
  `file_scope` relied on matching only by the old bug (a declared `.../scripts` entry admitting a
  `.../scripts-archive/` sibling). **Mitigation**: this is exactly the Hard Constraint's intent
  ("fixing site 1's over-matching must TIGHTEN that site"); any task relying on the old over-match
  was relying on unintended behavior, and the fixture battery in Acceptance should include this
  exact boundary case so the change is pinned, not merely hoped-for.
- **Risk**: the Decisions section above declines to pre-judge whether the manifest-widening glue
  warrants a library at three copies. **Mitigation**: explicitly deferred to the plan phase with
  the tradeoff stated, rather than silently decided either way.

## Context Extension Recommendations

- **Topic**: cross-task adherence auditing for mandatory agent-protocol steps (e.g. the
  "Mechanical follow-up-commit trigger").
- **Gap**: no existing context file documents how to detect that a *mandatory* protocol step
  (one with no mechanical gate backing it — only a documented obligation in an agent `.md` file)
  was skipped during a dispatch, after the fact.
- **Recommendation**: the new backlog task recommended under Outcome 3 above is the right vehicle
  to introduce this; if landed, its own research should determine whether a general pattern
  (`context/patterns/` or `context/standards/`) is warranted beyond this one trigger.

## Appendix

- Search queries / commands used: `grep -n "EXCURSION DROPPED\|startswith"` across
  `orchestrate-cycle-postflight.sh`; `grep -n "is_contained"` across `git-commit-phase.sh` and
  `git-commit-scoped.sh`; `git log --format="%H %ad %s" --date=iso -3 ff880f772`;
  `git show --stat 706c6ead2` / `ff880f772`; `grep -rln "^is_contained\|is_contained()"` across
  `scripts/*.sh` and `scripts/lib/*.sh`; reads of archived summaries for #430, #446, #486.
- References: `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` (lines
  ~1338-1469, ~2340-2390); `agent-system/extensions/core/scripts/git-commit-phase.sh` (lines
  ~740-855); `agent-system/extensions/core/scripts/git-commit-scoped.sh` (lines ~547-710);
  `agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh`;
  `agent-system/extensions/core/context/standards/git-staging-scope.md` (lines ~420-680);
  `agent-system/extensions/core/agents/general-implementation-agent.md` (lines ~480-515);
  `specs/archive/430_feed_undeclared_implement_paths_into_file_scope/summaries/01_implement-phase-scope-feedback-summary.md`;
  `specs/archive/446_close_the_plan_to_file_scope_reconciliation_gap/summaries/01_close-plan-file-scope-gap-summary.md`;
  `specs/archive/486_manifest_registration_dropped_from_phase_commit/summaries/01_manifest-containment-splice-summary.md`.
