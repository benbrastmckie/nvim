# Research Report: Shared AskUserQuestion Option Renderer

- **Task**: 581 - Extract one shared AskUserQuestion option renderer and adopt it across all four selection surfaces
- **Started**: 2026-11-29T00:00:00Z
- **Completed**: 2026-11-29T00:00:00Z
- **Effort**: Research only (~2 hours)
- **Dependencies**: Precondition task (interactive-selection threshold-model record) is COMPLETED — see Findings
- **Sources/Inputs**:
  - `agent-system/extensions/core/context/standards/interactive-selection.md` (corrected standard, current text)
  - `agent-system/extensions/core/scripts/tier-selection.sh` (tier-1 jq builder, tier-2, tier-3 Python builder)
  - `agent-system/extensions/core/scripts/issue-grouping.sh` (upstream producer of tier-selection.sh's input fields)
  - `agent-system/extensions/core/skills/skill-fix-it/SKILL.md` (Step 7 / 7.5 / 7.6 / 7.7)
  - `agent-system/extensions/core/context/workflows/meta-interview.md` (Stage 3.5.5/3.5.6)
  - `agent-system/extensions/core/skills/skill-spawn/SKILL.md` (topic picker, Stage 9.6, Stage 10/11)
  - `agent-system/extensions/core/context/patterns/topic-assignment-pattern.md`
  - `agent-system/extensions/core/context/formats/command-output.md`, `commands/review.md`
  - `agent-system/extensions/core/scripts/lib/` directory listing and `common.sh`/`task-classification-lib.sh` (shared-library conventions)
  - `agent-system/extensions/core/scripts/check-task-references.sh` (lint-pairing-a-convention precedent)
  - `specs/580_interactive_selection_option_ceiling/` (predecessor record: report, plan, consumer-handoff)
  - `specs/484_collapse_perpath_scope_excursion_issue_rows_into_o/` (archived; checked against this task's non-goal #3)
  - `specs/492_corroboration_gated_backlog_prompt/` (`.return-meta.json`; checked for file overlap)
  - `specs/state.json`, `specs/TODO.md` (live task-status lookups)
  - Direct `jq` version probe (`jq-1.8.2`) confirming `import`/`include`/`-L` module support
- **Artifacts**: this report (`specs/581_shared_askuserquestion_option_renderer/reports/01_shared-option-renderer-research.md`)
- **Standards**: report-format.md, status-markers.md, artifact-management.md, tasks.md
- **Landing Target**: existing source-store paths under `agent-system/extensions/core/` — a new
  `scripts/lib/option-render.jq` (and, if the plan phase confirms a bash entry point is also
  needed, a thin `scripts/lib/option-render-lib.sh` wrapper), an appended section in
  `context/standards/interactive-selection.md`, edits to `scripts/tier-selection.sh`,
  `skills/skill-fix-it/SKILL.md`, `context/workflows/meta-interview.md`, and
  `skills/skill-spawn/SKILL.md`, plus registration in `manifest.json`'s `provides.scripts` and
  (if a lint is built) a new `check-option-rendering.sh` wired into `verify-deploy.sh`'s fast-gate
  battery. No new task directory is implied; this is the plan phase's edit target for task 581
  itself.

## Executive Summary

- The precondition is satisfied: the interactive-selection threshold-model record is
  **COMPLETED**, left the corrected model in `interactive-selection.md`, and produced a
  `consumer-handoff.md` enumerating every over-4-option site. That handoff's scope (ceiling
  adoption) is explicitly **not** this task's job — this task is the render-FORMAT helper only.
- All five defect sites named in the dispatch are still live and reproduce exactly as described:
  tier-1's label/description redundancy and pipe-wrapped file dump, tier-3's bare 60-char
  character-slice label and lowercase lone-word severity with per-item `From: {group}` repeats,
  skill-fix-it's 50-char truncation width (a different number than tier-3's 60) with no
  severity/tag-type in its description, and meta-interview's literal `"Item 1"`/`"Item 2"`
  placeholders.
- The project's own pre-existing convention for severity casing is **Title Case** (`Critical:`,
  `High:`, `Medium:`, `Low:` — confirmed in `command-output.md` and `commands/review.md`), not
  tier-3's lowercase single word. The helper should canonicalize on Title Case, which also makes
  tier-1's casing (already Title Case) the one that needs no change.
- The installed `jq` (1.8.2) supports `import`/`include`/`-L` module loading, so a single
  genuine `.jq` library file can serve every jq-based call site; jq cannot invoke an external
  Python process, so the real cross-language-duplication fix is retiring tier-3's inline Python
  heredoc in favor of jq, not merely parameterizing both independently.
- The three markdown-authored sites (skill-fix-it, meta-interview, skill-spawn) have no
  execution engine — an agent reads and manually follows the prose. The helper for those sites
  can only be a **documented convention** (an appended section of `interactive-selection.md`),
  which the dispatch's own instruction says should be paired with a lint if it cannot otherwise
  be mechanically enforced; this repo already has an established lint-plus-shared-pattern-library
  pairing (`check-task-references.sh` / `task-reference-patterns.sh`) to model a new
  `check-option-rendering.sh` on.
- Non-goal #3's premise does not hold on re-derivation: the "open record" named there
  (`collapse_perpath_scope_excursion_issue_rows_into_o`, task 484) is **completed and archived**,
  and its own summary shows it edited `git-commit-phase.sh`/`git-commit-scoped.sh`'s unrelated
  `issue-record.sh` "scope excursion" class — it never touched `scripts/issue-grouping.sh`. No
  currently open or completed task changes `issue-grouping.sh`'s field shape; the fields
  `tier-selection.sh` consumes today (`severity`, `file_path`, `line`, `file_list`,
  `severity_breakdown`, `item_count`) are stable for this task to build against.
- Non-goal #2's premise is **stale but resolved favorably**: `corroboration_gated_backlog_prompt`
  (task 492) is now `completed`, and its modified-file list already includes
  `skill-fix-it/SKILL.md`, `skill-spawn/SKILL.md`, and `meta-interview.md` — the same three
  markdown sites this task touches. Because 492 already landed, the sequencing concern the
  dispatch raised ("serialize the two... add the dependency edge") is moot: there is no longer an
  open sibling record to edge against. This task's edits build on the current, post-492 text of
  those three files (confirmed read directly, not assumed).
- `skill-spawn/SKILL.md`'s topic-picker bug (bare-string options, violating the tool's
  `{label, description}` object requirement) is a **drift defect**, not a missing feature: the
  canonical `topic-assignment-pattern.md` already specifies the correct object-shaped JSON at its
  own Step 2 and explicitly states it replaces inline implementations — skill-spawn's copy simply
  never got migrated to reference it. Fixing this is a small, low-risk edit, separate from (but
  bundled under) this task's "adopt the helper at skill-spawn" outcome.

## Context & Scope

This is the render-FORMAT companion to the threshold/ceiling-model record (task 580, completed).
Scope is bounded to: (1) building one shared option-rendering helper that defines severity
vocabulary, location format, truncation width/algorithm, label style, and description style; (2)
adopting it at `tier-selection.sh` (tier-1, tier-3), `skill-fix-it/SKILL.md` Step 7,
`context/workflows/meta-interview.md`, and `skill-spawn/SKILL.md`; (3) adding a selection step to
`skill-spawn` so its `new_tasks[]` proposals get the same review affordance the other two
proposal surfaces (fix-it, meta-interview) already have; (4) removing the per-option repetition
of a group label once a question's own text already states it. Explicitly out of scope: the >4
option ceiling / batching-vs-narrowing strategy (owned by the completed threshold-model record,
whose `consumer-handoff.md` is the separate adoption backlog for that half); the backlog-prompt
firing condition and Fold-Into-Existing remediation (owned by the now-completed
`corroboration_gated_backlog_prompt`); and `issue-grouping.sh`'s per-path issue-row shape
(confirmed below — no live or completed record changes it).

## Findings

### Precondition status

- `specs/580_interactive_selection_option_ceiling/` is `[COMPLETED]` in `specs/TODO.md` (line
  4618-4626) with research/plan/summary artifacts all present. `interactive-selection.md` now
  states the corrected two-axis capacity model (1-4 questions x 2-4 options), the triage-gate
  `## Threshold Guidelines`, and an explicit `## Preview Field` ruling: `preview` is
  **single-select only** and is **not a substitute for `description`** — `description` remains
  the only per-item detail channel inside a `multiSelect` question. This settles the dispatch's
  named open question ("whether per-item detail belongs in `description` or `preview`") in favor
  of `description`, because every one of the five defect sites listed in this dispatch is itself
  a `multiSelect` (or, for skill-spawn's single-select topic/granularity questions, a case where
  per-item severity/location detail is not applicable anyway).
- `specs/580_.../records/consumer-handoff.md` is explicitly scoped to the ceiling/ADOPTION
  problem ("Collapsing per-path scope-excursion issue rows" aside — see below) and states "No
  consumer file was edited by this task" — i.e. none of the five render-format defects this
  dispatch targets were touched by 580. No overlap risk from that record.

### The four/five render defects, re-confirmed at current line positions

1. **`scripts/tier-selection.sh` tier-1** (jq builder, `OPTIONS=$(echo "$GROUPED_ISSUES" | jq '...`
   block): label is `"[Group] " + label + " (" + count + " issues)"`; description concatenates a
   Title-Case severity comma-list (`Critical: 2, High: 1`) with `" | Files: " + first-3-joined +
   "..."` when the group has more than 3 files. The count is stated in both the label and,
   implicitly, via the severity breakdown in the description — the breakdown is additive
   information (not pure redundancy), but the standard's own "Avoid redundancy with label" rule
   is still violated structurally because nothing in the shared code enforces it; it happens to
   read acceptably here only by authoring care.
2. **`scripts/tier-selection.sh` tier-3** (Python heredoc building Tier-3 manual-issue options):
   `label = description[:60] + ("..." if len(description) > 60 else "")` — a **hard character
   slice**, confirmed to have no word-boundary logic anywhere in the heredoc. `desc_str =
   f"{severity} | {loc} | From: {group_label}"` — `severity` is whatever case the upstream
   `issue.get("severity", "low")` field carries (lowercase in `issue-grouping.sh`'s own schema
   comment: `"severity": "critical" | "high" | "medium" | "low"`), so this renders lowercase,
   diverging from tier-1's Title Case and from the project-wide convention in
   `command-output.md`/`commands/review.md` (`- Critical: 1`, `- High: 3`, Title Case). Every
   option in a multi-group Tier-3 list repeats `From: {group_label}` verbatim per item even
   though Tier 1 already established which groups are in play.
3. **`skills/skill-fix-it/SKILL.md` Step 7** ("Standard Case" and "Large Number of TODOs"
   branches, and Step 7.6 by explicit cross-reference): label template is `"{content truncated to
   50 chars}"` — **50**, not tier-3's 60, for the same conceptual "preview the item" role.
   Description is a bare `"{file}:{line}"` with no severity or tag-type at all, so a mixed
   FIX:/NOTE:/TODO:/QUESTION: selection list (fix-it tasks can include both FIX: and NOTE: tags
   per Step 6's multi-type selection) gives the operator no way to tell tag kind apart from the
   label text alone.
4. **`context/workflows/meta-interview.md` Stage 3.5.6** ("Customize groupings" Tier-2
   multiSelect picker): `{"label": "{task_1_title}", "description": "Item 1"}` — confirmed still
   present verbatim at the current text (not touched by the completed
   `corroboration_gated_backlog_prompt` task, which edited a different section of this same
   file). `"Item N"` carries zero information beyond position, which — per
   `interactive-selection.md`'s own Accumulation Rule — is exactly the kind of position-keyed
   value this document separately warns is unstable across a narrowed/rebuilt list.
5. **`skills/skill-spawn/SKILL.md` topic picker** (~line 70-76): `"options": ["<existing-topic-1>",
   "<existing-topic-2>", "New topic..."]` — bare strings, not `{label, description}` objects. This
   is a secondary defect by omission, not named among the dispatch's primary five, but it sits on
   the one AskUserQuestion call this flow has and is cheap to fix alongside the other skill-spawn
   work (see "Topic-picker bug is drift, not a missing feature" below).

### Severity/location/label/description canonical shapes to standardize on

- **Severity vocabulary and casing**: canonicalize on Title Case (`Critical`, `High`, `Medium`,
  `Low`) matching the ALREADY-DOMINANT convention in `command-output.md` and `commands/review.md`
  (both outside the AskUserQuestion renderers) — tier-1 already conforms; tier-3 and
  skill-fix-it (which currently omits severity) are the ones that change.
- **Location format**: item-level location is `{file}:{line}` (bare colon, no brackets) —
  already the convention at tier-3 and skill-fix-it; keep it. Tier-1's "Files: a, b, c..." is a
  structurally different, GROUP-level summary (multiple files for a whole group, not one item's
  location) and should remain a distinct helper function rather than being forced into the
  item-level shape — document both shapes side by side so a future reader does not mistake the
  difference for inconsistency.
- **Truncation width and algorithm**: ONE width, with **word-boundary** truncation (never a bare
  character slice). `interactive-selection.md`'s own `## Label Format Guidelines` already
  recommends "under 60 characters" as the project convention — adopt **60**, not fix-it's 50, so
  tier-3 needs no width change (only the slice-vs-word-boundary algorithm fix) and only
  skill-fix-it's number changes. Ellipsis marker: ASCII `"..."` (already used by tier-1 and
  tier-3), not a Unicode `"…"` — consistent with the project's
  character-encoding/emoji policy preferring plain ASCII over decorative Unicode.
- **Label style**: short, imperative or descriptive-noun phrase (already `interactive-selection.md`'s
  `## Label Format Guidelines` table) — the helper's label function is the truncation function
  above, applied to whatever short phrase the caller already has (an issue description, a task
  title); it does not invent new label content.
- **Description style**: single-clause, informative detail that does not restate the label;
  `interactive-selection.md` already recommends "under 100 characters" and "Avoid redundancy with
  label." The helper's description function composes severity + location (or whatever
  site-specific detail fields exist) with a single `|` separator, consistent with tier-1/tier-3's
  existing separator choice, and omits the `From: {group}` clause whenever the calling site's own
  question text already names the group (see "Dropping per-option group repetition" below).

### Dropping per-option group repetition (Required Outcome 5)

- Tier-3 and the group-repeating pattern it exemplifies only need the `From: {group_label}`
  clause when more than one group is live in the flattened list. When Tier 1 narrowed the
  selection to exactly one group, the group is already fully determined — stating it in the
  Tier-3 question text itself (e.g. `"Select individual issues from {group_label} to create as
  tasks:"`) and dropping the per-item `From:` clause entirely is a clean, unconditional win with
  no information loss.
- When Tier 1's selection spans multiple groups, a per-item group tag is still the only way the
  operator can tell which group an item in the flattened Tier-3 list came from — this case cannot
  simply drop the clause without a replacement. Two credible options, neither adopted here (a
  plan-phase decision, not a research-settled one): (a) keep a compact per-item group tag only in
  the multi-group case (single clause, abbreviated, e.g. the group's own short label rather than
  its full sentence), or (b) once a future ceiling-adoption pass chunks Tier 3 into the
  packed-call tier's multiple `multiSelect` questions, set each chunk's own `question`/`header` to
  name its dominant group, extending the "state it once in the question" principle to the
  chunk level instead of the whole call. Recommendation: (a) now, with a note pointing at (b) as
  the natural follow-up once ceiling adoption reaches tier-selection.sh (a separate, already-owned
  backlog item per `consumer-handoff.md`).
- skill-fix-it and meta-interview do not currently have a comparable per-option group-label
  repetition to drop (fix-it's Step 7 options show no group field at all; meta-interview's
  "Item N" placeholder is a different defect, replaced per the next section). The "drop
  repetition" outcome is therefore substantially a `tier-selection.sh`-specific fix, not a
  change needed at every site.

### Meta-interview's "Item N" replacement content

- The Tier-2 "Customize groupings" picker operates over already-known task proposals (title +
  description), not fix-it-style issues with severity/file/line — there is no severity or
  location field to render here. The natural replacement for the `"Item N"` placeholder is a
  **truncated, single-clause summary of the task's own description** field, produced by the same
  truncation function the helper defines (width 60, word-boundary), which both reuses the shared
  primitive and gives genuinely distinguishing content instead of a position index.

### One option-rendering helper: form and justification

- **Two code call sites** (`tier-selection.sh` tier-1 is pure `jq`; tier-3 is a Python heredoc
  embedded in the same bash script) are implemented in **different languages today** — this, not
  merely "no shared code," is the direct cause of the tier-1/tier-3 divergence: whoever touches
  one has no shared artifact to change that the other would pick up.
- Measured directly in this environment: the installed `jq` is version 1.8.2, and its
  `import "<name>" as <alias>;`/`include "<name>";` directives (with `-L <search-dir>`) work for
  a locally-authored `.jq` module file (verified with a throwaway test module). This makes a
  **single real `.jq` library** (e.g. `scripts/lib/option-render.jq`, defining
  `severity_label`, `item_location`, `group_file_list`, `truncate_label(width)`, and an assembled
  `render_option(...)` convenience function) a genuine option, not merely an aspiration — jq
  modules, unlike ad hoc inline filters, are a real, loadable unit of shared code.
- jq cannot invoke an external process, so a `.jq` module cannot by itself be called from
  tier-3's Python heredoc. The two credible resolutions: (a) **retire tier-3's Python heredoc in
  favor of jq**, so both call sites load the same `.jq` module — the stronger fix, because it
  eliminates the cross-language duplication at its root rather than re-duplicating the same
  formatting rules in a second language; or (b) keep Python at tier-3 and give it its own
  formatting implementation that is required (by a lint, since nothing mechanical otherwise ties
  two languages together) to match the `.jq` module's output byte-for-byte on shared test
  fixtures. (a) is the stronger recommendation — Tier-3's existing Python logic (iterate selected
  group indices, flatten their `items[]`, build one option per item) is straightforward `jq`
  (`.[] | select(...) | .items[] | {...}` with the selected-indices array passed via `--argjson`),
  so there is no capability tier-3 needs that Python uniquely provides.
- **Three markdown-authored sites** (`skill-fix-it/SKILL.md`, `meta-interview.md`,
  `skill-spawn/SKILL.md`) have no execution engine at all — they are read and manually followed by
  an agent constructing a real `AskUserQuestion` tool call at runtime. A `.jq` module cannot be
  "called" from prose. For these, the helper can only be a **documented convention**: an appended
  section of `interactive-selection.md` (the standard these three sites already point readers at)
  stating the exact severity vocabulary, location format, truncation width/algorithm, and
  anti-redundancy rule in one place, which each site's own template text follows by citation
  rather than restatement — matching this codebase's established "cite by section name, do not
  restate" convention already used throughout `interactive-selection.md` itself (e.g. its own
  pointer to `consumer-handoff.md`).
- The dispatch's own instruction — "A convention that cannot be mechanically enforced should be
  paired with a lint, or rejected in favor of code" — has a concrete, already-proven model in
  this repository: `scripts/check-task-references.sh` (a repo-wide lint) paired with
  `scripts/lib/task-reference-patterns.sh` (the shared pattern/exemption library both the lint
  and a write-time hook consume), the same structure `check-record-versioning.sh` /
  `record-version-patterns.sh` repeats for a different rule. A `check-option-rendering.sh` lint
  modeled on this pair — scanning the three markdown sites (and, as a cross-check, the rendered
  jq/bash output at the two code sites) for a bare character-slice pattern
  (`description[:N]`/`.[0:N]` with no accompanying word-boundary logic), an inconsistent
  truncation width literal, or lowercase severity tokens — is mechanically feasible, and the
  dispatch's verification bullet ("a repo-wide grep finds no second definition... outside the
  helper") is close to this lint's natural implementation. Wiring it into `verify-deploy.sh`'s
  fast-gate battery (the pattern `check-task-references.sh` already follows there) is the
  established integration point; exact wiring is a plan-phase decision.
- **Recommendation**: build BOTH — the `.jq` module as the single executable source of truth for
  the two code sites, and the appended `interactive-selection.md` convention (citing the module's
  exact rules, e.g. by giving the module's defined constants literal values in prose) as the
  single textual source of truth the three markdown sites copy from, paired with a
  `check-option-rendering.sh` lint that at minimum catches width-literal drift and bare
  character-slice patterns across all five sites. This satisfies the dispatch's own framing
  ("a shell/jq library... a documented convention... or both") directly.

### Topic-picker bug is drift, not a missing feature

- `context/patterns/topic-assignment-pattern.md` already defines the CORRECT object-shaped
  `options` JSON (`{"label": "<existing-topic-1>", "description": "Existing topic"}`, etc.) at
  its own "Step 2: Show picker," and its header states plainly: "This document and
  `manage-topics.sh` replace all inline implementations." `skill-spawn/SKILL.md`'s own copy
  (bare strings) was never migrated to match — a drift defect, not something this task needs to
  design from scratch. Low-risk fix: replace the stale inline JSON in `skill-spawn/SKILL.md` with
  a direct reference to `topic-assignment-pattern.md`'s Step 2 (or copy its current, correct
  JSON verbatim), consistent with how the rest of that document's Mode A is already invoked by
  reference a few lines above the broken inline block.

### Skill-spawn needs a genuine selection step (Required Outcome 4)

- Confirmed directly in `skill-spawn/SKILL.md`: Stage 9.6 (Backlog Reconciliation Check) computes
  a corroboration verdict per proposal and explicitly states "skill-spawn's postflight has no
  interactive confirmation gate of its own (it creates the spawn-agent-proposed follow-up tasks
  directly)... this check does NOT invent one" — the verdict is surfaced only in the Stage 17
  return summary, after the tasks already exist. Stage 10/11 then creates directories and writes
  every `new_tasks[]` entry to `state.json` via `state-write.sh` with no preceding
  `AskUserQuestion` at all. This is the one proposal surface the dispatch flags as presenting "no
  list at all" for review before landing.
- `skill-fix-it` and `meta-interview` both already gate their respective task-proposal lists
  behind an `AskUserQuestion` (fix-it's Step 7 selection; meta-interview's Stage 3.5.5/3.5.6
  consolidation picker) before anything is created. Giving skill-spawn parity means inserting an
  `AskUserQuestion` between Stage 9.6 (verdict computed) and Stage 10 (directories created) /
  Stage 11 (state written) — before any task is materialized, not after.
- **Design choice (flagged for the plan, not fully settled here)**: should spawn's proposal
  review route through the SAME tiered flow `tier-selection.sh` implements, or a simpler
  single-question confirm? Reasoning for a **simpler confirm**, not the full tiered machinery:
  spawn's `new_tasks[]` list is typically small (a handful of follow-up tasks per blocker
  analysis, not dozens of fix-it tags or review issues), it already carries a per-proposal
  corroboration verdict (Stage 9.6) that a tiered group/granularity split has no obvious analogue
  for, and the existing dependency-ordering/topological-sort machinery around `new_tasks[]`
  assumes the full set is known before Stage 10 runs — a narrowing tier that removes proposals
  mid-flow would have to re-run that ordering, adding complexity with no evidence of a real need
  at today's observed list sizes. Recommend a single `multiSelect` confirm question (using this
  task's shared helper for each option's label/description, composed from `title` + a truncated
  `description` + the Stage 9.6 corroboration verdict when `prompt: true`), with the `>4`-item
  case falling back to the same triage-gate/packing tiers `interactive-selection.md` already
  defines generically — i.e., reuse the GENERIC threshold machinery (already specified,
  independent of tier-selection.sh's specific issue-grouping domain) rather than building a
  parallel bespoke tiered flow.

### Non-goal #2 (backlog-prompt overlap) is resolved, not merely stale

- `specs/492_corroboration_gated_backlog_prompt/` is `status: "completed"` in `specs/state.json`
  and its `.return-meta.json` `modified_files` list already includes
  `skills/skill-fix-it/SKILL.md`, `skills/skill-spawn/SKILL.md`, and
  `context/workflows/meta-interview.md` — the exact three markdown sites named in this dispatch's
  non-goal #2 as the overlap risk. Because that record has already landed, there is no longer an
  open sibling task to add a dependency edge against; the sequencing concern the dispatch raised
  is satisfied by ordering-in-time rather than a declared edge. This task's own reads of the three
  files above are of their CURRENT, post-492 text (not the 18-day-old description's premise), so
  no stale-content risk remains either.

### Non-goal #3 (issue-grouping.sh overlap) does not hold on re-derivation

- The dispatch's non-goal #3 names "Collapsing per-path scope-excursion issue rows (which also
  edits scripts/issue-grouping.sh...)" as owned by "its own open record." Traced directly:
  `collapse_perpath_scope_excursion_issue_rows_into_o` (task 484) is `status: "completed"` and
  archived (`specs/archive/484_collapse_perpath_scope_excursion_issue_rows_into_o/`). Its own
  implementation summary is explicit about what it touched:
  `scripts/lib/scope-excursion-record-lib.sh` (new), `git-commit-phase.sh`,
  `git-commit-scoped.sh`, their test suites, `manifest.json`, `git-staging-scope.md`, and
  `issue-log.md` — the `"scope excursion"` **issue class** (a git-workflow territory-drop
  classification recorded via `issue-record.sh`), which only superficially shares wording with
  this dispatch's "per-path issue rows" concern. It never names or touches
  `scripts/issue-grouping.sh` (the `/review`-pipeline script that groups code-review/roadmap
  findings into `severity_breakdown`/`file_list` for `tier-selection.sh` to consume) anywhere in
  its summary's "What Changed" list.
- A repo-wide grep of `specs/TODO.md` for `issue-grouping.sh` finds only this task's (581's) own
  entry — no other currently open or completed task's title or description references that
  script. The fields `tier-selection.sh` reads today (`severity`, `priority`, `file_path`,
  `line`, group-level `severity_breakdown`, `file_list`, `item_count`) are therefore the stable
  basis to build the render helper against; no pending record-shape change is in flight to
  coordinate with.

## Decisions

- **Severity casing**: canonicalize on Title Case (`Critical`/`High`/`Medium`/`Low`), matching
  the pre-existing, dominant project convention in `command-output.md`/`commands/review.md`; this
  makes tier-1 already-conformant and fixes tier-3/skill-fix-it.
- **Item-level location format**: `{file}:{line}` (bare colon); group-level file-list summaries
  (tier-1's `"Files: ..."`) are a distinct, intentionally separate format, documented alongside
  rather than unified with the item-level one.
- **Truncation width**: 60 characters (matches `interactive-selection.md`'s existing "under 60"
  label guidance and tier-3's current width), with mandatory word-boundary truncation and ASCII
  `"..."` ellipsis; skill-fix-it's 50-char width is the one that changes.
- **Preview field**: not used for per-item detail in any of the five multiSelect-dominated sites
  in scope; `description` remains the per-item detail channel, per the already-completed
  threshold-model record's own ruling.
- **Helper form**: both a real `.jq` module (`scripts/lib/option-render.jq`, loaded via jq's
  `-L`/`import`) as the executable source of truth for the two code call sites, and an appended
  convention section in `interactive-selection.md` as the textual source of truth the three
  markdown-authored sites cite — paired with a `check-option-rendering.sh` lint modeled on
  `check-task-references.sh`/`task-reference-patterns.sh`.
- **Tier-3 Python retirement**: recommend converting tier-3's Python heredoc to `jq` so both
  `tier-selection.sh` call sites load the identical `.jq` module, rather than maintaining
  parallel formatting logic in two languages reconciled only by a lint.
- **Skill-spawn selection step shape**: a single `multiSelect` confirm question over
  `new_tasks[]` (each option built from the shared helper, folding in the Stage 9.6
  corroboration verdict), falling back to `interactive-selection.md`'s already-defined generic
  threshold machinery above 4 proposals — not a new, bespoke tiered flow mirroring
  `tier-selection.sh`'s issue-specific tiers.
- **Group-label repetition**: drop unconditionally when Tier 3 (or an analogous flattened list)
  covers exactly one group, stating the group once in the question text instead; retain a
  compact per-item tag only in the genuinely multi-group case, with the longer-term fix (naming
  the group in each packed-call chunk's own header once ceiling adoption reaches
  `tier-selection.sh`) left as a noted follow-up rather than designed here.
- **Non-goal #2 and #3 scoping**: both treated as resolved/non-blocking for this task — #2
  because its record (492) already landed on the current text of all three shared markdown
  files; #3 because re-derivation shows the named record never touched `issue-grouping.sh`
  at all, and no other record does either.

## Recommendations

1. Author `scripts/lib/option-render.jq` (jq module: `severity_label`, `item_location`,
   `group_file_list`, `truncate_label(60)`, `render_option`) and repoint `tier-selection.sh`'s
   tier-1 jq pipeline at it via `import`/`include`; convert tier-3's Python heredoc to `jq`
   against the same module (eliminates the only cross-language duplication in scope).
2. Append a "## Option Rendering Helper" section to `interactive-selection.md` stating the exact
   severity vocabulary/casing, the two location formats (item-level vs. group-level) side by
   side, the 60-character/word-boundary truncation rule, and the anti-redundancy rule for
   descriptions — written once, cited by the three markdown sites rather than restated.
3. Update `skill-fix-it/SKILL.md` Step 7 (both branches) and Step 7.6's cross-reference to the
   new 60-char/word-boundary truncation and to include severity + tag-type in each option's
   description, citing the new standard section rather than re-describing it inline.
4. Replace `meta-interview.md`'s `"Item N"` placeholders with a truncated (60-char,
   word-boundary) single-clause summary of each item's own description, using the shared
   convention.
5. Fix `skill-spawn/SKILL.md`'s topic-picker bare-string options by referencing
   `topic-assignment-pattern.md`'s own already-correct Step 2 JSON (a drift fix, not new design),
   and add the new `multiSelect` confirmation step between Stage 9.6 and Stage 10/11 using the
   shared helper plus the Stage 9.6 corroboration verdict per option.
6. Build `check-option-rendering.sh` (paired with a small `option-render-patterns.sh` if the
   checks need shared regex/width constants), modeled directly on
   `check-task-references.sh`/`task-reference-patterns.sh`, scanning for drifted truncation
   widths, bare character-slice patterns, and non-Title-Case severity tokens across all five
   sites; wire it into `verify-deploy.sh`'s fast-gate battery following that same precedent.
7. Register any new script files in `manifest.json`'s `provides.scripts`, matching the pattern
   the completed task 484 followed for its own new library file.
8. Treat the multi-group "From: {group}" repetition in Tier 3 as resolved only for the
   single-group case in this task; leave the multi-group per-item tag in place (shortened to the
   shared helper's compact form) and record the packed-call-chunk-header idea as an explicit
   follow-up note rather than designing it now, since it depends on a ceiling-adoption change
   this task does not make.

## Risks & Mitigations

- **Risk**: converting tier-3 from Python to jq could be a larger behavioral change than it
  first appears if the Python heredoc has edge-case handling (e.g. `roadmap`-sourced items using
  `Phase {N}` instead of `severity`/`loc`) not obvious from a quick read.
  **Mitigation**: the plan phase should diff tier-3's full branch logic (both the `roadmap` and
  non-`roadmap` `desc_str` branches, confirmed present in the current heredoc) against the
  proposed jq rewrite with representative fixtures before removing the Python path, not just
  the common case shown in this report's Findings.
- **Risk**: a documented-convention-only fix for the three markdown sites can silently drift
  again after this task, exactly as it did before (fix-it's 50 vs. tier-3's 60 is itself evidence
  a standard with no mechanical check drifts).
  **Mitigation**: the lint (Recommendation 6) is not optional polish — build it in the same task,
  not deferred, per the dispatch's own instruction that an unenforceable convention "should be
  paired with a lint, or rejected in favor of code."
- **Risk**: skill-spawn's new selection step changes a currently-silent, always-succeeds creation
  path into one with a real decline/narrow branch, which touches the topological dependency-order
  and `task_num_map` construction in Stage 10/11 — a narrowed selection could leave dangling
  internal `dependencies` indices referencing a proposal the operator declined.
  **Mitigation**: the plan phase should specify that a declined proposal's index is pruned from
  `dependency_order`/`task_num_map` consistently, and that any surviving proposal whose declared
  `dependencies` include a declined index has that edge dropped (or the proposal itself is
  excluded) before Stage 10 runs — this is a correctness requirement of adding the step, not an
  implementation detail to improvise.
- **Risk**: jq module loading (`-L`/`import`) was verified only against the locally installed
  jq 1.8.2; if any CI or deploy environment pins an older jq lacking modern `import`/`include`
  support, the `.jq` module approach would silently fail to load there.
  **Mitigation**: the plan phase should check the minimum jq version this repository's deploy/CI
  environments guarantee (jq module support has existed since jq 1.5/1.6, so this is a low-risk
  but checkable assumption, not one to leave unverified).

## Context Extension Recommendations

- **Topic**: shared jq module conventions. **Gap**: nothing in `context/standards/` currently
  documents HOW to author or consume a `.jq` module (`-L`/`import`/`include`) in this codebase —
  every existing shared-logic precedent (`common.sh`, `task-classification-lib.sh`, etc.) is a
  sourced bash function library, not a jq module, so this task's `.jq` file would be a new
  pattern with no prior documentation to point future authors at. **Recommendation**: once this
  task's `.jq` module lands, add a short "jq Module Convention" note (search-dir resolution,
  naming, how a consumer loads it) to whatever standards file documents `scripts/lib/`
  conventions generally, so a future second jq module does not have to rediscover the mechanism
  from this task's own file alone.

## Appendix

### Re-derivation commands used

```bash
# Confirm jq module support (jq 1.8.2 in this environment):
cat > /tmp/opttest.jq <<'EOF'
def greet: "hi " + .;
EOF
jq -n -L /tmp 'import "opttest" as o; "x" | o::greet'   # => "hi x"
jq -n -L /tmp 'include "opttest"; "x" | greet'           # => "hi x"

# Confirm non-overlap of non-goal #3's named record with issue-grouping.sh:
grep -rl "issue-grouping.sh" specs/*/ 2>/dev/null
# -> only this task's own dispatch text; task 484's archived summary never names it.

# Confirm 492's completion and file overlap with the three markdown sites:
jq -r '.active_projects[] | select(.project_number==492) | .status' specs/state.json
# -> "completed"
```

### Current upstream fields (`issue-grouping.sh`) consumed by `tier-selection.sh`

Per-issue input: `file_path`, `line`, `severity` (`critical|high|medium|low`, lowercase),
`priority` (optional). Per-group output: `label`, `item_count`, `severity_breakdown`
(`{critical,high,medium,low}` counts), `file_list`, `items[]`. These are the fields the new
helper's severity/location functions should be designed against.
