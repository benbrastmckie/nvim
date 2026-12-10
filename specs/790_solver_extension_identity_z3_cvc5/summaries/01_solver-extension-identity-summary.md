# Implementation Summary: Task #790

- **Task**: 790 - Turn the z3 extension into a solver extension that both SMT backends are
  first-class in, shaped so that a task of another type can reach it
- **Status**: [COMPLETED]
- **Started**: 2026-12-09
- **Completed**: 2026-12-09
- **Effort**: ~9.5 hours
- **Dependencies**: None (foundational)
- **Artifacts**: plans/01_solver-extension-identity.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The `z3` extension is renamed to `solver`: a routing+capability hybrid that keeps `task_type`
and its two agents for work whose SUBJECT genuinely is a solver, while a new `EXTENSION.md`
Context Pointers route lets a task of any other type (the motivating case is `lean4`) read the
solver context directly without touching `task_type` or routing. The context tree widens so
cvc5 stands beside z3 (backend selection, all five quantifier-instantiation strategies, resource
units preferred over wall time, every existing encoding pattern kept and generalised). Every one
of the 37 content-matching plus 1 filename-only cross-reference received an explicit, recorded
verdict and — for the 31 identity references outside the extension's own 14 files — a landed
rename; the 4 library files, 2 unrelated test-label files, and the 1 out-of-scope identity row
were left demonstrably untouched.

## What Changed

- `agent-system/extensions/z3/` -> `agent-system/extensions/solver/` (14 files renamed/rewired):
  `manifest.json` (`task_type: "solver"`, duplicate `z3` routing alias in all three ops,
  `keyword_overrides.solver`), `index-entries.json`, `opencode-agents.json`, both agents, both
  skills, and the widened `context/project/solver/` tree (8 files: 5 generalised, 3 new —
  `domain/backend-selection.md`, `patterns/quantifier-instantiation.md`,
  `patterns/resource-limits.md`).
- `agent-system/extensions/solver/EXTENSION.md` — new `## Solver Extension` section: Task-Type
  Routing table, Context Pointers subsection, the solver-subject-vs-capability-consumption
  statement, the shape statement against the `git`/`sapience` model, and the migration
  instruction.
- `agent-system/extensions/solver/README.md` — Installation-section migration instruction;
  Context Tree table with a registration-description conclusion for every rewritten note.
- 25 cross-extension identity references renamed across `extensions/README.md`,
  `extensions/approvals/README.md`, and 23 files under `extensions/core/` (routing tables,
  curated path arrays, enumerations, script usage examples, `index-entries.json`).
- The agent-contract lint triad (`lint-agent-contracts.sh`'s six curated arrays,
  `test-lint-agent-contracts.sh`, `test-lint-agent-contracts-heartbeat.sh`) and the three-part
  collapsed-blocks fixture rename (`registry.tsv`, the fixture file, `core/manifest.json`'s
  `provides` entry) — value-only edits that left both contract-bullet content and fixture
  bodies untouched.
- `specs/790_solver_extension_identity_z3_cvc5/records/identity-reference-verdicts.md` — the
  per-file verdict record for the full 38-item census.
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` — a reviewed,
  dated eager-load baseline move (75,600 B -> 75,700 B), following that file's own established
  convention, closing a small regression this rename caused.

## Decisions

- The extension keeps routing as a hybrid rather than modeling the pure-capability `git`/
  `sapience` shape, because the task description requires keeping `task_type` and the two
  agents, and `extension-development.md` forbids `keyword_overrides` on a routing-exempt
  extension with no routing block.
- The cross-type reach is an `EXTENSION.md` Context Pointers section, not an `index-entries.json`
  `load_when`/`on_demand` restructuring — measured: 156 `on_demand` entries exist and none has a
  non-empty `load_when.task_types`, so combining them would be unprecedented with untested
  semantics.
- Both alias mechanisms (`keyword_overrides.solver.aliases` and a duplicate `z3` routing key)
  are implemented, since they cover different moments: the former fires only at `/task`
  creation, the latter keeps an already-persisted `task_type: "z3"` record dispatchable.

## Plan Deviations

- **Phase 2/3/5 (verification-cost)**: `verify-touched.sh`'s generic selector resolved an
  impractical, unrelated-to-content suite battery (73 suites for Phase 2's 7 files; a 21-suite
  battery for Phase 4's 2 files) that did not complete within a reasonable time in several
  attempts. Substituted direct, targeted checks (the phase's own named gate/suite invocations)
  already covering the same ground, confirmed in each phase's progress file.
- **Phase 2/3 (gate deferral)**: gates 6 and 26, asserted ABSOLUTE in Phases 2 and 3's own
  Verification sections, had a genuine cross-phase dependency on Phase 6 (gate 6) and Phase 5
  (gate 26) respectively — the plan's wave ordering placed Phase 2 before that wave. Deferred and
  re-confirmed absolutely once the dependent phases landed, and again at Phase 7's close.
- **Phase 3 (self-fix)**: Phase 3's own `README.md` Context Tree table initially used
  `previously ...` phrasing, which `check-record-versioning.sh` correctly flagged as 5 new
  ADVISORY occurrences. Rewritten to state the current design only before Phase 6's commit
  landed; confirmed baseline-exact (963 ADVISORY) afterward.
- **Phase 6 (alphabetical ordering)**: five of `lint-agent-contracts.sh`'s six curated arrays
  (plus the heartbeat test's `OWNERSHIP_PATHS` array) are strictly alphabetically sorted; the
  renamed entry was repositioned to its correct sorted slot rather than left at the old `z3`
  end-of-alphabet position.
- **Phase 7 (self-caused regressions, fixed in place)**: the redeploy surfaced three issues not
  named in the plan — an eager-load budget overage (46 B, from the single-word
  `merge-sources/claudemd.md` rename; closed via the config file's own established dated
  baseline-move convention), `EXTENSION.md` exceeding the 60-line Rule U limit by 2 lines
  (trimmed without content loss), and a stale deployed-tree orphan left by
  `deploy-headless.sh`'s additive-only resync (removed directly). All three confirmed green
  after subsequent redeploys. Full detail in each phase's progress file.

## Verification

- Build: N/A (no compiled artifact)
- Tests: `test-install-uninstall-extension.sh` and the full extension-specific suite set PASS;
  the real extension round-trips cleanly through a scratch-repository install, a Lua
  `manager.load`/`unload` rehearsal (confirming the merged `CLAUDE.md` section), and uninstall.
- Files verified: Yes — `verify-deploy.sh` full run PASS 43/43; the named gate subset
  (3,5,6,7,13,26) PASS 7/7 absolute; `check-task-references.sh` PASS 0;
  `check-record-versioning.sh` 3 BLOCKING / 963 ADVISORY (exact baseline match);
  `lint-agent-contracts.sh` exit 0, Failed 0.

## Impacts

- Every repository that loaded the old `z3` extension must regenerate its `.claude/` tree (see
  `EXTENSION.md`'s and `README.md`'s migration instruction); an already-persisted
  `task_type: "z3"` record stays dispatchable throughout via the manifest's duplicate `z3`
  routing key, and a new description naming `z3` resolves via `keyword_overrides.solver.aliases`.
- A `lean4` (or any other type) task can now consume the solver context without ever touching
  `task_type` or routing, via `EXTENSION.md`'s Context Pointers route.
- `.opencode/extensions/z3/` (a git-tracked, independently diverged parallel copy, 14 files, 8 of
  14 differing from the source store even before this task) receives no mirrored change — it is
  reached by no live writer and covered by no gate's `input_corpus`.

## Follow-ups

- `extensions/approvals/README.md`'s "minimal shape" characterization is already inaccurate (the
  extension has both `task_type` and `routing_agents`); this task renamed only the identifier,
  not the underlying claim.
- A named extension-rename procedure in `docs/guides/creating-extensions.md`, generalising the
  checklist this task performed once, is recorded as a follow-up rather than written here.
- `generate-context-line-counts.sh`'s header comment claimed six extensions entirely lack a
  `line_count` key; measured false for all six (not only the `z3`/`solver` member this task's
  scope covers) — the other five extensions' staleness is left for a future record.
- **Operator-run, deferred by necessity**: a live end-to-end `/orchestrate` run of a
  `task_type: solver` record and of an already-persisted `task_type: z3` record, to confirm both
  dispatch. This dispatched implementation agent cannot invoke `/orchestrate` itself. Phase 2's
  gate-7 assertion and `test-routing-resolution.sh` already cover the static resolution.

## References

- `specs/790_solver_extension_identity_z3_cvc5/plans/01_solver-extension-identity.md`
- `specs/790_solver_extension_identity_z3_cvc5/reports/01_solver-extension-identity.md`
- `specs/790_solver_extension_identity_z3_cvc5/records/identity-reference-verdicts.md`
- `specs/790_solver_extension_identity_z3_cvc5/handoffs/` (seven phase-end handoffs)
