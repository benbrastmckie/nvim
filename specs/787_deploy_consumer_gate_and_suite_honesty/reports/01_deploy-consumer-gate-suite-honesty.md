# Research Report: Task #787

- **Task**: 787 - Deploy-consumer gate and suite honesty
- **Started**: 2026-12-08T17:55:00Z
- **Completed**: 2026-12-08T18:06:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: None blocking. Concurrent sibling 788 (file_scope:
  `agent-system/extensions/lean/hooks/lean-lsp-register-project.sh`,
  `agent-system/extensions/lean/scripts/install-lean-lsp-session-hook.sh`) is dispatched this
  same cycle; this task touched neither file and used one of the sibling's two paths only as a
  read-only probe argument against an external repository, never editing or committing it.
- **Sources/Inputs**:
  - Codebase: `agent-system/extensions/core/scripts/verify-deploy.sh`,
    `scripts/gate-registry.data`, `scripts/validate-state.sh`, `scripts/tests/run-all.sh`,
    `scripts/tests/test-gate-out-repair-reporting.sh`, `scripts/tests/test-orchestrate-build-dispatch.sh`,
    `scripts/lint/lint-test-root-resolution.sh`, `scripts/lib/common.sh`, `scripts/verify-touched.sh`,
    `context/contracts/batch-gate-stage.md`
  - Prior records: `specs/archive/696_narrow_batch_gate_stage_verify_deploy_invocation/summaries/01_narrow-batch-gate-verify-deploy-summary.md`,
    `specs/archive/599_batch_gate_deferral_narrowing_for_project_sources/summaries/01_project-gates-narrowing-form-summary.md`
  - Live reproduction against the external deploy-consumer repository named in the dispatch
    (`/home/benjamin/Projects/Sapience/hackathon-frontend`), read-only (`run-all.sh --only`,
    `verify-deploy.sh --only-gate`, `verify-touched.sh` with no `--task-dir`, direct
    `validate-state.sh --deep` invocation)
- **Artifacts**: `specs/787_deploy_consumer_gate_and_suite_honesty/reports/01_deploy-consumer-gate-suite-honesty.md`
- **Standards**: report-format.md, subagent-return.md
- **Landing Target**: `agent-system/extensions/core/**` in this repository (the source store this
  task's description names); plan then implement from here, each redeploying via
  `deploy-headless.sh` before closing.

## Executive Summary

- Symptom 2's root cause is narrower, cheaper, and more surgical than the dispatch's framing
  suggests: `gate10_run()` in `scripts/verify-deploy.sh` carries an unconditional
  "not source store -> SKIP" branch that is simply wrong for that gate — `validate-state.sh` has
  no source-store dependency of its own, and `gate10_run` already invokes the **deployed** copy.
  Deleting that one bad branch fixes the narrowed-tier failure directly; `orchestrate-batch-gate.sh`
  itself needs no change.
- Live-reproduced, end to end, against the real external repository the dispatch names: the
  narrowed `--only-gate 10` call exits 2 ("cannot attest ... 0 check(s) ran") exactly as
  described, the unnarrowed run is clean (`PASS -- 12 check(s), 0 failure(s)`), and running the
  **deployed** `validate-state.sh --deep` directly against that repository's real
  `specs/state.json` passes (exit 0) — proving the fix is safe, not just plausible.
  "Re-derive any claim about external state" from the dispatch's Recorded Starting Position
  notice.
- Symptom 1's causal claim needs correction: Gate 29 (`lint-test-root-resolution.sh`) could
  never have caught either named suite's actual defect. Both suites fail via the sanctioned
  `common_test_resolve_subject` helper used in literal `"source-store"` mode with no fallback — a
  code shape Gate 29's own header explicitly treats as the *replacement* it polices toward, never
  as something it flags. The two defects are unrelated code-shape classes that happen to share a
  symptom (unconditional failure absent a local source-store checkout).
- The precedented, already-built fix for Symptom 1 is `run-all.sh`'s
  `SOURCE_STORE_REQUIRED_BASENAMES` roster (10 entries today) — a centrally-decided, per-suite-file
  SKIP, exactly mirroring how `test-orchestrate-conclusion-aggregate.sh` (2 of ~20 cases needing
  the source store) is rostered wholesale rather than patched case-by-case. Both named suites fit
  this precedent cleanly.
- **Scope-widening finding, independently measured, not named in the dispatch**: the same
  unconditional-failure code shape exists in at least 36 suite files (7 already rostered); direct
  probing found 4 more live, unrostered failures beyond the two named
  (`test-deploy-root-guard.sh`, `test-lint-postflight-boundary.sh`,
  `test-return-meta-status-vocabulary.sh`, `test-task-lookup-lib.sh`), and a `verify-touched.sh`
  probe over an unmapped Lean-extension path — plausibly the shape of the acceptance criterion's
  "Lean-only touched paths" — actually selected 3 of those 4 and reported them as **NEW**
  failures. Patching only the two suites the dispatch names is unlikely to satisfy the "0 NEW
  failures" acceptance bar as measured; see Findings and Risks below.

## Context & Scope

Task 787 corrects two independent defects that only manifest from a **deploy-consumer**
repository (one carrying `.claude-extensions.json`, with `core`'s `source_dir` resolved
externally, and no local `agent-system/extensions/` tree) — never from this source-store
repository's own gate runs, which is why both defects shipped unnoticed. The dispatch's own
description cites a prior design (tasks archived as
`696_narrow_batch_gate_stage_verify_deploy_invocation` and
`599_batch_gate_deferral_narrowing_for_project_sources`) as the lineage for Symptom 2's gate
selection and explicitly states that design is not at fault — only the gate it selects. This
research confirms that framing for Symptom 2 and narrows the fix to a single function.

Scope is bounded to the two named symptoms' root causes and their most targeted correct fix, per
`SOURCE STORE IS THE EDIT TARGET` — every fix candidate below lives under
`agent-system/extensions/core/**`, never under a deployed `.claude/**` mirror. This report does
not attempt to resolve the open scope question it surfaces (how many of the ~29 unverified
candidate suites genuinely need the same treatment) — that is a planning-time decision, stated
explicitly in Recommendations.

## Findings

### Symptom 2 — the narrowed batch-gate tier picks a gate that cannot run in the target

- `scripts/gate-registry.data` row 10 (`specs/state.json schema validation
  (validate-state.sh --deep)`) declares `requires_source_store: true` and `input_corpus:
  specs/state.json,specs/TODO.md` — this is the one and only reason
  `orchestrate-batch-gate.sh`'s narrowed tier defaults `BATCH_GATE_NARROWED_ONLY_GATES` to `10`:
  per `context/contracts/batch-gate-stage.md`'s own "Per-Call-Site Ruling Table" section, "gate 10
  is the only lifecycle-reachable `validate-state.sh --deep` caller — the one gate whose declared
  `input_corpus` actually matches a specs-only batch's own edits." That reasoning is correct and
  unaffected by this task's fix.
- `gate10_run()` (`agent-system/extensions/core/scripts/verify-deploy.sh:2068-2097`) is structured as:
  `if [ ! -d "$TARGET/agent-system/extensions" ]` → unconditional `[SKIP] ... is a deploy
  consumer, not the source store -- state schema validation does not apply`; `elif` deployed
  `validate-state.sh` missing → `fail`; `elif` no `specs/state.json` → `[SKIP]`; `else` → run the
  **deployed** copy (`"$TARGET/.claude/scripts/validate-state.sh" --deep`) and report
  pass/fail from its exit code.
- That first branch is the defect, and it is avoidable: `validate-state.sh` itself (confirmed by
  reading its header and library-sourcing blocks) has no dependency on `agent-system/extensions`
  at all — every library it sources is resolved deploy-tree-first/source-store-fallback, and
  `gate10_run` was already calling the **deployed** path (`"$TARGET/.claude/scripts/..."`), not
  the source-store one. The commit that introduced this gate (`63a1610c2`, "validate-state.sh
  (base + --deep) and deploy Gate 10") justifies the skip as mirroring "gates 3-4/6-7/9's
  SKIP-if-not-source-store precedent" — but those gates genuinely validate `agent-system/extensions`
  content (manifest/category parity, extension-scoped lints) and correctly don't apply to a
  consumer; gate 10 validates `specs/state.json`, which every deploy-consumer repository also has
  and cares about. The precedent was copied past the point where its justification still held.
- **Live reproduction** (read-only, external repo `/home/benjamin/Projects/Sapience/hackathon-frontend`,
  a genuine deploy consumer with no `agent-system/` tree):
  - `bash .claude/scripts/verify-deploy.sh --only-gate 10` → exit 2,
    `[verify-deploy] cannot attest: every gate selected by --only-gate 10 skipped or was
    deferred -- 0 check(s) ran` — exactly the dispatch's measured symptom, reproduced fresh.
  - `bash .claude/scripts/verify-deploy.sh` (unnarrowed) → exit 0,
    `[verify-deploy] PASS -- 12 check(s), 0 failure(s)` — matches the dispatch's stated
    acceptance baseline (measured 2026-12-08, PASS/12/0), reproduced fresh rather than carried.
  - `bash .claude/scripts/validate-state.sh --deep specs/state.json` (the exact deployed command
    `gate10_run` would invoke, run directly) → exit 0, `STATE VALIDATION PASSED WITH WARNINGS`
    (24 passed, 6 warnings, 0 failed) against that repository's **real** `specs/state.json`.
    This is the decisive check: it proves gate 10 would both *run* and *pass* in this consumer
    once the bad skip branch is removed — the fix is not merely plausible, it was verified
    end-to-end against the live target the dispatch names.
- Fix shape: in `gate10_run`, drop the `[ ! -d "$TARGET/agent-system/extensions" ]` branch
  entirely (fall through to the existing deployed-script-presence and
  state-file-presence checks, which already cover the genuine "nothing to validate here" cases).
  `scripts/gate-registry.data` row 10's `requires_source_store` field should flip `true` -> `false`
  for documentation accuracy; `scripts/lint/lint-gate-registry.sh` only checks the field is
  well-formed (`true`/`false`), never its semantic accuracy against the gate body, so this change
  carries no lint risk. No text in `context/contracts/batch-gate-stage.md` asserts or depends on
  gate 10 being source-store-only (checked directly: every "gate 10" reference there concerns
  which gate is *selected* and what its clean verdict does/doesn't discharge, never where it can
  run) — no contract-doc edit is forced by this fix, though a one-line note that the narrowed
  tier's chosen gate is now reachable in a consumer too would be a reasonable, optional addition.
  `orchestrate-batch-gate.sh` itself requires **no change**: its narrowing predicate and its
  default `--only-gate 10` selection are already correct; they were only ever exposed to a gate
  that silently refused to run.

### Symptom 1 — two suites fail instead of skip in a deploy consumer, and the cited cause is wrong

- **The dispatch's own causal attribution does not hold up.** It names Gate 29
  (`lint-test-root-resolution.sh`) as "the gate that would catch this class." Reading that lint's
  own header: it detects exactly one code shape — an **unconditional fixed-depth
  `cd "<N literal ../ segments>" && pwd` walk** (or its two-statement/bare-inline variants)
  exceeding a file's safe extension-root boundary — and it explicitly treats a call to
  `common_test_resolve_subject` / `common_test_ext_root` as the *canonical replacement* it is
  steering suites toward, "since those are function calls, not a literal `cd ... && pwd` walk."
  Both suites named in this dispatch use exactly that canonical, sanctioned helper — correctly,
  by its own contract — just configured in literal `"source-store"` mode with no deployed
  fallback. Gate 29 would not flag either suite under any invocation, source-store or deployed;
  it was never capable of catching this defect class. This is a correction to the dispatch's
  framing, not merely a restatement of it.
- The actual mechanism: `scripts/lib/common.sh`'s `common_test_resolve_subject(desc, mode,
  deployed_path, store_path)`, in mode `"source-store"`, returns the store path if it exists and
  otherwise prints an `ERROR: ... not found (mode=source-store): ...` and returns 1 — the caller's
  own `|| exit 2` then ends the suite. Both named suites use this mode with no fallback for their
  primary subject-under-test resolution:
  - `test-gate-out-repair-reporting.sh:38-56` resolves `skill-base.sh`, `command-gate-out.sh`,
    `validate-artifact.sh`, and `derived-artifact-probe-lib.sh` this way, each candidate's store
    path being `$REPO_ROOT/agent-system/extensions/core/scripts/...`. All four calls hard-fail
    identically in a deploy consumer (no `agent-system/extensions` tree exists there at all).
  - `test-orchestrate-build-dispatch.sh` otherwise resolves its primary subject
    deploy-tree-first (passes cleanly against a deploy consumer for 325 of 326 assertions,
    confirmed by live run below); its single failure is an isolated case at
    lines 795-806 ("regression polarity two") that reads
    `$REPO_ROOT/agent-system/extensions/core/context/standards/user-decision-contract.md`
    directly with no deployed-tree fallback and calls `common_test_fail` on `[ -f ... ]` miss.
- **Live reproduction** (same external repo, read-only, `run-all.sh --only
  test-gate-out-repair-reporting.sh,test-orchestrate-build-dispatch.sh`): `0 passed, 2 failed (0
  expected, 2 NEW), 0 skipped, 2 total` — matching the dispatch's measured `verify-touched.sh`
  outcome exactly (modulo the suite-count denominator, which depends on which other suites a
  given touched-path set also selects).
- **The established, precedented fix** is `scripts/tests/run-all.sh`'s
  `SOURCE_STORE_REQUIRED_BASENAMES` array (currently 10 entries: `test-gate-out-derived-staleness.sh`,
  `test-gate-out-self-attribution.sh`, `test-generate-task-order.sh`,
  `test-lint-hook-registration-paths.sh`, `test-manifest-scripts-sync.sh`,
  `test-orchestrate-conclusion-aggregate.sh`, `test-reconcile-demote-stranded.sh`,
  `test-reconcile-handoff-status.sh`, `test-resume-scan-nonconformance.sh`,
  `test-sweep-invalidated-claims.sh`) plus its mirrored `SKIP_INDICES`/`SKIP_REASON` handling in
  the parallel-jobs path. This is explicitly a "centrally-decided SKIP, not a self-declared one"
  (per the array's own header comment), keyed by basename, applied at **suite-file granularity**
  — never per-case. `test-orchestrate-conclusion-aggregate.sh` is the closest existing precedent
  for `test-orchestrate-build-dispatch.sh`: it is rostered wholesale even though only 2 of roughly
  20 cases (`(j)` anti-bypass, `(k)` gate-intactness — both reading
  `agent-system/extensions/core/...` paths directly, same shape as "regression polarity two")
  actually need the source store; the other ~18 cases are simply not run in a deploy consumer
  either, by design, rather than being individually guarded. Both named suites fit this
  established pattern and the existing roster mechanism already verified live (see below) — no
  new mechanism is needed to close the two named instances.
- **Live confirmation that the roster mechanism works as designed**: re-running
  `verify-touched.sh` against the consumer with an unrelated touched-path set, all 10 existing
  roster entries correctly emit `[run-all] [SKIP] requires a local agent-system/extensions/
  source store ...` rather than failing — the mechanism this task's fix extends is proven
  functional in the live target, not merely read from source.

### Scope-widening finding — the defect class is materially broader than the two named suites

This finding goes beyond the dispatch's own description and was produced by direct measurement,
not carried from any prior record:

- A corpus-wide search (`grep -rlE 'common_test_resolve_subject[[:space:]]+"[^"]*"[[:space:]]+
  "source-store"' scripts/tests/*.sh`) found **36 suite files** using this exact unconditional,
  no-fallback mode string (one of them, `test-common-lib.sh`, is a meta-test of the helper
  function itself against synthetic fixtures and is not a real instance of the defect). Of the
  remaining 35, only 7 are in the current roster.
- Directly probing four of the unrostered 28 against the live external consumer
  (`run-all.sh --only <name>`) found **4 additional live failures today**, none named by this
  dispatch: `test-deploy-root-guard.sh`, `test-lint-postflight-boundary.sh`,
  `test-return-meta-status-vocabulary.sh`, `test-task-lookup-lib.sh` — each confirmed to use the
  identical `common_test_resolve_subject ... "source-store"` pattern as the two named suites.
  One other probed file, `test-validate-handoff.sh`, uses the same mode string but **passed**
  live — it apparently has an additional guard elsewhere that this report did not trace in
  detail; it is not a counterexample to the pattern's risk, just evidence the pattern alone does
  not guarantee failure in every instance.
- Most importantly for this task's own acceptance bar: running
  `verify-touched.sh` against the consumer with the sibling task's own Lean-extension file_scope
  paths (`agent-system/extensions/lean/hooks/lean-lsp-register-project.sh`,
  `agent-system/extensions/lean/scripts/install-lean-lsp-session-hook.sh` — paths with no
  dedicated row in `suite-selection-map.data`, so resolution falls through to the classified
  fallback and a broad 98-suite sweep) reported **3 NEW failures**:
  `test-lint-postflight-boundary.sh`, `test-return-meta-status-vocabulary.sh`,
  `test-task-lookup-lib.sh` — three of the four additionally-discovered broken suites, selected
  by exactly the kind of touched-path set the acceptance criterion's "Lean-only touched paths"
  wording most plausibly denotes. Neither of the two suites this dispatch names was even
  selected by that particular probe (confirming suite selection is touched-path-dependent and
  that the dispatch's two-suite scope and this task's own acceptance scenario may not be testing
  the same subset).
- The remaining ~28 unrostered files using the same pattern were **not individually verified**
  (effort-bounded); this is a stated gap, not a claim of exhaustiveness. See Recommendations and
  Context Extension Recommendations.
- Caution on attribution, not blame: this is not evidence any task mishandled territory — it is
  evidence that no mechanical check exists tying "a suite calls `common_test_resolve_subject` in
  literal source-store mode with no fallback" to "that basename is listed in
  `SOURCE_STORE_REQUIRED_BASENAMES`." Every suite above was added correctly for its own purpose;
  none of their authors had a signal that deploy-consumer honesty required a roster entry too.

## Decisions

- Symptom 2's fix is sited in `gate10_run()` (`scripts/verify-deploy.sh`), not in
  `orchestrate-batch-gate.sh`. The latter's deploy-tree-overlap predicate and its default
  `--only-gate 10` selection are both already correct and well-documented
  (`context/contracts/batch-gate-stage.md`'s "Per-Call-Site Ruling Table" /
  "A bare total no-op ... is rejected" sections); the defect is entirely inside the one gate
  function that silently refuses to run its own already-deployed-copy-safe check. Decided by
  live verification (direct `validate-state.sh --deep` run against the consumer's real
  `specs/state.json`), not by inference from the code alone.
- Symptom 1's two named suites are the correct, minimum-scope fix to close the dispatch's own
  acceptance wording literally, via the existing `SOURCE_STORE_REQUIRED_BASENAMES` roster
  mechanism (no new mechanism required for just these two). Whether the plan additionally
  addresses the 4 further confirmed-broken suites, or the ~28 unverified candidates, or builds a
  mechanical lint closing the whole class at once, is left as an explicit scope decision for
  planning — see Recommendations. This report does not decide that tradeoff itself because it is
  a cost/benefit judgment a planner is positioned to make, not a fact research can settle.
- Gate 29 is correctly left SKIPping in a deploy consumer (it must scan
  `agent-system/extensions/` directly, which genuinely does not exist there) — the dispatch's
  "or its unreachability is recorded as a known limit" alternative applies to Gate 29's own class
  (fixed-depth walks), stated plainly rather than pursued as a reachability fix, since no fix
  short of shipping the source tree itself could make it reachable from a consumer.

## Recommendations

1. **Fix `gate10_run()` in `scripts/verify-deploy.sh`** (source store): remove the
   `[ ! -d "$TARGET/agent-system/extensions" ]` SKIP branch; let the existing
   deployed-script-presence and `specs/state.json`-presence checks govern the real "nothing to
   validate" cases. Update `scripts/gate-registry.data` row 10's `requires_source_store` field to
   `false` to match. Re-verify both the narrowed (`--only-gate 10`) and unnarrowed paths against
   this repository itself (source-store case, must stay unaffected) and, if feasible during
   implementation, against the external consumer again (already shown safe in this report).
2. **Add `test-gate-out-repair-reporting.sh` and `test-orchestrate-build-dispatch.sh` to
   `run-all.sh`'s `SOURCE_STORE_REQUIRED_BASENAMES`** (both the sequential-path array and the
   parallel-path `SKIP_INDICES`/`SKIP_REASON` population draw from the same shared
   `is_source_store_required_suite`, so one array edit covers both), with a one-line addition to
   the array's own header comment citing each suite's specific unconditional-resolution site
   (mirroring how `test-orchestrate-conclusion-aggregate.sh`'s cases `(j)`/`(k)` are cited today).
3. **Decide the scope-widening question explicitly during planning** (this report deliberately
   does not pre-decide it): given 4 additional live-confirmed failures and 3 of them actually
   selected by a Lean-extension-shaped touched-path probe, choose one of:
   (a) also roster the 4 confirmed-broken suites found here, accepting the acceptance
   criterion is scoped to what this task actually fixes; (b) build a mechanical lint
   (e.g. `lint-source-store-suite-roster.sh`) that flags any suite calling
   `common_test_resolve_subject` in literal `"source-store"` mode whose basename is absent from
   `SOURCE_STORE_REQUIRED_BASENAMES`, closing the whole defect class at once rather than
   suite-by-suite (this is the strongest reading of the dispatch's "the lint that governs the
   class is reachable from a consumer" language, correctly re-targeted at the real defect class
   rather than Gate 29's); or (c) scope strictly to the two named suites and accept that the
   "Lean-only touched paths" acceptance check may need a differently-chosen touched-path set to
   pass cleanly. Whichever is chosen, re-run `verify-touched.sh` against a real deploy consumer
   with the actual intended touched-path set before declaring the acceptance criterion met —
   this report found the two-suite fix alone did not reproduce `0 NEW failures` under at least
   one plausible reading of "Lean-only touched paths."
4. If option (b) above is chosen, note it is a **new** lint, not an extension of Gate 29 — keep
   the two detection models (fixed-depth-walk vs. source-store-mode-no-fallback) named and scoped
   separately in any contract text, since conflating them is exactly the mis-attribution this
   report corrects.

## Risks & Mitigations

- **Risk**: fixing only the two suites the dispatch names leaves the acceptance criterion
  ("`verify-touched.sh` over Lean-only touched paths reports 0 NEW failures") failing against a
  different, equally-plausible touched-path set. **Mitigation**: Recommendation 3 above; verify
  with the actual intended touched-path set before closing, not just the two named suites in
  isolation.
- **Risk**: flipping `gate-registry.data` row 10's `requires_source_store` to `false` could be
  read by a future maintainer as claiming gate 10 runs identically in every context; it does not
  — it still SKIPs when `specs/state.json` is absent, which is correct and unrelated to this fix.
  **Mitigation**: the registry field's own header already states it is declarative metadata,
  "NOT YET CONSUMED to generically short-circuit a function call"; no behavior hinges on its
  value beyond `lint-gate-registry.sh`'s well-formedness check (confirmed by reading that lint).
- **Risk**: a future new test suite repeats this same mistake (using `common_test_resolve_subject`
  in source-store mode with no fallback, uncaught by any lint, invisible until a deploy consumer
  hits it). **Mitigation**: Recommendation 3(b)/4 names the concrete lint that would close this
  permanently; left as a planning decision rather than assumed.
- **Residual, out of this report's effort budget**: ~28 of the 36 suites sharing the risky code
  shape were not individually verified against a live deploy consumer. None are claimed broken;
  none are claimed safe. This is stated as a gap, not glossed over.

## Context Extension Recommendations

- **Topic**: the distinction between Gate 29's fixed-depth-walk detection model and the
  unrelated `common_test_resolve_subject`-source-store-mode-no-fallback failure class.
- **Gap**: no existing context file states that these are two different defect classes that
  happen to share a symptom (unconditional suite failure absent a local source-store checkout).
  This report's own correction of the dispatch's causal claim suggests future dispatch authors
  may make the same conflation again.
- **Recommendation**: if Recommendation 3(b)'s new lint is built, its own header (mirroring
  Gate 29's own "CRITICAL DISTINCTION" section) should state this boundary explicitly, so a
  future reader does not re-attribute one class's failures to the other gate.

## Appendix

- Search queries used: `grep -n "user-decision-contract.md" scripts/tests/test-gate-out-repair-reporting.sh
  scripts/tests/test-orchestrate-build-dispatch.sh`; `grep -rlE
  'common_test_resolve_subject[[:space:]]+"[^"]*"[[:space:]]+"source-store"' scripts/tests/*.sh`;
  `git log --oneline -S 'state schema validation does not apply' --
  agent-system/extensions/core/scripts/verify-deploy.sh`.
- Live commands run against the external repository (read-only; no `--task-dir` passed to
  `verify-touched.sh`, so no durable record was written there; the only observed working-tree
  change afterward was an append to that repository's own `specs/events.jsonl`, a routine
  self-instrumentation side effect of running its own scripts, not a change this task made or
  owns): `run-all.sh --only test-gate-out-repair-reporting.sh,test-orchestrate-build-dispatch.sh`;
  `run-all.sh --only test-deploy-root-guard.sh,test-validate-handoff.sh`;
  `verify-touched.sh agent-system/extensions/lean/hooks/lean-lsp-register-project.sh
  agent-system/extensions/lean/scripts/install-lean-lsp-session-hook.sh`;
  `verify-deploy.sh --only-gate 10`; `verify-deploy.sh` (unnarrowed);
  `validate-state.sh --deep specs/state.json`.
- Commit referenced: `63a1610c2` ("task 984 phase 2: validate-state.sh (base + --deep) and
  deploy Gate 10" <!-- task-ref-ok: verbatim commit subject line, cited as a durable git anchor -->),
  which introduced gate 10 and its SKIP-if-not-source-store branch.
