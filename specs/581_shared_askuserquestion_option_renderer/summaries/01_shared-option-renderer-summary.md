# Implementation Summary: Extract One Shared AskUserQuestion Option Renderer

- **Task**: 581 - Extract one shared AskUserQuestion option renderer and adopt it across all four selection surfaces
- **Status**: [COMPLETED]
- **Started**: 2026-11-29T12:46:00Z
- **Completed**: 2026-11-29T14:30:00Z
- **Effort**: ~2 hours
- **Dependencies**: None open
- **Artifacts**: plans/01_shared-option-renderer.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md, source-store-deploy-boundary.md, no-task-references-in-deliverables.md, no-record-versioning-in-deliverables.md

## Overview

Built one `.jq` module (`scripts/lib/option-render.jq`) as the executable source of truth for
severity casing, item/group location formatting, and word-boundary label truncation, plus one
appended `## Option Rendering Helper` section in `context/standards/interactive-selection.md` as
the textual source of truth the three markdown-authored sites cite. Adopted the helper at
`tier-selection.sh` (both the tier-1 jq pipeline and the tier-2/tier-3 Python-to-jq conversion),
`skill-fix-it/SKILL.md` Step 7, `context/workflows/meta-interview.md`'s Stage 3.5.6, and gave
`skill-spawn/SKILL.md` a new proposal-review stage (Stage 9.7) so all three task-proposal
surfaces share one review affordance. Mechanically enforced the convention with a new
regex-based lint (`scripts/lint/lint-option-rendering.sh`) wired as `verify-deploy.sh` gate 32.
Redeployed the source store; gate 32 is live in the deployed tree.

## What Changed

- `agent-system/extensions/core/scripts/lib/option-render.jq` — New. Defines `severity_label`,
  `item_location`, `group_file_list`, `truncate_label(width)`, `render_option(item; opts)`, and
  the single named `label_width: 60` constant.
- `agent-system/extensions/core/scripts/tests/test-option-render.sh` — New. 28-case unit suite
  (module-load probe, every severity casing, location cases, file-list boundary cases, all four
  truncation cases, and both tier-3 `desc_str` branch fixtures).
- `agent-system/extensions/core/context/standards/interactive-selection.md` — Appended
  `## Option Rendering Helper` section (severity vocabulary, both location shapes, truncation
  rule, description rule, module cross-reference, multi-group follow-up note) plus a
  `## Related Standards` pointer to the module and the lint.
- `agent-system/extensions/core/scripts/tier-selection.sh` — Module `-L` resolution with a loud
  load check; tier-1 jq pipeline repointed at `opt::severity_label`/`opt::group_file_list`;
  tier-2 and tier-3 Python heredocs fully converted to jq (no `python3` dependency remains);
  single-group `From:` clause dropped (group named in the question text instead), multi-group
  case keeps a compacted per-item tag.
- `agent-system/extensions/core/skills/skill-fix-it/SKILL.md` — Step 7 (both branches) cites the
  convention instead of a hardcoded "50 chars"; descriptions carry tag type + location (no
  severity field exists for FIX:/NOTE:/TODO:/QUESTION: tags, so tag type is the one
  distinguishing clause added, not a fabricated severity).
- `agent-system/extensions/core/context/workflows/meta-interview.md` — Stage 3.5.6's two
  `"Item N"` placeholders replaced with a citation-based instruction to use a truncated per-item
  description summary; Stage 3.5.5 checked against the anti-redundancy rule (already compliant).
- `agent-system/extensions/core/skills/skill-spawn/SKILL.md` — Topic picker repointed at
  `topic-assignment-pattern.md`'s Mode A Step 2; new Stage 9.7 (`multiSelect` proposal-review,
  falling back to the generic Threshold Guidelines above 4 proposals) with a four-step
  declined-proposal pruning contract; Stage 9.6's "no confirmation gate" claim corrected; Stage
  9.5/17 extended to report declines alongside auto-edges.
- `agent-system/extensions/core/scripts/lint/lint-option-rendering.sh` — New. Three violation
  classes (drifted width literal, bare character-slice label, lowercase severity interpolation),
  each gated by option-rendering context evidence; default scan is six enumerated files
  (narrower than a directory walk — see Decisions); a reasoned 5-entry allowlist covers the
  lint's own self-referential doc comments plus four genuine pre-existing out-of-scope sites.
- `agent-system/extensions/core/scripts/tests/test-lint-option-rendering.sh` — New. 12-case
  both-polarity suite (one fixture per violation class, correctly-authored no-false-positive
  case, unrelated-fixture no-over-match case, allowlist-path EXEMPT case, two live-corpus cases).
- `agent-system/extensions/core/scripts/verify-deploy.sh`, `scripts/gate-registry.data` — Gate 32
  wired (`gate32_run`, contiguous after 31).
- `agent-system/extensions/core/manifest.json`, `scripts/tests/suite-classification.data`,
  `scripts/tests/suite-selection-map.data`, `index-entries.json` — Registrations and derived
  `line_count` reconciliation (`interactive-selection.md` 417→473, `meta-interview.md` 769→772).
- Deployed `.claude/` tree regenerated via `deploy-headless.sh` (disposable artifact).

## Decisions

- Helper form: a real `.jq` module for the two code sites, plus a documented convention
  (never restated inline) for the three markdown sites that have no execution engine.
- Tier-3's Python heredoc retired in favor of jq; tier-2's small Python sum converted too.
- Group-label clause dropped unconditionally in the single-group case, compacted (not removed)
  in the multi-group case — including for tier-3's `roadmap` branch, which previously always
  included `From:` regardless of group count.
- `skill-spawn` gets a single `multiSelect` confirm, not the tiered flow; above 4 proposals it
  falls back to the generic Threshold Guidelines by citation.
- The lint is a `scripts/lint/lint-*.sh` gate with a `gate-registry.data` row (gate 32), not a
  standalone `check-*.sh` script.
- **Lint default scan corpus narrowed to six enumerated files** (the module, the standard, and
  the four adopting sites), not a directory walk — measured directly: a whole-source-store or
  even core-extension-only directory-walk default produced 93, then 15, out-of-scope false/real
  positives from unrelated code and three other extensions' pre-existing, never-adopted
  violations. An explicit path argument still supports a broader audit scan, backed by a
  5-entry reasoned allowlist that makes even that broader scan report zero unexcused findings.

## Plan Deviations

- **Task 4.1** altered: "severity and tag-type" in skill-fix-it's description narrows to
  tag-type only, since TODO:/QUESTION: tags carry no severity field in this skill's data model.
- **Task 6.1** altered: the lint's no-argument default scan corpus is six enumerated files, not
  a directory walk (`core` extension or whole source store), after measuring real false/
  out-of-scope positives against both broader defaults.
- `agent-system/extensions/core/scripts/lib/option-render-patterns.sh` was NOT created (the
  plan's own conditional task explicitly sanctions this: only one consumer — the lint itself —
  exists).

## Verification

- Build: N/A (no compiled artifact)
- Tests: `test-option-render.sh` 28/28 PASS; `test-lint-option-rendering.sh` 12/12 PASS
- Files verified: Yes
- Gates 3 (doc-lint), 4 (task-reference lint), 22 (shellcheck), 32 (option-rendering lint), and
  `lint-gate-registry.sh` all PASS against the source store. `deploy-headless.sh`'s own internal
  41/42-gate pass is clean except gate 24 (unrelated, load-correlated timeout — see Phase 7's
  Reasoned Exclusions in the plan). `check-task-references.sh` repo-wide PASSes;
  `check-record-versioning.sh` reports 0 BLOCKING on every one of this task's touched files.

## Impacts

- `/review`'s tier-1/tier-2/tier-3 selection flow, `/fix-it`'s TODO/QUESTION selection, `/meta`'s
  custom-grouping picker, and `/spawn`'s new proposal-review step all render options through one
  shared convention going forward — a future width/severity/location change happens in one place.
- `/spawn` now has a real decline branch: an operator can reject a proposed follow-up task
  before anything is written to state, with dependency-graph pruning (including cascading
  exclusion) handled automatically.
- A future drift at any of the five adopting sites is caught mechanically by gate 32 rather than
  relying on inspection.

## Follow-ups

- Three genuine, pre-existing option-rendering convention violations in other extensions
  (`cslib/skill-cslib-vet`, `literature/skill-cite`, `present/skill-slide-critic`) were measured
  during this task's lint-authoring but are out of scope (never named as adopting sites) —
  recorded in the lint's own allowlist with individual reasons; a future task could adopt the
  convention there and remove the corresponding allowlist entries.
- The multi-group packed-call-chunk-header idea (naming each chunk's dominant group once,
  removing even the compacted per-item tag) is recorded as a follow-up note in
  `interactive-selection.md` itself, pending a ceiling-adoption change this task did not make.
- `context/standards/` has no jq-module authoring convention document; the research flagged this
  as a separate, additive documentation gap, not a prerequisite for this helper.

## References

- Research: specs/581_shared_askuserquestion_option_renderer/reports/01_shared-option-renderer-research.md
- Plan: specs/581_shared_askuserquestion_option_renderer/plans/01_shared-option-renderer.md
