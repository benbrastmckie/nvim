# Light-Tier Plan Size Survey

Measured at the Phase 1 dispatch of this task against live `specs/state.json` and the plan files
on disk at HEAD, not reused from the task description's carried figure.

## Non-terminal, plan-linked tasks

Every `active_projects[]` entry in `specs/state.json` whose status is not `completed`,
`abandoned`, or `expanded`, and that carries a linked plan artifact:

| Task | Status | Plan Tier | Plan size (bytes) |
|------|--------|-----------|--------------------|
| 593 | implementing | light | 15502 |
| 808 | partial | phased | 58752 |
| 888 | implementing | light | 21226 |

Only two `light`-tier plans exist in the live, non-terminal set (593's own plan, and 888's); 808
is `phased` and out of scope for the `light` target. Both `light` plans exceed the ~10240-byte
target: 593 by 51.4% (15502 vs 10240), 888 by 107.3% (21226 vs 10240). The description's carried
figure ("12,509-byte enumerated plan") does not match this plan's current measured size
(15502 bytes) — the plan grew between the description being drafted and this survey, as expected
of a carried-unverified figure; the survey proceeds from the live measurement, not the carried one.

## Enumerated-region byte share

Enumerated regions counted: task checklist lines (`^- \[[ x]\]`), per-phase `Files to modify`
bullet lines (`` ^- ` ``), and table rows (`^\|`, covering the Dependency Analysis wave table).

| Task | Total bytes | Checklist | Tables | Files-to-modify | Enumerated total | Enumerated share |
|------|-------------|-----------|--------|------------------|-------------------|-------------------|
| 593 | 15502 | 2385 | 119 | 1946 | 4450 | 28.7% |
| 888 | 21226 | 2280 | 1038 | 2725 | 6043 | 28.5% |

## Overage after subtracting enumerated regions

| Task | Prose-only bytes (total − enumerated) | vs. 10240 target |
|------|------------------------------------------|--------------------|
| 593 | 11052 | 7.9% over |
| 888 | 15183 | 48.3% over |

## Chosen route: (c) no change

This plan's own Scope Hypothesis (Phase 1) predicted the overage would be "dominated by
enumerated regions, making route (a) or (b) likelier than (c)" — the measurement contradicts
that prediction. Enumerated regions are a consistent ~28% of plan bytes across both surveyed
plans, not the dominant contributor; prose is. Subtracting the entire enumerated region from each
plan still leaves both over the 10240 target — 593 by 7.9%, 888 by 48.3% — so neither an
enumeration allowance in guidance (route a) nor a checker that measures the plan minus its
enumerated regions (route b) would bring the observed `light` plans under target. Adopting
either route on this evidence would be guidance/implementation theater: a change justified by a
hypothesis the data does not support, for a check that is advisory-only (WARN, not error) today
regardless. Per the task's own instruction, the 10240 figure is not raised on this evidence
either — raising it was never on the table before the observed size fit, and 888's 48.3% residue
after the most generous possible exclusion shows the observed size does not fit.

Route (c), no change, is recorded as the chosen route: `plan-format.md`'s `## Plan Tiers`
guidance and `validate-artifact.sh`'s light-tier size check are left as they stand. Amendment 5's
own enforcement-level subsection in `plan-format.md` (Phase 2) states this survey's result and
its reasoning rather than introducing a new mechanism.
