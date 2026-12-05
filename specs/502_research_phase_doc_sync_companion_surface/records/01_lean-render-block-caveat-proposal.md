# Proposal: `render_block` Description-Column Preservation, Addressed to the LEAN Extension

**Addressed to**: the LEAN extension's `context/project/lean4/patterns/plan-authoring-gate-collisions.md`
and its owning record. Confirmed on disk at
`agent-system/extensions/lean/context/project/lean4/patterns/plan-authoring-gate-collisions.md`
(and its deployed mirror `.claude/context/project/lean4/patterns/plan-authoring-gate-collisions.md`)
at the time this proposal was written. This task does not write into that record's declared
files — the note below is a proposal for that record's own owner to act on, not an edit this
task performs.

## The Fact

`scripts/check-module-invariants.sh`'s `render_block` function regenerates a module-inventory
block's **Lines** column from live measurement on every run, but **preserves** the existing
block's **Description** column verbatim — it is never recomputed or overwritten by the
generator. A hand edit to a Description cell therefore **survives regeneration**, while the
Lines cell next to it does not.

This makes the module-inventory block a **mixed-provenance generated surface**: most of it is
genuinely regenerated and unsafe to hand-edit, but the Description column specifically is
hand-authored and durable. A research or plan agent reasoning about this surface under the
general rule "generated surfaces are regenerated, so a hand edit there is lost" will predict the
opposite of what actually happens for that one column.

## Why This Belongs Here, Not in the Core Research Contract

`context/processes/research-workflow.md` and `agents/general-research-agent.md` (amended
elsewhere in this task) now carry a repository-agnostic obligation: identify the
generated/derived companion surface for an anticipated edit, name its owning generator, and name
any column or region of it that is hand-authored and survives regeneration. That obligation is
generic by design — it does not and should not enumerate any one repository's specific
generators.

The `render_block` fact itself is Lean/typst-specific (it names a specific script,
`check-module-invariants.sh`, and a specific generated block shape that only exists in a
Lean-toolchain repository). Writing it into the core contract would misrepresent a narrow,
single-toolchain fact as a universal rule. It belongs in a Lean-specific pattern note instead,
where a plan author already consults `plan-authoring-gate-collisions.md`'s per-condition
checklist before writing a Lean-touching phase's verification criteria.

## Proposed Addition

Add a new condition to `plan-authoring-gate-collisions.md` (or extend Condition 1, which already
covers the module-inventory-block surface), stating:

- The module-inventory block's Description column is **preserved**, not regenerated, by
  `render_block`; only the Lines column is refreshed from live measurement.
- A plan author should therefore expect a hand-authored Description cell to survive a
  regeneration pass, and should not assume the whole block is opaque to intentional hand-editing
  — only the Lines column is.
- Conversely, a Scope Hypothesis that predicts zero mentions of a renamed construct anywhere in
  a README, on the theory that any such mention would live in a fully-regenerated block, should
  specifically check the Description column of every inventory block the rename could plausibly
  touch, since that cell will not be overwritten by the generator and a stale mention there will
  persist silently.

## Disposition

The generator (`check-module-invariants.sh`'s `render_block`) is correct as designed. This
proposal asks only that its Description-preservation behavior be **documented** in the LEAN
extension's own plan-authoring guidance, not changed.
