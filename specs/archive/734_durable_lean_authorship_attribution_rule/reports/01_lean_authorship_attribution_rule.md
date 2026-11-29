# Research Report: Durable Lean Authorship Attribution Rule

**Task**: 734 - Durable lean authorship attribution rule
**Started**: 2026-11-25
**Completed**: 2026-11-25
**Effort**: small
**Dependencies**: None
**Sources/Inputs**: Codebase exploration (agent-system/extensions/lean, agent-system/extensions/core)
**Artifacts**: - specs/734_durable_lean_authorship_attribution_rule/reports/01_lean_authorship_attribution_rule.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The lean extension's `rules/` directory and `provides.rules` manifest array already hold two
  `**/*.lean`-scoped rules (`lean4.md`, `plan-compliance.md`); a third file,
  `authorship-attribution.md`, plus one new line in `agent-system/extensions/lean/manifest.json`'s
  `provides.rules` array, is sufficient to deliver this task — no deploy-pipeline code changes
  are needed.
- The copyright-header convention this rule should state is **already documented** in
  `agent-system/extensions/lean/context/project/lean4/templates/new-file-template.md` (the
  `/- Copyright (c) {year} {author}. All rights reserved. ... Authors: {author} -/` block). The
  new rule should point to that template for the header's full structure and focus its own body
  on the *behavior* (when/how to extend the `Authors:` line) rather than re-deriving the
  template.
- `agent-system/extensions/core/scripts/check-extension-docs.sh` (Rule H,
  `check_undeclared_rules`) already mechanically fails if a file exists under an extension's
  `rules/` directory but is not listed in that extension's `manifest.json` `provides.rules` —
  this is a pre-existing, independent enforcement of the manifest-registration half of this
  task's acceptance criteria. Rule I of the same script additionally checks deployed-vs-source
  content drift once a rule is live.
- No file in this repository's `.claude/rules/` (the deployed, gitignored tree) or anywhere
  under `agent-system/` contains an existing authorship-attribution rule or names any
  contributor — the "repo-local precedent naming two specific people" the task description
  warns against porting verbatim does not live in this repository, so there is no local file to
  accidentally copy from here; the new rule must be written from the general principle alone.
- Recommended rule text (threshold, header-mutation procedure, and generic examples) is drafted
  below in Recommendations, ready for the planner/implementer to drop in with no further
  research needed.

## Context & Scope

Researched where a new `**/*.lean`-scoped rule should live in the lean extension's source-store
tree, how such a rule gets registered and deployed, what the existing copyright-header
convention already looks like in this codebase, and whether any local precedent exists that
risks leaking contributor names. Scope is research only — no files are modified in this phase
(SCOPE BOUNDARY in the dispatch restricts the eventual edit to the new rule file plus one
manifest array entry; this report does not expand that scope, see Recommendations below for one
discretionary item flagged for the plan phase to decide).

## Findings

### Codebase Patterns

- **Source-store location confirmed**: `.claude-extensions.json`'s
  `extensions.lean.source_dir` is `/home/benjamin/.config/nvim/agent-system/extensions/lean` —
  this repository is itself the source store for the lean extension (not a deploy-only
  consumer), so the dispatch's edit target is directly writable here, consistent with
  `source-store-deploy-boundary.md`.
- **Existing `**/*.lean` rules and their frontmatter convention**:
  `agent-system/extensions/lean/rules/lean4.md` and
  `agent-system/extensions/lean/rules/plan-compliance.md` both open with a plain frontmatter
  block:
  ```
  ---
  paths: "**/*.lean"
  ---
  ```
  `plan-compliance.md` (the more structurally similar precedent — a behavioral/procedural rule
  rather than a tool-reference one) additionally opens its body with an explicit `## Path
  Pattern` section ("Applies to: **/*.lean") right after the frontmatter, then a `## Core
  Principle` section with a one-paragraph motivation, followed by enumerated forbidden/required
  patterns. `lean4.md` skips the `## Path Pattern` body section. The new rule should follow
  `plan-compliance.md`'s fuller shape, since it is a procedural "when does the agent act"
  rule, not a tool/reference cheat-sheet.
- **`manifest.json` registration point**: `agent-system/extensions/lean/manifest.json`'s
  `provides.rules` array currently reads `["lean4.md", "plan-compliance.md"]`. Adding
  `"authorship-attribution.md"` to this array is the entire manifest-side change; no other
  manifest field (routing_agents, hard_contracts, merge_targets) references rule files.
- **Rules are NOT indexed in `index-entries.json`**: that file's `entries` array only lists
  `context/**` paths (confirmed by inspecting `agent-system/extensions/lean/index-entries.json`,
  which lists only `project/lean4/domain/*.md`-style context files, no `rules/` paths, and no
  rule file names anywhere in it). No `index-entries.json` edit is needed for this task.
- **Deploy mechanism for `provides.rules`**: `agent-system/extensions/core/scripts/
  check-extension-docs.sh` (around its `check_undeclared_rules` function, "Rule H") documents
  the actual deploy path in its own comment: *"the manifest-driven descriptor copier (loader.lua's
  M.copy_category, category 'rules') never deploys it [a rule absent from provides.rules] and
  consuming repos silently never receive it."* This confirms the acceptance criterion "a deploy
  into a test repository lands the file under `.claude/rules/`" depends entirely on the
  `provides.rules` array containing the new filename — nothing else needs to change for the copy
  mechanism itself. The same script's motivating-case comment (a real incident:
  `core/rules/pr-prohibition.md` went undeployed for an unspecified period because it was absent
  from `provides.rules`) is direct precedent for why this task's manifest edit is load-bearing,
  not cosmetic.
- **`check-extension-docs.sh` already mechanically enforces registration going forward**: Rule
  H (`check_undeclared_rules`) walks every `*.md` under an extension's `rules/` dir and fails if
  it is missing from that extension's `provides.rules`. This means the acceptance criterion
  "`provides.rules` lists it alongside `lean4.md` and `plan-compliance.md`" is not merely a
  manual review item — a pre-existing repo script will fail the build/lint pass if the
  implementation phase creates the rule file but forgets the manifest line (or vice versa, via
  the companion declared-but-missing-on-disk check in `check_manifest_entries`). Rule I
  (deployed-vs-source content drift) matters only after a deploy has happened, not during this
  task's own implementation.
- **Existing copyright-header convention, already documented, not invented by this task**:
  `agent-system/extensions/lean/context/project/lean4/templates/new-file-template.md` (deployed
  context, loaded for `lean-research-agent`/`lean-implementation-agent` via the manifest's
  `"context": ["project/lean4", "contracts"]` entry) already specifies the exact header block:
  ```
  /-
  Copyright (c) {year} {author}. All rights reserved.
  Released under Apache 2.0 license as described in the file LICENSE.
  Authors: {author}
  -/
  ```
  with a worked example using the placeholder name "Alice Smith". This is pre-existing
  repository content (not something this task introduces), uses a generic example name already,
  and is not itself the task's deliverable — but the new rule should cross-reference it by path
  rather than re-describing the header's full structure, to avoid two documents drifting out of
  sync on what a Lean copyright header looks like.
- **No local naming-leak precedent found in this repository**: a repo-wide search
  (`grep -rli "authors:\|copyright"` under `.claude/rules/` and `grep -rl -i "attribution"`
  under `.claude/rules/` and `.claude/context/`) turned up no file implementing an
  authorship-attribution rule and no file naming specific contributors in this context. The
  "repository where this convention is already in force" that the dispatch warns carries an
  untracked, gitignored, two-named-people version of this rule is evidently a *different*
  repository (one that loads this lean extension) — not this one. There is nothing in this
  repository's working tree to accidentally copy names from; the risk the dispatch flags does
  not materialize from local file contents here, only from an agent's own training/session
  memory of such a precedent, which the rule text below avoids by using only
  `<Original Author>`/`<Contributor>` placeholders.
- **`EXTENSION.md`'s own Rules line is a discretionary, out-of-scope touch point** (flagged, not
  acted on): `agent-system/extensions/lean/EXTENSION.md` line 19-20 currently reads: *"Rules
  (both apply to `**/*.lean`): `lean4.md` — Lean 4 conventions and MCP tool guidance;
  `plan-compliance.md` — plan-sequence compliance."* This is the merge source for the root
  `.claude/CLAUDE.md`'s `## Lean 4 Extension` section (per `merge_targets.claudemd` in the
  manifest). The dispatch's SCOPE BOUNDARY restricts delivery to "the rule and its manifest
  registration only," which this report does not override — but the planner should explicitly
  decide whether omitting the new rule from this summary line is acceptable (the rule would
  still deploy and take effect either way; omission only affects whether a human skimming
  `CLAUDE.md` sees it listed). This is purely a documentation-discoverability question, not a
  functional gap.

### External Resources

Not applicable — this is a self-contained repository-convention task with no external
library/API dependency. No web research was performed; the codebase's own existing template and
sibling rule files are the authoritative sources of style and mechanism.

## Recommendations

Create `agent-system/extensions/lean/rules/authorship-attribution.md` with the following
content (names no one, uses only placeholders, states the threshold inline per the dispatch's
HARD CONSTRAINT and THE THRESHOLD IS PART OF THE RULE requirements):

```markdown
---
paths: "**/*.lean"
---

# Lean File Authorship Attribution

## Path Pattern

Applies to: **/*.lean

## Core Principle

A Lean file's header records who contributed its content, not merely who last touched it. When
an agent materially edits a `.lean` file, it updates the file's `Authors:` line to reflect that
contribution — but only when the edit crosses the threshold below, and never by altering the
`Copyright (c)` line, which records the file's original copyright holder and is never rewritten
by a later contribution.

See `context/project/lean4/templates/new-file-template.md` for the full header block structure
(`Copyright (c) {year} {author}. All rights reserved.` / license line / `Authors: {author}`).
This rule governs only how the `Authors:` line is maintained on an existing file; it does not
change how a new file's header is first written.

## When an Edit Earns an Attribution

A change EARNS an `Authors:` entry when it alters a declaration, a proof, or the substance of a
docstring.

A change does NOT earn an entry when it is:
- an import-list edit
- a mechanical rename or naming-convention propagation
- a lint or whitespace repair
- a typo fix
- a generated-file regeneration
- a merge of someone else's pull request

Without this threshold, a rename sweep across many files would over-attribute every file it
touches to the agent performing the sweep — a mistake as wrong as omitting a genuine
contributor, and harder to notice because it looks like diligence rather than error.

## How to Update the Line

When a qualifying edit is made and the file's `Authors:` line does not already name the
contributor the agent is working as:

1. Leave the `Copyright (c) <Year> <Original Author>. All rights reserved.` line untouched.
   This line is the file's original-copyright record, not a contributor roster.
2. Append the new name to the `Authors:` line, comma-separated, with the original author listed
   first:
   ```
   Authors: <Original Author>, <Contributor>
   ```
3. If the file already lists the current contributor, make no change to the `Authors:` line.

## Example

Before (qualifying edit about to touch a theorem's proof):
```lean
/-
Copyright (c) 2024 <Original Author>. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: <Original Author>
-/
```

After:
```lean
/-
Copyright (c) 2024 <Original Author>. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: <Original Author>, <Contributor>
-/
```
```

Implementation-phase checklist (for the plan/implement agents, not acted on here):
1. Write the file above to `agent-system/extensions/lean/rules/authorship-attribution.md`.
2. Add `"authorship-attribution.md"` to `agent-system/extensions/lean/manifest.json`'s
   `provides.rules` array (currently `["lean4.md", "plan-compliance.md"]`).
3. Run `bash agent-system/extensions/core/scripts/check-extension-docs.sh` (or whatever
   invocation this repo uses to run it) to get the pre-existing Rule H/I mechanical check for
   free — it should pass once steps 1-2 are both done and fail if either is done without the
   other.
4. Grep the new rule file for capitalized multi-word tokens outside the markdown code fences to
   double check no real name slipped in, per the ACCEPTANCE criterion ("a grep of the rule text
   for human names and repository names returns nothing") — the placeholders `<Original Author>`
   and `<Contributor>` are angle-bracketed precisely so this is easy to distinguish from a real
   name mechanically.
5. Decide (planner's call, flagged above, not pre-decided by this report) whether to also touch
   `agent-system/extensions/lean/EXTENSION.md`'s Rules summary line for discoverability; the
   dispatch's SCOPE BOUNDARY text reads as excluding this, so the default should be to leave it
   out unless the planner judges the discoverability gain worth a deliberate scope exception.

## Decisions

- The rule's header-structure detail is sourced by reference to the existing
  `new-file-template.md`, not duplicated, to keep one canonical definition of what a Lean
  copyright header looks like.
- The rule follows `plan-compliance.md`'s fuller shape (frontmatter + `## Path Pattern` body
  section + `## Core Principle`) rather than `lean4.md`'s terser reference-sheet shape, because
  it is a procedural behavior rule, not a tool cheat-sheet.
- No gate script, waiver-baseline mechanism, or contributor list is proposed, per the dispatch's
  explicit SCOPE BOUNDARY — those remain the consuming repository's own concern.

## Risks & Mitigations

- **Risk**: a future implementer might be tempted to recall and port the two-named-people
  precedent from memory/training rather than writing the generic rule fresh. **Mitigation**:
  the drafted rule text above already uses only `<Original Author>`/`<Contributor>` placeholders
  throughout, including in its worked example, so adopting it verbatim carries no name-leak risk.
- **Risk**: `check-extension-docs.sh`'s Rule H could fail the implementation if the manifest
  edit and the new file land in separate, non-atomic commits with a gap between them. **Mitigation**:
  not this phase's concern, but worth flagging to the implementer — land both in the same
  change/commit.
- **Risk**: scope creep into `EXTENSION.md` or a gate/waiver mechanism, both explicitly
  out-of-scope per the dispatch. **Mitigation**: flagged explicitly above as a planner decision
  point (EXTENSION.md) or hard exclusion (gate/waiver), not silently expanded or silently
  dropped.

## Context Extension Recommendations

None — the one relevant piece of context (`new-file-template.md`) already exists and already
documents the header structure this rule depends on; no new context file is warranted. The rule
file itself is the only new artifact this task's implementation phase should create.

## Appendix

- Search queries / commands used:
  - `python3 -c "json.load(open('.claude-extensions.json'))..."` to resolve
    `extensions.lean.source_dir`
  - `find agent-system/extensions/lean -maxdepth 2 -type d`
  - `cat agent-system/extensions/lean/manifest.json`
  - `ls .claude/rules/ | grep -i -E "auth|copyright|attrib"` and
    `grep -rl -i "authors:\|copyright" .claude/rules/`
  - `grep -rn "Authors:" --include=*.md -i .` / `grep -rln "Copyright (c)" . --include=*.md`
  - `cat agent-system/extensions/lean/context/project/lean4/templates/new-file-template.md`
  - `grep -n "rules" agent-system/extensions/lean/index-entries.json`
  - `grep -rln "provides\.rules" agent-system/extensions/core/scripts/*.sh`
  - `sed -n '500,560p' agent-system/extensions/core/scripts/check-extension-docs.sh`
  - `grep -n "Rules\|lean4.md\|plan-compliance.md" agent-system/extensions/lean/EXTENSION.md`
- References:
  - `agent-system/extensions/lean/manifest.json`
  - `agent-system/extensions/lean/rules/lean4.md`
  - `agent-system/extensions/lean/rules/plan-compliance.md`
  - `agent-system/extensions/lean/context/project/lean4/templates/new-file-template.md`
  - `agent-system/extensions/core/scripts/check-extension-docs.sh`
  - `agent-system/extensions/lean/EXTENSION.md`
