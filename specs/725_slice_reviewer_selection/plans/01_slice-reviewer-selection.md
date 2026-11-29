# Implementation Plan: Reviewer Selection for /slice

- **Task**: 725 - Reviewer selection sourced from the forge, recorded in the series document
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: None
- **Research Inputs**: specs/725_slice_reviewer_selection/reports/01_slice-reviewer-selection.md
- **Artifacts**: plans/01_slice-reviewer-selection.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

`/slice` opens a request with nobody assigned to review it, and the series document has no field
to record a reviewer attached by hand afterwards. This plan adds a per-slice reviewer-offering
question at the insertion point `commands/slice.md` already names in STEP 6, assembles its
candidate set live from three forge sources with the invoking user excluded, attaches the chosen
reviewer as a new sub-step of STEP 7's Open action, and records the attached login as a new
optional `reviewer` field beside `request_url` in the series-document schema. Every edit lands in
the source store (`agent-system/extensions/core/**`) and takes effect only after a redeploy.

Definition of done: a reviewer question exists at the named extension point, respects the real
four-option-per-question ceiling through a selection shape documented once in
`context/standards/interactive-selection.md`, attaches on both forges, degrades to printing the
typed line when the CLI is unavailable or the attach fails, never endangers an open that already
succeeded, and records `reviewer` only on attach success.

### Research Integration

The research report settles four of this plan's five structural choices and they are adopted
without change: the question goes at STEP 6's literal `**Extension point**` sentence; the forge
call goes in STEP 7 exclusively (never in `slice-series.sh`, whose own suite statically asserts
zero forge invocations); `reviewer` is a per-slice field, because a reviewer is chosen per
request; and a markdown call site adopts the shared renderer by citing
`interactive-selection.md`'s `## Option Rendering Helper` section by name rather than routing
through `scripts/lib/option-render.jq`, which a markdown file has no engine to call into.

The report's fifth item is a flagged gap it deliberately declined to decide: the `## Threshold
Guidelines` triage gate is built for inclusion-selection and produces a nonsensical "Select all N
reviewers" option for a pick-exactly-one. This plan resolves it in Phase 1 (see `## Decisions`).

### Prior Plan Reference

No prior plan. `specs/725_slice_reviewer_selection/plans/` was empty at authoring time.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no roadmap flag was set, so no roadmap
consultation was performed and no roadmap phases are added.

### Premise Re-Validation

The dispatch flagged three description lines for re-validation. All three were checked against
live source-store state at authoring time; results stated explicitly, including where the result
only confirms the description unchanged.

| Claimed | Result |
|---|---|
| STEP 7's create call never requests a review | CONFIRMED unchanged. `commands/slice.md`'s two create lines (GitHub `gh pr create`, GitLab `glab mr create`) carry base/head/title/body only; `grep -i reviewer` over the whole source store returns no match in `slice.md` except the `**Extension point**` sentence itself. |
| There is no reviewer field in the series-document schema | CONFIRMED unchanged. `scripts/slice-series.sh`'s schema header documents `request_url`, `open_deferred`, `open_deferred_at` and no reviewer field; no reviewer token appears anywhere in the script. |
| A failed reviewer attach must not leave the series document inconsistent with the forge | CONFIRMED as achievable with the existing idiom, not a new pattern. STEP 7's Open and Retarget actions already both record on success only and leave the document untouched on failure; the attach is a third application of that same shape. |
| The coordination note's "sixth" AskUserQuestion surface | NOT CARRIED. The description's count is approximate framing; the research report counted at least six distinct surfaces and listed seven, and a literal token grep over `slice.md` returns six matching lines because several surfaces are described without the token. No phase below depends on any count of existing surfaces, so none is asserted. |
| The sf1-engine observations (collaborators returned one login, org members empty, the active contributor visible only via PR/commit authorship) | NOT RE-DERIVED, and deliberately so: they are facts about an external repository this dispatch cannot query without credentials and network access to it. They are the motivation for the three-source union, not a load-bearing input to it — the design requires the union and free entry regardless of what any one repository's endpoints return, so a stale observation cannot make the design wrong. |

### Recorded Verification Baseline

Measured at plan time against the task's starting commit `753f0ff4c`, so the implementer compares
against numbers this plan committed to:

| Gate | Result at `753f0ff4c` |
|---|---|
| `bash agent-system/extensions/core/scripts/tests/test-slice-series.sh` | GREEN — 102 passed, 0 failed |
| `bash agent-system/extensions/core/scripts/tests/test-lint-option-rendering.sh` | GREEN — 12 passed, 0 failed |
| `bash .claude/scripts/verify-touched.sh <interactive-selection.md> <index-entries.json>` | NOT GREEN — 99 passed, 2 failed (2 NEW) of 101 suites. Failing: `test-issue-record.sh` and `test-stall-reprompt-wiring.sh`. |
| `bash agent-system/extensions/core/scripts/lint/lint-option-rendering.sh <commands/slice.md>` | GREEN — 0 violations (slice.md is already compliant, so adding it to the lint's default corpus in Phase 5 pins a clean file) |

The two failures were each re-run standalone to distinguish a real red from shared-tree
contention: `test-stall-reprompt-wiring.sh` passes 20/20 on its own (transient contention from
concurrent dispatches on this working tree), while `test-issue-record.sh` fails reproducibly
29/2 on cases `(w)` and `(y)`, which concern a mistyped `--session-id` flag and are unrelated to
this task's edit scope. Phases whose verification names only the two green suites therefore use
absolute criteria; Phases 1 and 6, whose declared file set includes an unmapped path and so
escalates to a whole-battery sweep, use baseline-relative criteria against the two names above.

## Goals & Non-Goals

**Goals**:
- A per-slice reviewer-offering question at STEP 6's named extension point, with candidates
  assembled live from the collaborators/members endpoint, recent request authors, and recent
  commit authorship on the target, the invoking user excluded and free entry always reachable.
- A reviewer attach as a new sub-step of STEP 7's Open action on both forges, degrading to a
  printed typed line and never endangering an open that already succeeded.
- A new optional `reviewer` field on `slices[]`, written only on attach success, surviving into a
  later invocation's status report.
- A single-pick selection shape documented once in `context/standards/interactive-selection.md`,
  within the real four-option ceiling, citing the existing shared option renderer.
- Mechanical enforcement that `commands/slice.md` stays renderer-compliant, by adding it to
  `lint-option-rendering.sh`'s default corpus.

**Non-Goals**:
- Any new `slice-series.sh` subcommand. The field rides inside the existing per-slice object; no
  `reviewer`-specific read/write primitive is added.
- Any code change to `slice-series.sh`. Its `build` and `defer` writes are already surgical
  per-field jq merges (`.slices |= map(if .id == $id then .commit = $commit | ... )`), confirmed
  at authoring time, so an added field survives a rebuild and a defer untouched. Only the schema
  header comment changes.
- Revising a reviewer after the attach, or a reviewer-change offer in a later invocation. The
  field is written once, on attach success, exactly as `request_url` is.
- Multiple reviewers per request. The pick is one reviewer; the forge's own UI remains the route
  for adding more.
- Updating `specs/580_interactive_selection_option_ceiling/records/consumer-handoff.md`. That
  record is a historical enumeration of over-ceiling defects in other files, not a registry a new
  consumer joins.
- Changing `slice.md`'s `allowed-tools` frontmatter. The existing `Bash(gh:*)`, `Bash(glab:*)`,
  `Bash(git:*)` grants already cover every call below, and the suite statically asserts that line
  names neither Agent nor Skill.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A commit author resolves to a name/email with no forge login, which `--add-reviewer`/`--reviewer` cannot take | M | H | Source the commit bucket from the forge's own commits endpoint (which carries a login field) rather than `git log`, and drop any candidate whose login does not resolve rather than offering an unusable name. Free entry remains the route for a person no source resolves. Phase 3 carries this as an explicit implementation-time confirmation step. |
| `glab api`'s flag surface and response shapes may not mirror `gh api` (e.g. no `--jq`) | M | M | Phase 3 confirms each GitLab invocation's actual output shape before the command text is finalized, and pipes through `jq` where `--jq` is unsupported. A source whose shape cannot be confirmed contributes no candidates rather than a guessed parse, and the degrade path below covers the resulting empty set. |
| Every source returns empty or the CLI is unauthenticated, leaving no candidate to offer | L | M | The command prints that no candidate set could be assembled and proceeds to STEP 7 unchanged; the zero-candidate question shape in Phase 1's new subsection keeps the operator's free-entry route open without authoring a free-entry option. |
| An attach failure leaves the series document inconsistent with the forge, or is read as an open failure | H | L | Record `reviewer` on attach success only; on any failure print the CLI error verbatim plus the exact typed line and leave the field unset. Phase 4's verification asserts the open's own success reporting is unchanged. |
| A new forge line in `slice.md`, or a CLI name in `slice-series.sh`'s header, trips the existing static assertions in `test-slice-series.sh` | M | M | Measured at authoring time: the create-line assertion greps only `gh pr create`/`glab mr create` (the attach is a `gh pr edit`/`glab mr update` line, unmatched), the inline-body assertion greps `--body "`/`--description "` (unused by the attach), and the script's forbidden-invocation grep excludes lines beginning `#`. Phase 2 keeps every added schema line a leading-`#` comment; Phases 3-4 re-run the suite. |
| Phase 1's narrowed check escalates to a near-full battery, inheriting a pre-existing unrelated red | L | H | The `## Recorded Verification Baseline` above names the two failing suites and the starting commit; Phase 1's and Phase 6's criteria are baseline-relative against them. |

## Decisions

- **The single-pick shape is new, not a reuse of the triage gate.** The `## Threshold
  Guidelines` `>4` verdict is an inclusion-selection mechanism ("which subset of N"), and its
  "Select all N items" arm is meaningless for choosing one person. Rather than bend it or
  hand-roll a shape at the call site, Phase 1 adds a named subsection to
  `interactive-selection.md` defining single-pick-from-an-open-ended-set once, and `slice.md`
  cites it. This follows that document's own rule that the model is stated once, there, and must
  not be re-derived at a consumer.
- **Free entry is never an authored option.** `## AskUserQuestion Schema` states the tool supplies
  its own "Other" option automatically and an authored list MUST NOT add one. The dispatch's
  requirement that free entry always be available is therefore satisfied by the tool itself; the
  plan spends the four authored slots on ranked candidates plus a decline option, and the question
  text names free entry as the route for anyone not listed. Authoring a fifth, free-entry option
  would violate the schema.
- **Overflow is stated, never selectable.** With more candidates than authored slots, the count
  appears in the question text ("3 of 9 shown, most-corroborated first"), not as an option — the
  ceiling is load-bearing, and a "more..." option would consume a slot while answering nothing.
- **Corroboration is the ranking signal.** A candidate attested by more than one source outranks a
  single-source candidate, with recency as the tie-break. This is the mechanical form of the
  dispatch's own sf1-engine observation that the actually-active contributor appeared in the PR
  and commit buckets but not the collaborators bucket.
- **The candidate union is assembled once per invocation, and the question is asked per slice.**
  Assembly costs several forge round-trips, while the choice is genuinely per request, so the set
  is built once before the first question and reused for every slice that round.
- **`reviewer` is recorded only on attach success.** An attach is the only evidence the forge
  agrees; recording the operator's choice before the call would leave the document asserting a
  reviewer the forge never received, which is precisely the inconsistency the dispatch forbids.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1 |
| 3 | 4 | 2, 3 |
| 4 | 5 | 3, 4 |
| 5 | 6 | 1, 2, 3, 4, 5 |

Phases within the same wave can execute in parallel.

### Phase 1: Document the Single-Pick Selection Shape [COMPLETED]

**Goal**: `context/standards/interactive-selection.md` defines, once, how a pick-exactly-one
question over an open-ended externally-sourced candidate set is shaped within the real four-option
ceiling, so the reviewer question in Phase 3 cites it instead of inventing a shape inline.

**Tasks**:
- [x] Add `### Single-Pick From an Open-Ended Candidate Set` under `## Threshold Guidelines`,
      placed after `### Threshold Implementation` and before `## Selection Patterns`. *(completed)*
- [x] State why the `### The >4 Verdict` triage gate does not apply: it is an inclusion-selection
      mechanism, and its "Select all N items" arm is meaningless when exactly one item is chosen.
      *(completed)*
- [x] Define the shape: ONE single-select question; at most 3 authored candidate options, ranked;
      plus exactly one authored decline option — filling the four-option ceiling exactly.
      *(completed)*
- [x] State that free entry is NOT authored, cross-referencing `## AskUserQuestion Schema`'s
      existing rule that the tool supplies its own "Other" option and an authored list must not add
      one; the question text names free entry as the route for a candidate not listed.
      *(completed)*
- [x] State that overflow is reported as a count in the question or description text, never as a
      selectable option, and give the count's wording shape. *(completed)*
- [x] Define the ranking rule: most-corroborated first (attested by more than one source outranks
      a single-source candidate), recency as tie-break. *(completed)*
- [x] Define the zero-candidate case: with no candidate at all, the question still needs the
      schema's two-option minimum, so it carries exactly two authored options (decline, and stop
      for a by-hand attach) and relies on the tool's own free entry for a typed value.
      *(completed)*
- [x] State that rendering follows `## Option Rendering Helper` by citation — a short source tag in
      each description, word-boundary truncation at that section's named width — and restate no
      width or vocabulary literal inline. *(completed)*
- [x] Declare `index-entries.json`'s coupled `line_count` for this file as moved by this edit; its
      regeneration is scheduled in Phase 6. *(completed: updated 473 -> 520 directly since the
      new subsection's size was already known)*

**Timing**: 45 minutes

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: one new `###` subsection in one file, estimated at 30-45 added lines, plus
one `line_count` field in `index-entries.json` (currently 473 for
`standards/interactive-selection.md`, matching the file's live 473 lines, measured at authoring
time). Confirm at implementation time with `wc -l` on the edited file against that entry; the
added-line estimate is a hypothesis, and a subsection that needs more lines to state the shape
clearly is not a defect.

**Tier Justification**: Covered by `bash .claude/scripts/verify-touched.sh
agent-system/extensions/core/context/standards/interactive-selection.md
agent-system/extensions/core/index-entries.json`, whose selector output for this phase's declared
set names `test-context-reachability.sh`, `test-deploy-orphans.sh`,
`test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`,
`test-manifest-scripts-sync.sh` and `test-roadmap-command-registration.sh`.

**Files to modify**:
- `agent-system/extensions/core/context/standards/interactive-selection.md` - adds the new
  single-pick subsection under the Threshold Guidelines section
- `agent-system/extensions/core/index-entries.json` - coupled generated surface; the
  interactive-selection entry carries a line_count the edit above moves (exists today at 473; if
  the entry is absent at implementation time, note it and let Phase 6's regeneration create it
  rather than hand-authoring one)

**Verification**:
- The new subsection exists, states the four-option budget as 3 candidates plus 1 decline, and
  contains no authored free-entry option.
- The subsection restates no truncation width or severity literal inline (it cites
  `## Option Rendering Helper` by name instead).
- `bash .claude/scripts/verify-touched.sh
  agent-system/extensions/core/context/standards/interactive-selection.md
  agent-system/extensions/core/index-entries.json` reports no NEW failing suite beyond the
  recorded baseline of 2 at starting commit `753f0ff4c` (`test-issue-record.sh`,
  `test-stall-reprompt-wiring.sh`). This declared set includes an unmapped path, so the run is a
  whole-battery sweep rather than a narrow one; a failure naming either baseline suite is
  pre-existing, and `test-stall-reprompt-wiring.sh` specifically should be re-run standalone
  before being read as a red at all.

---

### Phase 2: Add `reviewer` to the Series-Document Schema [COMPLETED]

**Goal**: `scripts/slice-series.sh`'s schema header documents an optional per-slice `reviewer`
field beside `request_url`, with no code change, so STEP 7 has a documented place to record the
attached login.

**Tasks**:
- [x] In the `THE SERIES-DOCUMENT SCHEMA` header block, add a `reviewer` entry to the `slices`
      object immediately after `request_url`, wording mirroring that field: a string, optional,
      the attached reviewer's login once requested. *(completed)*
- [x] State in that entry that it is written only by the command's own forge step, on attach
      success, and is never read or written by `check`/`build`/`status`/`next`/`abandon`/`defer`.
      *(completed)*
- [x] Keep every added line a leading-`#` comment line, and name no bare `gh pr`/`glab mr`
      invocation in it — the suite's forbidden-invocation grep over this script excludes
      `^#`-leading lines, so the comment is safe, but naming a CLI invocation buys a needless
      dependency on that exclusion. *(completed)*
- [x] Make no code change: confirm (by reading the two write sites) that `build`'s
      `.slices |= map(if .id == $id then .commit = $commit | ... )` and `defer`'s own
      `.slices |= map(...)` are per-field merges, so a `reviewer` field survives both; and that
      `check` validates required fields and relations without a closed key set, so an extra field
      is tolerated. *(completed: confirmed both write sites are per-field jq merges at lines 913,
      1211, 1218; spot-checked check tolerates the extra field via a throwaway stdin document)*

**Timing**: 25 minutes

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Tier Justification**: Covered by `bash .claude/scripts/verify-touched.sh
agent-system/extensions/core/scripts/slice-series.sh`, whose selector output for this phase's
declared set names `test-slice-greenness.sh` and `test-slice-series.sh`.

**Files to modify**:
- `agent-system/extensions/core/scripts/slice-series.sh` - schema header comment only: adds the
  new reviewer field entry to the slices object

**Verification**:
- `git diff` on this file shows only `#`-leading comment lines changed; no executable line moved.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/slice-series.sh`
  passes, with `test-slice-series.sh` green at its recorded baseline of 102 passed / 0 failed
  (measured at `753f0ff4c`) — including its static re-assertion that this script contains no
  push/checkout/switch/merge/rebase/replay/gh/glab invocation.
- A document carrying a `reviewer` field still passes `slice-series.sh check` (spot-check against
  a throwaway candidate document, which `check` accepts as a positional path or on stdin).

---

### Phase 3: Build the Reviewer Question at STEP 6's Extension Point [COMPLETED]

**Goal**: `commands/slice.md` assembles the candidate union once per invocation and asks a
per-slice reviewer question at the point STEP 6 already names, carrying the answer forward to
STEP 7.

**Tasks**:
- [x] Confirm, before writing any command text, the actual output shape of each intended
      invocation on the forge CLI available here (`gh` and `glab` are both installed): the
      invoking user's own login; the collaborators/members list; recent request authors on the
      derived base or target; and recent commit authorship on the target, taken from the forge's
      own commits endpoint (which carries a login field) rather than `git log` (which yields a
      name and email with no guaranteed login). Where a GitLab invocation does not mirror its
      GitHub counterpart's flag surface, pipe through `jq` instead of assuming `--jq`.
      *(completed: confirmed live against this repo's own GitHub remote and public GitLab
      projects; found GitLab's commits endpoint carries no username at all, not just a
      flag-surface mismatch — resolved via public_email cross-match, recorded in the command
      text)*
- [x] Record, in the command text itself, the rule that a candidate whose login does not resolve
      is dropped rather than offered: the attach call takes a login, and an unusable name offered
      as an option produces a failure the operator cannot act on. *(completed)*
- [x] Add the assembly block to STEP 6, run ONCE per invocation before the first slice's question:
      union the three sources, de-duplicate, exclude the invoking user's own login, and rank by
      corroboration then recency, per Phase 1's new subsection. *(completed)*
- [x] Replace STEP 6's `**Extension point**` sentence with the question itself, keeping it exactly
      where that sentence sat: after the per-slice body gate's own approval (including the
      revise-replace arm's second approve) and before STEP 7's forge call. *(completed)*
- [x] Author the question per Phase 1's subsection: single-select, at most 3 ranked candidates plus
      one decline option, a per-candidate source tag in the description, the overflow count in the
      question text, no authored free-entry option, and the whole candidate set printed in full
      before the question so the operator sees everything the four slots cannot show.
      *(completed)*
- [x] Cite `context/standards/interactive-selection.md`'s `## Option Rendering Helper` and the new
      single-pick subsection by name; restate no width or vocabulary literal inline. *(completed)*
- [x] Add the degrade path: if the forge CLI is unavailable or unauthenticated, or every source
      fails or returns empty after exclusion, print one line stating no candidate set could be
      assembled and that a reviewer can be attached by hand, then proceed to STEP 7 unchanged —
      the question is skipped, never retried, and nothing fails. *(completed)*
- [x] State that the chosen login (or an explicit "none") is carried into STEP 7's Open action as a
      named parameter of that slice's open. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: one file, one new assembly block plus one new question block, with the
`**Extension point**` sentence replaced rather than retained. The claim that `slice.md` is 704
lines and that the extension-point sentence is its only reviewer mention is carried from the
research report at `specs/725_slice_reviewer_selection/reports/01_slice-reviewer-selection.md` and
was re-derived at plan-authoring time; re-confirm with a `grep -n "Extension point" ` before
editing, since concurrent work on this file would move it.

**Tier Justification**: Covered by `bash .claude/scripts/verify-touched.sh
agent-system/extensions/core/commands/slice.md`, whose selector output for this phase's declared
set names `test-slice-series.sh`.

**Files to modify**:
- `agent-system/extensions/core/commands/slice.md` - STEP 6: the candidate-assembly block and the
  reviewer question, replacing the `**Extension point**` sentence in place

**Verification**:
- `grep -n "Extension point" ` on the file returns nothing: the placeholder sentence is gone, not
  left beside the thing it promised.
- The authored option list in the new question block carries at most 4 `"label":` entries and no
  free-entry or "Other" option.
- `bash agent-system/extensions/core/scripts/lint/lint-option-rendering.sh
  agent-system/extensions/core/commands/slice.md` exits 0 with 0 violations (it does today;
  measured at `753f0ff4c`).
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/commands/slice.md` passes,
  with `test-slice-series.sh` green at its recorded baseline of 102 passed / 0 failed — including
  its static assertions that every forge create line still references the body via `--body-file`
  or `$(cat ...)`, that no inline `--body`/`--description` literal appears, and that the
  `allowed-tools` line names neither Agent nor Skill.

---

### Phase 4: Attach the Reviewer in STEP 7 and Record It [COMPLETED]

**Goal**: STEP 7's Open action attaches the chosen reviewer after the create call succeeds, records
`reviewer` on attach success, and degrades without endangering the open on any failure.

**Tasks**:
- [x] Add a reviewer-attach sub-step to STEP 7's Open action, after the existing success handling
      that records `request_url` and sets `state` to `open`, and only when a reviewer was chosen:
      `gh pr edit <request_url> --add-reviewer <login>` on GitHub,
      `glab mr update <request_url> --reviewer <login>` on GitLab — using the same
      already-recorded `request_url` the Retarget action addresses the request by, and the same
      platform detection point 1 already performs. *(completed: GitLab form written as
      `--reviewer "+<login>"` — a bare login replaces existing reviewers rather than adding,
      confirmed in Phase 3)*
- [x] On success: record the login as that slice's `reviewer` in the series document, and print one
      line naming who was requested. *(completed)*
- [x] On failure — any non-zero exit, including an unavailable or unauthenticated CLI: print the
      CLI's error verbatim, print the exact typed attach line for the operator to run by hand,
      leave `reviewer` unset for that slice, and state explicitly that the request stays open and
      the open is not reported as failed or rolled back. *(completed)*
- [x] Update STEP 7's closing invariant sentence so it stays accurate: it currently states the step
      covers both of its forge actions, open and retarget; the reviewer attach is a third forge
      call, inside the open action. *(completed)*
- [x] Verify no added line introduces a `--body`/`--description` literal or a new
      `gh pr create`/`glab mr create` line, both of which the suite asserts over this file.
      *(completed)*

**Timing**: 1 hour

**Depends on**: 2, 3

**Verification Tier**: local

**Commit Mode**: per-substep

**Tier Justification**: Covered by `bash .claude/scripts/verify-touched.sh
agent-system/extensions/core/commands/slice.md`, whose selector output for this phase's declared
set names `test-slice-series.sh`.

**Files to modify**:
- `agent-system/extensions/core/commands/slice.md` - STEP 7: the reviewer-attach sub-step inside
  the Open action, its success/failure handling, and the step's closing invariant sentence

**Verification**:
- The attach appears only inside STEP 7, and `grep -nE 'gh pr |glab mr ' ` over the file shows no
  forge invocation outside that step.
- The failure arm states, in the file, that the open is not rolled back and `reviewer` is left
  unset — the inconsistency the task exists to prevent is addressed in the text itself, not only
  in this plan.
- STEP 7's closing invariant sentence names the reviewer attach.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/commands/slice.md` passes,
  with `test-slice-series.sh` green at its recorded baseline of 102 passed / 0 failed, including
  the three static assertions over this file named in Phase 3.

---

### Phase 5: Pin slice.md in the Option-Rendering Lint Corpus [COMPLETED]

**Goal**: `commands/slice.md` becomes an enumerated member of `lint-option-rendering.sh`'s default
scan corpus, so its new question stays renderer-compliant mechanically rather than by convention.

**Tasks**:
- [x] Add `$CORE_EXT/commands/slice.md` to the `DEFAULT_FILES` array in
      `scripts/lint/lint-option-rendering.sh`. *(completed)*
- [x] Update the three places in that script that state the corpus size or membership in prose: the
      `SCAN CORPUS` header block's "SIX enumerated files" wording and its parenthetical list of
      adopting sites, and the `DEFAULT_FILES` array's own preceding comment. *(completed: also
      corrected two further size-prose sites the `grep -niE 'six|DEFAULT_FILES|corpus'` re-run
      surfaced beyond the three named here — the usage-comment line and the summary echo line —
      both stale "six" references that would otherwise have survived)*
- [x] Update `scripts/tests/test-lint-option-rendering.sh`'s Case 7 comment and its `common_test_info`
      line, both of which name the default corpus by size. *(completed)*
- [x] Do not widen the default to a directory walk: the script's own header records that a walk and
      each wider notch were measured and each cried wolf on out-of-scope code. The addition is one
      enumerated entry. *(completed: confirmed — one array entry added, no walk logic touched)*

**Timing**: 30 minutes

**Depends on**: 3, 4

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: four prose/array sites in the lint script and two in its test name the corpus
by size or membership, located by `grep -niE 'six|DEFAULT_FILES|corpus'` over both files at
authoring time. Re-run that grep at implementation time and correct every hit rather than trusting
this count; a stale "six" left in either file is exactly the drift this phase exists to prevent.

**Tier Justification**: Covered by `bash .claude/scripts/verify-touched.sh
agent-system/extensions/core/scripts/lint/lint-option-rendering.sh
agent-system/extensions/core/scripts/tests/test-lint-option-rendering.sh`, whose selector output
for this phase's declared set names `test-lint-option-rendering.sh`.

**Files to modify**:
- `agent-system/extensions/core/scripts/lint/lint-option-rendering.sh` - the DEFAULT_FILES array
  gains the slice command file; the corpus-size prose is corrected
- `agent-system/extensions/core/scripts/tests/test-lint-option-rendering.sh` - the two
  default-corpus comment/info lines naming the corpus by size

**Verification**:
- `bash agent-system/extensions/core/scripts/lint/lint-option-rendering.sh` with no argument
  reports one more file checked than before and exits 0.
- `grep -niE '\bsix\b' ` over both files returns no stale corpus-size claim.
- `bash .claude/scripts/verify-touched.sh
  agent-system/extensions/core/scripts/lint/lint-option-rendering.sh
  agent-system/extensions/core/scripts/tests/test-lint-option-rendering.sh` passes, with
  `test-lint-option-rendering.sh` green at its recorded baseline of 12 passed / 0 failed (measured
  at `753f0ff4c`).

---

### Phase 6: Redeploy, Reconcile the Coupled Index, and Close [COMPLETED WITH EXCLUSIONS]

**Goal**: the source-store edits take effect in the deployed tree, the coupled `line_count` is
reconciled, and the task's own touched paths are verified with the complete gate set explicitly
deferred to the orchestration close.

**Tasks**:
- [x] Run the redeploy under the bounded-wait idiom:
      `timeout 540 bash .claude/scripts/deploy-headless.sh` with a Bash tool timeout of 600000ms,
      per `context/patterns/external-process-wait.md` Rule 1. *(completed: deploy landed both
      times it was run; see Reasoned Exclusions below for the fast-gate verdict)*
- [x] Confirm the deployed tree carries the new content: `.claude/commands/slice.md`,
      `.claude/scripts/slice-series.sh`, `.claude/context/standards/interactive-selection.md`, and
      `.claude/scripts/lint/lint-option-rendering.sh`. *(completed: grep-confirmed new content in
      all four, plus the lint script's DEFAULT_FILES array now carries commands/slice.md twice
      over — the array entry and the SCAN CORPUS prose)*
- [x] Confirm the coupled surface is reconciled: `index-entries.json`'s
      `standards/interactive-selection.md` `line_count` matches the edited file's `wc -l`. The
      deploy auto-repairs this as a side effect of regeneration; if it has not, correct the entry
      directly and re-run the deploy. *(completed: 520 == 520, already correct from Phase 1's
      direct edit, no re-run needed)*
- [x] Run the scoped touched-path check over this task's own touched paths:
      `bash .claude/scripts/verify-touched.sh` with every source-store path from Phases 1-5 passed
      as explicit arguments (never the no-argument form, whose default derivation would sweep in
      concurrent siblings' edits on this shared tree). *(completed: 100 passed, 1 failed
      (test-issue-record.sh, baseline), test-stall-reprompt-wiring.sh clean; test-slice-series.sh
      and test-lint-option-rendering.sh both green against the now-deployed real content)*
- [x] Record in this phase's verification notes that the complete gate set is deferred to the
      orchestration close (the once-per-invocation batch gate stage), not independently run here.
      *(completed — see Verification notes below)*

**Timing**: 45 minutes

**Depends on**: 1, 2, 3, 4, 5

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: the redeploy regenerates the whole deployed tree, so this phase's real claim
is over that tree rather than an enumerable file list — declared as the reserved
`` `__WHOLE_TREE__` `` sentinel below alongside the one real file it also reconciles.

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration via `deploy-headless.sh`
- `agent-system/extensions/core/index-entries.json` - the coupled line_count for the
  interactive-selection entry, reconciled by the deploy (declared in Phase 1, which moved it;
  regenerated here)

**Verification**:
- `deploy-headless.sh` exits 0 within the bounded wait, and the four deployed files above carry the
  new content.
- `index-entries.json`'s `standards/interactive-selection.md` `line_count` equals the edited file's
  `wc -l`.
- `bash .claude/scripts/verify-touched.sh <every touched source-store path>` reports no NEW failing
  suite beyond the recorded baseline of 2 at starting commit `753f0ff4c` (`test-issue-record.sh`,
  `test-stall-reprompt-wiring.sh`), with `test-slice-series.sh` (baseline 102/0) and
  `test-lint-option-rendering.sh` (baseline 12/0) both green. This touched set includes an unmapped
  path, so the run is a whole-battery sweep; a failure naming either baseline suite is pre-existing,
  and `test-stall-reprompt-wiring.sh` is re-run standalone before being read as a red.
- Under `/orchestrate`, the complete gate set is deferred to the orchestration close and recorded
  as deferred in this phase's notes. In a standalone, non-orchestrated run with no such close, run
  `bash .claude/scripts/verify-deploy.sh` directly instead.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| `deploy-headless.sh`'s own fast-gate verification (gate 24, `lint-dead-command-recommendations.sh`) reporting a non-zero deploy exit | A reproducible, pre-existing, batch-wide load-contention timeout named in advance by this orchestration cycle's own cross-task note as recurring across every task in this concurrent batch and unrelated to any task's content; separately, this gate's standalone run also surfaces pre-existing content violations in 29 other files, none of which this task touched | `deploy-headless.sh` run twice, both times landing the tree (`RESULT=landed_verify_red`) with an identical `[CONTENTION] gate24: entry load N.NN, kill-time load N.NN (>= 2.0) at timeout-kill` line (run 1: 7.44/4.96; run 2: 8.36/6.02) and every other of the 42 fast-gate checks passing; a standalone 60s-bounded run of `lint-dead-command-recommendations.sh --verbose` completed in 37s reporting 98 violations across 29 files, and `grep -i VIOLATION` restricted to this task's 6 touched source-store paths (`interactive-selection.md`, `index-entries.json`, `slice-series.sh`, `slice.md`, `lint-option-rendering.sh`, `test-lint-option-rendering.sh`) returned none |

## Testing & Validation

- [x] `bash agent-system/extensions/core/scripts/tests/test-slice-series.sh` — green, 102 passed /
      0 failed, including all four static assertions over `commands/slice.md` and
      `slice-series.sh`. *(verified post-redeploy against the deployed, real edited content)*
- [x] `bash agent-system/extensions/core/scripts/tests/test-lint-option-rendering.sh` — green, 12
      passed / 0 failed, with the default corpus now one file larger. *(verified post-redeploy;
      corpus confirmed 7 files via direct source-store invocation)*
- [x] `bash agent-system/extensions/core/scripts/lint/lint-option-rendering.sh` (no argument) — 0
      violations across the widened corpus. *(7 files checked, 0 violations)*
- [x] A series document carrying a `reviewer` field passes `slice-series.sh check`, and a
      `build --only <id>` re-derive plus a `defer`/`defer --clear` round-trip leave the field
      intact. *(verified empirically against the deployed slice-series.sh in a throwaway
      `REPO_ROOT`-overridden fixture repo: check OK, build preserved `reviewer="octocat"`,
      defer and defer --clear both left it untouched)*
- [x] The reviewer question's authored option list never exceeds 4 entries and contains no
      free-entry option. *(verified: every JSON question block in the file has at most 4
      `"label":` entries; no block carries an authored "Other"/free-entry label)*
- [x] `deploy-headless.sh` exits 0 and the deployed tree reflects every source-store edit.
      *(deploy landed both runs but each hit the pre-existing, batch-wide gate-24 contention
      noted in Phase 6's Reasoned Exclusions — out of this task's territory, not a new
      regression; deployed-tree content independently confirmed current via direct grep)*

## Artifacts & Outputs

- `agent-system/extensions/core/context/standards/interactive-selection.md` — new single-pick
  subsection
- `agent-system/extensions/core/scripts/slice-series.sh` — schema header documents `reviewer`
- `agent-system/extensions/core/commands/slice.md` — STEP 6 candidate assembly and reviewer
  question; STEP 7 reviewer attach and record
- `agent-system/extensions/core/scripts/lint/lint-option-rendering.sh` — `slice.md` added to the
  default corpus
- `agent-system/extensions/core/scripts/tests/test-lint-option-rendering.sh` — corpus-size prose
  corrected
- `agent-system/extensions/core/index-entries.json` — reconciled `line_count`
- The regenerated `.claude/` deploy tree (disposable; not committed)

## Rollback/Contingency

Every edit is confined to six source-store files, all committed per green sub-step, so reverting is
`git revert` of this task's own commits followed by one redeploy — no state migration and no forge
side effects, since nothing in Phases 1-5 calls a forge CLI.

If the working tree must be rolled back before a commit, take a durable checkpoint first with
`bash .claude/scripts/git-snapshot.sh --no-revert` rather than the default reverting form; for a
genuine rollback, follow `context/contracts/recovery.md`'s rollback rung for the exact invocation
shape, including its out-of-scope override flag.

Per-phase contingencies: if Phase 3's implementation-time confirmation finds a forge CLI whose
output shape cannot be parsed as specified, that source contributes no candidates and the remaining
sources plus free entry carry the feature — the phase is not blocked on a third bucket. If Phase 5
finds `slice.md` newly violating the lint once its question is written, fix the question's rendering
rather than excluding the file from the corpus.
