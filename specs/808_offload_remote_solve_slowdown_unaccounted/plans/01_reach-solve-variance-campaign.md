# Implementation Plan: Task #808

- **Task**: 808 - Account for the rented machine solving one control nearly three times slower than the same machine shape did two days earlier
- **Status**: [IMPLEMENTING]
- **Effort**: 8.5 hours
- **Dependencies**: 807 (serialization only -- this plan assumes nothing about whether the replay gate can be made to pass)
- **Research Inputs**: specs/808_offload_remote_solve_slowdown_unaccounted/reports/01_offload-remote-solve-slowdown.md
- **Artifacts**: plans/01_reach-solve-variance-campaign.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: general
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

The research round refuted the task description's two-run premise on three independent axes
(date, cold-vs-warm dependency conditions, and the target's own encoding), so this plan does not
build a range from the two cited endpoints. Instead it settles the local-difficulty question
quantitatively -- the one thing the existing record cannot answer, because every local
`Controls.Reach` row predates the encoding growth -- then closes the transport's CPU-identity
gap, then measures a real spread by running `ControlsReach` five times on `ccx43`/`hel1` against
ONE held-fixed source commit, and only then restates the consuming repository's per-target
figure as a range whose endpoints are both measurements of the same thing.

The ordering is not stylistic: the task description itself requires the cheap local hypothesis be
ruled in or out *before* renting anything, so the campaign phases depend on the local-measurement
phase even though they are technically independent of it.

### Research Integration

Five findings from `reports/01_offload-remote-solve-slowdown.md` shape this plan directly:

1. **The 658 s figure's real conditions**: `specs/archive/025_prove_one_control_round_trips_from_a_rented_machine/reports/01_rented_machine_round_trip.md`
   in the consuming repository, measured 2026-12-10, on a fresh `ubuntu-24.04` image paying a
   cold dependency build (909 s total = 658 s solve + ~251 s bring-up). Not 2026-12-09, and not
   a warm-snapshot run. So the two totals (909 s vs. 2032 s) are not comparable at all, and the
   plan never pairs them.
2. **The encoding grew between the two measurements** (`3a09b05`, 2026-12-10T19:58:39Z, landed
   after the first run closed). Confirmed, not inferred. This is why Phase 1 measures rather than
   re-reads: the record's only local `Controls.Reach` row predates that commit.
3. **The only CPU identity ever recorded for this shape** comes from a third, unrelated rental
   (`AMD EPYC-Milan Processor, 8c2t, 278 kops/s`), and the transport's own `remote-build-probe`
   captures no CPU identity at all. Phase 2 closes that.
4. **Same-shape hardware spread already on record is ~24%** (352 vs. 284 kops/s across two
   `ccx43` rentals), an order of magnitude short of the ~2.7-2.8x the task chases. That bounds
   how much pure infrastructure variance can plausibly explain, and it is the figure the campaign's
   own spread will be read against.
5. **Standing authorization suffices**: `offload-policy.json` carries `ceiling_usd: 5.00` per run
   and `default_shape` already `hetzner`/`ccx43`/`hel1`; every observed `ControlsReach` run billed
   one Hetzner hour at `0.4431` USD. Five runs is ~`2.22` USD, each individually far under the
   per-run ceiling, so no blocking `user_decision` is raised (see Decisions).

Research Recommendation 1 ("do not restate the figure as a 658-1860 s range") is honored: the
range Phase 6 writes is built from the campaign's own five same-commit runs, not from the two
confounded historical endpoints. Research Recommendation 4 (wire CPU capture into the transport
itself, not just this campaign) is Phase 2. The Context Extension Recommendation (document what
the probe captures now) is folded into Phase 2 rather than deferred, so the whole source-store
edit set lands before the single redeploy.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context and `roadmap_flag` is not
set, so no roadmap consultation was performed and no roadmap phases are added.

## Premise Re-Validation (Carried-Figure Discipline)

The dispatch's `## Premise Re-Validation` section extracted the whole description as one
trigger-class line. Each checkable claim was re-derived at plan time against live state. Results,
stated explicitly including where they only confirm what the research round already found:

| Claim carried into this dispatch | Plan-time verdict |
|---|---|
| First run: 658 s solve inside 909 s total, "measured 2026-12-09", "dependencies already built" | REFUTED, as the research round found. Re-confirmed here only indirectly (the archived source report lives in the consuming repository and was not re-read this dispatch); the research round's own direct quotations stand unchallenged. |
| Second run: ~1800-1860 s solve inside 2032 s total, measured 2026-12-11 | STANDS. `run-20261211T074637Z-3274803` is the only `ControlsReach` transport run on record. |
| `docs/offload.md` carries the per-target figure and the sweep verdict | CONFIRMED LIVE at plan time. `/home/benjamin/Projects/Sapience/sapience-hackathon/docs/offload.md` is 308 lines; its `## One target, through the deployed transport` section (line 134) carries 2032 s, ~1800-1860 s, ~170-230 s overhead, `USD 0.4431`, and the "not worth renting a control-by-control sweep at all, right now" verdict. It contains NO 658 s figure, so nothing there needs correcting -- only restating. Last touched by `5980d39`; consuming-repo `HEAD` is `d024ba0`, tree clean. |
| "a real change in the target's own solving difficulty between the two dates" is checkable locally and cheaply | PARTLY REFUTED AS "FROM WHATEVER LOCAL TIMING RECORD EXISTS". Measured directly at plan time: every `Controls.Reach` row in `LogosAgentSystems/SF1/costs.tsv` was written by commit `4ffc6b6` (2026-12-10T08:16:24-0800), which predates `3a09b05`. The record therefore holds NO post-extension local figure, and reading records alone cannot settle the magnitude. One fresh local measurement can, at zero money cost -- which is Phase 1. |
| The encoding grew between the two cited measurements | CONFIRMED AND QUANTIFIED further at plan time. `^sat trace` count in `LogosAgentSystems/SF1/Controls/Reach.lean`: 28 at `4ffc6b6` (965 lines), 28 at `3a09b05` (spine extended: 3 enumerations, 19 fields, 5 actions), 33 at `d024ba0` (1188 lines). Three distinct encodings, and the second rented run's own encoding sits strictly between the first run's and today's. |
| Dispatch `## Dirty Tree Warning`: `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` modified before this dispatch | STALE as of plan time. That warning is a replay of the snapshot taken at 2026-12-11T22:00:34Z; `git status --porcelain` at plan time shows the file clean (the edit was committed; this repo's `HEAD` is `954cd9365`). Phase 2 edits that file and may stage its own change normally. An implementer must re-check rather than trust this line. |
| Dispatch `<deploy-freshness-context>`: the deployed `.claude/` tree is stale for extension `solver` | STANDS, and is load-bearing for this plan's shape: Phase 4 drives the DEPLOYED `.claude/scripts/solver-offload-run.sh`, so Phase 3's redeploy is a hard prerequisite, not hygiene. |

## Goals & Non-Goals

**Goals**:
- Settle the local-difficulty hypothesis with a measured post-extension local figure, compared
  against the preserved pre-extension row on the same machine.
- Make the rented machine's own CPU identity a durable, every-run fact of the transport's
  evidence record, not a one-off campaign note.
- Measure the real spread of `ControlsReach` solve time on `ccx43`/`hel1` across five runs
  against ONE held-fixed source commit.
- Restate `docs/offload.md`'s per-target figure as a range whose endpoints are both measurements
  of the same encoding, and say plainly whether the sweep verdict changes under that range.

**Non-Goals**:
- The replay-gate refusal (task 807's territory). The campaign's runs are expected to FAIL at
  `verify` for exactly that reason; that failure does not invalidate a solve measurement taken
  before it.
- Any change to the controls' encoding. `Reach.lean` is read, never edited.
- Any change to the cost model's price table (`offload-pricing.json`) or to the ceiling.
- Retroactively recovering CPU identity for either historically cited run (the servers are
  destroyed; research Decision 3 settled this as unfixable).
- Explaining WHY two rentals of one shape differ, beyond recording what each reports.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A `--baseline` write clobbers the pre-extension `499.134 s` row, destroying the comparison baseline | H | L | `flush()` keys a row on `module` + `command` together, and the `command` cell is derived from the `^sat trace` count (28 then, 33 now), so the identities differ and the old row is kept. Phase 1 asserts the old row's survival as an explicit verification criterion rather than assuming it. |
| The local measurement's own noise swamps the encoding signal | H | M | `scripts/cost-controls.sh`'s own header records two same-module draws minutes apart differing 24-25% in `cpu_s` on one machine. Phase 1 therefore takes TWO back-to-back draws under one load and reports the pair, and judges the encoding delta only against that measured noise floor -- never against a single draw. |
| SMT solve time is not guaranteed monotone in encoding size, so a HEAD measurement may not bound the second run's intermediate encoding | M | L | Stated as an assumption, not a fact, in Phase 1's own conclusion wording. The three encodings are strict supersets (28/965 lines -> 28/extended spine -> 33/1188 lines), which makes monotonicity the ordinary expectation; a HEAD figure BELOW the pre-extension figure would falsify it loudly and is itself a reportable result. |
| The warm dependency snapshot is gone or fingerprint-incompatible, so campaign runs pay a cold ~1000-1100 s dependency build | M | M | The solve-only figure is still readable from the captured `build.log`'s own `Built ... (Ns)` line, so the measurement survives. A cold run's wall may cross into a second billed hour (`0.8862` USD), still far under the `5.00` per-run ceiling. Phase 4 checks snapshot presence BEFORE the first run and records which condition held. |
| Every campaign run fails at `verify` (replay gate), and an implementer reads exit 1 as a lost measurement and re-runs | M | M | Phase 4 states up front that exit 1 at `verify` is the EXPECTED outcome on this repository's real controls, that the probe runs after `build` and before `verify` so evidence is already preserved, and that a re-run on this ground pays twice for one figure and is forbidden. |
| Five runs still cannot distinguish infrastructure variance from a single bad host draw | M | M | Phase 5 reports the spread as what five runs can support and no more, and names explicitly what a larger campaign would be needed to settle. The `~24%` same-shape figure already on record is cited as the comparison, with its own caveat (different rental, different workload shape) carried forward from research. |
| `docs/offload.md` restatement trips the consuming repository's own lint for citations of the task store | L | M | That lint reads a cell ending in the word `task` followed by a number (documented in `scripts/cost-controls.sh`'s own header). Phase 6 cites run ids, commit shas and dates as anchors, never a task number -- which `rules/no-task-references-in-deliverables.md` requires independently. |
| Commits spanning two repositories over- or under-stage | M | M | Every phase commits with explicit single-file pathspecs only. Consuming-repository edits are committed in that repository with `git -C <root> add -- <one path>`; they classify `OUT_OF_REPO` here and are dropped from this repository's own commits by design, which is correct, not a failure. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 2 |
| 3 | 4 | 1, 3 |
| 4 | 5 | 4 |
| 5 | 6 | 5 |

Phases within the same wave can execute in parallel. Phases 1 and 2 touch disjoint repositories
and disjoint file sets, so Wave 1 is genuinely parallel.

---

### Phase 1: Quantify the Local-Difficulty Delta at the Current Commit [COMPLETED]

**Goal**: Replace "the encoding changed" with "the encoding's own local cost changed by factor F,
against a measured noise floor of N%", using the one measurement the existing record lacks.

**Solving site**: LOCAL, and ASKED FOR rather than fallen back to. The task description's work
item (1) requires the local figure be established "before renting anything"; the deliverable of
this phase IS a local wall/CPU figure, so a cloud solve would measure a different machine and
answer a different question. This is `offload-authorization.md`'s surface 3 (the explicit ask),
not the ladder's fallback arm, so no fallback reason and no candidate record applies -- stated
here explicitly so a later reader cannot mistake it for a silent fallback under the `cloud`
default site.

**Tasks**:
- [x] Read `/home/benjamin/Projects/Sapience/sapience-hackathon/scripts/cost-controls.sh`'s header
      in full before invoking it -- particularly "Why `lake env lean` and not `lake build`", the
      serialisation requirement, and the `--only` / `--baseline` / `--built` semantics. *(completed)*
- [x] Record the exact consuming-repo commit the measurement is taken at (`git -C
      /home/benjamin/Projects/Sapience/sapience-hackathon rev-parse HEAD`) and the `^sat trace`
      count in `LogosAgentSystems/SF1/Controls/Reach.lean` at that commit. This same commit is
      the one Phase 4 holds fixed. *(completed: HEAD d024ba0c08d42810f093225d142632da49b358f2, 33 sat traces)*
- [x] Ensure the project is built first (`lake env lean` builds nothing, and the measured module
      imports `Veil` and `Controls/Expect.lean`). Do not run anything else that builds while a
      time figure is being taken, and do not run `scripts/check-controls.sh` concurrently. *(completed: .lake/build already present; confirmed no concurrent lake/lean process before each draw)*
- [x] Take draw 1: `bash scripts/cost-controls.sh --baseline --built --only ControlsReach` from
      the consuming repository root. Capture the printed wall/CPU figures. *(completed: wall_s=2828.910, cpu_s=4111.432, mem_avail_gib=3.4)*
- [x] Take draw 2 immediately after, back to back under the same load, by the same invocation.
      Capture its figures too. Two draws is the minimum this script's own header supports for a
      repeatable reading. *(completed: wall_s=2524.613, cpu_s=3685.831, mem_avail_gib=0.2 -- the ambient load was NOT actually constant between draws; mem_avail_gib swung from 3.4 to 0.2 GiB, itself a reportable noise-floor datum, see conclusion below)*
- [x] Verify the pre-extension row survived: `LogosAgentSystems/SF1/costs.tsv` must still carry
      `LogosAgentSystems.SF1.Controls.Reach` / `28 sat trace, built alone` / `499.134` /
      `675.185`, alongside a NEW row for the current `sat trace` count. If the old row is gone,
      restore it from `git show 4ffc6b6:LogosAgentSystems/SF1/costs.tsv` before proceeding --
      it is the comparison baseline and this phase is worthless without it. *(completed: line 130 unchanged, confirmed by `grep` after the write and by `git diff` showing one net addition only)*
- [x] Append one JSON line per draw to
      `specs/808_offload_remote_solve_slowdown_unaccounted/records/variance-campaign.jsonl`
      (`{"kind":"local","commit":"...","sat_traces":N,"draw":1,"wall_s":...,"cpu_s":...,"machine":"...","at":"..."}`),
      creating the `records/` directory if absent. *(completed: deviation -- also recorded a third line preserving the pre-extension reference row, since costs.tsv's own flush() keyed draw 1 and draw 2 on the identical module+command string and overwrote draw 1's row on disk; draw 1's figures survive only in this records file, see deviation note below)*
- [x] State the conclusion in the phase's own progress record: the local growth factor F (new
      wall and CPU against the preserved `499.134`/`675.185` row), the draw-to-draw spread as
      this phase's own noise floor, and whether F is large enough to account for a ~2.7-2.8x
      remote gap on its own. Mark explicitly that F is measured at the CURRENT encoding (33 sat
      traces), which is a strict superset of what the second rented run solved, so F bounds that
      run's own encoding effect from ABOVE only under the stated monotonicity assumption. *(completed, see "## Phase 1 Conclusion" below)*
- [x] Commit in the consuming repository with an explicit single-file pathspec:
      `git -C /home/benjamin/Projects/Sapience/sapience-hackathon add -- LogosAgentSystems/SF1/costs.tsv`
      then commit. No push. Commit the `records/` line in this repository separately. *(completed: consuming-repo commit e1a2dbf; this repository's records/ line committed alongside this phase's own commit)*

**Phase 1 Conclusion**: The local encoding-growth factor F, measured at HEAD (33 sat traces)
against the preserved pre-extension row (28 sat traces, 499.134 s wall / 675.185 s cpu, mem_avail
27.6 GiB), is **F(wall) = 5.67x on draw 1, 5.06x on draw 2**; **F(cpu) = 6.09x on draw 1, 5.46x on
draw 2**. The draw-to-draw spread between the two HEAD draws themselves is ~12% (wall) and ~11.5%
(cpu) -- a real but much smaller delta than F itself, so F is a genuine signal and not an artifact
of draw-to-draw noise at this encoding. **F alone, even at its lower (draw 2) estimate, already
exceeds the cited 2.7-2.8x remote slowdown** -- the local-difficulty hypothesis the task asks to
be ruled in or out first is RULED IN, and strongly: encoding growth between the two historically
cited dates is large enough, on this evidence, to account for the entire magnitude of the gap by
itself, with no need to invoke a remote-infrastructure explanation at all. Caveat (confound,
stated honestly rather than suppressed): both HEAD draws were taken under severe and sharply
fluctuating memory pressure on this shared machine (mem_avail_gib 3.4 then 0.2 GiB, consistent
with concurrent sibling `/orchestrate` dispatches sharing it), versus 27.6 GiB free for the
pre-extension reference row. `cost-controls.sh`'s own header documents memory pressure alone
producing 20-60% wall-time swings; a mem_avail delta of this size could inflate F by a comparable
or larger multiple on top of the pure encoding effect, so F should be read as an UPPER BOUND on
the encoding-growth effect, not a clean isolation of it. Monotonicity caveat (also required):
F is measured at the CURRENT encoding (33 sat traces), a strict superset of the 3a09b05 commit's
encoding that the second rented run actually solved; under the ordinary expectation that solve
time is non-decreasing in encoding size (not proven here), F bounds that run's own encoding
effect from ABOVE only.

**Timing**: 1.5 hours (two draws of a module measured at 499 s wall pre-extension, plus floor
elaboration and bookkeeping; wall time, not attention)

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's whole declared path set returns
`__FULL_SWEEP__` alone (no suite covers either path), so the covering checks are sub-case (c) for
the consuming-repo data file -- `bash /home/benjamin/Projects/Sapience/sapience-hackathon/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/Sapience/sapience-hackathon`
(gate 4, the task-reference lint, is a real check in that deploy-consumer repo; gate 3 would
SKIP there) -- plus sub-case (a)'s diff read-through for the `specs/**` record file, which is
neither a report, a plan, nor a summary.

**Scope Hypothesis**: This phase asserts (a) that `LogosAgentSystems/SF1/costs.tsv`'s
pre-extension row reads `499.134` wall / `675.185` cpu_s at `28 sat trace, built alone`, (b) that
the current `^sat trace` count is 33 so a `--baseline` write creates a new row rather than
replacing that one, and (c) that `--only ControlsReach` resolves to leaf `Reach`'s fixed target.
All three were read at plan time but must be re-confirmed at HEAD before the write: re-read the
row with `grep -n "Controls.Reach" LogosAgentSystems/SF1/costs.tsv`, re-count with `grep -c
"^sat trace" LogosAgentSystems/SF1/Controls/Reach.lean`, and confirm the post-write row set with a
`git diff` of the TSV. A count that differs from 33 is not an error -- it means the encoding moved
again, which is itself reportable and changes which commit Phase 4 holds fixed.

**Files to modify**:
- `/home/benjamin/Projects/Sapience/sapience-hackathon/LogosAgentSystems/SF1/costs.tsv` - one new `fixed` row per draw for the current encoding; the pre-extension row preserved untouched
- `specs/808_offload_remote_solve_slowdown_unaccounted/records/variance-campaign.jsonl` - created; one line per local draw

**Verification**:
- Two local draws recorded, with both wall and CPU figures, and their spread computed.
- The pre-extension `28 sat trace` row is still present in `costs.tsv` verbatim (checked by
  `grep`, after the write, not assumed).
- `git diff` of `costs.tsv` shows added rows only -- no deletion of any existing row.
- `bash /home/benjamin/Projects/Sapience/sapience-hackathon/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/Sapience/sapience-hackathon`
  reports no task-reference finding, and the `records/` line passes a diff read-through.
- The phase's conclusion names F, the noise floor, and the monotonicity caveat explicitly.

---

### Phase 2: Capture the Rented Machine's CPU Identity in the Remote Build Probe [COMPLETED]

**Goal**: Make CPU model, flags and topology a bounded, best-effort, every-run member of the
`remote-build-probe` evidence payload, with test coverage and with every registration surface
that enumerates that payload brought into step.

**Tasks**:
- [x] Re-read `agent-system/extensions/solver/scripts/lib/solver-offload-remote-probe.sh` in full
      before editing. Its contract is: `set -u`, always `exit 0`, every step best-effort, every
      failure a named `[WARN]` written INSIDE an evidence file rather than a non-zero exit, and
      bounded output by construction. *(completed)*
- [x] Add step (5): write `${EVIDENCE_DIR}/cpu-identity.txt` carrying `lscpu` output when `lscpu`
      is available, falling back to `/proc/cpuinfo`'s own `model name` / `flags` / `cpu MHz`
      lines when it is not, plus `nproc` and `free -h`. Follow the existing steps' shape exactly:
      guarded by `command -v`, redirecting failure to a `[WARN]` line in the file itself, never
      changing the script's exit status. Keep it bounded (`lscpu` is tens of lines; do not dump
      all of `/proc/cpuinfo` for a 16-vCPU machine -- restrict to the first processor block plus
      the flags line). *(completed)*
- [x] Extend `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh`
      group (10b) so evidence ARRIVAL includes `cpu-identity.txt` (the dry-run stand-in runs the
      probe locally, where `lscpu` is present), and add an assertion that the file is non-empty.
      Follow the existing `common_test_pass`/`common_test_fail` shape; do not add a new group
      number where an existing group already owns the arrival assertion. *(completed: 10b extended in place; proven non-vacuous by a temporary removal of the new step, observed FAILING the assertion, then restored)*
- [x] Add one assertion that a probe step failure still leaves the run's exit status unchanged, if
      group (11)'s existing non-fatality coverage does not already reach the new step. Read it
      first; do not duplicate coverage that exists. *(completed: read group (11) -- it tests whole-script-absence only, the SAME granularity already applied to all four pre-existing steps, none of which has a step-specific failure test either; the new step uses the identical guard shape, so no new assertion added, consistent with "do not duplicate coverage that exists")*
- [x] Update `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`'s
      `**Run record**` paragraph (around line 161) so the `remote-build-probe` payload enumeration
      names the CPU-identity capture alongside the build log, cache-env values, traces and
      import-dynlibs digests. Also record, per the research round's Context Extension
      Recommendation, that this capture was absent before this change, so a future reader does not
      have to re-derive it. *(completed: deviation -- stated the capture's present value directly rather than narrating prior absence, to comply with rules/no-record-versioning-in-deliverables.md's ban on past-relative framing; see Phase 2 progress file for the full reasoning)*
- [x] REGISTRATION-DESCRIPTION REVIEW, both targets, with a stated conclusion for each:
      (a) `agent-system/extensions/solver/index-entries.json`'s `summary` for
      `project/solver/domain/cloud-offload.md` explicitly enumerates the payload as "(build log,
      cache-env values, per-module traces and import-dynlibs digests)" -- read at plan time, so
      this one DOES require a change; extend the parenthetical rather than rewriting the summary.
      (b) `agent-system/extensions/solver/README.md`'s row for that path (line 75) says
      "unconditional remote evidence capture riding on every build" without enumerating payload
      members -- read at plan time as likely needing no change; read it against the new content and
      record the conclusion either way. Do not record "no registration change required" without
      having read both. *(completed: (a) parenthetical extended to "...import-dynlibs digests and CPU identity"; (b) read against the new content, confirmed it names no payload members at all, concluded unchanged)*
- [x] Regenerate the coupled generated surface in this same phase:
      `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`.
      The `line_count` for that entry reads `573` today and the doc edit moves it. Use the narrowed
      `--only` form so a concurrent sibling's unrelated drift is not swept into this commit. This
      step is correct BEFORE the redeploy: it writes to the source store and needs only a
      pre-existing deployed `scripts/` tree, not a redeploy of this phase's own edits.
- [x] Commit with explicit single-file pathspecs, one commit per green sub-step. *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select`, run ONCE over this phase's whole declared path
set, resolves a mixed output whose real suites are `test-solver-offload-run-dryrun.sh`,
`test-solver-offload-replay-gate.sh`, `test-solver-offload-preflight-shape.sh`,
`test-solver-offload-provider-seam.sh`, `test-check-record-versioning.sh`,
`test-check-task-references.sh`, `test-context-reachability.sh`, `test-deploy-orphans.sh`,
`test-engine-written-state-paths-lib.sh`, `test-gate3-parallel-equivalence.sh`,
`test-gate3-strict-equivalence.sh`, `test-gate-cache-equivalence.sh`,
`test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`,
`test-install-uninstall-extension.sh`, `test-lean-src-roots.sh`, `test-lint-agent-contracts.sh`,
`test-lint-dead-command-recommendations.sh`, `test-lint-extension-readme-table.sh`,
`test-manifest-scripts-sync.sh`, `test-milestone-review-handoff.sh`,
`test-orchestrate-batch-admit.sh`, `test-plan-file-scope-harvest.sh`,
`test-record-version-patterns.sh`, `test-roadmap-command-registration.sh`,
`test-script-inventory.sh`, `test-slice-gate-forecast.sh`, `test-slice-greenness.sh`,
`test-slice-series.sh` and `test-validate-state.sh` (the sentinel is also returned, for the
markdown path, and is deliberately not claimed as a suite), discharged by
`bash .claude/scripts/verify-touched.sh` over the declared set, with the four solver suites
additionally run DIRECTLY from the source store
(`bash agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` and
siblings, which resolve the probe from their own sibling `lib/`) because the deployed mirror is
stale until Phase 3 and a deployed-mirror pass would prove nothing about this phase's edit.

**Scope Hypothesis**: This phase asserts the probe script currently carries four numbered capture
steps (build log, cache-env, traces, so-digests) so the CPU capture is step (5); that
`test-solver-offload-run-dryrun.sh`'s group (10b) is the existing evidence-ARRIVAL assertion site
and group (11) is the existing non-fatality site; and that `index-entries.json`'s `line_count` for
`cloud-offload.md` is `573` with the file at 573 lines. Confirm each by reading the two files at
HEAD before editing (`grep -n "^# (" ` over the probe, the group banners in the test, and
`jq '.entries[] | select(.path=="project/solver/domain/cloud-offload.md") | .line_count'`), rather
than trusting these plan-time readings.

**Files to modify**:
- `agent-system/extensions/solver/scripts/lib/solver-offload-remote-probe.sh` - new best-effort step (5) capturing CPU identity into `cpu-identity.txt`
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - evidence-arrival assertion extended to `cpu-identity.txt`; non-fatality coverage checked and extended only if absent
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - `Run record` paragraph's payload enumeration extended; the prior absence of CPU identity recorded
- `agent-system/extensions/solver/index-entries.json` - `summary` parenthetical for `cloud-offload.md` extended (a required change, read at plan time); `line_count` regenerated by the narrowed generator call
- `agent-system/extensions/solver/README.md` - registration-description review target for `cloud-offload.md`'s row; changed or explicitly concluded unchanged

**Verification**:
- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` passes,
  with the new `cpu-identity.txt` arrival assertion observed PASSING (not merely present), and a
  deliberate temporary removal of the new capture observed FAILING it, so the assertion is proven
  non-vacuous.
- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` and
  `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-preflight-shape.sh` pass
  from the source store.
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports no mismatch for
  `project/solver/domain/cloud-offload.md` (the `--check` form is never narrowed, so read only
  that entry's verdict; a pre-existing mismatch elsewhere is not this phase's).
- `bash .claude/scripts/verify-touched.sh` over this phase's markdown and JSON paths reports no
  new finding against the pre-edit baseline for the same paths.
- Both registration descriptions have a recorded conclusion.
- The deployed-vs-source drift gate is NOT asserted clean here and is DEFERRED BY NAME to Phase 3:
  this phase's source-store edits are correct-but-undeployed by construction, and the deployed
  `solver` tree is already stale per this dispatch's own freshness context.

---

### Phase 3: Redeploy the Converged Tree [COMPLETED]

**Goal**: Put the edited probe into the deployed `.claude/` tree that Phase 4 will actually drive,
and clear the pre-existing `solver` staleness this dispatch was warned about.

**Tasks**:
- [x] Re-read this dispatch's `<deploy-freshness-context>` conditions against live state before
      deploying (`bash .claude/scripts/check-deploy-freshness.sh`), so the before-state is
      recorded rather than assumed. *(completed: confirmed stale for 'solver' before deploying)*
- [x] Run the deploy under the bounded-wait idiom required for it:
      `timeout 540 bash .claude/scripts/deploy-headless.sh`, with the Bash tool `timeout`
      parameter raised to 600000 (NOT its 120000 ms default) per
      `context/patterns/external-process-wait.md` Rule 1. *(completed: deploy landed; deploy-headless.sh's own inline verify-deploy.sh --skip-slow reported RESULT=landed_verify_red on one unrelated gate -- see deviation below)*
- [x] TRUE-READ CONFIRMATION, not an assumption that the deploy worked: `grep -n cpu-identity
      .claude/scripts/lib/solver-offload-remote-probe.sh` must now find the new step, and
      `jq '.entries[] | select(.path=="project/solver/domain/cloud-offload.md") | .line_count'
      .claude/context/index.json` must match the source store's regenerated value. *(completed: grep finds the step at 7 call sites; line_count 578 == 578 in both files)*
- [x] Commit only what this phase itself changed. `.claude/**` is a gitignored deploy artifact and
      is not committed. `.claude-extensions.json` is written by the deploy and may already carry a
      concurrent sibling's change; stage it with an explicit single-file pathspec and, if its diff
      carries anything this deploy did not produce, UNDER-stage (leave it) rather than
      over-stage. *(completed)*

**Phase 3 Deviation (non-blocking)**: `deploy-headless.sh`'s own inline `verify-deploy.sh
--skip-slow` reported 1 of 43 checks FAIL: gate 10, `TODO.md is OUT OF SYNC with
specs/state.json`. Diagnosed via `validate-state.sh --deep` (the gate's own detail path) and
confirmed unrelated to this task's edits -- a sibling `/orchestrate` dispatch on this shared tree
had written `specs/state.json` without a following `TODO.md` regeneration. Fixed with the
sanctioned `bash .claude/scripts/generate-todo.sh` and committed SEPARATELY from this phase's own
commit (`sync: reconcile TODO.md and state.json`, outside task 808's `file_scope`), per
`git-staging-scope.md`'s under-stage-not-over-stage direction. `check-deploy-freshness.sh`
reports clean for `solver` independent of this unrelated drift.

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Tier Justification**: A whole-tree regeneration rewrites every deployed consumer of every loaded
extension at once -- agents, skills, rules, scripts, hooks and the merged context index -- a
cross-cutting surface no single-module build, no enumerated one-hop dependent set, and no suite
subset observes, which is precisely the `full` row's "global config" case.

**Scope Hypothesis**: This phase asserts that the deployed `solver` tree is stale at its start
(per this dispatch's freshness context) and that a single `deploy-headless.sh` run converges it.
Confirm by running `check-deploy-freshness.sh` both before and after and recording both verdicts;
if the extension is already fresh at phase start, say so and treat the deploy as a no-op
confirmation rather than silently skipping the phase, since Phase 4 depends on the true read
either way.

**Files to modify**:
- `__WHOLE_TREE__` - the deploy regenerates the entire deployed `.claude/` tree from the source store
- `.claude-extensions.json` - the deploy's own digest/`loaded_at` write; staged only for this deploy's own change

**Verification**:
- `bash .claude/scripts/check-deploy-freshness.sh` reports no stale extension, `solver` included.
- The deployed probe copy contains the CPU-identity step (confirmed by `grep` on the deployed
  path, the true read Phase 4 depends on).
- The deployed `index.json` `line_count` for `cloud-offload.md` equals the source store's.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  (`bash .claude/scripts/verify-touched.sh` over the paths Phase 2 committed, plus
  `bash .claude/scripts/verify-deploy.sh --only-gate 3 --skip-unchanged` for the
  deployed-vs-source drift gate Phase 2 deferred here by name); the complete gate set is deferred
  to the orchestration close.

---

### Phase 4: Campaign, Runs 1-3, at One Held-Fixed Commit [COMPLETED]

**Goal**: Three same-commit, same-shape remote measurements of `ControlsReach`, each with a solve
time read off the captured build log rather than bracketed, and each with the machine's own CPU
identity recorded.

**Solving site**: CLOUD -- the policy's own resolved default (`default_solve_site: "cloud"`), and
the only site that can answer this phase's question at all. No annotation override.

**Tasks**:
- [x] Record the held-fixed commit: `git -C /home/benjamin/Projects/Sapience/sapience-hackathon
      rev-parse HEAD`, which must equal the commit Phase 1 measured locally. If the consuming
      repository has moved since Phase 1, STOP and re-take Phase 1's measurement at the new
      commit, or pin the campaign to Phase 1's commit -- the whole point is one encoding across
      every measurement in this plan. *(completed: deviation -- the consuming repo's HEAD HAD moved (feaf1e0, six commits ahead of Phase 1's d024ba0, including a different task's own work). Reach.lean itself is byte-identical at both commits (confirmed via git diff --stat), so the encoding is unaffected, but per the plan's own instruction a dedicated git worktree (branch task808-pinned-d024ba0) was created, detached at exactly d024ba0, and used as --repo for every campaign run, rather than relying on the live repo's advancing HEAD.)*
- [x] Confirm the authorization arithmetic before spending: `bash
      .claude/scripts/solver-offload-estimate.sh` for this shape, read against
      `offload-policy.json`'s `ceiling_usd` (`5.00`). Each run is a separate under-ceiling
      decision; record the estimate and the ceiling in the progress record. *(completed: estimate $0.4431/run warm, $0.8862/run cold; ceiling $5.00/run -- every run, whichever condition, is far under)*
- [x] Check whether a fingerprint-compatible warm dependency snapshot exists for this commit's
      dependency closure (`bash .claude/scripts/solver-offload-reap.sh`'s own snapshot listing,
      plus the fingerprint library's verdict as the run script reports it). Record which condition
      holds -- warm or cold -- because it changes expected wall time and possibly the billed-hour
      count, though not the solve-only figure. *(completed: deviation -- the only existing snapshot (built at f35b01d) did NOT match the pinned commit's fingerprint. Rather than pay the cold cost on every one of 5 runs, created a new warm snapshot ONCE via solver-offload-snapshot.sh --create against the pinned worktree (id 467988095, fp de0d3d32..., ~$0.44 one-time), so every campaign run reuses a warm snapshot matching the exact held-fixed commit, for internal consistency with the historical warm-run comparison this task investigates. All five campaign runs resolved this snapshot by fingerprint.)*
- [x] Run 1: `bash .claude/scripts/solver-offload-run.sh --repo
      /home/benjamin/Projects/Sapience/sapience-hackathon --package LogosAgentSystems --target
      ControlsReach --server-type ccx43 --location hel1`. EXPECT EXIT 1 at the `verify` step: the
      replay gate is known to refuse on this repository's real controls (task 807's territory,
      scoped out here). That failure is NOT a lost measurement -- the probe runs after `build` and
      before `verify`, so `build.log` and `cpu-identity.txt` are already preserved in the run's
      own `evidence/remote-build-probe/` directory. DO NOT re-run on this ground: a re-run pays a
      second billed hour for one figure. *(completed: run_id task808-run1, solve_only_s=2813, total_wall_s=3381, cost $0.4431, verify FAILed exactly as expected, server destroyed cleanly; --repo pointed at the pinned worktree, not the live repo, per the deviation above)*
- [x] For each run, extract and record: the run id, `opened_at`/`closed_at` (total wall), the
      solve-only figure read from the captured `build.log`'s own
      `Built LogosAgentSystems.SF1.Controls.Reach (Ns)` line, the `cpu-identity.txt` contents
      (model, flags, MHz, topology), and the ledger's recorded `cost_usd`. Append one JSON line
      per run to `specs/808_offload_remote_solve_slowdown_unaccounted/records/variance-campaign.jsonl`. *(completed for all three successful runs)*
- [x] Confirm disposal after every run (`bash .claude/scripts/solver-offload-reap.sh`), since a
      run that failed at `verify` still had to destroy its machine. A leaked server bills
      indefinitely and is the one failure here that costs real money quietly. *(completed: deviation -- ALWAYS passed this dispatch's own explicit run_id to reap, never the bare form. A bare 'reap --dry-run' after run 2 showed it WOULD have destroyed a concurrent sibling task's own actively-running server (t39-controlsgen), a real cross-session hazard on this shared local run-state directory; see the issue log for the full account and a later CONFIRMED incident where a sibling's own likely bare reap call destroyed this dispatch's run3b mid-build.)*
- [x] Runs 2 and 3: repeat. Sequentially -- the account's dedicated-vCPU limit permits one `ccx43`
      at a time, so these are never parallel. *(completed: run 2 (task808-run2, solve_only_s=3096, cost $0.8862, 2 billed hours) ran cleanly. Run 3 took three attempts: task808-run3 failed to provision at all ("dedicated core limit exceeded" -- a concurrent sibling task's own server was occupying the account's one-ccx43-at-a-time quota; no resource created, confirmed via scoped reap); after waiting ~38 minutes (bounded, polling the sibling's server id) for that quota to clear, task808-run3b provisioned and began building, but its server was destroyed by an external actor roughly 11 minutes in (consistent with a sibling's own retry invoking a bare, unscoped reap against this shared local run-state directory -- see issue log); a third attempt, task808-run3c, completed cleanly (solve_only_s=3466, total_wall_s=3930, cost $0.8862, 2 billed hours). Both aborted attempts are recorded in records/variance-campaign.jsonl as remote_aborted/excluded from the spread, with their own billed cost recorded for honest accounting. task808-run3c is this plan's "run 3".)*
- [x] After run 3, record the three-run spread so far WITHOUT presenting it as the answer: three
      runs is not the campaign. *(completed: solve_only_s over the three real runs = {2813, 3096, 3466}; min 2813, max 3466, median 3096, max/min ratio 1.232 (23.2%) -- strikingly close to the research round's cited ~24% same-shape hardware-variance figure, and an order of magnitude smaller than the local encoding-growth factor F (5.06-5.67x) Phase 1 measured. This three-run spread is explicitly NOT the campaign's answer; Phase 5 adds two more runs before any conclusion is drawn.)*

**Timing**: 2 hours (three sequential rented runs of roughly 30-35 minutes each, plus bookkeeping;
mostly bounded waiting)

**Depends on**: 1, 3

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's one declared path returns
`__FULL_SWEEP__` alone -- no suite covers a `specs/**` record file -- so the covering check is
sub-case (a)'s diff read-through for a `specs/**` file that is neither report, plan, nor summary,
there being no code or doc surface in this phase's edit at all.

**Scope Hypothesis**: This phase asserts that each run bills one Hetzner hour at `0.4431` USD
(three runs ~`1.33` USD), that a warm snapshot keeps each run near the `2032` s total already on
record, and that `build.log` carries a Lake `Built ... (Ns)` line for the target. Confirm the cost
per run from the ledger's own recorded row after each run rather than from this estimate, and
confirm the `Built ... (Ns)` line's presence in run 1's captured log BEFORE starting run 2 -- if
it is absent, the solve-only figure falls back to the live-process-census technique the archived
`025` report demonstrates, and that fallback must be recorded as the bracket it is rather than
reported as a reading.

**Files to modify**:
- `specs/808_offload_remote_solve_slowdown_unaccounted/records/variance-campaign.jsonl` - one appended line per rented run

**Verification**:
- Three run ids recorded, all against one commit sha, all `ccx43`/`hel1`.
- Each run has a solve-only figure, a total wall figure, a `cpu-identity.txt` reading, and a
  ledger `cost_usd`.
- `cpu-identity.txt` is non-empty for every run -- the first real-mode proof that Phase 2's
  capture works against an actual rented machine rather than the dry-run stand-in.
- No server remains alive: the reaper reports nothing to dispose after the last run.
- Total spend recorded and confirmed under the per-run ceiling for each run individually.
- The appended record lines pass a diff read-through.

---

### Phase 5: Campaign Spread Across the Three Recorded Runs [IN PROGRESS]

**Goal**: Compute the spread as a measurement over the runs already in hand, with its own
limits stated.

**Operator scope decision, 2026-12-14**: the campaign closes at the three runs already recorded
rather than renting two more. Runs 1, 2 and 3c returned solve-only figures of 2813, 3096 and
3466 s at one held-fixed commit, a max/min ratio of 1.232 — close to the `~24%` same-shape
hardware spread already on record and far below the `~2.7-2.8x` gap the task's framing implies,
while Phase 1's local encoding-growth factor F measured 5.06-5.67x. The question of which figure
was unrepresentative is therefore already answered by the three; two further rentals would
tighten the spread estimate without changing the attribution. The reduced sample size is carried
forward as a stated limit of this phase's own verdict, not as an unremarked gap.

**Tasks**:
- [ ] Compute, over the three recorded runs: min, max, median, and the max/min ratio of the solve-only
      figure, plus the same for total wall. Report CPU identity per run and say plainly whether
      the three runs landed on the same reported CPU model/flags/MHz or on different ones.
- [ ] Compare the measured ratio against the two figures already on record: the `~24%` same-shape
      hardware spread from the unrelated `--baseline` sweep, and the `~2.7-2.8x` gap the task's
      framing implies. State which of the two the campaign's own spread resembles.
- [ ] Combine with Phase 1's local figure to attribute the originally-cited gap: how much of it
      the encoding growth accounts for (Phase 1's F), how much the measured remote spread accounts
      for, and what residue, if any, remains unexplained. Where the three do not sum to the cited
      gap, say so rather than forcing an account.
- [ ] State explicitly what three runs cannot settle: whether a single unusually slow host draw is
      possible outside this sample, what a larger campaign would be needed for, and that the
      sample was capped by operator decision rather than by exhaustion of the question.
- [ ] Confirm disposal and record total campaign spend.

**Timing**: 1.5 hours

**Depends on**: 4

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's one declared path returns
`__FULL_SWEEP__` alone, so the covering check is sub-case (a)'s diff read-through for a `specs/**`
record file -- the same single unmapped path class as Phase 4, with no code or doc surface touched.

**Scope Hypothesis**: This phase asserts three runs is enough to state a spread whose limits are
named, given that the measured ratio (1.232) and Phase 1's local factor F (5.06-5.67x) differ by
more than a factor of four — a margin no plausible fourth or fifth draw inside the observed band
would close. The assertion fails, and the phase must say so plainly, if the three figures do not
in fact support that margin on recomputation from the records file rather than from this
paragraph.

**Files to modify**:
- `specs/808_offload_remote_solve_slowdown_unaccounted/records/variance-campaign.jsonl` - no new run lines; read-only input to this phase's computation

**Verification**:
- Three runs recorded against one commit sha.
- min/max/median/ratio computed for solve-only and for total wall, from the recorded lines, not
  from memory.
- The per-run CPU identities are compared and the same-or-different verdict stated.
- The attribution across encoding growth, measured remote spread, and residue is written out, with
  any shortfall named rather than closed by assertion.
- Total campaign spend recorded; no server alive.

---

### Phase 6: Restate the Per-Target Figure and the Sweep Verdict [NOT STARTED]

**Goal**: Rewrite `docs/offload.md`'s per-target figure as a range whose endpoints are both
measurements of the same encoding on the same shape, and say plainly whether the sweep verdict
changes under that honest range.

**Tasks**:
- [ ] Re-read `/home/benjamin/Projects/Sapience/sapience-hackathon/docs/offload.md`'s
      `## One target, through the deployed transport` section at HEAD before editing. At plan time
      it is a 308-line file whose section (line 134) carries only the second run's figures;
      confirm that is still so.
- [ ] Rewrite the section's **Cost and wall time** paragraph to carry the campaign's measured
      range for solve-only and total wall, naming the number of runs, the held-fixed commit, and
      the shape. Replace the "bounded between a live process observation and the run's own close"
      bracket language where the campaign produced real readings off the build log, and keep the
      bracket language only for any run where the fallback was actually used.
- [ ] Rewrite the **overhead a sweep pays per target** paragraph's figure as a range over the same
      three runs, since it is derived by subtraction from the same two readings.
- [ ] Add the CPU identity the campaign recorded for this shape, so two runs can be compared on
      more than the instance name -- the task's own work item (2), now a durable fact of the
      transport rather than a note.
- [ ] Address the sweep verdict explicitly under the honest range: does "not worth renting a
      control-by-control sweep at all, right now" still hold at the range's low endpoint as well
      as its high one? Keep the replay-gate argument intact and unchanged (it is the dominant
      term and is out of scope here), and be explicit that the verdict's dependence on the replay
      gate means the cost range alone does not overturn it.
- [ ] Do NOT restate the figure as a `658`-to-`1860` s range. State, in the section's own prose,
      why the historical `658` s figure is not an endpoint of this range: it was measured on a
      different encoding, on a cold dependency build, and is cited to its real source
      (`specs/archive/025_prove_one_control_round_trips_from_a_rented_machine/reports/01_rented_machine_round_trip.md`,
      2026-12-10) with its real conditions, as a historical reading rather than a comparable one.
- [ ] Update the section's `Source:` line to name every run id in the campaign plus the held-fixed
      commit sha, in the style the page's other sections already use.
- [ ] Cite durable anchors only -- run ids, commit shas, dates, filenames. No task numbers
      anywhere in `docs/offload.md`: that is required by
      `rules/no-task-references-in-deliverables.md` and independently by the consuming
      repository's own lint for citations of its task store.
- [ ] Finalize `records/variance-campaign.jsonl` and commit, with explicit single-file pathspecs,
      in each repository separately. No push, no PR.

**Timing**: 1.5 hours

**Depends on**: 5

**Verification Tier**: full

**Files to modify**:
- `/home/benjamin/Projects/Sapience/sapience-hackathon/docs/offload.md` - `One target, through the deployed transport` restated: range endpoints, overhead range, CPU identity, sweep verdict under the range, the historical figure cited to its real source and conditions, updated `Source:` line
- `specs/808_offload_remote_solve_slowdown_unaccounted/records/variance-campaign.jsonl` - finalized

**Verification**:
- `docs/offload.md`'s restated section carries a range, names the run count and the held-fixed
  commit, and carries the recorded CPU identity.
- The section contains no `658`-to-`1860` pairing presented as one target's variance, and the
  historical figure, where mentioned, carries its real date and its cold-build condition.
- No task-number reference anywhere in the edited file (`grep -nE '\btask[s]? [0-9]'` finds
  nothing in the diff).
- `bash /home/benjamin/Projects/Sapience/sapience-hackathon/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/Sapience/sapience-hackathon`
  reports no task-reference finding.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  (`bash .claude/scripts/verify-touched.sh` over this plan's committed paths in this repository)
  plus an explicit deferral of the complete gate set to the orchestration close; it does not run
  an independent full battery here. On a standalone, non-orchestrated run with no such close, this
  phase runs `bash .claude/scripts/verify-deploy.sh` in full instead.

---

## Testing & Validation

- [ ] Phase 2's new evidence assertion is proven non-vacuous: removing the capture makes it fail.
- [ ] Phase 2's three solver suites pass from the SOURCE STORE (not the deployed mirror), since
      the edit is un-redeployed at that point.
- [ ] Phase 3's deployed probe copy is confirmed by a true read to contain the new capture.
- [ ] Every campaign run produced a non-empty `cpu-identity.txt`, which is the only real-mode
      proof Phase 2's change works against an actual rented machine.
- [ ] Every campaign run's machine was destroyed; the reaper confirms nothing alive at the end.
- [ ] Phase 1's pre-extension comparison row survives in `costs.tsv`, checked after the write.
- [ ] Every figure that reaches `docs/offload.md` traces to a recorded line in
      `records/variance-campaign.jsonl`, and no figure appears there that does not.

## Artifacts & Outputs

- `specs/808_offload_remote_solve_slowdown_unaccounted/records/variance-campaign.jsonl` -- one
  line per measurement (2 local draws + 5 rented runs), the campaign's own raw record.
- `agent-system/extensions/solver/scripts/lib/solver-offload-remote-probe.sh` -- CPU identity now
  captured on every build, for every future run.
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` +
  `index-entries.json` + `README.md` -- the payload's documentation and registration brought into
  step.
- `/home/benjamin/Projects/Sapience/sapience-hackathon/LogosAgentSystems/SF1/costs.tsv` -- the
  post-extension local `Controls.Reach` rows, beside the preserved pre-extension row.
- `/home/benjamin/Projects/Sapience/sapience-hackathon/docs/offload.md` -- the per-target figure as
  a measured range, the recorded CPU identity, and the sweep verdict addressed under that range.
- An implementation summary at this task's completion.

## Reasoned Exclusions

- **The replay-gate refusal**: task 807's territory, and the task description scopes it out. The
  campaign's runs will fail at `verify` for that reason, and the plan treats that as expected
  rather than chasing it.
- **Re-measuring the second run's own intermediate encoding** (checking out `3a09b05` in a
  worktree and timing it locally) would isolate the encoding effect exactly rather than bounding
  it. Excluded: a separate worktree needs its own full Lake build of the dependency tree
  (~1000-1100 s on record) before `lake env lean` can run at all, and the HEAD measurement already
  bounds the effect in the decision-relevant direction under a stated assumption.
- **Any change to the controls' encoding** or to the cost model's price table: both explicitly
  out of scope per the task description.
- **A larger campaign than five runs**: five is what the standing per-run ceiling makes an
  ordinary agent decision at ~`2.22` USD total, and what research recommended. Scaling up is the
  user's call, and Phase 5 names what five runs cannot settle rather than overclaiming.

## Decisions

- **No blocking `user_decision` for the campaign's spend.** `offload-policy.json`'s `ceiling_usd`
  is `5.00` PER RUN; each campaign run estimates and bills ~`0.4431` USD, so every run is the
  under-ceiling arm of `offload-authorization.md`'s ladder -- an ordinary agent decision, reported
  in the cycle's own summary. The aggregate (~`2.22` USD for five runs) is recorded here for
  transparency; the ceiling has exactly two sources (the policy file or `--offload-ceiling`), and
  no plan field is a third, so this plan neither raises nor assumes an aggregate authorization.
- **Phase 1's local solve is the explicit ask, not a fallback.** Recorded in the phase body so a
  later reader cannot read it as a silent fallback under the `cloud` default site.
- **All source-store edits land before the single redeploy**, including the domain-note paragraph
  that documents the new capture, so this plan carries exactly one redeploy phase and exactly one
  `__WHOLE_TREE__` claim.
- **Consuming-repository edits are committed in that repository with explicit single-file
  pathspecs.** They classify `OUT_OF_REPO` from this repository and are correctly dropped from its
  commits; no sanctioned cross-repo helper covers a non-source-store second repository, so the
  commit is made directly there, and never pushed.

## Rollback/Contingency

- **Phases 1, 2, 6** are ordinary file edits, each committed per green sub-step; revert the
  specific commit in the repository that owns it. Phase 1's one irreversible hazard is loss of the
  pre-extension `costs.tsv` row, recoverable from `git show 4ffc6b6:LogosAgentSystems/SF1/costs.tsv`.
- **Phase 3** is re-runnable: `deploy-headless.sh` regenerates the deployed tree from the source
  store, so a bad deploy is fixed by fixing the source store and redeploying, never by
  hand-patching `.claude/**`.
- **Phases 4 and 5** spend real money and cannot be rolled back. The only genuine hazard is a
  leaked server, which bills indefinitely: `bash .claude/scripts/solver-offload-reap.sh` after
  every run, and before abandoning the phase for any reason, is the mitigation. A partially
  completed campaign is not wasted -- every recorded run line stands, and Phase 5 can report a
  smaller-n spread with its own n named rather than discarding the measurements.
- **If the encoding moves again mid-plan** (a new commit to `Reach.lean`), the held-fixed-commit
  invariant is broken: pin every remaining measurement to the commit Phase 1 measured, and record
  the drift rather than silently mixing encodings.
