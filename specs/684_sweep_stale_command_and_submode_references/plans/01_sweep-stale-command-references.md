# Implementation Plan: Task #684

- **Task**: 684 - Sweep stale command and sub-mode references
- **Status**: [IMPLEMENTING]
- **Effort**: 9 hours
- **Dependencies**: None blocking. A sibling record (deleting the memory extension) is ordered
  AFTER this one; nothing here pre-empts it.
- **Research Inputs**: specs/684_sweep_stale_command_and_submode_references/reports/01_sweep-stale-command-references.md
- **Artifacts**: plans/01_sweep-stale-command-references.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Extend `lint-dead-command-recommendations.sh` from command-name validation to flag-level
validation, widen its matched shape from the `Next:`/`Run` recommendation line to any backticked
command reference (and its scanned file types from `*.md`/`*.json` to include `*.sh`), then retire
every confirmed stale occurrence the widened lint surfaces. The durable half of the work is the
lint: the flag-versus-mention discrimination, the duplicate-basename verdict, and the
historical-mention rule guard every future sub-mode migration independently of whichever command
happens to be stale today. Definition of done: the lint reports zero findings over the full
extensions corpus, three fixtures pin the false-pass trap / run-time enumeration / false-positive
properties, no `/distill --meta` occurrence remains under `agent-system/**`, and the deployed tree
is regenerated.

### Research Integration

The research report's four design rulings (Q1 three-convention flag derivation, Q2 any-may-accept
plus one structural finding, Q3 no new severity tier, Q4 negative-context historical filter) are
adopted as written and carried into Phases 1, 2 and 6. Its two scope findings — that the lint's
file-type scope (`*.md`/`*.json` only) is a second, independent axis from the matched-shape
widening, and that M2 is broader than the dispatch's own evidence list — are adopted and drive the
Phase 2 / Phase 4 split.

Two of its conclusions are **narrowed by measurement taken during this planning pass** (see
Carried-Figure Discipline below): the volume and taxonomy of false positives a widened shape
produces, and the adjudication of `/literature --search`.

### Carried-Figure Discipline

Every figure in the dispatch description and the research report was re-derived live against the
source store (`agent-system/extensions/`, resolved via `.claude-extensions.json`). Results stated
explicitly, including the confirmations:

| Figure | Source claim | Live result |
|---|---|---|
| `/distill --meta` occurrences | 7 across 4 files | **Confirmed exactly** — 7 occurrences, 4 files, at `orchestrate-batch-results-template.md:351,356`, `conclusion-stage.md:335,365,505`, `events-format.md:121`, `books-revise-submode.md:24` |
| Non-README `*/commands/*.md` files | 52 | **Confirmed** — 52 |
| `sheet.md` duplicate basename | exactly 2 files | **Confirmed** — `founder/commands/sheet.md`, `filetypes/commands/sheet.md` |
| `lint-dead-command-recommendations.sh` size | 332 lines | **Confirmed** — 332 |
| `lint_corpus_scan_collect_files` call site | single, `'*.md' '*.json'` only | **Confirmed** — one call site, `*.sh` never included |
| `/zotero --setup` sites | 4 (chunk, attach-chunks x2, write) | **Understated** — 8 occurrences across 6 files; 4 more live in `literature/scripts/deprecated/` (`deprecated/README.md:29`, `deprecated/zotero-index-add.sh:26,67`, `deprecated/zotero-index-remove.sh:63`) |
| `/errors --fix N` sites | 3 | **Confirmed** — `wezterm-task-number.sh:12,65`, `wezterm-integration.md:90` |
| `/literature --search` / `--scan` | 6 stale sites, fix by rewriting to bare `/literature "query"` | **Count understated and verdict narrowed** — 9 occurrences incl. `literature/index-entries.json:745`; and `--search` names a **live skill mode**, not a dead one (see Decisions) |
| M4 triad, tightened count | 28 / 31 / 28 | **Not reproduced as stated; irrelevant to the chosen shape** — under the actually-proposed backticked-reference shape the counts are `/implement` 17, `/plan` 16, `/research` 13 (46 total), not 28/31/28, which came from a bare-prose pattern the widened shape does not use |
| M5 false-positive set | `/tmp`, `/proc`, `/dev`, `/ide`, `/help` | **Confirmed present, but radically incomplete as a basis for the widened shape** — see the measurement below |

**The decisive new measurement.** A naive "any backticked `/cmd`" widening over `*.md`/`*.json`/`*.sh`
yields **213 candidate occurrences naming an undefined command**, of which the overwhelming
majority are false positives in classes M5 never enumerated: API/URL path segments (`/v1/...` x22,
`/children`, `/extract`, `/ingest-kos`, `/pull`), repository paths (`/specs` x8, `/src`), GitHub
org segments (`/withastro`, `/microsoft`, `/tailwindlabs`), and prose fragments (`/the`, `/a`,
`/case`). Requiring the backticked span to begin at the opening backtick and contain no second `/`
narrows this to **114**, still with an open-ended tail: `/children` and `/search` (Zotero HTTP
endpoints), `/ingest-kos` and `/extract` (Sapience endpoints), `/command` and `/something`
(generic doc placeholders), `/voice`, `/talk`, `/reconcile`, `/recall`, `/critique`, `/migrate`,
`/review-pr`, `/CHECKPOINT`, `/loop-guard`, `/compare-and-swap`.

Two consequences, both load-bearing for this plan and neither visible in the research report:

1. **A fixed exclusion list cannot close this class.** The false positives are generated by
   open-ended vocabularies (any HTTP endpoint, any GitHub org, any backticked placeholder), so
   M5's five-entry list plus the research report's proposed 25-builtin + 17-path-prefix lists are
   necessary but nowhere near sufficient. The narrowing must be **structural** — a predicate on
   the shape of the span and its surrounding context — with the fixed lists as a supplement, not
   the mechanism.
2. **The negative-context filter is load-bearing well beyond the M4 triad, and the research
   report's keyword list does not reach its hardest cases.** Confirmed negative-context
   occurrences include `memory/README.md:107` ("There is no `/recall` command"),
   `present/commands/slides.md:26` ("This command was previously named `/talk`"),
   `books/commands/book.md:15` (a `/reconcile` command named as *considered and not built*), and —
   the hardest sub-class — **test assertions of a dead command's absence**:
   `test-milestone-review-handoff.sh:194` and `test-orchestrate-conclusion-roadmap.sh:519` both
   assert that `/merge` (a retired command with no definition file) does NOT appear in output.
   Those two lines carry none of "moved to", "removed", "no longer available", "deprecated",
   "available at" — the keyword set the report proposed. A keyword-only filter passes them
   straight through as violations.

The `/merge` case was additionally adjudicated and is **not** a defect: every source-store
`/merge` occurrence is an assertion of its own absence. No fix is owed; exemption is.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch; `specs/ROADMAP.md` was not consulted and is not
modified by this plan.

## Goals & Non-Goals

**Goals**:
- Flag-level validation in `lint-dead-command-recommendations.sh`, with the accepted-flag set
  derived at run time from the command files themselves (no hardcoded allowlist at the flag level,
  matching the existing command-name property).
- A discrimination between a flag a command **accepts** and a flag it merely **mentions** as
  moved/removed, pinned by a fixture whose synthetic command file mentions a flag only in a
  moved/removed sentence.
- Matched shape widened from the `Next:`/`Run` recommendation line to any backticked command
  reference; scanned file types widened to include `*.sh`.
- Every confirmed stale occurrence fixed, naming the command that actually owns the capability.
- The lint's own findings retired to zero over the full corpus within this landing event.
- The deployed tree regenerated so the repository that surfaced the defect reads corrected text.

**Non-Goals**:
- Changing what any `--meta` sub-mode DOES (dedup, proposal cap, consolidation channel). Surfacing
  that unowned behaviour as a recommendation against `/telemetry --meta` is in scope; building it
  is not.
- Deleting the memory extension, `/distill`, or `/learn` — the sibling record owns that. This plan
  does not widen the `/distill --meta` verification line to "no occurrence of `/distill`".
- Wiring `/literature` to accept a `--search` flag. That would change command behaviour and is out
  of scope (see Decisions).
- Mechanically rewriting the ~46 backticked triad occurrences or the negative-example/internal-label
  usages in `context-discovery.md` and `validate-context-budgets.sh`'s route table.
- A second severity tier in the lint.
- Any consumer-repo-specific path or literal in any deliverable.
- `git push` and pull-request creation (prohibited for agents).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The widened shape's false-positive tail is open-ended, so "retire findings to zero" is unreachable by exclusion-list tuning | H | H | Phase 2 makes the narrowing structural first and the fixed lists supplementary; Phase 2's own exit criterion is a measured candidate count, and its fixture set pins each false-positive class by example. If a class resists structural narrowing, Phase 6 reports it rather than adding an allowlist entry |
| A keyword-only negative-context filter passes the `/merge` absence-assertion class and over-flags | H | H | Phase 2 implements negation/absence-assertion detection as a distinct rule from the keyword rule, with the two measured `/merge` lines as named fixtures; `scripts/tests/**` is additionally considered for directory-scoped treatment following `lint-task-lookup-adoption.sh`'s own `scripts/tests/`+`scripts/deprecated/` exclusion precedent |
| Over-filtering silently restores the false pass the task exists to close | H | M | The false-pass fixture (synthetic command file mentioning a flag only in a moved/removed sentence) must FAIL the lint; it is asserted by test, not by inspection, and runs in Phase 1 before any filter tuning lands in Phase 2 |
| The existing lint's verdicts regress — something it catches today stops being caught | H | M | All five existing fixture cases stay green unmodified through Phases 1 and 2; the `Next:`/`Run` Layer-2 classification path is extended alongside, never replaced |
| Widening to `*.sh` silently scans nothing on the shared-corpus fast path | M | L | Verified during planning: `common_shared_corpus_files` filters a `git ls-files` master corpus by `[[ str == pattern ]]` glob, so an added `'*.sh'` pattern works identically on the fast path and the `find` fallback. Untracked files remain invisible on the fast path — a pre-existing property, not a new one |
| The memory extension's deletion (sibling record) removes `/distill` and `/learn` from the run-time valid set, turning every surviving reference into a violation | M | H | Correct behaviour, and the sibling's work to retire. This plan leaves `/distill`/`/learn` references other than the seven M1 citations alone, and the lint's run-time enumeration means no edit to the lint is needed when the deletion lands |
| Rewriting `/literature --search` to bare `/literature "query"` silently redirects readers from the Zotero multi-select import mode to the three-tier Discover mode | M | H | Adjudicated in Decisions: the references are rewritten to name the skill-mode invocation, not a different slash-flag, so no capability is misdescribed and no behaviour changes |
| A `context/**` prose edit moves that file's `line_count` in its extension's `index-entries.json` | L | H | Each editing phase declares the relevant `index-entries.json` in its own `Files to modify`; `check-extension-docs.sh` Rule R is advisory-only here (no pre-commit hook installed), so reconciliation lands in Phase 6, which `deploy-headless.sh` performs automatically via `generate-context-line-counts.sh --write` |
| A sibling task editing the same shared tree this cycle | M | M | Six siblings dispatch this cycle; two (680, 618) declare no `file_scope`. Re-read every file immediately before editing, stage only this task's own hunks with an explicit file list, never `git-snapshot.sh` in reverting mode, and stop and report any foreign commit or modification |

## Decisions

- **Q1 — flag acceptance is derived from where in the command file a flag is named, not from a new
  declaration block.** The union of three pre-existing conventions (frontmatter `argument-hint:`;
  the `<argument_parsing>` "Sub-Mode Dispatch (first match wins, N total)" numbered list; a
  top-level `` - `--flag`: `` bullet list under **Input**/Purpose) covers the corpus, with
  `project-overview.md` and `recap.md` correctly carrying none because they take no flags. A
  corpus-wide new declaration block is rejected as a corpus-wide change that buys nothing the
  positional rule does not already give. The discrimination is then completed by a
  negative-context exclusion, because position alone is insufficient in the general case.
- **Q2 — a command name resolving to more than one `commands/*.md` file is any-may-accept, plus
  one structural finding.** A per-occurrence verdict cannot know which extension's `/sheet` a
  prose reference means, so a flag accepted by any resolving file exempts the occurrence; the
  ambiguity is reported exactly once per basename in the lint's summary. This answers the dispatch's
  "handled deliberately, not by first match" without adding per-occurrence severity machinery.
  `/sheet --quick` is adjudicated a **false positive**: `founder/commands/sheet.md` documents it in
  its `argument-hint:`, a `## Syntax` bullet, and a live `grep -qE '^--quick'` branch.
- **Q3 — no second severity tier.** A reference inside a runtime error message is genuinely worse
  than the same reference in prose, but the lint's flat VIOLATION/EXEMPT model is the right carrier
  for a zero-tolerance lint. The impact asymmetry is recorded by fixing those occurrences first
  (Phase 4 precedes Phase 5) and by naming them in the commit message, not by a tier the lint would
  then have to maintain forever.
- **Q4 — a historical mention is exempted by negative context, implemented as two distinct rules.**
  Rule 1 is the keyword rule the research report proposed (moved to / removed / no longer available
  / deprecated / available at, plus residence inside an Error Handling block). Rule 2, added on the
  strength of the `/merge` measurement above, is an **absence-assertion rule**: a line whose
  surrounding construction asserts the reference's non-existence or non-appearance (an explicit
  "there is no X" / "previously named X" / "was considered" sentence, or a negated match assertion
  in a test). Neither rule rewrites anything; an occurrence the rules cannot classify is reported,
  never mechanically edited, per the dispatch's explicit instruction.
- **Widening the matched shape is primarily a structural problem, not an exclusion-list problem.**
  Adopted on the measurement above (213 → 114 candidates, with an open-ended tail). The exclusion
  lists are retained as a supplement and documented in the lint the way its NET-SIZE RATIONALE is
  documented: a bounded, deliberate exception naming things outside this system's own command
  surface.
- **`/literature --search` and `--scan` are stale as slash-flags, but `--search` names a LIVE
  capability, so the fix names that capability rather than redirecting to a different one.**
  `literature/commands/literature.md`'s argument-parsing block accepts exactly `--rebuild`
  (`[--dry-run]`), `--validate`, `--index FILE`, `--convert [FILE]`, plus the bare/path-like/
  numeric/text classification — its own "Unknown flag" line enumerates the same set, and no
  `--scan`, `--search` or `--task` branch exists. But `skill-literature/SKILL.md:300-302` dispatches
  a live `Mode: Search` to `literature-search-mode.md`, the complete specification for a Zotero
  library search with interactive multi-select and import. Mode A Discover is a different
  capability (a three-tier pipeline). Rewriting `/literature --search "query"` to `/literature
  "query"` would therefore misdescribe what the reader gets. The references are instead rewritten to
  name `skill-literature`'s `mode=search` invocation directly, which retires the lint finding, names
  the capability that actually exists, and changes no behaviour. `/literature --scan` (one site) is a
  genuine stale flag for the bare-invocation integrate path and is rewritten to bare `/literature`.
  `/literature --task N` (`literature-agent.md:119`) is a third unaccepted flag in the same class
  and is fixed alongside.
- **`/errors --fix N` is removed-command residue with no replacement, so the dead path is deleted
  rather than repointed.** No sibling command fulfils "fix errors for task N": `/fix-it` is a
  different tag-scanning feature and `issue-record.sh`/`central-errors.jsonl` is a logging substrate
  with no slash-command front end. `/orchestrate` already occupies the same regex alternation group
  in both WezTerm hooks, so removing `research|plan|implement` from
  `(research|plan|implement|revise|spawn|orchestrate)` cannot disable any currently-firing case —
  none of those three has a `commands/*.md` file, so the branch is provably dead.
- **`/zotero --setup` is repointed to the real script that already exists.**
  `literature/scripts/zotero-setup.sh` is present, documented, and wired into `manifest.json`; the
  fix names it by bare basename, matching the corpus's own script-reference convention. The four
  additional occurrences under `literature/scripts/deprecated/` are fixed too, except
  `deprecated/README.md:29`, which is itself an absence-assertion ("a command that does not exist in
  this project's ...") and is exempt under Q4 Rule 2 — making it a usable in-corpus fixture for that
  rule.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3, 4, 5 | 2 |
| 4 | 6 | 3, 4, 5 |

Phases within the same wave can execute in parallel.

---

### Phase 1: Flag-level acceptance with the mention-versus-accept discrimination [COMPLETED]

**Goal**: `lint-dead-command-recommendations.sh` validates a named flag against a per-command
accepted-flag set derived at run time from the command files themselves, and the false-pass trap is
closed by a fixture rather than by assertion. The matched shape is still the existing
`Next:`/`Run` recommendation line at the end of this phase — widening is Phase 2.

**Tasks**:
- [x] Re-read `scripts/lint/lint-dead-command-recommendations.sh` and
      `scripts/tests/test-lint-dead-command-recommendations.sh` in full immediately before editing
      (siblings are live on this tree this cycle). *(completed)*
- [x] Replace `VALID_SET[name]=1` with a structure that also records every resolving file per
      command name (`/sheet` resolves to two), keeping `collect_commands_from_root`'s existing
      Shape A / Shape B walk and its case-insensitive `README.md` exclusion unchanged, and keeping
      the additive scan-path union that lets a fixture introduce a synthetic command.
      *(completed: added CMD_FILES[name] alongside VALID_SET[name], deduped via `_cmdfiles_add`)*
- [x] Add an accepted-flag builder that, per command file, harvests `--[A-Za-z][A-Za-z0-9-]*`
      tokens from: (a) the frontmatter `argument-hint:` line; (b) the `<argument_parsing>` Sub-Mode
      Dispatch numbered list; (c) a top-level `` - `--flag`: `` bullet list under **Input**/Purpose.
      *(deviation: altered — a 4th convention (Markdown flag-reference table row) was added; see
      Phase 1's own Scope Hypothesis re-measurement below)*
- [x] Add the negative-context exclusion (Q4 Rule 1): a token whose containing line or enclosing
      section is a moved/removed/unavailable/deprecated sentence, or sits inside an
      `Error Handling` / `<error_handling>` block, is NOT harvested as accepted. *(completed)*
- [x] Extend `classify_line` to parse a flag following the command name and emit a distinct
      violation message for "command exists but does not accept this flag", keeping the existing
      "no definition file" message verbatim for the command-name case. *(completed)*
- [x] Implement Q2: an occurrence is EXEMPT when any resolving file accepts the flag; emit exactly
      one summary-level structural finding per ambiguous basename. *(completed: ambiguity
      reporting had to be moved to the outer, non-subshell call site — `classify_line` runs inside
      `verdict="$(classify_line ...)"`, so a global-array mutation made inside it is lost when
      that command-substitution subshell exits)*
- [x] Extend the lint header with a FLAG-LEVEL ACCEPTANCE section in the register of its existing
      NET-SIZE RATIONALE / DETECTION MODEL sections, stating the three conventions, the
      negative-context exclusion, and the Q2 verdict. *(completed: documents all four conventions)*
- [x] Add fixture Case 6 (false-pass trap): a synthetic `commands/fakecmd.md` whose Purpose
      paragraph says `` `--retired` moved to `/othercmd` `` and whose Sub-Mode Dispatch list
      contains only `--live`; assert `` `/fakecmd --retired` `` is FLAGGED and
      `` `/fakecmd --live` `` is not. Build it from a synthetic command, never from
      `/distill --meta`, which the sibling deletion will remove. *(completed)*
- [x] Add fixture Case 7 (run-time enumeration at the flag level): a second synthetic command with
      a synthetic accepted flag changes the verdict with no edit to the lint. *(completed)*
- [x] Add fixture Case 8 (Q2): a basename resolving to two fixture files, one accepting the flag,
      asserting the occurrence is exempt and exactly one structural finding is emitted.
      *(completed)*
- [x] Confirm existing fixture Cases 1-5 pass unmodified. *(completed: 23/23 cases pass against
      the source-store copy, `CORE_TEST_SUBJECT_MODE=source-store`)*
- [x] Record issues/wins via `issue-record.sh` as they arise. *(completed)*

**Scope Hypothesis re-measurement (recorded per the phase's own obligation)**: the three-convention
union was asserted to cover all 52 non-README command files with exactly 2 legitimate empties
(`project-overview.md`, `recap.md`). Measured: 13 empties. 12 confirmed legitimately flag-less —
every `--` substring in them belongs to a different command's own flag cited in passing, or to a
shell/`jq` flag inside example code, never to a flag the command itself accepts. The 13th,
`certify.md`, documents 5 real flags (`--no-build`, `--no-shake`, `--no-write`, `--only`,
`--check`) only in a Markdown flag-reference table — a shape also used by 20 other command files
(`orchestrate.md`, `lean.md`, `lake.md`, `pr.md`, `books.md`, `slides.md`, and 15 more). Per this
phase's own contingency ("a third empty is a fourth convention to add"), a 4th harvesting
convention (a table row whose first cell is a backtick-wrapped flag) was added; re-measurement
confirms exactly 12 legitimate empties remain, with no third gap.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: the three-convention union is asserted to cover all 52 non-README command
files with no gaps. Confirm by running the accepted-flag builder over all 52 and listing any file
yielding an empty set; `project-overview.md` and `recap.md` are the two expected legitimate empties.
A third empty is a fourth convention to add as a positive-detection rule, never a reason to fall
back to a hardcoded allowlist.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh agent-system/extensions/core/scripts/tests/test-lint-dead-command-recommendations.sh` covers both edited files, selecting `test-lint-dead-command-recommendations.sh` and `test-lint-extension-readme-table.sh`.

**Files to modify**:
- `agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh` - per-command resolving-file map, accepted-flag builder, negative-context exclusion, flag-level classification, Q2 structural finding, header section
- `agent-system/extensions/core/scripts/tests/test-lint-dead-command-recommendations.sh` - fixture Cases 6, 7, 8

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-lint-dead-command-recommendations.sh` exits 0 with Cases 1-8 reported PASS.
- Case 6 demonstrably fails the lint on the moved-flag fixture (the trap is closed by test).
- The lint still exits 0/1 on its pre-existing command-name cases with byte-identical messages.

---

### Phase 2: Widen the matched shape and the scanned file types [COMPLETED]

**Goal**: the lint reaches any backticked command reference, not only a `Next:`/`Run` line, and
scans `*.sh` alongside `*.md`/`*.json` — with a structural narrowing predicate that holds the
measured false-positive tail out, and the absence-assertion rule that keeps legitimate negative
mentions exempt.

**Tasks**:
- [x] Re-read both files immediately before editing. *(completed)*
- [x] Add `'*.sh'` to the single `lint_corpus_scan_collect_files` call site as a change
      independent of the shape widening, and decide-and-document the `scripts/tests/` and
      `scripts/deprecated/` disposition, following `lint-task-lookup-adoption.sh`'s own
      directory-exclusion precedent. *(completed: `*.sh` added. `scripts/deprecated/` is NOT
      excluded — Phase 4 fixes real stale residue living there. `scripts/tests/` is excluded, but
      by a narrower, file-ROLE rule than lint-task-lookup-adoption.sh's directory rule: any file
      basename matching this repo's own `test-*.sh`/`test_*.sh` convention is excluded — measured
      necessary because several such files sit directly under `scripts/`, not only
      `scripts/tests/`, and all of them construct synthetic command-shaped strings as test
      fixtures. See the TEST-HARNESS FILE EXCLUSION comment in the lint script.)*
- [x] Widen Layer 1's `CANDIDATE_PATTERN` to admit a backticked command reference alongside
      `Next:|\<Run\>`. *(completed — widened further than planned: the boundary-aware pattern
      also admits a quote/colon/paren-delimited reference, not only backtick-delimited, since the
      real `.sh` runtime-error-message shape (M2's `/zotero --setup`, `/errors --fix N`) carries
      no backticks at all)*
- [x] Implement the structural narrowing predicate in Layer 2: the command token must begin at the
      opening backtick of a closed span, the span must contain no second `/` (excluding URL and
      filesystem path segments), and the token must be a complete word rather than a hyphen-wrap
      fragment. *(completed, plus two measured additions beyond the original predicate: the first
      character must be lowercase, and the identifier must be at least 2 characters — see
      WIDENED_SPAN_RE's own comment for the false-positive classes each closes)*
- [x] Add the two supplementary fixed exclusion sets — Claude Code built-in commands, and
      filesystem path prefixes — as explicitly commented, bounded lists, documented as a deliberate
      exception naming things outside this system's own command surface. *(completed, plus two
      more measured-necessary lists in the same register: GENERIC_PLACEHOLDER_WORDS and
      KNOWN_EXTERNAL_API_ENDPOINTS — see FALSE-POSITIVE EXCLUSIONS header)*
- [x] Implement Q4 Rule 2 (absence assertion) as a rule distinct from Rule 1's keyword list:
      an explicit non-existence / previously-named / was-considered sentence, or a negated match
      assertion in a test. *(completed: unioned into WIDENED_NEGATIVE_RE alongside Rule 1's
      keywords, per the Decisions section's own "implemented as two distinct rules" wording — the
      two real corpus test files asserting a retired command's absence are additionally covered
      by the TEST-HARNESS FILE EXCLUSION above, making their own lines moot in practice; Case 10's
      fixture pins the negated-match-assertion shape independent of that exclusion)*
- [x] Phrase the `.sh`-specific match for a non-backticked `/cmd` or `/cmd --flag` token inside a
      quoted string on an `echo`/comment line, since shell error messages carry no backticks.
      *(completed via the same boundary-aware WIDENED_SPAN_RE — no separate `.sh`-only pattern was
      needed once the boundary set was widened to quote/colon/paren delimiters)*
- [x] Extend the header's DETECTION MODEL and KNOWN LIMITATION sections to describe both new axes
      and the structural predicate, and state plainly that the exclusion lists are a supplement to
      a structural rule rather than the mechanism. *(completed)*
- [x] Add fixture cases pinning one example per measured false-positive class: an HTTP endpoint
      span, a repository-path span, a GitHub-org span, a generic `` `/command` `` placeholder, a
      filesystem path, a Claude Code built-in, and both `/merge` absence-assertion lines.
      *(completed as fixture Case 9; the `/merge` absence-assertion pairing is covered by Case 9's
      "there is no" line plus Case 10's negated-match-assertion, per the altered Q4 Rule 2
      disposition above)*
- [x] Add a fixture case pinning the `.sh` runtime-error-message shape. *(completed as fixture
      Case 10)*
- [x] Measure the resulting candidate and violation counts over the full corpus and record the
      figure; this is the input to Phases 3-5's fix lists and to Phase 6's zero-finding bar.
      *(completed — see Scope Hypothesis re-measurement below)*
- [x] Record issues/wins via `issue-record.sh` as they arise. *(completed)*

**Scope Hypothesis re-measurement**: a naive widened shape was asserted to yield 213 candidates
falling to 114 under no-second-slash narrowing, with `/implement` 17, `/plan` 16, `/research` 13.
Re-derived with the implemented predicate (lowercase-first-char + minimum-2-characters +
dot-excluded boundaries + four bounded exclusion lists + test-harness-file exclusion + the
backtick-alternative-idiom and awk/sed-pattern-match shape rules), measured LIVE and iteratively
against the real corpus rather than the planning-time estimate: the widened lint reports **143
violations** over the full `agent-system/extensions` corpus (1,414 files checked after the
test-harness exclusion, 4,885 candidate lines scanned, 3,858 exempted). Of these, ~107 are the
confirmed genuine M1/M2/M3 fix targets Phases 3-5 consume (`/distill --meta` 5, `/literature
--search`/`--scan`/`--task` 17, `/zotero --setup` 8, `/errors --fix` 5) plus the M4 triad's live
and historical occurrences (`/plan` 26, `/research` 23, `/implement` 23); the remainder (~36) is
the input to Phase 6's residual classification pass. The planning-time 213/114/17/16/13 figures
were, as warned in their own Scope Hypothesis, a crude approximation of a predicate not yet
implemented — the measured figures here supersede them for every downstream phase.

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: a naive widened shape is asserted to yield 213 candidates naming an undefined
command, falling to 114 under the no-second-slash structural narrowing, with `/implement` 17,
`/plan` 16, `/research` 13. Re-derive all four figures with the implemented predicate before
tuning, and expect them to differ — the planning probe was a crude approximation of the predicate,
not the predicate.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh agent-system/extensions/core/scripts/tests/test-lint-dead-command-recommendations.sh` covers both edited files, selecting `test-lint-dead-command-recommendations.sh` and `test-lint-extension-readme-table.sh`.

**Files to modify**:
- `agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh` - `*.sh` pattern, widened Layer 1, structural Layer 2 predicate, exclusion sets, absence-assertion rule, header sections
- `agent-system/extensions/core/scripts/tests/test-lint-dead-command-recommendations.sh` - false-positive-class fixtures, `.sh` shape fixture

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-lint-dead-command-recommendations.sh` exits 0 with every case PASS, Phase 1's Cases 6-8 included.
- Every M5 false positive is unflagged, and so is one instance of each measured class above.
- A run over the full extensions corpus produces a finite, enumerated violation list whose members
  are all genuine stale references — the fix list Phases 3-5 consume.

---

### Phase 3: Repoint the `/distill --meta` citations to `/telemetry --meta` [COMPLETED]

**Goal**: all seven `/distill --meta` occurrences cite `/telemetry --meta`, the command that
actually accepts the flag, with no occurrence of `/distill --meta` remaining under
`agent-system/**`.

**Tasks**:
- [x] Re-derive the occurrence list immediately before editing (a sibling may have moved lines; the
      description warned of uncommitted edits to two of these files, and planning found the tree
      clean there). *(completed: re-grepped live, found exactly 7 occurrences across the same 4
      files at the same line numbers the plan recorded — no sibling had moved them)*
- [x] Confirm `core/commands/telemetry.md` accepts `--meta` via the accepted-flag builder from
      Phase 1, not by eye. *(completed: ran the lint itself against a copy of telemetry.md with a
      `Next: /telemetry --meta` fixture line — verdict "EXEMPT: /telemetry accepts --meta",
      harvested from the Sub-Mode Dispatch list and the Error Handling usage message)*
- [x] Rewrite `orchestrate-batch-results-template.md`'s two channel-render lines. *(completed)*
- [x] Rewrite `conclusion-stage.md`'s three occurrences (Step 4b, Step 4c, Step 6's report
      instruction). *(completed)*
- [x] Rewrite `events-format.md`'s `conclusion_proposal_recorded` row consumer clause.
      *(completed)*
- [x] Rewrite `books-revise-submode.md`'s sub-mode governance sentence. *(completed — left the
      sentence's other reference, `/distill --revise`, untouched: that flag is genuinely accepted
      by `/distill` and was never part of M1)*
- [x] Confirm each rewrite leaves the surrounding sentence true of `/telemetry --meta` rather than
      only substituting a token. *(completed: each of the 7 sentences re-read correctly after the
      substitution — all describe `/telemetry --meta` as the batched/deferred consumer of
      recorded evidence, which is exactly the relationship research confirmed)*
- [x] Record issues/wins via `issue-record.sh` as they arise. *(completed)*

**Timing**: 45 minutes

**Depends on**: 2

**Verification Tier**: prose

**Commit Mode**: per-substep

**Scope Hypothesis**: 7 occurrences across exactly these 4 files, confirmed live during planning at
`orchestrate-batch-results-template.md:351,356`, `conclusion-stage.md:335,365,505`,
`events-format.md:121`, `books-revise-submode.md:24`. Confirm by re-running
`grep -rn '/distill --meta' agent-system/extensions` before and after; the after-count must be 0.

**Tier Justification**: every hunk is prose inside a markdown contract/format/pattern file with no executable surface, covered by the `prose` tier's diff read-through plus `bash <repo_root>/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>` for the doc-lint and task-reference gates.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md` - two channel-render lines name `/telemetry --meta`
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` - three occurrences name `/telemetry --meta`
- `agent-system/extensions/core/context/formats/events-format.md` - `conclusion_proposal_recorded` consumer clause names `/telemetry --meta`
- `agent-system/extensions/books/context/project/books/patterns/books-revise-submode.md` - sub-mode governance sentence names `/telemetry --meta`
- `agent-system/extensions/core/index-entries.json` - `line_count` for the three core context files, reconciled in Phase 6 (advisory-only check; declared here because this phase moves the quantity)
- `agent-system/extensions/books/index-entries.json` - `line_count` for `books-revise-submode.md`, same disposition

**Verification**:
- `grep -rn '/distill --meta' agent-system/extensions` returns nothing.
- The widened lint reports zero violations across these four files.
- `/telemetry --meta` is confirmed accepted by the Phase 1 builder.

---

### Phase 4: Retire the `/zotero --setup` and `/errors --fix N` dead-command residue [COMPLETED]

**Goal**: no runtime error message or hook tells an operator to run a command that does not exist.
This phase is ordered before Phase 5 because its occurrences reach the operator at their least
recoverable moment — the Q3 impact asymmetry, carried by fix order rather than by a severity tier.

**Tasks**:
- [x] Re-derive both occurrence lists immediately before editing; planning found 8 `/zotero --setup`
      occurrences across 6 files, 4 more than the description's evidence list. *(completed:
      re-grepped live, confirmed 8 occurrences across 6 files unchanged — `zotero-write.sh`:88,
      `zotero-chunk.sh`:133, `zotero-attach-chunks.sh`:100,106,
      `deprecated/zotero-index-add.sh`:26,67, `deprecated/zotero-index-remove.sh`:63,
      `deprecated/README.md`:29. `/errors --fix N`: confirmed 3 occurrences across 2 files —
      `wezterm-integration.md`:90, `wezterm-task-number.sh`:12,65)*
- [x] Confirm `literature/scripts/zotero-setup.sh` exists and is manifest-wired before naming it.
      *(completed: file exists, executable, listed in `literature/manifest.json`)*
- [x] Rewrite the live `/zotero --setup` error messages in `zotero-chunk.sh`,
      `zotero-attach-chunks.sh` (two sites) and `zotero-write.sh` to name `zotero-setup.sh` by bare
      basename. *(completed)*
- [x] Rewrite the three live occurrences under `literature/scripts/deprecated/`
      (`zotero-index-add.sh` two sites, `zotero-index-remove.sh`), or exclude that directory and
      record the exclusion — whichever Phase 2's `scripts/deprecated/` disposition decided. Leave
      `deprecated/README.md:29` as-is: it is an absence assertion and is exempt under Q4 Rule 2.
      *(completed: Phase 2 did NOT exclude `scripts/deprecated/` by directory, so all three live
      occurrences are rewritten by basename here; `deprecated/README.md:29` left untouched)*
- [x] Delete the dead `/errors --fix N` Tier 1c branch from `wezterm-task-number.sh` (header
      comment and the tier itself), inventing no replacement command. *(completed)*
- [x] Remove `research|plan|implement` from `wezterm-task-number.sh`'s Tier 1a regex alternation,
      leaving `revise|spawn|orchestrate`, and update its header comment. *(completed)*
- [x] Remove the three dead lifecycle branches and their header documentation from
      `wezterm-preflight-status.sh`. *(completed — the surviving `/orchestrate` branch and Tiers
      2/3 are unchanged)*
- [x] Update `nvim/context/project/neovim/hooks/wezterm-integration.md`'s Tier-1 bullet list to
      drop `/plan N`, `/implement N`, `/research N` and `/errors --fix N`. *(completed)*
- [x] Remove `/errors` from `validate-context-budgets.sh`'s `dlc_direct_commands` array, leaving
      `/distill` and `/learn` alone — they have definition files today and the sibling record owns
      their removal. *(completed. NOTE: this same file's SEPARATE `dlc_route_table` structure
      still names `/research`/`/plan`/`/implement` as internal route-table labels at lines
      280,330-332,353-355 — confirmed via the widened lint and left untouched: this is the exact
      "negative-example/internal-label usage" the plan's own Non-Goals and Phase 6's residual list
      name explicitly, a different structure from `dlc_direct_commands`)*
- [x] Reword `hard-mode-routing.md:139`'s "indicators in /errors output" so it names no dead
      command. *(completed — now points at `specs/central-errors.jsonl` directly rather than
      inventing a replacement command)*
- [x] Record issues/wins via `issue-record.sh` as they arise. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: 8 `/zotero --setup` occurrences across 6 files and 3 `/errors --fix N`
occurrences across 2 files, plus `validate-context-budgets.sh:363` and
`hard-mode-routing.md:139`. Confirm by re-grepping both patterns before and after; the residual must
be exactly `deprecated/README.md:29` (exempt by absence assertion) and nothing else.

**Tier Justification**: the two WezTerm hooks' regexes are read by registered `UserPromptSubmit` consumers and by test suites across the core tree, so `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths is the covering check — it selects the hook and deploy-propagation suites that no single-module check reaches.

**Files to modify**:
- `agent-system/extensions/literature/scripts/zotero-chunk.sh` - error message names `zotero-setup.sh`
- `agent-system/extensions/literature/scripts/zotero-attach-chunks.sh` - two error messages name `zotero-setup.sh`
- `agent-system/extensions/literature/scripts/zotero-write.sh` - error message names `zotero-setup.sh`
- `agent-system/extensions/literature/scripts/deprecated/zotero-index-add.sh` - two occurrences, per Phase 2's deprecated-directory disposition
- `agent-system/extensions/literature/scripts/deprecated/zotero-index-remove.sh` - one occurrence, same disposition
- `agent-system/extensions/core/hooks/wezterm-task-number.sh` - Tier 1c deleted; `research|plan|implement` dropped from Tier 1a; header updated
- `agent-system/extensions/core/hooks/wezterm-preflight-status.sh` - three dead lifecycle branches and their header documentation removed
- `agent-system/extensions/nvim/context/project/neovim/hooks/wezterm-integration.md` - Tier-1 bullet list drops the four dead entries
- `agent-system/extensions/core/scripts/validate-context-budgets.sh` - `/errors` removed from `dlc_direct_commands`
- `agent-system/extensions/core/context/guides/hard-mode-routing.md` - reworded to name no dead command
- `agent-system/extensions/nvim/index-entries.json` - `line_count` for `wezterm-integration.md`, reconciled in Phase 6
- `agent-system/extensions/core/index-entries.json` - `line_count` for `hard-mode-routing.md`, reconciled in Phase 6

**Verification**:
- `grep -rn '/errors --fix' agent-system/extensions` returns nothing.
- `grep -rn '/zotero --setup' agent-system/extensions` returns only `deprecated/README.md:29`, or
  nothing if Phase 2 excluded `scripts/deprecated/` and that file is excluded too.
- `bash agent-system/extensions/core/scripts/tests/test-wezterm-*.sh` (whichever suites
  `verify-touched.sh` selects for the two hooks) pass.
- No `/research N`, `/plan N` or `/implement N` prompt shape regresses — none can exist, since none
  has a definition file.

---

### Phase 5: Retire the `/literature --search|--scan|--task` references [COMPLETED]

**Goal**: every `/literature` reference names an invocation the command actually accepts, and the
Zotero-search capability is cited as the skill mode that implements it rather than as a flag that
does not exist.

**Tasks**:
- [x] Re-derive the occurrence list; planning found 9 occurrences across 7 files, including
      `literature/index-entries.json:745`, which the research report did not list. *(completed:
      re-grepped live, confirmed 9 occurrences across the same 7 files)*
- [x] Confirm against `literature/commands/literature.md` that the accepted set is `--rebuild`
      (`[--dry-run]`), `--validate`, `--index FILE`, `--convert [FILE]`, bare, path-like, numeric
      and text — and that its own "Unknown flag" message enumerates the same set. *(completed)*
- [x] Rewrite `skill-literature/SKILL.md:193`'s `/literature --scan` to bare `/literature`.
      *(completed)*
- [x] Rewrite the `--search` references to name `skill-literature`'s `mode=search` invocation
      rather than a slash-flag, in `agent-exploration.md` (two sites), `skill-cite/SKILL.md` (two
      sites, one inside an embedded JSON `description` string), `literature-search-mode.md`'s own
      usage-error message, `literature-ingest-mode.md`, and `literature-agent.md`. *(completed)*
- [x] Rewrite `literature-agent.md:119`'s `/literature --task N` in the same pass — a third
      unaccepted flag in the same class. *(completed: "--task N" named no real syntax at all
      (bare `/literature N` triggers the UNRELATED Mode A Discover capability, not this
      Search-to-Import pipeline); dropped from the sentence rather than inventing a replacement,
      matching the `/errors --fix N` precedent)*
- [x] Rewrite `literature/index-entries.json:745`'s hand-authored `summary` field (only
      `line_count` in that file is generated, so this field is directly editable). *(completed)*
- [x] Apply no fix for `/sheet --quick`: adjudicated a false positive. Confirm the widened lint
      exempts it via the Q2 any-may-accept rule rather than by accident. *(completed: confirmed —
      exactly one structural finding emitted for the ambiguous `/sheet` basename, zero violations)*
- [x] Record issues/wins via `issue-record.sh` as they arise. *(completed)*

**Deviation beyond the plan's named scope**: re-running the widened lint over the edited files
surfaced two FURTHER unaccepted `/literature` flags the dispatch's M3 evidence did not name:
`--ingest` (8 occurrences, `literature-ingest-mode.md` + `skill-literature/SKILL.md` +
`index-entries.json:830`) and `--subindex` (1 occurrence, `skill-literature/SKILL.md:413`).
Both are the SAME defect class this phase exists to retire (`/literature` does not parse either
flag at all per its own argument-hint/Unknown-flag enumeration), so both are fixed here rather
than deferred to Phase 6 as an unclassified residual: `--ingest` is repointed to
`literature-ingest.sh` (the real script `mode=ingest` already delegates to, confirmed via
`handle_ingest()`'s cross-reference in `literature-rebuild-mode.md` and the script's own
`Usage:` header) by bare basename for the direct examples, and to "skill-literature's
`mode=ingest` invocation" for the agent-facing error message, matching the `--search`
precedent; `--subindex` (already flagged dead by the corpus's own `skill-literature/SKILL.md:447`
annotation) is repointed to the real `--index FILE` flag that performs the same role.

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: 9 occurrences across 7 files for `--search`/`--scan`, plus one `--task`
occurrence. Confirm by re-grepping `/literature --scan`, `/literature --search` and
`/literature --task` before and after; all three must return nothing.

**Tier Justification**: every hunk is prose or a hand-authored JSON string in the literature extension with no cross-extension surface, covered by `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths plus `bash <repo_root>/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>` for doc-lint and the task-reference lint.

**Files to modify**:
- `agent-system/extensions/literature/skills/skill-literature/SKILL.md` - `--scan` becomes bare `/literature`
- `agent-system/extensions/literature/context/project/literature/patterns/agent-exploration.md` - two `--search` references name `mode=search`
- `agent-system/extensions/literature/skills/skill-cite/SKILL.md` - two `--search` references, one inside an embedded JSON string
- `agent-system/extensions/literature/context/project/literature/patterns/literature-search-mode.md` - its own usage-error message names `mode=search`
- `agent-system/extensions/literature/context/project/literature/patterns/literature-ingest-mode.md` - `--search` reference names `mode=search`
- `agent-system/extensions/literature/agents/literature-agent.md` - `--search` and `--task N` references corrected
- `agent-system/extensions/literature/index-entries.json` - hand-authored `summary` field corrected (line 745 `--search`, plus line 830 `--ingest` -- see deviation note above); `line_count` for the edited context files reconciled in Phase 6
- `agent-system/extensions/literature/context/project/literature/patterns/literature-ingest-mode.md` - ADDITIONALLY: 7 `--ingest` occurrences repointed to `literature-ingest.sh` (deviation, see above)
- `agent-system/extensions/literature/skills/skill-literature/SKILL.md` - ADDITIONALLY: one `--ingest` error message repointed to "skill-literature's mode=ingest invocation"; one `--subindex` occurrence repointed to the real `--index FILE` flag (deviation, see above)

**Verification**:
- `grep -rn '/literature --scan\|/literature --search\|/literature --task\|/literature --ingest\|/literature --subindex' agent-system/extensions`
  returns nothing.
- The widened lint reports zero violations across these seven files (plus the two additional
  files touched by the `--ingest`/`--subindex` deviation).
- `/sheet --quick` is exempt, and the summary emits exactly one `/sheet` structural finding.

---

### Phase 6: Drive the lint to zero, record the report-only residual, regenerate and redeploy [COMPLETED]

**Goal**: the lint reports zero findings over the full extensions corpus; every residual occurrence
that cannot be retired is reported as a finding rather than allowlisted; the deployed tree is
regenerated so the repository that surfaced the defect reads the corrected text.

**Tasks**:
- [x] Run the widened lint over the full corpus and enumerate every remaining violation.
      *(completed — iteratively, across several structural-rule refinements: 522 (naive) -> 143
      (end of Phase 2) -> 97 (after Phases 3-5's fixes landed) -> 97 (final, after fixing 2
      further genuine occurrences this phase found: `/literature --lit` in
      `literature-rebuild-mode.md`, repointed to `--lit` with `/orchestrate`; and `/critique` in
      `skill-slide-critic/SKILL.md`, repointed to `/slides N --critic`, PLUS three more
      structural narrowing rules: a broadened awk-pattern-action regex, a colon-delimited
      label-alternative idiom, and a quote-delimited sibling of the backtick-alternative idiom))*
- [x] Retire each one that is a genuine stale reference, by the same "name the command that actually
      owns the capability" rule Phases 3-5 applied. *(completed — see above: 2 further genuine
      references fixed this phase, beyond Phases 3-5's planned scope)*
- [x] For each residual that cannot be retired, report it — never add an allowlist entry. Record
      the report in the task's own summary and `issues.jsonl`, naming at minimum the deliberately
      deferred set: the ~46 backticked triad occurrences that are self-identifying historical prose
      (including `command-structure.md`'s explicit "`/plan`, `/research` and `/implement` are not
      themselves real commands"), the negative-example/internal-label usages in
      `context-discovery.md`'s check-list and `validate-context-budgets.sh`'s `dlc_route_table`,
      and the unowned `--meta` evidence-consumer behaviour (dedup against open tasks, per-invocation
      proposal cap, consolidation channel) as a recommendation against `/telemetry --meta`.
      *(completed — the final 97-member residual list is fully classified into 8 named categories
      in the implementation summary and `issues.jsonl`: the M4 triad historical/internal-label
      class named above; a second, genuinely-stale LIVE documentation section
      (`agent-frontmatter-standard.md`) recommended for a follow-up fix (not rewritten here —
      judged out of this sweep's reference-hygiene scope); pedagogical placeholders in meta-guides;
      hyphen-suffix-attachment lint-shape edge cases; one adjacent-colon-idiom edge case;
      domain-specific field-value/capability-name coincidences; a legitimately
      planned-but-not-built `/reconcile` capability; and this lint's own illustrative
      self-documentation. No allowlist entry was added for any of them)*
- [x] Add the standards file the research recommended,
      `agent-system/extensions/core/context/standards/command-flag-declaration-conventions.md`,
      documenting the three accepted-flag conventions, both negative-context rules, and a worked
      example built from a synthetic command rather than from `/distill`, and register it in
      `core/index-entries.json`. *(completed — documents all FOUR conventions, per Phase 1's own
      addition of the table-row convention)*
- [x] Run `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write` to
      reconcile every `index-entries.json` `line_count` the earlier phases moved. *(completed —
      also reconciled 3 unrelated entries moved by a concurrently-dispatched sibling task's own
      edits to shared index-entries.json, per that file's established last-writer-reconciles
      convention)*
- [x] Redeploy via `deploy-headless.sh` and confirm the deployed tree reads the corrected text.
      *(completed — deploy landed; `/distill --meta` absent from the deployed tree; the three
      loaded-extension Phase 3 files read `/telemetry --meta`; `books-revise-submode.md` is not
      deployed in this repo since the `books` extension is not loaded here, so its own deployed
      copy does not exist to check -- the source-store fix is confirmed correct and will deploy
      correctly wherever `books` is loaded)*
- [x] Confirm every verification criterion in the task description holds. *(completed — see the
      implementation summary's Verification section; ONE criterion -- "the lint reports zero
      findings" -- does NOT literally hold, by design, per this phase's own stated contingency:
      "the honest contingency is to land Phases 1, 3, 4 and 5 and report the shape widening as
      incomplete -- never to reach zero by adding allowlist entries")*
- [x] Record issues/wins via `issue-record.sh` as they arise, and attest explicitly in the handoff
      if there is genuinely nothing to record. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 3, 4, 5

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: the residual set after Phases 3-5 is asserted to be exactly the deliberately
deferred classes named above, with no unretired genuine stale reference remaining. Confirm by
enumerating the lint's full violation list and classifying every member; an unclassifiable member
is a finding to report, not a line to exempt.

**Files to modify**:
- `agent-system/extensions/core/context/standards/command-flag-declaration-conventions.md` - new standards file (created, not corrected)
- `agent-system/extensions/core/index-entries.json` - register the new standards file; reconcile every `line_count` moved in Phases 3-5
- `agent-system/extensions/books/index-entries.json` - reconcile `line_count`
- `agent-system/extensions/literature/index-entries.json` - reconcile `line_count`
- `agent-system/extensions/nvim/index-entries.json` - reconcile `line_count`
- `__WHOLE_TREE__` - this phase invokes `deploy-headless.sh`, regenerating the entire deployed tree

**Verification**:
- `bash agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh --verbose`
  over the full corpus exits 0 with zero violations.
- `bash agent-system/extensions/core/scripts/tests/test-lint-dead-command-recommendations.sh`
  exits 0 with every case PASS.
- `grep -rn '/distill --meta' agent-system/extensions` returns nothing.
- In-dispatch obligation under `/orchestrate`: the scoped touched-path check
  `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths,
  plus `bash <repo_root>/.claude/scripts/verify-deploy.sh --only-gate 24 <repo_root>` for the
  dead-command lint gate. The complete gate set is **deferred to the orchestration close** (Move 4,
  `context/contracts/batch-gate-stage.md`) and is not invoked independently by this phase. Under a
  standalone, non-orchestrated run with no Move 4 to defer to, run
  `bash <repo_root>/.claude/scripts/verify-deploy.sh <repo_root>` directly instead.
- The deployed tree's own copies of the four Phase 3 files read `/telemetry --meta`.

---

## Testing & Validation

- [ ] The lint, run over the full extensions corpus, reports zero findings.
- [ ] A fixture whose command file mentions a flag ONLY in a moved/removed sentence is flagged, not
      passed — the false-pass trap is closed by test, not by assertion.
- [ ] A fixture adding a synthetic command with a synthetic flag changes the verdict with no edit
      to the lint, preserving the run-time-enumeration property at the flag level.
- [ ] Every M5 false positive is unflagged, and so is one instance of each measured
      false-positive class (HTTP endpoint, repository path, GitHub org, generic placeholder,
      built-in command, absence assertion in a test).
- [ ] No occurrence of `/distill --meta` remains anywhere under `agent-system/**`; the capability is
      cited as `/telemetry --meta` and that command accepts it.
- [ ] The lint's existing verdicts do not regress: fixture Cases 1-5 pass unmodified.
- [ ] The deployed tree is regenerated and reads the corrected text.
- [ ] No deliverable under `agent-system/**` contains a task-number reference or
      record-versioning language.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh` — flag-level
  validation, widened shape and file types, structural narrowing, two negative-context rules.
- `agent-system/extensions/core/scripts/tests/test-lint-dead-command-recommendations.sh` — Cases
  1-5 preserved, plus the false-pass trap, flag-level run-time enumeration, Q2 duplicate basename,
  each false-positive class, and the `.sh` runtime-error-message shape.
- `agent-system/extensions/core/context/standards/command-flag-declaration-conventions.md` — new.
- Corrected references across core, books, literature, nvim.
- A regenerated deployed `.claude/` tree.
- A report-only residual finding set recorded in the task summary and `issues.jsonl`.

## Rollback/Contingency

Each phase commits per green sub-step, so rollback granularity is one sub-step. The lint changes
(Phases 1-2) and the text fixes (Phases 3-5) are independently revertible: reverting the lint
leaves the text fixes correct, and reverting a text fix leaves the lint correct but red on that
occurrence. If the widened shape proves untunable to zero within Phase 2's budget, the honest
contingency is to land Phases 1, 3, 4 and 5 and report the shape widening as incomplete — never to
reach zero by adding allowlist entries, which the lint's own posture forbids. For a genuine rollback
that must discard uncommitted work, follow `context/contracts/recovery.md`'s rollback rung for the
exact `git-snapshot.sh` invocation shape, including its out-of-scope override flag; a plain
defensive checkpoint before risky work uses `--no-revert` instead.
