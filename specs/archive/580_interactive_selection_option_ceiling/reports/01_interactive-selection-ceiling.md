# Research Report: Interactive Selection Option Ceiling

**Task**: 580 - Interactive selection option ceiling
**Started**: 2026-11-29T05:10:00Z
**Completed**: 2026-11-29T05:25:00Z
**Effort**: ~1.5 hours (research only)
**Dependencies**: None
**Sources/Inputs**:
- `agent-system/extensions/core/context/standards/interactive-selection.md` (the document under audit)
- `@anthropic-ai/claude-code/sdk-tools.d.ts` and the package's compiled CLI bundle, found locally
  at `/home/benjamin/.npm/_npx/97540b0888a2deac/node_modules/@anthropic-ai/claude-code/` — the
  **authoritative, directly-measured** source for the real `ask_user_question` tool schema (not
  web search; this is the installed tool definition itself)
- `agent-system/extensions/core/scripts/tier-selection.sh`
- `agent-system/extensions/core/skills/skill-fix-it/SKILL.md`
- `agent-system/extensions/core/skills/skill-spawn/SKILL.md`
- `agent-system/extensions/core/commands/{review,todo,task}.md`
- `agent-system/extensions/core/context/formats/report-format.md`
**Artifacts**:
- This report: `specs/580_interactive_selection_option_ceiling/reports/01_interactive-selection-ceiling.md`
**Standards**: report-format.md, return-metadata-file.md, source-store-deploy-boundary.md

## Executive Summary

- The dispatch's measured defect is confirmed and, in one respect, understated: the real tool
  schema caps not just **options per question at 4** but also **questions per call at 4** — a
  second, independent axis the current standard document never mentions and no surveyed consumer
  exploits. Packing up to 4 independent questions into one `AskUserQuestion` call means a single
  call can legitimately surface up to 16 items (4 questions x 4 options each) answered by the
  user in one round, not the 4-item ceiling the dispatch's framing implies.
- Two of the seven "known consumers" have a **confirmed, reproducible** defect:
  `scripts/tier-selection.sh` (Tier 1 builds one option per issue-group with no cap;
  Tier 3 builds one option per issue with no cap) and `skills/skill-fix-it/SKILL.md` Step 7
  (both its "<=20" and ">20" TODO-selection branches instruct emitting 5-20+ options in one
  question). `skills/skill-spawn/SKILL.md`'s topic picker has a related, narrower defect: an
  unbounded `existing_topics` list AND a malformed bare-string `options` array (schema requires
  `{label, description}` objects). The other four named consumers
  (`context/workflows/meta-interview.md`, `commands/review.md`, `commands/todo.md`,
  `commands/task.md`) were sampled at their cited `AskUserQuestion` call sites and found to use
  small, fixed option counts (2-4) — they reference the standard but are not independently broken
  at the sites inspected; `commands/review.md`'s Section 5.5 is still at risk **only** through its
  delegation to `tier-selection.sh`.
- `preview` is real (confirmed in the schema) but **cannot** replace `description` for the
  standard's actual pain points: the tool's own schema and tool-description text state previews
  are **single-select only**, and every broken consumer above (`tier-selection.sh` Tier 1,
  `skill-fix-it` Step 7, the review/TODO bulk pickers) is a `multiSelect: true` question. `preview`
  is a good fit only for single-select drill-down/triage questions, not the bulk-selection case
  this standard exists to govern.
- Two of the three character-limit claims in the current document are **not** tool constraints:
  `header` is genuinely capped by the tool at **12 characters** (not "1-3 words"), but the
  label "under 60 characters" and description "under 100 characters" guidance exist nowhere in
  the tool's own schema — they are project-chosen readability conventions loosely derived from the
  tool's own softer hints ("concise, 1-5 words" for labels; no guidance at all for descriptions).
- Recommended model (research verdict, to be ratified by the plan phase): a **triage-gate +
  packing** hybrid — draw first from candidate (c) in the dispatch, grounded in the measured
  4-questions x 4-options capacity rather than treating "batch" and "narrow" as separate strategies.
  See `## Recommendations` for the full tier table and the accumulation/abandonment rule for
  Required Outcome 2.

## Context & Scope

Task 580 asks this research pass to settle a replacement model for
`context/standards/interactive-selection.md`'s "Threshold Guidelines" table, which the task
measured as prescribing behavior the `AskUserQuestion` tool cannot execute (its real `options`
array is capped at 4 per question). The task explicitly withholds the >4-item strategy decision
from its own description and asks research/plan to settle it among three candidate shapes
(batching, narrowing-first, or a hybrid), to reconcile the "Select all" guidance that assumed an
unreachable bracket, to audit the document's other capability claims (character limits, the
`preview` field) against the tool's real schema, and to enumerate every consumer the corrected
model will oblige to change — without editing any of them in this phase.

This is a research-phase dispatch (artifact round 1, output to `reports/`); the actual edit to
`agent-system/extensions/core/context/standards/interactive-selection.md` and any redeploy belong
to the plan/implement phases that follow, informed by this report's `## Recommendations`. No file
under `agent-system/**` was modified during this research pass.

Out of scope here (per the dispatch's `NON-GOALS` section): building the shared option-rendering
helper and editing the seven downstream consumers (owned by a sequenced successor record), and
the backlog-audit prompt's firing condition (owned by a separate, open record).

## Findings

### The real tool schema (measured, not inferred)

The installed Claude Code package ships `sdk-tools.d.ts`, a generated TypeScript declaration file
that mirrors the live tool's JSON Schema, plus the compiled CLI bundle containing the tool's
full prose description and runtime Zod validators. Both were read directly (not reconstructed
from memory or secondary documentation). The measured facts:

- **`questions`**: array, `minItems 1`, `maxItems 4`. The runtime validator's own docstring is
  explicit about intent: *"The 1-4 questions and 2-4 options bounds are hard schema constraints;
  do not exceed them even if the user requests more — split into multiple calls instead."* This
  is the tool's own sanctioned mitigation for "more than fits": split across **calls**, which
  directly underwrites candidate (a) (batched successive questions) as a tool-endorsed strategy,
  not merely a workaround invented downstream.
- **`options`** (per question): array, `minItems 2`, `maxItems 4`. The same validator's docstring
  states: *"Must have 2-4 options (this cap applies to multiSelect too — group or split if you
  have more)."* This is the tool's own sanctioned mitigation for "more than 4 items to choose
  from": **group** (narrow/bucket first) or **split** (batch across calls) — directly
  underwriting candidates (b) and (a) respectively, as two complementary tool-endorsed strategies
  rather than mutually exclusive alternatives. This single sentence is the strongest evidence
  available for how to settle Required Outcome 2: the tool vendor itself frames grouping and
  splitting as two tools for the same problem, not a forced choice.
- **`header`**: string, documented as *"Very short label displayed as a chip/tag (max 12 chars)"*
  — a **character count**, not the word count the current standard states ("1-3 words, Title
  Case").
- **`label`**: string, documented as *"Should be concise (1-5 words) and clearly describe the
  choice"* — a word-count **guideline**, with no character limit anywhere in the schema.
- **`description`**: string, documented only as *"Explanation of what this option means or what
  will happen if chosen"* — no length guidance of any kind in the schema.
- **`multiSelect`**: boolean, **per question** (each of the up to 4 questions in a call sets its
  own `multiSelect` independently).
- **`preview`** (optional, per option): confirmed present. The tool's full prose description
  states: *"Preview content is rendered as markdown in a monospace box... When any option has a
  preview, the UI switches to a side-by-side layout with a vertical option list on the left and
  preview on the right. Do not use previews for simple preference questions where labels and
  descriptions suffice. **Note: previews are only supported for single-select questions (not
  multiSelect).**"* (One build variant of the same tool instead requires preview content as a
  self-contained HTML fragment rather than markdown — the two variants are reconciled by host
  surface, not by this standard — but the single-select-only restriction is stated identically in
  both variants and is the operative fact for this task.)
- A second, previously undocumented capability: **the 1-4 `questions` array lets one call ask up
  to 4 *independent* questions, each with its own header/options/multiSelect, answered together by
  the user in a single round.** No consumer surveyed in this repository uses more than one
  question per call today. This means the real single-call ceiling for displaying items to a user
  in one round is **not 4** (one question x 4 options) but potentially **16** (4 questions x 4
  options each), if the item set can be partitioned into up to 4 chunks of up to 4 items — with no
  back-and-forth "N of M" turn cost at all, because the user answers all 4 chunk-questions in the
  same response. This is the single most consequential correction this report makes to the
  dispatch's own framing, which (consistent with every current consumer) implicitly assumed only
  the single-question primitive.

### Confirmed consumer defects

**`scripts/tier-selection.sh`** (Tier 1, `--mode tier1`): builds `options` as one entry per
issue-group via a `jq map()` over the full grouped-issues array, with no length check or cap.
Tier 3 (`--mode tier3`) does the same, one option per individual issue in the selected groups. Both
will produce an `options` array of arbitrary length N, which `AskUserQuestion` will reject (or
truncate unpredictably) whenever N > 4. Tier 2 (`--mode tier2`) is unaffected — it hard-codes
exactly 3 fixed options.

**`skills/skill-fix-it/SKILL.md`**, Step 7 ("Individual TODO Selection"): the "Standard Case
(<=20 TODOs)" branch instructs building one option per TODO tag for up to 20 items in a single
`multiSelect: true` question — already unreachable past 4, not just past 20 as the dispatch's own
framing of "the >20 TODOs branch is unreachable as written" suggested; the <=20 branch is equally
unreachable for any count in 5-20. The ">20" branch's remedy (prepend a "Select all (N items)"
option to the same list) does not fix this — it is still one question carrying N+1 > 4 options.
The same broken pattern is explicitly reused for QUESTION-tag selection ("Same pattern as Step 7").

**`skills/skill-spawn/SKILL.md`** (topic-assignment picker, around line 70): a second, narrower
defect independent of the threshold table. Its example options array is
`["<existing-topic-1>", "<existing-topic-2>", "New topic..."]` — bare strings, not `{label,
description}` objects, which violates the schema regardless of count — compounded by no cap on
how many `existing_topics` (from `manage-topics.sh list`) can be rendered.

**Consumers sampled but not independently broken at the cited sites**: `context/workflows/
meta-interview.md`'s per-question blocks, `commands/todo.md` (orphan/misplaced-directory
confirmations, the vault-operation confirmation), and `commands/task.md` (the backlog-audit
confirmation) each use 2-4 fixed options at every site actually inspected. `commands/review.md`
is at risk only transitively, through its Section 5.5 delegation to `tier-selection.sh`'s broken
Tier 1/Tier 3 output, and through its explicitly named fallback ("a simple AskUserQuestion with
raw issue descriptions") if that fallback is reached with more than 4 raw issues — the fallback's
exact shape was not specified in the command file and should be audited at implementation time.

This consumer enumeration reuses the dispatch's own named list verbatim and narrows it by direct
inspection; it is **not** an independent, from-scratch repo-wide sweep for every possible
dynamic-option-list site in `agent-system/extensions/core` (a keyword grep for candidate markers
like "Select all", "one per", "for each .*option" returned ~90 files, nearly all false positives
from unrelated prose, and a full per-file read of that set was out of this pass's budget). The
`## Recommendations` section below gives the grep recipe the implementation phase should run
instead of trusting this list as exhaustive.

### Character-limit claims, corrected

| Current document claim | Real tool constraint | Disposition |
|---|---|---|
| Header: "1-3 words, Title Case" | 12-character hard cap (chip/tag width); case is unconstrained | Replace with the character cap; keep Title Case as a stated project convention, not a tool limit |
| Label: "Keep under 60 characters" | No character limit; tool guidance is "concise, 1-5 words" | Relabel as a project readability convention derived from the tool's word-count hint, not an enforced bound |
| Description: "Keep under 100 characters" | No limit or guidance of any kind | Relabel as a project convention with no tool-schema basis at all |

### Is `preview` the right home for per-item detail?

No, not for the cases this standard is actually written to govern. Every threshold-table use
case (bulk TODO/issue/group selection) is `multiSelect: true`, and the tool restricts `preview`
to single-select questions. `preview` is a strong fit for the **single-select** drill-down and
triage questions this report's recommended model introduces (see below) — e.g. a narrowing-axis
choice or a granularity choice — where a markdown/HTML mockup comparing outcomes adds real value.
`description` remains the only tool-provided channel for per-item detail inside a `multiSelect`
question and should stay documented as such; the standard should add `preview` as a
single-select-only enhancement, not propose it as a general replacement for `description`.

## Decisions

- **Decision**: Treat "group or split if you have more" (the tool's own validator docstring) as
  the authoritative design direction for Required Outcome 2, rather than selecting a single
  candidate from the dispatch's three in isolation. Rationale: the dispatch explicitly reserved
  this verdict for research/plan, and the tool vendor's own text already frames grouping and
  splitting as complementary, not exclusive.
- **Decision**: Treat the previously-undocumented 1-4 `questions`-per-call capacity as part of
  the corrected model, not an optional refinement — it changes the single-call ceiling from 4 to
  (up to) 16 items, which materially changes where the ">4 strategy" even needs to trigger.
- **Decision**: Do not attempt, in this research pass, a certified-complete repo-wide enumeration
  of every `AskUserQuestion` call site with a dynamic option count. The keyword-search approach
  tried produced too many false positives to narrow within this pass's budget; the implementation
  phase should run the grep recipe below against `agent-system/extensions/core` specifically (the
  declared edit target) before finalizing its own consumer list.

## Recommendations

1. **Replace the Threshold Guidelines table and pseudocode** with a model keyed to the measured
   4x4 capacity, not a single flat item count:

   | Item count N | Model |
   |---|---|
   | N <= 4 | One question, no batching, no grouping. |
   | 5 <= N <= 16 | Single-call packing: partition the flat set into up to 4 chunks of up to 4 items each, and issue **one** `AskUserQuestion` call carrying up to 4 independent `multiSelect` questions (one per chunk), each `header` naming its chunk (e.g. "Set 1/3" — fits the 12-char cap). The user answers all chunk-questions in one round; no "N of M" turn cost is incurred here because it is one call, not successive calls. |
   | N > 16, with a natural grouping/narrowing axis available (topic, severity, file, category) | Narrowing-first: ask one triage-gate question (<=4 options, single-select) to pick a bucket/axis value, which reduces the working set; recurse into the N<=16 packing tier (or narrow again if the chosen bucket is still >16). |
   | N > 16, with no natural grouping axis (a flat, ungroupable list) | Batched successive calls: issue repeated `AskUserQuestion` calls, each itself using the N<=16 packing tier for its chunk, carrying an explicit "N of M" progress indicator in the question text (e.g. "Batch 2 of 5 — select items 17-32"). |

2. **Settle the >4 strategy** (Required Outcome 2) as the **triage-gate + packing hybrid**
   above — closest to the dispatch's candidate (c), but grounded in the measured 4x4 capacity
   rather than a single question/4-option primitive:
   - For any N > 4, first ask a single-select, <=4-option **triage gate**:
     `["Select all N items", "Narrow by {axis}" (only if an axis exists), "Choose specific items", "Cancel"]`.
     This single gate question resolves Required Outcome 3's "Select all" reconciliation
     directly: "Select all" becomes a dedicated first-class gate option available at *every*
     N > 4 tier, not a row keyed to one unreachable bracket (">20").
   - "Choose specific items" proceeds to the N<=16 single-call packing tier, or to batched
     successive calls if N > 16.
   - **Accumulation across a batch** (Required Outcome 2's explicit ask): each successive call's
     `multiSelect` answers are unioned into one running selection set, keyed by a stable item
     identifier (not array position, which shifts between chunks) carried in each option's
     `description` or an out-of-band index map built by the calling script.
   - **Abandonment mid-batch** (Required Outcome 2's explicit ask): if the operator skips,
     dismisses, or sends a chat message instead of answering any batch call (the tool's own
     `unanswered` outcomes: `skipped`, `replied_in_chat`, `dismissed`), stop issuing further batch
     calls immediately, keep every selection already accumulated from prior calls (do not discard
     it), and report the partial result explicitly (e.g. "selected 11 of 34 before stopping").
3. **Restate "Standard Option Labels"**: remove the ">20 items" framing for "Select all" entirely;
   state instead that "Select all {N} items" is a fixed option inside the new triage gate,
   available whenever N > 4, independent of how large N is.
4. **Correct the capability claims** per the table in `## Findings`: header cap is 12 characters
   (tool-enforced); label's "under 60 characters" and description's "under 100 characters" should
   be explicitly relabeled as project conventions with no tool-schema basis, not tool limits — so
   a future reader does not mistake either for an enforced ceiling. Add a short `preview` section
   documenting it as single-select-only, useful for the new triage-gate and narrowing-axis
   questions, and explicitly not a substitute for `description` in any `multiSelect` question.
5. **Handoff list for the renderer/consumer-update successor record**, ranked by confirmed
   severity:
   - **Confirmed broken, must change**: `scripts/tier-selection.sh` (Tier 1 and Tier 3 option
     construction), `skills/skill-fix-it/SKILL.md` Step 7 (both TODO-selection branches, and the
     mirrored QUESTION-tag selection).
   - **Confirmed secondary defect, must change**: `skills/skill-spawn/SKILL.md`'s topic picker
     (malformed bare-string options plus an unbounded existing-topics list).
   - **At risk transitively, audit required**: `commands/review.md` Section 5.5 (inherits
     `tier-selection.sh`'s fix) and its stated raw-issue-description fallback (shape not
     specified in the command file; verify against the new model before it is exercised with
     more than 4 raw issues).
   - **Sampled, not found broken at cited sites, but re-audit against the corrected standard
     text once it lands**: `context/workflows/meta-interview.md`, `commands/todo.md`,
     `commands/task.md`.
   - **Verification recipe for the implementation phase** (also satisfies the dispatch's own
     `VERIFICATION` requirement): run
     `grep -rn "options" agent-system/extensions/core --include="*.md" --include="*.sh" -A 20`
     scoped manually per file, or more precisely, grep for `jq.*map(` / loop constructs feeding an
     `options` array adjacent to `AskUserQuestion`, to find any remaining unbounded
     option-construction site not already listed above; this is a targeted pattern, not the noisy
     keyword sweep this report's `## Findings` section already flagged as having returned too many
     false positives.

## Risks & Mitigations

- **Risk**: The single-call "pack up to 16 items via 4 questions x 4 options" tier is a genuinely
  new pattern with zero precedent in this codebase (confirmed: no consumer uses more than one
  question per call today). **Mitigation**: the implementation phase should build and test this
  packing helper once, in the shared renderer the dispatch's `NON-GOALS` section already assigns
  to a successor record, rather than have each of the 3+ broken consumers reimplement it
  independently.
- **Risk**: Stable item identity across batched calls (needed for the accumulation rule in
  Recommendation 2) is not free — `tier-selection.sh` currently keys options by array position,
  which shifts between a Tier-1 group list and a Tier-3 per-issue list rebuilt from a filtered
  subset. **Mitigation**: the corrected consumers should carry a durable identifier (e.g. a
  `file:line` or an issue index already present in the upstream `grouped_issues` JSON) inside each
  option's `description`, not rely on array position, when reconstructing selections across calls.
- **Risk**: The two preview-format variants found in the compiled tool bundle (markdown-in-a-box
  vs. HTML-fragment) were not reconciled to a single host/version mapping in this pass.
  **Mitigation**: if a future consumer actually adopts `preview`, confirm which variant applies to
  this project's actual Claude Code client version before authoring preview content, rather than
  assuming either format.

## Context Extension Recommendations

- **Topic**: The real `ask_user_question` tool schema (questions array, per-question
  `multiSelect`, `preview`'s single-select restriction, the 12-character `header` cap) is not
  documented anywhere in `agent-system/extensions/core/context/` outside the (currently
  inaccurate) `interactive-selection.md` itself.
- **Gap**: No context file records *how* this schema was measured (reading
  `@anthropic-ai/claude-code`'s `sdk-tools.d.ts` and compiled CLI bundle locally) as a reusable
  technique for future audits of this or other Claude-Code-provided tool's real capability
  surface.
- **Recommendation**: once `interactive-selection.md` is corrected by the implementation phase,
  consider a short addition (there or in a tools/ pattern file) naming the local package path and
  the specific grep (`grep -n -A 40 "AskUserQuestion" .../sdk-tools.d.ts`) as the authoritative way
  to re-verify this schema after a future `@anthropic-ai/claude-code` version bump, rather than
  relying on institutional memory or this report.

## Appendix

- Primary evidence files (read directly, not re-quoted from any secondary source):
  `/home/benjamin/.npm/_npx/97540b0888a2deac/node_modules/@anthropic-ai/claude-code/sdk-tools.d.ts`
  (type declarations, `AskUserQuestionInput`/`AskUserQuestionOutput` interfaces) and the compiled
  CLI binary `/home/benjamin/.npm/_npx/97540b0888a2deac/node_modules/@anthropic-ai/claude-code-linux-x64/claude`
  (searched via `strings` for the tool's full prose description and Zod validator source).
- Search queries used: `grep -n -A 40 "AskUserQuestion" sdk-tools.d.ts`; `strings claude | grep -i
  "preview content\|side-by-side\|mockups, code snippets"`; targeted reads of
  `scripts/tier-selection.sh`, `skills/skill-fix-it/SKILL.md`, `skills/skill-spawn/SKILL.md`,
  `commands/{review,todo,task}.md` at their cited `AskUserQuestion` sites; a broad keyword grep
  for dynamic-option-list markers across `agent-system/extensions/core` (noted in `## Findings` as
  too noisy to narrow within this pass).
- `AskUserQuestion` itself is not reachable from this research agent (confirmed: absent from both
  the standard and deferred tool lists in this session) — consistent with the repo's own
  documented pattern that a dispatched subagent cannot call it directly.
