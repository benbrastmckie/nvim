# Research Report: Task #632

**Task**: 632 - Stop orchestrator-context-budget.json's derivation log from re-breaking the task-reference lint on every ceiling move
**Started**: 2026-11-29T15:37:06Z
**Completed**: 2026-11-29T16:10:00Z
**Effort**: small
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/context/config/orchestrator-context-budget.json`, `.claude/scripts/check-task-references.sh`, `.claude/scripts/lib/task-reference-patterns.sh`, `.claude/hooks/validate-no-task-references.sh`, `.claude/context/standards/task-reference-exemptions.md`, `.claude/rules/no-task-references-in-deliverables.md`, `.claude/rules/no-record-versioning-in-deliverables.md`, `agent-system/extensions/core/root-files/settings.json`, `agent-system/extensions/core/scripts/verify-deploy.sh` (Gate 20), git history of the budget-config file
- `check-task-references.sh` live run against the current repo state
- A constructed hypothetical derivation entry, pattern-tested against the shared library's live regexes
**Artifacts**:
- `specs/632_context_budget_derivation_task_reference_recurrence/reports/01_context-budget-derivation-decision.md` (this report)
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The dispatch's starting premise is stale, not false by design.** `bash .claude/scripts/check-task-references.sh` currently exits 0 with 0 unexempted occurrences repo-wide. The one occurrence the task description names (a bare task-number citation inside `orchestrator-context-budget.json`'s `derivation` field) was already fixed by an unrelated prior commit (`c3f838fae`, 2026-11-15, "task 634 phase 2") that rewrote "task 609's own small addition" to "the pending-question-handling task's own small addition" as an ad hoc side effect of a different ceiling move.
- **The recurrence risk the task is actually filed against is real and still open**, because that 2026-11-15 fix was never written down as a rule anywhere — it was a silent scrub, not a documented convention. Nothing currently instructs a future ceiling-move dispatch to avoid citing a bare task number, so the same mistake (introduced by `0984f635f`, "task 620", two days earlier) can recur on the next move.
- **Root cause of the recurrence, found by git-archaeology, is mechanical, not just cultural**: the write-time guard that would normally catch this (`validate-no-task-references.sh`, a blocking PreToolUse hook) is registered with matcher `Write|Edit` only (`root-files/settings.json`). Appending to this file's long, single-line JSON string fields is naturally done via a Bash-tool `jq`/`sed`/`python` invocation rather than the `Edit` tool, which never trips that hook. The only backstop for this specific file is the repo-wide lint (`check-task-references.sh`, Gate 4 of `verify-deploy.sh`), which fires only at verify/deploy time — after the citation is already committed, forcing a reactive follow-up scrub (exactly the `task 620` -> `task 634` pattern already observed once).
- **Recommended decision: Option (b)** — keep citing the record that caused each ceiling move (that's load-bearing provenance, not bloat to delete), but require a durable-anchor form (date + descriptive decision/task-slug phrase, never a bare digit) instead of a renumberable task number — and, critically, **write that convention down** in the file's own `_comment` so a future editor has an explicit instruction to follow rather than tribal precedent to infer from the most recent entry's phrasing. Option (a) (exempting the field) is rejected; see Decisions below.
- A hand-constructed hypothetical new derivation entry, written in the recommended style, was pattern-tested against the live `TASK_PATTERN`/`PHASE_PATTERN` regexes from `scripts/lib/task-reference-patterns.sh` and produced zero matches, confirming the acceptance criterion's second clause is achievable with this approach.

## Context & Scope

Researched whether `orchestrator-context-budget.json`'s `derivation` fields (and the structurally
identical `eager_load.note` field in the same file) currently violate, or are at risk of
violating, `rules/no-task-references-in-deliverables.md`'s prohibition on citing ephemeral
task-management metadata in deliverable files, and which of the two decision options the task
description poses — (a) exempt the field/file, or (b) change the house style and scrub — best
satisfies the task's acceptance criterion: the lint exits 0 repo-wide, AND a hypothetical new
derivation entry written in the chosen style would keep it at 0 (i.e. the fix must survive the
*next* ceiling move, not just this one).

Scope was deliberately limited to:
1. Re-verifying the dispatch's starting claim against live repo state (the "Recorded Starting
   Position" section of the dispatch explicitly flags the description as 15 days stale and
   requires re-derivation before acting on it).
2. Tracing why the prior occurrence was introduced and how it was fixed, to understand the actual
   recurrence mechanism (not just restate that "the house style is to attribute growth to the
   record that caused it").
3. Checking the existing Exemption Taxonomy (`task-reference-exemptions.md`) for whether a
   "provenance log" category already exists or fits, since Option (a) depends on that.
4. Confirming the scope is exactly this one file (three fields: two `files.*.derivation` strings
   plus `eager_load.note`), not a wider pattern across other budget-config JSON files.

No code or config changes were made in this research pass — this dispatch's contract is a report
only; the decision and its concrete edit belong to the plan/implement phases.

## Findings

### Codebase Patterns

- **Live lint state (re-verified, not assumed)**: `bash .claude/scripts/check-task-references.sh`
  run against the current working tree reports `PASS: 0 unexempted task-reference occurrences`.
  Direct regex testing with the shared library's own `$TASK_PATTERN`/`$PHASE_PATTERN` against
  `agent-system/extensions/core/context/config/orchestrator-context-budget.json` (and its
  `.claude/` deployed mirror, confirmed byte-identical via `diff`) also returns zero matches.
- **The file carries exactly three append-only historical-commentary fields** that grow by one
  dated entry per ceiling move: `files["skills/skill-orchestrate/SKILL.md"].derivation` (~10.4 KB),
  `files["commands/orchestrate.md"].derivation` (~4 KB), and `eager_load.note` (~3.6 KB). All three
  follow the same pattern: a dated entry, a description of what grew the file/total and why it is
  "necessary, non-duplicative" content rather than restatable bloat, the compaction passes
  attempted, the landing byte count, and (when a ceiling move was needed) the reviewed new
  ceiling. This is the generalized shape of "this field," not a single isolated string — a fix
  scoped to only one of the three would leave the other two exposed to the identical recurrence.
  No other budget-config JSON file in `agent-system/extensions/core/context/config/` (e.g.
  `claudemd-size-budget.json`) carries a field with this growing-ledger shape, so the scope is
  correctly bounded to this one file.
- **Git-archaeology on the one historical violation**:
  - Commit `0984f635f` ("task 620: close outstanding gate20 finding (skill-orchestrate/SKILL.md
    ceiling)", 2026-11-13) introduced the entry text "task 609's own small addition ..." into the
    `skill-orchestrate/SKILL.md` derivation field.
  - Commit `c3f838fae` ("task 634 phase 2: SKILL.md context-budget ceiling move (gate 20
    follow-up)", 2026-11-15, two days later) rewrote that exact phrase to "the
    pending-question-handling task's own small addition" — a `git log -S` search on both strings
    confirms this commit is the sole point where the rewrite happened, and its diff touches only
    this one field (`+4/-4` lines).
  - This is a scrub-after-the-fact, not a documented policy change: nothing in the repo (no rule,
    no comment in the JSON file itself, no entry in `task-reference-exemptions.md`) records that
    this rewrite established a convention. A reader of the file today sees later entries already
    using the same descriptive-phrase style (2026-11-16, 2026-11-18, 2026-11-19 entries all name
    the causing record by a descriptive slug, never a bare number), but that consistency is
    unenforced precedent, not a written rule — exactly the gap task 632 is filed against.
  - **Why the write-time guard didn't block the original violation**: the blocking PreToolUse
    hook `validate-no-task-references.sh` was already active well before 2026-11-13 (its
    flip-to-blocking commit `8b2310b7a` dates to 2026-07-28), yet it did not stop `0984f635f`.
    Its registration in `root-files/settings.json` uses `"matcher": "Write|Edit"` — it fires only
    for the `Write` and `Edit` tools. Appending a new dated clause to the end of a ~10 KB
    single-line JSON string value is the kind of edit that is naturally made via a Bash-tool
    `jq '... |= ... + $newtext'` or an inline `python -c` / `sed` rewrite of the whole file
    (sidestepping the need for an exact, uniquely-matching `old_string`), and any such Bash-tool
    invocation is invisible to a hook scoped to `Write|Edit`. The repo-wide lint
    (`check-task-references.sh`, wired as Gate 4 of `verify-deploy.sh`) is therefore the *only*
    enforcement layer that can ever catch a violation in this file, and it fires only at
    verify/deploy time — after the commit, which is exactly why the fix pattern observed is
    "introduce it in one task, scrub it as a side effect of a different task two days later."
- **Exemption Taxonomy fit-check for Option (a)**: `task-reference-exemptions.md` currently
  defines exactly two path-level, no-marker-required exemption zones — `specs/**` (category 1)
  and `.memory/**` provenance fields (category 7) — plus five marker-bearing categories for
  specific illustrative/example/fixture content (git-convention examples, command-usage examples,
  quoted historical anti-patterns, placeholder-bearing prose, and the pattern-detector's own test
  fixtures). None of the seven categories matches this field's actual shape:
  - It is not task-management metadata the way `specs/**` is (category 1's rationale).
  - Unlike `.memory/**` (category 7), whose rationale is explicitly that a marker *cannot survive*
    because `memory-index.json` is wholesale-regenerated on every harvest — this JSON file is
    hand-appended, one dated clause at a time, and nothing regenerates it. A marker placed here
    would survive exactly as well as anywhere else in the repo, so category 7's specific
    justification for going path-level instead of marker-based does not transfer.
  - It is not a quoted historical anti-pattern (category 4) or a command-usage/git-convention
    example (categories 2-3) — it is live, current, non-illustrative deliverable prose.
  - The taxonomy document explicitly records that a *different* proposed new path-level category
    (an archival/tombstone-tree exemption) was considered and declined, two of whose three
    declining reasons are about avoiding ad hoc new exemption zones that do not generalize across
    the repos this system deploys into — the same caution applies to inventing an eighth category
    for one JSON file's three fields.
- **Relation to the separate record-versioning rule**: `rules/no-record-versioning-in-deliverables.md`
  forbids page-level version labels, "supersedes v1"/"previously"/"no longer" framing relative to
  an unstated past draft, and disposition tables mapping an earlier draft's decisions onto current
  ones. The derivation log's dated entries do not do any of this — they are a chronological
  operational ledger of a configuration value's own history (closer to the rule's explicitly
  permitted "file-format/schema versions" and "CI cache-key epoch segments" durable axes, or to a
  CHANGELOG), not a narration of the *document's own draft lineage*. This rule is not implicated by
  either option and does not change the Option (a)/(b) analysis.

### External Resources

Not applicable — this is a purely internal convention/enforcement question scoped to this repo's
own lint, hook, and taxonomy machinery; no external documentation or best-practice research was
relevant.

## Recommendations

**Adopt Option (b)**, with one addition beyond what the task description's own phrasing of (b)
implies (scrubbing existing entries is unnecessary — they are already clean — but *documenting*
the convention is the missing piece that actually prevents recurrence):

1. **No scrub is needed.** All three fields (`files["skills/skill-orchestrate/SKILL.md"].derivation`,
   `files["commands/orchestrate.md"].derivation`, `eager_load.note`) are currently free of
   task-number citations; re-verified above. Do not touch existing entry text.
2. **Add an explicit house-style instruction to this file's own top-level `_comment`** (the most
   proximate location a future editor reads immediately before appending a new dated clause),
   stating the required form for every future derivation/note entry: cite the date plus a short
   descriptive decision/task-slug phrase (e.g. "the pending-question-handling task's own small
   addition," already the de facto style every entry since 2026-11-15 has used) — never a bare
   task number, per `rules/no-task-references-in-deliverables.md`. This is the one thing the prior
   2026-11-15 fix never did, which is why the task is filed as a recurring risk rather than a
   closed matter: the convention existed only as unenforced precedent in the most recent entry's
   phrasing, not as a written instruction.
3. **Do not add a new Exemption Taxonomy category.** Option (a) was evaluated and rejected — see
   Decisions below — so no change to `task-reference-exemptions.md`, `task-reference-patterns.sh`,
   or either enforcement script is needed or recommended.
4. **Leave the `Write|Edit`-only scope of `validate-no-task-references.sh` as is.** Broadening
   that hook's matcher to cover Bash-tool file mutations generally is a much larger, cross-cutting
   change (it would affect every deliverable file in the repo, not just this one JSON config) and
   is out of scope for this task; the existing Gate 4 repo-wide lint remains an adequate backstop
   for this specific file precisely because the fix recommended here does not depend on catching
   anything at write time — it depends on a future editor having a legible instruction to follow,
   which a documented `_comment` sentence provides regardless of which tool makes the edit.

Acceptance-criterion verification performed during this research pass (re-derive, not carried
forward as an assumption): a hand-written hypothetical new derivation entry in the recommended
style —

> "2026-12-02: the context-budget-derivation-house-style decision's own formalization (a new
> sentence in this file's top-level `_comment` directing future derivation entries to cite a date
> plus a descriptive decision/task-slug name, never a bare task number) is non-duplicative
> documentation, not restatable bloat -- it closes a previously undocumented convention. Landed at
> 27,610 B, 110 B over ceiling. One compaction pass (tightening the new sentence to its
> single-clause floor) reclaimed 90 B, landing at 27,520 B -- 20 B still over ceiling. Reviewed,
> dated ceiling move, same rounding convention: measured 27,520 B, rounded up to the next 500 B =
> 28,000 B."

— was piped through `grep -E` with the shared library's live `$TASK_PATTERN` and `$PHASE_PATTERN`
and produced **zero matches for both** (confirmed via `grep`'s own no-match exit code), satisfying
the acceptance criterion's "a hypothetical new derivation entry written in the chosen style would
keep it at 0" clause for Option (b).

## Decisions

- **Option (a) (exempt the field/file) is rejected.** The derivation log is ordinary,
  non-illustrative, hand-maintained deliverable prose that is never wholesale-regenerated — it
  fails the specific test that justifies both existing path-level exemption categories (`specs/**`
  being the task system's own territory; `.memory/**` being structured provenance metadata that a
  marker literally cannot survive because of wholesale regeneration). Exempting it would silence
  the lint without addressing the rule's actual concern: a bare task number in this field is just
  as meaningless to a future reader (including a maintainer of a *different* repo this system
  deploys into, who has no access to this repo's task tracker at all) as it would be anywhere
  else in the codebase. Honesty about what this field is — provenance commentary that happens to
  live in a config file, not task-management metadata — argues for Option (b), not (a).
- **Option (b) (house-style change) is adopted**, scoped as described in Recommendations above:
  no text scrub (none is needed — already clean), but a new, explicit, written convention
  statement added to the file's own `_comment`, so the fix is a documented instruction rather than
  unenforced precedent inferable only from the most recent entry's phrasing. This is the detail
  that was missing from the 2026-11-15 ad hoc fix and is the actual mechanism by which this
  decision keeps the lint at 0 across the *next* ceiling move, not just this one.
- **No change to the Exemption Taxonomy, the shared pattern library, or either enforcement
  script.** The mechanical rule stays exactly as it is; only a documentation addition inside the
  budget-config JSON file itself is in scope for the implementation phase.

## Risks & Mitigations

- **Risk**: a future ceiling-move edit is still made via a Bash-tool `jq`/`sed` rewrite that
  bypasses the `Write|Edit`-only write-time guard, and the editor (human or agent) does not read or
  follow the new `_comment` instruction, reintroducing a bare task-number citation anyway.
  **Mitigation**: this residual risk is structurally unavoidable without the much larger, separate
  change of broadening `validate-no-task-references.sh`'s hook matcher (explicitly out of scope
  here — see Recommendations). The repo-wide `check-task-references.sh` lint (Gate 4 of
  `verify-deploy.sh`) remains the backstop and will catch any regression at the next verify/deploy
  run, exactly as it did for the one historical instance found. The documented `_comment`
  instruction reduces the *probability* of recurrence (a legible written rule vs. none at all) but
  does not make it structurally impossible; this is an accepted, bounded residual, not a gap this
  task's acceptance criterion requires closing (the criterion is about the lint passing and a
  hypothetical compliant entry staying at 0, both of which Option (b) as scoped satisfies).
- **Risk**: the implementation phase might be tempted to also scrub/rewrite the existing long
  derivation strings "for good measure" since they're already being touched. **Mitigation**: this
  report explicitly confirms no scrub is needed (zero current violations) — touching 10+ KB of
  existing historical commentary for a convention it already happens to satisfy would be pure
  unforced risk (a transcription error, an accidental loss of a dated entry) with zero lint benefit.
  The implementation plan should add the one `_comment` sentence and change nothing else in these
  three fields.

## Context Extension Recommendations

- **Topic**: house-style conventions for append-only provenance/ledger fields inside config JSON
  files (a pattern distinct from both `specs/**` task artifacts and `.memory/**` structured
  metadata).
- **Gap**: `task-reference-exemptions.md`'s "Reference Durable Anchors Instead" section already
  states the general principle (cite a durable anchor, not a task number) but has no worked
  example of a *ledger/changelog-shaped* field specifically, only prose-paragraph examples. A
  future similar field elsewhere in the repo (another growing dated-history config comment) would
  benefit from one added worked example showing the before/after for a dated ledger entry, the
  same way the existing "Before"/"After" blocks do for narrative prose.
- **Recommendation**: when implementing this task's `_comment` addition, consider whether the new
  sentence's phrasing is general enough to also serve as that worked example if `task-reference-exemptions.md`
  is ever extended — not a requirement of this task, but a low-cost opportunity to leave behind a
  reusable pattern rather than a one-off fix invisible outside this one JSON file.

## Appendix

- Search/verification commands used:
  - `bash .claude/scripts/check-task-references.sh` (live repo-wide lint run)
  - `source .claude/scripts/lib/task-reference-patterns.sh && grep -noE "$TASK_PATTERN"/"$PHASE_PATTERN"` against the live budget-config JSON and against the hand-constructed hypothetical entry
  - `git log --oneline -S "<string>" -- agent-system/extensions/core/context/config/orchestrator-context-budget.json` to trace both the introducing and fixing commits
  - `git log -1 --format="%H %ci" <sha>` to establish commit ordering against the hook's own flip-to-blocking commit
  - `grep -n "validate-no-task-references" -A5 -B5 agent-system/extensions/core/root-files/settings.json` to confirm the `Write|Edit` matcher scope
  - `diff` between the source-store and deployed copies of the budget-config JSON (confirmed byte-identical)
- Key references:
  - `.claude/rules/no-task-references-in-deliverables.md`
  - `.claude/context/standards/task-reference-exemptions.md`
  - `.claude/scripts/lib/task-reference-patterns.sh`
  - `.claude/hooks/validate-no-task-references.sh`
  - `agent-system/extensions/core/root-files/settings.json` (hook registration, `Write|Edit` matcher)
  - `agent-system/extensions/core/scripts/verify-deploy.sh` (Gate 20, Gate 4 pointer)
  - `.claude/rules/no-record-versioning-in-deliverables.md` (checked for overlap; not implicated)
  - Commits `0984f635f` (introduced the violation), `c3f838fae` (fixed it ad hoc, undocumented), `8b2310b7a` (hook flipped blocking, predates both)
