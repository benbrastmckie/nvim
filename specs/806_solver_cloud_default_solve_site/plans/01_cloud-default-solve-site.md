# Implementation Plan: Cloud as the Default Solving Site

- **Task**: 806 - Make the cloud the default solving site, with local solving asked for explicitly
- **Status**: [IMPLEMENTING]
- **Effort**: 9.5 hours (sum of the seven phase timings below)
- **Dependencies**: None binding. The transport task ("Make an offloaded solve replay locally
  instead of re-solving") is `status: completed` in `specs/state.json` — re-verified at plan
  time, see Premise Re-Validation below.
- **Research Inputs**: `specs/806_solver_cloud_default_solve_site/reports/01_cloud-default-solve-site.md`
- **Artifacts**: plans/01_cloud-default-solve-site.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: `724cf9142e4d3fc0912dfcc4dfc3a56f3dd7a03b`

## Overview

The solver extension's standing policy expresses what an offload run may cost and which machine
to rent, but says nothing about WHERE solving happens — so the dispatch block built from it tells
an agent only that a rented machine *can* run the build. This plan adds a `default_solve_site`
field with an independently-failing reader, rewrites the `solver_cloud_context` render as three
branches (unresolved / cloud mandate / explicitly-asked-for local), threads a new `--solve-local`
per-invocation flag through the full six-site chain, and records the ruling in
`offload-authorization.md`. Done when a command-line `--solve-local` reaches the dispatch block,
a cloud-site policy renders a mandate rather than a permission, an absent or malformed site field
leaves the block byte-identical to today, and the whole tree redeploys with the gate set green.

### Research Integration

The research report settles four questions this plan is built on, all machine-checked there:

1. **The stated dependency is discharged.** `ceiling_usd` is already back to `5.00` and the
   replay gate (`solver-offload-run.sh`'s `verify` step, with
   `test-solver-offload-replay-gate.sh` as its negative control) exists. The mandate can be
   written as a mandate.
2. **`--offload-ceiling` is dead from the command line.** `parse-command-args.sh` has no parse
   arm and exports no `OFFLOAD_CEILING_FLAG`, so the `{OFFLOAD_CEILING_FLAG}` placeholders have
   no populated source, and the unrecognized text leaks into `FOCUS_PROMPT`. The precedent this
   task was told to copy does not work; Phase 1 fixes it at the same site the new flag needs.
3. **`--local-solve` is unusable; `--solve-local` is safe.** `parse-command-args.sh` matches
   `--local` with an unanchored regex shared across every command.
4. **A Gate 20 per-file collision is certain, not speculative.** Both doc surfaces sit within
   ~160 B of their ceilings; the additions do not fit. Phase 4 exists for this.

Research Decisions D1-D6 are adopted unchanged and are not re-argued here; where a phase turns
on one it is named inline.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context; no roadmap consultation
was performed and no roadmap phases are included.

## Premise Re-Validation (Carried-Figure Discipline)

The dispatch flagged the description's `WHAT THE SURFACES SAY TODAY` paragraph for
re-derivation. Every claim in it was re-checked live at the starting commit above, independently
of the research report. Results, stated explicitly even where unchanged:

| Carried claim | Re-derived verdict at `724cf9142` |
|---|---|
| `offload-policy.json` expresses exactly two things (`ceiling_usd`, `default_shape`) | **Confirmed unchanged** — the file also carries `_header`, `currency`, `read_at`, `source`, but no field naming a solving site |
| No field a dispatch could read to learn the cloud is the default site | **Confirmed unchanged** |
| The dispatch block's wording ("a rented machine can run it instead of this one"; "an ordinary agent decision, no user_decision needed") | **Confirmed verbatim** in the `solver_cloud_context` gather block of `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` |
| The two arms are keyed to the ceiling alone | **Confirmed unchanged** |
| "The ceiling is held at 0 until then; this task must not raise it" | **STALE — contradicted.** `ceiling_usd` is `5.00` in the source store, and the deployed mirror is byte-identical (`diff -q` clean). Nothing is at 0. The restoration already happened |
| "DEPENDS ON the transport task" | **DISCHARGED.** The transport task is `status: completed` in `specs/state.json` |

Consequence adopted: this plan writes a real mandate rather than aspiration behind a 0 ceiling,
and touches `ceiling_usd` nowhere.

## Plan-Time Baseline Measurements

Measured once, at the starting commit above, and held fixed as load-bearing comparison points.

| Quantity | Measured value | Ceiling / baseline | Headroom |
|---|---|---|---|
| `agent-system/extensions/core/commands/orchestrate.md` | 23,339 B | 23,500 B | **161 B** |
| `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` | 25,357 B | 25,500 B | **143 B** |
| Eager-load TOTAL (`measure-eager-context.sh --check`) | 78,768 B | 79,900 B | 1,132 B, CHECK PASSED |
| Existing `--offload-ceiling` Options row in `commands/orchestrate.md` | 342 B (one line, incl. newline) | — | — |
| `SKILL.md` `offload_ceiling_flag` setup-list line | 91 B | — | — |
| `SKILL.md` `offload_ceiling_flag` `nohup` passthrough line | 94 B | — | — |
| `index-entries.json` `line_count` for `offload-authorization.md` | 83, matching live `wc -l` | — | — |

**Gate 20 is GREEN at the starting commit**, so its criteria below are phrased absolutely, which
is correct and preferred when a named gate is green at the starting commit.

**Gate 20 measures the SOURCE STORE only, never the deploy tree** — verified in
`verify-deploy.sh`'s `gate20_run` header ("only the source store (`agent-system/extensions/core/**`)
is measured, regardless of which copy ... invoked this script"). This is a load-bearing fact for
Phases 4 and 5: a Gate 20 verdict on a source-store edit is a true read BEFORE the redeploy
phase, so those phases owe no deferral and no overwrite-then-restore mechanism for it.

**The deployed-vs-source drift gates are 3, 5, and 13** — derived at plan time from
`scripts/gate-registry.data` by selecting rows whose `input_corpus` names both `@extensions` and
`.claude` (never a gate-number list frozen in prose). Because Phase 7 declares
`` `__WHOLE_TREE__` ``, every earlier phase's criteria defer gates 3, 5, and 13 **by name to
Phase 7** rather than asserting a clean pass on them; committing correct-but-undeployed
source-store edits is precisely what turns them red, and that is the expected intermediate state,
not a defect. Gate 20 is NOT one of these — its corpus is `@extensions` alone.

**Full `verify-deploy.sh` aggregate baseline: NOT MEASURED at plan time.** A full run was
launched at plan time and was still blocked on `specs/.gate-lock`, held by a concurrent sibling
session, when this plan was written; it was not waited out rather than burn the dispatch on lock
contention. This is stated rather than guessed, and Phase 7's criterion is phrased per-check
accordingly (naming which gates must PASS and which are expected to move from red to green
across the redeploy), never as a bare "`verify-deploy.sh` exits 0" whose single exit code
conflates independent checks.

## Goals & Non-Goals

**Goals**:
- A `default_solve_site` field in `offload-policy.json` (values `"cloud"` | `"local"`) with an
  absent-safe reader that fails **independently** of the ceiling and shape readers.
- A `solver_cloud_context` render that tells a dispatch where solving belongs, with today's text
  preserved **byte-identically** when the site is unresolved and no flag was given.
- `--solve-local`: an explicit, per-invocation, no-sticky-state way to ask for local solving,
  parsed from the user's actual command line and distinguishable in the artifact from a silent
  fallback.
- `--offload-ceiling` actually working from the command line (same parse site, same strip list).
- The ruling of 2026-12-10 and its three surfaces recorded in `offload-authorization.md`, with
  that note's two registration descriptions reconciled against the new content.

**Non-Goals**:
- The offload transport itself, the preflight default shape, and the swallowed provider
  diagnostic — all out of scope by the task description.
- Changing `ceiling_usd`. The standing 5.00 is correct and is not touched.
- A dedicated offload command. `no-offload-command-decision.md` stands untouched: a flag is the
  `--offload-ceiling` precedent, not a command.
- Revising `solver/EXTENSION.md` (it does not list `offload-authorization.md` at all).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Gate 20 per-file ceilings fail the deploy | H | **Certain** without action — the arithmetic in Phase 4 does not fit | Phase 4 is its own phase with its own absolute green criterion, run before the additions land; trim first (relocating duplicated detail behind pointers into `docs/architecture/orchestrate-state-machine.md`, the precedent the config's own ledger records), ceiling move in the ledger's documented house style only if trimming falls short |
| A typo in `default_solve_site` turns into "nothing is offloaded" | H | M | D3: the site reader validates only its own field and never joins `solver_offload_policy_read`'s whole-policy gate; pinned by two test assertions that check ceiling and shape still read on an invalid site value |
| The "absent → unchanged" guarantee degrades to a substring check and today's wording silently drifts | M | M | Assert **byte-identity** of the whole rendered block in the absent-site case, not `assert_contains` on fragments — Group 31 Case 1's existing substring checks would pass through a wording drift |
| The flag is added but still dead, repeating the `--offload-ceiling` defect | H | M | Phase 1 is first and is probe-pinned at the `parse-command-args.sh` level; no later phase is green until a command-line probe shows the flag populated and absent from `FOCUS_PROMPT` |
| A cloud mandate deadlocks a build whose estimate exceeds the ceiling, since D6 forbids the silent local fallback | M | L | Two escapes exist and both are named in the rendered block text: `--solve-local` for the operator, and the parked blocking `user_decision` surfacing at the next turn boundary. The ceiling is 5.00, not 0 |
| The policy edit appears to do nothing | M | M | The dispatch builder sources the **deployed** policy lib, which resolves its default policy path relative to its own location — the field is inert until Phase 7 redeploys. Phase 7's probe is the proof |
| Shared-territory conflict on `orchestrate-build-dispatch.sh` with the phase-overhead and two-root-contract tasks | M | M | A serializing edge at batch time (`update-task-status.sh --depends-on-add`); the admission pass adds one itself on an unordered overlap. The two-root task is on `hold` and cannot run unforced |
| `--solve-local` strip interacts with the pre-existing unanchored `s/--local//g` | M | L | Confirmed at plan time that `--solve-local` contains no `--local` substring (one hyphen, not two, precedes `local`), so neither the detection regex nor the strip touches it. Phase 1 re-confirms by probe rather than inheriting this reading |

## Decisions

- **The site reader is a fourth, independent function, not an extension of
  `solver_offload_policy_read`'s validation gate.** Requirement (1) demands that an absent or
  malformed value leave behaviour exactly as it is today, and today's behaviour with no site
  field is the permissive block rendering — not an empty block. Folding the field into the
  whole-policy gate would make a one-character typo mean "nothing is offloaded", a behaviour
  change rather than a degrade-to-today. (Research D3.)
- **The flag wins over a `cloud` site**, the same way `--offload-ceiling` wins over the standing
  ceiling, and it never touches `default_shape`. (Research D4/D6.)
- **Over-ceiling under a cloud mandate parks and asks; it does not silently solve locally.** The
  over-ceiling arm instructs the agent to record the candidate and raise the blocking
  `user_decision`, and states explicitly that a local solve is not the remedy. This is the
  semantic fix the task description asks for and costs no change to `ceiling_usd`. (Research D6.)
- **`--offload-ceiling`'s parse hole is fixed in the same round.** Same file, same table, same
  strip list the new flag requires; adding a second value-taking flag beside a broken one is the
  defect repeated. (Research D5.)
- **Phase 4 precedes Phase 5 rather than running alongside it.** Both touch the same two files,
  and the budget work needs its own pass/fail verdict that is not entangled with whether the new
  rows are correct.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2, 4 | -- |
| 2 | 3 | 2 |
| 3 | 5, 6 | 1, 3, 4 |
| 4 | 7 | 5, 6 |

Phases within the same wave can execute in parallel.

### Phase 1: Populate Both Per-Invocation Flags at the Command Line [COMPLETED]

**Goal**: `--offload-ceiling N` and `--solve-local` are parsed and exported by
`parse-command-args.sh`, and neither leaks into `FOCUS_PROMPT`.

**Tasks**:
- [x] Add a **value-consuming** `--offload-ceiling N` parse arm setting and exporting
  `OFFLOAD_CEILING_FLAG` (default empty, matching the Options table's documented
  "unset (standing policy file governs)").
- [x] Add a **boolean** `--solve-local` parse arm setting and exporting `SOLVE_LOCAL_FLAG`
  (default `false`), placed with the other boolean detections.
- [x] Add both names to the `export` line at the end of `parse_command_args`.
- [x] Add both to Step 5's strip list: a value-consuming pattern for the ceiling (e.g.
  `s/--offload-ceiling[ ]*[0-9.]*//g`) so the number does not survive into `FOCUS_PROMPT`, and a
  plain `s/--solve-local//g` for the boolean.
- [x] Re-confirm by probe (not by reading) that the pre-existing unanchored
  `[[ "$remaining" =~ --local ]]` detection and `s/--local//g` strip leave `--solve-local`
  untouched, and that `--local-solve` still behaves exactly as it does today — the regression
  guard for the flag-name collision that rules that name out.
- [x] Add probe-style cases to `agent-system/extensions/core/scripts/tests/test-force-phases.sh`,
  the only existing suite that sources this script: `"806 --offload-ceiling 2.50"` →
  `OFFLOAD_CEILING_FLAG=2.50` and empty `FOCUS_PROMPT`; `"806 --solve-local"` →
  `SOLVE_LOCAL_FLAG=true`, `LOCAL_FLAG=false`, empty `FOCUS_PROMPT`; `"806"` → both flags at
  their defaults.

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-force-phases.sh,test-handoff-dispatch-identity.sh,test-lint-subject-resolution-declaration.sh,test-mint-dispatch-seq.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-recover-message-findings.sh,test-update-task-status.sh` is the selector's own output over this phase's whole declared path set and covers every consumer of the exported-variable contract this phase changes.

**Files to modify**:
- `agent-system/extensions/core/scripts/parse-command-args.sh` - two new parse arms, two new exports, two new strip-list patterns
- `agent-system/extensions/core/scripts/tests/test-force-phases.sh` - probe-pinned cases for both flags plus the `--local-solve` collision regression guard

**Verification**:
- Direct source-store suite run of the selector's output above (the real pre-redeploy evidence —
  `verify-touched.sh` would run the already-deployed mirror of these suites first, which does not
  yet carry this phase's edit).
- A live probe: `source agent-system/extensions/core/scripts/parse-command-args.sh
  "806 --offload-ceiling 2.50 --solve-local"` prints `OFFLOAD_CEILING_FLAG=2.50`,
  `SOLVE_LOCAL_FLAG=true`, `LOCAL_FLAG=false`, and an empty `FOCUS_PROMPT`.
- Drift gates 3, 5, and 13 are deferred by name to Phase 7; no clean pass is asserted on them
  here.

---

### Phase 2: Policy Field and an Independently-Failing Site Reader [COMPLETED]

**Goal**: `offload-policy.json` can express where solving belongs, and the reader for it fails on
its own without taking the ceiling and shape readers down with it.

**Tasks**:
- [x] Add `"default_solve_site": "cloud"` to
  `agent-system/extensions/solver/context/project/solver/domain/offload-policy.json`, plus one
  sentence in the existing `_header` (the file's own convention for explaining a field).
- [x] Add `solver_offload_default_solve_site()` to the policy lib: read the policy, take
  `.default_solve_site // empty`, accept **only** `cloud` or `local`, otherwise return 1 with a
  stderr note naming the file and the offending value (matching the malformed-JSON and
  missing-ceiling precedents, which both write to stderr so a typo is not silently invisible).
- [x] Do **not** add the new field to `solver_offload_policy_read`'s validation gate, and do not
  make `solver_offload_ceiling_usd` or `solver_offload_default_shape` consult it.
- [x] Extend the library's own header comment to name the new reader and its independent-failure
  posture alongside the existing absent-safe contract.
- [x] Extend `test-solver-offload-policy.sh` with four cases: present-`cloud`; present-`local`;
  **absent** → returns 1 with no stdout **and** `solver_offload_ceiling_usd` /
  `solver_offload_default_shape` still readable; **invalid value** → returns 1 with a stderr note
  naming the value **and** both other readers still readable. The two "and still readable"
  assertions are what pin the independence decision.

**Timing**: 1.25 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/solver/scripts/tests/run-all.sh --only test-solver-offload-policy.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-orchestrate-build-dispatch.sh` is the selector's own output over this phase's whole declared path set, and the provider-seam lint in it is the specific check that guards the one file this phase's JSON edit sits beside.

**Files to modify**:
- `agent-system/extensions/solver/context/project/solver/domain/offload-policy.json` - new `default_solve_site` field plus a `_header` sentence
- `agent-system/extensions/solver/scripts/lib/solver-offload-policy-lib.sh` - new `solver_offload_default_solve_site()` reader, header comment extension
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-policy.sh` - four new cases, two of which pin reader independence

**Verification**:
- Direct source-store suite run of the selector's output above, all PASS.
- A hand probe against a fixture via `SOLVER_OFFLOAD_POLICY_FILE`: a policy whose
  `default_solve_site` is `"clod"` returns 1 from the site reader with a stderr note, while
  `solver_offload_ceiling_usd` still echoes its number.
- Drift gates 3, 5, and 13 deferred by name to Phase 7.

---

### Phase 3: Three-Branch Render in the Dispatch Builder, With Its Group 31 Cases [COMPLETED]

**Goal**: a dispatch of a declared task type is told where solving belongs; an unresolved site
with no flag given renders today's text byte-identically.

**Tasks**:
- [x] Add a `--solve-local` parse arm and its default to
  `orchestrate-build-dispatch.sh`'s own argument handling, mirroring the existing
  `offload_ceiling_flag` plumbing (usage line, default, parse arm).
- [x] Rewrite the `solver_cloud_context` render as three branches: *(deviation: altered — four arms, not three: the resolved-site branch splits into cloud and local, since `default_solve_site` accepts both values)*
  - **site unresolved** (absent or invalid) **and** `--solve-local` not given → today's text,
    byte-identical;
  - **site `cloud`** → solving belongs on the rented machine, local solving is the exception
    taken only when asked for, and a run that solves in both places is a failure. Under the
    ceiling: offload, an ordinary agent decision. Over the ceiling: record the candidate and
    raise the blocking `user_decision`, and do **not** solve locally instead (D6);
  - **`--solve-local` given** (this invocation only, no sticky state) → solving stays on this
    machine **because it was explicitly asked for**, with an instruction to say exactly that in
    the artifact/summary. This instruction is what makes the asked-for case distinguishable from
    a silent fallback. The flag wins over a `cloud` site and never touches `default_shape`.
- [x] Keep every existing degrade path byte-identical: an undeclared task type, an absent policy
  file, a `routing_lookup_flat` miss, and a missing policy lib all still produce the same empty
  string.
- [x] Update the block's own header comment to describe the three branches and the flag's
  precedence.
- [x] Extend `install_solver_stub_policy_lib` with a **third parameter** for the site, keeping
  the group's stated stub-lib discipline (never the real solver extension).
- [x] Add four Group 31 cases: cloud-site mandate wording present; absent-site output
  **byte-identical** to the pre-change block (a byte comparison, not `assert_contains`);
  `--solve-local` wording present and attributed to the explicit ask; `--solve-local` on an
  **undeclared** task type still emits nothing (re-running Case 2's gating regression guard
  against the new branch).

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-force-phases.sh,test-orchestrate-build-aux-dispatch.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-record-decision.sh,test-orchestrate-recover-message-findings.sh,test-orchestrate-unwind-dispatch.sh,test-routing-resolution.sh` is the selector's own output over this phase's whole declared path set, and it enumerates exactly the direct dependents of the new `--solve-local` CLI surface this phase adds to the builder.

**Scope Hypothesis**: the research report's reading that Group 31 Case 1's existing
`assert_contains` checks would pass through a wording drift, and that Case 2 is the gating
regression guard, is carried from that report rather than re-derived in full at plan time.
Confirm at implementation time by reading the Group 31 block before editing it, and by
constructing the byte-identity fixture from the pre-change render captured at HEAD rather than
retyped from the plan.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` - `--solve-local` usage/default/parse arm, three-branch `solver_cloud_context` render, header comment
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` - stub-harness third parameter and four new Group 31 cases

**Verification**:
- Direct source-store suite run of the selector's output above, all PASS.
- The absent-site case asserts byte-identity of the whole rendered block against a capture taken
  at HEAD before this phase's edit.
- Drift gates 3, 5, and 13 deferred by name to Phase 7.

---

### Phase 4: Reclaim Gate 20 Headroom in the Two Command and Skill Surfaces [COMPLETED]

**Goal**: both per-file budgets have enough measured headroom for Phase 5's additions, with Gate
20 green, before any of those additions land.

**Tasks**:
- [x] Re-measure both files at HEAD with `stat -c %s` and record the figures; the plan-time
  figures below are a baseline, not a substitute for this measurement.
- [x] Trim `commands/orchestrate.md`, preferring relocation of duplicated detail behind pointers
  into `docs/architecture/orchestrate-state-machine.md` — the precedent the budget config's own
  `derivation` ledger records as having worked before. Every assertion removed must be verified
  still present at the pointer target before the eager copy is cut.
- [x] While in that file, drop the inaccurate `implement-phase` qualifier from the
  `--offload-ceiling` Options row: the `solver_cloud_context` block is not phase-gated in code
  and renders for research and plan dispatches too. This is both an accuracy fix and a trim.
- [x] Trim `skills/skill-orchestrate/SKILL.md` on the same principle. *(deviation: altered — not trimmed; Phase 5's own addition was reduced instead by combining both solver flags into one setup-list entry, clearing the ceiling with 32 B to spare)*
- [x] Re-measure. If trimming reaches the needed headroom, leave `ceiling_bytes` unmoved and say
  so. If it falls short, record a **reviewed, dated ceiling move** in the config's
  `derivation` ledger in its documented house style — a date plus a short descriptive decision
  name, never a bare task number — stating what was trimmed, what remained, and the
  measured-rounded-up-to-the-next-500-B figure the move lands on.
- [x] Run Gate 20 and confirm green.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-deploy.sh --skip-slow --only-gate 20 <repo_root>` is the one check that evaluates this phase's entire deliverable, and it reads the source store only (per `gate20_run`'s own header), so it is a true read of this phase's edit before any redeploy.

**Scope Hypothesis**: measured at the starting commit, `commands/orchestrate.md` is 23,339 B
against a 23,500 B ceiling (161 B headroom) and `SKILL.md` is 25,357 B against 25,500 B (143 B
headroom). Phase 5's additions are estimated at roughly 330 B and 165 B respectively (see that
phase's own hypothesis for the component figures), so this phase must reclaim or concede roughly
169 B and 22 B. Both the headroom and the addition estimates are hypotheses: confirm by
`stat -c %s` at HEAD before trimming, again after trimming, and again after Phase 5's additions.

**Files to modify**:
- `agent-system/extensions/core/commands/orchestrate.md` - trim; drop the inaccurate `implement-phase` qualifier on the `--offload-ceiling` row
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - trim
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - a dated ledger entry, and a `ceiling_bytes` move only if trimming falls short
- `docs/architecture/orchestrate-state-machine.md` - contingency target for relocated detail, if the trim takes the relocation route the config's own ledger records as precedent

**Verification**:
- `verify-deploy.sh --skip-slow --only-gate 20 <repo_root>` PASSES, with the per-file sub-check
  green — phrased absolutely because Gate 20 is measured green at the starting commit.
- Recorded before/after `stat -c %s` figures for both files, with the reclaimed byte count stated.
- Each relocated assertion verified present at its pointer target.
- Drift gates 3, 5, and 13 deferred by name to Phase 7.

---

### Phase 5: Thread `--solve-local` Through the Remaining Four Sites [COMPLETED]

**Goal**: the flag reaches the dispatch builder from a user's actual command line, through every
intermediate site `--offload-ceiling` uses.

**Tasks**:
- [x] `commands/orchestrate.md`: add a `--solve-local` Options row; add
  `solve_local_flag={SOLVE_LOCAL_FLAG}` to the `args:` string of the Skill invocation block; add
  `"solve_local_flag": "{SOLVE_LOCAL_FLAG}",` to the JSON delegation-context block.
- [x] *(deviation: altered — ONE combined setup entry for both solver flags, per Phase 4's measured decision)* `skills/skill-orchestrate/SKILL.md`: add the setup-list key and the `nohup` passthrough
  line, both mirroring the existing `offload_ceiling_flag` lines.
- [x] `orchestrate-cycle-plan.sh`: add the usage line, the default, the parse arm, and the
  `build_args+=` forward, mirroring the three existing `offload_ceiling_flag` sites.
- [x] Refresh `measured_bytes` and `measured_at` in `orchestrator-context-budget.json` for both
  per-file entries to the post-addition figures (the stored values were already stale before this
  task began; Gate 20 measures live, so this is a record refresh, not a gate fix).
- [x] Re-run Gate 20 and confirm green against whatever ceiling Phase 4 left in place.

**Timing**: 1.25 hours

**Depends on**: 1, 3, 4

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/commands/orchestrate.md agent-system/extensions/core/skills/skill-orchestrate/SKILL.md agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh agent-system/extensions/core/context/config/orchestrator-context-budget.json` resolves and runs the narrowed pass over exactly this phase's declared path set, covering the forwarding chain's direct dependents; because these are source-store edits awaiting Phase 7's redeploy, the real pre-redeploy evidence is the equivalent direct source-store `run-all.sh --only` run over the suites it resolves, plus `--only-gate 20`.

**Scope Hypothesis**: the additions are estimated at ~330 B in `commands/orchestrate.md` (an
Options row of roughly 250 B, modelled on the existing `--offload-ceiling` row measured at 342 B
but shorter for a value-less boolean; a 36 B `solve_local_flag={SOLVE_LOCAL_FLAG}` token in the
`args:` string; a 43 B JSON line) and ~165 B in `SKILL.md` (a setup-list line modelled on the
measured 91 B `offload_ceiling_flag` line, plus a `nohup` passthrough line modelled on the
measured 94 B one). These are estimates, not facts: confirm by `stat -c %s` immediately after the
additions land and before closing the phase. **This plan therefore makes no conformance claim for
either per-file ceiling on the strength of trimming alone** — on these numbers the additions
exceed Phase 4's plan-time headroom in both files, and the named contingency is Phase 4's
reviewed, dated ceiling move.

**Files to modify**:
- `agent-system/extensions/core/commands/orchestrate.md` - `--solve-local` Options row and the two placeholder sites
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - setup-list key and `nohup` passthrough line
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - usage, default, parse arm, `build_args+=` forward
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - `measured_bytes`/`measured_at` refresh for both per-file entries

**Verification**:
- Direct source-store suite run over the suites the selector resolves for this path set, all PASS.
- `verify-deploy.sh --skip-slow --only-gate 20 <repo_root>` PASSES, absolutely.
- Drift gates 3, 5, and 13 deferred by name to Phase 7.

---

### Phase 6: Record the Ruling and Reconcile the Note's Registration [COMPLETED]

**Goal**: `offload-authorization.md` documents the ruling and its three surfaces, and both of
that note's registration descriptions match the note's new content.

**Tasks**:
- [x] Add a section to `offload-authorization.md` recording the ruling of 2026-12-10 — solving
  happens on the cloud; local solving is the exception, taken only when it is asked for; a run
  that solves in both places is a failure — and its three surfaces: the policy field, the
  dispatch block's three branches, and `--solve-local`.
- [x] Amend the existing `## The Authorization Ladder` section so the over-ceiling arm states D6
  explicitly: park and ask, and a local solve is not the remedy.
- [x] Run
  `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/solver/context/project/solver/domain/offload-authorization.md`
  (the narrowed form — the unnarrowed form sweeps a sibling's drift) to reconcile the
  `line_count` this phase's own edit moves. This runs in this same phase, before the redeploy, and
  that is legitimate: the script writes to the source store and needs only a pre-existing
  deployed `scripts/` tree, not a redeploy of this phase's edits.
- [x] **Read both registration descriptions against the new content and reach a stated conclusion
  on each**, rather than assuming either is stable: the `index-entries.json` `summary` field and
  the `agent-system/extensions/solver/README.md` row. Both currently ENUMERATE this note's
  sections ("the policy file (standing ceiling, default shape), the `--offload-ceiling`
  per-invocation override, under-ceiling vs. over-ceiling behavior, and D1's ..."), so both are
  expected to need updating once a default-solve-site section and `--solve-local` exist — but
  record the conclusion from reading, not from this expectation. That README row additionally
  carries a stale third-column note reading "New file; no existing registration description to
  review", which is no longer true and should be corrected while there.
- [x] *(completed: ADDED — lean/manifest.json declares solver_cloud for lean4)* Consider adding `lean4` to that entry's `load_when.task_types` (today `["solver","z3"]`),
  which does not include `lean4` even though the lean extension's manifest declares `solver_cloud`
  for it — small, correct, and in the same file. Record the decision either way.

**Timing**: 1.5 hours

**Depends on**: 2, 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-check-record-versioning.sh,test-check-task-references.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-gate3-parallel-equivalence.sh,test-gate3-strict-equivalence.sh,test-gate-cache-equivalence.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-src-roots.sh,test-lint-agent-contracts.sh,test-lint-dead-command-recommendations.sh,test-lint-extension-readme-table.sh,test-manifest-scripts-sync.sh,test-milestone-review-handoff.sh,test-orchestrate-batch-admit.sh,test-orchestrate-build-dispatch.sh,test-plan-file-scope-harvest.sh,test-record-version-patterns.sh,test-roadmap-command-registration.sh,test-script-inventory.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-solver-offload-provider-seam.sh,test-validate-state.sh` is the selector's own output over this phase's whole declared path set (re-run after `README.md` joined it), and the index-entries-schema, line-count, and extension-readme-table suites in it are the specific checks that cover the registration edits this phase makes.

**Files to modify**:
- `agent-system/extensions/solver/context/project/solver/domain/offload-authorization.md` - new ruling section; over-ceiling arm amended to state D6
- `agent-system/extensions/solver/index-entries.json` - `line_count` reconciled by generator; `summary` reviewed against the new content; `load_when.task_types` decision
- `agent-system/extensions/solver/README.md` - registration row reviewed against the new content, and its stale "New file; no existing registration description to review" note corrected

**Verification**:
- Direct source-store suite run of the selector's output above, all PASS.
- `wc -l` on the note matches the `line_count` the generator wrote.
- A stated conclusion recorded for each of the two registration descriptions, reached by reading
  them against the rewritten content.
- Drift gates 3, 5, and 13 deferred by name to Phase 7.

---

### Phase 7: Redeploy and Verify the Whole Chain [COMPLETED]

**Goal**: the policy field and every threaded site are live in the deployed tree, and the chain
works end to end from a user's command line.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree. This is the
  step that makes the policy change take effect at all: the dispatch builder sources the
  **deployed** policy lib, which resolves its default policy path relative to its own location.
- [x] Probe the full chain from the top: `source` the deployed `parse-command-args.sh` with
  `"806 --solve-local"`, confirm `SOLVE_LOCAL_FLAG=true` and an empty `FOCUS_PROMPT`, then build a
  dispatch for a declared task type and confirm the rendered `solver_cloud_context` carries the
  explicitly-asked-for-local wording.
- [x] Probe the mandate branch: with no flag and the deployed policy's `default_solve_site:
  "cloud"`, confirm the rendered block carries the mandate wording and the over-ceiling
  park-and-ask arm, and that it is absent entirely for an undeclared task type.
- [x] Run the complete gate set and record the per-check result. *(deviation: altered — scoped discharge per the dispatch's Batch Gate Deferral directive; the complete gate set is deferred to the once-per-invocation batch close)*

**Timing**: 1 hour

**Depends on**: 5, 6

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration via `deploy-headless.sh`

**Verification**:
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  — `bash .claude/scripts/verify-touched.sh` over this phase's own touched paths, or
  `bash .claude/scripts/verify-deploy.sh --only-gate N[,M...] --skip-unchanged` — plus an explicit
  deferral of the complete gate set to the orchestration close (the once-per-invocation batch gate
  stage). This phase does not run an independent full battery as its own criterion. On a
  standalone, non-orchestrated run with no such close to defer to, run
  `bash .claude/scripts/verify-deploy.sh` directly instead.
- Phrased per-check rather than by the aggregator's single exit code, because the full
  `verify-deploy.sh` aggregate was not measured at the starting commit (see Plan-Time Baseline
  Measurements): **gate 20 PASSES absolutely**; **gates 3, 5, and 13 — the deployed-vs-source
  drift gates deferred here by every earlier phase — are green after this redeploy**, their
  pre-redeploy red state being the expected consequence of committing correct-but-undeployed
  source-store edits rather than a defect; every other gate's verdict is recorded as observed,
  with any failure attributed to this task's own paths or explicitly identified as pre-existing by
  checking it against the starting commit.
- Both command-line probes above succeed.

---

## Testing & Validation

- [x] `test-force-phases.sh` carries probe-pinned cases for both flags and the `--local-solve`
  collision regression guard.
- [x] `test-solver-offload-policy.sh` carries four site cases, two of which assert the ceiling and
  shape readers still work on an invalid site value.
- [x] Group 31 of `test-orchestrate-build-dispatch.sh` carries four new cases, including a
  **byte-identity** assertion for the absent-site render and the undeclared-task-type gating
  guard re-run against the new branch.
- [x] Gate 20 green with the per-file sub-check passing in `hard` mode (its default).
- [x] Gates 3, 5, and 13 green after Phase 7's redeploy.
- [x] A command-line probe shows `--solve-local` reaching the rendered dispatch block, and
  `--offload-ceiling N` populating `OFFLOAD_CEILING_FLAG` without leaking into `FOCUS_PROMPT`.
- [x] Every existing degrade path byte-identical: undeclared task type, absent policy file,
  routing miss, missing policy lib.

## Artifacts & Outputs

- `agent-system/extensions/solver/context/project/solver/domain/offload-policy.json` — `default_solve_site` field
- `agent-system/extensions/solver/scripts/lib/solver-offload-policy-lib.sh` — `solver_offload_default_solve_site()`
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-policy.sh` — four site cases
- `agent-system/extensions/core/scripts/parse-command-args.sh` — two working flag arms
- `agent-system/extensions/core/scripts/tests/test-force-phases.sh` — flag probes
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` — three-branch render, `--solve-local` arm
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` — four Group 31 cases
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — flag forward
- `agent-system/extensions/core/commands/orchestrate.md` — Options row, two placeholder sites, trim
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` — setup key, passthrough line, trim
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` — dated ledger entry, refreshed measurements
- `agent-system/extensions/solver/context/project/solver/domain/offload-authorization.md` — the ruling and the amended ladder
- `agent-system/extensions/solver/index-entries.json`, `agent-system/extensions/solver/README.md` — reconciled registration descriptions
- Regenerated deployed tree (`.claude/**`), not a git-tracked deliverable
- `specs/806_solver_cloud_default_solve_site/summaries/01_cloud-default-solve-site-summary.md`

## Rollback/Contingency

Every phase is independently green and separately committed, so the ordinary contingency is to
stop after the last green phase rather than to revert. The two surfaces where stopping mid-way
leaves a visible inconsistency, and what to do about each:

- **Stopping after Phase 2 but before Phase 7.** The policy field exists in the source store but
  the deployed mirror has no reader for it, so nothing reads it and behaviour is unchanged — the
  absent-safe posture covers exactly this. No action needed.
- **Stopping after Phase 5 but before Phase 7.** `--solve-local` is accepted at the command line
  but the deployed dispatch builder does not yet consume it, so the flag is silently inert. Either
  complete Phase 7 or revert Phase 5's `parse-command-args.sh` arm so the flag is rejected rather
  than silently ignored.

If an actual revert of uncommitted work becomes necessary, take a snapshot first and follow the
snapshot-then-rollback recipe in `context/contracts/recovery.md`'s rollback rung for the exact
invocation shape, including its out-of-scope override flag — not a bare precautionary checkpoint.
For a defensive checkpoint before risky work with no revert intended, use
`bash .claude/scripts/git-snapshot.sh 806 --no-revert`.

Note for every commit in this task: the working tree carried a pre-existing modification to
`.claude-extensions.json` at the starting commit, outside this task's declared scope. No commit
here may stage it.
