# Research Report: Task #640

**Task**: 640 - Guard derived percentage claims (add outer-span-vs-per-pair-sum bug class to census-methodology.md)
**Started**: 2026-12-08
**Completed**: 2026-12-08
**Effort**: small (single doc, one new prose section plus a heading renumber)
**Dependencies**: None
**Sources/Inputs**: Codebase (`agent-system/extensions/core/context/standards/census-methodology.md`, `agent-system/extensions/core/scripts/census-count.sh`), git history, `specs/TODO.md`/`specs/state.json` (task 640's own description), cross-repo citation at `~/Projects/Logos/Verification/boneyard/ci/docs/ci.md`
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The edit target is `agent-system/extensions/core/context/standards/census-methodology.md`
  (this repo's source store; `.claude/` is the deploy mirror and must not be hand-edited).
- **Premise correction**: the dispatch description, written 56 days ago, says the catalogue
  currently holds "Three Bug Classes" and that this task adds "a fourth." The live file already
  has **four** bug classes — task 511 (commit `54df9b9fc`) independently added bug class 4
  (gitignored/vendored-sweep) since this description was recorded. This task's new class is
  therefore the **fifth**, not the fourth. This is a pure renumbering; the scope, acceptance
  criteria, and worked example are unaffected.
- `census-count.sh` ships exactly three subcommands (`occurrences`, `membership`, `cross-check`)
  covering bug classes 1–4 between them; **none addresses an outer-span-vs-per-pair-sum
  percentage error** — acceptance criterion 4 requires the new entry to say this plainly, which
  the recommended text below does.
- The 94%-vs-7% worked example (`docs/ci.md`, 1,372/1,457 outer-span vs. 103/1,457 per-pair-sum)
  is a **carried figure** from the task description / a prior task's closed correction; the file
  it describes has since been archived and relocated to a different repository and no longer
  matches that snapshot, so it cannot be re-derived against live state. See the Carried-Figure
  note under Findings.
- This is a single-file, fully-specified prose addition with no code, script, or hook changes —
  recommended route: `implement_direct`.

## Context & Scope

Task 640 asks for one new "bug class" entry in `census-methodology.md`'s catalogue, documenting
a measurement error where a ratio/percentage over delimited marker regions (e.g. `GENERATED:BEGIN
...GENERATED:END` pairs) is computed by spanning from the first opening delimiter to the last
closing delimiter, instead of summing each delimiter pair's own interior. The outer-span method
silently counts every line lying *between* regions (hand-written prose, in the cited example) as
if it were inside a region, inflating the numerator.

Explicitly out of scope per the description: no new enforcement script, no new `census-count.sh`
subcommand, no lint, no hook. The deliverable is prose only, in the same shape as the file's
existing bug-class entries, plus an authoring instruction tying derived-percentage claims to Part
3 (cross-check) of the file's existing Three-Part Rule.

## Findings

### Codebase Patterns

- **File and current shape** (`agent-system/extensions/core/context/standards/census-methodology.md`):
  - `## The Three-Part Rule` (unaffected by this task) — derive once; record the exact command;
    cross-check before publishing or acting.
  - `## The Four Bug Classes` (heading text; needs to become `## The Five Bug Classes`) —
    classes 1 (comment/string-literal inflation), 2 (undeclared-membership drift), 3
    (separator/suffix regex misses), 4 (gitignored/vendored filesystem sweep). Class 4 was added
    by a different, already-landed task (git log: `54df9b9fc task 511 phase 2: Author bug class
    4 in census-methodology.md`), independent of task 640.
  - Intro paragraph above the heading currently reads "...easy to get wrong in one of four
    specific, recurring ways (see "The Four Bug Classes" below)..." — both occurrences of "four"
    need to become "five" alongside the heading rename.
  - `## Tool Boundaries` and `## Worked Examples` sections exist below the bug-class catalogue;
    the new class does not need an entry in either (`occurrences`/`membership`/`cross-check`
    Tool Boundaries subsections are per-subcommand, and this class has no subcommand; the Worked
    Examples section is CLI-invocation examples for the three shipped subcommands, not a place
    for a prose-only historical incident).
- **`census-count.sh` subcommand inventory** (verified by reading the dispatcher at the bottom
  of the script): exactly three subcommands — `occurrences` (bug classes 1 and 3, via
  `--comment-style` stripping and caller-supplied `--pattern`), `membership` (bug class 2, via
  `--tree-cmd`/`--declared-cmd` set-difference), `cross-check` (the Part-3 discipline, independent
  of which bug class produced a bad number). The script's own top-of-file comment self-describes
  as "three subcommands, each addressing one of three named...bug classes" — this phrasing
  predates bug class 4 (which piggybacks on `occurrences --walk`, not a new subcommand) and is
  already slightly stale on its own account; task 640 does not touch this script and should not
  fix that unrelated staleness, per the description's explicit prohibition on script changes.
  **No subcommand of any kind implements outer-span-vs-per-pair-sum detection** — confirmed by
  reading every subcommand body (`cmd_occurrences`, `cmd_membership`, `cmd_cross_check`); none
  parses delimiter pairs or sums per-pair interiors.
- **Prior-art citation unresolvable, as the dispatch itself flags**: `entry_id
  iss_1791885300710_wlLHuY` in `specs/275_refactor_repo_tooling_to_four_layer_architecture/issues.jsonl`
  does not exist under this repo's `specs/` or `specs/archive/` (confirmed: this repo's own task
  275 is an unrelated, already-archived `per_repo_orchestration_queue` task). This is expected —
  the dispatch's own Migration Provenance section already states the citation resolves only in
  the *originating* repository (`~/Projects/Logos/Verification`), and "no evidence was copied
  across." Not re-attempted here; re-reading a different repository's `issues.jsonl` is outside
  this report's edit target and would not change the recommended text below (the description
  already states the resolved historical figures: 1,372/1,457 outer-span, 103/1,457 per-pair-sum).

### Carried-Figure Note (worked example)

The 94%/7% figures are a carried figure under `report-format.md`'s Carried-Figure Discipline
(trigger shape 1/5: a numeric count and an "N of M" ratio), copied from the task description,
which in turn states they were produced during task 275's (in the originating repository)
research phase and already corrected there. I attempted to re-derive them against the file the
description names (`docs/ci.md`) and found it relocated, in the originating repository, to
`boneyard/ci/docs/ci.md`, now 1,482 lines with a different marker layout (5 marker pairs at
different line ranges) than the 1,457-line snapshot the description cites — the file has
genuinely moved on since the original measurement and is no longer a faithful stand-in for it.
Re-deriving against the file's *current* state would not confirm or refute the *historical*
figure; it would just produce a third, unrelated number. Per the "What re-derivation means"
guidance (re-open a cited file and confirm the cited content is at the cited place — not
applicable when the cited snapshot no longer exists), this figure is marked rather than
re-derived:

`docs/ci.md is 94% generated (1,372 of 1,457 lines) by the outer-span method vs. 7% (103 of 1,457
lines) by the per-pair-sum method` [CARRIED-UNVERIFIED: task 640's own description / task 275's
closed research-phase correction, originating repository `~/Projects/Logos/Verification`]

This mark does not block using the figures as the worked example text — the task description
explicitly scopes this as "already caught and corrected," i.e. the point of citing it is
illustrative, not a live claim about `docs/ci.md`'s current state. The recommendation below
carries the mark forward into the proposed doc text is unnecessary (the doc text states the
figures as a closed historical incident, consistent with the file's other worked examples, which
are themselves point-in-time snapshots per their own "this is a live-repo-state example" caveat
pattern already used for the `membership` worked example).

## Decisions

- **Treat this as the fifth bug class, not the fourth.** The description's "fourth" language is
  superseded by task 511's intervening addition of bug class 4; no re-scoping is implied, only a
  number and heading-count correction.
- **No change to `census-count.sh`, its tests, or any hook/lint** — confirmed in scope per the
  description's explicit prohibition and confirmed necessary per the subcommand-inventory finding
  above (none exists to extend without writing new code, which is out of scope).
- **State the no-subcommand fact explicitly in the new entry's own "Addressed by" line**, in the
  same shape the other four entries use (`**Addressed by**: ...`), rather than omitting the line
  or implying coverage — this directly discharges acceptance criterion 4.
- **Tie the authoring instruction to Part 3 (cross-check) by reference, not restatement** — per
  acceptance criterion 2, the new entry should say a published percentage/ratio must state its
  numerator and denominator separately and be cross-checked per Part 3 of the existing Three-Part
  Rule, without re-explaining what Part 3 already says.

## Recommendations

1. In `agent-system/extensions/core/context/standards/census-methodology.md`, rename the heading
   `## The Four Bug Classes` to `## The Five Bug Classes`, and update the intro sentence above it
   from "...easy to get wrong in one of four specific, recurring ways (see "The Four Bug Classes"
   below)..." to "...easy to get wrong in one of five specific, recurring ways (see "The Five Bug
   Classes" below)...".

2. Append a new entry after the existing "Bug class 4" entry (before `## Tool Boundaries`), in the
   same heading/body shape as classes 1–4:

   ```markdown
   ### Bug class 5: a ratio or percentage over delimited regions, measured by outer span instead of summing each pair's own interior

   A RATIO or PERCENTAGE claimed over a set of delimiter-marked regions (for example, a
   "generated" markup spanning paired `BEGIN`/`END` markers) is sometimes measured by taking the
   span from the *first* opening delimiter to the *last* closing delimiter, rather than summing
   each delimiter pair's own interior independently. This silently counts every line lying
   *between* regions — whatever sits outside any single pair but inside the overall outer span —
   as if it belonged to a region, inflating the numerator by exactly that much.

   **Worked example**: a repo-tooling research report once claimed `docs/ci.md` was "94%
   generated (1,372 of 1,457 lines inside GENERATED markers)." That figure was produced by the
   outer-span method: measuring from the file's first `GENERATED:BEGIN` marker to its last
   `GENERATED:END` marker and treating the whole span as generated. The correct, per-pair-sum
   method — summing only the interior line count of each `BEGIN`/`END` pair independently — gave
   103 of the same 1,457 lines, or 7%. The gap, 1,354 lines, was hand-written prose sitting
   between generated regions, wrongly counted as generated by the outer-span method. The false
   94% figure was load-bearing for a program's recommended first wave and was caught only because
   the claim was re-derived rather than trusted.

   **Addressed by**: no `census-count.sh` subcommand implements this method today —
   `occurrences`, `membership`, and `cross-check` do not parse delimiter pairs or sum per-pair
   interiors. There is no tool-level guarantee against this bug class; the guard is authoring
   discipline: a published ratio or percentage over delimited regions must state its numerator
   and denominator separately (never the percentage alone), naming which method (outer-span or
   per-pair-sum) produced the numerator, and must be cross-checked by a second, independent
   method before publishing or acting on it, per Part 3 of the Three-Part Rule above.
   ```

   (Numbers/wording above are the recommended final text, not an illustrative draft — an
   implementation agent can copy them verbatim, consistent with the description's instruction to
   name "both measurement methods" and carry "the concrete 94%-vs-7% numbers.")

3. No other file changes. Do not touch `census-count.sh`, its test suite, any hook, or any lint
   — all explicitly out of scope and, per the subcommand-inventory finding, there is nothing
   partially built to extend.

## Risks & Mitigations

- **Risk**: a future reader skims only the heading and the "Addressed by" sentence and assumes
  `census-count.sh` silently grew a fifth subcommand. **Mitigation**: the recommended text states
  "no `census-count.sh` subcommand implements this method today" in the entry's own first
  sentence of that bullet, not buried or implied — directly satisfying acceptance criterion 4.
- **Risk**: scope creep — fixing the pre-existing, unrelated staleness in `census-count.sh`'s own
  header comment ("three subcommands... three named... bug classes," now stale at four-going-on-
  five). **Mitigation**: explicitly called out above as out of scope and left untouched; it is a
  pre-existing minor inconsistency this task did not create and is not asked to fix (the
  description's prohibition covers any script edit, including a comment-only one).
- **Risk**: territory collision with a concurrently-dispatched sibling. **Mitigation**: checked
  the dispatch's own Territory block — siblings 789, 439, 764, 745 declare file scopes in
  `orchestrate-cycle-plan.sh`, `bounded-build-waiter.md`/`lint-agent-contracts.sh`,
  `task-landing-verify.sh`, and `task-order-format.md`/`topic-assignment-pattern.md` respectively
  — none overlaps `census-methodology.md`. No contention.

## Context Extension Recommendations

None. `census-methodology.md` is itself the context file this task extends; no gap elsewhere in
`.claude/context/` was identified during this research.

## Appendix

- Search/verification commands used:
  - `git log --oneline -- agent-system/extensions/core/context/standards/census-methodology.md`
    (confirmed bug class 4's authorship and that it predates/is independent of this task)
  - `grep -nE "^\s*(occurrences|membership|cross-check...)\)" agent-system/extensions/core/scripts/census-count.sh`
    and reading the dispatcher block (confirmed exactly three subcommands)
  - `grep -rl "wlLHuY|iss_1791885300710" specs/` and `find specs/archive -iname "*275*"`
    (confirmed the cited prior-art entry does not exist in this repository, as the dispatch's own
    `[UNRESOLVED PRIOR-ART PATH]` flag already stated)
  - `find ~/Projects/Logos/Verification -iname "ci.md"` and `wc -l`/`grep -n GENERATED`
    against `boneyard/ci/docs/ci.md` (confirmed the cited file has relocated and no longer
    matches the cited 1,457-line snapshot — basis for the CARRIED-UNVERIFIED mark above)
- References: `agent-system/extensions/core/context/standards/census-methodology.md`,
  `agent-system/extensions/core/scripts/census-count.sh`, `context/standards/record-version-exemptions.md`
  (n/a — this doc's existing worked examples already use historical point-in-time figures, so no
  record-versioning language is introduced by this addition).
