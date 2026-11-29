# Implementation Plan: Shared AskUserQuestion Option Renderer

- **Task**: 581 - Extract one shared AskUserQuestion option renderer and adopt it across all four selection surfaces
- **Status**: [IMPLEMENTING]
- **Effort**: 9.5 hours
- **Dependencies**: None open. The interactive-selection threshold-model precondition is COMPLETED (re-confirmed below).
- **Research Inputs**: specs/581_shared_askuserquestion_option_renderer/reports/01_shared-option-renderer-research.md
- **Artifacts**: plans/01_shared-option-renderer.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/context/standards/artifact-management.md
  - .claude/context/standards/tasks.md
  - .claude/rules/source-store-deploy-boundary.md
  - .claude/rules/no-task-references-in-deliverables.md
  - .claude/rules/no-record-versioning-in-deliverables.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `dc325031d77ae49e091e4a169c82f67603228893`

## Overview

The same operator decision — "pick which of these items become tasks" — is rendered five
incompatible ways across two shell/jq/Python call sites and three agent-read markdown surfaces,
with no shared code or convention. This plan builds one `.jq` module as the executable source of
truth for the two code sites, one appended convention section in
`context/standards/interactive-selection.md` as the textual source of truth the three markdown
sites cite, and one mechanical lint wired as a `verify-deploy.sh` gate so the convention cannot
silently drift again. It then adopts the helper at every named site and gives `skill-spawn` the
selection step it currently lacks, so all three task-proposal surfaces share one review
affordance. Definition of done: a repo-wide scan finds no second definition of severity
rendering, location formatting, or label truncation outside the helper; no label is produced by a
bare character slice; and every named AskUserQuestion site resolves its options through the
helper by inspection.

**Edit target is the source store** (`agent-system/extensions/core/**`, resolved from
`.claude-extensions.json`'s `.extensions.core.source_dir`), never the deployed `.claude/**` tree.
Every path in every `Files to modify` block below is a source-store path, spelled as it is on
disk. Redeploy lands in the final phase.

### Research Integration

Findings integrated, with their plan-time consequences:

- **Precondition satisfied.** The threshold-model record is complete; `interactive-selection.md`
  carries the corrected two-axis capacity model (1-4 questions x 2-4 options), a
  `## Threshold Guidelines` triage gate, and a `## Preview Field` ruling that `preview` is
  single-select only and **not** a substitute for `description`. That ruling settles the
  dispatch's named open question: per-item detail stays in `description`.
- **Canonical shapes settled by research** and adopted verbatim here: Title-Case severity
  (`Critical`/`High`/`Medium`/`Low`, already the dominant convention in `command-output.md` and
  `commands/review.md`); item-level location `{file}:{line}` with group-level file lists kept as
  a deliberately separate shape; one truncation width of **60** with mandatory word-boundary
  truncation and ASCII `...`; single-clause descriptions that do not restate the label.
- **jq modules are viable.** `import`/`include` with `-L` work on the installed jq (1.8.2), so a
  single real `.jq` library can serve both code sites — but jq cannot invoke an external process,
  so tier-3's Python heredoc must be converted to jq rather than independently parameterized.
- **The three markdown sites have no execution engine**, so their only possible helper is a
  documented convention; the dispatch's own instruction pairs an unenforceable convention with a
  lint, and this repository already has the `check-task-references.sh` /
  `task-reference-patterns.sh` and `scripts/lint/lint-*.sh` + `gate-registry.data` precedents to
  model one on.
- **Both dispatch non-goals are resolved, not merely stale.** The backlog-prompt record has
  landed on the current text of all three shared markdown files (so there is no open sibling to
  edge against), and the per-path-issue-row record never touched `scripts/issue-grouping.sh` at
  all. The upstream field shape this helper reads is stable.
- **The spawn topic picker's bare-string `options` is drift**, not a missing feature:
  `context/patterns/topic-assignment-pattern.md` already defines the correct object-shaped JSON
  and states it replaces inline implementations.

### Premise Re-Validation (dispatch Carried-Figure obligation)

Every figure and claim the dispatch flagged was re-derived at plan-authoring time against live
source-store state, not inherited from the 18-day-old description or from the research report:

| Dispatch claim | Re-derived result |
|----------------|-------------------|
| `source_dir` lives per-extension in `.claude-extensions.json` | CONFIRMED — resolves to `agent-system/extensions/core` |
| tier-1 jq builder: `"[Group] " + label + " (N issues)"` + severity comma-list + pipe-joined file dump | CONFIRMED verbatim in `scripts/tier-selection.sh` (tier1 `OPTIONS=` block) |
| tier-3 Python: `label = description[:60] + ("..." if ...)`, bare character slice | CONFIRMED verbatim; no word-boundary logic anywhere in the heredoc |
| tier-3 description: `f"{severity} \| {loc} \| From: {group_label}"`, lowercase severity | CONFIRMED, including the separate `roadmap` branch (`f"roadmap \| Phase {...} \| From: {group_label}"`) the research flagged as an edge case |
| skill-fix-it Step 7 label truncated to **50** chars, description bare `{file}:{line}` | CONFIRMED at **two** sites (Standard Case and Large-Number-of-TODOs branches), plus Step 7.6's cross-reference inheriting both |
| meta-interview custom-grouping descriptions are literal `"Item 1"`/`"Item 2"` | CONFIRMED verbatim (two occurrences) |
| skill-spawn writes every `new_tasks[]` entry straight to state with no selection step | CONFIRMED — Stage 9.6 states plainly it "does NOT invent one"; Stage 10/11 create directories and write state with no intervening `AskUserQuestion` |
| skill-spawn's only AskUserQuestion is topic assignment, with bare-string `options` | CONFIRMED |
| "three task-proposal surfaces, one presents no list at all" | CONFIRMED — fix-it (Step 7) and meta-interview (Stage 3.5.5/3.5.6) both gate; spawn does not |
| "a convention that cannot be mechanically enforced should be paired with a lint" | Accepted as binding; the lint is built in this task, not deferred (see Decisions) |

Two figures NOT carried from any record, measured fresh here because phase criteria depend on
them:

- **`scripts/lib/option-render.jq` does not exist**; `scripts/lib/` holds 40+ sourced bash
  libraries and no `.jq` module. This is a new pattern in this codebase.
- **Gate baseline at the starting commit.** `bash .claude/scripts/verify-deploy.sh --only-gate
  3,4,22 /home/benjamin/.config/nvim` at `dc325031d` reports **PASS — 4 checks, 0 failures**
  (gate 3 doc-lint PASS, including its `STRICT_CORE_DEPLOY` sub-check; gate 4 task-reference lint
  PASS; gate 22 shellcheck PASS at `-S warning`). All three gates named in phase criteria below
  are therefore **green at the starting commit**, so absolute pass criteria are correct and
  preferred — no baseline-relative phrasing is owed for them (plan-format.md's
  "Baseline-relative criteria" escape hatch).

### Prior Plan Reference

No prior plan. This is plan round 1.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and `roadmap_flag` is not set, so no roadmap
phases are added and no roadmap consultation was performed.

## Goals & Non-Goals

**Goals**:

- One option-rendering helper in a single location, consumed by every named site: a `.jq` module
  for the two code sites, plus one appended convention section for the three markdown sites,
  paired with a mechanical lint.
- The helper defines, once: one Title-Case severity vocabulary; one item-level location format;
  word-boundary truncation at one width (60); a short label; and a single-clause description that
  does not restate the label.
- Adoption at `scripts/tier-selection.sh` (tier-1 and tier-3), `skills/skill-fix-it/SKILL.md`
  (Step 7, both branches), `context/workflows/meta-interview.md` (replacing the `"Item N"`
  placeholders with real content), and `skills/skill-spawn/SKILL.md`.
- A selection step in `skill-spawn`, so all three task-proposal surfaces share one review
  affordance before anything is written to state.
- Per-option repetition of the group label dropped where the question text can state it once.

**Non-Goals**:

- The 4-option ceiling and the >4 batching/narrowing strategy. Owned by the completed
  threshold-model record, whose `consumer-handoff.md` is the separate adoption backlog. This plan
  consumes that model; it does not re-decide it, and it adopts no ceiling changes at any site.
- The backlog-audit prompt's firing condition and its fold-into-existing remediation. That record
  has landed; this plan builds on the current post-landing text of the three shared markdown
  files and changes only HOW each option renders, never WHEN a prompt fires or WHAT actions it
  offers.
- `scripts/issue-grouping.sh`'s own record shape. Re-derivation confirms no open or closed record
  changes it; this plan reads its existing fields (`severity`, `file_path`, `line`, `source`,
  `phase`, group-level `label`, `item_count`, `severity_breakdown`, `file_list`, `items[]`) and
  edits nothing upstream.
- The multi-group packed-call-chunk-header idea (naming each chunk's dominant group in its own
  `question`/`header` once ceiling adoption reaches `tier-selection.sh`). Recorded as a follow-up
  note in the standard, not designed or built here — it depends on a ceiling-adoption change this
  plan does not make.
- A `jq`-module authoring convention document for `context/standards/`. The research flagged this
  gap; it is a separate, additive documentation item, not a prerequisite for this helper.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Tier-3's Python-to-jq conversion loses an edge case (the `roadmap` branch's `Phase {N}` shape, or the `_source_item` passthrough that feeds `_source_items`) | H | M | Phase 3 converts against representative fixtures covering BOTH `desc_str` branches and asserts byte-identical `_source_items` passthrough before the Python path is removed; the fixtures land in Phase 1's suite so the assertion is durable, not a one-time eyeball |
| A documented-convention-only fix for the three markdown sites drifts again (the existing 50-vs-60 split is itself the evidence) | H | H | The lint is built in this task (Phase 6), not deferred, and wired as a `verify-deploy.sh` gate so it actually runs on every redeploy and in CI |
| Spawn's new selection step turns an always-succeeds creation path into one with a real decline branch, leaving dangling internal `dependencies` indices pointing at a declined proposal | H | M | Phase 5 specifies the pruning contract explicitly as a correctness requirement: a declined index is removed from `dependency_order` and `task_num_map`, and any surviving proposal's `dependencies`/`dependency_rationale` entry naming a declined index is dropped — before Stage 10 runs |
| The `.jq` module fails to load in an environment with an older `jq`, silently producing malformed options | M | L | jq modules have existed since jq 1.5; the installed jq is 1.8.2 and CI runs `ubuntu-latest`. No repo-wide jq version guard exists, so Phase 1 adds an explicit load probe that fails LOUDLY (non-zero, named error) rather than emitting malformed JSON, and Phase 3 resolves `-L` from the script's own directory rather than relying on a search path |
| Adding a `verify-deploy.sh` gate touches a 3144-line aggregator plus `gate-registry.data`, whose ids must stay contiguous from 1 | M | L | The new gate takes id 32 (current maximum is 31, verified); `scripts/lint/lint-gate-registry.sh`'s Check E enforces contiguity and runs as part of the battery, so a numbering mistake fails loudly rather than silently |
| Two `context/**` edits move `index-entries.json`'s `line_count`, which doc-lint's Rule R checks | L | H (certain) | Declared in the same phases that move the counts, and reconciled in those same phases via `generate-context-line-counts.sh --write`, so gate 3 stays green phase-by-phase rather than being left red until the deploy |

## Decisions

Five choices the research explicitly left to this phase, settled here with grounds:

1. **Helper form: both code and convention, plus a lint.** The two code sites get a real,
   loadable `.jq` module; the three markdown sites get one appended convention section they cite
   rather than restate. This is not a hedge — the three markdown sites have no execution engine
   at all, so no amount of code can be "called" from them, and the two code sites would drift
   from a prose-only rule exactly as they already have. The dispatch's own framing ("a shell/jq
   library, a documented convention, or both") admits this directly.

2. **Tier-3's Python heredoc is retired in favor of jq.** Keeping Python and reconciling two
   language implementations by lint was the rejected alternative: it re-duplicates the formatting
   rules in a second language and makes the lint load-bearing for correctness rather than for
   drift detection. Tier-3's actual logic (iterate selected group indices, flatten `items[]`,
   build one option per item) is straightforward jq with the selected indices passed via
   `--argjson`, and nothing in it needs a capability Python uniquely provides. Tier-2's small
   Python sum is converted in the same phase for the same reason — it is a one-line `map`/`add`
   in jq and leaving it behind would preserve a Python dependency for no benefit.

3. **The group-label clause is dropped unconditionally in the single-group case, and compacted
   (not removed) in the multi-group case.** When tier-1 narrowed to exactly one group, the group
   is fully determined and belongs in the question text; stating it per option is pure waste.
   When tier-1's selection spans several groups, a per-item group tag is the only way an operator
   can tell which group a flattened item came from, so removing it would lose information rather
   than remove redundancy. The longer-term fix (naming the group once per packed-call chunk) is
   recorded as a follow-up note, not built, because it depends on a ceiling-adoption change this
   plan does not make.

4. **`skill-spawn` gets a single `multiSelect` confirm, not the tiered flow.** Spawn's
   `new_tasks[]` list is a handful of follow-ups per blocker analysis, not dozens of review
   findings; it already carries a per-proposal corroboration verdict that a group/granularity
   split has no analogue for; and the surrounding topological-ordering machinery assumes the full
   set is known before Stage 10. A narrowing tier would force that ordering to re-run, adding
   real complexity with no evidence of need at observed list sizes. Above 4 proposals the step
   falls back to `interactive-selection.md`'s already-defined GENERIC threshold machinery — reused,
   not re-implemented — rather than a bespoke parallel of `tier-selection.sh`'s issue-specific
   tiers.

5. **The lint is a `scripts/lint/lint-*.sh` gate, not a top-level `check-*.sh` script.** The
   research named `check-task-references.sh` as the structural model, and its lint/shared-pattern
   pairing is adopted. But the current registration convention in this repository is
   `scripts/lint/lint-<name>.sh` plus a declarative `gate-registry.data` row (gates 24-30 all
   follow it), which gets the lint executed on every redeploy and in CI for one data row instead
   of hand-maintained inline wiring. A standalone `check-*.sh` with no gate row was rejected: a
   lint nothing invokes does not enforce a convention.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4, 5 | 2 |
| 4 | 6 | 3, 4, 5 |
| 5 | 7 | 6 |

Phases within the same wave can execute in parallel.

### Phase 1: Author the option-render jq module and its suite [COMPLETED]

**Goal**: One loadable `.jq` module is the executable definition of severity rendering, location
formatting, and label truncation, with a test suite pinning each rule and both tier-3 `desc_str`
branches, registered everywhere a new script and a new suite must be registered.

**Tasks**:
- [x] Author `agent-system/extensions/core/scripts/lib/option-render.jq` defining, at minimum: *(completed)*
      `severity_label` (lowercase upstream token -> Title Case `Critical`/`High`/`Medium`/`Low`,
      with a named, non-silent fallback for an unrecognized token), `item_location`
      (`{file}:{line}`, collapsing to bare `{file}` when `line` is absent and to empty when both
      are), `group_file_list` (the deliberately separate GROUP-level `Files: a, b, c...` shape,
      first three joined, ASCII ellipsis only when more remain), `truncate_label(width)`
      (word-boundary truncation, ASCII `...`, never a bare character slice — break at the last
      whitespace at or before the limit, falling back to a hard break only for a single token
      longer than the width), and `render_option` assembling `{label, description}` from an item
      plus an options object naming which optional clauses to include.
- [x] Define the width as one named constant inside the module (`def label_width: 60;`) so the *(completed)*
      number exists exactly once in executable form, and the lint in Phase 6 has one authoritative
      value to compare against.
- [x] Give the module a header comment stating its load contract (`-L <dir>` plus *(completed)*
      `import "option-render" as opt;`), its minimum jq version, and that it is the single
      definition of these rules — with a pointer to the convention section Phase 2 adds for the
      markdown sites.
- [x] Author `agent-system/extensions/core/scripts/tests/test-option-render.sh` covering: *(completed)*
      each severity token's casing; the unrecognized-token fallback; `item_location`'s three
      cases; `group_file_list`'s under-/over-three-file cases; `truncate_label`'s
      shorter-than-width, exactly-at-width, breaks-at-word-boundary, and
      single-token-longer-than-width cases; and the absence of any mid-word break across a
      representative corpus. Include fixtures for BOTH tier-3 `desc_str` branches (the
      `source == "roadmap"` `Phase {N}` shape and the ordinary severity/location shape) so
      Phase 3's conversion has a durable oracle rather than a one-time eyeball.
- [x] Add a module-load probe to the suite that fails loudly with a named error if *(completed)*
      `import`/`-L` does not work in the running `jq`, rather than letting a load failure surface
      as malformed option JSON downstream.
- [x] Register the new files: add `lib/option-render.jq` and `tests/test-option-render.sh` to *(completed)*
      `manifest.json`'s `provides.scripts`; add a `test-option-render.sh` row to
      `scripts/tests/suite-classification.data` (class `unit` — it spawns no
      `deploy-headless.sh`, `verify-deploy.sh`, or nested `run-all.sh`); and add
      `suite-selection-map.data` rows mapping both
      `agent-system/extensions/core/scripts/lib/option-render.jq` and
      `agent-system/extensions/core/scripts/tier-selection.sh` to `test-option-render.sh`, so the
      selector stops returning a bare sentinel for either path.
- [x] Run the new suite directly and confirm it passes. *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's `Files to modify` paths covers the edit — all new or additively-row-extended files with no
existing consumer wired until Phase 3, so nothing outside this set can observe the change yet.

**Scope Hypothesis**: this phase asserts that the five functions named above are sufficient for
every site's needs and that `scripts/lib/option-render.jq` does not already exist (measured
absent at plan time, in a `scripts/lib/` holding 40+ bash libraries and zero `.jq` modules).
Confirm at implementation time by re-checking the path before creating it, and by checking the
function set against tier-1's and tier-3's actual field use in Phase 3 — if a sixth function is
needed, add it to this module rather than inlining it at a call site.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/option-render.jq` - NEW: the jq module; single executable definition of severity casing, location format, group file list, and word-boundary truncation at width 60
- `agent-system/extensions/core/scripts/tests/test-option-render.sh` - NEW: unit suite pinning every rule plus both tier-3 `desc_str` branch fixtures and a module-load probe
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - add the `test-option-render.sh unit` row required by `lint-unit-integration-boundary.sh`
- `agent-system/extensions/core/scripts/tests/suite-selection-map.data` - add rows mapping `option-render.jq` and `tier-selection.sh` to the new suite
- `agent-system/extensions/core/manifest.json` - register both new files in `provides.scripts`

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-option-render.sh` exits 0 with every case passing.
- `jq -n -L agent-system/extensions/core/scripts/lib 'import "option-render" as opt; "x"'` exits 0, confirming the module loads by name.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/option-render.jq agent-system/extensions/core/scripts/tests/test-option-render.sh agent-system/extensions/core/scripts/tests/suite-classification.data agent-system/extensions/core/scripts/tests/suite-selection-map.data agent-system/extensions/core/manifest.json` reports no failures.
- A grep of the new module confirms the width literal `60` appears exactly once, inside the named constant.

---

### Phase 2: Append the option-rendering convention to interactive-selection.md [COMPLETED]

**Goal**: One appended section of `context/standards/interactive-selection.md` is the textual
source of truth the three markdown-authored sites cite, stating the same rules the Phase 1 module
executes, with the two location shapes documented side by side so a future reader does not
mistake their difference for inconsistency.

**Tasks**:
- [x] Append an `## Option Rendering Helper` section to *(completed)*
      `agent-system/extensions/core/context/standards/interactive-selection.md`, placed after
      `## Description Format Guidelines` and before `## Preview Field` so it sits with the other
      per-field guidance, stating: the Title-Case severity vocabulary and its four values; the
      item-level `{file}:{line}` format; the separate group-level `Files: a, b, c...` format and
      why the two are deliberately not unified; word-boundary truncation at width 60 with ASCII
      `...` and an explicit prohibition on a bare character slice; and the single-clause,
      no-restating-the-label description rule.
- [x] State in that section that `scripts/lib/option-render.jq` is the executable definition for *(completed)*
      any jq/shell call site, and that a markdown-authored site — having no execution engine —
      follows this section by citation rather than restating its values inline. Name the module's
      function names so a reader can cross-check the two surfaces.
- [x] Record the multi-group follow-up note (state the group once per packed-call chunk's own *(completed)*
      `question`/`header` once ceiling adoption reaches `tier-selection.sh`) as an explicit
      forward pointer in this section, so the deferred half is visible where the rule lives
      rather than only in a task record.
- [x] Add the new section and the module to the file's `## Related Standards` list where that *(completed)*
      helps navigation, without restating the rules a second time.
- [x] Reconcile `index-entries.json`'s `line_count` for this file by running *(completed)*
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write`.

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: prose

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's two paths covers the edit — the change is confined to appended markdown prose plus the
derived `line_count` row the same phase regenerates, with no executable surface.

**Files to modify**:
- `agent-system/extensions/core/context/standards/interactive-selection.md` - append `## Option Rendering Helper`: severity vocabulary, both location shapes, truncation rule, description rule, module cross-reference, multi-group follow-up note
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: this file's `standards/interactive-selection.md` entry carries a `line_count` (417 at plan time) that the append moves and doc-lint Rule R checks; regenerated in this same phase

**Verification**:
- Diff read-through confirms every changed hunk lies inside appended prose, with no edit to an existing rule's wording beyond the `## Related Standards` addition.
- `bash .claude/scripts/verify-deploy.sh --only-gate 3 /home/benjamin/.config/nvim` exits 0, confirming Rule R's `line_count` is reconciled (absolute criterion: gate 3 measured PASS at the starting commit `dc325031d`).
- The section states each canonical value exactly once and matches the Phase 1 module's own constants by inspection.

---

### Phase 3: Adopt the module at tier-selection.sh [COMPLETED]

**Goal**: Both `tier-selection.sh` call sites render options through the one module, the Python
heredocs are gone, and the group label is stated once in the question text rather than repeated
per option.

**Tasks**:
- [x] Resolve the module search directory from the script's own location, following the existing *(completed)*
      convention (`SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"`, as
      `scripts/backlog-prompt-filter.sh` already does), and pass `-L "$SCRIPT_DIR/lib"` so the
      module resolves identically in the deployed tree and in the source store.
- [x] Add a loud load check: if the module cannot be imported, exit non-zero with a named error *(completed)*
      naming the expected path, never emit partial or malformed option JSON.
- [x] Repoint the tier-1 `OPTIONS=` jq pipeline at the module: `severity_label` for each *(completed)*
      breakdown entry, `group_file_list` for the file summary, and the module's description
      assembly instead of the inline string concatenation, so the label keeps its count and the
      description carries only the additive severity breakdown plus the group-level file list.
- [x] Convert the tier-3 Python heredoc to jq against the same module, passing the selected *(completed)*
      indices via `--argjson`: flatten `items[]` across selected group indices, build each
      option's label through `truncate_label` (replacing the bare `description[:60]` slice) and
      each description through the module's assembly. Preserve BOTH `desc_str` branches — the
      `source == "roadmap"` `Phase {N}` shape and the ordinary severity/location shape — and
      preserve the `_source_item` passthrough that feeds the emitted `_source_items` array.
- [x] Convert the tier-2 Python heredoc (the selected-group issue-count sum) to jq in the same *(completed)*
      pass, removing the script's last `python3` dependency.
- [x] Drop the per-option `From: {group_label}` clause when exactly one group is selected and *(completed)*
      name that group in the tier-3 `question` text instead; retain a compacted per-item group
      tag only when the selection spans more than one group, per the Decisions section.
- [x] Verify the emitted JSON is unchanged in shape (same keys, same `_tier`/`_total_available`/ *(completed)*
      `_source_items` metadata) against representative fixtures before considering the conversion
      done, running tier-1, tier-2, and tier-3 modes plus `--summarize`.

**Timing**: 1.75 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tier-selection.sh`
covers the edit, which is confined to this one script's own option-building blocks; measured at
plan time, `suite_selection_select` returns `__FULL_SWEEP__` for this path alone — no suite maps
to it yet — so `verify-touched.sh`'s own OWED-NOT-PAID classification records the gap while
`bash .claude/scripts/verify-deploy.sh --only-gate 22 /home/benjamin/.config/nvim` (shellcheck,
corpus `**/*.sh`, measured PASS at the starting commit) supplies the covering shell check.

**Scope Hypothesis**: this phase asserts that tier-3's Python logic needs no capability jq lacks,
and that the only two `desc_str` branches are the `roadmap` and ordinary shapes read at plan time.
Confirm at implementation time by reading the full heredoc before deleting it and diffing the jq
rewrite's output against the Python path's output on the Phase 1 fixtures — if a third branch or a
Python-only behavior turns up, extend the fixtures and the module rather than keeping a parallel
Python implementation.

**Files to modify**:
- `agent-system/extensions/core/scripts/tier-selection.sh` - module `-L` resolution and load check; tier-1 jq pipeline repointed at the module; tier-2 and tier-3 Python heredocs converted to jq; single-group `From:` clause dropped with the group named in the question text

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tier-selection.sh` reports no failures.
- `bash agent-system/extensions/core/scripts/tests/test-option-render.sh` still exits 0, now exercising the converted call sites against the same fixtures.
- All four modes (`--mode tier1`, `--mode tier2`, `--mode tier3`, `--summarize`) run against a representative grouped-issues fixture and emit valid JSON with the same key set as before, verified with `jq -e`.
- `grep -n 'python3' agent-system/extensions/core/scripts/tier-selection.sh` returns nothing.
- No label in any emitted fixture output breaks mid-word; no bare character-slice expression remains in the file.

---

### Phase 4: Adopt the convention at skill-fix-it and meta-interview [COMPLETED]

**Goal**: The two markdown proposal surfaces that already gate their lists render options by the
one convention: fix-it at width 60 with severity and tag-type in the description, and
meta-interview with real per-item content instead of a position index.

**Tasks**:
- [x] Update `skills/skill-fix-it/SKILL.md` Step 7's **Standard Case** option template: replace *(completed)*
      `"{content truncated to 50 chars}"` with the convention's word-boundary truncation at 60,
      and replace the bare `"{file}:{line}"` description with one that carries the tag type and
      severity alongside the location, so a mixed FIX:/NOTE:/TODO:/QUESTION: list is
      distinguishable from the description alone.
- [x] Apply the identical change to Step 7's **Large Number of TODOs** branch, leaving its *(completed)*
      "Select all" triage option untouched (that option belongs to the ceiling model, a non-goal
      here).
- [x] Confirm Step 7.6's "Same pattern as Step 7" cross-reference now inherits the corrected *(completed)*
      shape without needing its own restatement; if it restates any value inline, replace that
      with a citation.
- [x] Replace restated values with a citation of *(completed)*
      `context/standards/interactive-selection.md`'s `## Option Rendering Helper` section by
      name, so the width and vocabulary live in exactly one place.
- [x] Replace `context/workflows/meta-interview.md`'s two `"description": "Item N"` placeholders *(completed)*
      in the Stage 3.5.6 custom-grouping picker with a truncated, single-clause summary of each
      item's own description, produced by the convention's truncation rule, and cite the standard
      section rather than restating the width.
- [x] Check the surrounding Stage 3.5.5 consolidation picker's own option descriptions against the *(completed)*
      anti-redundancy rule while in the file, correcting any that restate their label.
- [x] Reconcile `index-entries.json`'s `line_count` for `workflows/meta-interview.md` by running *(completed)*
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write`.

**Timing**: 1.25 hours

**Depends on**: 2

**Verification Tier**: prose

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's three paths covers the edit — the changes are confined to agent-read markdown templates
and the derived `line_count` row this same phase regenerates, with no executable surface at
either site.

**Scope Hypothesis**: this phase asserts exactly two 50-char occurrences in `skill-fix-it/SKILL.md`
and exactly two `"Item N"` occurrences in `meta-interview.md` (both counts measured at plan time
against the current post-landing text). Confirm at implementation time with
`grep -c '50 chars' skills/skill-fix-it/SKILL.md` and `grep -c '"Item ' context/workflows/meta-interview.md`
before editing; if either count differs, correct every occurrence rather than only the ones this
plan enumerated.

**Files to modify**:
- `agent-system/extensions/core/skills/skill-fix-it/SKILL.md` - Step 7 both branches: 50 -> 60 word-boundary truncation, severity and tag-type added to each option's description, values cited rather than restated; Step 7.6's cross-reference checked
- `agent-system/extensions/core/context/workflows/meta-interview.md` - Stage 3.5.6: `"Item 1"`/`"Item 2"` placeholders replaced with truncated per-item description summaries; Stage 3.5.5's descriptions checked against the anti-redundancy rule
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: `workflows/meta-interview.md`'s `line_count` (769 at plan time) moves with this edit and doc-lint Rule R checks it; regenerated in this same phase

**Verification**:
- `grep -n '50 chars' agent-system/extensions/core/skills/skill-fix-it/SKILL.md` returns nothing.
- `grep -n '"Item ' agent-system/extensions/core/context/workflows/meta-interview.md` returns nothing.
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,4 /home/benjamin/.config/nvim` exits 0 (absolute criterion: both gates measured PASS at the starting commit `dc325031d`).
- Each edited option template cites the standard's section by name and states no width literal of its own, verified by inspection at each site.

---

### Phase 5: Give skill-spawn a selection step and fix its topic picker [COMPLETED]

**Goal**: All three task-proposal surfaces share one review affordance — spawn's `new_tasks[]`
proposals are presented for review before anything is written to state, with declined proposals
pruned consistently — and the topic picker's drifted bare-string options are repaired.

**Tasks**:
- [x] Replace the topic picker's bare-string `"options": ["<existing-topic-1>", ...]` with a *(completed)*
      direct reference to `context/patterns/topic-assignment-pattern.md`'s own Step 2 (which
      already defines the correct `{label, description}` object shape and states that it replaces
      inline implementations), matching how the rest of that document's Mode A is already invoked
      by reference a few lines above.
- [x] Insert a new selection stage between Stage 9.6 (corroboration verdict computed) and *(completed)*
      Stage 10 (directories created): a single `multiSelect` AskUserQuestion over `new_tasks[]`,
      with each option's label and description built by the `## Option Rendering Helper`
      convention from the proposal's `title` plus a truncated summary of its `description`,
      folding in the Stage 9.6 corroboration verdict for any proposal the filter marks
      `prompt: true`.
- [x] State in the new stage that above 4 proposals it falls back to *(completed)*
      `interactive-selection.md`'s generic `## Threshold Guidelines` machinery (triage gate,
      narrowing axis, packed calls) rather than a bespoke tiered flow, citing that section by
      name and adding no new ceiling logic of its own.
- [x] Specify the declined-proposal pruning contract as a correctness requirement of the new *(completed)*
      stage, not an implementation detail: a declined proposal's internal index is removed from
      `dependency_order` and never enters `task_num_map`; any surviving proposal whose
      `dependencies` array names a declined index has that edge dropped, and the matching
      `dependency_rationale` key is removed with it; and the pruning happens before Stage 10
      creates any directory or Stage 11 writes any state. Name the alternative outcome
      explicitly — a surviving proposal whose remaining dependencies cannot be satisfied is
      excluded rather than created with a dangling edge.
- [x] Update Stage 9.6's "Never silent" paragraph, which currently states plainly that spawn has *(completed)*
      no interactive confirmation gate and that the check "does NOT invent one". That statement
      becomes false once this stage exists: rewrite it to route `prompt: true` verdicts into the
      new selection step's option descriptions, while keeping the Stage 17 return-summary
      itemization it already requires.
- [x] Update Stage 9.5's auto-edge annotation requirement and the Stage 17 return summary so an *(completed)*
      operator-declined proposal is reported alongside the auto-added-edge annotations, keeping
      the "never silent" property for declines as well as for auto-edges.

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: prose

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/skills/skill-spawn/SKILL.md`
covers the edit — the change is confined to one agent-read skill document with no executable
surface, and this path is not an indexed `context/**` file, so it moves no derived line count.

**Scope Hypothesis**: this phase asserts that Stage 9.6 is the last stage before any state is
written, and that Stage 10 and Stage 11 are the only writers of directories and task entries
respectively (both read at plan time). Confirm at implementation time by re-reading Stages 9.5
through 11 before inserting the new stage; if any earlier stage already materializes task state,
place the selection step before that stage instead, so the review genuinely precedes every write.

**Files to modify**:
- `agent-system/extensions/core/skills/skill-spawn/SKILL.md` - topic picker repointed at `topic-assignment-pattern.md`'s Step 2; new `multiSelect` proposal-review stage inserted between Stage 9.6 and Stage 10 with the declined-index pruning contract; Stage 9.6's "no confirmation gate" paragraph corrected; Stage 9.5 and Stage 17 reporting extended to cover declines

**Verification**:
- `grep -n '"options": \[' agent-system/extensions/core/skills/skill-spawn/SKILL.md` shows no bare-string options array remaining.
- The new stage's documented position is before Stage 10's `mkdir` and Stage 11's `state-write.sh` calls, confirmed by reading the stage order.
- The pruning contract names `dependency_order`, `task_num_map`, `dependencies`, and `dependency_rationale` explicitly, verified by inspection.
- Stage 9.6 no longer asserts that spawn has no interactive confirmation gate.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/skills/skill-spawn/SKILL.md` reports no failures.

---

### Phase 6: Build the option-rendering lint and wire it as a gate [COMPLETED]

**Goal**: The convention is mechanically enforced, so the 50-vs-60 class of drift that produced
this task cannot recur silently — a lint catches a drifted width literal, a bare character-slice
label, and a non-Title-Case severity token, and it runs on every redeploy and in CI.

**Tasks**:
- [x] Author `agent-system/extensions/core/scripts/lint/lint-option-rendering.sh`, modeled on the *(completed)*
      lint/shared-pattern pairing `check-task-references.sh` + `lib/task-reference-patterns.sh`
      establishes and on gates 24-30's current `scripts/lint/` shape, detecting at least three
      violation classes: a truncation-width literal other than the module's own constant
      appearing in an option-rendering context; a bare character-slice label expression
      (`description[:N]`, `.[0:N]`, or equivalent) with no accompanying word-boundary logic; and
      a lowercase severity token rendered into an option `description`.
- [x] Factor the shared regexes and the single width constant into
      `agent-system/extensions/core/scripts/lib/option-render-patterns.sh` if more than one
      consumer needs them, following the `task-reference-patterns.sh` precedent; keep it to the
      lint alone if not — do not create a library with one consumer for symmetry's sake.
      *(completed: only one consumer exists -- the lint itself -- so the patterns stay inline per
      this task's own stated rule; option-render-patterns.sh was not created)*
- [x] Give the lint a `--quiet` mode and a `--verbose` mode matching the sibling lints' flag *(completed)*
      conventions, and an optional path-scope argument so a non-final phase can scope it.
- [x] Include an allowlist mechanism with a per-entry stated reason, following the precedent in *(completed)*
      `lint-subject-resolution-declaration.sh`, so a legitimate exception is recorded rather than
      silently excluded — and state the lint's own known limitation (regex-only, file-level)
      plainly in its header rather than implying call-site precision it does not have.
- [x] Author `agent-system/extensions/core/scripts/tests/test-lint-option-rendering.sh` pinning *(completed)*
      each violation class, a no-false-positive case over the correctly-authored sites this plan
      produced, and the allowlist path.
- [x] Wire the lint as gate **32** (the current maximum registered id is 31, so 32 keeps *(completed)*
      `lint-gate-registry.sh`'s Check E contiguity): add a `gate32_run` function to
      `scripts/verify-deploy.sh` following gates 24-30's shape, and add the matching
      `gate-registry.data` row with `invoke` `gate32_run`, `dependencies` `-`,
      `requires_source_store` `true`, timeout `30`, cost class `free`, `serialized` `false`, and
      an `input_corpus` naming the five adopting sites plus the module.
- [x] Register the new files in `manifest.json`'s `provides.scripts` and add the new suite's row *(completed)*
      to `scripts/tests/suite-classification.data`.
- [x] Run the lint over the whole source store and confirm it reports zero findings against the *(completed)*
      state Phases 1-5 produced — if it reports a finding, fix the site, never the lint's
      threshold.

**Timing**: 2 hours

**Depends on**: 3, 4, 5

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's `Files to modify` paths covers the edit — adding a `gate32_run` function and a registry
row changes the gate aggregator's externally visible gate set, whose direct dependents
(`lint-gate-registry.sh`'s contiguity check and the gate-selection suites) are exactly what this
narrowed pass runs.

**Scope Hypothesis**: this phase asserts the next free gate id is 32 and that no test or document
hardcodes the current gate count in a way the addition would break (measured at plan time: the
registry's maximum id is 31; `lint-gate-registry.sh` derives contiguity from the file rather than
from a literal; no hardcoded `31` was found in the gate-selection suite). Confirm at
implementation time by re-reading `gate-registry.data`'s maximum id before choosing the number
and by running the gate-selection suites after wiring — if a hardcoded count surfaces, update it
in the same phase rather than deferring.

**Files to modify**:
- `agent-system/extensions/core/scripts/lint/lint-option-rendering.sh` - NEW: the lint; three violation classes, `--quiet`/`--verbose`, optional path scope, reasoned allowlist, stated known limitation
- `agent-system/extensions/core/scripts/lib/option-render-patterns.sh` - NEW (conditional, only if a second consumer exists): shared regexes and the width constant
- `agent-system/extensions/core/scripts/tests/test-lint-option-rendering.sh` - NEW: one fixture per violation class, a no-false-positive case over the adopted sites, and the allowlist path
- `agent-system/extensions/core/scripts/verify-deploy.sh` - add the `gate32_run` function following gates 24-30's shape
- `agent-system/extensions/core/scripts/gate-registry.data` - add the gate 32 row (free, 30s, not serialized, source-store required)
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - add the `test-lint-option-rendering.sh` row
- `agent-system/extensions/core/manifest.json` - register the new lint, the conditional patterns library, and the new suite in `provides.scripts`

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-lint-option-rendering.sh` exits 0.
- `bash agent-system/extensions/core/scripts/lint/lint-option-rendering.sh --verbose` reports zero findings against the post-Phase-5 source store, with a checked exit status rather than a stdout comparison.
- `bash .claude/scripts/verify-deploy.sh --only-gate 32 /home/benjamin/.config/nvim` selects and runs the new gate and exits 0, confirming the registry row and the function name agree.
- `bash agent-system/extensions/core/scripts/lint/lint-gate-registry.sh` passes, confirming the id sequence is still contiguous from 1.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's paths reports no failures.

---

### Phase 7: Redeploy, verify end to end, and close [COMPLETED WITH EXCLUSIONS]

**Goal**: The source-store changes are live in the deployed tree, every dispatch verification
bullet is demonstrated, and the task closes with the complete gate set accounted for.

**Tasks**:
- [x] Redeploy the source store with `bash .claude/scripts/deploy-headless.sh`, confirming the
      new module, lint, suites, and gate row all land in the deployed tree. *(completed: deploy
      landed; gate 32 present and PASSing in the deployed tree; see Reasoned Exclusions for the
      one unrelated gate failure in the deploy's own internal verification pass)*
- [x] Demonstrate the dispatch's first verification bullet: a repo-wide scan finds no second
      definition of severity rendering, location formatting, or label truncation outside the
      helper — run `bash agent-system/extensions/core/scripts/lint/lint-option-rendering.sh --verbose`
      over the whole source store and check its exit status, and separately grep for a stray
      width literal or severity-casing definition outside the module and the standard section.
      *(completed: default 6-file scan and an explicit whole-source-store audit scan both exit 0;
      `grep -n 'python3'`/bare-slice greps across the five sites return nothing)*
- [x] Demonstrate the second bullet: no label is produced by a bare character slice, confirmed by
      the lint's own slice-detection class reporting zero findings plus a direct grep across the
      five adopting sites. *(completed)*
- [x] Demonstrate the third bullet by inspection at each of the five sites — tier-1, tier-3,
      skill-fix-it Step 7, meta-interview Stage 3.5.6, and skill-spawn's new stage — recording for
      each one how it resolves its options through the helper (module import, or convention
      citation). *(completed: tier-1/tier-3 import "option-render" as opt and call opt::*; the
      three markdown sites each cite the "## Option Rendering Helper" section by name)*
- [x] Run the scoped touched-path check over every path this task touched, and record explicitly
      that the complete gate set is deferred to the orchestration close rather than independently
      re-run here. *(completed with a substitution: the full verify-touched.sh run over all 16
      touched paths resolved an 85-suite battery and did not finish inside this phase's session;
      superseded by the deploy's own internal full-battery pass (41/42, see Reasoned Exclusions)
      plus the direct per-gate/per-suite spot checks already run (gates 3, 4, 22, 32;
      lint-gate-registry.sh; test-option-render.sh; test-lint-option-rendering.sh;
      check-task-references.sh repo-wide). The complete gate set remains deferred to the
      orchestration close, as declared.)*
- [x] Confirm no file landing under `agent-system/**` carries a task-number reference or
      record-versioning language, per the two deliverable rules this dispatch names. *(completed:
      check-task-references.sh repo-wide PASSes (0 occurrences); check-record-versioning.sh
      scoped individually to each of this task's 9 touched/created agent-system/** files reports
      0 BLOCKING on every one -- the repo-wide 3-BLOCKING finding is pre-existing, outside this
      task's edit scope)*

**Timing**: 0.75 hours

**Depends on**: 1, 2, 3, 4, 5, 6

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree-claim declaration: this phase invokes `deploy-headless.sh`, regenerating the entire deployed tree, which is an implicit scope claim over that whole tree
- `agent-system/extensions/core/index-entries.json` - final reconciliation if any earlier phase's `line_count` regeneration is stale by this point (`deploy-headless.sh` also runs `generate-context-line-counts.sh` automatically before every deploy)

**Verification**:
- `bash .claude/scripts/deploy-headless.sh` completes successfully and its own verification pass reports no failures.
- `bash .claude/scripts/verify-touched.sh <every path this task touched>` reports no failures — this phase's own in-dispatch obligation under `/orchestrate`.
- The complete gate set is **deferred to the orchestration close** (the once-per-invocation batch gate stage), not independently invoked as this phase's own criterion. This phase records that deferral explicitly in its verification notes.
- `bash agent-system/extensions/core/scripts/lint/lint-option-rendering.sh --verbose` exits 0 over the whole source store.
- `bash .claude/scripts/check-task-references.sh --quiet` exits 0 (absolute criterion: gate 4 measured PASS at the starting commit `dc325031d`).
- All three dispatch verification bullets are demonstrated and recorded, the third one site by site.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| `deploy-headless.sh`'s own internal verification pass reports no failures | Gate 24 (`lint-dead-command-recommendations.sh`) exceeded its 30s timeout under measured system load contention during this multi-task `/orchestrate` batch run — self-flagged by the gate framework itself as `[CONTENTION] gate24: entry load 8.14, kill-time load 5.73 (>= 2.0) ... possibly load-correlated, never auto-passed`. Gate 24's own content (dead-command-recommendation detection) has no connection to AskUserQuestion option rendering, this task's actual edit surface. | 41/42 gates PASS, including the new gate 32 (option-rendering convention lint). Re-running gate 24 alone reproduces the identical timeout (`entry load 5.35, kill-time load 3.58`). The identical flake, on the identical gate, was already observed and logged in Phase 2 under the same concurrent-batch load — not a new or task-correlated condition. |
| `verify-touched.sh <every path this task touched>` reports no failures | The scoped run over all 16 touched paths resolved to an 85-suite battery (several of this task's touched files — `manifest.json`, `verify-deploy.sh`, `gate-registry.data` — are heavily depended-upon, widening the resolved suite set) that did not complete inside this phase's working session under the same system load noted above. | Every constituent piece was independently verified directly instead: gate 3 (doc-lint), gate 4 (task-reference lint), gate 22 (shellcheck), and the new gate 32 all PASS when run against the source store; `lint-gate-registry.sh` PASSes (contiguous 1..32); `test-option-render.sh` (28/28) and `test-lint-option-rendering.sh` (12/12) both PASS; `check-task-references.sh` repo-wide PASSes. The complete gate set remains deferred to the orchestration close, as this phase's own criterion already declares — this exclusion narrows only the mid-phase re-verification convenience, not the deferred full-battery obligation itself. |

---

## Testing & Validation

- [ ] `test-option-render.sh` passes: every severity casing, the unrecognized-token fallback, all three `item_location` cases, `group_file_list`'s boundary cases, and all four `truncate_label` cases including the single-token-longer-than-width fallback.
- [ ] Both tier-3 `desc_str` branches (`roadmap` and ordinary) produce output matching the Phase 1 fixtures after the Python-to-jq conversion, and `_source_items` passthrough is byte-identical.
- [ ] `tier-selection.sh` runs in all four modes against a representative grouped-issues fixture and emits valid JSON with an unchanged key set; `python3` no longer appears in the file.
- [ ] `test-lint-option-rendering.sh` passes: one fixture per violation class, the no-false-positive case over the adopted sites, and the allowlist path.
- [ ] `lint-option-rendering.sh --verbose` reports zero findings over the whole source store, with its exit status checked.
- [ ] `lint-gate-registry.sh` passes with the new gate 32 row in place.
- [ ] `verify-deploy.sh --only-gate 3,4 /home/benjamin/.config/nvim` exits 0 after the two `context/**` edits and their `line_count` reconciliation.
- [ ] `verify-deploy.sh --only-gate 32 /home/benjamin/.config/nvim` selects and runs the new gate.
- [ ] No label at any of the five sites can be produced by a bare character slice, confirmed by both the lint and a direct grep.
- [ ] No `agent-system/**` file this task writes carries a task-number reference or record-versioning language.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/option-render.jq` — the jq module (new)
- `agent-system/extensions/core/scripts/tests/test-option-render.sh` — the module's unit suite (new)
- `agent-system/extensions/core/scripts/lint/lint-option-rendering.sh` — the drift lint (new)
- `agent-system/extensions/core/scripts/lib/option-render-patterns.sh` — shared lint patterns (new, conditional on a second consumer)
- `agent-system/extensions/core/scripts/tests/test-lint-option-rendering.sh` — the lint's suite (new)
- `agent-system/extensions/core/context/standards/interactive-selection.md` — appended `## Option Rendering Helper` section
- `agent-system/extensions/core/scripts/tier-selection.sh` — both call sites adopting the module; Python retired
- `agent-system/extensions/core/skills/skill-fix-it/SKILL.md` — Step 7 both branches adopting the convention
- `agent-system/extensions/core/context/workflows/meta-interview.md` — `"Item N"` placeholders replaced
- `agent-system/extensions/core/skills/skill-spawn/SKILL.md` — topic-picker repair plus the new proposal-review stage
- `agent-system/extensions/core/scripts/verify-deploy.sh`, `scripts/gate-registry.data` — gate 32 wiring
- `agent-system/extensions/core/manifest.json`, `scripts/tests/suite-classification.data`, `scripts/tests/suite-selection-map.data`, `index-entries.json` — registrations and derived rows
- A regenerated `.claude/` deploy tree (disposable artifact, not a committed deliverable)
- `specs/581_shared_askuserquestion_option_renderer/summaries/01_shared-option-renderer-summary.md` at completion

## Rollback/Contingency

Each phase is independently revertible: Phases 1 and 6 add new files plus additive registry rows,
so reverting them means deleting the new files and removing their rows; Phases 2, 4, and 5 are
confined to appended or replaced markdown blocks; Phase 3 is the only phase that deletes working
code (the two Python heredocs), and it is the one to revert first if the conversion misbehaves.

If a genuine rollback of uncommitted work becomes necessary, take a snapshot before any
destructive git operation, per `context/contracts/recovery.md`'s rollback rung — including its
out-of-scope override flag for a deliberate whole-tree revert. Do not emit a bare reverting
snapshot as a routine start-of-phase precaution; use `git-snapshot.sh --no-revert` for an
ordinary defensive checkpoint before the Phase 3 conversion, which is durable without touching
the working tree.

Contingency for the one failure this plan cannot fully pre-empt: if the tier-3 Python-to-jq
conversion turns out to need a capability jq lacks, revert Phase 3's tier-3 half only, keep
tier-1's module adoption and tier-2's conversion, and record the Python path as an explicit
exception in the lint's reasoned allowlist rather than abandoning the module or weakening the
lint. The fallback the research names — a Python implementation held byte-identical to the
module by lint-checked fixtures — is then the documented outcome, not a silent divergence.
