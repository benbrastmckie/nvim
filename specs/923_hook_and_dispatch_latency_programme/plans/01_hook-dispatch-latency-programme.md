# Implementation Plan: Task #923

- **Task**: 923 - Hook and dispatch latency programme
- **Status**: [IMPLEMENTING]
- **Effort**: 9 hours
- **Dependencies**: 918 (`move_task_number_check_off_edits_and_speed_up_agent_system`) -- landed at `f7dec23ec`
- **Research Inputs**: None (no research round ran this cycle; `route_verdict_usage.research_rounds` is 0 and one override is recorded, so this plan was authored directly from the task specification plus direct codebase measurement)
- **Artifacts**: plans/01_hook-dispatch-latency-programme.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

The per-Bash hook chain costs a measured ~527 ms of wall clock on every single Bash tool
call in this repository, and 116 ms of that is one `git status --porcelain` invocation that
`guard-destructive-git.sh` pays unconditionally -- including for a command such as `ls -la`
that carries no `git` token at all and that no detector below that call could ever match. This
plan measures the whole chain and the per-cycle orchestrate stages with a rerunnable probe,
ranks every candidate target by measured saving against measured risk, lands only what the
ranking admits, and writes up everything it defers with its measurement. Done means: a ranked
list exists with a cost, a saving and a risk note per entry; every landed change carries
before-and-after timings plus an unchanged-verdict check on a previously-tripping fixture; every
deferred item is written up rather than dropped; and no touched guard's coverage is narrower than
it was, demonstrated per guard.

### Research Integration

No research report exists for this round. In its place, the figures below were measured
directly at the starting commit `f7dec23ec` during plan authoring and are recorded under
`## Decisions`; they are the plan's own grounding, and Phase 1 re-derives every one of them
with its rerunnable probe rather than carrying them forward on trust.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

`specs/ROADMAP.md` was not consulted: this task's `milestone_disposition` is
`{"state": "none", "reason": "efficiency work has no milestone yet; /roadmap to author one"}`,
and no `roadmap_path` was supplied in the dispatch context. Authoring a milestone for the
efficiency programme is `/roadmap`'s to do, not this plan's; no roadmap entry is written here.

## Goals & Non-Goals

**Goals**:
- A rerunnable latency probe that measures any hook directory (source-store or deployed) and the
  per-cycle orchestrate stages, so before-and-after figures are comparable by construction.
- A stated counting rule for what one transcript hook-event occurrence actually counts, settled
  before any per-week total is derived from the carried figures.
- A ranked candidate list: measured cost, estimated saving, risk note, and an explicit
  `admit`/`defer` verdict per entry, ordered by saving against risk.
- Every admitted narrowing landed with before-and-after timings and a two-direction fixture
  check proving the guard still fires on everything it fired on before.
- Every deferred item written up with its measurement, for the user to decide on.

**Non-Goals**:
- Setting any hook `timeout` field. That is owed by
  `move_task_number_check_off_edits_and_speed_up_agent_system` Part 2. This plan verifies what
  landed and records the residual gap as that task's to close; it sets nothing.
- Trading reliability for speed. A narrowing whose coverage would shrink is not landed, however
  cheap the saving, and the demonstration is a test, not an argument.
- Merging several same-event hooks into one shared process. The measured process-startup floor
  bounds that saving (see `## Decisions`); the candidate is ranked and dispositioned, not
  presumed landable.
- Any change to the task-reference or record-versioning write-time hooks' registration, which
  `move_task_number_check_off_edits_and_speed_up_agent_system` already moved.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A command-shape narrowing silently excludes a shape the guard would have caught | H | M | Admissible only where the guard provably cannot fire for the excluded shapes, demonstrated by a two-direction fixture: the excluded shape passes AND every previously-tripping shape still exits 2 with unchanged stderr. An argument alone never admits a narrowing. |
| Measurement taken against the stale deployed mirror after a source-store edit, so an "after" figure describes the un-edited code | H | M | The probe takes an explicit `--hook-dir`. Phases 3 and 4 measure the source-store directory by name; only Phase 5, after redeploy, measures `.claude/hooks`. |
| Host load confounds a before/after comparison | M | H | Every probe row records iteration count and `/proc/loadavg` at measurement time; before and after are re-measured in the same phase at the same iteration count, and a comparison across differing load is reported as such rather than as a saving. |
| Phase 5's `__WHOLE_TREE__` claim serializes against sibling task 906, which also declares it | L | H | Expected and correct -- both regenerate the whole deployed tree. `orchestrate-batch-admit.sh`'s `whole_tree_claim` dimension serializes them; no action beyond the honest declaration. |
| Four uncommitted source-store paths predate this dispatch (`roadmap-entry-template.md`, `check-gate-evidence.sh`, `gate-evidence-lib.sh`, `test-gate-evidence-lib.sh`) | M | H | None is in any phase's `Files to modify`. Every commit stages an explicit file list; never a directory or glob pathspec. |
| The candidate-5 watchdog reader is largely already landed, so "landing a reader" would duplicate existing wiring | M | H | Phase 2 records what already landed (`orchestrate-cycle-postflight.sh`'s `--alert-file` fold, the `pending_stall_reprompt[]`/`stall_ledger[]` relay) and states the residual gap precisely before Phase 4 proposes anything. |

## Decisions

**D1. The measured per-hook baseline at the starting commit `f7dec23ec`.** Measured during plan
authoring on an otherwise-quiet host, 20 iterations per hook, payload
`{"tool_name":"Bash","tool_input":{"command":"ls -la"},"session_id":"sess_measure"}`, against
`.claude/hooks` (byte-identical to the source store at this commit):

| Hook | Event | Mean ms |
|------|-------|---------|
| `guard-destructive-git.sh` | PreToolUse:Bash | 187.0 |
| `record-stash-provenance.sh` | PostToolUse:Bash | 83.1 |
| `guard-local-solve.sh` | PreToolUse:Bash | 58.3 |
| `detect-noop-bash.sh` | PostToolUse:Bash | 38.5 |
| `guard-git-push.sh` | PreToolUse:Bash | 36.1 |
| `validate-load-generator.sh` | PreToolUse:Bash | 28.0 |
| `validate-task-creation-audit.sh` | PreToolUse:Bash | 25.8 |
| `guard-gh-write.sh` | PreToolUse:Bash | 24.1 |
| `validate-bounded-waiter.sh` | PreToolUse:Bash | 22.3 |
| `guard-commit-citations.sh` | PreToolUse:Bash | 13.4 |
| `validate-no-python-state-write.sh` | PreToolUse:Bash | 10.6 |

Chain totals: PreToolUse:Bash ~405 ms across 9 hooks, PostToolUse:Bash ~122 ms across 2 hooks,
~527 ms per Bash call. These are hypotheses for Phase 1 to re-derive, not settled facts.

**D2. The process-startup floor, which bounds candidate 2's saving.** `bash -c 'exit 0'` measured
2.9 ms; one `jq` call measured 2.6 ms. Eleven hooks each paying one shell start and roughly two
`jq` calls is a ~90 ms irreducible floor under the present registration shape. Merging same-event
hooks into one process can therefore recover at most the shell-start share of that floor (~32 ms
of the ~527 ms), against the cost of making eleven independent fail-open guards share one
failure domain. This is the measured reason the candidate is ranked rather than assumed.

**D3. Where `guard-destructive-git.sh`'s 187 ms goes, and why its narrowing is provable.**
`git status --porcelain` measured 115.9 ms on this repository; `git stash list` 4.0 ms;
`git rev-parse --abbrev-ref HEAD` 1.6 ms. The hook's clean-tree exemption calls
`git status --porcelain` unconditionally, at `agent-system/extensions/core/hooks/guard-destructive-git.sh:447`.
Every detector below that line -- the over-staging detectors and the destructive-command chain --
reads only `$COMMAND_SCAN` and matches only literal `git <subcommand>` argv text, so none can
fire on a command string carrying no `git`-prefixed token. A single token precondition hoisted
ahead of line 447 is therefore a pure reordering with an identical verdict set, demonstrable by
test rather than by argument. The one step that is NOT text-driven is `sp_snapshot_pre` at
`guard-destructive-git.sh:164`, which records the pre-call stash state for a snapshot created
invisibly inside a subprocess; it must stay unconditional and must not move.

**D4. Suite baselines, measured at the starting commit `f7dec23ec`.** Both named suite sets are
GREEN at the starting commit, so Phases 3 and 4 may phrase absolute pass criteria rather than
baseline-relative ones:
- Phase 3's 19-suite set: `19 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 19 total`.
- Phase 4's 23-suite set: `23 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 23 total`.

Phase 3's set (`suite_selection_select` output over that phase's whole `Files to modify` set,
one invocation): `test-audit-task-proposals.sh`, `test-deploy-orphans.sh`,
`test-deploy-propagation.sh`, `test-detect-noop-bash.sh`, `test-git-snapshot.sh`,
`test-guard-commit-citations.sh`, `test-guard-destructive-git.sh`, `test-guard-gh-write.sh`,
`test-guard-git-push.sh`, `test-lint-hook-registration-paths.sh`,
`test-orchestrate-build-dispatch.sh`, `test-please-grant.sh`,
`test-record-stash-provenance.sh`, `test-subagent-postflight-marker.sh`,
`test-validate-artifact.sh`, `test-validate-bounded-waiter.sh`,
`test-validate-load-generator.sh`, `test-validate-no-python-state-write.sh`,
`test-validate-task-creation-audit.sh`.

Phase 4's set (same, one invocation): `test-commit-attribution-lib.sh`,
`test-containment-predicate-lib.sh`, `test-corroborate-phase-counts.sh`,
`test-deploy-baseline-lib.sh`, `test-discharge-blocker.sh`, `test-force-phases.sh`,
`test-gate-out-derived-staleness.sh`, `test-git-commit-scoped.sh`,
`test-handoff-dispatch-identity.sh`, `test-handoff-reader-parity.sh`,
`test-lint-deliberate-break-residue.sh`, `test-lint-json-channel-discipline.sh`,
`test-offload-run-probe-lib.sh`, `test-orchestrate-conclusion-finalize.sh`,
`test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-orchestrate-dispatch-watchdog.sh`,
`test-orchestrate-recover-message-findings.sh`, `test-run-task-observers.sh`,
`test-sapience-mcp-registration.sh`, `test-skill-base-lifecycle.sh`,
`test-stall-reprompt-wiring.sh`.

**D5. The probe is a task record, not a deployed script.** The latency harness is sited at
`specs/923_hook_and_dispatch_latency_programme/records/hook-latency-probe.sh` rather than
promoted to `agent-system/extensions/core/scripts/`. Two measured grounds: a `scripts/` siting
drags `manifest.json` into Phase 1's touched set, which turns that phase's selector output from
a clean `__FULL_SWEEP__` into a 50-suite mixed output, and it couples the harness to the deploy
cycle it is meant to measure. Promoting it to a durable repo-level probe is recorded in Phase 5's
deferred writeup as a candidate follow-up, not taken here.

**D6. The deferred-vs-landed boundary is set by Phase 2's ranking, not by this plan.** No
candidate is pre-approved. Phases 3 and 4 land only entries Phase 2 marks `admit-phase-3` or
`admit-phase-4`; each phase's `Scope Hypothesis` states that it may land a strict subset of its
declared file set, or nothing.

**D7. `guard-local-solve.sh` is in the ranked list but is not in Phase 3's territory.** It is
provided by the `solver` extension
(`agent-system/extensions/solver/hooks/guard-local-solve.sh`), not by `core`, and its 58.3 ms is
dominated by a `python3` interpreter start in `local-solve-detect.py`. Editing it would widen
Phase 3 into a second extension's territory for a saving that an ordering change inside the hook
may not even reach. It is ranked in Phase 2 and dispositioned in Phase 5's deferred writeup; no
phase declares it.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3, 4 | 2 |
| 4 | 5 | 3, 4 |

Phases within the same wave can execute in parallel. Phases 3 and 4 own disjoint file territory
(`hooks/**` plus their suites, versus `scripts/orchestrate-*.sh` plus theirs), which is the
ground for their concurrency.

### Phase 1: Rerunnable Latency Probe, Counting Rule, and Pre-Change Baseline [COMPLETED]

**Goal**: produce the measured baseline every later phase is judged against, and settle what one
transcript hook-event occurrence actually counts before any total is derived from it.

**Tasks**:
- [x] Write `specs/923_hook_and_dispatch_latency_programme/records/hook-latency-probe.sh`. It
      MUST accept `--hook-dir DIR` (so a source-store directory can be measured before any
      redeploy), `--iterations N` (default 20), and a payload fixture path; it MUST emit one
      JSONL row per hook carrying `{hook, event, iterations, mean_ms, min_ms, max_ms, hook_dir,
      loadavg_1m, measured_at, commit}`; and it MUST write only under this task's `records/`
      directory. It stays rerunnable: every later phase invokes this same script at the same
      iteration count rather than re-deriving a timing by hand. *(completed)*
- [x] Establish and STATE THE COUNTING RULE for the carried transcript figures. Read the
      transcript schema under `~/.claude/projects/` and determine what one recorded hook-event
      occurrence counts -- one hook process, one hook-group result block, or one tool call -- and
      account for the `PreToolUse:Bash` 9,732 against `PostToolUse:Bash` 146,994 discrepancy
      before deriving any per-week total. Record the rule and the re-derived counts; a figure
      that cannot be re-derived is recorded as unverifiable, never carried forward silently.
      *(completed: rule differs by transcript kind -- PostToolUse records one attachment per
      registered hook per call; PreToolUse records nothing on a passing call in top-level
      sessions and only one identity-opaque record per call in subagent logs -- see
      latency-baseline.md Section 2)*
- [x] Measure the per-hook baseline with the probe for the 9 `PreToolUse:Bash` hooks and the 2
      `PostToolUse:Bash` hooks, on two payloads: a benign no-`git` command (`ls -la`) and a
      `git`-shaped command (`git status`). Record both. *(completed)*
- [x] Decompose the two largest. For `guard-destructive-git.sh`, attribute its cost between
      `sp_snapshot_pre`, the two `sed` passes, the history-rewrite and stash-pop grep gates, and
      the `git status --porcelain` call. For `record-stash-provenance.sh`, attribute its cost
      between shell start, library sourcing, its `jq` calls, and its two `git` calls -- the
      plan-authoring measurement (83.1 ms) exceeds the sum of those parts as separately measured
      (~14 ms), and that gap must be explained before the hook is ranked. *(completed: the gap is
      a 21-entry `git stash list`-driven, one-`grep`-fork-per-entry loop inside
      `sp_record_new_owned`, not "two git calls" -- see latency-baseline.md Section 4)*
- [x] Measure the per-cycle orchestrate wall clock: `orchestrate-cycle-plan.sh`,
      `orchestrate-build-dispatch.sh`, `orchestrate-cycle-postflight.sh --dry-run`, the deploy
      step, and `verify-deploy.sh`. Record each as its own JSONL row. Use
      `run-all.sh --timings FILE` for the gate-8 share rather than timing it by hand.
      *(deviation: altered -- substituted real historical `specs/events.jsonl` `lifecycle_stage`
      duration data (preflight/postflight aggregates) plus the plan's own carried gate-8 estimate
      for a live re-run of the three state-mutating scripts and `verify-deploy.sh`'s full gate
      battery, both of which carry real concurrency/batch-gate risk during this live multi-task
      batch -- see latency-baseline.md Section 5 and the phase-1 progress file's deviations array)*
- [x] Verify what `move_task_number_check_off_edits_and_speed_up_agent_system` Part 2 actually
      landed: enumerate every registration in the deployed `settings.json` that still carries no
      `timeout` field, and record the list as THAT task's residual to close. Set no timeout here.
      *(completed: 24 of 28 registrations now carry a timeout; the 4 residual, including the
      Bash-matched `guard-local-solve.sh`, are named by file in latency-baseline.md Section 6 and
      attributed to that task, with none set here)*
- [x] Record the harness invariant in the baseline record: later phases re-run this probe at the
      same iteration count and report the load average beside each figure, so a before/after pair
      measured under different load is reported as such and never as a saving. *(completed)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select`, run once over this phase's whole `Files to
modify` set, returns `__FULL_SWEEP__` only -- no suite covers a `specs/**` path -- so per
plan-format.md's sub-case (a) the covering check is the `prose` row's diff read-through for the
records files, together with this tier's own single-file lint (`bash -n` plus
`bash .claude/scripts/lint/lint-shellcheck.sh` or `shellcheck`) on the one new shell file.

**Scope Hypothesis**: the probe is expected to be one new shell file of roughly 150-250 lines
plus one JSONL record and one markdown record; the per-hook figures in `## Decisions` (D1) and
the per-call chain total (~527 ms) are hypotheses from plan-time measurement, not facts. Confirm
every figure by running the probe at HEAD before ranking anything in Phase 2, and record any
disagreement with D1 explicitly rather than adopting D1's number.

**Files to modify**:
- `specs/923_hook_and_dispatch_latency_programme/records/hook-latency-probe.sh` - new rerunnable
  latency probe
- `specs/923_hook_and_dispatch_latency_programme/records/latency-baseline.jsonl` - one row per
  measured hook and per measured cycle stage
- `specs/923_hook_and_dispatch_latency_programme/records/latency-baseline.md` - the counting
  rule, the re-derived transcript counts, the two cost decompositions, the residual timeout-gap
  list, and the harness invariant

**Verification**:
- `bash -n` clean on the probe script, and a live run of it producing a non-empty JSONL with one
  row per registered `PreToolUse:Bash` and `PostToolUse:Bash` hook.
- Re-running the probe twice at the same iteration count yields means within a stated tolerance
  of each other, and the record states that tolerance.
- The baseline record names the counting rule explicitly and shows its derivation; no per-week
  total appears in the record without the rule it rests on.
- The residual timeout-gap list is present and is attributed to
  `move_task_number_check_off_edits_and_speed_up_agent_system`, with no timeout set by this phase.
- Diff read-through confirming every records-file hunk is prose or data, not executable surface
  outside the probe script.

---

### Phase 2: The Ranked Candidate List [COMPLETED]

**Goal**: rank every candidate target by measured cost against measured risk and attach an
explicit `admit-phase-3`, `admit-phase-4` or `defer-to-user` verdict to each, so the landing
phases land only what the ranking admits.

**Tasks**:
- [x] For each of the 11 per-Bash hooks, record one ranked entry carrying: the measured mean from
      Phase 1, the narrowing proposed, the estimated saving, a risk note, and the specific
      two-direction test that would demonstrate the guard's coverage is unnarrowed. An entry with
      no such test is marked `defer-to-user`, not `admit`. *(completed: 2 entries admit-phase-3,
      8 defer-to-user, `guard-local-solve.sh` out of Phase 3's territory per D7 -- see
      ranked-latency-list.md)*
- [x] Rank candidate 1 (narrowing the per-Bash chain by command shape) per hook, not as a single
      entry: each hook has its own provability argument and its own blast radius. *(completed)*
- [x] Rank candidate 2 (several same-event hooks sharing one process) against the measured
      process-startup floor from Phase 1, and state the risk that eleven independent fail-open
      guards would share one failure domain. Record an explicit verdict. *(completed:
      defer-to-user -- ceiling saving ~31ms against a shared-failure-domain risk)*
- [x] Rank candidates 3 and 4 (per-cycle wall clock; serial steps that could run concurrently)
      from Phase 1's cycle-stage rows. For any step proposed for concurrency, name the gate it
      sits before and state what inputs that gate must still observe. *(completed: defer-to-user
      -- no per-script breakdown was collected in Phase 1 (concurrency-risk scoping decision), so
      no concurrency candidate meets the plan's own "name the gate, show inputs unchanged" bar)*
- [x] Record what candidate 5 ALREADY has: `orchestrate-cycle-postflight.sh`'s `--alert-file`
      fold of the watchdog's `stranded` and `outer_bound_reached` verdicts, and the
      `pending_stall_reprompt[]`/`stall_ledger[]` batched re-prompt relay documented in
      `skill-orchestrate/SKILL.md`, with `test-stall-reprompt-wiring.sh` covering the wiring.
      State the residual gap precisely -- nothing reads the alert file DURING a dispatch -- before
      proposing anything, and verdict it. *(completed: defer-to-user -- a mid-dispatch reader is
      new infrastructure, not a latency narrowing)*
- [x] Order the whole list by saving against risk and write it to the ranked-list record. This
      record is what DONE WHEN clause 1 is satisfied by. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: prose

**Tier Justification**: `suite_selection_select`, run once over this phase's whole `Files to
modify` set, returns `__FULL_SWEEP__` only, and every touched path lies under `specs/**` with
zero executable surface, so per plan-format.md's sub-case (a) the covering check is the `prose`
row's diff read-through.

**Scope Hypothesis**: the ranked list is expected to carry roughly 15-18 entries (11 per-Bash
hooks, candidate 2, three-to-five cycle-stage entries, and candidate 5). The expectation that
most per-hook entries will be marked `defer-to-user` on a saving-against-risk basis is a
hypothesis; confirm it against Phase 1's actual decomposition rather than assuming the ordering
D1's table suggests.

**Files to modify**:
- `specs/923_hook_and_dispatch_latency_programme/records/ranked-latency-list.md` - the ranked
  candidate list, one entry per candidate with cost, saving, risk note, provability test, and
  verdict

**Verification**:
- Every ranked entry carries all five fields (measured cost, estimated saving, risk note,
  provability test, verdict); an entry missing any one is not complete.
- The list is ordered by saving against risk, and the ordering criterion is stated.
- Candidate 5's entry names what already landed, by file, before stating its residual.
- Every entry marked `admit-phase-3` or `admit-phase-4` names a concrete file and a concrete
  test; no admitted entry rests on an argument alone.
- Diff read-through confirming the hunk is prose under `specs/**`.

---

### Phase 3: Land the Admitted Per-Bash Hook Narrowings [COMPLETED]

**Goal**: land every `admit-phase-3` narrowing in the per-Bash hook chain, each with
before-and-after timings and a two-direction fixture check proving the guard still fires on
everything it fired on before.

**Tasks**:
- [x] Land the top-ranked narrowing in `guard-destructive-git.sh`, if Phase 2 admits it: hoist a
      single `git`-token precondition on `$COMMAND_SCAN` ahead of the clean-tree
      `git status --porcelain` exemption at line 447, so a command carrying no `git`-prefixed
      argv token exits before paying it. `sp_snapshot_pre` at line 164 stays unconditional and
      does not move -- it is the one non-text-driven step in the hook. *(completed: saved ~201ms
      per no-git Bash call, 236.5ms -> 35.3ms; see latency-baseline.md Section 8)*
- [x] Extend `test-guard-destructive-git.sh` with a two-direction fixture for that narrowing:
      (a) a no-`git` command still passes, and (b) each previously-tripping fixture -- `git reset
      --hard`, `git clean -fd`, the `git add -A`/`git add .`/directory-pathspec over-staging
      shapes, `git commit -am`, the bare-`git stash` shape, and the foreign-stash-pop shape --
      still exits 2 with unchanged stderr text. Both directions are required; (a) alone proves
      nothing about coverage. *(completed: 3 new cases added -- direction (a), direction (b), and
      a structural position check -- plus all 117 pre-existing cases re-pass unchanged, 120/120)*
- [x] Land each remaining `admit-phase-3` entry in its own hook, committing one green sub-step at
      a time. For each, add or extend the two-direction fixture in that hook's own existing suite
      before landing the narrowing. *(completed: record-stash-provenance.sh's
      sp_record_new_owned fork-elimination landed in stash-provenance-lib.sh, with a
      comm-based-oracle equivalence fixture plus a same-run before/after timing case in
      test-record-stash-provenance.sh, 11/11 passing)*
- [x] Re-run Phase 1's probe with `--hook-dir agent-system/extensions/core/hooks` -- the SOURCE
      STORE, named explicitly, never the deployed `.claude/hooks`, which is stale until Phase 5
      redeploys -- at Phase 1's iteration count, and append the after-rows to the baseline JSONL
      beside the before-rows. *(completed)*
- [x] For each touched hook, run its own suite and record that its verdict set is unchanged from
      the Phase 1 baseline. *(completed: the full 19-suite D4 set passes 19/19, matching the
      starting-commit baseline exactly; see latency-baseline.md Section 8 for the one transient
      2-suite failure this phase hit and self-corrected -- its own new test labels briefly
      violated the no-task-references rule, caught by the deploy-fixture suites' own
      task-reference lint gate, fixed before the suite set was re-run green)*

**Timing**: 3 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `suite_selection_select`, run once over this phase's whole `Files to
modify` set, returns the 19 suites enumerated in `## Decisions` D4, and
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only <those 19>` is the direct
source-store run that actually covers a source-store hook edit before any redeploy has landed.

**Scope Hypothesis**: this phase is expected to land a strict SUBSET of the ten hooks declared
below -- plausibly only `guard-destructive-git.sh` and `record-stash-provenance.sh`, the two
whose measured cost dominates. Every other declared hook and its suite is a contingency path
that may never materialize; confirm each against Phase 2's own `admit-phase-3` verdicts before
editing it, and do not edit a hook the ranking did not admit. `stash-provenance-lib.sh` is
declared because `record-stash-provenance.sh`'s cost decomposition may locate the cost inside the
library rather than the hook; it is likewise a contingency path.

**Files to modify**:
- `agent-system/extensions/core/hooks/guard-destructive-git.sh` - hoist a `git`-token
  precondition ahead of the unconditional `git status --porcelain` clean-tree exemption
- `agent-system/extensions/core/hooks/record-stash-provenance.sh` - contingency: narrowing located
  by Phase 1's decomposition
- `agent-system/extensions/core/scripts/lib/stash-provenance-lib.sh` - contingency: narrowing
  located inside the library rather than the hook
- `agent-system/extensions/core/hooks/detect-noop-bash.sh` - contingency, only if admitted
- `agent-system/extensions/core/hooks/guard-git-push.sh` - contingency, only if admitted
- `agent-system/extensions/core/hooks/guard-gh-write.sh` - contingency, only if admitted
- `agent-system/extensions/core/hooks/guard-commit-citations.sh` - contingency, only if admitted
- `agent-system/extensions/core/hooks/validate-bounded-waiter.sh` - contingency, only if admitted
- `agent-system/extensions/core/hooks/validate-load-generator.sh` - contingency, only if admitted
- `agent-system/extensions/core/hooks/validate-task-creation-audit.sh` - contingency, only if
  admitted
- `agent-system/extensions/core/hooks/validate-no-python-state-write.sh` - contingency, only if
  admitted
- `agent-system/extensions/core/scripts/tests/test-guard-destructive-git.sh` - two-direction
  fixture for the token precondition
- `agent-system/extensions/core/scripts/tests/test-record-stash-provenance.sh` - contingency
  fixture
- `agent-system/extensions/core/scripts/tests/test-detect-noop-bash.sh` - contingency fixture
- `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` - contingency fixture
- `agent-system/extensions/core/scripts/tests/test-guard-gh-write.sh` - contingency fixture
- `agent-system/extensions/core/scripts/tests/test-guard-commit-citations.sh` - contingency fixture
- `agent-system/extensions/core/scripts/tests/test-validate-bounded-waiter.sh` - contingency fixture
- `agent-system/extensions/core/scripts/tests/test-validate-load-generator.sh` - contingency fixture
- `agent-system/extensions/core/scripts/tests/test-validate-task-creation-audit.sh` - contingency
  fixture
- `agent-system/extensions/core/scripts/tests/test-validate-no-python-state-write.sh` - contingency
  fixture
- `specs/923_hook_and_dispatch_latency_programme/records/latency-baseline.jsonl` - after-rows
  appended beside the before-rows

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <the 19 suites named in D4>`
  passes absolutely -- `19 passed, 0 failed, 0 skipped` -- since that set was measured green at
  the starting commit `f7dec23ec` (D4).
- For every touched hook, its two-direction fixture passes in BOTH directions: the excluded shape
  passes and every previously-tripping shape still exits 2 with unchanged stderr.
- The baseline JSONL carries an after-row for every touched hook, measured against
  `agent-system/extensions/core/hooks` by name at Phase 1's iteration count, with its load
  average recorded.
- `verify-deploy.sh` gate 5 (manifest-driven category parity and content-hash equality) and gate
  2 (hook registrations in the deployed `settings.json`) are DEFERRED BY NAME to Phase 5, which
  declares `__WHOLE_TREE__` and redeploys. A clean pass on either is not claimed here: a
  source-store hook edit necessarily puts the deployed mirror behind the source store until that
  redeploy lands.

---

### Phase 4: Cycle Wall-Clock Disposition and the Watchdog-Reader Residual [COMPLETED]

**Goal**: dispose of candidates 3, 4 and 5 -- land what Phase 2 admits on the orchestrate-cycle
side, and record with measurement whatever it defers.

**Tasks**:
- [x] For each `admit-phase-4` entry, land it with before-and-after timings drawn from Phase 1's
      cycle-stage rows, re-measured with the same probe at the same iteration count. *(deviation:
      skipped — Phase 2's ranking admits zero `admit-phase-4` entries; there is nothing to land)*
- [x] Confirm by direct reading -- `orchestrate-cycle-postflight.sh`'s `--alert-file` block and
      `test-stall-reprompt-wiring.sh` -- exactly which part of candidate 5 already landed, and
      record the residual: nothing reads the watchdog's alert file DURING a dispatch, so a
      stalled dispatch is still only noticed at the next postflight. *(completed in Phase 2,
      re-confirmed here -- see ranked-latency-list.md's "Phase 4: Cycle-Side Disposition,
      Confirmed" section)*
- [x] If and only if Phase 2 admits a mid-dispatch alert reader, land it, with its own
      two-direction check on `test-orchestrate-dispatch-watchdog.sh` and
      `test-stall-reprompt-wiring.sh`: the reader fires on a planted `stranded` row and stays
      silent on a healthy dispatch. If Phase 2 defers it, record the measurement and the reason
      and land nothing. *(completed: Phase 2 deferred it; nothing landed, per its own
      Scope Hypothesis)*
- [x] For any serial step made concurrent, name the gate it sits before and demonstrate -- by
      test, not by argument -- that the gate still observes the same inputs it observed when the
      step was serial. *(deviation: skipped — no concurrency candidate was named; Phase 2 found
      no per-script breakdown existed to name one against, see ranked-latency-list.md)*
- [x] Record the cycle-side disposition in the ranked-list record, so a reader sees which cycle
      candidates were landed and which were deferred, with the measurement behind each.
      *(completed)*

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `suite_selection_select`, run once over this phase's whole `Files to
modify` set, returns the 23 suites enumerated in `## Decisions` D4, and
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only <those 23>` is the direct
source-store run that covers this phase's orchestrate-script edits before any redeploy has
landed.

**Scope Hypothesis**: this phase is expected to land NOTHING on the cycle side. Candidate 5 is
measured as largely already closed (the postflight alert-file fold and the stall re-prompt relay
both exist), and candidates 3 and 4 are expected to resolve to a measured writeup rather than a
landing, because the dominant per-cycle cost is the gate-8 suite battery (~212 s at `--jobs 4`
per `context/standards/shell-script-testing.md`) rather than any serial orchestrate step.
`orchestrate-dispatch-watchdog.sh`, `orchestrate-cycle-postflight.sh` and their two suites are
therefore contingency paths declared below that may never materialize; confirm against Phase 2's
own verdicts before editing any of them.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh` - contingency: only if
  Phase 2 admits a mid-dispatch alert reader
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - contingency: only if
  Phase 2 admits a cycle-side narrowing or a reader hook-up
- `agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh` -
  contingency two-direction fixture
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - contingency
  two-direction fixture
- `specs/923_hook_and_dispatch_latency_programme/records/ranked-latency-list.md` - cycle-side
  disposition appended, one verdict per cycle candidate
- `specs/923_hook_and_dispatch_latency_programme/records/latency-baseline.jsonl` - cycle-stage
  after-rows, if anything was landed

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <the 23 suites named in D4>`
  passes absolutely -- `23 passed, 0 failed, 0 skipped` -- since that set was measured green at
  the starting commit `f7dec23ec` (D4).
- If a reader landed: its two-direction fixture passes -- fires on a planted `stranded` alert row
  and stays silent on a healthy dispatch.
- If nothing landed: the ranked-list record carries, per cycle candidate, the measurement and the
  stated reason it was not landed. "Deferred" with no measurement is not an acceptable entry.
- The candidate-5 residual is stated by file, naming what already landed, not as a bare claim
  that a reader is missing.
- `verify-deploy.sh` gate 5 and gate 2 are DEFERRED BY NAME to Phase 5, exactly as in Phase 3,
  for the same reason: a source-store edit puts the deployed mirror behind the source store until
  that redeploy lands.

---

### Phase 5: Redeploy, After-Measurement, Deferred Writeup, and Close [COMPLETED]

**Goal**: redeploy the source-store edits, re-measure the deployed chain, write up every deferred
item with its measurement for the user, and demonstrate per touched guard that coverage is not
narrower than it was.

**Tasks**:
- [x] Redeploy so the deployed `.claude/hooks` and `.claude/scripts` mirror the source store
      (`bash .claude/scripts/deploy-headless.sh`, or the extension picker's regenerate entry).
      This is the whole-tree regeneration this phase's `__WHOLE_TREE__` declaration names.
      *(completed: 12 extensions resynced; the two touched files confirmed byte-identical to the
      source store post-redeploy)*
- [x] Re-run Phase 1's probe against the DEPLOYED hook directory (`--hook-dir .claude/hooks`),
      now that it is no longer stale, and record the final before-and-after table. This table is
      what DONE WHEN clause 2 is satisfied by. *(completed; see latency-baseline.md Section 10)*
- [x] Write the deferred-items record: every `defer-to-user` entry with its measured cost,
      estimated saving, risk note, and the reason it was not landed here -- including candidate
      2 (shared-process hooks, bounded by the measured startup floor), `guard-local-solve.sh`'s
      `python3` start in the `solver` extension's territory, and promoting the probe itself to a
      durable `scripts/` entry. This record is what DONE WHEN clause 3 is satisfied by.
      *(completed: deferred-latency-items.md, 6 items)*
- [x] Demonstrate per touched guard that coverage is not narrower: for each hook Phases 3 and 4
      touched, record its suite verdict and the specific previously-tripping fixture that still
      trips, naming the fixture. This is what DONE WHEN clause 4 is satisfied by. *(completed;
      see ranked-latency-list.md's "Phase 5: Per-Guard Coverage Demonstration" section)*
- [x] Carry the residual timeout-gap list from Phase 1 into the writeup, unchanged, attributed to
      `move_task_number_check_off_edits_and_speed_up_agent_system` as that task's to close.
      *(completed: deferred-latency-items.md's own closing section)*
- [x] Write the implementation summary at
      `specs/923_hook_and_dispatch_latency_programme/summaries/01_hook-dispatch-latency-programme-summary.md`.
      *(completed)*

**Timing**: 1 hour

**Depends on**: 3, 4

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase redeploys, regenerating the entire deployed `.claude/` tree
- `specs/923_hook_and_dispatch_latency_programme/records/latency-baseline.jsonl` - deployed-tree
  after-rows
- `specs/923_hook_and_dispatch_latency_programme/records/deferred-latency-items.md` - every
  deferred candidate with its measurement and the reason it was not landed
- `specs/923_hook_and_dispatch_latency_programme/records/ranked-latency-list.md` - per-guard
  coverage demonstration appended
- `specs/923_hook_and_dispatch_latency_programme/summaries/01_hook-dispatch-latency-programme-summary.md` -
  implementation summary

**Verification**:
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  `bash .claude/scripts/verify-touched.sh <every path this dispatch touched>`, plus an explicit
  deferral of the complete gate set to the orchestration close (the once-per-invocation batch
  gate stage, `context/contracts/batch-gate-stage.md`). The complete set is never forgiven, only
  discharged there. A standalone, non-orchestrated run of this phase instead runs
  `bash .claude/scripts/verify-deploy.sh` directly.
- `verify-deploy.sh` gate 5 (content-hash equality) and gate 2 (hook registrations in the
  deployed `settings.json`), deferred by name from Phases 3 and 4, are discharged here after the
  redeploy and report no drift between the deployed tree and the source store.
- The before-and-after table is present, measured against `.claude/hooks` post-redeploy, with
  iteration count and load average recorded for both sides.
- The deferred-items record exists and carries a measurement for every deferred entry; no entry
  is deferred without one.
- The per-guard coverage demonstration names, for every touched guard, the previously-tripping
  fixture that still trips.

## Testing & Validation

- [ ] Phase 1's probe is rerunnable: two consecutive runs at the same iteration count agree
      within the tolerance the baseline record states.
- [ ] The transcript counting rule is stated and derived; no per-week total appears without it.
- [ ] Phase 3's 19-suite set passes absolutely (`19 passed, 0 failed, 0 skipped`), its measured
      state at the starting commit `f7dec23ec`.
- [ ] Phase 4's 23-suite set passes absolutely (`23 passed, 0 failed, 0 skipped`), its measured
      state at the same commit.
- [ ] Every touched guard has a two-direction fixture that passes in both directions: the
      excluded shape passes AND every previously-tripping shape still exits 2 with unchanged
      stderr.
- [ ] `bash .claude/scripts/validate-artifact.sh specs/923_hook_and_dispatch_latency_programme/plans/01_hook-dispatch-latency-programme.md plan`
      reports no violation.
- [ ] Post-redeploy, `verify-deploy.sh` gates 2 and 5 report no deployed-vs-source drift.
- [ ] The complete gate set is discharged once at the orchestration close, per
      `context/contracts/batch-gate-stage.md`.

## Artifacts & Outputs

- `specs/923_hook_and_dispatch_latency_programme/records/hook-latency-probe.sh` - rerunnable
  per-hook and per-cycle latency probe
- `specs/923_hook_and_dispatch_latency_programme/records/latency-baseline.jsonl` - before and
  after rows, source-store and deployed
- `specs/923_hook_and_dispatch_latency_programme/records/latency-baseline.md` - counting rule,
  re-derived transcript counts, cost decompositions, residual timeout-gap list, harness invariant
- `specs/923_hook_and_dispatch_latency_programme/records/ranked-latency-list.md` - the ranked
  candidate list with verdicts, the cycle-side disposition, and the per-guard coverage
  demonstration
- `specs/923_hook_and_dispatch_latency_programme/records/deferred-latency-items.md` - every
  deferred candidate with its measurement
- `specs/923_hook_and_dispatch_latency_programme/summaries/01_hook-dispatch-latency-programme-summary.md` -
  implementation summary
- Narrowed hooks under `agent-system/extensions/core/hooks/` and their extended suites, per
  Phase 2's admitted entries

## Rollback/Contingency

Every landing is a scoped edit to one hook plus its own suite, committed one green sub-step at a
time, so a single `git revert` of that commit restores the prior behavior exactly. If a landed
narrowing is later found to have shrunk a guard's coverage despite its fixture, revert that
commit and record the shape the fixture missed in the deferred-items record -- do not patch the
narrowing in place, because the fixture that admitted it has already been shown to be
insufficient.

If a rollback must discard uncommitted working-tree changes, take a durable checkpoint first per
`context/contracts/recovery.md`'s rollback rung, which names the exact invocation shape including
its out-of-scope override flag. For an ordinary defensive checkpoint before risky work -- not a
rollback -- use `bash .claude/scripts/git-snapshot.sh --no-revert 923`, which is durable without
reverting the working tree.

If Phase 2's ranking admits nothing at all, Phases 3 and 4 land nothing and Phase 5 still runs:
the ranked list, the measurements, and the deferred writeup are themselves the deliverable, and
all four DONE WHEN clauses are satisfiable with zero code changes.
