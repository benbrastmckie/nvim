---
paths: specs/**/plans/**
---

# Plan Format Checklist

Full specification: `.claude/context/formats/plan-format.md`

**Required metadata fields**: Task, Status, Effort, Dependencies, Research Inputs, Artifacts, Standards, Type (Markdown block, not YAML frontmatter).

**Required sections**: Overview, Goals & Non-Goals, Risks & Mitigations, Implementation Phases, Testing & Validation, Artifacts & Outputs, Rollback/Contingency. These seven are the `phased`-tier set; see the next item for the `light`-tier set.

**Optional `**Plan Tier**` field** (`light` | `phased`; both `**Plan Tier**:` and
`**Plan Tier:**` punctuation accepted): absent means `phased`, so this field never retroactively
fails a plan authored before it existed. `phased` requires all seven sections listed above;
`light` requires only Overview, Implementation Phases, Testing & Validation (the other four are
permitted, not failed, in a light plan). A `light` plan also targets <= ~10KB. See
plan-format.md's `## Plan Tiers` section for the full required-sections-by-tier table, the
light-tier measurement rule, and the naming-collision note against the per-phase
`**Verification Tier**` vocabulary below.

**Current enforcement level (both new checks above)**: WARN in default mode; `--strict`
promotes, through the same `total_issues = errors + warnings` branch every other advisory check
here uses — no new strictness logic. Promotion criterion: promote to error once a default-mode
sweep of every non-terminal, plan-linked task under `specs/` shows zero `light` plans newly
warning (future task). An unrecognized `**Plan Tier**` value warns and falls back to the
`phased` (stricter) set, never to `light`.

**Phase heading format**: `### Phase N: {name} [STATUS]` -- status lives ONLY in the heading. The
valid-marker list is CLOSED at six documented values: `[NOT STARTED]`, `[IN PROGRESS]`,
`[COMPLETED]`, `[COMPLETED WITH EXCLUSIONS]`, `[PARTIAL]`, `[BLOCKED]`. Any other bracket content
is a validation error. In particular, `[DESCOPED]` is explicitly rejected -- it is not a member of
this enum -- and its replacement is `[COMPLETED WITH EXCLUSIONS]` with a full
`#### Reasoned Exclusions` record. No emojis. The enum, the canonical number-token grammar, and
non-conforming-heading detection are all sourced from `scripts/lib/phase-heading-patterns.sh`; see
`context/formats/plan-format.md`'s "Canonical phase-heading shape" subsection for the full
grammar and the loud-non-conformance contract.

These are the **phase-heading** markers, scoped to a single phase within a plan. They are a
distinct, narrower vocabulary from the plan-level `- **Status**:` field documented in
plan-format.md (which uses `{NOT STARTED, IMPLEMENTING, PARTIAL, BLOCKED, ABANDONED, COMPLETED}`
and has no `[IN PROGRESS]` value, and no `[COMPLETED WITH EXCLUSIONS]` value). See
plan-format.md's "Plan-level vs. phase-level markers" subsection for the full rationale behind
the asymmetry.

**`[COMPLETED WITH EXCLUSIONS]` record requirement**: a phase heading carrying
`[COMPLETED WITH EXCLUSIONS]` REQUIRES a `#### Reasoned Exclusions` subsection in the phase body,
with minimum columns `Item | Reason | Evidence` — see plan-format.md's `## Reasoned Exclusions`
section for the full format and status-markers.md's `[COMPLETED WITH EXCLUSIONS]` subsection for
the outcome's five-condition admission test. **Current enforcement level for this checklist
item**: advisory prose only, unless and until `scripts/validate-artifact.sh` grows a
corresponding check — the same advisory-first status the `**Verification Tier**` item documents
for itself below, stated honestly rather than implied.

**Required per-phase fields**: `**Verification Tier**` (required, one of `prose`, `local`,
`interface`, `full`), `**Commit Mode**` (optional, default `per-substep`; the other value is
`atomic-batch`), `**Scope Hypothesis**` (conditional — required whenever the phase asserts a
count, an enumerated file list, or a scope estimate). Both `**Field**:` and `**Field:**`
punctuation forms are accepted. See plan-format.md's `## Verification Tiers` section for the
full vocabulary, blind-spot definitions, and the tie-break rule.

**Current enforcement level**: advisory (warn), not error. `scripts/validate-artifact.sh` checks
each phase's `**Verification Tier**` field individually and emits a warning per untiered phase;
default-mode validation still exits 0 on tier warnings alone, so plans authored before this
vocabulary existed continue to pass. `--strict` mode enforces it today. This is deliberate, not
an oversight — see plan-format.md's "Enforcement level" subsection for the promotion criterion.

**A phase's verification criteria naming a lint or other tool invocation must name the
repository's sanctioned entry point for that tool, never the bare underlying binary, and must
check the invoked command's exit status rather than only diffing captured stdout against a
baseline** — see plan-format.md's "Naming a tool's entry point in verification criteria"
subsection under `## Verification Tiers` for the full rationale. **Current enforcement level**:
advisory prose only, with no corresponding `scripts/validate-artifact.sh` check.

**A phase's verification criterion that invokes a gate whose scope exceeds the phase's own edit
scope, and that gate is not green at the task's starting commit, must be phrased
baseline-relative rather than absolute** — a standing-finding-count gate takes a verdict of the
form "no new findings relative to the recorded baseline", and a multi-check aggregator whose
single exit code conflates independent checks takes a per-check assertion naming which
sub-checks must pass and which is held at baseline — see plan-format.md's "Baseline-relative
criteria for a gate that is not green at the starting commit" subsection under `## Verification
Tiers` for the full rule, including the escape hatch for a gate that is green at the starting
commit. **Current enforcement level**: advisory prose only, with no corresponding
`scripts/validate-artifact.sh` check.

**A phase's verification criterion that invokes a deployed-vs-source drift gate, where the same
plan contains a later phase declaring `` `__WHOLE_TREE__` ``, must phrase that criterion as the
phase's own dischargeable suites plus the drift gate deferred by name to the redeploy phase,
never an absolute clean pass before that phase runs** — see plan-format.md's "Pre-redeploy
criteria for a deployed-vs-source drift gate" subsection under `## Verification Tiers` for the
full rule, including the sibling rule it is distinct from and the two-discharge-point
distinction. **Current enforcement level**: advisory prose only, with no corresponding
`scripts/validate-artifact.sh` check.

**A phase's verification criterion or task instruction naming a subject whose content resolves
from the deployed `.claude/**` tree, where an earlier phase of the same plan already made the
corresponding source-store edit, must either run at or after the plan's redeploy phase or
declare one of three named true-read mechanisms** — see plan-format.md's "True-read obligation
for a pre-redeploy step naming a deployed-tree subject" subsection under `## Verification
Tiers` for the full rule. **Current enforcement level**: advisory prose only, with no
corresponding `scripts/validate-artifact.sh` check.
