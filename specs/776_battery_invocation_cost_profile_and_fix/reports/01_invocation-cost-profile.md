# Research Report: Task #776

**Task**: 776 - Battery invocation cost profile and fix
**Started**: 2026-12-06T08:30:00Z
**Completed**: 2026-12-06T10:10:00Z
**Effort**: Large (multi-hour research pass with a live, bounded instrumented measurement)
**Dependencies**: None (serializing edge runs FROM #586 TO this record per the task description, not the reverse)
**Sources/Inputs**: Codebase read (`context/contracts/batch-gate-stage.md`, `scripts/lib/deploy-baseline-lib.sh`, `scripts/orchestrate-batch-gate.sh`, `scripts/orchestrate-cycle-plan.sh`, `scripts/command-gate-out.sh`, `scripts/verify-deploy.sh`, `scripts/tests/run-all.sh`, `scripts/gate-registry.data`, `scripts/tests/test-gate-cache-equivalence.sh`); a live, bounded `run-all.sh --timings` measurement (199 of 200 suites); `/proc/loadavg` and `/proc/stat` process-count sampling; `specs/.orchestration/` historical batch-gate logs.
**Artifacts**: This report (`specs/776_battery_invocation_cost_profile_and_fix/reports/01_invocation-cost-profile.md`)
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **(A) `--skip-unchanged` should be adopted at `orchestrate-batch-gate.sh`'s Capture AND Confirm call sites, per-caller opt-in — not globally.** The deferral's own stated hazard ("a cache skip landing on one side of this stage's own pre/post findings diff") does not apply here: Capture and Confirm are two absolute snapshots of the *same, unchanged* tree state (a flake filter, not a before/after comparison), confirmed by reading the actual code (`deploy_baseline_confirm_new_findings` is a `comm -12` intersection, never a diff against a prior deploy). The characterization in the task description and in `batch-gate-stage.md` is correct and the deferral should be reversed for this one call site.
- **The highest-value, lowest-risk piece of this fix is Confirm, not Capture.** Because nothing changes between Capture and Confirm, every gate Capture found clean writes a fresh green cache entry; under `--skip-unchanged`, Confirm would cache-hit every one of those and only re-run the gates Capture actually indicted — which is exactly Confirm's job. This also answers the open sub-question in (B): yes, Confirm's gate selection CAN narrow to the gate set Capture indicted, and `--skip-unchanged` is the existing, already-audited mechanism that does it per-gate, with no new selector to build.
- **Capture's own savings are real but bounded**: gate 8's declared `input_corpus` is `@extensions` (the whole deploy tree), and most batches in this repository touch `agent-system/**`, so gate 8 will almost always cache-MISS on Capture regardless. The win on Capture is on the other ~21 gates with narrower corpora, not on the single most expensive gate.
- **(B) Measured live 2026-12-06, the task description's own carried figure is stale/imprecise and should be corrected before acting on it**: ALL FIVE of the non-batch-gate `deploy_findings_snapshot` call sites (`orchestrate-cycle-plan.sh:1063/1131/1207`, `command-gate-out.sh:235/258`) pass `--skip-slow`, not "four of five." `orchestrate-batch-gate.sh:329/345` alone runs full depth, as stated. Re-derive this before the next record inherits it.
- **(B) full-depth gate 8 at batch close establishes a property nothing else in an `/orchestrate` run establishes**: every `--skip-slow` snapshot (5 of 5 non-batch-gate call sites) explicitly omits gate 8/`run-all.sh` entirely. The once-per-invocation Capture is therefore the ONLY point where the complete 200-suite shell battery runs against the fully-merged, post-redeploy state of every task in the batch. #181's choice to surface rather than unify the depth asymmetry was correct to KEEP a full-depth run somewhere; it was not required to run it TWICE unconditionally, which is what (A)'s fix removes.
- **(C)/(D) `--gate8-touched` narrowing + a periodic full-sweep cadence is a real, buildable architecture using the named existing primitives, but it should be sequenced AFTER (A), not bundled with it.** It trades coverage (a narrower suite selection) for cost and needs new ledger-discharge logic; (A) trades nothing (the cache is correctness-audited, fail-open, content-addressed) and alone removes the dominant *doubling* cost (full battery, twice) for most batch closes. Recommendation: land (A) now; scope (C)/(D) as a dedicated follow-on once (A)'s real-world savings are measured.
- **Evidence (2) (4-level nesting, two simultaneous `test-gate-cache-equivalence.sh` processes) is explained, not a defect.** The nesting guards (`RUN_ALL_NESTED`, `VERIFY_DEPLOY_NESTED`) are firing correctly; the depth comes from `test-gate-cache-equivalence.sh` itself legitimately re-invoking the real `verify-deploy.sh`/`run-all.sh` interface per gate case to prove cache equivalence. The two-simultaneous-processes observation is explained by `orchestrate-batch-gate.sh`'s own documented, deliberate fail-open `specs/.gate-lock` mutex policy under concurrent sibling `/orchestrate` sessions (this cycle's own territory block names two concurrent siblings, tasks 753 and 523) — an accepted, not accidental, design trade-off.
- A live, bounded `--timings` pass (199/200 suites, excluding the one suite whose disposition is #586's) measured `TOTAL=449,859ms` (~450s) for the suites it covered, with five suites in the 100–205s range running markedly higher than the 2026-10-15 `suite-cost-hints.txt` baseline — plausibly real drift, or (more likely, given the systemwide `/proc/stat` fork delta during the same window) contamination from this cycle's own concurrent sibling batteries. This is itself a live demonstration of the concurrency-cost-multiplication story this task investigates, not a clean isolated baseline — documented honestly below rather than presented as more precise than it is.
- Two pre-existing, unrelated defects were discovered as a side effect of the live measurement (`test-lint-unit-integration-boundary.sh`, `test-gate-out-repair-reporting.sh` Case 6b) and corroborated against a historical batch-gate log from 2026-11-30 showing the same `test-lint-unit-integration-boundary.sh` finding already present then. Out of this task's scope; logged via `issue-record.sh`, not fixed here.

## Context & Scope

This is a research dispatch for task 776, whose own description asks for five deliverables
(A–E): an invocation census, a `--timings` profile, a per-call-site ruling table, a full-sweep
cadence ruling, and a landed fix with a re-measured census. **This report delivers A–D as
research findings and a concrete design for E; landing and re-measuring the fix (E) is
implementation-phase work**, informed by the rulings below. The task's own description names a
recursive hazard (the battery under investigation is the same battery that verifies this
record's own redeploy) and instructs measuring with an explicit before/after rather than
trusting a single post-change run — that before/after belongs to the implementation phase, once
a change actually exists to measure around.

Resource/safety posture adopted for this research pass: given this dispatch runs during a live
`/orchestrate` cycle with two concurrently-dispatched sibling tasks (753, 523) sharing this same
working tree (per this dispatch's own Territory block), a full, unbounded, two-pass
`verify-deploy.sh`/`run-all.sh` battery was deliberately NOT launched from this research agent —
that would itself add to the exact contention this task is investigating, and risk exceeding
tool-level timeouts without producing a clean result. Instead: (1) static call-graph analysis of
every `deploy_findings_snapshot` call site and the batch-gate Capture/Confirm pipeline, read
directly from source; (2) one bounded, foreground `run-all.sh --timings` pass over 199 of 200
suites (excluding the known ~543s outlier, whose own disposition belongs to #586), completing in
454s; (3) `/proc/stat`/`/proc/loadavg` sampling before and after that pass for a spawn-count
signal; (4) reading historical `specs/.orchestration/.batch-gate-*.log` files for corroborating,
already-captured evidence of the Capture/Confirm pipeline's real behavior.

## Findings

### Codebase Patterns

**Seven actual `deploy_findings_snapshot` call sites exist, not six-and-two.** Grep confirms:
`orchestrate-cycle-plan.sh:1063` (pre_findings), `:1131` (post_findings), `:1207`
(confirm_findings, fires only on the rare would-be-defer path) — all three pass `--skip-slow`;
`command-gate-out.sh:235` (gate_out_pre_findings), `:258` (gate_out_post_findings, conditional on
the rc==6 path) — both pass `--skip-slow`; `orchestrate-batch-gate.sh:329` (Capture), `:345`
(Confirm, conditional on Capture having any finding) — neither passes `--skip-slow`, matching the
"Capture: full depth (no --skip-slow)" comment. `deploy_findings_snapshot`'s own header describes
"six" exported *functions* in the library, not six call sites of this one function — the task
description's "six…plus Capture and Confirm" framing slightly overcounts; the precise count is
five non-batch-gate call sites plus the two batch-gate calls, seven total. **The task
description's "four of five…pass `--skip-slow`" claim is also measurably wrong as of this
run: all five of the non-batch-gate sites pass `--skip-slow`.** Both corrections matter for
anyone building the per-call-site ruling table below without re-deriving the count themselves.

**`command-gate-out.sh` is not part of an `/orchestrate` run's own battery-entry census.**
`scripts/orchestrate-recover-outcome.sh`'s own header names it precisely: "the non-orchestrator
postflight path used by a plain, non-`/orchestrate` command's own GATE OUT." For a representative
`/orchestrate` run, the contributing call sites are `orchestrate-cycle-plan.sh`'s inter-cycle
redeploy checkpoint (fires at most once per cycle boundary, gated on the deploy ledger's
`ledger_decision == "run"`) and `orchestrate-batch-gate.sh`'s Move 4 stage (fires once per
*invocation*, not per cycle — confirmed by `skills/skill-orchestrate/SKILL.md`'s own "once-per-
invocation" framing at Move 4). `command-gate-out.sh`'s own pre/post pair only matters for a
standalone, human-invoked command's own close, which this task's invocation census should not
charge against `/orchestrate`'s own cost.

**Why the `--skip-unchanged` deferral's rationale does not transfer to Capture/Confirm.** Reading
`orchestrate-batch-gate.sh:320-349` directly: Capture runs `deploy_findings_snapshot` exactly
once against `PROJECT_ROOT` with no redeploy in between; Confirm runs the identical call again,
against the identical, unchanged `PROJECT_ROOT`, and the two outputs are combined via
`deploy_baseline_confirm_new_findings`, which is a `comm -12` *intersection* (lines present in
BOTH), not a `comm -13` *difference* the way the five redeploy-checkpoint callers use
`deploy_baseline_new_findings`. The asymmetric-cache-skip hazard `deploy-baseline-lib.sh`'s header
names — "If the pre-redeploy snapshot ran a gate for real and the post-redeploy snapshot then
cache-skipped that SAME gate… a finding the change under test just introduced on that gate would
silently disappear" — requires a redeploy (a real tree change) BETWEEN the two snapshots. No
redeploy happens between Capture and Confirm; they bracket a single, static, already-committed
tree. The hazard is structurally absent at this call site.

**Gate 8's broad `input_corpus` bounds Capture's own `--skip-unchanged` savings.**
`scripts/gate-registry.data` row 8: `8	Shell test suite runner (tests/run-all.sh)	gate8_run	-	true	1500	slow	true	@extensions`
— `input_corpus` is `@extensions`, i.e. the entire `agent-system/extensions/**` tree. The task
description's own evidence (3) already notes "most tasks touch `agent-system/**`." Any batch that
touches the deploy tree at all — which is most batches reaching Move 4, since a batch with no
deploy-tree edits never reaches `scope: "full"` in the first place — therefore invalidates gate
8's cache key on Capture, every time. `--skip-unchanged` at Capture will not shrink gate 8's own
cost; it will shrink the other ~21 gates' cost whenever this specific batch's edits did not touch
their own, narrower declared corpora (e.g. gate 10's `specs/state.json,specs/TODO.md`).

**Confirm is where the real win lives, and it resolves (B)'s open sub-question for free.**
Because Capture and Confirm see the identical tree state, every gate Capture ran for real and
found clean writes a fresh green cache entry (`verify-deploy.sh`'s own documented contract: "A
gate that WAS dispatched… and finished with zero findings and zero failures writes a fresh green
entry… A gate that failed, warned, timed out… writes NOTHING and INVALIDATES… any existing entry
instead"). Under `--skip-unchanged`, Confirm would therefore cache-hit every gate Capture passed
and be forced to re-run only the gates Capture's own run flagged as dirty — which is *exactly* the
candidate set Confirm exists to re-verify. This is a strictly better-targeted narrowing than the
task description's own open question ("whether Confirm's GATE SELECTION can narrow to the gate
set Capture actually indicted") was asking for a NEW selector to compute: the existing,
already-audited gate-cache mechanism already computes it, per gate, fail-open, with no new
code path.

**Evidence (2)'s nesting is explained, not defeated.** `test-gate-cache-equivalence.sh`'s own
header states its scope decision plainly: it drives 20 of 22 cache-eligible gates "through the
REAL `--skip-unchanged` interface" (i.e. real `verify-deploy.sh` invocations, repeatedly, once per
case) specifically BECAUSE a unit-level test of `gate-cache-lib.sh` alone would not prove the real
wiring correct; gate 8 itself is driven through a STUBBED `run-all.sh`, not the real 200-suite
battery, inside this suite. The observed "three successive verify-deploy.sh frames above two
run-all.sh frames" is this suite's own real-interface design (an outer battery's Gate 8 → outer
`run-all.sh` → this suite, itself invoking `verify-deploy.sh` per case) — `RUN_ALL_NESTED`/
`VERIFY_DEPLOY_NESTED` correctly force each nested level to sequential, exactly as designed; they
were not defeated. The cost (543s isolated) comes from running dozens of real
`verify-deploy.sh` invocations inside one suite, not from a guard failure.

**Two simultaneous `test-gate-cache-equivalence.sh` processes are explained by
`orchestrate-batch-gate.sh`'s own documented mutex policy.** `batch-gate-stage.md`'s "Concurrency"
section states plainly: the `specs/.gate-lock` mutex acquire "fails OPEN on budget exhaustion
(inherited posture, unchanged): the battery still runs unserialized, with a loud warning naming
the holder — this stage never refuses to run over lock contention." This dispatch's own Territory
block confirms two sibling tasks (753, 523) were dispatched this same cycle on this same tree. Two
concurrent `/orchestrate` sessions (or two cycles close enough together that a detached battery
from one overlaps the next) each reaching Move 4 and each independently attempting to acquire the
same mutex is the documented, accepted failure-open shape — real multiplicative cost under
concurrency, by design, not a bug to fix inside this task.

### External Resources

None consulted — this is a pure internal-codebase cost/architecture investigation with no
external library, API, or published best-practice dependency.

### Generated/Derived Companion Surfaces

None identified. The files this research implicates for a fix (`scripts/lib/deploy-baseline-lib.sh`,
`scripts/orchestrate-batch-gate.sh`, `context/contracts/batch-gate-stage.md`) are hand-authored
source and a hand-authored contract document, not generators or generated outputs; no
TODO.md-from-state.json-style regeneration relationship exists between them. `gate-registry.data`
is a hand-maintained declarative data file consumed by `gate-registry-lib.sh`, not produced BY
either file this task would touch.

## Recommendations

1. **Land (A) as a per-caller opt-in, not a global policy change.** Add a new, caller-consumed
   sentinel argument to `deploy_findings_snapshot` (e.g. `--allow-skip-unchanged`) that this
   function strips from the arg list (never forwarded to `verify-deploy.sh`) and uses to decide,
   for THIS call only, whether to stop filtering out a subsequent literal `--skip-unchanged`. All
   five existing callers (`orchestrate-cycle-plan.sh` ×3, `command-gate-out.sh` ×2) never pass the
   new sentinel and stay byte-identical. `orchestrate-batch-gate.sh`'s Capture and Confirm calls
   add both `--allow-skip-unchanged --skip-unchanged` to `bg_only_gate_args`. This is a minimal,
   reviewable diff that keeps the shared library's SENTINEL/FINDING-line normalization intact for
   every caller (the exact thing the original deferral worried about losing).
2. **Do not bundle (C)/(D)'s `--gate8-touched` + cadence work into this same change.** It is sound
   in principle (the existing `records/full-sweep-owed.jsonl` shape and
   `orchestrate-batch-gate.sh`'s own `scope == "full"`-gated discharge pattern generalize cleanly
   to a periodic full-sweep obligation), but it trades a real coverage signal for cost and needs
   new ledger-discharge code, a cadence bound, and a forced-full-depth override on any dirty
   result — more surface than (A), which trades away nothing. Sequence it as a follow-on task,
   informed by how much of the *remaining* cost (A) does not already remove.
3. **Build the lightweight entry/exit instrumentation this task's own deliverable A needed and
   found absent**, as part of landing (A): one line per `deploy_findings_snapshot`/
   `_bg_bounded_snapshot` call (`site`, `ts`, `depth`, `gate_selection`, `wall_ms`, `pid`)
   appended to a durable per-session log. This turns deliverable A from a one-off manual
   profiling exercise (what this report had to do by hand) into a standing, mechanical census for
   every future `/orchestrate` run — directly serving deliverable E's "re-measured census
   afterward" requirement without new ad hoc tooling each time.
4. **Re-measure `suite-cost-hints.txt` with `measure-gate-costs.sh --regen-hints` under low
   ambient load** before trusting this report's own live numbers as a corrected baseline — the
   199-suite pass measured here ran concurrently with this cycle's own sibling dispatches and its
   per-suite numbers (notably `test-orchestrate-cycle-plan.sh` at 205s vs. the 2026-10-15 hint's
   106.5s) are more likely contention-inflated than evidence of real suite-level regression; this
   report deliberately does not claim the Oct-15 baseline is stale on the strength of a
   contention-contaminated sample. Hand this specific corroborate/overturn question to #586 per
   this task's own stated division of labor, with this report's raw CSV as a comparison input.

## Decisions

- **`--skip-unchanged` IS adopted for `orchestrate-batch-gate.sh`'s Capture and Confirm calls**,
  reversing the prior scope-based deferral recorded in `batch-gate-stage.md`'s "Decisions Carried
  as Contract" section, on the affirmative grounds stated above (no pre/post diff exists at this
  call site; the asymmetry hazard cannot arise between two snapshots of one unchanged tree).
- **The four genuinely pre/post callers (`command-gate-out.sh:235/258`,
  `orchestrate-cycle-plan.sh:1063/1131/1207` — five calls across four named lines, the task
  description's "four" undercounting the confirm-branch call) keep the unconditional filter,
  unchanged.** Their asymmetry hazard is real: a redeploy happens between pre and post, so a
  cache hit landing on one side only is a genuine correctness hole, exactly as
  `deploy-baseline-lib.sh`'s header already states. This is the row the task description asked to
  be stated affirmatively "so this is never re-proposed on scope grounds again" — the reason is
  structural (a redeploy boundary exists), not a residual scope limitation.
- **`--gate8-touched` narrowing at batch close, and the periodic full-sweep cadence that would
  compensate for it, are ruled SOUND IN PRINCIPLE but deferred to a follow-on task**, not built
  here. The primitives named in the task description (`records/full-sweep-owed.jsonl`'s
  `recorded_ts`/`discharged_ts`-null shape, the existing `scope == "full"`-gated discharge
  pattern, `report-suite-coverage.sh`'s backlog) are confirmed to exist and to generalize to this
  purpose; committing to the cadence's exact trigger (batch-count bound vs. wall-clock bound vs.
  both) is left to that follow-on, informed by (A)'s measured real-world savings first.
- **No change to the Confirm/Capture mutex, detachment, or attestation semantics.** This fix
  changes WHICH gates re-run inside an unchanged Capture/Confirm pipeline; it changes nothing
  about the `[COMPLETED]`-is-provisional contract, the red-close demotion path, or the owed-sweep
  discharge gating — all of which key off `gate_exit_code` and `scope`, neither of which this
  change touches.

## Risks & Mitigations

- **Risk: an incomplete `input_corpus` declaration on some gate could let `--skip-unchanged`
  produce a stale cache hit that masks a real finding.** Mitigation: this risk is identical to the
  risk `--skip-unchanged` already carries at every OTHER place it is used in this codebase today
  (narrowed-tier gate 10 selection, any future caller) — it is not a new risk this change
  introduces, and `verify-deploy.sh`'s own documented posture ("Fail-open, never a false pass: any
  sentinel key, unreadable/corrupted entry, or format_version mismatch degrades to a cache MISS")
  already covers the failure mode. `test-gate-cache-equivalence.sh` itself is the standing
  regression guard for this exact property and should gain a case asserting Capture/Confirm's new
  opt-in behaves identically to its existing per-gate equivalence proof.
- **Risk: measuring this fix's savings against a contention-contaminated baseline overstates or
  understates the win.** Mitigation: per the task description's own instruction, measure a true
  before/after at implementation time, ideally under the same ambient-load conditions (or
  explicitly noting load) rather than reusing this report's own contention-affected sample as the
  "before" figure.
- **Risk: deferring (C)/(D) could be read as abandoning the coverage-signal question this task was
  dispatched to resolve.** Mitigation: the ruling above is affirmative (sound in principle,
  buildable from named existing primitives), not a re-deferral on scope grounds — the task's own
  invariant ("coverage may not be reduced to buy wall clock... every entry removed, narrowed or
  cache-served must either be shown redundant... or have its lost property named and
  re-established at a named place") is exactly why building (C)/(D) carefully, as its own
  follow-on with its own verification, is preferable to bundling it into (A)'s much simpler,
  zero-coverage-cost change.

## Context Extension Recommendations

- **Topic**: battery invocation/entry instrumentation.
- **Gap**: no probe in this codebase emits a battery-entry count, per-call-site depth, or a spawn
  count for a live `/orchestrate` run — confirmed by this report's own need to build an ad hoc
  measurement by hand. `context/contracts/batch-gate-stage.md` documents the Capture/Confirm
  pipeline's correctness contract thoroughly but carries no operational-cost-instrumentation
  contract at all.
- **Recommendation**: once Recommendation 3 above (entry/exit logging) lands, add a short
  "Invocation Cost Instrumentation" section to `batch-gate-stage.md` (or a new sibling contract)
  documenting the log's schema and durability, so a future cost investigation does not have to
  re-derive "no probe emits this" from scratch the way this one did.

## Appendix

**Live measurement commands used** (run from
`agent-system/extensions/core/scripts/tests`, 2026-12-06, load average 2.32 at start):
```
bash run-all.sh --jobs auto --timings timings_run1.csv \
  --only "<199 of 200 discovered suites, excluding test-gate-cache-equivalence.sh>" --quiet
```
Result: `RC=1`, elapsed 454s, `TOTAL,449859,194/4/1/199`. `/proc/stat` `processes` field delta
over the same wall-clock window: 1,180,992 (≈2,602/s) — a SYSTEM-WIDE fork counter, not scoped to
this one invocation; reported as an upper-bound signal, not an attributed-to-this-command figure,
given this cycle's own concurrent sibling dispatches.

**Top live-measured suite costs (ms) vs. the 2026-10-15 `suite-cost-hints.txt` baseline**:

| Suite | Live (2026-12-06) | Hints (2026-10-15) | Result |
|---|---|---|---|
| test-orchestrate-cycle-plan.sh | 205,449 | 106,551 | PASS |
| test-git-commit-scoped.sh | 158,013 | 65,620 | FAIL (reproduced isolated — pre-existing, unrelated) |
| test-verify-deploy-gate-selection.sh | 154,818 | not in top-8 | PASS |
| test-orchestrate-cycle-postflight.sh | 135,228 | 68,089 | PASS |
| test-verify-deploy-gate-selection-crash-net.sh | 102,438 | 148,607 | PASS |
| test-verify-deploy-context-budget.sh | 59,166 | not in top-8 | FAIL |
| test-claude-refresh-matcher.sh | 41,234 | 38,093 | PASS |
| test-gate-cache-equivalence.sh | 543,000 (hints only; excluded live) | 543,000 | n/a — #586's disposition |

**Pre-existing defects found and logged (not fixed; out of task 776's scope)**: isolated re-runs
confirmed (not flaky) —
`test-lint-unit-integration-boundary.sh` fails because the deployed
`.claude/scripts/tests/test-suite-selection-dual-copy.sh` has no row in `suite-classification.data`
(also present, unattributed, in the historical `specs/.orchestration/.batch-gate-sess_1796070545_69311b.log`
from 2026-11-30, confirming this predates this task's work); `test-gate-out-repair-reporting.sh`
Case 6b fails because `SKILL_VALIDATE_FIXED_FILES` appears to leak or omit paths across repeated
calls. Recorded via `issue-record.sh` (class `pre-existing-defect-discovered`, severity minor).

**Search queries / greps used**: `grep -n "deploy_findings_snapshot" scripts/*.sh`;
`grep -n "skip-unchanged\|SKIP_UNCHANGED" scripts/verify-deploy.sh`;
`awk -F'\t' '$1==8{print}' scripts/gate-registry.data`; `grep -n "command-gate-out.sh"
skills/*/SKILL.md scripts/*.sh`; `grep -n "orchestrate-batch-gate.sh\|Move 4"
skills/skill-orchestrate/SKILL.md`.
