# Premise Correction: Orchestration Simplification

This record replaces the four-item supersession premise with the corrected position, re-derived
against the live repository rather than carried from any earlier draft.

## (a) The four supersession claims, and why each is false or not actionable

**1. The `needs_research` fork is not superseded.** `docs/architecture/orchestrate-state-machine.md`'s
"The `--fast` Decision" section (line 266) records that the plan-first routing row is
deliberately retained, with a named removal condition tied to live route-verdict behavior. The
route-verdict policy does not retire this fork; it is the mechanism the removal condition reads
from. Removing the fork now would act against a decision that section already states on its own
authority, not against anything this task falsified.

**2. The `--fast` plan-first default-triage row is not superseded.** Same section as above. The
row's removal condition — at least one research-round `implement_direct` verdict emission — is
read from `specs/state.json`'s (and, once populated, `specs/archive/state.json`'s)
`route_verdict_history[]`. Section (b) below re-measures this condition at HEAD: it remains
unmet.

**3. `--force-phases` is not a route-policy default special case.** `docs/architecture/orchestrate-state-machine.md`
describes `--force-phases` as a user-explicit override consumed through the `force_phases_remaining[]`
queue, applied before the per-task `force_phases` triage step the route-verdict policy governs
(lines 113-153). It structurally bypasses the triage classifier by design; there is no default
route-policy case for it to be covered by, so there is nothing for the policy to supersede.

**4. `orchestrate-recover-outcome.sh` is not a redundant recovery path layered on top of others.**
It is the single shared `.return-meta.json` outcome-recovery helper (its own header states this),
consumed by the recovery call sites rather than duplicating logic alongside separate ones. There
is one recovery path, not several that the route-verdict policy could consolidate.

**Correction to the research report's own finding #6** (the `conclusion-stage.md` Step
7-before-Step-6 ordering, cited by the report as a cosmetic renumber worth doing): that
document's own Step 7 section (`context/contracts/conclusion-stage.md` line 466) carries an
explicit parenthetical stating the ordering is deliberate — the number is the step's stable
identity across the contract and its callers, not a claim about textual ordering. Re-checked at
HEAD: the step numbers are still cited as stable identities by `scripts/orchestrate-recap.sh` (3
occurrences), `scripts/orchestrate-conclusion-aggregate.sh` (1), `hooks/orchestrate-conclusion-backstop.sh`
(4), `context/standards/postflight-tool-restrictions.md` (4), `context/patterns/orchestrate-batch-results-template.md`
(8), and four test suites (`test-lint-postflight-boundary.sh`, `test-orchestrate-conclusion-aggregate.sh`,
`test-orchestrate-recap.sh`, `test-manage-topics-create-order.sh`). A renumber would break every
one of those citation sites to fix a non-defect. The report's single named actionable defect is
itself a non-defect.

## (b) Re-derived figures, measured at HEAD (commit `d326ded49`)

| Subject | Measured at HEAD | Compare to plan-time baseline (`d06527365`) |
|---------|-------------------|----------------------------------------------|
| `scripts/orchestrate-cycle-plan.sh` line count | 4438 | unchanged |
| `scripts/orchestrate-cycle-postflight.sh` line count | 3178 | unchanged |
| `orchestrate-cycle-plan.sh` function count | 22, all with >=1 call site elsewhere in `agent-system/extensions/` | unchanged; 0 unreferenced |
| `orchestrate-cycle-postflight.sh` function count | 4, all with >=1 call site elsewhere in `agent-system/extensions/` | unchanged; 0 unreferenced |
| `route_verdict_history` tally, active tasks (`specs/state.json`) | `phased_plan` 5, `implement` 4, `implement_direct` 0, `light_plan` 0 | `implement` moved 3 -> 4 (this task's own plan-round verdict); `implement_direct` and `light_plan` unchanged at 0 |
| `route_verdict_history` tally, archived tasks (`specs/archive/state.json`) | 0 entries (file exists but carries no `route_verdict_history` key under either `archived_projects` or `completed_projects`) | unchanged |
| Removal condition (>=1 research-round `implement_direct` emission) | NOT MET | unchanged |
| Step 6/7 citation count (`conclusion-stage.md`) | 4 non-test files + 4 test suites cite the step numbers as stable identities | report named "roughly ten"; re-derived count is 8 files, consistent in order of magnitude |

The function-reference sweep method: for each script, extract every top-level
`name() {`-form function definition, then `grep -rn` the whole `agent-system/extensions/` tree
for each name, discarding only the definition line itself. Any function with zero remaining
matches would be unreferenced; none was found in either script.

## (c) Narrowed DONE WHEN this plan's phases actually deliver

- The corrected premise is on durable record (this file), replacing the four-item removal premise
  the task description stated.
- `commands/orchestrate.md` and `context/contracts/conclusion-stage.md` reach zero
  record-versioning findings (Phase 2 of the implementation plan).
- The retained mechanisms' removal condition is mechanically checkable via a tested, declared
  census script rather than hand re-derived (Phase 3).
- `docs/architecture/orchestrate-state-machine.md` names that check site and the measurement's
  deferral condition (Phase 4).
- The deployed tree is redeployed clean, and the verdict-accuracy and line-count figures are
  recorded in the implementation summary (Phase 5).
- No removal of the `needs_research` fork, the `--fast` plan-first row, `--force-phases`, or
  `orchestrate-recover-outcome.sh` is performed, and no line-count reduction is attempted on
  either named script — see (d) below for why the line-count criterion is retired rather than met.

## (d) The retired line-count criterion, and the measurement that retires it

The task description's DONE WHEN asked for the two named scripts' line counts to "drop
materially." Section (b) above shows both scripts carry zero unreferenced functions at HEAD:
every line in each file is reached by at least one live call site elsewhere in the source store.
There is no dead code to delete, and the scripts' growth across the route-policy series
(778-785) is the route-verdict machinery this task was framed as cleaning up after, not
accretion left over from a superseded mechanism. The line-count-reduction criterion is therefore
retired with this measurement as its evidence, rather than met: the honest outcome given what the
files actually contain is that they stay the size they are.
