# Implementation Plan: Task #715

- **Task**: 715 - Add an abandon subcommand for a discarded slice series
- **Status**: [IMPLEMENTING]
- **Effort**: 2.25 hours
- **Dependencies**: 711 (completed), 714 (completed)
- **Research Inputs**: specs/715_slice_series_abandon_subcommand/reports/01_abandon-subcommand-design.md
- **Artifacts**: plans/01_abandon-subcommand.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

`scripts/slice-series.sh` has no way to discard a series once its document has been written, so a
wrong cut leaves the operator hand-deleting a document and refs with no accounting, and the
leftover document is still "exactly one in-flight series" that captures the next `/slice`
invocation. This plan adds a fifth subcommand, `abandon <document-path>`, that deletes the series
document and every purely-local slice ref it records while printing each removal, and refuses —
deleting nothing at all — when any slice carries a recorded `request_url` or has a remote ref in
the local ref database. The work is four files in the source store
(`agent-system/extensions/core/**`): the script, its suite, `commands/slice.md` STEP 6 for
discoverability, and one factual row in `context/standards/orchestrator-runtime-files.md` whose
"never explicitly cleaned up by the script" claim this subcommand falsifies. Nothing outward-facing
is added: the whole feature is a local `git update-ref -d` plus an `rm -f`.

### Premise Re-Validation (Carried-Figure Discipline)

Every extracted premise line was checked against live state this dispatch. Two confirm the
description unchanged; one description figure is stale and is corrected here (the research report
caught the same thing independently).

| Premise | Result |
|---------|--------|
| Source store is the edit target; `.claude/**` is a regenerated deploy artifact | **Confirmed.** `.claude-extensions.json` resolves `core` to `/home/benjamin/.config/nvim/agent-system/extensions/core`; both declared files exist there (`scripts/slice-series.sh`, 997 lines; `commands/slice.md`, 456 lines). Edits land there; `deploy-headless.sh` regenerates `.claude/`. |
| `slice-series.sh` "contains no push, checkout, merge, or forge invocation (its own suite asserts this statically)" | **Confirmed by code read.** `scripts/tests/test-slice-series.sh` runs the static assertion first, as a grep for `\bgit[[:space:]]+(push\|checkout\|switch\|rebase)\b`, `\bgit[[:space:]]+merge([[:space:]]\|$)`, `git-replay`, `\bgh[[:space:]]+(pr\|api)\b`, `\bglab[[:space:]]+mr\b`, excluding comment lines and the header's own "NEVER CALLS" line. Neither `git update-ref -d` nor `rm -f` matches any branch of that pattern, so this plan's edits keep the assertion passing by construction — no exemption and no suite change are needed for it. |
| "`ss_main` dispatches exactly three subcommands: check, build, status" | **Stale — corrected.** Live `ss_main` has **four** case arms: `check`, `build`, `status`, `next`; the header reads "SUBCOMMANDS (exactly four; …)" and both usage-error messages read "expected one of: check, build, status, next". `next` landed after the description was written. The shape of the work is unchanged, but every count and list this plan edits must go four -> five, never three -> four. |
| STEP 5 is "the first durable write of this invocation" and STEP 6 is reached "either from STEP 2's continue choice or because exactly one in-flight series exists" | **Confirmed verbatim.** `commands/slice.md:366-367` carries that exact parenthetical, so STEP 6 is the correct landing spot for constraint (c)'s discoverability line. |

### Research Integration

The report settles the design completely; this plan executes it with two additions the report did
not cover.

- **Two explicit passes, not one combined loop.** Pass 1 is read-only over the slice-id list and
  refuses on the first qualifying slice; pass 2 runs only if pass 1 completed clean. This is what
  makes "deleting nothing at all" true — a single check-then-delete-per-item loop would have
  removed earlier slices' refs before discovering a later slice's open request.
- **Two new exit codes, `32 abandon_stdin_unsupported` and `33 abandon_open_request`**, continuing
  from 31 and disturbing neither the retained-but-unemitted 28 nor the existing 29 gap. One code
  covers both refusal triggers (remote ref present; `request_url` recorded), matching the script's
  own precedent of grouping a class's sub-cases under one code (`20 target_unresolvable` covers
  three distinct resolution failures) with the message text naming which condition fired.
- **Every helper is reused as-is**: `ss_load_document`, the `.slices[].ref`-with-fallback-to-
  `refs/heads/slice/<series_id>/<id>` convention that `build` and `status` both use, and
  `status`'s purely-local `git rev-parse -q --verify refs/remotes/<remote>/…` existence probe. The
  `mapfile -d '' -t ids < <(… jq -j '.slices[].id | . + "\u0000"')` idiom the report proposes is
  already the script's own, used verbatim at six existing sites.
- **Beyond the report (1)**: the header's subcommand/usage/exit-code documentation is
  hand-maintained with no mechanical cross-check (confirmed: no suite case, no
  `suite-classification.data` entry for it, and `check-extension-docs.sh`'s README rule covers
  `manifest.json` `provides.commands` names, not a script's internal subcommand vocabulary). So the
  header edits are first-class plan tasks, not incidental.
- **Beyond the report (2)**: `context/standards/orchestrator-runtime-files.md`'s series-document row
  asserts both that the readers are "`check`/`build`/`status`" and that the files are "Never
  explicitly cleaned up by the script; an operator removes a series' files by hand". This
  subcommand falsifies the second claim outright. Phase 3 corrects the row.

### Prior Plan Reference

No prior plan for this record. The immediately preceding sibling in this batch
(`specs/714_slice_request_body_from_milestone/plans/01_slice-request-body-from-milestone.md`,
completed) calibrates two things reused here: a four-file source-store change of this shape ran at
1.75 hours across three phases, and its own run recorded that the suite must be invoked with
`CORE_TEST_SUBJECT_MODE=source-store` **before** the redeploy — otherwise
`common_test_resolve_subject`'s `deploy-tree-first` default resolves the still-stale deployed copy
and silently tests the unedited script. That is carried into every pre-redeploy suite task below.

### Roadmap Alignment

Roadmap context was not passed in this dispatch's delegation context, so `specs/ROADMAP.md` was not
loaded; the milestone data was read directly from `specs/state.json` instead. This record is the
fifth and final member of milestone **M9** ("Cut slices from milestones one at a time, verified,
until the branch is covered"), whose gate's closing clause is "and a discarded series can be
abandoned locally" — the clause this plan implements. The batch is serialized to width 1 by its own
edges (710 -> 711 -> 716 -> 714 -> 715) precisely because every member rewrites
`scripts/slice-series.sh` and `commands/slice.md`; all four predecessors are completed, so nothing
here waits on anything. `scripts/tests/test-slice-series.sh` was 716's third declared path and 716
is completed, so this plan's Phase 2 claim on that file has no other open claimant.

## Goals & Non-Goals

**Goals**:
- An `abandon <document-path>` subcommand that deletes the series document and every local slice ref
  the document records, printing one line per removal (each ref name, then the document path).
- A refusal that deletes nothing at all when any slice has a remote ref in the local ref database or
  a recorded `request_url`, naming the offending slice and directing the operator to close the
  request first.
- Discoverability at the point of need: one line in `commands/slice.md` STEP 6's due-work output.
- Suite coverage for each VERIFY BY behavior, and the existing static no-push/no-forge assertion
  still passing unchanged.
- The deployed `.claude/` tree regenerated from the source store, with the deployed copy carrying
  the new subcommand.

**Non-Goals**:
- No archive, tombstone, or `state: abandoned` marker. The document is deleted outright; a retained
  tombstone would re-create the stale-document capture under a different name.
- No sweep: one named document per invocation, no glob, no `--all`, no interactive multi-select.
- No new outward-facing capability. No push, checkout, merge, fetch, or forge call is added; an open
  request is refused, never closed by this script.
- No deletion of the per-slice pull-request body files under
  `specs/.orchestration/slices/<series_id>/*.md`. The record names two deletion targets (the
  document, the local refs); the body files are neither.
- No lint to cross-check the script's header exit-code table against its `ss_refuse` call sites.
  The drift risk is real and recorded as a residual, not closed here.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A single combined check-and-delete loop deletes earlier slices' refs before a later slice's refusal | H | M | Two explicit passes over the same `ids` array; Phase 2's refusal cases assert the refs and document still exist after a refusing run, not merely that the exit code is 33 |
| Pre-redeploy suite run silently tests the stale deployed copy | M | H | Every pre-redeploy suite invocation is written with `CORE_TEST_SUBJECT_MODE=source-store`; the post-redeploy run uses the default resolution deliberately |
| Header subcommand/usage/exit-code table drifts from the code (no mechanical cross-check exists) | M | M | The header, `USAGE` block, `ss_usage()` text, exit-code table, and both usage-error messages are enumerated as explicit Phase 1 tasks and re-read in Phase 1's verification |
| The count "exactly four" is edited from the description's stale "three" | M | M | Premise Re-Validation above fixes the live value; Phase 1's verification greps the header for "exactly five" and for all five names in both usage-error strings |
| Orphaned `specs/.orchestration/slices/<series_id>/` body directory survives an abandon | L | H | Accepted residual, per the record's own "nothing else" constraint; named in the suite's own comment so a future reader does not mistake it for an oversight |
| A slice merged out of band (no remote ref, no `request_url`) is deleted by `abandon` | L | L | Correct per the refusal rule's letter — the check is about *open requests*, not landed content. Documented in the function's own doc comment so the boundary is stated where it is enforced |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2, 3 |

Phases within the same wave can execute in parallel.

### Phase 1: Add the `abandon` subcommand to `slice-series.sh` [COMPLETED]

**Goal**: `abandon <document-path>` exists, deletes the document plus every local ref the document
records while printing each removal, refuses with a named reason and a dedicated exit code in the
two not-purely-local cases, and leaves the script's header documentation accurate.

**Tasks**:
- [x] Add two rows to the header's `EXIT CODES` table, after `31 only_slice_unknown`, keeping the
      existing column alignment: `32 abandon_stdin_unsupported` (abandon was given `-`; stdin has
      nothing on disk to delete) and `33 abandon_open_request` (a slice has a remote ref or a
      recorded `request_url`; abandon refuses and deletes nothing). *(completed)*
- [x] Change the header's `SUBCOMMANDS (exactly four; any other argument, including none, is a
      named refusal)` line to `exactly five`, and add a fifth bullet in the same style as the
      existing four describing `abandon <document-path>`: what it deletes, that it reports each
      removal, that it refuses (33) and deletes nothing if any slice's remote ref exists or carries
      a `request_url`, and that it does not accept `-` (32). *(completed)*
- [x] Add `#   slice-series.sh abandon <document-path>` to the header's `USAGE` block — no `|-`,
      since stdin is refused. *(completed)*
- [x] Extend `ss_usage()`'s printed text with a line for `abandon <document-path>`. Keep the
      existing two-line shape rather than folding `abandon` into the `{check|status|next}`
      alternation, because `abandon` takes no `-` form. *(completed)*
- [x] Re-read the header's "this script never writes outside that directory and the durable
      series-document path a caller gives it" sentence and confirm it still reads true now that the
      caller-given path can also be deleted; if the implementer judges "writes" misleading for a
      deletion, extend that one sentence rather than restructuring the paragraph. *(completed)*
- [x] Add `ss_cmd_abandon()` after `ss_cmd_next` and before `ss_main`, with a doc comment stating
      the two-pass discipline and why it is two passes (nothing is removed before every slice has
      cleared the check), that `-` is rejected before anything is loaded, and that an open request
      is the operator's job to close and never this script's. Body per the research report's
      recommendation 4: reject `-` with `ss_refuse 32 abandon_stdin_unsupported`; `ss_load_document
      "$input_path"`; read `series_id` and `target.remote`; build `ids` with the script's existing
      `mapfile -d '' -t ids < <(printf '%s' "$SS_DOC" | jq -j '.slices[].id | . + "\u0000"')` idiom;
      pass 1 refuses `33 abandon_open_request` on the first slice with a non-empty `request_url` or
      a resolvable `refs/remotes/${remote}/slice/${series_id}/${id}`; pass 2 deletes each resolvable
      ref with `git update-ref -d` printing `ABANDON <id> removed ref=<ref>`, prints `ABANDON <id>
      no local ref to remove (<ref>)` when the ref does not resolve, then `rm -f "$input_path"` and
      `ABANDON document removed path=<path>`. *(completed)*
- [x] Compute each slice's ref in pass 2 the same way `build` and `status` do — the document's own
      `.slices[].ref`, falling back to `refs/heads/slice/${series_id}/${id}` when empty — so a slice
      that was never built reports "no local ref to remove" rather than being silently skipped. *(completed)*
- [x] Guard the remote probe on a non-empty `target.remote`: a document with `"remote": ""` (the
      suite's own fixture shape) must reach pass 2, not probe `refs/remotes//slice/...`. *(completed)*
- [x] Add the fifth `ss_main` case arm (`abandon) shift; [ "$#" -ge 1 ] || ss_usage;
      ss_cmd_abandon "$1" ;;`) and update **both** usage-error messages — the `""` arm and the `*)`
      arm — from `check, build, status, next` to `check, build, status, next, abandon`. *(completed)*
- [x] Record, non-fatally, any deviation from the report's recommended body (`issue-record.sh
      --kind issue --class design-deviation`), so a later reader sees why the shipped function
      differs from the designed one. *(completed)*

**Timing**: 45 minutes

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: the edit is confined to one script whose own suite,
`scripts/tests/test-slice-series.sh`, is the single suite `verify-touched.sh` selects for that
path, and that suite's first case is the static no-push/no-forge assertion this phase must not
trip.

**Scope Hypothesis**: this phase asserts exactly two new exit codes (32, 33), one new function, one
new `ss_main` arm, two usage-error string updates, and four header/usage edits (subcommand count,
fifth subcommand bullet, `USAGE` line, exit-code rows) — nine edit sites in one file, and no change
to any existing function. Confirm at implementation time by diffing the file and checking the hunk
count and their locations; if any existing function needs to change, stop and record why before
proceeding.

**Files to modify**:
- `agent-system/extensions/core/scripts/slice-series.sh` - header exit-code table (+2 rows),
  subcommand count and fifth bullet, `USAGE` line, `ss_usage()` text, new `ss_cmd_abandon()`,
  new `ss_main` arm, both usage-error message strings

**Verification**:
- `bash -n agent-system/extensions/core/scripts/slice-series.sh` is clean
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-slice-series.sh`
  reports 0 failed — the pre-existing cases, including the static no-push/no-forge assertion, all
  still pass
- `grep -n "exactly five" agent-system/extensions/core/scripts/slice-series.sh` matches the
  subcommand header line
- `grep -c "check, build, status, next, abandon" agent-system/extensions/core/scripts/slice-series.sh`
  returns 2 (both usage-error arms)
- The static forbidden-invocation grep run by hand over the edited file returns nothing new:
  `grep -nE '\bgit[[:space:]]+(push|checkout|switch|rebase)\b|\bgit[[:space:]]+merge([[:space:]]|$)|git-replay|\bgh[[:space:]]+(pr|api)\b|\bglab[[:space:]]+mr\b' agent-system/extensions/core/scripts/slice-series.sh | grep -v '^[0-9]*:#' | grep -v "NEVER CALLS"`

---

### Phase 2: Cover `abandon` in the suite [COMPLETED]

**Goal**: every VERIFY BY behavior is a fixture-driven case in `test-slice-series.sh`, with the
refusal cases asserting that nothing was deleted rather than only that the exit code was 33.

**Tasks**:
- [x] Add a new section banner in the file's existing `# ====` style, placed after the last
      `status` section, introducing the `abandon` cases and noting in one comment line that the
      per-slice body files under `specs/.orchestration/slices/<series_id>/` are deliberately left
      in place by `abandon` (so a future reader does not read their survival as a bug). *(completed)*
- [x] Case: a built, local-only two-slice series. `build candidate.json`, then `abandon
      candidate.json` exits 0, its output contains `removed ref=refs/heads/slice/s1/sliceA` and the
      same for `sliceB`, contains `ABANDON document removed path=candidate.json`, and afterwards
      `git rev-parse -q --verify` resolves neither ref and `candidate.json` no longer exists. *(completed)*
- [x] Case: a never-built series. `abandon candidate.json` exits 0 and its output contains `no
      local ref to remove` for each slice — the reported-not-silently-skipped behavior — and the
      document is still removed. *(completed)*
- [x] Case: a recorded `request_url` refuses and deletes nothing. Build, then write a
      `request_url` onto one slice with `jq`, then `abandon`: exit 33, `REFUSED: slice-series.sh:
      abandon_open_request:` with that slice's id in the message, **and** both refs still resolve
      and `candidate.json` still exists. Put the `request_url` on the *second* slice so the
      assertion proves the first slice's ref survived a refusal discovered after it. *(completed)*
- [x] Case: a remote ref refuses and deletes nothing. Build, then create
      `refs/remotes/<remote>/slice/s1/sliceA` locally with `git update-ref` (no network, no push) on
      a fixture whose `target.remote` is non-empty, then `abandon`: exit 33, the message names
      `sliceA` and the ref, and both local refs plus the document survive. *(completed)*
- [x] Case: `abandon -` refuses with exit 32 `abandon_stdin_unsupported` before loading anything,
      via the suite's existing `run_ss_stdin` helper. *(completed)*
- [x] Case: `abandon` with no document argument exits 2 (usage), matching the shape of the existing
      "check with no document argument" case. *(completed)*
- [x] Case: `abandon /no/such/document.json` refuses `11 document_unreadable` — the reused
      `ss_load_document` path, asserted so a future refactor cannot silently turn a missing
      document into a successful no-op delete. *(completed)*
- [x] Use the suite's existing helpers throughout (`make_repo`, `base_doc`, `run_ss`,
      `run_ss_stdin`, `assert_refusal`, `common_test_pass`/`common_test_fail`) and `rm -rf "$repo"`
      after each case, matching the file's existing per-case teardown. *(completed)*

**Timing**: 40 minutes

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: the only file edited is the suite itself, so running that suite is the
complete check for this phase; no other suite or consumer reads it.

**Scope Hypothesis**: this phase asserts seven new cases in one file and no change to any existing
case or helper. Confirm at implementation time by diffing the suite and checking that the passed
count rose by exactly the number of new `common_test_pass` sites added and that no pre-existing case
label changed; `assert_refusal` and `make_repo` must be reused, not forked.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` - a new `abandon` section with
  seven cases, appended after the `status` section

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-slice-series.sh`
  reports 0 failed, with the passed count risen by the number of new cases
- Each refusal case's assertion block checks ref resolution and document existence, not just the
  exit code — confirmed by reading the added hunks back
- Temporarily reverting Phase 1's pass-1/pass-2 split into a single combined loop makes the
  `request_url`-on-second-slice case fail (a one-off local check that the case actually bites on the
  "deletes nothing at all" requirement; revert the experiment immediately and do not commit it)

---

### Phase 3: Name the subcommand where the operator meets an unwanted series [COMPLETED]

**Goal**: `abandon` is discoverable at the point of need, and the one standards file whose factual
claims this subcommand falsifies is corrected.

**Tasks**:
- [x] Add one short, always-printed line to `commands/slice.md` STEP 6, immediately after point 2's
      per-slice state lines and before point 3's `AskUserQuestion` list, naming the invocation
      (`bash .claude/scripts/slice-series.sh abandon specs/.orchestration/slices/<series_id>.json`),
      what it removes, that it reports exactly what it removed, and that it refuses without deleting
      anything if a slice has a pushed remote ref or a recorded `request_url`. *(completed)*
- [x] Keep it informational: do **not** add a fifth `AskUserQuestion` bullet and do not change STEP
      6's control flow or its closing `**STOP**` sentence. Abandon is an operator-typed invocation,
      not a yes/no this command drives. *(completed)*
- [x] Correct `context/standards/orchestrator-runtime-files.md`'s
      `specs/.orchestration/slices/<series id>.json` row (the row whose Written-by column names
      `slice-series.sh`'s `build`): its Read-by column currently reads "`check`/`build`/`status`" —
      add `next` and `abandon`; its Cleanup column currently reads "Never explicitly cleaned up by
      the script; an operator removes a series' files by hand once its slices are merged" — replace
      the "never explicitly cleaned up" claim with the truth: the `abandon` subcommand deletes the
      document and the local refs it records for a discarded series, refusing when any slice has a
      remote ref or a recorded `request_url`, while a merged series' files are still removed by the
      operator by hand. **The row exists and was read this dispatch**; if the implementer finds the
      row absent or restructured, stop and record it rather than inventing a new row — the correction
      target is the row, not the file. *(completed)*
- [x] Leave the row's Disposition column ("Durable provenance, but untracked") and both fenced
      `gitignore` blocks untouched: `abandon` introduces no new runtime-file path, and
      `test-runtime-file-tracking.sh` Cases 3 and 7 parse exactly those fenced blocks. *(completed)*
- [x] Confirm no other markdown enumerates `slice-series.sh`'s subcommands (measured this dispatch:
      `grep -rl "slice-series" agent-system --include=*.md` returns exactly `commands/slice.md` and
      `context/standards/orchestrator-runtime-files.md`). Re-run that grep; if a third file has
      appeared, name it and decide explicitly rather than silently leaving it stale. *(completed)*
- [x] Add no task-number reference and no record-versioning language to either file — both land
      under `agent-system/**`, where `rules/no-task-references-in-deliverables.md` and
      `rules/no-record-versioning-in-deliverables.md` both apply. In particular the corrected row
      states the current behavior; it does not narrate that it formerly said otherwise. *(completed)*

**Timing**: 20 minutes

**Depends on**: 1

**Verification Tier**: prose

**Tier Justification**: both edits are markdown prose with zero compile surface, and
`bash .claude/scripts/verify-touched.sh agent-system/extensions/core/commands/slice.md agent-system/extensions/core/context/standards/orchestrator-runtime-files.md`
is the check that covers the declared set, selecting `test-audit-task-proposals.sh`,
`test-deploy-orphans.sh`, `test-deploy-propagation.sh`, `test-handoff-dispatch-identity.sh`,
`test-runtime-file-tracking.sh`, and `test-session-runtime-files.sh`.

**Scope Hypothesis**: this phase asserts exactly two edited files — one added line in
`commands/slice.md` STEP 6 and one corrected table row in `orchestrator-runtime-files.md` — and
that no third markdown file enumerates the subcommand set. Confirm at implementation time by
re-running the `grep -rl "slice-series" agent-system --include=*.md` measurement above before
editing; a third hit invalidates the hypothesis and must be decided explicitly.

**Files to modify**:
- `agent-system/extensions/core/commands/slice.md` - one informational line in STEP 6 between
  point 2 and point 3
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` - the
  series-document row's Read-by and Cleanup columns

**Verification**:
- `grep -n "abandon" agent-system/extensions/core/commands/slice.md` matches inside STEP 6, and the
  surrounding `AskUserQuestion` list still has exactly its four original bullets
- `grep -n "Never explicitly cleaned up by the script" agent-system/extensions/core/context/standards/orchestrator-runtime-files.md`
  no longer matches the series-document row
- `bash .claude/scripts/check-task-references.sh` exits 0 (the sanctioned repo-wide lint; it takes
  no per-path argument, so check its exit status rather than diffing its stdout). The write-time
  guard hook shares the same pattern library, so a violating write would already have been refused
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/commands/slice.md agent-system/extensions/core/context/standards/orchestrator-runtime-files.md`
  is green — in particular `test-runtime-file-tracking.sh`, whose Cases 3 and 7 parse the fenced
  `gitignore` blocks this phase leaves untouched
- A diff read-through confirms every changed hunk in both files lies inside prose: one added line in
  STEP 6 and two cells of one table row, with no structural or fenced-block change

---

### Phase 4: Redeploy and close the gate [COMPLETED]

**Goal**: confirm the dispatch's VERIFY BY clause end to end against the deployed tree, regenerate
`.claude/` from the source store, and defer the complete gate set to the orchestration close.

**Tasks**:
- [x] Run the suite once more from the source store before redeploying:
      `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-slice-series.sh`
      — 0 failed. *(completed)*
- [x] Redeploy with the bounded-wait idiom: `timeout 540 bash
      agent-system/extensions/core/scripts/deploy-headless.sh` at a Bash tool timeout of 600000
      (`context/patterns/external-process-wait.md` Rule 1). Do not poll an output file while it
      runs. *(completed)*
- [x] Separate any `deploy-headless.sh` fast-gate finding that is NEW (introduced by this record's
      edits) from findings already present beforehand; report the former explicitly and do not
      absorb them into the latter. *(completed)*
- [x] Confirm the deployed mirror carries the subcommand: `grep -c "ss_cmd_abandon"
      .claude/scripts/slice-series.sh` is non-zero, and `diff
      agent-system/extensions/core/scripts/slice-series.sh .claude/scripts/slice-series.sh` is
      clean (same for the suite and `commands/slice.md`). *(completed)*
- [x] Run the suite from the deployed tree with default subject resolution (no
      `CORE_TEST_SUBJECT_MODE`): `bash .claude/scripts/tests/test-slice-series.sh` — 0 failed. *(completed)*
- [x] Walk the VERIFY BY clause by hand in a throwaway sandbox, not only through the suite: an
      abandon on a local-only series removes every recorded ref plus the document and prints each
      removal; a following `/slice`-style resolution over
      `specs/.orchestration/slices/` finds no in-flight series (so a fresh cut is reached rather
      than the discarded one resumed); an abandon on a series with a pushed ref or a recorded
      `request_url` refuses, names the offending slice, and deletes nothing. *(completed)*
- [x] Run the scoped touched-path check over every file this record changed:
      `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/slice-series.sh agent-system/extensions/core/scripts/tests/test-slice-series.sh agent-system/extensions/core/commands/slice.md agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` *(completed)*
- [x] Record in this phase's verification notes that the complete gate set is deferred to the
      orchestration close (`context/contracts/batch-gate-stage.md`), not independently run in this
      dispatch. *(completed)*

**Timing**: 25 minutes

**Depends on**: 2, 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/` tree from the
  source store

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-slice-series.sh`
  reports 0 failed
- `timeout 540 bash agent-system/extensions/core/scripts/deploy-headless.sh` completes and its own
  fast-gate battery introduces no NEW finding attributable to this record
- `bash .claude/scripts/tests/test-slice-series.sh` (deployed, default resolution) reports 0 failed
- The static forbidden-invocation grep over the deployed `slice-series.sh` returns nothing — the
  suite's own first case, re-confirmed post-deploy
- The hand-walked VERIFY BY sandbox shows: every recorded ref plus the document removed and each
  removal printed; no in-flight series remaining afterwards; and a refusal that names the offending
  slice and deletes nothing for a pushed-ref and for a `request_url` series
- `bash .claude/scripts/verify-touched.sh <the four changed paths>` is green
- The complete gate set is deferred to the orchestration close per
  `context/contracts/batch-gate-stage.md`, stated explicitly in this phase's notes rather than run
  as an independent full battery in this dispatch

**Verification Notes**: `CORE_TEST_SUBJECT_MODE=source-store` pre-redeploy run: 85 passed, 0
failed. `timeout 540 bash agent-system/extensions/core/scripts/deploy-headless.sh`: `RESULT=landed_verify_clean`,
41 checks, 0 failures — no NEW finding. Deployed tree byte-identical to the source store for all
three edited files (`diff` clean). Deployed-tree suite (default resolution): 85 passed, 0 failed.
Static forbidden-invocation grep over the deployed script: no matches. Hand-walked sandbox
confirmed all three VERIFY BY behaviors directly (not only through the suite). Scoped
`verify-touched.sh` over all four changed paths: 98 passed, 0 failed, 0 NEW. One transient
observation: an earlier narrower `verify-touched.sh` run (over only the two Phase 3 files)
reported `test-lint-state-writer-boundary.sh` failing 1 NEW; re-run here with all four paths shows
it passing, and `git log`/`git diff` confirmed zero overlap with this record's edits either way
(recorded via `issue-record.sh`, class `verification-collision`) — load-sensitive, not a
regression. **The complete gate set is deferred to the orchestration close
(`context/contracts/batch-gate-stage.md`) and was not independently run in this dispatch.**

## Testing & Validation

- [ ] `abandon` on a local-only series removes every ref the document records plus the document
      itself, printing one line per removal and one for the document
- [ ] A never-built slice is reported as "no local ref to remove", not silently skipped
- [ ] `abandon` refuses `33 abandon_open_request` and deletes **nothing at all** — refs and
      document both intact — when any slice carries a recorded `request_url`
- [ ] `abandon` refuses `33 abandon_open_request` and deletes nothing when any slice has a remote
      ref in the local ref database, naming the offending slice
- [ ] The refusal fires even when the offending slice is not the first in document order, proving
      the two-pass discipline rather than a lucky ordering
- [ ] `abandon -` refuses `32 abandon_stdin_unsupported`; `abandon` with no argument exits 2;
      `abandon /no/such/path` refuses `11 document_unreadable`
- [ ] After an abandon, no in-flight series document remains, so the next `/slice` reaches a fresh
      cut rather than resuming the discarded one
- [ ] The existing static assertion that `slice-series.sh` contains no push, checkout, switch,
      rebase, merge, replay, `gh pr`/`gh api`, or `glab mr` invocation still passes, in both the
      source store and the deployed tree
- [ ] Neither edited markdown file contains a task-number reference or record-versioning language

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/slice-series.sh` — `ss_cmd_abandon`, the fifth `ss_main`
  arm, two new exit codes, and the header/usage documentation for all of it
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` — an `abandon` section with
  seven fixture-driven cases
- `agent-system/extensions/core/commands/slice.md` — one discoverability line in STEP 6
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` — the corrected
  series-document row
- A regenerated `.claude/` deploy tree carrying all four

## Rollback/Contingency

Every change is additive and confined to four source-store files; nothing migrates data and nothing
touches the network. To revert, `git checkout` the four paths at their pre-phase commits and
redeploy with `timeout 540 bash agent-system/extensions/core/scripts/deploy-headless.sh`. Because
each phase closes with its own commit, a partial run reverts to the last green phase boundary
without leaving the script in a half-documented state — the one ordering to respect is that Phase
1's header edits and its `ss_main` arm land in the same commit, so a reverted tree never advertises
a subcommand `ss_main` does not dispatch. If Phase 4's redeploy fails, the source store is already
correct and consistent: re-running the deploy is the whole remedy, and the stale deployed copy
breaks no committed state because `.claude/` is gitignored and regenerated.
