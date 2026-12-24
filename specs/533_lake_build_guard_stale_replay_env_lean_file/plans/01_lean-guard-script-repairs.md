# Implementation Plan: Task #533

- **Task**: 533 - Three repairs to Lean guard scripts, each a measured defect
- **Status**: [IMPLEMENTING]
- **Effort**: 6.25 hours
- **Dependencies**: None
- **Research Inputs**: `specs/archive/544_fixture_dependent_challenge_statement_pinning/reports/01_namespace-blind-name-matching.md` (folded-in finding for REPAIR 2); no research report authored for this round
- **Artifacts**: plans/01_lean-guard-script-repairs.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

Three named script repairs, re-derived against the live tree at starting commit `5eafae7b0`
rather than taken from the 73-day-old task record. Two of the three are substantially or wholly
already landed; the measurement below replaces the record's premise with what the code actually
does now, and the phases are scoped to the residual only. REPAIR 1 is discharged in full and
needs confirmation, not work. REPAIR 2's declaration-boundary widening and namespace-matching fix
are landed, but no challenge statement anywhere actually *depends on* a surviving fixture, and
the design record carries none of the rulings the acceptance bar asks for. REPAIR 3 is untouched:
the readiness block's verdict is three lines of human-readable `key: value` prose, not the
machine-readable form a planner can consume.

### Research Integration

No research report was authored for this round (`research_artifact` empty on the dispatch; the
stored `route_verdict` is `phased_plan`). The archived finding named in the description —
namespace-blind name matching in `--check`, measured 2026-12-08 — was consulted and is **already
addressed**: `test-lean-challenge-snapshot.sh` carries cases S1/S3 plus anti-vacuousness cases
AV-S1/AV-S3, which replay both fixtures against the pre-fix script extracted at that work's own
starting commit and confirm the recorded pre-fix `rc=71` false-ambiguity verdict. Nothing in that
report remains outstanding.

Measurements taken at plan time, all at starting commit `5eafae7b0`:

| Probe | Result |
|-------|--------|
| `test-lake-build-guard.sh` | 54 passed, 0 failed |
| `test-lean-challenge-snapshot.sh` | 49 passed, 0 failed, 0 skipped |
| `test-lean-mcp-preflight-check.sh` | 24 passed, 0 failed |
| `generate-context-line-counts.sh --check` | PASSED — 0 numeric mismatches, 0 null, 0 missing source |
| `check-deploy-freshness.sh` | exit 0, WARN: extension `core` STALE; `lean` currently fresh |

Per-repair re-derivation:

- **REPAIR 1 (stale replay) is landed.** `compute_scope_key()` in
  `agent-system/extensions/core/scripts/lake-build-guard.sh:533-546` folds a `sha256sum` of every
  argument that resolves to an existing regular file into the scope key, so an edited file
  argument moves the key and `decide_sharing()`'s condition-4 comparison fails. The header's
  STALENESS POLICY condition 4 (lines 219-227) states this in writing and names the
  `env lean /tmp/scratch.lean` case explicitly, so a reader of the header alone can predict the
  file-argument case. The suite carries Test D (edited scratch file defeats sharing, scratch
  placed deliberately outside the fingerprinted tree), Test E (unchanged scratch file still
  shares — proving the fix did not disable sharing outright), and mutation L (neutering the
  content fold reintroduces the defect and turns Test D red). That mutation is this suite's
  failing-first idiom. The landing commit is `ad8c8e6b7 lake-build-guard: fold file-argument
  content into the scope key`.
- **REPAIR 2 (fixture-dependent pin) is partly landed, with a real residual.** The
  three-role decoupling at `lean-challenge-snapshot.sh:245-268` widened
  `LEAN_DECL_BOUNDARY_KW` to include `abbrev` while leaving `LEAN_DECL_NAME_KW` narrow, so an
  `abbrev` or an anonymous `instance` keeps its real body verbatim and contributes no name —
  that is the escape hatch a fixture needs. Cases R11/R12/R13 pin it. But R11's fixture
  (`plan_r11_abbrev_between.md`) places `abbrev Doubled` between two theorems **neither of which
  mentions it**, so nothing yet demonstrates the acceptance bar's actual claim: that a gate
  statement *depending on* a model-layer fixture is expressible and mechanically checked. A
  fixture `def` is still forced to `sorry` (`def` remains in `LEAN_DECL_NAME_KW`), which is the
  decided design — but that decision, the alternatives rejected alongside it, what remains of the
  every-body-is-`sorry` invariant, and why a challenge module still cannot smuggle in a proof are
  recorded nowhere. `challenge-snapshot.md` has an "Alternatives Evaluated and Rejected" section
  and an "Exit-Code Vocabulary" section, and neither mentions `abbrev`, a fixture, the invariant,
  or smuggling.
- **REPAIR 3 (index tier) is untouched.** `emit_dispatch_block()` at
  `lean-mcp-preflight-check.sh:192-215` emits `Lean project root:`, `lean-lsp MCP registration:`
  and `lean-lsp server reachability:` as human-readable `key: value` lines, followed by the
  `unavailable`/`warming`/`consulted` interpretation prose. Nothing in the block is
  machine-readable. The script has not changed since `ee8f14b71 task 321 phase 1`. Its consumers
  treat the block as opaque: `orchestrate-build-dispatch.sh:708-711` captures stdout and embeds
  it verbatim without parsing, `test-orchestrate-build-dispatch.sh` asserts against a stub block
  of its own, and both lean SKILL.md files pass it through verbatim as a `lean_readiness` field.
  Changing the verdict line therefore has a single-file blast radius plus this script's own suite.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided on this dispatch, so no roadmap consultation was performed and no
roadmap item is claimed. Work discovered during planning that belongs on the roadmap is left for
`/roadmap`; this plan writes no roadmap entry.

## Goals & Non-Goals

**Goals**:

- Confirm, by measurement rather than by assertion, that REPAIR 1 is discharged in full — the
  landed behaviour, the failing-first case, and the header's written policy.
- Make the `--dispatch-block` readiness verdict machine-readable, as one line of valid JSON,
  without altering the interpretation prose beneath it.
- Make a fixture-dependent challenge statement expressible AND mechanically checked, with a
  failing-first case proving the new assertion is load-bearing.
- Record the REPAIR 2 design rulings the acceptance bar names: the implemented option, the
  rejected ones, what survives of the every-body-is-`sorry` invariant, why a challenge module
  still cannot smuggle in a proof, and the exit-code distinction's disposition.
- Bring `mcp-tools-guide.md` into agreement with the landed probe behaviour, and reconcile every
  registration surface the markdown edits move.

**Non-Goals**:

- Re-implementing REPAIR 1. It is landed; re-deriving it would churn a correct file.
- Promoting `lean-challenge-snapshot.sh --check` from advisory to blocking. The design record
  rules that a separate, later decision and this plan does not take it.
- Changing the interpretation prose in the readiness block, or the no-flag mode's
  warn-never-block behaviour.
- Parsing the readiness block at any consumer. The JSON verdict line is emitted for a reader
  (human or agent) to consume; no consumer is taught to parse it in this plan.
- Adding any suite to `tests/run-all.sh`. Every suite this plan needs already exists and is
  already discovered.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The implementer treats Phase 1 as work and rewrites a correct `compute_scope_key()` | M | M | Phase 1 is explicitly confirm-only and carries a Scope Hypothesis stating that no edit is expected; both files are declared only as a contingency |
| A `Prop`-typed `abbrev` is a genuine proof-smuggling hole, widening Phase 3 past its budget | H | M | Phase 3 states the ruling as a decision gate with a declared contingency fixture; if closing the hole exceeds the phase, the deferral is recorded in Phase 4's design record rather than silently expanding scope |
| No Lean toolchain on the test host, so `--dry-run --compile` cannot run | M | H | Assert the assembled module's text unconditionally; gate the compile assertion on toolchain presence and emit a recorded skip otherwise — the suite already reports skips in its own results line |
| Changing the verdict line breaks a consumer that silently parses it | M | L | Re-derived at plan time: every consumer embeds the block verbatim without parsing. Phase 2's suite set includes `test-orchestrate-build-dispatch.sh`, which covers the injection site |
| A concurrent sibling's in-flight edit is mistaken for this task's own regression | M | M | Five sibling tasks are dispatched this cycle on this tree; none claims any path this plan declares. Re-read every file immediately before editing, stage only this task's hunks, and report rather than dismiss any foreign change |
| Phase 5's redeploy regenerates the whole tree while a sibling is mid-edit | H | M | Phase 5 declares the reserved `__WHOLE_TREE__` sentinel, which `orchestrate-batch-admit.sh` reads as a `whole_tree_claim` and serializes against any other whole-tree claimant |
| The markdown edits silently desynchronize `index-entries.json`'s `line_count` | L | H | The check is green at the starting commit (measured, 0 mismatches), so the drift would be newly introduced. Phase 4 declares `index-entries.json` and regenerates the two moved entries in-phase with the narrowed `--write --only` form |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2, 3 | -- |
| 2 | 4 | 2, 3 |
| 3 | 5 | 1, 4 |

Phases within the same wave can execute in parallel. Phases 1, 2 and 3 own disjoint file
territory (core guard + its suite; the readiness probe + its suite; the snapshot script + its
suite and fixtures), so the wave-1 grouping is a territory grouping, not a thematic one.

---

### Phase 1: Confirm REPAIR 1 Is Discharged [COMPLETED]

**Goal**: Establish by measurement that the stale-replay defect is fixed, that its failing-first
case exists and is load-bearing, and that the header's staleness policy agrees in writing with the
landed behaviour — or, if any of those three is false, close the specific gap found.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/scripts/lake-build-guard.sh` lines 219-227 (STALENESS
      POLICY condition 4) and 515-546 (`compute_scope_key()` and its STALE-SCRATCH-FILE FIX
      comment). Confirm the header's written policy predicts the file-argument case without the
      reader consulting the implementation. *(completed: confirmed — condition 4 and the
      content-fold comment agree in writing, no gap)*
- [x] Re-read `agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` Test D (line
      1132), Test E (line 1160) and mutation L (line 1479). Confirm Test D runs
      `build -- env lean FILE`, rewrites FILE at the same path so its outcome changes, re-runs the
      identical command without `--no-share`, and asserts the new outcome; confirm Test E proves
      the fix did not disable sharing for that argument shape outright; confirm mutation L is the
      failing-first demonstration (neutering the content fold turns Test D red). *(completed:
      confirmed — all three present and load-bearing exactly as described)*
- [x] Run `bash agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` from the
      source store and confirm it reports 54 passed, 0 failed — the plan-time baseline, or better.
      *(completed: 54 passed, 0 failed)*
- [x] If and only if one of the three confirmations fails, close that specific gap: extend the
      header's policy text, or add the missing assertion to the suite, or correct
      `compute_scope_key()`. Do not restructure anything that already holds. *(completed: not
      triggered — all three confirmations held, empty diff)*
- [x] Record the confirmation (or the gap closed) via `issue-record.sh` as it is observed, not
      reconstructed at the end. *(completed)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-deploy-baseline-lib.sh,test-gate-lock.sh,test-guard-local-solve.sh,test-lake-build-guard.sh,test-lean-comparator-run.sh,test-lean-sorry-census.sh,test-orchestrate-cycle-plan.sh`
is the measured covering set for this phase's declared paths (`suite_selection_select` run once
over the whole set at plan time, returning these seven suites and no sentinel), and the
source-store form is named rather than `verify-touched.sh` because any edit here lands before
Phase 5's redeploy, where `verify-touched.sh` would run the stale deployed mirror instead.

**Scope Hypothesis**: Both declared files are expected to need **no edit at all** — the
measurement at plan time found the fix, the header text, the failing-first mutation and a green
suite already in place. They are declared because this phase's confirming reads may find a
residual gap; the implementer confirms the hypothesis by completing the three reads and the suite
run, and only then may conclude the phase with an empty diff. An empty diff is a legitimate,
expected outcome of this phase, not a skipped phase.

**Files to modify**:

- `agent-system/extensions/core/scripts/lake-build-guard.sh` — contingency only: header policy
  text or `compute_scope_key()`, if a confirming read finds a gap
- `agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` — contingency only: a
  missing assertion in Test D/E or mutation L, if a confirming read finds one

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` reports 0 failed and
  at least 54 passed (plan-time baseline at commit `5eafae7b0`: 54 passed, 0 failed).
- The three confirming reads are each recorded with a stated verdict — confirmed, or the gap
  named and closed. A read reported as "looked fine" without naming what it confirmed does not
  discharge this phase.
- The seven-suite narrowed run named in the Tier Justification is green.

---

### Phase 2: Machine-Readable Readiness Verdict [COMPLETED]

**Goal**: Replace the readiness block's three human-readable `key: value` verdict lines with one
line of valid JSON carrying the same facts plus the index-degradation signal, so a degraded or
possibly-degraded index reaches the planner mechanically rather than only as prose a reader may
skip. The interpretation prose beneath the verdict stays byte-identical.

**Tasks**:

- [x] Re-read `agent-system/extensions/lean/scripts/lean-mcp-preflight-check.sh` immediately
      before editing (shared tree, concurrent siblings). *(completed)*
- [x] In `emit_dispatch_block()`, replace the `Lean project root:` / `lean-lsp MCP registration:`
      / `lean-lsp server reachability:` lines with exactly one line of valid JSON carrying, at
      minimum: the project root, the registration status, the reachability tier, and an explicit
      field naming what the `index` field can be expected to report under that tier (so a
      `not_reachable` or `unknown` tier surfaces the degraded-index possibility in the same
      object, rather than leaving the reader to infer it from the prose). *(completed: one
      `jq -nc` compact JSON line with `project_root`, `registration`, `reachability`,
      `index_expected` — the last "warming_or_consulted" when reachable, "unavailable"
      otherwise)*
- [x] Leave every line of the interpretation prose beneath the verdict unchanged, byte for byte.
      The task description is explicit that only the verdict line changes. *(completed)*
- [x] Preserve the probe's whole contract: always exits 0; the no-flag mode still warns and never
      blocks and is still silent on success; `--dispatch-block` outside a Lean project is still
      byte-empty. *(completed: fixtures M and N confirm)*
- [x] Update `test-lean-mcp-preflight-check.sh` fixtures J, K and L, whose assertions currently
      grep for the literal `reachability: reachable` / `reachability: not_reachable` strings, to
      assert against the JSON shape instead — including that the emitted line **parses** (pipe it
      through `jq -e .`, not a substring match alone) and that the field carrying the tier holds
      the expected value. *(completed: new `verdict_line`/`verdict_field` helpers; J/K/L and
      Mutation 3's two controls all updated)*
- [x] Add a failing-first case: a targeted mutation of the verdict-emitting line that makes the
      JSON invalid (or drops the degradation field), asserted to turn the new parse assertion red
      while leaving fixture M's byte-empty case untouched. The suite's existing Mutation 1/2/3
      idiom is the model. *(completed: Mutation 4, trailing-garbage corruption)*
- [x] Confirm fixture M (byte-empty outside a Lean project, exit 0) and fixture A (no-flag mode
      unchanged) still pass. *(completed: both pass, plus fixture N's regression check)*
- [x] Record issues and wins as they arise. *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-lean-mcp-preflight-check.sh,test-lean-mcp-registration.sh,test-orchestrate-build-dispatch.sh`
is the measured covering set for this phase's declared paths (`suite_selection_select` run once
over the whole set at plan time, returning exactly these three suites and no sentinel), and it
covers the injection site as well as the probe itself; the source-store form is named because
this edit lands before Phase 5's redeploy.

**Scope Hypothesis**: The blast radius is this one script plus its own suite. The hypothesis —
confirmed at plan time by reading all four consumers — is that no consumer parses the block:
`orchestrate-build-dispatch.sh:708-711` captures and embeds it verbatim,
`test-orchestrate-build-dispatch.sh` asserts against its own stub block, and both lean SKILL.md
files pass it through as an opaque `lean_readiness` string. The implementer re-confirms this by
grepping for `lean-readiness-context` and `dispatch-block` across the source store before
editing, and if any consumer turns out to parse the old `key: value` form, stops and reports
rather than silently widening scope.

**Files to modify**:

- `agent-system/extensions/lean/scripts/lean-mcp-preflight-check.sh` — `emit_dispatch_block()`'s
  verdict lines become one JSON line; prose and both other modes unchanged
- `agent-system/extensions/lean/scripts/tests/test-lean-mcp-preflight-check.sh` — fixtures J/K/L
  reassert against the JSON shape with a real parse check; one new failing-first mutation

**Verification**:

- `bash agent-system/extensions/lean/scripts/tests/test-lean-mcp-preflight-check.sh` reports 0
  failed and at least 25 passed (plan-time baseline at commit `5eafae7b0`: 24 passed, 0 failed;
  the new failing-first case adds at least one).
- The emitted verdict line parses: in a fixture repo,
  `bash lean-mcp-preflight-check.sh --dispatch-block | sed -n '2p' | jq -e .` exits 0 (adjust the
  line selector to wherever the verdict lands inside the block).
- The new mutation is demonstrated red before the fix and green after — recorded, not asserted.
- Fixture M's byte-empty output and fixture A's no-flag behaviour are unchanged.
- The deployed-vs-source drift gate is NOT clean after this phase and is not claimed to be: this
  phase discharges the three suites named above and defers the drift gate by name to Phase 5's
  redeploy. The baseline measured at starting commit `5eafae7b0` is already
  `check-deploy-freshness.sh` WARN for extension `core`; this phase additionally makes `lean`
  stale.

---

### Phase 3: A Fixture-Dependent Challenge Statement, Mechanically Checked [COMPLETED]

**Goal**: Demonstrate that a gate statement which *depends on* a surviving model-layer fixture is
expressible and is checked by the suite, and settle whether the surviving-body carve-out opens a
proof-smuggling hole — implementing the ruling or recording its deferral.

**Tasks**:

- [x] Re-read `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` lines 241-268
      (the three-role decoupling) and 603-724 (`extract_r1`'s body-forcing) immediately before
      editing. *(completed: confirmed, no drift from the plan's description)*
- [x] Author a new fixture, `plan_fixture_dependent.md`, whose `## Lean Challenge Statements`
      block declares a fixture (an `abbrev`, the role the carve-out already supports) AND at least
      one `theorem` whose **statement** mentions that fixture by name. This is the case R11's
      existing fixture does not cover: its `abbrev Doubled` sits between two theorems that never
      reference it. *(completed)*
- [x] Add a suite case asserting, against that fixture: the theorem's body is forced to
      `:= sorry`; the fixture keeps its real body verbatim; the fixture contributes no name to
      `theorem_names`; and the theorem's own name IS harvested. *(completed: Case R22)*
- [x] Mechanically check that the assembled module actually elaborates. Prefer
      `--dry-run --compile`, which the script already supports. When no Lean toolchain is present
      on the host, emit a recorded skip for the compile assertion only — never a silent pass — and
      keep the assembled-module-text assertions unconditional. *(completed: Case R23 — a real
      toolchain was reachable on this host, so the compile path ran rather than skipped,
      confirming "compile: OK")*
- [x] Add the failing-first case: a targeted mutation that adds `abbrev` to `LEAN_DECL_NAME_KW`
      (so the fixture's own body is forced to `sorry` too), asserted to turn the new
      fixture-dependent case red while leaving R11/R12/R13 as the suite's own controls. Demonstrate
      it red before the fix and green after. *(completed: live-mutated copy of the script flips
      R22's fixture to exit 71 (cross-validation now rejects the newly-contributed `Doubled`
      name); R12's anonymous-instance fixture used as the unaffected control, since it has no
      identifier to contribute regardless of NAME_KW membership. R11's fixture was deliberately
      not re-run as a second control, since it shares R22's exact invariant and would also flip —
      expected coupling, not evidence against targeting)*
- [x] **Decision gate — the `Prop`-typed fixture**: determine whether an `abbrev` whose type is a
      `Prop` can carry a proof term that a challenge statement then discharges, defeating the
      every-body-is-`sorry` intent. Reach a stated verdict. If the hole is real AND closable
      within this phase, implement a loud refusal for a `Prop`-typed surviving body and add
      `plan_prop_abbrev.md` plus its assertion. If the hole is real but closing it exceeds this
      phase, do NOT widen scope — leave the behaviour as-is and carry the finding to Phase 4,
      which records the deferral by name. *(completed: verdict is HOLE NOT REAL.
      `extract_r1`'s body-forcing unconditionally overwrites the text after a forced
      declaration's `:=` with the literal token `sorry`, discarding whatever was originally
      written there regardless of content — including any reference to an abbrev's own proof
      term — so a challenge statement's body can never be discharged by a fixture. The only
      residual channel is an abbrev referenced inside a theorem's STATEMENT, which could at most
      trivialize the stated goal — but that is already possible today by writing a trivial goal
      directly, so the abbrev carve-out opens no NEW hole. No refusal implemented; no
      `plan_prop_abbrev.md` authored — the contingency branch was not triggered. Recorded via
      `issue-record.sh`; carried to Phase 4's design record as finding (d))*
- [x] Record issues and wins as they arise. *(completed)*

**Timing**: 2.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-lean-challenge-observe.sh,test-lean-challenge-snapshot.sh,test-lean-plan-compliance-check.sh`
is the measured covering set for this phase's declared paths — `suite_selection_select` run once
over the whole set at plan time returned a mixed output in which these are the real suites (the
fixture paths map to no suite of their own), so the honest claim names exactly these three; the
source-store form is named because this edit lands before Phase 5's redeploy.

**Scope Hypothesis**: Two of the four declared paths are hypotheses rather than certainties.
`plan_prop_abbrev.md` materializes **only** if the decision gate above rules the `Prop`-typed
hole both real and closable within this phase; it is declared so that, if taken, it is visible to
`plan-file-scope-harvest.sh` and reaches the commit pathspec rather than being silently dropped.
`lean-challenge-snapshot.sh` itself is expected to need an edit only on that same branch — the
fixture-dependent case is expected to pass against the current script, since the carve-out it
relies on is already landed. The implementer confirms both by running the new case against the
unmodified script before changing it.

**Files to modify**:

- `agent-system/extensions/lean/scripts/tests/fixtures/challenge/plan_fixture_dependent.md` —
  new: a fixture plus a theorem whose statement depends on it
- `agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh` — the new
  fixture-dependent case, its compile check, and the failing-first mutation
- `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` — contingency only: a loud
  refusal for a `Prop`-typed surviving body, if the decision gate rules it in scope
- `agent-system/extensions/lean/scripts/tests/fixtures/challenge/plan_prop_abbrev.md` —
  contingency only: the refusal's fixture, on that same branch

**Verification**:

- `bash agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh` reports 0
  failed and at least 50 passed (plan-time baseline at commit `5eafae7b0`: 49 passed, 0 failed, 0
  skipped). A skip is permitted only for the compile assertion on a toolchain-less host, and must
  appear in the suite's own skipped count rather than being omitted.
- A theorem whose statement names the fixture is assembled with its own body forced to `sorry` and
  the fixture's body intact — asserted on the module text, not inferred.
- The new mutation is demonstrated red before the fix and green after, recorded with the observed
  counts.
- The decision gate has a stated verdict, in the summary or the issue log: hole real and closed,
  hole real and deferred to Phase 4's record, or hole not real with the reason.
- Drift gate deferred by name to Phase 5, on the same basis as Phase 2.

---

### Phase 4: Reconcile the Documentation and Every Registration Surface It Moves [COMPLETED]

**Goal**: Bring `mcp-tools-guide.md` into agreement with the landed probe behaviour; record in the
challenge-snapshot design record the rulings the acceptance bar names; and reconcile the
registration surfaces those two markdown edits move, rather than leaving them to be swept up by a
later redeploy.

**Tasks**:

- [x] Re-read every file in this phase's declared set immediately before editing. *(completed)*
- [x] `mcp-tools-guide.md`: update the `<lean-readiness-context>` passage (around lines 115-130,
      the three-state `index` vocabulary table and the paragraph directing a reader to the
      dispatch file's readiness block) so it describes the JSON verdict Phase 2 landed. The
      three-state `unavailable`/`warming`/`consulted` table itself is unchanged — only the
      description of what the block's verdict carries. *(completed)*
- [x] `challenge-snapshot.md`: add the REPAIR 2 design rulings, which the record currently carries
      nowhere. State (a) the implemented option — a surviving-body fixture via the
      `LEAN_DECL_BOUNDARY_KW` / `LEAN_DECL_NAME_KW` split, with a fixture-dependent statement now
      expressible; (b) the options rejected alongside it, on their own merits; (c) exactly what
      remains of the every-body-is-`sorry` invariant — that it binds `theorem`, `lemma`, `def` and
      named `instance` bodies and no longer binds `abbrev` or an anonymous `instance`; (d) why a
      challenge module still cannot smuggle in a proof, stated as an argument a reader can check,
      including whatever residual Phase 3's decision gate found — a deferred `Prop`-typed hole is
      recorded as a named residual, never papered over as a clean invariant; and (e) the
      exit-code distinction's disposition — implemented, or deferred with the reason, under the
      record's existing "Exit-Code Vocabulary" section. *(completed: new "Surviving Model-Layer
      Fixtures" section with all five rulings; (d) states the verdict is "hole not real", per
      Phase 3's decision gate — not a deferred residual)*
- [x] Write both passages per `.claude/rules/no-record-versioning-in-deliverables.md`: state the
      current design on its own terms. Rejected alternatives are kept and stated on their merits,
      never attributed to an earlier draft. *(completed: checked both diffs for forbidden
      version-language patterns, none found)*
- [x] **Registration-description review, both notes.** For each of the two edited context notes,
      read its `index-entries.json` `summary` field and its row in
      `agent-system/extensions/lean/README.md` against the new content, and reach a stated
      conclusion for each of the four. The current summaries are
      `"Lean LSP MCP server tools reference"` and `"Challenge statement snapshot design record:
      R1-vs-R2 decision, git-SHA immutability mechanism, manifest schema, exit-code vocabulary,
      advisory-only gate decision"`; the README names `challenge-snapshot.md` at line 141. Do not
      record "no registration change required" without having actually read both descriptions
      against the new content. *(completed, four verdicts: mcp-tools-guide.md's summary — read,
      left unchanged, still accurate; mcp-tools-guide.md's own README row — N/A, no such row
      exists; challenge-snapshot.md's summary — read, amended to name the new fixture topic plus
      two new keywords; challenge-snapshot.md's README row (line 141) — read, left unchanged, a
      distinct topic (observer lifecycle/registration) not outgrown by the fixture content)*
- [x] **Regenerate the coupled `line_count` entries in this same phase.** Both markdown edits move
      a line count that `index-entries.json` declares (`mcp-tools-guide.md` at 207,
      `challenge-snapshot.md` at 374, both exact at the starting commit). Run
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only
      agent-system/extensions/lean/context/project/lean4/tools/mcp-tools-guide.md,agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md`
      — the narrowed form, never the whole-tree `--write`, so a concurrent sibling's unrelated
      drift cannot be swept into this commit. *(completed: the script refuses to run from the
      source-store path directly — invoked the deployed copy, `.claude/scripts/`, instead, which
      still regenerates only the two named entries: 207->215, 374->443. `--check` then reports
      625/625 exact)*
- [x] Record issues and wins as they arise. *(completed; also fixed a genuine gap test-manifest-
      scripts-sync.sh caught: Phase 3's new fixture file was missing from manifest.json)*

**Timing**: 1.0 hours

**Depends on**: 2, 3

**Verification Tier**: full

**Tier Justification**: this phase edits the lean extension's own registration surfaces —
`index-entries.json` and `README.md` — which every extension-registration and context-index lint
reads, a cross-cutting surface no narrower tier covers: `suite_selection_select`, run once over
this phase's whole declared path set at plan time, returned 29 real suites spanning context
reachability, index-entry schema, README-table lint, record-version and task-reference lints,
gate-3 equivalence, deploy-orphan detection and extension install/uninstall.

**Scope Hypothesis**: The two markdown edits are expected to move only `line_count` on their two
`index-entries.json` entries, leaving both `summary` fields and the README row substantively
correct. That is a hypothesis, not a finding — the implementer confirms it by actually reading
all four descriptions against the new content and recording a per-description verdict, and
amends whichever of them the new content outgrows.

**Files to modify**:

- `agent-system/extensions/lean/context/project/lean4/tools/mcp-tools-guide.md` — the readiness
  block passage now describes the JSON verdict
- `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` — the REPAIR 2
  design rulings, the invariant's actual residual, and the exit-code disposition
- `agent-system/extensions/lean/index-entries.json` — `line_count` regenerated for both entries
  via the narrowed `--write --only`; `summary` reviewed and amended if the content outgrew it
- `agent-system/extensions/lean/README.md` — review target: the row describing
  `challenge-snapshot.md`, amended only if the new content outgrows it

**Verification**:

- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` reports
  0 numeric mismatches, 0 null and 0 missing source — an absolute criterion, valid because this
  check was measured green (PASSED, 0 mismatches) at starting commit `5eafae7b0`.
- A stated conclusion exists for each of the four registration descriptions (two `summary` fields,
  the README row, and — where the guide has one — its own row), recorded in the summary.
- `mcp-tools-guide.md` describes the verdict Phase 2 actually landed, checked by reading the
  landed `emit_dispatch_block()` output beside the prose, not by recalling the intent.
- `challenge-snapshot.md` carries all five rulings (a)-(e) above, each stated as a claim a reader
  can check.
- The deployed-vs-source drift gate is NOT clean after this phase and is not claimed to be: this
  phase discharges the `line_count` check and the registration review above, and defers the drift
  gate by name to Phase 5's redeploy.

---

### Phase 5: Redeploy and Close [COMPLETED]

**Goal**: Regenerate the deployed tree so the source-store edits of Phases 1-4 are actually in
force, then discharge this phase's scoped in-dispatch obligation and defer the complete gate set
to the orchestration close.

**Tasks**:

- [x] Confirm every earlier phase is green and committed before regenerating — a redeploy over a
      half-applied edit publishes it. *(completed: Phases 1-4 all COMPLETED and committed)*
- [x] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh`, invoked with the Bash
      tool's `timeout` parameter raised to 600000 (not its 120000ms default), per
      `context/patterns/external-process-wait.md` Rule 1. The deployed `.claude/` tree is stale
      for extension `core` as of the starting commit and will additionally be stale for `lean`
      after Phases 2-4; hand-patching any file under `.claude/**` as a substitute is forbidden.
      *(completed: first run surfaced a genuine lint finding -- lint-dead-command-recommendations.sh
      flagged a literal "/named-" substring in Phase 4's own new challenge-snapshot.md prose as a
      dead command reference. Fixed in the source store (reworded to "named instance", no code
      or scope change) and committed, then redeployed again: RESULT=landed_verify_clean,
      verify-deploy 43/0)*
- [x] Re-run `bash .claude/scripts/check-deploy-freshness.sh` and confirm it reports no stale
      extension — the drift gate every earlier phase deferred by name to this one. *(completed at
      the time measured: exit 0, no WARN, immediately after the clean redeploy. A later re-check
      shows extension `core` stale again -- traced to concurrent sibling tasks' own in-flight,
      uncommitted edits to core files this task never declared or touched, confirmed via `git
      status`. Reported via `issue-record.sh` per the Observation Duty rather than chased with a
      second redeploy, which would race a sibling's still-incomplete edit)*
- [x] Run the scoped touched-path check over this task's whole touched set:
      `bash .claude/scripts/verify-touched.sh <every path this task actually touched>`. Running it
      here, after the redeploy, is what makes it meaningful: before the redeploy it would have run
      the stale deployed mirror. *(completed, run twice: every suite directly covering this task's
      own touched files -- test-lean-challenge-snapshot.sh, test-lean-challenge-observe.sh,
      test-lean-mcp-preflight-check.sh, test-lean-mcp-registration.sh, test-lake-build-guard.sh,
      test-manifest-scripts-sync.sh, test-index-entries-schema.sh,
      test-generate-context-line-counts.sh -- passed cleanly both times. The battery's remaining
      failures are attributable to the same concurrent-sibling core drift noted above, not to
      this task's own edits)*
- [x] Re-run all three repair suites once more against the now-deployed tree and confirm each is
      green with its failing-first case present — the task's own DONE WHEN bar. *(completed:
      test-lake-build-guard.sh 54 passed/0 failed; test-lean-challenge-snapshot.sh 53 passed/0
      failed/0 skipped; test-lean-mcp-preflight-check.sh 26 passed/0 failed -- all at or above the
      plan's baselines, failing-first mutation present and demonstrated in each)*
- [x] Record issues and wins as they arise. *(completed)*

**Timing**: 0.75 hours

**Depends on**: 1, 4

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` — this phase invokes whole-tree regeneration via `deploy-headless.sh`; the
  reserved sentinel is declared so `orchestrate-batch-admit.sh` reads a `whole_tree_claim` and
  serializes this phase against any other whole-tree claimant on this shared tree

**Verification**:

- `bash .claude/scripts/check-deploy-freshness.sh` reports no stale extension.
- `bash .claude/scripts/verify-touched.sh <touched paths>` is green over this task's actual
  touched set.
- All three suites green against the deployed tree, each with its failing-first case:
  `test-lake-build-guard.sh` (>= 54 passed, 0 failed), `test-lean-challenge-snapshot.sh`
  (>= 50 passed, 0 failed), `test-lean-mcp-preflight-check.sh` (>= 25 passed, 0 failed).
- `mcp-tools-guide.md` matches the landed probe behaviour.
- **Complete gate set deferred to the orchestration close.** Under `/orchestrate`, this phase's
  own in-dispatch obligation is the scoped touched-path check above; the complete gate set
  (`bash .claude/scripts/verify-deploy.sh`) is owed once per orchestration invocation and is
  discharged at the once-per-invocation batch-gate stage, never forgiven and never run
  independently here. On a standalone, non-orchestrated run with no orchestration close to defer
  to, this phase runs `bash .claude/scripts/verify-deploy.sh` directly instead.

---

## Testing & Validation

- [ ] `test-lake-build-guard.sh`: 0 failed, >= 54 passed; Test D, Test E and mutation L all
      present and load-bearing.
- [ ] `test-lean-mcp-preflight-check.sh`: 0 failed, >= 25 passed; the verdict line parses under
      `jq -e .`; fixtures J/K/L assert the JSON shape; fixture M still byte-empty; the new
      failing-first mutation demonstrated red then green.
- [ ] `test-lean-challenge-snapshot.sh`: 0 failed, >= 50 passed; a theorem whose statement depends
      on a surviving fixture is assembled correctly and (toolchain permitting) compiles; the new
      failing-first mutation demonstrated red then green.
- [ ] `generate-context-line-counts.sh --check`: 0 mismatches, 0 null, 0 missing.
- [ ] `check-deploy-freshness.sh`: no stale extension after Phase 5.
- [ ] `verify-touched.sh` green over the task's actual touched set, run after the redeploy.
- [ ] Every registration description reviewed with a stated per-description verdict.

## Artifacts & Outputs

- This plan: `specs/533_lake_build_guard_stale_replay_env_lean_file/plans/01_lean-guard-script-repairs.md`
- An implementation summary recording: REPAIR 1's confirmation verdict; the JSON verdict line's
  landed shape; the fixture-dependent case and its mechanical check; Phase 3's `Prop`-typed-fixture
  decision-gate verdict; the exit-code distinction's disposition; and the four registration-
  description verdicts.
- Source-store edits under `agent-system/extensions/core/scripts/` and
  `agent-system/extensions/lean/`, plus the regenerated deployed `.claude/` tree.

## Rollback/Contingency

Each phase is independently revertible: Phases 1, 2 and 3 touch disjoint file sets and Phase 4
touches only markdown plus two regenerated `line_count` values. To back out a phase, revert that
phase's own commit and re-run its suite — the plan-time baselines at commit `5eafae7b0`
(54 / 49 / 24 passed, 0 failed each) are the restoration targets. Before any
intentional rollback that would otherwise be blocked on a dirty tree, take a snapshot first:
`bash .claude/scripts/git-snapshot.sh 533`. For an ordinary defensive checkpoint before risky
work, use `bash .claude/scripts/git-snapshot.sh 533 --no-revert`, which is durable without
reverting the working tree; never emit the bare reverting form as a routine checkpoint.

Phase 5's redeploy is the one step that is not file-scoped. It is idempotent — re-running
`deploy-headless.sh` regenerates the tree from whatever the source store currently holds — so
recovery from a bad deploy is to fix the source store and redeploy, never to hand-patch
`.claude/**`.

If Phase 3's decision gate finds the `Prop`-typed hole real and too large to close here, the
contingency is explicit and already planned: leave the behaviour unchanged, record the deferral
by name in Phase 4's design record, and let the remainder of the plan complete. That is a
`[COMPLETED WITH EXCLUSIONS]` outcome for Phase 3, not a blocked task.
