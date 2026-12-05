# Implementation Plan: Task #760

- **Task**: 760 - A mechanical check that a goal or milestone gate is met by named evidence
- **Status**: [IMPLEMENTING]
- **Effort**: 7.5 hours
- **Dependencies**: 759 (structured primary_goals with derived maturity) -- COMPLETED
- **Research Inputs**: specs/760_maturity_gate_evidence_check/reports/01_gate-evidence-check-model.md
- **Artifacts**: plans/01_gate-evidence-advisory-checker.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md, source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false
- **Starting Commit**: f3ba573941746220ed88c171326c5c14e45cdb7b
- **Integration Branch**: master

## Overview

Build an advisory checker that decides, per goal and per milestone, whether that entry's `gate`
prose is met by **authored, executable evidence** -- never by derived batch counts and never by
parsing the gate string. The research settled the evidence model before any code: a new optional
`gate_evidence[]` array of `{clause, check_command}` pairs lives on the roadmap entry beside the
`gate` it evidences, executed under the bounded-probe posture
`scripts/lib/derived-artifact-probe-lib.sh` already establishes. The checker emits one verdict per
entry from `{met, unmet, cannot-determine}`, with a named reason on every `cannot-determine`, and
is wired as a third advisory block in `orchestrate-conclusion-roadmap.sh` -- positioned after the
`milestone-review-handoff.sh` block, which is what makes the non-blocking guarantee structural
rather than a promise in prose.

### Research Integration

Five findings from the research report drive this plan's shape and are not re-litigated here:

- **A gate cannot be decided from its own prose** (Findings 1-2): 24 authored gates, 87-117
  clauses, predicates that are semantic assertions about behaviour. The evidence must be authored.
- **Member-derived evidence is structurally disqualified** (Finding 3): all 8 closed milestones
  carry zero declared members, so a landing-proof or summary-existence verdict would flip
  `met -> cannot-determine` on an entry that became *more* complete. `gate_evidence` lives on the
  same object as the `gate`, so it survives closing.
- **The execution contract already exists** (D1): `derived-artifact-probe-lib.sh` supplies the
  `( cd "$repo_root" && timeout "$BOUND" bash -c "$cmd" )` shape, the `124`-is-a-loud-timeout rule,
  and the drop-a-malformed-entry-with-one-warning posture. The new library copies that posture; it
  does **not** call `derived_probe_run_all`, whose entries come from `.claude-extensions.json`
  rather than from `specs/state.json`.
- **Wiring needs no new mechanism** (Finding 6): two advisory consumers already run back-to-back
  after the handoff block under a capture/print-to-stderr/never-act-on-exit-code idiom.
- **Coverage is disclosed, never asserted** (D3/R5): the clause-segment count prints beside the
  probe count and never changes a verdict. Both candidate threshold patterns were measured against
  the live corpus and behave unevenly.

Two research recommendations are adopted verbatim: `--json` on stdout with every human diagnostic
on stderr, so task 761 consumes verdicts without parsing prose (R6); and **no** wiring into
`validate-state.sh`, whose `--strict` mode promotes a WARN to an exit-blocking finding (R2).

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch's delegation context, so no roadmap file was read
and no roadmap phases are added. The research report records the relevant alignment independently:
this task owns exactly one clause of milestone M23's gate ("an advisory checker emits met, unmet or
cannot-determine per entry against named evidence, never a silent pass"), while the adjacent clause
about the slice invitation belongs to task 761. That boundary is honoured by R6's machine-readable
output rather than by this plan pre-empting 761's decisions.

## Premise Re-Validation

The dispatch flagged four description lines under Carried-Figure Discipline. Each was checked
against the research report **and** against live state at the starting commit above. All four hold;
the result is stated even where it only confirms the description unchanged.

| Flagged claim | Verdict | Evidence re-derived at plan time |
|---|---|---|
| Source store is the edit target (`agent-system/extensions/core/**`) | **Confirmed** | `.claude-extensions.json` resolves `.extensions.core.source_dir` to `/home/benjamin/.config/nvim/agent-system/extensions/core`; `scripts/` and `context/schemas/` both exist there; `integration_branch` is `master` |
| Must report inability honestly, same posture as `skipped_no_command` | **Confirmed, with the research's correction carried forward** | The `skipped_no_command` precedent lives in the **typescript** extension, not core (research Finding 7). Core's own naming/placement/exit model is the `check-*.sh` family. This plan follows core's family for naming and the three-state vocabulary for semantics |
| Depends on the structured goal shape (id/title/gate/milestone_ids) | **Confirmed** | `roadmapGoalEntry.properties` is exactly `aim, gate, id, milestone_ids, title`; both `roadmapGoalEntry` and `roadmapMilestoneEntry` carry `additionalProperties: false`, so the new field needs adding in both |
| DONE WHEN -- per-entry verdicts, named evidence, advisory wiring, four fixtures | **Confirmed as still-unmet requirements** | Live corpus: 4 goals (3 gated), 21 milestones (21 gated) = 24 gated entries, 25 total. `gate_evidence` appears on **zero** entries, because the field does not exist yet. The research's predicted first-landing census of 25 `cannot-determine` is therefore still exactly right |

Three further plan-time measurements that the description did not assert but this plan's
verification criteria rest on (see Baseline Measurements below): the doc-lint gate, the
`line_count` accuracy check, and the manifest/script parity check are **all green** at the starting
commit.

## Baseline Measurements

Measured at starting commit `f3ba5739`, before any edit, because three phases below name gates
whose scope exceeds their own edit scope:

| Gate | Invocation | Result at starting commit |
|---|---|---|
| Doc-lint (verify-deploy gate 3) | `bash .claude/scripts/check-extension-docs.sh --quiet` | **PASS**, exit 0, all extensions OK |
| Source `line_count` accuracy (Rule R) | `bash .claude/scripts/generate-context-line-counts.sh --check` | **PASS**, exit 0, 0 mismatches / 0 null / 0 missing |
| `provides.scripts` parity (Rule Q) | `bash agent-system/extensions/core/scripts/sync-manifest-scripts.sh --check` | **PASS**, exit 0, parity exact for every extension |

All three are green, so phase criteria over them are phrased **absolutely**, not
baseline-relative. No baseline was inherited from dispatch or hand-off prose.

**Suite-selection measurement, per declared path** (one `suite_selection_select` call per path at
plan time, recorded so each phase's tier rests on a measurement rather than a guess):

| Declared path | Suites returned |
|---|---|
| A new `scripts/**` file (`gate-evidence-lib.sh`, `check-gate-evidence.sh`) | `__FULL_SWEEP__` -- unmappable, so it contributes the sentinel floor |
| `manifest.json` | 44 |
| `index-entries.json` | 8+ (`test-index-entries-schema.sh`, `test-generate-context-line-counts.sh`, `test-context-reachability.sh`, ...) |
| `context/schemas/state-schema.json` | 3 (`test-validate-state.sh`, `test-status-vocabulary.sh`, `test-assess-repo-health.sh`) |
| `scripts/tests/suite-classification.data` | 4 (`test-lint-unit-integration-boundary.sh`, `test-run-all-selection.sh`, `test-central-log-lib.sh`, `test-specs-artifact-corpus.sh`) |
| `scripts/orchestrate-conclusion-roadmap.sh` | 3 (`test-orchestrate-conclusion-roadmap.sh`, `test-milestone-review-handoff.sh`, `test-orchestrate-recap.sh`) |

Two consequences the phase tiers below act on. Every phase that edits `manifest.json`,
`index-entries.json` or `state-schema.json` touches a surface other scripts mirror or read as
corpus, which is why those phases are `interface` rather than `local`. And because two of this
task's script paths are new and therefore unmappable, the union over all declared paths returns the
`__FULL_SWEEP__` floor -- the honest reason Phase 6's scoped check is the full corpus rather than a
short `--only` list.

One invocation gotcha measured rather than assumed: `generate-context-line-counts.sh` run from the
**source-store** copy refuses with a bogus-repo-root error and instructs the caller to use the
deployed copy. The deployed copy must be invoked, and it still reads and repairs the **source**
`index-entries.json` files (its own header commits to this). That is a deployed *tool* reading
source *data*, not a deployed-content read, so it carries no pre-redeploy true-read obligation.

## Goals & Non-Goals

**Goals**:

- Declare `gate_evidence[]` on both roadmap entry shapes, bounded, with authoring guidance stating
  that absent evidence is a valid and honestly-reported state.
- Emit one verdict per goal and per milestone from `{met, unmet, cannot-determine}`, naming the
  evidence acted on and, on `cannot-determine`, a distinguishable reason.
- Make a `cannot-determine` structurally incapable of rendering as `met`.
- Wire the checker as an advisory surface that affects no exit code and no status.
- Emit verdicts machine-readably so task 761 consumes them without parsing prose.
- Pin the four fixtures the DONE WHEN names, plus the two the corpus argues for.
- Record the evidence model with its rejected alternatives, each on its own merits.

**Non-Goals**:

- Blocking anything. No exit code, no `review.state` gating, no refusal, in this first form.
- Parsing `gate` prose into checkable conditions (rejected on Findings 1-2).
- A coverage threshold comparing probe count to clause count (rejected on measured corpus
  behaviour, R5). The comparison is printed as a disclosure only.
- Rendering verdicts into `specs/ROADMAP.md` (rejected on D5: render-time probe execution would
  break the renderer's stated offline-and-deterministic contract).
- Authoring `gate_evidence` for any of the 24 live gates. That is a `/roadmap` authoring act by the
  gate's own author, and the first-landing census of what lacks evidence is itself the signal.
- Narrowing the live corpus's multi-clause gates toward the Anti-Fluff Rule's "one statement"
  (Finding 8, reported and left unresolved).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|---|---|---|---|
| A 25-of-25 `cannot-determine` first run reads as a broken checker | M | H | State the expected census in `--help`, in the summary line, and in the implementation summary; the summary line names `no_authored_evidence` as the cause explicitly |
| A new script lands without a `provides.scripts` row, producing no authoring-time signal | H | M | Phases 2, 3 and 4 each declare `manifest.json` in their own `Files to modify` and run `sync-manifest-scripts.sh --check` as a phase criterion; the repair is `--write` |
| An edited context file moves `line_count`, failing doc-lint Rule R (a FAIL rule, not advisory) | H | M | Phases 1 and 5 each declare `index-entries.json` and regenerate in the same phase via the deployed `generate-context-line-counts.sh --write --only` |
| A new test suite lands unclassified, failing `lint-unit-integration-boundary.sh` loudly | H | M | Phases 2, 3 and 4 declare `scripts/tests/suite-classification.data` and add the row in the same phase as the suite |
| The conclusion test resolves the **stale deployed** copy pre-redeploy, so Phase 4's edit is never actually exercised | H | H | Measured, not assumed: that suite resolves `deploy-tree-first`. Phase 4 declares `CORE_TEST_SUBJECT_MODE=source-store` as its true-read mechanism |
| An author pairs a clause with a vacuous always-passing command, manufacturing a false `met` | M | M | Authoring guidance states the rule; the segment-count disclosure makes thin evidence visible; the advisory posture means a false `met` blocks nothing |
| A probe mutates the repository or is not build-free | M | L | Inherited from the adopted contract: bounded `timeout`, no elevated privilege, cwd at repo root; a declaration that is not build-free is a loud named failure attributed to the declaration |
| Record-versioning / task-reference phrasing lands in new `agent-system/**` prose with no gate to catch it | M | M | Both are advisory-only for the `no longer`/`previously` family under `agent-system/**`; each authoring phase greps its own new `+` lines. Fixture entities are named "member N", never "task N", following `test-milestone-maturity-lib.sh`'s established house convention |
| Probe execution adds wall-clock cost to every `/orchestrate` conclusion | L | L | Zero probes exist today, so the cost is zero until evidence is authored; the per-probe bound is named; the advisory block is trivially flag-gated later if it matters |

One risk the research raised that measurement **retired**: adding `gate_evidence` does not trip a
`validate-state.sh` unknown-field WARN. That script hard-mirrors known fields only for the
top level and for `projectEntry` (`KNOWN_TOP_LEVEL_FIELDS`, `KNOWN_ENTRY_FIELDS`); it keeps no
unknown-field mirror for `roadmapGoalEntry` or `roadmapMilestoneEntry`. Verified by direct
inspection at plan time. No `validate-state.sh` edit is therefore owed, which is consistent with
R2's instruction not to wire the checker there either.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 5 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 6 | 1, 2, 3, 4, 5 |

Phases within the same wave can execute in parallel. Phases 2 and 5 are wave-parallel and touch
disjoint files (`manifest.json` + `scripts/**` versus `index-entries.json` + `context/**`).

---

### Phase 1: Declare `gate_evidence[]` on both roadmap entry shapes [COMPLETED]

**Goal**: The field exists, is bounded, and its authoring act is documented -- so that a later
phase's checker has something real to read and an author has guidance for writing it.

**Tasks**:

- [x] Add an optional `gate_evidence` array to `definitions.roadmapMilestoneEntry` **and**
      `definitions.roadmapGoalEntry` in `context/schemas/state-schema.json`. Both carry
      `additionalProperties: false`, so both need the change or an authored entry is schema-invalid. *(completed)*
- [x] Shape each element as an object with required `clause` (short non-empty string, bounded
      length) and required `check_command` (non-empty string), `additionalProperties: false`. *(completed)*
- [x] Set a `maxItems` ceiling on the array so a gate cannot declare an unbounded probe battery. *(completed: maxItems 12)*
- [x] Write each field's `description` in the schema's established voice: `clause` names which part
      of the gate the probe evidences; `check_command` is a single build-free shell command string
      run at repo root under a bounded timeout. *(completed)*
- [x] Add `gate_evidence` to the field tables for **both** entry shapes in
      `context/formats/roadmap-entry-template.md`. *(completed: plus a new "Evidencing a Gate" section both rows point to)*
- [x] Add authoring guidance to `agents/roadmap-agent.md`: naming a gate's evidence is the same
      authoring act as writing the gate; a clause with no checkable condition is left unevidenced,
      producing an honest `cannot-determine`, never paired with a vacuous `true`-like command;
      `gate_evidence` is never required, and absent is a valid, honestly-reported state. *(completed)*
- [x] Regenerate `line_count` for the edited context files:
      `bash .claude/scripts/generate-context-line-counts.sh --write --only formats/roadmap-entry-template.md`
      (the deployed copy; it repairs the **source** `index-entries.json`). *(deviation: altered — two rows needed regeneration, schema + template, and the `--only` token resolves against the repo root, so the full source-store path is required)*
- [x] Grep this phase's own new `+` lines for record-versioning phrasing
      (`no longer`, `previously`, `formerly`, `supersedes`) and for task-number references. *(completed: clean)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `state-schema.json` and `index-entries.json` are both consumed by other
scripts that mirror their contents, so the covering checks are the four suites
`suite_selection_select` returns for those two paths (measured at plan time):
`test-validate-state.sh` and `test-status-vocabulary.sh` for the schema, `test-index-entries-schema.sh`
and `test-generate-context-line-counts.sh` for the index -- none of which a `local` check on the
edited files alone reaches.

**Scope Hypothesis**: Exactly two schema definitions require the new field, and exactly one of this
phase's three edited files carries an `index-entries.json` `line_count` row
(`formats/roadmap-entry-template.md` at 191; `agents/**` is outside `context/` and has no row).
The implementer confirms both before editing with
`jq -r '.definitions | keys[]' context/schemas/state-schema.json` and
`jq -r '.entries[] | select(.path|test("roadmap-entry-template")) | .line_count' index-entries.json`,
and reports any divergence rather than assuming these figures.

**Files to modify**:

- `agent-system/extensions/core/context/schemas/state-schema.json` - add `gate_evidence` to
  `roadmapMilestoneEntry` and `roadmapGoalEntry`
- `agent-system/extensions/core/context/formats/roadmap-entry-template.md` - field tables for both
  entry shapes
- `agent-system/extensions/core/agents/roadmap-agent.md` - authoring guidance for the new field
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: `line_count` for
  the edited context file, regenerated in this same phase because Rule R is a FAIL rule

**Verification**:

- `jq -e '.definitions.roadmapMilestoneEntry.properties.gate_evidence' <schema>` and the same for
  `roadmapGoalEntry` both succeed; `jq -e . <schema>` parses clean.
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 with 0 mismatches
  (absolute criterion, justified by the green baseline recorded above).
- The four cross-consumer suites pass:
  `run-all.sh --only test-validate-state.sh,test-status-vocabulary.sh,test-index-entries-schema.sh,test-generate-context-line-counts.sh`
  exits 0. `test-validate-state.sh` is the one that would catch a schema addition needing a
  hand-mirrored field list -- expected to pass unchanged, per the retired risk recorded above.
- The new prose carries no record-versioning phrasing and no task-number reference.

---

### Phase 2: `scripts/lib/gate-evidence-lib.sh` -- reader, validator, runner, verdict [COMPLETED]

**Goal**: One sourced library that turns a `specs/state.json` into a per-entry verdict, so the CLI
and task 761 share one implementation rather than two.

**Tasks**:

- [x] Create `scripts/lib/gate-evidence-lib.sh` following `milestone-maturity-lib.sh`'s established
      shape: a header stating the contract and the consumer list, sourced and never executed, calls
      no `exit`, sets no shell options a caller inherits, exports nothing a caller must guess at. *(completed)*
- [x] Reader/validator: enumerate every `primary_goals[]` entry gated on `select(type == "object")`
      (a bare string item is skipped, matching `validate-state.sh`'s own goal-shape convention) and
      every `roadmap_milestones[]` entry. Validate each `gate_evidence` element: `clause` and
      `check_command` both present, both non-empty strings. A malformed element is **dropped with
      one named warning on stderr**, never aborting the read. *(completed)*
- [x] Runner: copy the adopted posture verbatim in shape --
      `( cd "$repo_root" && timeout "$BOUND" bash -c "$check_command" )` with output discarded,
      exit code captured; `124` reported as a named timeout naming the bound. Declare the bound as
      a named constant in this library rather than reaching into the probe library's own. *(completed: GATE_EVIDENCE_TIMEOUT_SECONDS=30, declared locally)*
- [x] Verdict function implementing D2's table exactly: `met` iff `gate_evidence` is non-empty and
      **every** probe exited 0; `unmet` iff non-empty and **at least one** probe exited non-zero or
      timed out; `cannot-determine` otherwise, always with one of the named reasons `no_gate`,
      `no_authored_evidence`, `malformed_evidence`. *(completed)*
- [x] Make `cannot-determine` structurally incapable of rendering as `met`: a single verdict-string
      producer with no fallthrough path from an undecided state to `met`, and an unrecognised
      internal state resolving to `cannot-determine` with a reason rather than to a pass. *(completed)*
- [x] Disclosure helper: compute the gate's clause-segment count for printing beside the probe
      count, with a comment stating it never changes a verdict and naming the measured reason both
      candidate thresholds were rejected. *(completed)*
- [x] Create `scripts/tests/test-gate-evidence-lib.sh` in this directory's house convention
      (`common_test_pass/_fail/_info`, `PASSED`/`FAILED` counters, `mktemp -d` workdir with a
      `trap EXIT` cleanup, scratch `state.json` fixtures read directly by the library's functions,
      a loud refusal if the library file is missing). *(deviation: altered — the named model suite's pass()/fail() wrappers double-increment the counters common_test_pass/_fail already increment; the second increment is dropped so the reported count matches the assertions run)*
- [x] Pin all six fixtures: a met gate; an unmet gate on an all-batches-done milestone; a gate
      naming no checkable condition (`no_authored_evidence`); a goal with no milestones; a closed
      milestone with zero batches but authored evidence returning a real verdict (the Finding 3
      case that every rejected alternative could not serve); and a probe that times out, asserting
      a loud `unmet` naming exit 124 rather than a silent pass. *(completed: six plus malformed_evidence, absence handling and a structural no-met-for-undecided sweep; 29 assertions, 0 failed)*
- [x] Name fixture entities "member N", never "task N", per this test directory's own stated
      convention. *(completed)*
- [x] Add the suite's classification row to `scripts/tests/suite-classification.data`
      (`unit`, matching `test-milestone-maturity-lib.sh`'s row: no git repository is needed). *(completed: unit, matching the named precedent)*
- [x] Add both new script paths to `manifest.json`'s `provides.scripts` via
      `bash scripts/sync-manifest-scripts.sh --write`. *(deviation: altered — new files staged first; the enumeration is git ls-files-based, not a filesystem walk, so an untracked file is invisible to --check)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `manifest.json` is the specific cross-cutting surface no cheaper tier
covers -- `suite_selection_select` returns 44 suites for that path alone (measured at plan time),
because this phase's `provides.scripts` rows are read by the registration machinery other scripts
depend on; the two precise covering checks for that dimension are
`test-manifest-scripts-sync.sh` and `test-lint-unit-integration-boundary.sh`, both named in the
criteria below.

**Scope Hypothesis**: This phase adds exactly two script files (the library and its suite), so
exactly two `provides.scripts` rows and exactly one `suite-classification.data` row are owed. The
implementer confirms with `bash scripts/sync-manifest-scripts.sh --check` (expect it to name
precisely those two as undeclared before the `--write`) and
`bash scripts/lint/lint-unit-integration-boundary.sh` rather than trusting the count.

**Files to modify**:

- `agent-system/extensions/core/scripts/lib/gate-evidence-lib.sh` - new: reader, validator,
  bounded runner, verdict producer, disclosure helper
- `agent-system/extensions/core/scripts/tests/test-gate-evidence-lib.sh` - new: six-fixture
  regression suite
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - coupled generated
  surface: the required classification row, added in this same phase because
  `lint-unit-integration-boundary.sh` fails loudly on an unclassified suite
- `agent-system/extensions/core/manifest.json` - `provides.scripts` rows for both new scripts

**Verification**:

- `bash scripts/tests/test-gate-evidence-lib.sh` run from the source store exits 0 with every
  fixture PASS and zero FAILED.
- The timeout fixture's asserted output names exit `124` and the bound; no fixture produces `met`
  from an undecided state.
- The registration dimension's own two suites pass:
  `run-all.sh --only test-manifest-scripts-sync.sh,test-lint-unit-integration-boundary.sh` exits 0.
- `bash scripts/lint/lint-unit-integration-boundary.sh` exits 0.
- `bash scripts/sync-manifest-scripts.sh --check` exits 0 with exact parity (absolute criterion,
  justified by the green baseline recorded above).
- `bash -n` clean on both new files.
- **Deferred by name to Phase 6**: the remaining suites in `manifest.json`'s measured 44-suite
  fan-out. They read the manifest as corpus rather than depending on this phase's additive rows,
  and the full battery is owed once at the orchestration close regardless -- this phase must not
  stand in for it.

**Note on `suite-cost-hints.txt`**: deliberately **not** edited. Its own header states it is
advisory and optional, it is mechanically generated by `measure-gate-costs.sh --regen-hints`, and
a missing hint never skips, duplicates, or reorders away a suite. No row is owed here.

---

### Phase 3: `scripts/check-gate-evidence.sh` -- the advisory CLI [COMPLETED]

**Goal**: A runnable advisory surface in core's `check-*.sh` family, with a human report on stderr
and a machine-readable verdict stream on stdout.

**Tasks**:

- [x] Create `scripts/check-gate-evidence.sh` beside the existing advisory family
      (`check-working-tree-residue.sh`, `check-record-versioning.sh`, `check-task-references.sh`),
      sourcing `lib/gate-evidence-lib.sh` for all logic. *(completed)*
- [x] Copy that family's documented exit posture verbatim in intent: `exit 0` on any successful run
      **regardless of findings**; a non-zero exit reserved strictly for the script's own failure,
      never for a finding about the corpus. State this in the header. *(completed: single unconditional `exit 0` at the foot, stated in the header)*
- [x] Human report: one line per entry naming the entry id, the verdict, the reason (on
      `cannot-determine`), the probe count acted on, and the failing clause label (on `unmet`).
      Print the clause-segment count beside the probe count as a disclosure, in the
      `M5: met -- 3 probe(s) over ~9 clause segment(s)` shape. *(completed)*
- [x] Terminate on one summary line in the established shape, e.g.
      `met=N unmet=N cannot_determine=N`, followed by `exit 0`. *(completed)*
- [x] Add `--json`: one object per entry on **stdout** with keys `id`, `kind`, `verdict`, `reason`,
      `probes_run`, `probes_failed`, `failing_clauses`, with every human diagnostic on stderr --
      the same stdout/stderr split `milestone-review-handoff.sh` already enforces for its parsed
      `PREPARED:` contract. *(completed: stdout carries JSON only; every diagnostic is on stderr unconditionally, not only under --json)*
- [x] Add `--quiet`, matching `check-working-tree-residue.sh`'s own flag so the advisory caller in
      Phase 4 can use the same invocation idiom. *(completed)*
- [x] Add `--help` stating the advisory posture, the three verdicts, the named
      `cannot-determine` reasons, and the expected all-`cannot-determine` census on a corpus with
      no authored evidence -- so a first run is not misread as a broken checker. *(completed)*
- [x] Create `scripts/tests/test-check-gate-evidence.sh` asserting: `exit 0` on a corpus with
      findings; `exit 0` on an empty corpus; `--json` emits valid JSON on stdout with nothing but
      JSON on stdout; the summary line's counts match the per-entry lines; and a `cannot-determine`
      entry never renders `met` in either output mode. *(completed: 30 assertions, 0 failed)*
- [x] Add the new suite's classification row to `scripts/tests/suite-classification.data`. *(completed: unit)*
- [x] Register both new scripts via `bash scripts/sync-manifest-scripts.sh --write`. *(completed: staged first, since the enumeration is git ls-files-based)*

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: Same cross-cutting surface as Phase 2 and for the same measured reason --
this phase also edits `manifest.json`, whose 44-suite `suite_selection_select` fan-out no `local`
check reaches; the precise covering checks for that dimension are `test-manifest-scripts-sync.sh`
and `test-lint-unit-integration-boundary.sh`, with the CLI's own two contracts (unconditional
`exit 0`, stdout/stderr split) covered by the new `test-check-gate-evidence.sh`.

**Scope Hypothesis**: This phase adds exactly two script files, so two `provides.scripts` rows and
one `suite-classification.data` row are owed; the CLI itself needs no change to
`gate-evidence-lib.sh`, because Phase 2 already placed every verdict decision there. If the
implementer finds the CLI needs logic the library does not expose, that is a Phase 2 omission to
fix in the library rather than to duplicate in the CLI -- confirm with
`bash scripts/sync-manifest-scripts.sh --check` and a read of the library's function list before
adding anything.

**Files to modify**:

- `agent-system/extensions/core/scripts/check-gate-evidence.sh` - new: the advisory CLI with
  `--json`, `--quiet`, `--help`
- `agent-system/extensions/core/scripts/tests/test-check-gate-evidence.sh` - new: exit-posture and
  output-contract suite
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - coupled generated
  surface: classification row for the new suite
- `agent-system/extensions/core/manifest.json` - `provides.scripts` rows for both new scripts

**Verification**:

- `bash scripts/tests/test-check-gate-evidence.sh` run from the source store exits 0, all PASS.
- The registration dimension's own two suites pass:
  `run-all.sh --only test-manifest-scripts-sync.sh,test-lint-unit-integration-boundary.sh` exits 0.
- `bash scripts/check-gate-evidence.sh` against this repository exits 0 and reports a verdict for
  every one of the 25 entries, all `cannot-determine` with reason `no_authored_evidence` except
  goal G4's `no_gate` -- the census the research predicted and the premise table re-confirmed.
- `bash scripts/check-gate-evidence.sh --json 2>/dev/null | jq -e .` parses clean, confirming
  stdout carries JSON only.
- `bash scripts/lint/lint-unit-integration-boundary.sh` exits 0.
- `bash scripts/sync-manifest-scripts.sh --check` exits 0.

---

### Phase 4: Wire the third advisory block in `orchestrate-conclusion-roadmap.sh` [COMPLETED]

**Goal**: The checker runs on every `/orchestrate` conclusion, after the `review.state` write, so
its non-blocking guarantee is structural.

**Tasks**:

- [x] Insert a third advisory block immediately after the existing `check-working-tree-residue.sh`
      block and before the pending-marker block, using that block's idiom verbatim: declare the
      script path, guard on `[ -f ... ]`, capture output with `2>&1`, print the exit code with the
      `(never acted on)` suffix, print the captured output to stderr, act on nothing. *(completed)*
- [x] Write the block's comment in the established voice, stating that the placement **after** the
      `milestone-review-handoff.sh` block is what makes the non-blocking guarantee structural, and
      naming the promotion-to-blocking question as a later, separate decision this change does not
      pre-empt. *(completed)*
- [x] Confirm by reading the file that the insertion point sits after the handoff block, not
      before it -- the guarantee is positional, so this is a correctness check, not a style one. *(completed: handoff 342 < residue 389 < gate-evidence 424 < pending marker 442; also asserted structurally by new case GE-D rather than left to a comment)*
- [x] Extend `scripts/tests/test-orchestrate-conclusion-roadmap.sh` with a case asserting the third
      advisory block runs, that its exit code is never acted on (the conclusion script still exits
      0 when the checker reports findings), and that the block's output lands on stderr rather than
      polluting the parsed stdout outcome contract. *(completed: cases GE-A/B/C/D, 15 assertions. GE-B installs a deliberately failing stub, because the real checker always exits 0 and so could never distinguish "ignored" from "happened to be 0")*
- [x] Add no `validate-state.sh` wiring, and record in the block's comment why not: that script's
      `--strict` mode promotes a WARN to the exit-blocking total, which would make this advisory
      surface exit-blocking in exactly the mode most likely to run in CI. *(completed)*
- [x] Register any new script path via `bash scripts/sync-manifest-scripts.sh --write` (expected to
      be a no-op here, since this phase adds no new script file). *(completed: confirmed no-op, parity already exact)*

**Timing**: 1 hour

**Depends on**: 3

**Verification Tier**: interface

**Tier Justification**: The edit changes a script the orchestrate engine consumes and whose stdout
is a parsed contract, so the covering checks must exercise the caller/callee boundary --
`suite_selection_select` returns exactly three suites for this phase's edited script
(`test-orchestrate-conclusion-roadmap.sh`, `test-milestone-review-handoff.sh`,
`test-orchestrate-recap.sh`, measured at plan time), all three named in the criteria below and none
reachable by a `local`-tier check on the edited file alone.

**Scope Hypothesis**: Exactly one insertion point exists -- after the `check-working-tree-residue.sh`
block (around line 395) and before the pending-marker block -- and this phase adds no new script
file, so no `provides.scripts` row and no `suite-classification.data` row is owed. The implementer
confirms the insertion point with
`grep -n 'check-working-tree-residue\|pending marker' scripts/orchestrate-conclusion-roadmap.sh`
immediately before editing, and confirms the no-new-row hypothesis with
`bash scripts/sync-manifest-scripts.sh --check` rather than assuming it.

**True-read mechanism (required, pre-redeploy)**: `test-orchestrate-conclusion-roadmap.sh` resolves
its subject `deploy-tree-first` (verified at plan time in its own `resolve()` helper), so a
pre-redeploy run would exercise the **stale deployed copy** and silently miss this phase's
source-store edit. This phase therefore runs that suite with the sanctioned environment override:

    CORE_TEST_SUBJECT_MODE=source-store bash scripts/tests/test-orchestrate-conclusion-roadmap.sh

`source-store` is one of the three recognised mode values in `lib/common.sh`'s
`common_test_resolve_subject` vocabulary and overrides exactly the `deploy-tree-first` preference
case. The suite MUST NOT be accepted on a bare pre-redeploy run.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-conclusion-roadmap.sh` - third advisory block
  after the residue block
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh` - case
  asserting the block runs, is never acted on, and writes to stderr only

**Verification**:

- `CORE_TEST_SUBJECT_MODE=source-store bash scripts/tests/test-orchestrate-conclusion-roadmap.sh`
  exits 0, all PASS, with the suite's own `[SUBJECT]` line naming the **source-store** copy.
- The other two suites the selector returns for this path also pass under the same override:
  `test-milestone-review-handoff.sh` (the adjacent block whose positional relationship this change
  depends on) and `test-orchestrate-recap.sh` (which reads the conclusion script's output).
- A read of the edited file confirms the new block sits after the `milestone-review-handoff.sh`
  block.
- The conclusion script's stdout outcome contract is unchanged: `bash -n` clean, and the suite's
  existing stdout assertions still pass.
- `bash scripts/sync-manifest-scripts.sh --check` exits 0.

---

### Phase 5: Record the evidence model and its rejected alternatives [COMPLETED]

**Goal**: The decision survives the people who made it -- D1 through D5 recorded where the adjacent
ruling already lives, with every rejected alternative kept on its own merits.

**Tasks**:

- [x] Add a section to `context/standards/repo-level-declarations.md`, anchored off its existing
      "The Maturity Predicate" section whose own ruling states that the predicate "never verifies
      that the free-prose `gate` field is semantically satisfied" -- the sentence that names
      exactly the hole this work fills. The two rulings must read as one story. *(deviation: altered — the anchor section's own closing clause was restated in present tense with a forward pointer, since leaving it would have had the two rulings contradict each other)*
- [x] Record the chosen model (authored `gate_evidence[]`, executed under the adopted bounded-probe
      posture) with its grounds in the research's stated order of weight: it survives closing; it
      is the only model that can produce `met` at all; authorship sits where the judgment sits; the
      execution posture is already built and tested. *(completed: four grounds, in the stated order of weight)*
- [x] Keep all five rejected alternatives, each stated **on its own merits** with its genuine merit
      named, not merely dismissed: the member landing proof (vacuous for closed milestones,
      transient otherwise -- but the right input for the different question it already answers);
      member summary-artifact existence (semantically weaker than the count already known
      insufficient -- but free and durable, a reasonable reporting adjunct); declared
      `derived_artifact_probes` as a *source* (absent from this repository, no per-entry addressing
      -- but its *mechanism* is adopted wholesale, which is why it is reused rather than
      discarded); a named test suite's pass (a strict special case of the chosen model, fully
      preserved inside it rather than lost); and parsing the gate prose (semantic predicates, same
      output at greater cost with a real risk of a confident wrong answer). *(completed: all five, each with its genuine merit named in its own table row)*
- [x] Record D3/D5: coverage is disclosed never asserted, with the measured reason both candidate
      thresholds were rejected; and verdicts are not rendered into `specs/ROADMAP.md` in this form,
      because render-time probe execution would break the renderer's stated offline-and-
      deterministic contract. *(completed: "Coverage Is Disclosed, Never Asserted" and "Verdicts Are Not Rendered Into the Roadmap")*
- [x] Record the advisory posture and its named promotion criterion, in the same shape
      `validate-state.sh`'s own advisory checks already use: whether this ever becomes blocking is
      a later, separate decision, and the stated reason it starts advisory is that a false "gate
      unmet" on a genuinely closed milestone would block a path that currently works. *(completed: "Gate Strength: Advisory Only", including the structural placement argument and the no-validate-state.sh-wiring reason)*
- [x] Add the `gate_evidence` field reference to `context/reference/state-management-schema.md`
      beside the `primary_goals` / `roadmap_milestones` rows, with the standards section carrying
      the decision record and this row carrying the pointer. *(completed: both the primary_goals and roadmap_milestones rows)*
- [x] Regenerate `line_count` for both edited context files:
      `bash .claude/scripts/generate-context-line-counts.sh --write --only standards/repo-level-declarations.md,reference/state-management-schema.md` *(completed: repo-level-declarations 591->697; state-management-schema unchanged at 854, the edits being inside existing table rows)*
- [x] Grep this phase's own new `+` lines for record-versioning phrasing. This phase writes the
      most prose of any, and the rule is advisory-only under `agent-system/**` with no gate to
      catch it -- the grep is the only check there is. State rejected alternatives on their own
      merits, never as "the earlier approach" or "previously considered". *(completed: clean)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `index-entries.json` is consumed by other scripts that read it as corpus, so
the covering checks are the three suites `suite_selection_select` returns for this phase's paths
(measured at plan time): `test-index-entries-schema.sh`, `test-generate-context-line-counts.sh` and
`test-context-reachability.sh` -- the last of which is the only check that the two new context
sections are reachable at all, which no `local` check on the edited files reaches.

**Scope Hypothesis**: Exactly two `index-entries.json` `line_count` rows move
(`standards/repo-level-declarations.md` at 591, `reference/state-management-schema.md` at 854).
The implementer confirms both current values with
`jq -r '.entries[] | select(.path|test("repo-level-declarations|state-management-schema")) | "\(.path) \(.line_count)"' index-entries.json`
before editing, and lets the `--write --only` regeneration -- not a hand-typed number -- set the
new values.

**Files to modify**:

- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - the D1-D5 decision
  record, anchored off the existing maturity-predicate section
- `agent-system/extensions/core/context/reference/state-management-schema.md` - the
  `gate_evidence` field reference and the pointer to the decision record
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: `line_count` for
  both edited context files, regenerated in this same phase because Rule R is a FAIL rule

**Verification**:

- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 with 0 mismatches
  (absolute criterion, justified by the green baseline recorded above).
- The three cross-consumer suites pass:
  `run-all.sh --only test-index-entries-schema.sh,test-generate-context-line-counts.sh,test-context-reachability.sh`
  exits 0.
- All five rejected alternatives are present with their genuine merits named.
- The new prose carries no record-versioning phrasing and no task-number reference.

---

### Phase 6: Redeploy and verify [COMPLETED]

**Goal**: The deployed tree matches the source store, and the whole change set is verified against
the gates that cover it.

**Tasks**:

- [x] Redeploy the source store into the working tree:
      `timeout 540 bash .claude/scripts/deploy-headless.sh` -- invoked with the Bash tool's
      `timeout` parameter raised to 600000, not its 120000 default, per the bounded-wait idiom. *(completed: run twice -- a second genuinely-new final run after the shellcheck fix, per the dispatch's Deploy Ordering rule. Deploy landed both times; RESULT=landed_verify_red reflects gate 20 only)*
- [x] Run the scoped touched-path check over this task's own declared file set. Derive the suite
      list by calling `suite_selection_select` **once** over the whole union of this task's
      `Files to modify` paths -- never once per path with the results composed by hand -- and run
      exactly what it returns via `run-all.sh --only`. The plan-time measurement of that union
      returns `__FULL_SWEEP__` (two of this task's script paths are new, so they are unmappable and
      contribute the sentinel floor), which means the honest discharge here is the full suite
      corpus rather than a narrowed list. Run `bash .claude/scripts/tests/run-all.sh` unnarrowed if
      the sentinel is still returned at implementation time; if by then the new paths have
      selection-map entries and a real narrowed set comes back, run that instead. *(deviation: altered — the dispatch's Batch Gate Deferral directive supersedes this instruction and names verify-touched.sh with explicit paths as the one sanctioned narrowing form, forbidding the unnarrowed full sweep. Ran with all 14 touched paths; it selected 60 suites: 59 passed, 1 failed (1 expected, 0 NEW))*
- [x] Run `bash .claude/scripts/check-extension-docs.sh --quiet` (verify-deploy gate 3), which
      covers both coupled generated surfaces: Rule Q `provides.scripts` parity and Rule R source
      `line_count` accuracy. Both are FAIL rules, not advisory. *(completed)*
- [x] Run the deployed checker once against this repository and record the census in the
      implementation summary, so a reader meets the expected all-`cannot-determine` first-landing
      result with its stated cause rather than discovering it cold. *(completed: 25 entries, met=0 unmet=0 cannot_determine=25 -- 24 no_authored_evidence + G4 no_gate, exactly the predicted census)*
- [x] Confirm the advisory wiring is live and harmless: a conclusion-stage invocation prints the
      new block's `(never acted on)` line and the conclusion script still exits 0. *(completed: asserted mechanically by new cases GE-A/B/C/D rather than by eyeballing one run)*
- [x] Defer the complete gate battery to the orchestration close. Under `/orchestrate` this phase's
      own obligation is the scoped touched-path check above **plus** this explicit deferral; it must
      not stand in for the full set, which is owed once per orchestration invocation at Move 4 and
      is never forgiven. *(completed: deferred by name, never forgiven)*

**Timing**: 1 hour

**Depends on**: 1, 2, 3, 4, 5

**Verification Tier**: full

**Scope Hypothesis**: The selector returns `__FULL_SWEEP__` for this task's touched-path union, so
the expected discharge is the full suite corpus rather than a narrowed list; and the expected census
is 25 entries -- 24 gated (3 goals + 21 milestones) reporting `no_authored_evidence` and 1 ungated
goal reporting `no_gate`. Both are hypotheses measured at plan time, not facts about the moment this
phase runs: the implementer re-derives the census from the checker's own summary line and re-derives
the suite set with one `suite_selection_select` call over the whole declared path union, reporting
any divergence rather than restating these numbers.

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes `deploy-headless.sh`, which regenerates the entire deployed
  `.claude/**` tree; the reserved sentinel declares that whole-tree claim so a concurrently
  scheduled task that would also regenerate the tree is serialized against this one
- `agent-system/extensions/core/index-entries.json` - only if the post-deploy
  `generate-context-line-counts.sh --check` reports residual drift that Phases 1 and 5 did not
  already repair; expected to need no edit

**Verification**:

- `deploy-headless.sh` reports a successful `RESULT=`; the redeploy is a precondition for every
  check below, because all three suites and the doc-lint run from the deployed tree.
- The suite run derived from the single `suite_selection_select` call over the declared path union
  exits 0 with every suite PASS. A selected-subset pass is explicitly **not** evidence about the
  unselected corpus; that is what the deferral below is for.
- `bash .claude/scripts/check-extension-docs.sh --quiet` exits 0, all extensions OK (absolute
  criterion, justified by the green baseline recorded above).
- `bash .claude/scripts/generate-context-line-counts.sh --check` and
  `bash agent-system/extensions/core/scripts/sync-manifest-scripts.sh --check` both exit 0.
- The deployed `bash .claude/scripts/check-gate-evidence.sh` exits 0 and emits one verdict per
  entry; no entry renders `met`.
- **Deferred by name to the orchestration close**: the complete gate battery
  (`verify-deploy.sh` across all gates, and `run-all.sh` over the full suite corpus) is discharged
  once at Move 4, not re-invoked independently as this phase's own criterion.

---

## Testing & Validation

- [x] Every verdict branch is pinned by a fixture: `met`, `unmet`, and each of the three named
      `cannot-determine` reasons (`no_gate`, `no_authored_evidence`, `malformed_evidence`). *(verified: fixtures 1, 2, 3, 4a and 7a cover met, unmet and all three named reasons)*
- [x] The four fixtures the DONE WHEN names all exist: a met gate; an unmet gate on an
      all-batches-done milestone; a gate naming no checkable condition; a goal with no milestones. *(verified)*
- [x] The two fixtures the corpus argues for exist: a closed milestone with zero batches but
      authored evidence (returning a real verdict, which is what every rejected alternative could
      not do); and a probe that times out, reporting a loud `unmet` naming exit 124. *(verified: fixtures 5 and 6; the timeout fixture asserts exit 124 and the bound by name)*
- [x] A `cannot-determine` never renders as `met` in either the human report or the `--json` stream. *(verified in both modes: the library suite's structural sweep and the CLI suite's no-false-met group, which checks the human lines as well as the --json stream)*
- [x] Every verdict line names the probe count it acted on, so a verdict resting on nothing is
      visibly resting on nothing. *(verified: all 4 verdict lines in the CLI fixture name both counts; the undecided entry shows 0 probes)*
- [x] The advisory posture holds mechanically: the CLI exits 0 on findings; the conclusion script
      exits 0 when the CLI reports findings; no `review.state` transition and no status write is
      affected. *(verified: CLI exits 0 on findings and on an empty corpus; case GE-B proves a checker exiting 3 still leaves the conclusion stage at exit 0)*
- [x] `--json` emits JSON and nothing else on stdout, with every human diagnostic on stderr. *(verified: default-mode stdout is 0 bytes; --json stdout parses clean)*
- [x] Both coupled generated surfaces are green: `provides.scripts` parity (Rule Q) and source
      `line_count` accuracy (Rule R). *(verified post-deploy: both exit 0)*
- [x] `lint-unit-integration-boundary.sh` exits 0, confirming every new suite is classified. *(verified: 0 violations across 199 discovered suites)*
- [x] No new prose under `agent-system/**` carries a task-number reference or record-versioning
      phrasing. *(verified: grepped per phase over that phase's own new + lines; clean every time)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/gate-evidence-lib.sh` (new)
- `agent-system/extensions/core/scripts/check-gate-evidence.sh` (new)
- `agent-system/extensions/core/scripts/tests/test-gate-evidence-lib.sh` (new)
- `agent-system/extensions/core/scripts/tests/test-check-gate-evidence.sh` (new)
- `gate_evidence` declared in `context/schemas/state-schema.json` on both roadmap entry shapes
- Authoring guidance in `agents/roadmap-agent.md` and
  `context/formats/roadmap-entry-template.md`
- The D1-D5 decision record in `context/standards/repo-level-declarations.md`, with the field
  reference and pointer in `context/reference/state-management-schema.md`
- A third advisory block in `scripts/orchestrate-conclusion-roadmap.sh`
- Registration edits: `manifest.json` `provides.scripts`, `index-entries.json` `line_count`,
  `scripts/tests/suite-classification.data` rows
- A regenerated deployed `.claude/**` tree

## Rollback/Contingency

Every phase is additive and advisory: no existing exit code, status transition, or schema
requirement changes, so a partial landing degrades to "the checker is not there yet" rather than to
a broken gate. Contingencies by failure mode:

- **A phase fails mid-way**: the preceding phases stand on their own. Phase 1's schema field is
  optional and unread until Phase 3 exists; Phases 2 and 3 are inert until Phase 4 wires them.
- **The advisory block misbehaves at conclusion stage**: delete the block from
  `orchestrate-conclusion-roadmap.sh`. It is guarded on `[ -f ... ]` and acts on nothing, so
  removing it restores the prior behaviour exactly; the scripts can stay on disk.
- **A rollback is genuinely needed**: `bash .claude/scripts/git-snapshot.sh 760` first, then the
  destructive command. For an ordinary defensive checkpoint before a risky edit, use
  `git-snapshot.sh --no-revert` instead -- the reverting default belongs only to a real rollback.
- **The deployed tree ends up inconsistent**: re-run `deploy-headless.sh`. It regenerates the whole
  tree from the source store, which is the authoritative copy for every file this task touches.

Concurrency note: a sibling task (763) is scheduled this same cycle with a `file_scope` entirely
under `lua/neotex/**`, disjoint from every path above. Standard territory discipline still applies
-- re-read before editing, stage only this task's own hunks with an explicit file list, never run
`git-snapshot.sh` in its reverting default mode, and stop and report any foreign commit or
uncommitted modification rather than proceeding.
