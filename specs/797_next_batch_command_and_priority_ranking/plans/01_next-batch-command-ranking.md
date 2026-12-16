# Implementation Plan: Task #797

- **Task**: 797 - A command that answers which batch to run next, scoped to a goal and ranked by priority
- **Status**: [IMPLEMENTING]
- **Effort**: 9 hours
- **Dependencies**: 480 (completed), 605 (completed), 745 (completed -- the topic-taxonomy ruling), 789 (completed/archived)
- **Research Inputs**: specs/797_next_batch_command_and_priority_ranking/reports/01_next-batch-command-ranking.md
- **Artifacts**: plans/01_next-batch-command-ranking.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting Commit**: b2e41cf2779f5470a217c4e63820d4597ed7597c (`b2e41cf27`)

## Overview

`orchestrate-suggest-next-batch.sh` already implements the hard parts of next-batch selection
but has no cold-start entry point and reads neither a goal scope nor the task `priority` field.
This plan adds, strictly additively: a `READY_PRIORITY_RANK` array plus a `task_priority_rank()`
accessor in `scripts/lib/task-readiness-lib.sh`; a `--goal <value>` scoping argument and
priority-ranked within-group member ordering in the suggester itself; a `/next` command backed by
a direct-execution `skill-next` whose one approval gate re-invokes the existing `--write-edges`
path rather than re-implementing it; the registration and documentation surfaces those two files
require; and a closing redeploy. Done when the command renders a batch from a cold start, a goal
narrows the pool (and an unmatched goal says so explicitly), a declared high priority
demonstrably reorders candidates within one doctrine without disturbing territory-mandatory
grouping, the `--write-edges` re-probe shows a colliding pair flip to admit, and the default form
leaves `specs/state.json` byte-identical.

### Premise Re-Validation (Carried-Figure Discipline)

Every trigger-class claim in the dispatch `## Description` was re-derived at plan time against
live state at `b2e41cf27`. Result, stated explicitly even where it only confirms the description:

| Carried claim (source: dispatch description, measured 2026-12-09) | Re-derived at plan time | Verdict |
|---|---|---|
| `orchestrate-suggest-next-batch.sh` is 75,623 B | `stat -c%s` -> 75623 | CONFIRMED unchanged |
| `core/commands/` holds fifteen commands, none exposing the suggester | `manifest.json .provides.commands` -> 16 entries, 15 non-`README.md`; no `next.md` on disk | CONFIRMED |
| `priority` is read by neither the suggester nor `task-readiness-lib.sh` (zero occurrences) | `grep -c priority` -> 0 in both files; `grep -rln '\.priority'` over `scripts/` -> only the unrelated `issue-grouping.sh` | CONFIRMED |
| "10 high, 11 medium, 40 unset among this store's open tasks" | 70 non-terminal tasks: **14 high, 12 medium, 44 unset, 0 critical, 0 low** | SUPERSEDED -- six days of task drift; the research report's own 2026-12-15 figures are the ones this plan uses, and they re-derive identically today |
| The topic taxonomy is unsettled (`agent-system` 19 / `core-agent-system` 10 are two names for one territory) | `active_topics` is a flat 12-value roster with no `core-agent-system` member; task 745 (the declared dependency) is `completed` | SUPERSEDED -- the ORDERING caveat the description raises is already discharged; `active_topics` is the single roster the goal argument matches against |
| The suggester accepts no topic/goal/milestone/filter argument of any kind | Argument loop accepts only `--next-batch`/`--alternatives`/`--help`/`--session-id`/`--max-tasks`/`--write-edges` | CONFIRMED |

Two figures the research report asserts are also re-derived here rather than carried: the readiness
library is **132** lines, not 133 (immaterial drift, no consequence for any phase below), and
`merge-sources/claudemd.md` is **17,188 B** against its configured 19,950 B ceiling -- 2,762 B of
headroom, so Phase 4's two new table rows cannot trip Rule V.

### Research Integration

The report settles all three questions the dispatch posed to research, and this plan adopts each
decision unchanged: the command is `/next` backed by a direct-execution `skill-next`; the goal
argument resolves against `active_topics` (exact, case-insensitive) then
`roadmap_milestones[].id` (exact, case-insensitive), with an unmatched value printing one
explicit zero-candidate line naming both rosters; and the priority rank order is
`critical > high > medium > unset > low`, placed in `build_ready_set()`'s existing single `jq`
pass. The report's Recommendation 5 (the `state-management-schema.md:153` stale-claim correction,
absent from the task's declared `file_scope`) is adopted and declared in Phase 4.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_flag` was set on this dispatch and no `roadmap_path` was provided, so no roadmap
review/regeneration phases are included. The feature itself consumes `roadmap_milestones[].id`
read-only through `lib/roadmap-entries-lib.sh`; no phase below writes a roadmap entry.

## Goals & Non-Goals

**Goals**:
- A cold-start `/next` command wrapping Mode A, read-only by default, ending in at most ONE
  approval gate that lands proposed edges through the existing `--write-edges` path.
- An optional `--goal <value>` argument that scopes WHICH candidate sets get probed, on the same
  seam header section (f) already draws for the roadmap candidate source.
- Priority ranking inside the readiness library, ordering members within a selection doctrine's
  own groups, leaving every group partition and visit order untouched.
- Full registration (manifest, claudemd merge source, extension README) and the one stale-claim
  correction the feature falsifies.

**Non-Goals**:
- Any change to `orchestrate-batch-admit.sh`'s admission logic, or to what establishes
  admissibility anywhere.
- Any new selection doctrine beyond the existing three (territory, topic, width).
- Cross-repository blockers (settled separately).
- Removing the `priority` field -- research found it salvageable and this plan keeps it.
- A new test harness; both existing suites are extended.
- Reordering selection GROUPS against each other by priority (see Risks).
- Any `--goal` support for Mode B (`--alternatives`); see Decisions.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Adding a field to `build_ready_set()`'s single shared `jq` call breaks a caller relying on the current tuple shape | H | L | Add the field additively exactly as `READY_REASON` was added (same loop, no second pass); Phase 1's tests re-assert `READY_SET`/`build_ready_pool()` output byte-identical to before, the same re-assertion style that file already uses |
| Within-group-only priority ordering leaves a `high` task invisible when its territory group is visited late and `--max-tasks` truncates first | M | M | Accepted and recorded, not silently absorbed: ordering groups by their best member's priority was considered and deferred because the dispatch's territory-mandatory guarantee is provably preserved only by leaving the partition untouched. The width doctrine (one flat list) is where a declared priority has unconditional effect, and is the DONE-WHEN demonstration surface |
| A goal that matches a real roster entry but scopes to zero ready members reads as "goal didn't match" | M | M | Three textually distinct messages are mandatory (matched-but-zero-ready; matched-but-all-deferred; matched-neither-roster), never collapsed into one generic line |
| Goal/priority logic duplicated into `skill-next` drifts from the suggester | H | L | All scoping and ranking lives in `task-readiness-lib.sh` and the suggester; the skill only passes `--goal` through and renders stdout verbatim |
| Pre-redeploy test runs resolve the STALE deployed copies and report a false green | H | H | Every in-phase suite run in Phases 1-2 is invoked with `CORE_TEST_SUBJECT_MODE=source-store`, confirmed working and green at the starting commit; see the True-Read note under each phase |
| The approval gate's `--write-edges` acceptance writes a real dependency edge into the live `specs/state.json` purely to demonstrate it | H | M | The mechanical proof runs in the existing scratch-project fixture (`build_scratch` + the suite's existing case (b.3) shape), which already exercises the real `--write-edges` write, the real `update-task-status.sh`, and the real re-probe. No phase below lands a demonstration edge in the live store; see Decisions |

## Decisions

- **`--goal` is accepted for `--next-batch` only.** Supplying it with `--alternatives` is a usage
  error (exit 2) with a loud stderr line naming the problem, consistent with the script's existing
  strict argument discipline and its "never a silent default" convention. Mode B's pool is already
  queue-filtered and research scoped the argument to Mode A; accepting it silently for Mode B
  would create a second, undocumented scoping surface.
- **`/next` is not user-only.** It mirrors `skill-refresh` (`allowed-tools: Bash,
  AskUserQuestion`, not user-only) rather than `skill-recap` (user-only): a read-only suggestion
  plus an `AskUserQuestion`-gated state write is exactly `skill-refresh`'s and `/roadmap`'s
  existing posture. The gate requires a genuine `AskUserQuestion` answer and is never assumed, so
  a non-interactive invocation ends at the printed `--depends-on-add` command having written
  nothing.
- **Priority ordering is within-group only**, per the research report's Recommendation 4: group
  partition, group visit order, which doctrine runs, and doctrine order are all untouched. This is
  the reading that provably preserves the territory-mandatory guarantee the script's own
  `--max-tasks` header paragraph makes.
- **Rank order `critical(0) > high(1) > medium(2) > unset(3) > low(4)`**, derived from the
  schema's own pre-existing guard ("absent means unranked, NOT `low`"). `unset` sitting strictly
  above `low` is the literal mechanical reading of that guard; sitting below `medium` keeps the
  field an opt-in bump rather than an opt-out penalty for the 44 unset tasks.
- **The DONE-WHEN edge-landing demonstration runs in the test harness's scratch project root, not
  the live store.** The harness's existing case (b.3) already asserts a real edge written to a
  scratch `specs/state.json` and both members flipping to admit on re-probe; extending it is the
  repeatable, verifiable discharge. Landing a demonstration edge in the live `specs/state.json`
  would be a persisting dependency-graph change affecting other tasks' batch admission, which no
  acceptance criterion is worth.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |

Phases within the same wave can execute in parallel.

---

### Phase 1: Priority Rank in the Readiness Library [COMPLETED]

**Goal**: `scripts/lib/task-readiness-lib.sh` exports a populated `READY_PRIORITY_RANK` and a
`task_priority_rank()` accessor, with `READY_SET`/`READY_REASON`/`build_ready_pool()`'s existing
output contracts provably unchanged.

**Tasks**:
- [x] Append `(.priority // "")` as one more field to `build_ready_set()`'s existing single
      `jq` query (never a second pass), and widen the `while IFS=... read -r` tuple to match.
      *(deviation: altered -- the join/read delimiter is `\x01`, not a literal tab/`@tsv`:
      bash classifies tab as IFS-whitespace regardless of IFS's value, so an empty
      `dep_pairs_csv` field followed by the new non-empty `priority` field produced two adjacent
      tabs that silently COLLAPSED into one delimiter, shifting `priority` into
      `dep_pairs_csv`'s slot and reading every real priority as rank 3 (unset) -- caught by this
      phase's own new fixtures before landing. `\x01` is never IFS-whitespace, so adjacent
      delimiters never collapse.)*
- [x] Declare `declare -A READY_PRIORITY_RANK=()` beside the existing two arrays and reset it at
      the top of `build_ready_set()` alongside them. *(completed)*
- [x] Populate the rank for EVERY `active_projects` entry read, including terminal and
      status-excluded ones (the two `continue` branches above the readiness test), so the array's
      coverage matches `READY_REASON`'s rather than `READY_SET`'s narrower membership.
      *(completed)*
- [x] Map the value case-insensitively to `critical=0, high=1, medium=2, ""/unrecognized=3,
      low=4`. An unrecognized non-empty value sorts as unset (3), never as `low`. *(completed)*
- [x] Add `task_priority_rank(<task_num>)`, printing the integer rank and printing the
      lowest rank for a task absent from `active_projects` entirely -- the same `absent`
      disposition `task_readiness_reason()` already takes for a stale roadmap member.
      *(completed)*
- [x] Extend the library header's existing `READY_REASON` paragraph with one parallel sentence
      naming `READY_PRIORITY_RANK` and the rank order, so the header keeps documenting the whole
      public surface. *(completed)*
- [x] Extend `scripts/tests/test-task-readiness-lib.sh` with fixtures for `critical`, `high`,
      `medium`, `low`, unset, an unrecognized value, mixed case, and a task absent from
      `active_projects`. *(completed: fixture (m), 9 cases + absent)*
- [x] Add an explicit assertion, in the same re-assertion style that file already uses after its
      `READY_REASON` fixtures, that `READY_SET` membership and `build_ready_pool()`'s ascending
      one-number-per-line output are unchanged by the addition. *(completed: fixture (n))*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/task-readiness-lib.sh agent-system/extensions/core/scripts/tests/test-task-readiness-lib.sh` is the cheapest covering check -- `suite_selection_select`, run once over this phase's whole declared path set, returns exactly `test-lint-roadmap-batch-proposals.sh`, `test-orchestrate-conclusion-roadmap.sh`, `test-task-readiness-lib.sh` with no `__FULL_SWEEP__` member, and those three are every consumer of this library.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/task-readiness-lib.sh` - add the READY_PRIORITY_RANK array and the task_priority_rank accessor plus the header sentence
- `agent-system/extensions/core/scripts/tests/test-task-readiness-lib.sh` - rank fixtures plus the unchanged-contract re-assertion

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-task-readiness-lib.sh,test-lint-roadmap-batch-proposals.sh,test-orchestrate-conclusion-roadmap.sh` exits 0 with `3 passed, 0 failed`. **Absolute, not baseline-relative**: this exact invocation was measured at the starting commit `b2e41cf27` and reported `3 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 3 total`, so the gate is green at HEAD and an absolute criterion is the correct shape.
- **True-read mechanism (declared, per the pre-redeploy obligation)**: `CORE_TEST_SUBJECT_MODE=source-store` is mechanism (ii) -- invoking the source store's own edited copy directly. The suites resolve their subjects `deploy-tree-first` by default, which before Phase 5's redeploy would copy the STALE deployed library into each scratch tree and report a false green. The override's precedence contract makes a `deploy-tree-first` caller environment-overridable by design, and the invocation above was confirmed working and green at the starting commit rather than assumed.
- The deployed-vs-source drift gates (3, 5, 13 -- identified from `gate-registry.data` by an `input_corpus` naming both `@extensions` and `.claude`) will report this phase's committed-but-undeployed source edit; that finding is deferred BY NAME to Phase 5 and must not be asserted clean here.
- Read the diff and confirm `build_ready_set()` still issues exactly one `jq` invocation.

---

### Phase 2: Goal Scoping and Priority-Ranked Member Ordering in the Suggester [COMPLETED]

**Goal**: `orchestrate-suggest-next-batch.sh` accepts `--goal <value>`, scopes the candidate pool
before any probing, and orders members within each doctrine's groups by
`(task_priority_rank, task_number)` -- with admissibility, group partitions, doctrine order, and
the territory-mandatory ordering guarantee all unchanged.

**Tasks**:
- [x] Add `--goal <value>` / `--goal=<value>` to the argument loop; reject it with exit 2 and a
      loud stderr line when `MODE` is `alternatives` (see Decisions). *(completed)*
- [x] Resolve the goal once, before any probe: exact case-insensitive match against
      `active_topics`, then exact case-insensitive match against `roadmap_milestones[].id`. No
      substring, fuzzy, or free-text matching; no third matching mode. *(completed:
      resolve_goal())*
- [x] A topic goal intersects the computed ready pool with `{t : active_projects[t].topic == goal}`
      before either candidate source runs, so BOTH the roadmap walk and the three mechanical
      criteria see the scoped array. *(completed: GOAL_TASK_SET intersected into `ready` in
      mode_next_batch(), plus `_goal_in_scope()` inside suggest_from_roadmap_batches()'s
      per-task_id filter)*
- [x] A milestone goal filters `read_roadmap_batches()`'s output on the `milestone_id` TSV field
      it already emits, AND scopes the mechanical fallback's ready pool to the union of that
      milestone's own batches' `task_ids` -- so a milestone goal stays effective when every one of
      that milestone's authored batches defers, never reverting to the unscoped pool. *(completed)*
- [x] Extend `_render_omission_reasons()`'s existing reason vocabulary with a `goal:<value>` case
      for an authored-batch member excluded by the goal rather than by readiness; do not fork a
      second omission renderer. *(completed)*
- [x] Emit three textually distinct outcomes, never collapsed: (a) goal matched a roster but zero
      ready members fall in scope; (b) goal matched and every scoped candidate deferred this
      round; (c) goal matched neither roster -- one explicit line naming both rosters checked,
      exit 0, zero probes attempted, and no fall-through to the unscoped pool. *(completed)*
- [x] In `select_candidates_for_criterion()`, replace the three plain `sort -n` member orderings
      (territory's `sorted_members`, topic's `sorted_tmembers`, and the `width` branch's ascending
      loop) with a stable ordering on `(task_priority_rank, task_number)`. Leave the ascending-root
      group visit order, the topic associative iteration order, the `size > 1` group filter, and
      the per-branch `MAX_TASKS` truncation exactly as they are. *(completed: `_priority_order_stdin()`;
      also fixed a latent subshell-scoping gap in `mode_alternatives()` -- it built `ready` via
      `build_ready_pool()` through a process substitution, which would have left
      `READY_PRIORITY_RANK` empty in the outer shell for Mode B; now calls `build_ready_set()`
      directly, matching `mode_next_batch()`'s own documented fix for the identical footgun)*
- [x] Add a header subsection stating that the goal filter sits on the SAME seam section (f)
      already draws -- it changes which sets get probed, never what establishes admissibility --
      and extend the `--max-tasks` paragraph to record that priority ordering is within-group and
      therefore cannot split a territory-mandatory group off the end. *(completed: header
      section (g))*
- [x] Extend `usage()`'s `--next-batch` synopsis lines and flag list with `--goal` (the function
      prints a line range of this file's own header, so the header edit and the synopsis edit must
      stay consistent). *(completed; sed range updated 2,114 -> 2,139)*
- [x] Extend `scripts/tests/test-orchestrate-suggest-next-batch.sh`: topic-goal match scopes the
      pool; milestone-goal match scopes the roadmap walk AND the mechanical fallback; unmatched
      goal prints the explicit two-roster line and probes nothing; `--goal` with `--alternatives`
      exits 2; territory-group member reorder under priority with the group still contiguous and
      intact; topic-group member reorder; width-list reorder; a zero-disruption case where every
      candidate is unset and the rendered order is byte-identical to the pre-change order; and an
      extension of the existing `--write-edges` case (b.3) shape asserting the edge is written to
      the scratch `specs/state.json` and the re-probe flips both members to admit. *(completed:
      cases (jj)-(rr); the territory-reorder case (nn) needed a new `set_shared_record_paths()`
      test helper to get a genuinely non-colliding, wholesale-admit territory group, since a real
      collision's "X, then Y" text is always rendered ascending-by-number regardless of priority
      per Decision 1 -- see that case's own comment)*
- [x] Add a read-only assertion that a default (non-`--write-edges`) `--next-batch` run with and
      without `--goal` leaves the scratch `specs/state.json` byte-identical (checksum before and
      after). *(completed: case (ss))*

**Timing**: 4 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` is the cheapest covering check -- `suite_selection_select`, run once over this phase's whole declared path set, returns exactly `test-orchestrate-suggest-next-batch.sh` and `test-task-readiness-lib.sh` with no `__FULL_SWEEP__` member, and the edit changes no symbol any other file calls.

**Scope Hypothesis**: Three `sort -n` member-ordering sites are expected in
`select_candidates_for_criterion()` (territory `sorted_members`, topic `sorted_tmembers`, and the
`width` branch's plain ascending loop), carried from the research report's Recommendation 4 and
re-read at plan time in the live file. Confirm at implementation time with
`grep -n 'sort -n' agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` and
convert every member-ordering site the grep reports inside that function, not only three; any
site outside that function (the group-root `sort -n`, `build_ready_pool()`'s own output ordering)
is deliberately EXCLUDED and must stay untouched.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` - the goal argument, goal resolution and pool scoping, the goal omission reason, three distinct outcome messages, within-group priority ordering, header and usage updates
- `agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` - goal-scoping, priority-reorder, zero-disruption, read-only-checksum, and extended `--write-edges` re-probe cases

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-suggest-next-batch.sh,test-task-readiness-lib.sh` exits 0 with `2 passed, 0 failed`. **Absolute, not baseline-relative**: this exact invocation was measured at the starting commit `b2e41cf27` and reported `2 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 2 total` in source-store mode (and the same in deployed mode), so the gate is green at HEAD.
- **True-read mechanism (declared)**: `CORE_TEST_SUBJECT_MODE=source-store`, mechanism (ii), for the same reason recorded in Phase 1 -- and additionally because `build_scratch` copies `"$LIB_DIR"/*.sh` from whichever tree the subject resolution picked, so only the override puts Phase 1's edited library into the scratch tree alongside this phase's edited script.
- Read the diff and confirm the script still contains no copy of the admission predicate: every overlap fact still arrives as a structured verdict field, and `probe_candidate_set()` is still the only path to `orchestrate-batch-admit.sh`.
- Read the diff and confirm no group-partition, group-visit-order, doctrine-order, or
  `size > 1` logic changed -- only within-group member emission order.
- The deployed-vs-source drift gates (3, 5, 13) will report this phase's undeployed source edits;
  deferred BY NAME to Phase 5, not asserted clean here.

---

### Phase 3: The `/next` Command and `skill-next` [COMPLETED]

**Goal**: A cold-start `/next [goal]` command exists, backed by a direct-execution `skill-next`
that invokes the unmodified suggester read-only and gates edge-writing behind exactly one
`AskUserQuestion`.

**Tasks**:
- [x] Create `commands/next.md` with frontmatter `description`, `allowed-tools: Skill`,
      `argument-hint: [goal]`; body carrying `**Purpose**`, `**Layer**: 1 (Direct execution)`,
      `**Delegates To**: skill-next (Direct execution skill)`, a Usage block for the bare and
      goal-argument forms, and a Behavior section. Follow `commands/recap.md`'s structure
      (minus its `**User Only**` line -- see Decisions). *(completed)*
- [x] Create `skills/skill-next/SKILL.md` with frontmatter `name: skill-next`, `description`,
      `allowed-tools: Bash, AskUserQuestion`. *(completed)*
- [x] Skill body step 1: generate a session id with the repository's documented portable form
      (`sess_$(date +%s)_$(od -An -N3 -tx1 /dev/urandom | tr -d ' ')`). *(completed)*
- [x] Skill body step 2: invoke
      `bash .claude/scripts/orchestrate-suggest-next-batch.sh --next-batch --session-id "$sid"`,
      appending `--goal "<arg>"` only when the command received an argument; render stdout
      verbatim. State explicitly that the skill adds no second copy of the
      admissible-when-suggested caveat, because the script already prints it (header section (e)).
      *(completed)*
- [x] Skill body step 3: the edge-write gate. If and only if the rendered output contains a
      `proposed edge:` line, ask exactly ONE `AskUserQuestion` showing only the proposed-edge /
      ordered-sequence lines, never the joint-batch option lines (which carry no edge to approve).
      Zero proposed edges means no question is asked at all. *(completed)*
- [x] Skill body step 4: on acceptance, re-invoke the SAME script with `--write-edges` added and
      fold its re-probe evidence into the final render. State that the write and the re-probe are
      never re-implemented here. On decline, or with zero proposed edges, the skill ends having
      left `specs/state.json` untouched. *(completed)*
- [x] State in the skill body that all goal matching, priority ranking, and scoping live in the
      script and the readiness library, and that the skill must never re-derive any of them.
      *(completed: Non-Goals section)*
- [x] State that a non-interactive invocation (no genuine `AskUserQuestion` answer available) ends
      at the printed `--depends-on-add` command, never an assumed acceptance. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/commands/next.md agent-system/extensions/core/skills/skill-next/SKILL.md` is the cheapest covering check -- `suite_selection_select`, run once over this phase's whole declared path set, returns a MIXED output, so the honest claim names every real suite it resolves (test-approve-structural.sh test-askuserquestion-rehome.sh test-conflict-predicate.sh test-deploy-propagation.sh test-double-loading-check.sh test-four-tier-conflict.sh test-gate-cache-lib.sh test-guard-git-push.sh test-handoff-dispatch-identity.sh test-handoff-reader-parity.sh test-install-uninstall-extension.sh test-lint-branch-gated-sections.sh test-lint-postflight-boundary.sh test-lint-task-lookup-adoption.sh test-lit-pipeline.sh test-orchestrate-build-dispatch.sh test-orchestrate-conclusion-finalize.sh test-orchestrate-conclusion-roadmap.sh test-orchestrate-context-growth.sh test-orchestrate-cycle-plan.sh test-orchestrate-cycle-postflight.sh test-orchestrate-dispatch-watchdog.sh test-orchestrate-recover-message-findings.sh test-orchestrate-retract-blocked-phase.sh test-resume-scan-nonconformance.sh test-roadmap-command-registration.sh test-routing-resolution.sh test-session-runtime-files.sh test-skill-base-lifecycle.sh test-stall-reprompt-wiring.sh test-verify-deploy-context-budget.sh) and deliberately does NOT reproduce the `__FULL_SWEEP__` member that the new command file alone contributes.

**Scope Hypothesis**: Two new files are expected, both creations with no existing content to
correct. The 31-real-suite figure above is this plan's own single multi-path
`suite_selection_select` measurement over the two declared paths, not a per-path composition;
re-run that one call at implementation time if either path changes.

**Files to modify**:
- `agent-system/extensions/core/commands/next.md` - NEW: the /next command definition
- `agent-system/extensions/core/skills/skill-next/SKILL.md` - NEW: the direct-execution skill

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/commands/next.md agent-system/extensions/core/skills/skill-next/SKILL.md` exits 0. The suites it resolves are green at the starting commit as part of the full battery measured there; any failure is attributable to this phase.
- Both files exist, are non-empty, and parse as valid frontmatter + markdown.
- `commands/next.md`'s `**Delegates To**` names `skill-next`, and `skills/skill-next/SKILL.md`'s
  `name:` is exactly `skill-next` -- the pairing a registration lint reads.
- Grep the skill body and confirm it contains no roster lookup, no priority mapping, and no
  `--depends-on-add` invocation of its own: the only state-writing path is the script's own
  `--write-edges`.
- The deployed-vs-source drift gates (3, 5, 13) will report these two files as undeployed;
  deferred BY NAME to Phase 5. Rule K (a deployed command with no `provides.commands` source) is
  not yet reachable, since nothing is deployed until Phase 5.

---

### Phase 4: Registration, Documentation, and the One Stale-Claim Correction [COMPLETED]

**Goal**: The new command and skill are registered in every surface the conventions require, the
selection-doctrine documentation records the goal filter and the within-group priority ordering,
and the schema row the feature falsifies is corrected.

**Tasks**:
- [x] Add `next.md` to `manifest.json`'s `provides.commands` and `skill-next` to
      `provides.skills` (Rule A fails on an undeclared skill directory; `check_manifest_entries`
      fails on a declared entry with no source file, which is why this phase follows Phase 3).
      *(completed)*
- [x] Add a `/next` row to `merge-sources/claudemd.md`'s Command Reference table and a
      `skill-next | (direct execution)` row to its Skill-to-Agent Mapping table. *(completed)*
- [x] Add the matching `/next` row to `README.md`'s command table and a `skill-next/` line to its
      `skills/` directory tree listing. *(completed: also updated the two directly-affected count
      labels -- Overview "Commands" 16->17, and the commands-tree/skills-tree inline counts
      18->19 / 15->16 -- left every other pre-existing, already-inconsistent count in this file
      untouched as out of scope)*
- [x] Correct `context/reference/state-management-schema.md`'s `priority` row (currently line
      153): replace ONLY the trailing clause "No script consumes this field for ordering today"
      with a clause naming `orchestrate-suggest-next-batch.sh`'s mechanical-selection-doctrine
      within-group member ordering as the sole, narrow consumer, and explicitly preserving the
      row's existing "never read for roadmap batch ordering / two independent axes" ruling. Do not
      rewrite the rest of the row. **Confirmed present at authoring time**; if the clause is
      absent when this phase runs, correct whichever sentence in that row now carries the same
      claim and record the substitution rather than skipping the task. *(completed; clause was
      present as confirmed)*
- [x] Extend `context/patterns/batch-orchestration-guardrails.md`'s selection-doctrine material
      with the within-group priority ordering (naming the rank order and the explicit statement
      that group partition and visit order are untouched) and the goal-scoping filter (naming the
      two rosters and the three distinct outcomes). *(completed: new "Within-group priority
      ordering and goal scoping" subsection, placed after "Batch-size floor (target width)")*
- [x] **Registration-description review for `batch-orchestration-guardrails.md`** (its content is
      rewritten, so both of its registration descriptions are review targets, not assumptions):
      read `index-entries.json`'s `summary` for `patterns/batch-orchestration-guardrails.md`
      against the new content and reach a stated conclusion -- update it, or record in the commit
      message why it still describes the file; and check whether `README.md` carries a row for
      this file, updating it or recording that it carries none. *(completed -- CONCLUSION:
      index-entries.json summary "Non-negotiables and hazards for batch orchestration wave
      dispatch, admission, and commit scope" still describes the file; the new subsection is a
      selection-mechanics refinement squarely inside the file's existing "batch orchestration...
      admission" scope, and the file's pre-existing "Selection Criteria" section was already not
      literally a "hazard" either -- no update made. README.md carries no row for this file at
      all (it is not enumerated at that granularity) -- nothing to update.)*
- [x] **Registration-description review for `state-management-schema.md`**: same two checks
      against the same two surfaces, with a stated conclusion for each. This edit is a one-clause
      correction rather than a content rewrite, so "no registration change required" is the likely
      conclusion -- but it is recorded as a conclusion reached after reading both descriptions,
      not assumed. *(completed -- CONCLUSION: index-entries.json summary "Schema for state.json
      and TODO.md" remains accurate after the one-clause correction -- no update made. README.md
      carries no row for this file either -- nothing to update.)*
- [x] Regenerate the coupled `line_count` field for both edited context files:
      `bash .claude/scripts/generate-context-line-counts.sh --write`. This is same-phase, not
      deferred: it writes to the SOURCE store and needs only the already-deployed `scripts/` tree,
      so it does not wait for Phase 5's redeploy. *(completed: 1 changed --
      batch-orchestration-guardrails.md's line_count, since its content grew;
      state-management-schema.md's line_count was unaffected, an in-place one-clause edit)*
- [x] Re-measure `merge-sources/claudemd.md`'s byte size after the two new rows and confirm it is
      still under the 19,950 B ceiling (Rule V). *(completed: 17,497 B, well under 19,950 B)*

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/manifest.json agent-system/extensions/core/merge-sources/claudemd.md agent-system/extensions/core/README.md agent-system/extensions/core/context/reference/state-management-schema.md agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md agent-system/extensions/core/index-entries.json` is the cheapest covering check -- `suite_selection_select`, run once over this phase's whole declared path set, returns these 66 real suites with no `__FULL_SWEEP__` member, which is every registration and doc-lint surface this phase moves and nothing wider: test-approve-structural.sh test-backlog-prompt-filter.sh test-batch-gate-pending-marker.sh test-check-record-versioning.sh test-check-task-references.sh test-common-lib.sh test-context-reachability.sh test-deploy-baseline-lib.sh test-deploy-ledger-lib.sh test-deploy-orphans.sh test-deploy-propagation.sh test-deploy-verify-overlap.sh test-double-loading-check.sh test-engine-written-state-paths-lib.sh test-gate3-parallel-equivalence.sh test-gate3-strict-equivalence.sh test-gate8-expected-new-distinction.sh test-gate8-suite-selection.sh test-gate-cache-equivalence.sh test-gate-lock-host-scope.sh test-gate-lock.sh test-gate-out-self-attribution.sh test-generate-context-line-counts.sh test-git-commit-phase.sh test-index-entries-schema.sh test-install-uninstall-extension.sh test-lean-challenge-observe.sh test-lean-challenge-snapshot.sh test-lean-plan-compliance-check.sh test-lean-src-roots.sh test-lint-agent-contracts.sh test-lint-branch-gated-sections.sh test-lint-dead-command-recommendations.sh test-lint-extension-readme-table.sh test-lint-task-lookup-adoption.sh test-lint-test-root-resolution.sh test-manifest-scripts-sync.sh test-mcp-merge-target.sh test-milestone-review-handoff.sh test-orchestrate-batch-admit.sh test-orchestrate-build-dispatch.sh test-orchestrate-cycle-plan.sh test-orchestrate-cycle-postflight.sh test-plan-file-scope-harvest.sh test-record-version-patterns.sh test-return-meta-status-vocabulary.sh test-roadmap-command-registration.sh test-routing-resolution.sh test-run-all-failure-reporting.sh test-run-all-parallel.sh test-run-all-selection.sh test-run-all-shared-fixture.sh test-run-task-observers.sh test-script-inventory.sh test-skill-base-lifecycle.sh test-slice-gate-forecast.sh test-slice-greenness.sh test-slice-series.sh test-solver-offload-fingerprint.sh test-solver-offload-provider-seam.sh test-source-store-path-lib.sh test-validate-artifact.sh test-validate-no-python-state-write.sh test-validate-return-meta.sh test-validate-state.sh test-verify-deploy-gate-selection.sh

**Scope Hypothesis**: Six files are expected, of which `index-entries.json` changes only through
the `line_count` regenerator rather than by hand. The 66-suite figure is this plan's own single
multi-path `suite_selection_select` measurement over the six declared paths; re-run that one call
if the declared set changes. The `merge-sources/claudemd.md` headroom figure (17,188 B against a
19,950 B ceiling, measured at the starting commit) is this plan's own measurement, not a figure
carried from the research report -- re-measure with `stat -c%s` after the edit.

**Files to modify**:
- `agent-system/extensions/core/manifest.json` - register the new command in provides.commands and the new skill in provides.skills
- `agent-system/extensions/core/merge-sources/claudemd.md` - the Command Reference row and the Skill-to-Agent Mapping row
- `agent-system/extensions/core/README.md` - command-table row, skills-tree line, and the registration-description review target for both edited context files
- `agent-system/extensions/core/context/reference/state-management-schema.md` - correct the priority row's trailing stale clause only
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` - document the within-group priority ordering and the goal-scoping filter
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: regenerated line_count for both edited context files, plus the summary review target for the guardrails note

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/.config/nvim` exits 0 with the task-reference lint reporting no findings. **Absolute, not baseline-relative**: gate 4 was measured PASS at the starting commit `b2e41cf27`.
- `bash agent-system/extensions/core/scripts/check-extension-docs.sh --quiet` reports ZERO findings from its source-only rules -- Rule A (undeclared skill dirs), Rule R (`index-entries.json` `line_count` accuracy), Rule T (`index-entries.json` schema conformance), Rule V (claudemd byte ceiling) -- checked per rule by name, never by the script's exit code alone.
- The deployed-vs-source drift gates (3, 5, 13) are **deferred BY NAME to Phase 5**: Rules F, I and O compare the deployed tree against the source store, and every source edit from Phases 1-4 is correct-but-undeployed until Phase 5 runs. An absolute "gate 3 exits 0" assertion is forbidden here and is not a deviation when deferred -- it is the correct shape.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the six declared paths>` exits 0.
- `stat -c%s agent-system/extensions/core/merge-sources/claudemd.md` is below 19950.
- `jq empty` passes on both `manifest.json` and `index-entries.json`.
- The stated conclusion for each of the four registration-description review targets is recorded
  in the phase's commit message or progress notes.

---

### Phase 5: Redeploy, Cold-Start Demonstration, and Close [COMPLETED]

**Goal**: The source-store work is deployed, the DONE-WHEN demonstrations run against the real
deployed command from a cold start, and the deployed-vs-source drift gates deferred by the four
earlier phases are discharged.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree. *(completed;
      ran six times total -- see deviation note below)*
- [x] Confirm `.claude/commands/next.md` and `.claude/skills/skill-next/SKILL.md` landed, and that
      the regenerated root `CLAUDE.md` carries the `/next` Command Reference row and the
      `skill-next` Skill-to-Agent Mapping row. *(completed)*
- [x] **Cold-start render**: with no orchestration in flight, run
      `bash .claude/scripts/orchestrate-suggest-next-batch.sh --next-batch --session-id "$(bash -c 'echo sess_$(date +%s)_$(od -An -N3 -tx1 /dev/urandom | tr -d " ")')"`
      and confirm a batch renders, carrying the admissible-when-suggested caveat. *(completed)*
- [x] **Byte-identical default form**: capture `sha256sum specs/state.json` immediately before and
      after that read-only run and confirm the two digests match. *(completed)*
- [x] **Goal narrows the pool**: run the same command with `--goal agent-system` (a live
      `active_topics` member) and with `--goal M31` (a live `roadmap_milestones[].id`), confirming
      each renders a narrower pool than the unscoped run, and re-confirm the `specs/state.json`
      digest is unchanged after each. *(completed; deviation: M31 resolved to outcome (a) --
      matched, zero ready members in scope -- rather than a nonempty narrowed set, since the
      live store's current M31 batch happens to have no ready member right now. Zero is still a
      narrower pool than the unscoped render, and this is itself a valid, distinct demonstration
      of outcome (a). M17 (also live) was additionally run to show the nonempty-narrowed-set case
      explicitly.)*
- [x] **Unmatched goal says so**: run with `--goal not-a-real-goal-xyz` and confirm exit 0, one
      explicit line naming BOTH rosters checked, and no probe attempted -- never a fall-through to
      the unscoped pool. *(completed)*
- [x] **`--goal` rejected for Mode B**: run `--alternatives --goal agent-system` and confirm exit 2
      with the loud stderr line. *(completed)*
- [x] Re-run the two extended suites in DEPLOYED mode (the default resolution, now non-stale) and
      confirm they agree with Phases 1-2's source-store results. *(completed)*
- [x] Record in the implementation notes that the priority-reorder and `--write-edges`
      edge-landing/re-probe demonstrations are discharged mechanically by the extended fixtures
      from Phases 1-2, not by mutating the live `specs/state.json` (see Decisions). *(completed;
      stated here: the territory/topic/width priority-reorder demonstrations and the
      `--write-edges` edge-landing/re-probe demonstration are discharged by
      test-orchestrate-suggest-next-batch.sh's own extended fixtures -- cases (nn), (oo), (pp) for
      reorder, case (rr) for write-edges-with-priority -- all running against the scratch project
      root `build_scratch()` creates, never against the live `specs/state.json`.)*

**Deviation**: `deploy-headless.sh` was run six times in this phase, not once. The first run
landed clean except for gate 20 (eager-load total over baseline), caused by this phase's own
claudemd.md rows -- resolved by trimming the rows and a reviewed baseline move (see Phase 4's own
note; the trim/move actually landed here in Phase 5 since gate 20 is a deploy-time-only check).
Runs 2-3 additionally caught and fixed a real regression in skill-next/SKILL.md (an inline
session-id generator instead of the canonical `common_session_id()`, flagged by
`test-common-lib.sh`'s single-source assertion -- see the recorded issue). Runs 4 and 5 each hit
a transient, unrelated drift finding for `agent-system/extensions/git/scripts/slice-series.sh`
(and its test file), caused by a live, concurrently-dirty sibling dispatch in this same
`/orchestrate` batch editing that file -- confirmed via `git status`, not remediated by this task,
and resolved on its own once that sibling's edit stabilized. The sixth run landed clean,
`verify-deploy.sh` 43/43.

**Timing**: 0.5 hours

**Depends on**: 4

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree-claim sentinel: this phase invokes deploy-headless.sh, regenerating the entire deployed tree
- `.claude-extensions.json` - rewritten by deploy-headless.sh as a side effect of regeneration

**Verification**:
- **In-dispatch obligation (scoped)**: `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 /home/benjamin/.config/nvim` exits 0 with each of the three deployed-vs-source drift gates reported PASS by name -- this is where the deferral from Phases 1-4 is discharged, and it is legitimately absolute here because gate 3 was measured PASS at the starting commit `b2e41cf27` and the only intervening cause of drift was the undeployed source work this phase deploys.
- Plus `bash .claude/scripts/verify-touched.sh` over this phase's touched paths for the deployed-tree regeneration itself.
- **Deferral statement**: under `/orchestrate`, the complete gate set is NOT invoked independently
  by this dispatch. It is owed once per orchestration invocation and is discharged at the
  orchestration close (the once-per-invocation batch gate stage), never forgiven. Were this plan
  run standalone with no orchestration close to defer to, this phase would instead run
  `bash .claude/scripts/verify-deploy.sh` in full directly.
- Every DONE-WHEN demonstration above produced its stated result, each recorded with the
  command run and the output observed.

---

## Testing & Validation

- [ ] `CORE_TEST_SUBJECT_MODE=source-store` run of `test-task-readiness-lib.sh`,
      `test-lint-roadmap-batch-proposals.sh`, `test-orchestrate-conclusion-roadmap.sh`: 3 passed,
      0 failed (Phase 1).
- [ ] `CORE_TEST_SUBJECT_MODE=source-store` run of `test-orchestrate-suggest-next-batch.sh`,
      `test-task-readiness-lib.sh`: 2 passed, 0 failed (Phase 2).
- [ ] `READY_SET` / `build_ready_pool()` output provably unchanged by the rank addition.
- [ ] Rank fixtures cover `critical`, `high`, `medium`, `low`, unset, an unrecognized value, mixed
      case, and a task absent from `active_projects`.
- [ ] A territory group's members reorder under priority while the group stays contiguous and
      intact, and a `--max-tasks` trim still never splits it off the end.
- [ ] A topic group's members and the flat width list both reorder under priority.
- [ ] An all-unset candidate pool renders in byte-identical order to the pre-change behavior.
- [ ] Topic-goal, milestone-goal, and unmatched-goal paths each produce their own distinct output;
      the unmatched path probes nothing.
- [ ] `--goal` with `--alternatives` exits 2.
- [ ] A default-form run leaves `specs/state.json` byte-identical (scratch and live).
- [ ] `--write-edges` writes the edge to the scratch `specs/state.json` and the re-probe flips both
      members to admit.
- [ ] Gates 3, 5 and 13 PASS after the Phase 5 redeploy; gate 4 PASS throughout.
- [ ] `check-extension-docs.sh` Rules A, R, T and V report zero findings.

## Artifacts & Outputs

- `agent-system/extensions/core/commands/next.md` (new)
- `agent-system/extensions/core/skills/skill-next/SKILL.md` (new)
- `agent-system/extensions/core/scripts/lib/task-readiness-lib.sh` (`READY_PRIORITY_RANK`, `task_priority_rank()`)
- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` (`--goal`, within-group priority ordering)
- `agent-system/extensions/core/scripts/tests/test-task-readiness-lib.sh` (extended)
- `agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` (extended)
- `agent-system/extensions/core/manifest.json`, `merge-sources/claudemd.md`, `README.md`, `index-entries.json` (registration)
- `agent-system/extensions/core/context/reference/state-management-schema.md` (stale-claim correction)
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` (doctrine documentation)
- A regenerated deployed `.claude/` tree
- `specs/797_next_batch_command_and_priority_ranking/summaries/01_next-batch-command-ranking-summary.md` (at completion)

## Rollback/Contingency

Every phase is a separate commit on the integration branch, so the ordinary contingency is
`git revert` of the offending phase commit followed by a Phase 5 redeploy to bring the deployed
tree back in step -- no working-tree-discarding operation is needed for that path.

Should a rollback of UNCOMMITTED work become necessary, take the snapshot first:
`context/contracts/recovery.md`'s rollback rung gives the exact `git-snapshot.sh` invocation,
including its out-of-scope override flag for the deliberate whole-tree case. For an ordinary
defensive checkpoint before a risky edit -- not a rollback -- use `git-snapshot.sh --no-revert`,
which is durable without reverting the working tree.

Two phase-specific notes. Phase 1's library change is the one edit with a blast radius beyond this
feature: if `READY_SET`'s contract turns out to have moved despite the re-assertion, revert Phase 1
and Phase 2 together, since Phase 2's ordering consumes Phase 1's accessor. And because the
deployed tree is gitignored and disposable, a bad deploy is recovered by re-running
`deploy-headless.sh` after the source revert, never by hand-editing `.claude/**`.
