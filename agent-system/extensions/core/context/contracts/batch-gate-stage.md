# Batch Gate Stage (Move 4)

## Overview

The batch gate stage is Mechanism B of the batch-shared verify-deploy-gate design: a single,
once-per-invocation run of the complete `verify-deploy.sh` gate set, sited inside Move 4 of
`/orchestrate`'s four-move loop — after `exit_status` resolution, before consolidated-output
emission — rather than once inside every task's own final implement phase. Its companion,
Mechanism A, is `orchestrate-build-dispatch.sh`'s `## Batch Gate Deferral` section: the
dispatch-time directive that narrows a final implement phase's own in-dispatch obligation to a
scoped tier, deferring the complete gate set's discharge to this stage. See
`context/formats/plan-format.md`'s "Batch-aware deferral" subsection for the plan-level contract
Mechanism A implements, and `context/contracts/phase-closure.md`'s no-promotion-without-evidence
carve-out for how a deferred `full` declaration stays honest.

**Narrowing-invocation paths are resolved, not hardcoded.** Mechanism A's emitted directive names
two always-attempted narrowing invocations — `verify-touched.sh`, invoked with THIS phase's own
touched paths as explicit `PATH...` arguments (never with no arguments — see "Mechanism A does
not invoke `verify-touched.sh` with no arguments" below), and a scoped
`verify-deploy.sh --only-gate N[,M...] --skip-unchanged` — and the composer resolves each one
across the deploy/source-store boundary before interpolating it into the directive text: the
deployed mirror
(`.claude/scripts/verify-touched.sh`, `.claude/scripts/verify-deploy.sh`) is tried first, with the
agent-system source-store path (`agent-system/extensions/core/scripts/verify-touched.sh`,
`agent-system/extensions/core/scripts/verify-deploy.sh`) as the fallback for when the composer
runs inside the agent-system repository itself. A deploy-target repository never carries the
source-store path, so a directive that hardcoded it unconditionally named a path that could not
resolve there. If neither candidate exists, the directive degrades to stating the full gate set
as such rather than naming a dead path — see `orchestrate-build-dispatch.sh`'s
`batch_gate_deferral_flag` block for the resolution logic itself.

A THIRD narrowing form is resolved the same way, but from a repository-level declaration rather
than an existence-checked path pair: when the resolved project root declares one or more
`verification_scope.project_gates` entries (`context/standards/repo-level-declarations.md`'s
"The `verification_scope` Entry Schema" section), the directive names each well-formed entry —
its `name`, `command`, and `input_corpus` — as an additional scoped discharge for the consumer
repository's OWN project-specific gates (a Lean build, a typst sync check — anything outside the
deploy tree's own shell suites), resolved via `verification_scope_project_gates`, never
hardcoded into this agent system. Absent a declaration, no third form is named at all — never a
dead form naming a command nobody declared — and the directive's unconditional NO APPLICABLE
NARROWING FORM clause (`context/formats/plan-format.md`'s "Batch-aware deferral" subsection)
names the sanctioned discharge for a touched path none of the (two or three) forms reaches.

**Mechanism A does not invoke `verify-touched.sh` with no arguments.** `verify-touched.sh`'s own
undeclared default derivation is the union of the working tree plus everything committed since
its own determined base — under a multi-task batch on one shared tree, that is every sibling's
edits too, not this phase's, which is the measured mechanism behind a branch-wide suite-count
widening. The directive instead instructs appending THIS phase's own touched paths as explicit
arguments, which `verify-touched.sh` documents as overriding its default derivation entirely.

**The narrowing invocations are not flag-symmetric.** The `verify-deploy.sh --only-gate` form
carries `--skip-unchanged` as the sanctioned cheap probe for re-confirming an already-green
scoped tier; `verify-touched.sh` never does. `verify-touched.sh` does not parse
`--skip-unchanged` at all, and a narrowed, explicit-path run already bypasses the
`specs/.gate-lock` bracket, so it carries none of the mutex contention the cache fast path exists
to relieve.

Each confirmed finding this stage's shared run produces is attributed to the task(s) whose own
`modified_files` plausibly caused it. A finding attributable to no task is recorded as a
batch-level unattributed finding and stays blocking — never dropped, never pinned on one
arbitrary task. This is the stage's load-bearing acceptance claim: the shared run is not merely
cheaper than N per-task runs, it is also a MORE HONEST attribution than a per-task run under
concurrency, where every sibling's in-flight edits pollute every other sibling's own gate result.

## Suite-Level Narrowing Convergence (Gate 8)

Mechanism A's scoped `verify-deploy.sh --only-gate 8` directive selects GATES, not suites — it
still runs Gate 8's whole default shell-test battery, only skipping every OTHER gate. `verify-deploy.sh`
separately carries an opt-in, caller-supplied `--gate8-touched PATH[,PATH...]` input
(`context/standards/shell-script-testing.md`'s "Gate 8's own touched-paths narrowing" section) that
narrows Gate 8's OWN internal `run-all.sh` invocation to the covering suite(s) for the given
path(s). The two compose: a caller holding both a scoped gate selection and a touched-paths list
can reach a result genuinely narrower than "all of Gate 8," not just "only Gate 8 among the 29."

**This stage's own Move 4 run carries `--gate8-touched`, gated on the periodic full-sweep
cadence** (`scripts/lib/full-sweep-cadence-lib.sh`): Full-depth Capture (no `--skip-slow`) is the
one point in an `/orchestrate` run where every non-batch-gate snapshot has already deferred Gate
8 entirely; it establishes, once per invocation, that the default shell-test battery ran against
the fully-merged post-redeploy state of every task in the batch. That property holds regardless
of narrowing: `--gate8-touched` narrows WHICH SUITES Gate 8 runs, never whether Gate 8 runs at
all, and the narrowing applies only while the cadence's own staleness predicate
(`full_sweep_cadence_is_owed`) reports no full sweep owed or overdue. When one is owed, the
unnarrowed sweep is forced and the obligation is discharged. The data-availability property that
governs whether narrowing is USEFUL (as opposed to whether it is SAFE, which the cadence alone
governs) is corpus-dependent and MEASURABLY NARROWER than a bare "`specs/**` carries no row, so
it resolves OWED against the whole corpus" claim would suggest: `suite-selection-map.data` has 0
`specs/` rows but `suite-selection-noclass.data` has 4, and live measurement shows a specs-only
touched set resolving to 96 of 211 discovered suites (≈45%) — real, named suites, not the whole
unmapped-fallback set. A source-store batch narrows far more sharply still (measured live: this
task's own files select 16 of 211 discovered suites, a 92% narrowing). See `## Decisions Carried
as Contract` below for the full per-call-site ruling and `## Full-Sweep Cadence` for the
compensating mechanism's own contract.

**The cadence-due unnarrowed sweep runs the default battery, not every suite.** An unnarrowed
Gate 8 calls `run-all.sh` with no `--only`, and `run-all.sh` leaves out the suites rostered in
`tests/suite-on-demand.data` (`context/standards/shell-script-testing.md`'s "Suite runtime"
section). A rostered suite reaches this stage only through `--gate8-touched`, when a touched path
maps to it; the selection is passed whole and is never narrowed by the roster. Running every
suite is `verify-deploy.sh --include-slow`, an operator action this stage does not take.

**This is a DIFFERENT axis from "The Narrowed Tier" below.** The narrowed tier (see that section)
narrows by GATE selection — `--only-gate 10`, skipping every other gate including Gate 8 entirely
— never by Gate 8's own suite-level touched-paths input. A narrowed run therefore does not run
Gate 8 at all (gate 10 only), so the suite-level convergence question above does not even arise
for it; the two mechanisms are independent, and neither stands in for the other.

## Trigger

A no-op (exit 0, one explanatory line, no `batch_gate` key written to the multi-task state file)
unless at least one `implement`-phase dispatch occurred this invocation — read from
`.implement_agents`. This mirrors the "don't fire on every invocation regardless of relevance"
reasoning already recorded for the Inter-Cycle Redeploy Checkpoint
(`context/patterns/batch-orchestration-guardrails.md`) — a research-only or plan-only invocation
never touches source-store files the gate would have anything new to say about.

**`.implement_agents` gates WHETHER the stage runs at all; a separate predicate decides WHAT it
runs.** Once the stage is triggered, a second, independent predicate — the batch's own union of
`.invocation_modified_files[]` across every entry, tested against the deploy tree
(`agent-system/**`, `.claude/**`) via the existing `scopes_overlap()` predicate
(`scripts/lib/file-scope-overlap.sh`) — decides `scope: "full"` versus `scope: "narrowed"`. See
"The Narrowed Tier" below for the full mechanics. **Inconclusive-input rule**: an absent, empty,
or unresolvable union (the overlap library not found or failing to source) never buys a narrowed
run — `scope` stays `"full"`, mirroring `update-task-status.sh`'s own deploy-check block's
inconclusive-passes-through posture for the identical reason (never read silence as "safe to
skip").

**Single-task invariance.** Mechanism A's `## Batch Gate Deferral` directive carries no
task-count gate: `orchestrate-cycle-plan.sh`'s `build_args` composition appends
`--batch-gate-deferral` for every `implement`-phase dispatch, unconditionally — a batch of ONE
defers to this stage exactly like a genuine multi-task batch. This is made SAFE by the mechanical
half that accompanies it: a **batch-gate-pending marker**
(`specs/.orchestration/batch-gate-pending-<session_id>.json`, written by
`orchestrate-cycle-plan.sh` whenever this session's final `.implement_agents` map is non-empty —
never gated on task count either — and removed by this script at its own discharge point, see
"Owed-Sweep Discharge" above for the sibling mechanism this mirrors). **The marker is removed
identically whether this run's own `scope` is `"full"` or `"narrowed"`** — a narrowed run owes
nothing to a full battery that will never run for THIS invocation (see "The Narrowed Tier"
below), and leaving the marker in place regardless would wedge every unfiltered
`verify-deploy.sh`/`run-all.sh` invocation (DEFERRED, per the entry guards below) for up to
`BATCH_GATE_MARKER_STALE_SEC` over an obligation this invocation already correctly deferred, not
skipped. The marker's own path
convention, shape, and staleness window (`BATCH_GATE_MARKER_STALE_SEC`, default 3600s) are owned
by `scripts/lib/batch-gate-marker-lib.sh`, the single source of truth every producer/discharger/
consumer sources rather than re-deriving. The entry guards this marker's existence feeds (a
nested unfiltered `verify-deploy.sh`/`run-all.sh` invocation mechanically refusing itself while a
non-stale marker is pending) are the consumer half of this same mechanism — see their own
contract note below. The non-negotiable invariant from `context/formats/plan-format.md`'s `##
Verification Tiers` section — the complete gate set runs, once, before the batch's tasks are
done — is preserved by Mechanism A/B together across every invocation shape, including a batch of
one. A task's own final phase never runs the complete set inline; that obligation belongs to this
stage alone, for every invocation shape.

**Settled scope: no separate non-orchestrated implementation path.** Every `implement`-phase
dispatch for every task type routes through `skill-orchestrate`'s Move loop (confirmed by a
repository-wide scan for an implementation-agent name outside `skill-orchestrate`'s own dispatch
and `command-route-agent.sh`'s call sites: the only other hit is a documentation pointer in
`skills/skill-git-workflow/SKILL.md`, not a dispatch site). There is therefore no separate
non-orchestrated implementation path that owes its own inline battery. The one residual case is
an orchestration that never reaches Move 4 at all (a stop verdict, a crash, an operator
interrupt) — that case is owned by the open-obligation mechanism documented under "Open Close
Obligations" below, not by this invariance paragraph. Re-verification trigger: a new skill or
command that dispatches an implementation agent outside this Move loop re-opens this question.

**Entry guards (the consumer half, Phase 5).** `verify-deploy.sh` and `run-all.sh` each carry an
entry guard at their own top level: when a non-stale batch-gate-pending marker exists for ANY
session, this invocation is not itself nested (`VERIFY_DEPLOY_WAS_NESTED_AT_ENTRY` /
`RUN_ALL_WAS_NESTED_AT_ENTRY`) and not a guest (`GATE_MUTEX_HELD`), and the invocation is
unfiltered (no `--only-gate`/`--gate8-touched` for `verify-deploy.sh`; no `--only`/`--class`/
`--tag`/`--cost-class` for `run-all.sh`), the guard refuses before any gate/suite runs, printing a
DEFERRED line naming the marker's session and age, and exits with a RESERVED status (never 0,
never 1, never 2 — documented in each script's own exit-code header). A scoped invocation is
never refused by this guard, whether or not a marker exists; a nested/guest invocation is
byte-identical to before this guard existed. `orchestrate-batch-gate.sh` itself passes the
guard's documented override flag, since the discharger must never refuse itself.

## The Narrowed Tier

**Predicate.** Immediately after the Trigger condition fires (at least one `implement`-phase
dispatch this invocation) and before `closing_gate_cmd` is resolved, this stage computes the
batch's own union of `.invocation_modified_files[]` across every entry and tests it against the
deploy tree (`agent-system/**`, `.claude/**`) via `scopes_overlap()`
(`scripts/lib/file-scope-overlap.sh`, the same symmetric directory-prefix overlap predicate
`update-task-status.sh`'s own deploy-check block applies per task, reused here rather than
re-derived): a non-empty overlap result means `scope: "full"` (today's behavior, byte-for-byte);
an empty result means `scope: "narrowed"`. An absent, empty, or unresolvable union (the library
not found, or failing to source) never buys a narrowed run — `scope` stays `"full"`, mirroring
that same deploy-check block's inconclusive-passes-through posture.

**Gate selection.** Under `scope: "narrowed"`, both the Capture and the Confirm call pass
`--only-gate "$BATCH_GATE_NARROWED_ONLY_GATES"` (default `10`, env-overridable) instead of the
full battery. Derivation: `scripts/gate-registry.data`'s gate 10 declares `input_corpus`
`specs/state.json,specs/TODO.md` and is the only lifecycle-reachable `validate-state.sh --deep`
caller (no per-task postflight runs it) — the one gate whose declared corpus actually matches a
specs-only batch's own edits. **Re-verification trigger**: a new or changed `input_corpus` row in
`gate-registry.data` that matches a non-deploy-tree path should be folded into the default gate
selection.

**A declared `closing_gate` command never narrows.** `verification_scope.closing_gate`
(see "Evidence Base" below) names an arbitrary, repository-specific CLI with no notion of
`--only-gate` at all — applying it there would be a caller error, not a cost reduction. `scope`
is forced back to `"full"` whenever a `closing_gate` command is declared, independent of what
the deploy-tree predicate above decided; the narrowed tier applies only to the
`verify-deploy.sh`-default path.

**Never presented as a full-battery pass.** The `batch_gate` record carries `scope` (`"full"` |
`"narrowed"`) and `narrowed_reason` (a short string under `narrowed`, `null` under `full`), so no
downstream consumer can read a narrowed run as having covered the complete gate set. See
"Owed-Sweep Discharge" and "Open Close Obligations" below for the two discharge mechanisms this
additionally gates, and "Decisions Carried as Contract" for the rejected alternatives
(`--skip-unchanged`, `--gate8-touched`, and a bare total no-op).

### Gate 10 Is Now Reachable in a Deploy Consumer

Gate 10 (`validate-state.sh --deep`), the default narrowed-tier selection above, used to carry an
unconditional `[ ! -d "$TARGET/agent-system/extensions" ]` SKIP in its own `gate10_run()` body,
inherited from the gates-3-4/6-7/9 source-store-only precedent. That precedent never applied
here: gates 3-4/6-7/9 validate `agent-system/extensions` content, which only the source-store
repository has, while gate 10 validates `specs/state.json`, which every deploy consumer also
has. The SKIP branch has been removed (and `gate-registry.data` row 10's `requires_source_store`
flipped `true` -> `false`), so a deploy consumer running the narrowed tier's default selection
now gets a real `[PASS]`/`[FAIL]` verdict instead of `cannot attest: every gate selected by
--only-gate 10 skipped -- 0 check(s) ran` — the failure mode that previously left every owed row
from a specs-only batch in a consumer permanently undischarged (`gate_exit_code -eq 0` never
held, so the Owed-Sweep Discharge predicate below never fired there). `orchestrate-batch-gate.sh`
itself needed no change: its narrowing predicate and its `--only-gate 10` default were always
correct, only ever pointed at a gate that refused to run.

### Gate 29's Class Remains a Known, Recorded Limit

Gate 29 (`lint-test-root-resolution.sh`) still carries, and will continue to carry, an
unconditional source-store-only SKIP in a deploy consumer: it must scan
`agent-system/extensions/` directly to detect an unconditional fixed-depth
`cd ../../.. && pwd` walk, and nothing short of shipping the source tree into the consumer would
change that. This is recorded here as a deliberate, permanent limit, not pursued as a fix.

The suite-level class Gate 29 was once (incorrectly) thought to cover is closed by a separate,
newly-added mechanism instead: `lint-source-store-suite-roster.sh`, wired as gate 31. The two
detection models are NOT the same thing sharing a label -- they are genuinely distinct, and
conflating them was itself a real mis-attribution this repository's own history already made
once (two suites were originally attributed to Gate 29's class and found, on closer
measurement, to already use the sanctioned `common_test_resolve_subject` helper correctly, which
Gate 29 could never have flagged). Gate 29 detects the ABSENCE of the sanctioned helper (a
suite not yet migrated); gate 31 detects a suite that already uses the sanctioned helper in
literal `"source-store"` mode without a corresponding `run-all.sh` roster entry (a suite that
fails unconditionally in a consumer despite being correctly written). Gate 31 is deliberately
built consumer-reachable, resolving both its scan corpus and its roster source deploy-tree-first
with a source-store fallback, because both of its own inputs -- a suite's resolution mode, and
`run-all.sh`'s roster -- are deployed artifacts, unlike Gate 29's and Gate 27's
(`lint-subject-resolution-declaration.sh`) hardcoded or fixed-depth source-store-only
resolution.

## Evidence Base

The stage's evidence is `scripts/orchestrate-batch-gate.sh`'s own two-capture pipeline, built
entirely from `scripts/lib/deploy-baseline-lib.sh`'s existing functions (no new attribution logic
was added). **What the stage actually runs is the repository's own declared closing gate,
defaulting to `verify-deploy.sh`**: when the resolved project root declares
`verification_scope.closing_gate` (`scripts/lib/verification-scope-lib.sh`'s
`verification_scope_closing_gate`), both the Capture and the Confirm snapshots below invoke that
command instead, through `_bg_closing_gate_snapshot` — a thin wrapper that filters the declared
command's own `^FINDING `-prefixed output into the exact shape `deploy_findings_snapshot` already
produces, so the Confirm/Attribute pipeline downstream needs no change at all. Absent a
declaration, behavior is byte-for-byte today's `verify-deploy.sh`-only path. See
`context/standards/repo-level-declarations.md`'s "Decisions Settled" section for the field's own
resolution, including the one deliberate exception to that declaration surface's fail-open
posture: a declared-but-unusable command (nonzero exit, no parseable `FINDING ` line) becomes a
loud, attributed-nowhere batch-level finding, never a silent clean pass.

1. **Capture**: `deploy_findings_snapshot` at full depth (no `--skip-slow`) against the resolved
   project root — or the declared `closing_gate` command, when one exists — exactly once. Under
   `scope: "narrowed"` (see "The Narrowed Tier" above), the `verify-deploy.sh`-default path
   additionally carries `--only-gate "$BATCH_GATE_NARROWED_ONLY_GATES"`; a declared
   `closing_gate` command never carries it, since `scope` is forced back to `"full"` whenever one
   is declared.
2. **Confirm**: a second fresh snapshot, intersected with the first via
   `deploy_baseline_confirm_new_findings` — a candidate finding that does not reproduce on this
   re-run is dropped as flaky (ambient-load-sensitive), never treated as a real regression. This
   mirrors the Inter-Cycle Redeploy Checkpoint's own load-sensitivity rationale: running the full
   gate set once already adds enough ambient load to flake a load-sensitive suite, so a single
   capture cannot be trusted to tell flaky from real.

**Internal wall-clock bound.** Both the Capture and the Confirm snapshot (whichever source —
`verify-deploy.sh`-default or a declared `closing_gate` command) are wrapped in `timeout
"$BATCH_GATE_BATTERY_TIMEOUT_SEC" ...` (default `1800`s, env-overridable; derived from this
stage's own observed two-pass battery running past 28 minutes against roughly 210 suite files).
The bound is internal to `orchestrate-batch-gate.sh` itself because this stage's own Move 4
launch is fire-and-forget and never awaited by any caller (see "Detachment Mechanics" below) —
there is no caller-side wait to bound instead. On expiry (`timeout`'s exit 124), the stage
synthesizes an identifier-free `FINDING gate0 [CLOSE-BATTERY-TIMEOUT] ...` line naming the bound
— carrying no task identifier, so it lands in the unattributed set and stays blocking, modelled
on `_bg_closing_gate_snapshot`'s own `[CLOSING-GATE-UNUSABLE]` pattern. This synthesized line's
own text is deliberately IDENTICAL regardless of which call (Capture or Confirm) produced it: the
Confirm step above intersects by exact line match, so a persistently runaway battery must
reproduce the same line on both calls to be confirmed rather than silently dropped as flaky.
3. **Attribute**: for every task this invocation's own `invocation_modified_files` map names
   (`scripts/orchestrate-cycle-postflight.sh`'s invocation-scoped, never-reset accumulator — see
   that script's own header comment for why `cycle_modified_files`, which the redeploy checkpoint
   resets every cycle, could not be reused here), `deploy_baseline_self_attributable_findings`
   narrows the confirmed set to the lines that positively name an identifier matching that task's
   own files. A line claimed by no task's attribution is the batch-level unattributed set —
   computed as the plain set complement against the union of every task's own attributed lines,
   deliberately NOT via `deploy_baseline_unattributable_findings`'s own narrowing filter: that
   function's documented fail-safe never prints an identifier-free line at all (it fail-safes
   toward leaving such a line blocking BY OMISSION from its own narrowed set), which is the wrong
   shape for a function whose JOB is to positively enumerate the unattributed set, including
   identifier-free lines.

## Owed-Sweep Discharge

This stage's once-per-invocation complete, unnarrowed `verify-deploy.sh` run is the ONLY event
that discharges a task's own OWED-NOT-PAID fallback obligation
(`scripts/verify-touched.sh` / `scripts/lib/unmapped-fallback-lib.sh`'s durable
`records/full-sweep-owed.jsonl` row per owed path, written when a touched-path run resolves a
path to neither a real suite nor an explicit map/class row). Owed is never forgiven: a row is
appended once and never deleted, and the only mutation ever applied to an existing row is this
stage's own discharge stamp.

**Discharge fires only when this run was clean AND unnarrowed.** Immediately after
`gate_exit_code` is settled (the same value the confirmed-findings summary line above reports),
and before this script's own `batch_gate` JSON is built: for every task number in
`.task_numbers`, resolve that task's directory (the same `find specs -maxdepth 1 -type d -name
"${padded}_*"` glob `scripts/git-snapshot.sh`/`scripts/task-lock.sh` already use elsewhere) and,
if its `records/full-sweep-owed.jsonl` exists and carries at least one row with `discharged_ts ==
null`, stamp every such row with the current timestamp **if and only if** `gate_exit_code -eq 0`
AND this invocation is not `--dry-run` AND `scope == "full"` (see "The Narrowed Tier" above). A
failing run (any nonzero `gate_exit_code`, including the sentinel case), a `--dry-run`
invocation, or a clean NARROWED run discharges NOTHING — every open row stays exactly as it was,
and is rostered into `batch_gate.owed_open_roster` instead so it is still visible in the
consolidated output. **A narrowed run's own clean verdict says nothing about the complete gate
set**: gate 10 alone passing does not mean the other 20-odd gates would have too, so the owed
obligation is deferred to the next batch that does touch the deploy tree — never forgiven, exactly
the same acceptance stated for a failing or dry-run close.

**Carried in the `batch_gate` record**: `owed_discharged_count` (rows stamped this run, 0 when
nothing was due or the run was not clean/was dry-run), `owed_open_count` (rows still open after
this run, across every iterated task), and `owed_open_roster` (an array of `{task, path}`
objects for every row still open) — read by
`context/patterns/orchestrate-batch-results-template.md`'s Batch Gate Stage Result section to
render an undischarged owed record in the consolidated output rather than leaving it visible only
in each task's own `records/` directory.

**Why this lives here, not in a dedicated discharge script**: this stage already iterates
`.task_numbers` once for finding attribution (see "Evidence Base" above) and is the ONE place a
"this run was clean" verdict exists at all; a separate discharge pass would need to re-derive or
duplicate that verdict rather than reading it directly off `gate_exit_code`.

## Full-Sweep Cadence

`scripts/lib/full-sweep-cadence-lib.sh` is the compensating mechanism `--gate8-touched`'s
adoption above depends on: a WHOLE-TREE, session-independent ledger
(`specs/.orchestration/full-sweep-cadence.jsonl`) answering "how long since Gate 8's own
suite-level signal last ran unnarrowed for this repository" — a question with no natural
per-task or per-session owner, unlike the per-path `records/full-sweep-owed.jsonl` sibling above.

**The ledger shape**, deliberately modelled on `full-sweep-owed.jsonl`'s own convention: one JSON
object per line, `{"recorded_ts": "<ISO8601>", "discharged_ts": null|"<ISO8601>", "scope":
"narrowed", "session_id": "..."}`. Append-only; the only mutation ever applied to an existing row
is the discharge stamp.

**The bound**: `FULL_SWEEP_CADENCE_MAX_AGE_SEC`, default `86400` (24 hours), env-overridable, in
the same style as `BATCH_GATE_BATTERY_TIMEOUT_SEC` above. An `/orchestrate` invocation happens
multiple times a day in ordinary use, and Gate 8's own suite-level signal is the batch's one
unconditional full-coverage check; 24 hours bounds how stale that signal is allowed to get before
a narrowed close is refused, without forcing every single batch to pay full depth.

**What records an obligation**: a close where the suite-level signal was narrowed in EITHER
way — `scope: "narrowed"` (Gate 8 skipped entirely) or `--gate8-touched` applied (Gate 8 ran, but
its own internal suite sweep was narrowed) — records an open row, REGARDLESS of `gate_exit_code`.
A RED narrowed close still did not establish the full suite signal, so it still owes the debt; "a
dirty result is never followed by a narrowed re-check that could cache or select its way past the
finding" is what makes recording unconditional on cleanliness, not just on scope.

**What discharges an obligation**: ONLY a clean (`gate_exit_code -eq 0`) close that is BOTH
`scope: "full"` AND did NOT apply `--gate8-touched` narrowing — the one case that actually ran
the complete, unnarrowed Gate 8 suite sweep. Never on a red close, never on `--dry-run` — same
posture as the owed-sweep discharge above: a failing or skipped run proves nothing about the
obligation, and `--dry-run` mutates nothing by contract.

**The staleness predicate** (`full_sweep_cadence_is_owed`) reads the OLDEST open row's own age
against the bound, not a count of open rows: a repository that narrowed ten times in the last
hour is exactly as owed as one that narrowed once, the moment either's oldest open obligation
crosses the bound. FAIL-SAFE TOWARD OWED: a missing ledger file, a malformed line, or any
internal error all resolve to "owed" — a repository that has never recorded any cadence state has
correspondingly never proven a full sweep ran recently either.

**Carried in the `batch_gate` record**: `full_sweep_cadence_recorded` (whether this close logged
a new obligation), `full_sweep_cadence_discharged_count` (obligations stamped this run),
`full_sweep_cadence_owed` (the staleness predicate's own verdict, read at the START of this
close, before this close's own record/discharge action), and `gate8_touched_narrowed` (whether
THIS close's own Capture applied the narrowing) — read by
`context/patterns/orchestrate-batch-results-template.md`'s OWED SWEEP line, which appends an
OVERDUE annotation only when `full_sweep_cadence_owed` is `true`.

## Invocation Cost Instrumentation

`scripts/lib/deploy-baseline-lib.sh`'s `deploy_findings_census_record`, called internally from
`deploy_findings_snapshot` around every `verify-deploy.sh` invocation it wraps, is the standing,
mechanical answer to "how many times does the shell battery run, at what depth, in one
`/orchestrate` invocation" — a question no pre-existing probe (`measure-gate-costs.sh`,
`suite-cost-hints.txt`, `run-all.sh --timings`) could answer, because each measures wall clock
per suite or per gate, never a battery-entry count.

**The row schema** (one line per entry, appended to
`specs/.orchestration/census/{session_id}.jsonl`): `ts`, `site` (the calling script and line, or
an explicit `batch-gate:Capture`/`batch-gate:Confirm` override for a call dispatched through an
`export -f` + `bash -c` child shell, where `${BASH_SOURCE[1]}` cannot see the real caller),
`depth` (`full` / `skip-slow` / `only-gate:<list>`), `gate_selection`, `wall_ms`, `pid`, `ppid`,
`spawn_delta`, `loadavg`, `session_id`.

**`spawn_delta` is SYSTEM-WIDE, never this one invocation's own attributable spawn count** —
sampled from `/proc/stat`'s `processes` counter either side of the invocation, which counts every
fork on the whole host during that window, including concurrent, unrelated activity. Read it as a
cost-shape signal (fork/exec churn vs. CPU saturation), never as "this invocation spawned N
processes."

**Reader**: `scripts/report-battery-census.sh` aggregates one or more census files into entries
total, entries per site, per-entry depth and wall clock, aggregate battery-seconds, and the
spawn-delta range — the invocation census this stage's own evidence base and the Full-Sweep
Cadence above both depend on for a measured (not projected) cost picture.

## Red-Close Per-Task Record

A red close (nonzero `gate_exit_code`) writes a durable, append-only, attributed record to every
implicated task's own `records/close-battery-red.jsonl` — a deliberate SIBLING of
`records/full-sweep-owed.jsonl`'s own shape, not a divergent copy. Sited immediately after the
Attribute step (see "Evidence Base" above), which already holds each task's attributed finding
set, so no new attribution logic is added for this.

**Schema** (one JSON object per line):
```
{"recorded_ts": "<ISO8601>", "discharged_ts": null, "session_id": "...",
 "gate_exit_code": N, "findings": ["...", "..."]}
```
Same `recorded_ts` / `discharged_ts`-null-until-paid convention as the owed-sweep row; plus
`session_id` (this invocation's session), `gate_exit_code` (the settled nonzero verdict), and
`findings` (that task's own attributed subset of `confirmed_findings`).

**Write gate**: for every task number in `.task_numbers` whose own entry in `attributed_json`
(the Attribute step's output) is non-empty, append one row to that task's
`records/close-battery-red.jsonl` **if and only if** `gate_exit_code -ne 0` AND this invocation
is not `--dry-run`. A clean close or a `--dry-run` invocation writes nothing. A task implicated
only through the batch-level `unattributed` set (never claimed by any task's own
`modified_files`) gets no row — this record is for the attributed-cause case only.

**Idempotent per session, not per path**: unlike the owed-sweep row (keyed on an open row for
the same `path`), this row's identity is "this session's close against this task" — a re-run of
the SAME session's close does not append a second open row for a task that already carries one,
mirroring `unmapped-fallback-lib.sh`'s own open-row-exists no-op but keyed on `session_id`
instead of `path`.

**Discharge rule**: append-only; never deleted. The only mutation ever applied to an existing row
is a later clean close's discharge stamp (`discharged_ts`) — see "Open Close Obligations" for the
discharge mechanics once that section exists, mirroring the owed-sweep discharge above.

**Carried in the `batch_gate` record**: `close_red_recorded_count` (rows newly written this run)
and `close_red_roster` (an array of `{task, path, finding_count}` objects for every row written
this run) — read by `context/patterns/orchestrate-batch-results-template.md`'s Batch Gate Stage
Result section to render the per-task roster and its operator remedy in the consolidated output.

**Operator remedy**: re-run the named scoped check (`scripts/verify-touched.sh` or
`scripts/verify-deploy.sh --only-gate N[,M...]`) for that task's own files, fix what it finds,
then re-run the close so a clean result discharges the row.

**Rejected alternative**: holding every implicated task's completion open pending a green close,
rejected because it couples one task's completion to unrelated siblings' files under
concurrency — the attribution hazard the shared-capture design above already argues against.
This record's own write gate binds nothing to task status by itself; see
`scripts/orchestrate-close-status-bind.sh`'s own contract for the status-binding mechanism that
reads this record.

## Open Close Obligations

An orchestration that dispatches at least one `implement` phase and then ends WITHOUT this stage
ever running (a stop verdict, a crash, an operator interrupt) leaves the complete-gate-set
obligation its own batch-gate-pending marker represents undischarged. This section covers what
that invocation leaves behind, who reports it, who discharges it, and why removal is the
discharger's job alone.

**What is left behind**: the marker `orchestrate-cycle-plan.sh` writes at
`specs/.orchestration/batch-gate-pending-<session_id>.json` (see "Single-task invariance" above)
stays on disk, undischarged, past that session's death. Once it crosses
`BATCH_GATE_MARKER_STALE_SEC` (default 3600s), every consumer's own staleness check
(`batch_gate_marker_is_pending`, `scripts/lib/batch-gate-marker-lib.sh`) treats it as abandoned
rather than live — it still blocks nothing by itself (a stale marker's own entry guards already
ignore it, per "Entry guards" above), but it is also not yet DISCHARGED: no clean battery has
run to pay what it owed, and (if that session's own implicated tasks reached a red close before
dying) their own `records/close-battery-red.jsonl` rows stay open too.

**Who reports it**: `orchestrate-cycle-plan.sh`, at the SAME siting it already sources
`batch-gate-marker-lib.sh` and writes this session's own marker (the invocation's own start,
before this session's own Move loop runs). `scripts/lib/batch-gate-marker-lib.sh`'s
`batch_gate_marker_roster` function returns every marker found under the repository (any
session), each row carrying its own computed `stale` boolean on the exact same comparison
`batch_gate_marker_is_pending` uses — the two can never disagree. `orchestrate-cycle-plan.sh`
filters that roster to `stale == true` and records it into the multi-task state file under a
`close_battery_obligations` key, so the consolidated-output renderer
(`context/patterns/orchestrate-batch-results-template.md`) can show an operator what is
outstanding even before this invocation's own Move 4 runs. This recording is read-only: it never
removes or mutates a marker, and it runs even under `--dry-run` (a read of ambient repository
state, not a mutation of this cycle's own work).

**Who discharges it, and why removal is the discharger's job alone**:
`scripts/orchestrate-batch-gate.sh`, at its own Move 4 siting, on EXACTLY the same clean-AND-full
condition the Owed-Sweep Discharge above already uses (`gate_exit_code -eq 0` AND not
`--dry-run` AND `scope == "full"`). The reasoning is identical: this invocation's own
just-completed run is a COMPLETE, unnarrowed battery against the whole tree only when `scope ==
"full"`, so when it is ALSO clean it covers whatever ANY stale foreign marker was still owed, and
whatever open `close-battery-red.jsonl` row any implicated task (this invocation's own, or one
named by a stale marker's own declared `task_numbers`) still carries. Both are stamped/removed
together, reported in one line alongside the owed-sweep line above. A red, `--dry-run`, or clean
NARROWED close discharges NOTHING here — a narrowed run's own clean verdict (gate 10 alone)
proves nothing about whatever a STALE FOREIGN marker's own complete battery still owed, exactly
the same acceptance "The Narrowed Tier" and "Owed-Sweep Discharge" above both already state.

Removal of a STALE FOREIGN marker (this section) is deliberately confined to this ONE discharge
point, never to a reader: a reader (`orchestrate-cycle-plan.sh`'s own reporting pass above, or
any future consumer) that also deleted a stale marker it merely observed would race a legitimate
concurrent writer still finishing its own cycle. Only the script that just ran the complete
battery the marker represents is entitled to say it was paid. A NON-stale marker is NEVER removed
here either — a live sibling session still owns it, and this stage's own clean run says nothing
about whether that OTHER session's implicated work is itself clean. **This is distinct from THIS
invocation's own marker**, which this script's own tail removes unconditionally on every
non-`--dry-run` path, scope notwithstanding — see "Single-task invariance" above for why a
narrowed run owes nothing to a full battery that will never run for it, which is a different
question from whether it may discharge a FOREIGN session's own still-outstanding obligation
(answer: only on a clean full run, same as any other task's).

**Carried in the `batch_gate` record**: `close_obligations_found_count` (stale markers found
this run, before discharge), `close_obligations_markers_discharged_count` (stale markers actually
removed this run — 0 on a red or `--dry-run` close), and
`close_obligations_red_rows_discharged_count` (open `close-battery-red.jsonl` rows stamped this
run, across this invocation's own tasks and every stale marker's own declared task numbers
together). These three fields are THIS invocation's own fresh computation and discharge, driven
by `batch_gate.close_obligations_*` and rendered by
`context/patterns/orchestrate-batch-results-template.md`'s existing "Open close obligations"
sub-result. They are a different field from, and must never be conflated with, the
`close_battery_obligations` key on `mt_state_file` itself (written separately by
`orchestrate-cycle-plan.sh` at this invocation's own startup, before this stage ever runs) — that
startup-scan roster is what was already owed BEFORE this invocation's own battery ran, and is
rendered by that same template's separate "Open close obligations — startup scan" sub-result, not
by the sub-result driven by the three fields named at the start of this paragraph.

**Concurrency: two detached batteries queue instead of overlapping.** Because this stage's own
battery launches fire-and-forget (see "Detachment Mechanics" above) and Move 4 itself never
blocks on it, nothing else in the loop throttles two sibling sessions' batteries away from
overlapping over one tree — this stage must provide that throttle itself.
`scripts/orchestrate-batch-gate.sh` brackets its own Capture/Confirm battery — never the
Attribute/Red-Close/Owed-Sweep/Open-Close-Obligations steps around it — with
`scripts/task-lock.sh gate-acquire "$session_id" 3600` / `gate-release "$token"`, the same
repo-scoped `specs/.gate-lock` mutex `verify-deploy.sh`'s and `tests/run-all.sh`'s own Gate 8
brackets already use. `GATE_MUTEX_HELD=1` is exported while held so those two scripts' own
brackets run as guests with no nested acquire (both already check this flag) if the battery they
run happens to invoke either directly; it is unset again immediately after release, strictly
before the Attribute step and the tail status-bind call in step 3 above. Acquire-budget
exhaustion fails OPEN, inherited unchanged: the battery still runs unserialized, with a loud
warning naming the holder — this stage never refuses to run over lock contention.

Two alternatives were considered and rejected in favor of this mutex:
- **Skip a second detached launch when a non-stale foreign marker exists.** Rejected: the
  skipping session would forfeit its own attribution, its own red-close records, and its own
  owed-sweep discharge entirely — a coverage loss this stage's own objective does not trade away.
- **Wait on the foreign marker directly.** Rejected: two sessions each holding their own live
  marker would each see the other's as foreign and non-stale, and each would wait on the
  other — a mutual deadlock with no `written_at` tie-break this stage should have to carry.

## Decisions Carried as Contract

- **A task can be reported `[COMPLETED]` and later demoted.** Status binding happens inside the
  detached battery's own tail (step 3 above), at whatever wall-clock moment that is — which may
  be after the consolidated report has already been emitted, and may be after the orchestrating
  session has ended. A task rendered `[COMPLETED]` under the pending branch of the consolidated
  output is therefore provisional; `specs/state.json` (and the `TODO.md` it generates) is the
  authoritative source from that point forward, never the already-emitted report text. See
  `context/patterns/orchestrate-batch-results-template.md`'s pending-branch prose for the
  operator-facing half of this same statement.
- **`.return-meta-multi-<session_id>.json` stays write-once.** It is written exactly once, at the
  end of Move 4, by exactly one writer. When the detached battery has not written `batch_gate`
  back by that single write, the field is simply absent — never backfilled by a second writer,
  because no second writer against that filename pattern exists anywhere in this codebase. The
  still-owed signal is carried by the marker roster instead, which already models an obligation
  outliving its session.
- **A cleanly-completed detached battery appears in no later roster, by design.** Removing its
  own marker on a clean close means it is never surfaced by a future invocation's startup scan —
  correct, because a clean close has nothing left to report. Its consequential output instead
  reaches an operator through three durable channels: the implicated task's own
  `records/close-battery-red.jsonl`, the `[COMPLETED]`-to-`[PARTIAL]` demotion in
  `specs/state.json` / `TODO.md`, and the battery's own log at
  `specs/.orchestration/.batch-gate-<session_id>.log`. The startup-scan roster surfaces only the
  still-owed case — a battery that crashed or is still running when its marker crosses
  `BATCH_GATE_MARKER_STALE_SEC`.
- **`--skip-unchanged` is adjudicated PER CALL SITE, affirmatively, on structural grounds.** The
  shared `deploy_findings_snapshot` function (`scripts/lib/deploy-baseline-lib.sh`) exports an
  `--allow-skip-unchanged` sentinel (stripped before the passthrough array is built, never
  forwarded to `verify-deploy.sh`) that is the ONLY way a literal `--skip-unchanged` can reach
  the invoked script from this function; absent it, the flag is filtered with a loud stderr
  warning, byte-identical to this function's behavior before the sentinel existed. This stage's
  own Capture and Confirm calls DO pass the sentinel, unconditionally, because the hazard the
  filter exists to prevent — a cache skip landing on one side of a before/after redeploy
  comparison and not the other — cannot arise here: Capture and Confirm are two absolute
  snapshots of ONE unchanged, already-deployed tree, combined by
  `deploy_baseline_confirm_new_findings`'s `comm -12` INTERSECTION (a flake filter, keep what
  reproduced) rather than a `comm -13` DIFFERENCE across a deploy boundary, so both halves of
  that pair would cache identically. The five pre/post callers — `command-gate-out.sh`'s rc==6
  handler and `orchestrate-cycle-plan.sh`'s own pre/post redeploy snapshots — keep the filter
  UNCONDITIONALLY, and the reason is equally structural rather than residual: a genuine redeploy
  boundary sits between each of THEIR two snapshots, so a cache hit landing on one side only IS
  the correctness hole the filter exists to prevent. This is the row the record that first raised
  this adjudication asked to have stated affirmatively, so it is never re-proposed on scope
  grounds again.
- **`--gate8-touched` is adopted at this call site, gated on the periodic full-sweep cadence.**
  See "Suite-Level Narrowing Convergence (Gate 8)" above for the mechanism and
  `## Full-Sweep Cadence` below for the compensating cadence's own contract. The data-availability
  concern (a specs-only batch's touched paths resolving OWED against the whole unmapped-fallback
  set) governs USEFULNESS, not safety, and does not block adoption — the narrowed tier (a
  GATE-selection narrowing, never a suite-selection one) remains the better fit for that corpus
  shape and is unaffected by this axis.

### Per-Call-Site Ruling Table

`scripts/lib/deploy-baseline-lib.sh`'s `deploy_findings_snapshot` has SEVEN call sites in the
codebase — five pre/post callers (`command-gate-out.sh:235/258`,
`orchestrate-cycle-plan.sh:1078/1146/1222`) plus this stage's own Capture and Confirm — not six:
the earlier six-count conflated the library's exported FUNCTION count with its call-site count.
All FIVE of the pre/post callers pass `--skip-slow`; this stage's own Capture/Confirm pair is the
one depth exception (full, no `--skip-slow`). The table below covers every call site, with its
required depth, its cache (`--skip-unchanged`) eligibility, and the evidence grounding each row.
A row preserving the pre-existing unconditional-filter behavior cites the property that
justifies it, never retains it by default. Call sites are named by script, stage/function, and
line number together, so the table does not silently rot on a future edit that shifts line
numbers alone.

| Call site | Required depth | Cache (`--skip-unchanged`) eligible | Evidence |
|---|---|---|---|
| `command-gate-out.sh:235` (Inter-Cycle Redeploy Checkpoint, pre-redeploy snapshot) | `--skip-slow` | No | A genuine `deploy-headless.sh` redeploy sits between this snapshot and its own post-redeploy pair at `:258`; a cache skip on one side only hides a redeploy-introduced finding. |
| `command-gate-out.sh:258` (Inter-Cycle Redeploy Checkpoint, post-redeploy snapshot) | `--skip-slow` | No | Pairs with `:235` above across the same redeploy boundary; same structural reason. This pair is the non-`/orchestrate` postflight path (a single command's own gate-out), so it is never charged against an `/orchestrate` run's own battery-invocation census. |
| `orchestrate-cycle-plan.sh:1078` (Inter-Cycle Redeploy Checkpoint, pre-redeploy snapshot) | `--skip-slow` | No | Same redeploy-boundary reasoning as `command-gate-out.sh:235`, for the `/orchestrate` multi-task checkpoint's own pre-redeploy half. |
| `orchestrate-cycle-plan.sh:1146` (Inter-Cycle Redeploy Checkpoint, post-redeploy snapshot) | `--skip-slow` | No | Pairs with `:1078` across the redeploy boundary. |
| `orchestrate-cycle-plan.sh:1222` (Inter-Cycle Redeploy Checkpoint, confirmation re-run) | `--skip-slow` | No | A fresh re-run taken to drop load-sensitive flakes from the candidate set computed from `:1078`/`:1146`; still sits on the post-redeploy side of the same boundary. |
| `orchestrate-batch-gate.sh` Capture (this stage) | Full (no `--skip-slow`) | Yes, via `--allow-skip-unchanged --skip-unchanged`, gated on the cadence (`full_sweep_cadence_is_owed`) for `--gate8-touched`'s own suite-level narrowing — the cache flags themselves are unconditional | Two absolute snapshots of one static, already-deployed tree, combined by `comm -12` intersection (flake filter), never a before/after redeploy comparison — the asymmetric-cache-skip hazard cannot arise. |
| `orchestrate-batch-gate.sh` Confirm (this stage) | Full (no `--skip-slow`); drops to the UNNARROWED Gate 8 suite set whenever Capture's own narrowed run found a candidate finding | Yes, via `--allow-skip-unchanged --skip-unchanged`, unconditional | Same structural grounds as Capture. The narrowed-to-unnarrowed drop on a dirty Capture result is a separate, additional safeguard: it ensures the confirm/drop verdict is never itself a product of the same narrowing that might be hiding a real break. |

- **A bare total no-op (skip the stage entirely on a non-deploy-tree-touching batch) is
  rejected.** `gate-registry.data`'s gate 10 is the only lifecycle-reachable
  `validate-state.sh --deep` caller — the one gate whose declared `input_corpus` actually matches
  a specs-only batch's own edits. A total no-op would drop that one gate for exactly the batches
  it was meant to make cheap. The narrowed tier (`--only-gate 10`) is adopted instead of a bare
  no-op for this reason.

## Finding Severity: `FINDING ` vs. `WARN-FINDING `

The evidence pipeline's `deploy_findings_snapshot` (`scripts/lib/deploy-baseline-lib.sh`) filters
`verify-deploy.sh --findings` output with `grep '^FINDING '`, so only BLOCKING findings ever
reach this stage's capture/confirm/attribute pipeline. A gate's deliberately non-escalating
notice — gate16's `routing_hard`/`routing_agents_hard` absence guard, and gate8's all-expected
branch, both emitted via `warn_advisory()` rather than `fail()`/`warn()` — begins with the
literal token `WARN-FINDING ` instead, which that same `grep '^FINDING '` filter does not match.
Such a notice is therefore invisible to this stage's evidence base by construction: it never
becomes a batch-level unattributed finding, never blocks the batch. gate16 itself keeps running
unconditionally and reports `pass` in the ordinary case (both retired keys are fully migrated
away, so no manifest declares either any more) — the `warn_advisory()` channel exists for the
regression case, a manifest declaring either key again, not for an ongoing migration. An
ordinary `warn()` call (e.g. gate20's per-file budget-ceiling check) still emits a plain
`FINDING ` line and is still tracked by this stage like any other finding, attributed or not —
only a notice that is both non-blocking AND
perpetually-unattributable (no task's `modified_files` could ever plausibly have caused it)
needs the `WARN-FINDING ` treatment. See `verify-deploy.sh`'s own `warn()`/`warn_advisory()`
header comments for the full rationale.

**A third `WARN-FINDING ` site: gate8's contention-detected annotation.** `gate8_run()` times its
own `specs/.gate-lock` acquire wait and samples the entry 1-minute load average; when either
measured signal clears a declared, env-overridable threshold, it emits a `[CONTENTION]` stderr
note and — in `--findings` mode — a `WARN-FINDING gate8 [CONTENTION] ...` line, written directly
to the findings list rather than via an actual `warn_advisory()` call (that function also
increments `CHECKS` and forces `GATE_DIRTY_LIST`, side effects this annotation must never cause
independent of the gate's real verdict). This is annotation only, never a reclassification: the
contention signal is additive evidence that a FAIL or a slow PASS may have been influenced by
ambient contention rather than a genuine break, and it changes nothing about `fail()`/`warn()`
call sites, `CHECKS`, `FAILURES`, exit status, or the `^FINDING ` stream itself — a genuinely
failing suite still FAILs, with its ordinary `FINDING ` line, whether or not the contention tag
is also set alongside it.

## Single-Capture Distinction

`context/patterns/batch-orchestration-guardrails.md` records a REJECTED design that shared one
Gate-8 capture across the Inter-Cycle Redeploy Checkpoint's own pre/post pair, because roughly 41
of 73 Gate-8 suites resolve the DEPLOYED copy of their subject-under-test in preference to the
source-store copy — a pre-redeploy capture and a post-redeploy capture are therefore provably not
interchangeable there. This stage's sharing is safe on a different axis: it shares one capture
across sibling TASKS inside ONE already-deployed tree, after each has already committed its own
work — it never straddles a deploy boundary. The two designs differ on exactly that axis; this
stage does not re-trigger the rejection. `scripts/orchestrate-batch-gate.sh`'s own header states
this distinction again, at the point a future reader is most likely to be editing it.

## The Executable Stage Body

Executed verbatim inside Move 4, at the siting documented in `skills/skill-orchestrate/SKILL.md`'s
own Move 4 section (after `exit_status` resolution, before consolidated-output emission) — see
that file for the exact fire-and-forget launch. In outline:

1. Resolve `mt_state_file` (already in scope at this point in Move 4 — the same file Move 1 seeded
   and every cycle's postflight has been accumulating into).
2. Launch `scripts/orchestrate-batch-gate.sh --session "$session_id" --state-file "$mt_state_file"`
   fire-and-forget: a plain foreground Bash call's `nohup ... &`, with its output captured by a
   direct file redirect (`>"$bg_log" 2>&1`) on the same launch line — never a `tail -N` pipe,
   which also substitutes `tail`'s own exit status for the launcher's (see
   `context/patterns/bounded-build-waiter.md`'s Rule 1 for why) — and the pid captured to
   `specs/.orchestration/.batch-gate-pid-${session_id}` for operator diagnostics only, with no
   wait of any kind following it — see "Detachment Mechanics" below for the full contract this
   launch form must satisfy. The script's own durable side effect — a `batch_gate` key added to
   `mt_state_file` — is read back, whenever it actually lands (which may be after the
   consolidated output below has already rendered, and may be after this orchestrating session
   has ended), by the consolidated-output renderer
   (`context/patterns/orchestrate-batch-results-template.md`'s three-way batch-gate result
   section) and by the final `.return-meta-multi-${session_id}.json` write
   (`context/formats/return-metadata-file.md`).
3. The script's own tail, after it writes `batch_gate` and before it removes its own pending
   marker, invokes `scripts/orchestrate-close-status-bind.sh --session "$session_id" --state-file
   "$mt_state_file"` itself — guarded so a nonzero exit there can never strand the marker. This
   call reads the `batch_gate.close_red_roster` the write just produced and binds it to the
   attributed task's own status; see "Red-Close Per-Task Record" below and that script's own
   header for the full contract. There is no separate Move 4 step for this call: relocating it
   into the detached script's own tail is what keeps the completed-to-partial demotion working
   under detachment at all — a separate post-gate Move 4 step would read an absent `batch_gate`
   key under the fire-and-forget launch above and never run again.
4. This stage writes a durable, attributed, per-task record under an implicated task's own
   `records/close-battery-red.jsonl` on a red close (see "Red-Close Per-Task Record" below), but
   no task's own `state.json` entry, status, or completion verdict is touched BY THIS STAGE
   ITSELF. A `batch_gate` finding — attributed or unattributed — is rendered as a BATCH-level
   result, informational to the user. Binding a red close's verdict to an attributed task's own
   completion status is a separate, sibling mechanism (`scripts/orchestrate-close-status-bind.sh`,
   invoked from this script's own tail per step 3 above) — this stage's own contract stays limited
   to capture, confirm, attribute, and record; it never mutates `state.json` directly.

## Detachment Mechanics

The battery launched in step 2 above must survive this orchestrating session's own exit, so the
launch form carries contractual weight, not merely a shell-idiom preference:

- **The launch MUST be a plain foreground Bash call's `nohup ... &`.** A plain backgrounded
  child process is reparented away from the harness's own process tree within about a second,
  which is what lets it survive the orchestrating session's own exit.
- **The launch MUST capture output with a direct file redirect, never a `tail -N` pipe.** The
  redirect (`>"$bg_log" 2>&1`) sits on the same `nohup ... &` line, so the battery's own stdout/
  stderr is never lost regardless of when a caller later reads `$bg_log`.
- **The launch MUST NOT be issued via `Bash(run_in_background: true)`.** A harness-tracked
  background task's whole process tree is killed on `TaskStop` — using that mode here would kill
  the battery the moment this session ends, defeating the entire point of detaching it.
- **The watchdog reap boundary.** Move 4's dispatch-watchdog reap targets only
  `specs/.orchestration/.watchdog-pid-${session_id}` and MUST NOT be extended to cover
  `specs/.orchestration/.batch-gate-pid-${session_id}` — that pidfile exists for operator
  diagnostics only and is never a reap target.
- **Concurrency.** See "Open Close Obligations" below for how two detached batteries are kept
  from overlapping, since this fire-and-forget launch itself never blocks Move 4.
- **Internal wall-clock bound, not a caller-side wait.** Because this launch is fire-and-forget
  and Move 4 never awaits it, there is no caller-side wait this stage could bound instead — the
  `BATCH_GATE_BATTERY_TIMEOUT_SEC` bound on each Capture/Confirm snapshot (see "Evidence Base"
  above) is internal to `orchestrate-batch-gate.sh` itself for exactly this reason. A caller-side
  bounded wait (e.g. the 540-second `kill -0` idiom `skill-orchestrate`'s own dispatch wait uses
  elsewhere) is the wrong shape here, since there is no synchronous wait to attach it to.

## Coexistence Boundary With the Conclusion Stage

This stage and Move 5's Conclusion stage (`context/contracts/conclusion-stage.md`) are disjoint
mechanisms sharing one trigger seam — both fire once per invocation, late in the loop, and
neither subsumes the other:

- This stage fires inside Move 4, strictly BEFORE Move 4's own consolidated-output emission and
  therefore strictly before Move 5 begins at all. The Conclusion stage fires strictly AFTER Move
  4's full finalization sequence has completed.
- This stage's evidence base is a fresh `verify-deploy.sh` capture; the Conclusion stage's
  evidence base is the aggregated per-task `issues.jsonl` logs. The two evidence sources do not
  overlap, and this stage's findings are never fed into the Conclusion stage's three-channel
  classification (fix-now / agent-system change / follow-up task) — a `batch_gate` finding is
  rendered in its own batch-attributed result section, never reclassified into one of the
  Conclusion stage's channels.
- Neither stage gates the other: the Conclusion stage's per-channel `AskUserQuestion` approvals
  have no bearing on whether this stage ran or what it found, and this stage never blocks Move 4
  from reaching Move 5.

**The alternative considered and rejected**: folding this stage's logic into Move 5's Conclusion
body (e.g. treating an unattributed finding as a fourth Conclusion channel). Rejected because the
Conclusion stage's entire design is gated, per-channel, user-approved action on CLASSIFIED
issue-log entries — a verify-deploy finding is not an issue-log entry and classifying it into one
of three unrelated channels would strain that design's own exactly-one-channel rule for no
benefit. This stage's job is strictly narrower (run once, attribute, record, render) and ends
before Move 5 begins, by design.

## Mechanism A's Dispatch-Time Siting

Mechanism A's `## Batch Gate Deferral` section is emitted immediately after `## Description` in
the composed dispatch file, ahead of the entire `## Artifact Round` / `## Plan` / `## Continuation`
/ `## Phase Mission` group. The reason is readability order, not mechanism: a dispatched agent
reads a composed dispatch file top-down, and the plan body (typically the single largest section
in the file) together with the phase mission both describe the WORK; the directive constrains HOW
that work's own verification step is run. An agent that reaches the plan and the phase mission
before reaching the constraint on their verification can — and, in the motivating incident, did —
start the phase's full verification run before ever reading the directive that would have scoped
it. Siting the directive ahead of the sections it constrains removes that ordering hazard
structurally, rather than relying on a careful top-to-bottom read to happen to reach it in time.

Emission remains confined to `implement`-phase dispatches via an explicit guard conjunction
(`[ "$phase" = "implement" ] && [ "$batch_gate_deferral_flag" = "true" ]`), independent of where
in the composer's output stream the section is written. The heading string,
`## Batch Gate Deferral`, is unchanged by this siting decision.

The directive's own CONSUMPTION scoping, by contrast, is no longer final-phase-only: the composer
scans `$plan_path` for every phase section declaring `**Verification Tier**: full`, regardless of
that phase's own status marker, and the rendered directive names the complete set of qualifying
phases (e.g. "Phases 2, 4 of the plan declare…"), not only the plan's literal final phase. The
previous final-phase-only scoping left any intermediate `full` phase with NO deferral coverage at
all — a dispatch scoped into such a phase read the directive, saw it name only the final phase,
and reasonably concluded it did not apply, then ran (and risked abandoning) an unscoped aggregator
sweep for a phase the directive was never written to reach. See `context/formats/plan-format.md`'s
"Batch-aware deferral" subsection for the full override contract this widened scan now satisfies.

**Two alternatives were considered and rejected**:

- **Restating the directive inside `## Phase Mission`.** Rejected because `## Phase Mission` is
  emitted only for hard mode's per-phase dispatch (gated on `--phase-number` being set) — it does
  not exist in the ordinary, non-hard-mode dispatch shape, which is exactly the shape the
  motivating incident occurred under. A restatement there could not have reached the dispatch that
  actually needed it.
- **Making the verification aggregator itself batch-aware** (having `verify-deploy.sh`, or a
  dispatch-side wrapper, detect an active multi-task batch and auto-narrow or refuse). This is the
  only alternative that would survive a reader who never reads the dispatch file's directive
  section at all, and so is the most robust in principle — but it requires a reliable,
  identity-scoped signal that a batch is currently live, and the nearest such signal (an
  `.orchestrator-multi-state-*.json` file's mere presence) has no cleanup path and so cannot be
  trusted as evidence of liveness without risking a false-positive narrowing on a genuinely
  standalone run. Rejected as not buildable fail-open today; left for a future record if a
  reliable liveness signal is designed.
