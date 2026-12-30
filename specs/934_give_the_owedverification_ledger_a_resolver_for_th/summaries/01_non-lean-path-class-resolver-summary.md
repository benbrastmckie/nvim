# Implementation Summary: Task #934

- **Task**: 934 - Give the owed-verification ledger a resolver for the non-Lean path classes
- **Status**: [COMPLETED]
- **Started**: 2026-12-29T23:47:00Z
- **Completed**: 2026-12-30T01:30:00Z
- **Effort**: ~2.3 hours
- **Dependencies**: None
- **Artifacts**: plans/01_non-lean-path-class-resolver.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`verify-touched.sh` now gives every non-Lean path class a real coverage answer, and the owed-ledger
discharge write actually fires. Two independent defects produced the one symptom: no per-class
declaration existed for the classes this tree carries, and the discharge loop visited only the
current invocation's own batch, so a row written in one cycle was never revisited by any later
clean run. A third defect surfaced only once those two were fixed: the close's own battery could
not reach `gate_exit_code -eq 0`, the discharge's first gating condition, because a completed
task had left a new test suite unclassified. All four phases are closed — Phases 1-3
`[COMPLETED]`, Phase 4 `[COMPLETED WITH EXCLUSIONS]` for the one criterion no dispatch can
observe from inside the invocation that produces it.

## Premise Re-Validation

Every carried figure in the task description was checked against live state before acting:

| Carried claim | Live measurement | Verdict |
|---|---|---|
| 141 task dirs, 329 rows | 143 dirs, 332 rows | Confirmed in substance (+2 dirs, +3 rows accrued since) |
| 0 of 329 ever discharged | 0 of 332 | Confirmed |
| 0 rows name a `.lean` path | no `.lean` in the class distribution | Confirmed (the Lean resolver works) |
| identical reason string on every row | 332/332 identical | Confirmed |
| 191 `.md`, 81 `.sh`, 37 `.lua`, 12 `.json`, 3 `.jsonl`, 2 `.py`, 2 `.log`, 1 `.js` | 194 `.md`, all others byte-identical | Confirmed |

One fact the description did not carry, measured here and load-bearing for Phase 2: only **8** of
those 332 rows sit under active `specs/*/records/`; the other **324** are under
`specs/archive/*/records/`, which a `specs/*/records/` glob structurally does not reach. The
archive exclusion is deliberate: an archived task is closed and its ledger is history.

## What Changed

- `agent-system/extensions/core/scripts/lib/unmapped-fallback-lib.sh` — added
  `UNMAPPED_FALLBACK_NO_GATE_SENTINEL` (`__NO_GATE_EXISTS__`) and disposition **(e)
  NO-GATE-BY-CLASS**, which runs nothing and writes **no** owed row; added the read-only
  `unmapped_fallback_class_census`, which unions this repository's own open owed rows with its
  working tree and reports each class's open count and declaration.
- `agent-system/extensions/core/scripts/verify-touched.sh` — new report-only `--class-census` mode
  (census plus a full-pipeline probe over every open owed row's own path; runs no suite and writes
  no record); preflight exemption for the new sentinel; `NO-GATE-BY-CLASS` summary heading,
  zero-coverage-refusal carve-out, and verdict-composition count.
- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` — the owed-sweep discharge loop
  now enumerates every `specs/*/records/full-sweep-owed.jsonl` under the project root instead of
  the invocation's own `mt_json.task_numbers`. Every gating condition is byte-identical.
- `agent-system/extensions/core/scripts/tests/suite-selection-noclass.data` — seven new per-class
  rows, all placed before the trailing `*.lean` row, plus header documentation for the new
  sentinel and the (d)/(e) distinction.
- `agent-system/extensions/core/scripts/tests/test-unmapped-fallback-lib.sh` — (e) classification,
  no-owed-write, (d)/(e) tag distinctness, mixed-row non-honouring, and eight census cases.
- `agent-system/extensions/core/scripts/tests/test-verify-touched.sh` — Cases T, U, V, W.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` — Cases 49-52.
- `agent-system/extensions/core/scripts/tests/test-suite-selection-data-shape.sh` — new-sentinel
  shape exemption, both sentinel polarities, and the live-corpus class-coverage assertion.
- `agent-system/extensions/core/context/standards/shell-script-testing.md` — the five dispositions,
  how to choose between a suite list / (d) / (e), the census, and tree-wide discharge.
- `agent-system/extensions/core/index-entries.json` — `line_count` refreshed via the sanctioned
  `generate-context-line-counts.sh --write` (gate-validated by check-extension-docs.sh Rule R).
- `agent-system/extensions/core/scripts/tests/suite-classification.data` — one row,
  `test-lean-vacuous-census.sh<TAB>unit<TAB>-`, in sorted position among its nine existing
  `test-lean-*` siblings. This is the third defect named in the Overview: without it, gate 8's
  boundary lint failed on the live corpus, the close reported `gate_exit_code=1`, and the owed
  sweep's first gating condition could never be met.

## Decisions

- **The earlier reading of zero discharged rows was correct and expected, not a defect in this
  work.** The handoff that recorded it named a branch under which `0` would be a real finding; that
  branch did not apply. Two independent reasons, each sufficient on its own: the last completed
  close (`specs/.orchestration/.batch-gate-sess_1798566211_97c8d2.log`, Dec 29 14:46) **predates**
  the deploy that put the tree-wide loop into the deployed tree (commit `6203474f3`, Dec 29
  16:55:09), and that close was **red** (`gate_exit_code=1`). A red or pre-deploy close discharges
  nothing by design.
- **The in-dispatch observation of the production write is a category error, not outstanding
  work.** `orchestrate-batch-gate.sh`'s owed sweep runs exactly once per `/orchestrate` invocation
  at the close, after every dispatch of that invocation has already returned — the pending marker
  `specs/.orchestration/batch-gate-pending-sess_1798587474_58a5a5.json` names
  `dispatch_seq {"934": 23}`, this record's own last dispatch, while still pending. Deferring it
  again would have bought another cycle with no progress, which one earlier dispatch pair already
  demonstrated. It is excluded with a full `#### Reasoned Exclusions` record instead; the write
  itself is never excluded, and `discharged_ts` was never hand-written.
- **Fixing a completed task's data omission was in bounds** because it was the live blocker on this
  phase's own declared verification criterion, the owning task was already closed so no other
  dispatch would ever supply the row, `suite-classification.data`'s own header states that
  cross-extension suites belong there, and the remedy was the exact one-line edit the lint's
  failure message prescribes. `file_scope` was widened through the sanctioned `--file-scope-add`
  route and the path landed by a scoped follow-up commit, never a widened pathspec.
- **The declaration stayed in `suite-selection-noclass.data`**, following the Lean precedent
  rather than re-deciding it. No new declaration surface and no manifest key: `verification_scope`
  is absent from `.claude-extensions.json` at every depth here, and creating it was out of scope.
- **(e) is a distinct sentinel from (d), not a reuse.** (d) asserts a mandatory gate *does* inspect
  the class; (e) asserts nothing does. Both avoid an owed row, for contrary reasons. Collapsing
  them would make every no-coverage record read as coverage to every downstream reader.
- **Most classes resolved to (d), not (e).** The decisive evidence was `scripts/gate-registry.data`:
  fifteen gates declare `@extensions` (every tracked file under `agent-system/extensions/**`),
  gate 4 declares `@repo,!specs/**`, and gate 22 declares `**/*.sh`. These run over the **live**
  tree in `verify-deploy.sh`, so a real gate genuinely inspects those classes.
- **Three candidate suites were considered and dropped as dishonest coverage.**
  `test-lint-scoped-commit-boundary.sh`, `test-lint-state-writer-boundary.sh` and
  `test-lint-directory-pathspec-boundary.sh` each state in their own header that they run against
  synthetic fixtures and "never depend on the live tree", so no real file of the class can affect
  their PASS/FAIL. The *lints* read the live corpus, but only as verify-deploy gates — which is
  exactly why those rows take (d) rather than a suite list.
- **`lua/*.lua` and `agent-system/extensions/*.py` took (e)** after checking both
  `gate-registry.data` (no row declares either corpus) and every corpus-scanning lint's own pattern
  list (none passes `*.lua` or `*.py` to `lint_corpus_scan_collect_files`). `.lua` is a first-class
  class in this Neovim repository, and its `:TestFile`/plenary specs are editor-invoked, not wired
  into the gate battery.
- **The class set is discovered, never hard-coded.** The census reads this repository's own ledger
  and tree; the live-corpus assertion fails on any class with open rows and no declaration, so a
  consumer repository carrying `.typ`/`.tsv`/`.yml`/`.txt` is checked against its own distribution.
- **Tree-wide discharge is a property of the RUN, not of who incurred the debt.** The obligation a
  row carries is "a later complete, unnarrowed batch-gate run"; the originating task number is no
  part of it.

## Plan Deviations

- **Task 3.5** skipped: no class needed a `suite-selection-map.data` row. Every path this record
  touched already resolves via an existing map row or basename pairing, and that file's own header
  warns that an unreachable row is maintenance debt.
- **Task 4.4 / final test criterion** altered: the in-dispatch OBSERVATION of the close's own
  write is excluded on its merits (Phase 4's `#### Reasoned Exclusions` record); the write itself
  is deployed, test-proven, and — after this record's last change — no longer blocked. See
  Decisions.
- **One task added to Phase 4 beyond the plan**: removing the standing blocking finding that made
  the close's own battery unable to reach `gate_exit_code -eq 0`.

## Verification

- Build: N/A
- Tests: Passed. Phase 1 tier 7/7; Phase 2 tier 9/9; Phase 3 tier 4/4 — each `0 failed (0 expected,
  0 NEW)`, run directly against the source store (`CORE_TEST_SUBJECT_MODE=source-store`). Phase 4's
  scoped touched-path check: 62 suites, 60 passed, 1 EXPECTED failure
  (`test-gate-cache-equivalence.sh`, a known load-sensitive roster entry) and 1 NEW failure
  (`test-notification-matcher-parity.sh`) confirmed **pre-existing and unrelated** — it aborts on
  the deliberately un-mirrored `.claude/merge-sources/settings-hooks.json` and passes 3/3 under
  `CORE_TEST_SUBJECT_MODE=source-store`, while this diff touches no notification or settings
  surface. Baseline-relative verdict: no new findings attributable to this work.
- Deploy: `deploy-headless.sh` -> `RESULT=landed_verify_clean`; verify-deploy PASS, 43 checks, 0
  failures. All three changes confirmed live in the deployed mirror.
- Batch deferral: the complete gate set, including the deployed-vs-source drift gate, was deferred
  by name to the once-per-invocation orchestration close, never independently run here.
- Close-battery unblock: `test-lint-unit-integration-boundary.sh` went from **14 passed / 1
  failed** to **15 passed / 0 failed**, the live-corpus violation being its only failure. Its
  redeploy: `RESULT=landed_verify_clean`, verify-deploy PASS, 43 checks, 0 failures. Scoped
  touched-path check over the one edited path: 4 suites selected, **4 passed, 0 failed (0
  expected, 0 NEW), 0 owed**, exit 0.
- Files verified: Yes.

## Impacts

- A task touching documentation, shell, Lua, JSON, JSONL, Python, log or JavaScript paths no longer
  leaves a standing owed obligation: `--class-census` reports **0** classes carrying open owed rows
  with no declaration, down from 2, and all 6 genuinely-unresolved open paths now classify
  COVERED-BY-GATE. The identical-reason fallback no longer fires for a declared class.
- The 8 open rows still under `specs/*/records/` are now reachable by the deployed discharge loop,
  where previously no later run could ever pay them — and, with the close's own blocking finding
  removed, a clean close can now actually reach the `gate_exit_code -eq 0` condition that permits
  the stamp.
- Gate 8's unit/integration boundary lint passes on the live corpus again, which unblocks a clean
  close for every task in this and future batches, not only this record's own rows.
- Repositories declaring their own classes gain a mechanical check that fails when a debt-accruing
  class has no declaration, rather than letting it accrue silently.

## Follow-ups

- **Read the production discharge count after the close** (an observation, not work — nothing is
  left for a dispatch to do). The close records it itself as `owed_discharged_count` in its
  `batch_gate` record and logs `owed sweep: discharged=N still_open=M`; independently:
  `find specs -mindepth 3 -maxdepth 3 -name full-sweep-owed.jsonl -exec cat {} + | jq -s '[.[]|select(.discharged_ts!=null)]|length'`.
  The write path is proven against a real out-of-batch row by Case 49 plus three negative cases
  (red, dry-run, narrowed), the deployed loop is tree-wide, 8 open rows sit within its reach, and
  the one blocking finding that made `gate_exit_code -eq 0` unreachable is gone. `discharged_ts`
  was never hand-written in any dispatch of this record.
- **A completed task can leave a tree-wide red that blocks an unrelated open task.** A new test
  suite needs a row in `suite-classification.data` or gate 8's boundary lint fails on the live
  corpus for everyone. Worth considering as a general closure check for any record that adds a
  suite, and worth suspecting first whenever a close is red on an UNATTRIBUTED finding naming a
  suite no task in the batch touched.
- **Pre-existing honesty gap, recorded not fixed**: `suite-selection-noclass.data`'s
  `agent-system/extensions/*/commands/*.md` row names two fixture-driven suites as covering. By that
  file's own header rule its honest form is the COVERED-BY-GATE sentinel. Out of scope here.
- **Pre-existing deployed-mode gap**: `test-notification-matcher-parity.sh` cannot pass in the
  deployed tree because `merge-sources/` is not mirrored into `.claude/`.
- **Tooling friction**: `git-commit-phase.sh --objective N` derives its stage list from that one
  objective's `files_touched`, not the union across the phase's completed objectives.

## References

- `specs/934_give_the_owedverification_ledger_a_resolver_for_th/plans/01_non-lean-path-class-resolver.md`
- `specs/934_give_the_owedverification_ledger_a_resolver_for_th/progress/phase-{1,2,3,4}-progress.json`
- `specs/934_give_the_owedverification_ledger_a_resolver_for_th/issues.jsonl`
- `agent-system/extensions/core/scripts/gate-registry.data` (the evidence behind every (d) row)
- `agent-system/extensions/core/context/standards/shell-script-testing.md`
