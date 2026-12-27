# Research Report: Task #898

**Task**: 898 - Make gate verdicts and cost measurements load-aware
**Started**: 2026-12-24T00:46:00Z
**Completed**: 2026-12-24T01:10:00Z
**Effort**: medium
**Dependencies**: task 900 (battery tier changes) — already landed (`b378c27c8 task 900: complete implementation`)
**Sources/Inputs**: Codebase (`verify-deploy.sh`, `orchestrate-cycle-postflight.sh`,
`measure-gate-costs.sh`, `tests/run-all.sh`, `gate-registry.data`, `gate-cost-model.csv`,
`tests/suite-cost-hints.txt`, `orchestrate-dispatch-watchdog.sh`), live `/proc/loadavg`, git log,
`specs/decisions/suite-cost-delete-keep-verdict.md`
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- `measure-gate-costs.sh` (Part 2 territory) is **already** the exact admissible shape this task
  asks for: it refuses (exit 2) to record a cost measurement when 1-minute load exceeds a
  threshold (default 2.0), samples load per-run (not just pre/post), marks each artifact's own
  `# ALL_VALID=` header, and never lets a contaminated run silently overwrite a clean one. Part 2
  needs no new mechanism — it needs (a) the two artifacts regenerated under a confirmed-idle
  host, (b) a check of whether `gate-cost-model.csv` still covers only one gate, and (c) the
  realized-state paragraph added to `specs/decisions/suite-cost-delete-keep-verdict.md`.
- `verify-deploy.sh` (Part 1 territory) has a **deliberately weaker** mechanism for the same
  problem: a generalized per-gate timeout-kill (every one of the 32 registered gates has a fixed
  `timeout_s`, 30–1500s, from `gate-registry.data`) that, on kill, tags the finding
  `[CONTENTION]`/`WARN-FINDING` when entry- or kill-time load ≥ 2.0 — but explicitly, by its own
  header comment, **never reclassifies the kill**: the gate still charges `FAILURES`. This is the
  opposite of what task 898's Part 1 asks for (decline the red, or scale the band) and is the
  central design tension this report surfaces.
- A **deeper, currently load-blind** layer sits one level under Gate 8: `tests/run-all.sh`
  enforces a *uniform* 600-second **per-suite** timeout (`RUN_ALL_SUITE_TIMEOUT_S`) with no load
  awareness at all. A suite killed there surfaces to `verify-deploy.sh` as an ordinary **NEW**
  suite failure (via run-all.sh's own EXPECTED/NEW accounting), which fails Gate 8 — and this
  path never reaches the gate-level CONTENTION tagging at all, because that tagging only fires on
  the *outer* 1500s gate-level kill (`rc=124`), not on an inner suite-level kill that still lets
  `run-all.sh` return a nonzero exit normally. This is the most plausible mechanism behind the
  reproduction cited in the task description (passes idle, fails under four sibling dispatches).
  `RUN_ALL_SUITE_TIMEOUT_S` is already overridable via environment, so a load-scaled timeout can
  be threaded through from `verify-deploy.sh` (an in-scope edit) without touching `run-all.sh`
  (out of scope per this dispatch's EDIT TARGETS).
- `orchestrate-cycle-postflight.sh`'s own load-adjacent signals (`stall_suspected`,
  `stranded_suspected`, and its fold-in of `orchestrate-dispatch-watchdog.sh`'s fixed 3000-second
  `outer_bound_reached` alert) are **already** advisory-only and never change `verdict`,
  `status`, or `failed_tasks` bookkeeping on their own — they only route a re-prompt decision to
  the human-facing relay. No fixed-timing criterion in this file charges a load-induced red
  today; the recommended action here is to *record* this as the already-chosen "decline to
  charge" shape (a documentation/comment-level change), not to alter behavior.
- The existing `gate-cost-model.csv` was last generated 2026-10-19 with `load_threshold=10` —
  above the 2.0 ceiling this task's own description forbids raising past — and covers only
  `gate8` (1 of the current 32 registered gates, not "about 26": the registry has grown/shifted
  since the figure the task description carries). Both figures must be re-derived, not cited.
- Live host load at the time of this research (`/proc/loadavg`: 3.41 1.86 1.66) exceeds the 2.0
  threshold, consistent with 11+ concurrent sibling dispatch sessions active in this same
  `/orchestrate` cycle — directly reproducing the precondition problem the task description
  names. Part 2's actual measurement run must wait for (or be scheduled into) a confirmed-idle
  window; this is implementation-phase work, not something this research round can execute.

## Context & Scope

This is a `meta` task researching how to make two kinds of fixed, load-insensitive pass/fail or
cost-measurement criteria in the core extension's verification/measurement scripts aware of host
load, so that host contention stops masquerading as a genuine regression. EDIT TARGETS declared
by the dispatch are scoped to `agent-system/extensions/core/scripts/verify-deploy.sh`,
`orchestrate-cycle-postflight.sh`, `measure-gate-costs.sh` (plus its two generated cost
artifacts), and `specs/decisions/suite-cost-delete-keep-verdict.md`. `tests/run-all.sh` and
`orchestrate-dispatch-watchdog.sh` are **not** edit targets, but both are load-bearing context for
understanding what `verify-deploy.sh` and `orchestrate-cycle-postflight.sh` actually see and can
act on — they are discussed below as context, with any recommended change confined to the
in-scope files that consume their output or control their inputs via already-overridable
environment variables.

Part 1 (this task, 898) concerns gate *verdicts* (pass/fail). Part 2 (archived task 842, folded
into this task per its description) concerns cost *measurements* (`gate-cost-model.csv`,
`tests/suite-cost-hints.txt`) and is solved by the same load-aware method, not waited for
separately. Task 900 (the battery-tier reorganization the cost artifacts must post-date) is
already complete (`b378c27c8`), so Part 2's ORDER constraint is satisfied.

## Findings

### Codebase Patterns

**The census: which gates/mechanisms carry a fixed timing or spawn-count criterion.**

| Mechanism | File | Criterion | Currently load-aware? |
|---|---|---|---|
| Per-gate outer kill, all 32 registered gates | `verify-deploy.sh` (`gate_registry_exec_bounded`, reading `timeout_s` from `gate-registry.data`) | Fixed wall-clock per gate, 30s–1500s (e.g. gate 8 = 1500s, gate 22 shellcheck = 170s, gate 24 = 90s, the rest 30–180s) | Partially — annotates `[CONTENTION]` on kill when entry- or kill-time 1-min load ≥ `GATE8_CONTENTION_LOAD_THRESHOLD` (default 2.0), but **never reclassifies**; the kill still charges `FAILURES` and a `FINDING ... TIMEOUT` line regardless |
| Gate 8 pre-run mutex/entry-load annotation | `verify-deploy.sh` (`_gate8_load_1min`, `GATE8_CONTENTION_*`) | `specs/.gate-lock` acquire-wait ≥ 10% of the mutex budget (default 60s of 600s), OR entry 1-min load ≥ 2.0 | Annotation-only, same posture as above — tags a `[CONTENTION]` stderr note / `WARN-FINDING`, never changes gate 8's own verdict |
| Per-SUITE kill inside Gate 8's invoked script | `tests/run-all.sh` (`RUN_ALL_SUITE_TIMEOUT_S`, default 600s, `timeout -k 5`) | Fixed wall-clock per suite, uniform across all suites regardless of suite class or host load | **Not load-aware at all** — no load read anywhere in `run-all.sh`. A suite killed here becomes an ordinary NEW failure (via run-all.sh's own EXPECTED/NEW accounting) that fails gate 8 with **no** contention annotation, because it never reaches the outer `rc=124` path the table above's annotation logic keys on |
| Gate-cost measurement (cost, not verdict) | `measure-gate-costs.sh` | Fixed 1-min load threshold, default 2.0, for admitting a cost sample at all | **Fully load-aware, already the target shape**: hard refusal (exit 2) pre-run if load already exceeds threshold; per-RUN (not just pre/post) load capture during measurement, folded into a per-row `valid` column and a file-level `# ALL_VALID=` header; an overwrite guard that refuses to let a newly-contaminated run replace a previously-clean artifact (writes the contaminated data to a `.contaminated-<timestamp>` sibling instead and exits 2) |
| Byte-size ceilings (not timing) | `verify-deploy.sh` gate 20 (`orchestrator-context-budget.json` + per-file ceilings) | Fixed byte-count ceilings | **Not applicable** — file size is not load-sensitive; this gate is correctly out of this task's scope |
| Dispatch-level outer bound | `orchestrate-dispatch-watchdog.sh` (`OUTER_BOUND=3000`, overridable via `--outer-bound`) | Fixed 3000s wall-clock outer bound for an entire dispatch | Not load-aware (out of this dispatch's edit scope) — but its **consumer**, `orchestrate-cycle-postflight.sh`, already treats the resulting `outer_bound_reached` alert as a pure advisory routing signal (folded into `mv3_extra_signals`, never into `verdict`/`failed_tasks`) |
| `stall_suspected` / `stranded_suspected` | `orchestrate-cycle-postflight.sh` | Heartbeat-staleness + commit-existence signatures, not a load/timing band directly, but downstream of the same contention class (a genuinely slow-but-healthy dispatch under load can look stale) | Already advisory-only by explicit, commented design ("DELIBERATE NON-WIDENING" — never ORed into a hard verdict); this is the "decline to charge" shape already in place |

**Why the per-gate outer-kill annotation (row 1/2) does not solve Part 1 on its own**: its own
header comment states the policy explicitly — "ANNOTATION ONLY, never a reclassification... It
changes NOTHING ELSE: pass()/fail()/warn()/warn_advisory() call sites above are untouched,
CHECKS/FAILURES/exit status are untouched" — and the generalized per-gate version repeats this:
"ANNOTATION ONLY: never extends `_vd_gate_timeout`, never reclassifies this kill as a pass... a
Reasoned Exclusion is still required per failure, exactly as before this mechanism existed." This
was a deliberate, considered prior decision (with rejected alternatives recorded inline), not an
oversight — Part 1 of this task is asking to go further than that prior decision, for the
load-sensitive subset of gates, in one of the two admissible shapes the task description names.

**Why the per-suite layer (row 3) matters more than the per-gate layer for reproducing the WHY
paragraph's incident**: Gate 8 is the only `slow`-class, long-running gate (1500s outer timeout
against an internal battery of ~200+ suites each individually bounded at 600s). A suite that
takes, say, 300s idle but 700s under four sibling dispatches' contention trips the *inner*
600s per-suite bound long before the *outer* 1500s gate bound would ever matter — and that inner
kill is completely invisible to the gate-level CONTENTION-tagging mechanism, landing as an
ordinary unexplained NEW failure. `RUN_ALL_SUITE_TIMEOUT_S` is read from the environment
(`"${RUN_ALL_SUITE_TIMEOUT_S:-600}"`), so `verify-deploy.sh`'s `gate8_run()` can set a load-scaled
value for it before invoking `run-all.sh`, entirely within this dispatch's declared edit scope,
without touching `run-all.sh` itself.

### Generated/Derived Companion Surfaces

- `agent-system/extensions/core/scripts/gate-cost-model.csv` and
  `agent-system/extensions/core/scripts/tests/suite-cost-hints.txt` are both wholly
  mechanically generated by `measure-gate-costs.sh` (`Do not hand-edit` / `MECHANICALLY
  GENERATED` headers) — this task's own EDIT TARGETS list names them explicitly as files this
  task's implementation phase regenerates via the script, never by hand. No hand-authored region
  survives regeneration in either file; the entire content (including the `# ALL_VALID=` and
  `# Generated:` header lines) is overwritten by each run via `mgc_write_with_overwrite_guard`.
- The deployed mirrors at `.claude/scripts/{verify-deploy.sh,orchestrate-cycle-postflight.sh,
  measure-gate-costs.sh,gate-cost-model.csv}` and `.claude/scripts/tests/suite-cost-hints.txt`
  are regenerated wholesale by the next redeploy (`deploy-headless.sh` / `verify.lua`'s
  manifest-driven parity gate) from the `agent-system/extensions/core/` source store — confirmed
  byte-identical to their source-store counterparts at research time (`md5sum` match on
  `verify-deploy.sh`). No edit should land directly under `.claude/scripts/`; this repository's
  own `source-store-deploy-boundary.md` rule applies unchanged to every file this task touches.

## Decisions

The following decisions resolve the "choose one [admissible shape] per gate, recorded and
justified against that gate's purpose" obligation this task's description sets. These are
research-stage recommendations for the implementation phase to execute, not yet-applied code
changes.

1. **The 30 "free"/"moderate" lint gates (ids 1–7, 9–21, 23–32)**: chosen shape is **decline to
   charge a load-induced red, report indeterminate**. These gates exist to catch a real content
   defect (a missing registration, a malformed manifest row, a stale doc) that is never, by
   construction, sensitive to host load — their *correctness* criterion has nothing to do with
   wall-clock. A timeout kill on one of these (30–180s each) under host contention is pure
   measurement noise against that correctness question, so the right response is to decline the
   red rather than scale the band (scaling a 30s lint timeout for load would mask a genuinely
   stuck/infinite-looping lint just as readily as it tolerates contention). Concretely: when
   `_vd_gate_rc -eq 124` AND the existing CONTENTION trigger (entry- or kill-load ≥ 2.0, reusing
   `GATE8_CONTENTION_LOAD_THRESHOLD`) fires for one of these gates, do not increment `FAILURES`;
   emit a `[INDETERMINATE]`/`SKIP`-class line and finding instead, and still append the gate to
   `GATE_DIRTY_LIST` (so a later `--skip-unchanged` run never trusts a cached "pass" for a gate
   that was never actually verified this invocation).
2. **Gate 8 (shell test suite runner)**: chosen shape is **scale the band with concurrency**, at
   two levels:
   - The *outer* 1500s gate-level timeout should scale with `VERIFY_DEPLOY_GATE8_JOBS`/measured
     concurrency the same way the gate's own parallelism already does (gate 8 is explicitly the
     one gate whose entire purpose is to run a large concurrent battery, so "the load it runs
     under" is not noise for this gate the way it is for a short lint — it is the gate's normal
     operating condition).
   - The *inner* per-suite 600s bound (`RUN_ALL_SUITE_TIMEOUT_S`) should be set by `gate8_run()`
     from measured entry load (e.g. a simple linear or threshold-banded scale-up, consistent with
     `measure-gate-costs.sh`'s own 2.0 reference point) before invoking `run-all.sh`, rather than
     left at the environment default. This closes the row-3 gap identified above without touching
     `run-all.sh`.
   - Gate 8's existing pre-run mutex-wait/entry-load CONTENTION annotation stays as a WARN-FINDING
     signal (unchanged) — it is informative context for a human Reasoned Exclusion, independent
     of the band-scaling change.
3. **`orchestrate-cycle-postflight.sh`**: no behavioral change — this file's two load-adjacent
   signals (`stall_suspected`/`stranded_suspected`, and the `outer_bound_reached` fold-in) already
   implement "decline to charge a load-induced red, report indeterminate" exactly, by explicit,
   already-commented design (never widening a hard verdict). The implementation phase should add
   one short comment at the fold-in site cross-referencing this task's decision record, so a
   future reader finds the rationale without re-deriving it, but should not alter the logic.
4. **`measure-gate-costs.sh`**: no behavioral change — already the target shape for cost
   measurement (see Findings). The only action is operational: regenerate both artifacts under a
   confirmed-idle host (1-min load ≤ 2.0 sustained, matching task 586's own three-window
   `/proc/loadavg` precedent) once the implementation phase's code changes have landed, and record
   the realized-state paragraph in `specs/decisions/suite-cost-delete-keep-verdict.md`.
5. **Not admissible, confirmed**: widening every gate's fixed timeout uniformly (e.g. doubling
   every `timeout_s` in `gate-registry.data`) is explicitly rejected by the task description and
   independently unjustifiable here — it would mask a genuinely stuck lint on an idle host just as
   readily as it tolerates contention, for zero discriminating benefit.

## Risks & Mitigations

- **Risk**: converting a lint-gate timeout-kill from FAIL to INDETERMINATE could let a genuinely
  broken (not merely slow) lint escape detection if it happens to coincide with elevated load.
  **Mitigation**: the shape chosen for lint gates (Decision 1) still appends the gate to
  `GATE_DIRTY_LIST` and emits a finding — nothing is silently skipped, and `--skip-unchanged`'s
  own cache-trust logic already treats a dirty-listed gate as unresolved for the next run, so a
  genuinely broken lint re-surfaces on the very next re-run regardless of load.
- **Risk**: scaling Gate 8's inner 600s per-suite timeout by load could mask a suite that has
  genuinely regressed (grown pathologically slow or hung) rather than merely contended.
  **Mitigation**: scale the per-suite timeout by a bounded factor keyed to measured load (not an
  unbounded multiplier), and keep the existing EXPECTED/NEW suite-failure distinction
  (`known-failures.txt`) as the orthogonal, load-independent defect-tracking channel — a suite
  that is genuinely broken stays caught by that channel even if its timeout widens under load.
- **Risk**: Part 2's actual measurement run cannot execute under the current host load (3.41,
  measured live during this research round, against siblings including this very dispatch batch)
  and the task explicitly forbids raising the threshold to force it through.
  **Mitigation**: this is expected and already named in the dispatch ("its precondition... is one
  this host never offers... solved with it, not waited for") — the implementation phase lands the
  code changes first, then watches for or schedules an idle window (a `--load-threshold`-respecting
  retry, not a threshold override) to run `measure-gate-costs.sh --regen-hints --skip-gate-measure`
  followed by `measure-gate-costs.sh`, exactly as the decision record's own "Owed follow-up"
  paragraph already prescribes.
- **Risk**: the existing `gate-cost-model.csv` was generated with `load_threshold=10`, in
  violation of this task's "never raise the load threshold above 2.0" instruction. **Mitigation**:
  treat the existing artifact as stale/non-authoritative regardless of its own `ALL_VALID=true`
  header (that header only certifies internal consistency at threshold=10, not compliance with
  the 2.0 ceiling) and regenerate at the default threshold, never citing the current single-row
  figure as current.

## Recommendations

- Implement Decisions 1 and 2 above as targeted edits inside `verify-deploy.sh`'s existing
  generalized timeout-kill loop and `gate8_run()`, reusing the existing `GATE8_CONTENTION_*`
  threshold/variable names rather than inventing new ones (mirrors this codebase's own stated
  preference, visible in `_gate8_load_1min`'s header comment, for one canonical load-threshold
  name rather than a second one for the same concept).
- Add the one cross-reference comment in `orchestrate-cycle-postflight.sh` (Decision 3) as part of
  the same implementation phase, so the "already compliant, no change" finding is traceable from
  the code itself and not only from this report.
  [CARRIED-UNVERIFIED: task 842] The specific numeric figures in the dispatch's Part 2 bullets
  (the 1,406,493 ms baseline, the 543.0 s hint row dated 2026-10-16, the ~26-gate count) are
  carried from the prior, archived task's own closure and were not independently re-derived in
  this research round beyond the direct artifact-header checks reported above (current coverage:
  1 of 32 gates, `load_threshold=10`, hints total 1,413,403 ms as currently on disk — close to but
  not identical to the carried 1,406,493 ms figure, consistent with drift since that figure was
  recorded). The implementation phase's actual regeneration run is what settles these figures,
  not this report.
- Sequence the implementation phase as: (1) land the `verify-deploy.sh` gate-verdict changes
  (Decisions 1–2) and the `orchestrate-cycle-postflight.sh` comment (Decision 3); (2) verify gate
  8 and a sample of lint gates still pass on this host under whatever load is ambient at
  verification time, confirming the new INDETERMINATE/scaled paths are reachable and correctly
  gated; (3) once a load window ≤ 2.0 is available, run the two `measure-gate-costs.sh`
  invocations named in the dispatch and commit the regenerated artifacts; (4) add the
  realized-state paragraph to `specs/decisions/suite-cost-delete-keep-verdict.md`, stating the
  actual current gate count, the actual `ALL_VALID` figures, and the actual realized saving
  against whatever baseline the fresh hints file shows — not the carried 1,406,493 ms figure
  verbatim unless re-confirmed.

## Context Extension Recommendations

- **Topic**: load-aware verification design pattern.
- **Gap**: nothing in `.claude/context/` currently documents the distinction this research
  surfaced between "annotate contention, never reclassify" (the prior Phase 6 policy) and
  "decline the red / scale the band" (this task's mandate) as two named, explicitly different
  policies with different correct use cases (content-correctness gates vs. concurrency-sensitive
  gates).
- **Recommendation**: once this task lands, consider a short pattern note (e.g. under
  `context/patterns/`) naming both policies and the discriminator between them (does the gate's
  own correctness criterion depend on wall-clock/concurrency, or not), so a future gate author
  does not have to re-derive this distinction from `verify-deploy.sh`'s comments alone.

## Appendix

- Search queries / commands used: `grep -rn "loadavg"`, `grep -n "TIMEOUT\|elapsed\|spawn"` over
  `verify-deploy.sh`/`orchestrate-cycle-postflight.sh`, `grep -n "timeout -k\|SUITE_TIMEOUT"` over
  `tests/run-all.sh`, `git log --oneline -- gate-cost-model.csv`, `git log -p --follow --
  measure-gate-costs.sh | grep LOAD_THRESHOLD`, direct reads of `gate-registry.data`,
  `gate-cost-model.csv`, `tests/suite-cost-hints.txt`, `specs/decisions/suite-cost-delete-keep-
  verdict.md`, live `/proc/loadavg`.
- References: `agent-system/extensions/core/scripts/verify-deploy.sh` (gate 8 section ~L1391–2000,
  generalized timeout loop ~L2841–2920), `agent-system/extensions/core/scripts/measure-gate-
  costs.sh` (whole file, esp. header comment and `mgc_load_guard`/`mgc_write_with_overwrite_guard`),
  `agent-system/extensions/core/scripts/tests/run-all.sh` (`RUN_ALL_SUITE_TIMEOUT_S`, L247–364,
  989–1241), `agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh`
  (`OUTER_BOUND`), `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`
  (`stall_suspected` ~L3171–3235, `stranded_suspected`/watchdog fold ~L3237–3330),
  `specs/decisions/suite-cost-delete-keep-verdict.md`.
