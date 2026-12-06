# Implementation Plan: Task #778

- **Task**: 778 - Every research round ends with a calibrated route verdict
- **Status**: [IMPLEMENTING]
- **Effort**: 7.5 hours
- **Dependencies**: Task 777 (route-verdict vocabulary/storage/validation contract — COMPLETED)
- **Research Inputs**: specs/778_research_agents_emit_route_verdict/reports/01_research-agents-route-verdict.md
- **Artifacts**: plans/01_research-agents-route-verdict.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: c01ccafac2f5ebaefde3d578143526ed18093ebe

## Overview

Author one shared rubric contract (`context/contracts/research-route-rubric.md`), fan a single
canonical reference paragraph plus a `next`-emission requirement across the 19 in-scope research
agents in the source store, add a strict presence check to `validate-return-meta.sh` plus a
static lint check to `lint-agent-contracts.sh`, cover both with fixtures, and redeploy. Every
edit lands under `agent-system/extensions/**`; no deployed `.claude/**` file is an edit target.

### Research Integration

The research report's structure is adopted largely intact (rubric first, fan-out second,
enforcement third, fixtures, redeploy), with three plan-time measurements that change its
conclusions:

1. **The population is 19, not 21.** `find agent-system/extensions -path '*/agents/*research*agent.md'`
   still returns exactly 21 files (re-confirmed at c01ccafac). But two of them —
   `founder/agents/deck-research-agent.md` and `present/agents/slides-research-agent.md` —
   document a `delegation_path` whose `[1]` element is `deck` / `slides`, not `research`. The
   new validator gate reads `metadata.delegation_path[1]` (the only phase signal the validator
   has), so it structurally cannot see those two as research rounds; worse, a `next` emitted
   from either would be **rejected** by `validate-return-meta.sh`'s existing Check 7 wrong-phase
   rule (`next is present but metadata.delegation_path[1] ... is neither 'research' nor 'plan'`).
   They are therefore recorded as named, documented exclusions rather than silently skipped.
2. **The report's headline sequencing risk is not live.** The only production caller of
   `validate-return-meta.sh` is `orchestrate-cycle-postflight.sh`'s WORK (l) probe, which greps
   the validator's output for `[FAIL].*partial_progress` and explicitly never branches on the
   aggregate exit code. A strict new check therefore cannot break any in-flight research
   dispatch system-wide. The validator phase does not need to land last, and the plan runs the
   validator and both fan-out phases as one parallel wave.
3. **No grace mechanism is built.** See Decisions below.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's context; no roadmap consultation performed and
no roadmap phases are included.

## Premise Re-Validation

Both description lines the dispatch flagged were checked against live state at c01ccafac:

- **"SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/**"** — confirmed.
  `.claude-extensions.json` resolves `extensions.core.source_dir` to
  `/home/benjamin/.config/nvim/agent-system/extensions/core`, and the 15 other extensions'
  `source_dir` values all resolve under `/home/benjamin/.config/nvim/agent-system/extensions/`.
  Every path this plan names is a source-store path.
- **The sf1-engine evidence block (150 tasks, medians, 65/150, 30/150, plan-vs-summary KB)** —
  not re-derivable from this repository; it is external-corpus evidence about a different
  repository's `specs/` history. It is used in this plan **only** as the motivation for the
  rubric's calibration examples, never as a figure any verification criterion depends on. No
  criterion in this plan rests on it.

Additionally re-measured because tasks 777 and 784 landed and redeployed since the research was
written:

| Measurement (at c01ccafac) | Result |
|---|---|
| `find agent-system/extensions -path '*/agents/*research*agent.md'` | 21 files |
| `context/contracts/research-route-rubric.md` exists anywhere in source store | No |
| `context/contracts/route-verdict.md` / `scripts/lib/route-verdict-vocabulary.sh` | Both present |
| `test-validate-return-meta.sh` | 63 passed, 0 failed, exit 0 |
| `lint-agent-contracts.sh` | 522 passed, 12 warnings, 0 failed, exit 0 |
| `test-lint-agent-contracts.sh` | 73 passed, 0 failed, exit 0 |
| `generate-context-line-counts.sh --check` | 605/605 exact, exit 0 |
| `verify-deploy.sh --only-gate 3` (doc-lint) | PASS |
| `verify-deploy.sh --only-gate 5` (deployed-vs-source content-hash parity) | PASS |
| `verify-deploy.sh --only-gate 20` (context budget lock) | **FAIL** — eager load 75398 B vs recorded baseline 72700 B |
| Next free lint check slot in `lint-agent-contracts.sh` | `check_q_*` (a–p taken) |

Gate 20 is red at the starting commit for a pre-existing reason outside this task's scope, so
every criterion below that names it is phrased baseline-relative against the measured 75398 B,
never as an absolute clean pass.

## Goals & Non-Goals

**Goals**:
- One shared rubric file in `context/contracts/`, referenced (never restated) by every in-scope
  research agent, carrying the five signals and the calibration examples the description names.
- Every in-scope research agent's return contract requires the `next` key on a completed round.
- `validate-return-meta.sh` fails a research-round, `status: researched` return that carries no
  `next`.
- A static lint check (`check_q_*`) asserts every `*research*agent.md` carries the rubric
  reference, with named, documented exclusions and no second enumeration of the population.
- Fixtures cover each research verdict value (already present) plus the new presence
  requirement, the non-gated statuses, and the structural exclusion shape.
- Clean redeploy; the suites measured green above stay green.

**Non-Goals**:
- Wiring the orchestrator to **act** on a verdict, and broadening
  `orchestrate-cycle-postflight.sh`'s WORK (l) filter so a `next`-absence FAIL surfaces as a
  runtime warning. That file is in sibling task 780's declared `file_scope` and the
  acting-on-a-verdict behavior is that task's stated goal. This plan does not touch it.
- Changing the plan-round half of the contract (`planner-agent`, `reviser-agent`,
  `plan-format.md`, `validate-artifact.sh`) — sibling task 779's declared `file_scope`.
- Changing either closed verdict set, the `next` payload shape, or the `hold_until` condition
  vocabulary. Those are task 777's landed contract and are consumed here unchanged.
- Building a per-extension manifest-registered grace flag (see Decisions).

## Decisions

- **The in-scope population is 19 of the 21 glob matches.**
  `founder/agents/deck-research-agent.md` and `present/agents/slides-research-agent.md` are
  recorded, reasoned exclusions on the measured ground stated under Research Integration above:
  their own documented `delegation_path[1]` is `deck` / `slides`, so the validator gate never
  fires for them and a `next` they emitted would be rejected by the existing wrong-phase rule.
- **No grace mechanism is built.** The DONE WHEN clause permits one "if needed". It is not
  needed: all 19 in-scope agents are updated inside this same task, and the two out-of-scope
  agents are invisible to the validator's gate without any flag. A manifest-registered
  `route_verdict_next_grace` key (the research report's recommendation, modeled on
  `return_meta_terminal_statuses`) would ship an allowlist with zero members and a mechanism with
  no reader — and the description's own risk note warns specifically against a carve-out that
  becomes a permanently-growing allowlist. The named-and-documented requirement is discharged by
  the lint's `CHECK_Q_EXCLUDED_RELATIVE_PATHS` array (per-entry reasons at the declaration site)
  plus the rubric file's own Scope section. If a future extension adds a research agent that
  genuinely cannot emit a verdict, it is added to that array with its own reason — the same
  mechanism Checks F, G, J, M and P already use.
- **A new Check 8 in `validate-return-meta.sh`, not an extension of Check 7.** Check 7 is
  presence-guarded shape validation (task 777's contract, shared with `validate-handoff.sh`'s
  mirrored Check 3c). Presence *requirement* is a different rule with a different gate, and
  keeping it a separate check leaves the new FAIL line independently greppable by the future
  consumer that task 780 will add, without disturbing the existing warn-only probe's
  `partial_progress`-scoped filter.
- **The gate is `delegation_path[1] == "research"` AND `status == "researched"`.** A `partial`
  (context-exhaustion handoff), `in_progress`, or `failed` return has no completed round to
  attach a verdict to. This mirrors `landing_target`'s already-documented
  `Include if: status is "researched"` condition in `return-metadata-file.md`.
- **The lint check derives its population from the glob and records exclusions**, mirroring
  Check P's shape rather than Check M's curated in-scope array. Consequence: Check N's
  completeness nets need no fourth net — a derived population cannot drift out of sync with
  itself, the same reasoning Check O's own header already records for itself.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Adding Check Q breaks existing `test-lint-agent-contracts.sh` fixtures asserted to produce "no FAIL at all" (that suite's header documents exactly this repair for Checks E and L) | M | H | Phase 5 treats the fixture repair as in-scope work in the same phase, not a follow-up; its Scope Hypothesis names the measurement that identifies the repair set |
| Sibling task 779 also edits `scripts/validate-return-meta.sh` and `scripts/tests/test-validate-return-meta.sh` this same cycle | H | M | Re-read both files immediately before every edit; stage only this task's own hunks with an explicit file list; add a NEW check function and NEW fixture cases at the end rather than modifying Check 7 or any existing case |
| A second, drifted enumeration of the research-agent population | M | M | Check Q derives from the same `*/agents/*research*agent.md` glob via `_check_n_enumerate`; no new hand-listed in-scope array |
| The rubric's canonical paragraph drifts from the copies in 19 agent files | M | M | The lint extracts the anchor from the fragment file at runtime (`grep -F`), never a hardcoded copy — the identical mechanism Checks C, G, L, O and P already use |
| New index entry's `line_count` goes stale, tripping gate 3 / the line-count check | L | M | Phase 1 runs `generate-context-line-counts.sh --write --only <path>` in the same phase, narrowed so a sibling's unrelated drift is not swept into this task's commit |
| Gate 20 already red; a reader mistakes it for a regression caused by this task | L | M | The 75398 B starting figure is recorded above and every gate-20 criterion is phrased relative to it |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3, 4 | 1 |
| 3 | 5 | 3, 4 |
| 4 | 6 | 2, 5 |

Phases within the same wave can execute in parallel.

### Phase 1: Author the shared rubric contract and register it [COMPLETED]

**Goal**: `context/contracts/research-route-rubric.md` exists in the core source store, carries
the canonical agent-facing paragraph the fan-out and the lint both read, and is registered in
the context index with an exact `line_count`.

**Tasks**:
- [x] Write `agent-system/extensions/core/context/contracts/research-route-rubric.md` with these
      sections: purpose; a `## Signals` section covering all five the description names (premise
      claims the description makes about current code, each checked or refuted; unknowns
      remaining; file count and likely phase count of the change; divisibility into independent
      children; risk — shared territory, gates, irreversible state); a `## Calibration` section
      mapping each of the five research-round verdict values to a short worked example (stale
      code premise -> `needs_more_research`; self-contained spec with no code claims ->
      `implement_direct` or `light_plan`; many files with ordered phases -> `phased_plan`;
      independent separable pieces -> `divide`); a `## Scope and Recorded Exclusions` section
      naming the two excluded agents with the measured `delegation_path[1]` reason; and a
      `## Canonical Agent-Facing Paragraph` section holding the exact paragraph in a fenced
      block.
- [x] Reference `context/contracts/route-verdict.md` for the closed verdict set, the `next`
      payload shape, and the `hold_until` condition vocabulary — pointer only, never a restated
      copy of either set (the same "referenced, not restated" discipline `route-verdict.md`'s own
      header models).
- [x] Give the fenced canonical paragraph a stable, unique first line usable as a `grep -F`
      anchor by the Phase 5 lint, and confirm by grep that the chosen anchor string occurs
      nowhere else under `agent-system/` before committing to it.
- [x] Add one entry to `agent-system/extensions/core/index-entries.json` modeled on the existing
      `contracts/route-verdict.md` entry: `path: "contracts/research-route-rubric.md"`,
      `domain: "core"`, `subdomain: "contracts"`, a one-sentence `summary`, `line_count`,
      `keywords`, `topics`, empty `load_when` arrays, `on_demand: true`. Required keys per
      `check-extension-docs.sh` Rule T are path/domain/subdomain/summary/line_count; `description`
      and `tags` are forbidden keys; `load_when` keys are limited to
      agents/commands/task_types/always.
- [x] Set the entry's `line_count` exactly, by running
      `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/core/context/contracts/research-route-rubric.md`
      (the deployed copy — the script refuses to run from the source-store `scripts/` tree). The
      `--only` narrowing is required, not optional: this tree has concurrent siblings and an
      unnarrowed `--write` would sweep their drift into this task's commit.
- [x] Keep `on_demand: true` so the entry adds nothing to the eager context load gate 20
      measures.

**Timing**: 1.0 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `generate-context-line-counts.sh --check` plus
`verify-deploy.sh --only-gate 3` (check-extension-docs.sh Rule T) together cover exactly this
phase's edit — a new context file and its one index entry — and no agent, script, or runtime
behavior changes in this phase. `suite_selection_select`, run once over this phase's whole
declared path set, additionally returns `__FULL_SWEEP__` plus `test-context-reachability.sh`,
`test-deploy-orphans.sh`, `test-engine-written-state-paths-lib.sh`,
`test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`,
`test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh` and
`test-roadmap-command-registration.sh`. The `__FULL_SWEEP__` token is the honesty case for the
new markdown file, which maps to no suite at all; the eight real suites are the index-entry and
reachability surface this phase's `index-entries.json` edit genuinely touches, and they are run
explicitly in the criteria below rather than left implicit.

**True-read mechanism**: both criteria below invoke the DEPLOYED copy of a script but read the
SOURCE store, so they true-read this phase's pre-redeploy edit. `generate-context-line-counts.sh`
reads and writes only `agent-system/extensions/*/index-entries.json` by design (its own header
states this explicitly, and refuses to run from the source-store `scripts/` tree at all). Gate 3
is registered with `requires_source_store=true` and `check-extension-docs.sh` resolves
`EXT_DIR="$REPO_ROOT/agent-system/extensions"`. Neither reads `.claude/context/**`.

**Files to modify**:
- `agent-system/extensions/core/context/contracts/research-route-rubric.md` - new: the shared
  rubric, including the canonical agent-facing paragraph the fan-out and lint both read
- `agent-system/extensions/core/index-entries.json` - new entry registering the rubric; the
  entry's declared line count is the coupled generated quantity this phase's own edit moves,
  corrected in this same phase by the narrowed `--write` above

**Verification**:
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 with every entry exact
  (starting measurement: 605/605 exact, 0 mismatch, 0 null, 0 missing source — the total rises by
  one to 606 with this phase's new entry).
- `timeout 300 bash .claude/scripts/verify-deploy.sh --only-gate 3` passes (doc-lint, Rule T
  schema conformance over the new entry). Measured PASS at the starting commit.
- `grep -c '<anchor>' agent-system/extensions/core/context/contracts/research-route-rubric.md`
  returns 1, and the same grep across the rest of `agent-system/` returns no other match.
- `timeout 900 bash .claude/scripts/tests/run-all.sh --only test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-roadmap-command-registration.sh`
  exits 0 with 0 NEW failures relative to `scripts/tests/known-failures.txt`.
- Gate 5 (deployed-vs-source content-hash parity) is NOT asserted clean here: this phase's
  source-store edits necessarily make it diverge until the tree is redeployed. It is deferred by
  name to Phase 6's redeploy.

---

### Phase 2: Strict `next`-presence check in `validate-return-meta.sh`, with fixtures [COMPLETED]

**Goal**: `validate-return-meta.sh` FAILs a research-round return that reports a completed round
without a `next` key, and the fixture suite pins that behavior plus every non-gated shape.

**Tasks**:
- [x] Re-read `scripts/validate-return-meta.sh` immediately before editing (sibling task 779
      declares this same file in its `file_scope`).
- [x] Add a new Check 8 after Check 7, leaving Check 7 byte-unchanged. Gate: `log_fail` when
      `jq -r '.metadata.delegation_path[1]'` is `research` AND `status` is `researched` AND
      `next` is absent or null. Every other combination logs a pass.
- [x] Write the FAIL message so it names the repair and the rubric by path
      (`context/contracts/research-route-rubric.md`) and the vocabulary by path
      (`context/contracts/route-verdict.md`), and so its text contains a stable substring a
      future consumer can grep for independently of Check 6's `partial_progress` lines and
      Check 7's shape lines.
- [x] Add a header comment recording: the gate's two conditions and why `partial`/`in_progress`/
      `failed` are excluded (no completed round to attach a verdict to); why this is a separate
      check rather than an extension of Check 7; and that the two `deck`/`slides` research agents
      are structurally outside the gate because their own documented `delegation_path[1]` is not
      `research`.
- [x] Re-read `scripts/tests/test-validate-return-meta.sh` immediately before editing (also in
      sibling 779's `file_scope`), then APPEND new cases at the end rather than modifying any
      existing case: (a) research + `researched` + `next` absent -> exit 1, with
      `assert_output_contains` on the new message substring; (b) research + `partial` + `next`
      absent -> exit 0; (c) research + `failed` + `next` absent -> exit 0; (d) plan + `planned` +
      `next` absent -> exit 0 (the plan round is task 779's scope, not gated here); (e) a
      `deck`-shaped return (`delegation_path: ["orchestrator","deck",...]`, status `researched`,
      `next` absent) -> exit 0, pinning the documented structural exclusion.
- [x] Confirm the existing cases 23-27 (all five research-set values accepted under phase
      `research`) still exit 0 unchanged — they already satisfy the DONE WHEN clause's "fixtures
      cover each research verdict value" for the shape path; the new cases close the presence gap.
- [x] Check whether any pre-existing case in the suite is research-phase + `researched` + no
      `next` and would newly fail; repair any such case in this same phase by adding a `next`
      object, not by weakening the check.

**Timing**: 1.0 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `test-validate-return-meta.sh` is the suite that owns
`validate-return-meta.sh`, and `common_test_resolve_subject "validate-return-meta.sh" "source-store"`
resolves the subject from the source store directly — so it true-reads this phase's edit with no
redeploy, which `verify-touched.sh` would not. `suite_selection_select`, run once over this
phase's whole declared path set, additionally returns `test-git-commit-phase.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-cycle-postflight.sh`,
`test-return-meta-status-vocabulary.sh` and `test-validate-handoff.sh` — the four downstream
consumers of the return-meta schema plus the commit-path suite; all five are run explicitly in
the criteria below rather than left implicit, since a new strict check in this validator is
exactly the kind of change those consumers could notice.

**Files to modify**:
- `agent-system/extensions/core/scripts/validate-return-meta.sh` - new Check 8, the strict
  route-verdict presence requirement on a completed research round
- `agent-system/extensions/core/scripts/tests/test-validate-return-meta.sh` - five new appended
  cases plus any repair the presence check newly requires of an existing case

**Verification**:
- `timeout 300 bash agent-system/extensions/core/scripts/tests/test-validate-return-meta.sh`
  exits 0 with 0 failures and a passed count of at least 68 (measured starting baseline: 63
  passed / 0 failed; the five new cases plus their `assert_output_contains` assertions raise it).
- `timeout 120 bash .claude/scripts/lint-shellcheck.sh agent-system/extensions/core/scripts/validate-return-meta.sh agent-system/extensions/core/scripts/tests/test-validate-return-meta.sh`
  reports no new findings.
- `timeout 900 bash .claude/scripts/tests/run-all.sh --only test-git-commit-phase.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-return-meta-status-vocabulary.sh,test-validate-handoff.sh`
  exits 0 with 0 NEW failures relative to `scripts/tests/known-failures.txt`.
- Gate 5 deferred by name to Phase 6, as in Phase 1.

---

### Phase 3: Fan the rubric reference out across the nine core-group research agents [COMPLETED]

**Goal**: Nine research agents carry the canonical rubric paragraph verbatim and require `next`
in their own metadata-writing stage.

**Tasks**:
- [x] For each of the nine files below, insert the Phase 1 canonical paragraph VERBATIM (copied
      from the fragment, never retyped) in the agent's contract/context-reference area, and add
      a `next`-emission requirement to that agent's own "Write Metadata File" / Stage-7-equivalent
      section and to its MUST-DO list.
- [x] The `next` requirement names the key, the five-value research set by reference to
      `context/contracts/route-verdict.md` (never a restated list in the agent file), the
      `{verdict, rationale, evidence[]}` payload shape, and the condition that it is written on a
      completed round (`status: "researched"`).
- [x] Re-read each file immediately before editing it.
- [x] Use a unique `old_string` per `Edit` call; never reconstruct a file from string slices.
- [x] Commit per green sub-step rather than batching the nine files into one commit.

The nine files (AGENTS_ROOT-relative, the same grouping
`BOUNDED_WAIT_RESEARCH_IN_SCOPE_RELATIVE_PATHS` already records, chosen for reviewability only —
the edit does not differ between the two fan-out phases):
`books/agents/books-research-agent.md`, `core/agents/general-research-agent.md`,
`cslib/agents/cslib-research-agent.md`, `nix/agents/nix-research-agent.md`,
`nvim/agents/neovim-research-agent.md`, `python/agents/python-research-agent.md`,
`rust/agents/rust-research-agent.md`, `web/agents/web-research-agent.md`,
`z3/agents/z3-research-agent.md`.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `lint-agent-contracts.sh` sets `AGENTS_ROOT="$REPO_ROOT/agent-system/extensions"`,
so it reads these source-store files directly and is the only check in the repository that
inspects agent-file prose — nothing cheaper covers it and nothing wider is implicated by a
markdown-only edit to nine agent files. `suite_selection_select`, run once over this phase's
whole declared path set, returns `test-lint-agent-contracts.sh` plus `test-lit-pipeline.sh`,
`test-orchestrate-cycle-postflight.sh` and `test-validate-artifact.sh`; all three are run
explicitly in the criteria below rather than left implicit.

**Scope Hypothesis**: these nine files are asserted to be exactly the Check-M in-scope subset of
the 19-file population, and each is asserted to contain a distinct "Write Metadata File" /
Stage-7-equivalent section to attach the `next` requirement to. Confirm at implementation time by
grepping each file for its own metadata-writing heading before editing; if an agent has no such
section, attach the requirement to its terminal-metadata/MUST-DO section instead and record which
file differed.

**Files to modify**:
- `agent-system/extensions/books/agents/books-research-agent.md` - rubric paragraph + `next` requirement
- `agent-system/extensions/core/agents/general-research-agent.md` - same
- `agent-system/extensions/cslib/agents/cslib-research-agent.md` - same
- `agent-system/extensions/nix/agents/nix-research-agent.md` - same
- `agent-system/extensions/nvim/agents/neovim-research-agent.md` - same
- `agent-system/extensions/python/agents/python-research-agent.md` - same
- `agent-system/extensions/rust/agents/rust-research-agent.md` - same
- `agent-system/extensions/web/agents/web-research-agent.md` - same
- `agent-system/extensions/z3/agents/z3-research-agent.md` - same

**Verification**:
- For each of the nine files, `grep -qF '<anchor>' <file>` succeeds and `grep -c '"next"' <file>`
  is at least 1.
- `timeout 300 bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` exits 0
  with 0 failures (measured starting baseline: 522 passed / 12 warnings / 0 failed — the
  pre-existing 12 warnings are not this task's scope and the criterion is 0 NEW failures against
  that baseline). Check Q does not exist yet at this phase, so this run proves only that the
  paragraph insertions broke no existing check.
- `timeout 900 bash .claude/scripts/tests/run-all.sh --only test-lint-agent-contracts.sh,test-lit-pipeline.sh,test-orchestrate-cycle-postflight.sh,test-validate-artifact.sh`
  exits 0 with 0 NEW failures relative to `scripts/tests/known-failures.txt`.
- Gate 5 deferred by name to Phase 6.

---

### Phase 4: Fan the rubric reference out across the remaining ten research agents [COMPLETED]

**Goal**: The other ten in-scope research agents carry the same paragraph and the same `next`
requirement; the two excluded agents are left untouched.

**Tasks**:
- [x] Apply the identical edit shape as Phase 3 to the ten files below, re-reading each
      immediately before editing and committing per green sub-step.
- [x] Leave `founder/agents/deck-research-agent.md` and `present/agents/slides-research-agent.md`
      UNEDITED. They are the recorded exclusions; adding the `next` requirement to either would
      produce a return that the existing Check 7 wrong-phase rule rejects.
- [x] After the ten edits, re-run the population glob and confirm the arithmetic holds: 21 glob
      matches, 19 carrying the anchor, 2 not carrying it and both being the named exclusions.

The ten files (AGENTS_ROOT-relative): `cslib/agents/pr-review-research-agent.md`,
`epidemiology/agents/epi-research-agent.md`, `formal/agents/formal-research-agent.md`,
`formal/agents/logic-research-agent.md`, `formal/agents/math-research-agent.md`,
`formal/agents/physics-research-agent.md`, `latex/agents/latex-research-agent.md`,
`lean/agents/lean-research-agent.md`, `typescript/agents/typescript-research-agent.md`,
`typst/agents/typst-research-agent.md`.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: same as Phase 3 — `lint-agent-contracts.sh` reads these source-store
agent files directly via `AGENTS_ROOT` and is the only check over agent-file prose.
`suite_selection_select`, run once over this phase's whole declared path set, returns
`test-lint-agent-contracts.sh` plus `__FULL_SWEEP__`; the sentinel is the honesty case for the
several agent files in this group that map to no suite at all, not a cross-cutting surface a
cheaper tier is hiding.

**Scope Hypothesis**: these ten are asserted to be exactly the complement of Phase 3's nine and
the two recorded exclusions within the 21-file glob (9 + 10 + 2 = 21). Confirm at implementation
time by re-running `find agent-system/extensions -path '*/agents/*research*agent.md' | sort` and
diffing against the three lists; if the glob returns a count other than 21, stop and classify the
new file explicitly rather than guessing which group it belongs to.

**Files to modify**:
- `agent-system/extensions/cslib/agents/pr-review-research-agent.md` - rubric paragraph + `next` requirement
- `agent-system/extensions/epidemiology/agents/epi-research-agent.md` - same
- `agent-system/extensions/formal/agents/formal-research-agent.md` - same
- `agent-system/extensions/formal/agents/logic-research-agent.md` - same
- `agent-system/extensions/formal/agents/math-research-agent.md` - same
- `agent-system/extensions/formal/agents/physics-research-agent.md` - same
- `agent-system/extensions/latex/agents/latex-research-agent.md` - same
- `agent-system/extensions/lean/agents/lean-research-agent.md` - same
- `agent-system/extensions/typescript/agents/typescript-research-agent.md` - same
- `agent-system/extensions/typst/agents/typst-research-agent.md` - same

**Verification**:
- `find agent-system/extensions -path '*/agents/*research*agent.md' | xargs grep -lF '<anchor>' | wc -l`
  returns 19, and the two files NOT in that list are exactly
  `founder/agents/deck-research-agent.md` and `present/agents/slides-research-agent.md`.
- `timeout 300 bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` exits 0
  with 0 failures (0 NEW failures against the measured 522/12/0 baseline).
- Gate 5 deferred by name to Phase 6.

---

### Phase 5: Static lint check Q, its recorded exclusions, and its fixtures [COMPLETED]

**Goal**: `lint-agent-contracts.sh` fails any `*research*agent.md` that does not carry the
rubric paragraph, except the two recorded exclusions, and `test-lint-agent-contracts.sh` pins
that behavior.

**Tasks**:
- [x] Add `RESEARCH_ROUTE_RUBRIC_FRAGMENT="$REPO_ROOT/agent-system/extensions/core/context/contracts/research-route-rubric.md"`
      beside the five existing `*_FRAGMENT` declarations.
- [x] Add `CHECK_Q_EXCLUDED_RELATIVE_PATHS` with the two entries, each carrying its own measured
      per-file reason as a comment (its documented `delegation_path[1]` is `deck` / `slides`, so
      the validator's research gate never sees it and a `next` it emitted would be rejected by
      Check 7's wrong-phase rule) — never "see above" as the whole justification, matching
      `CHECK_M_EXCLUDED_RELATIVE_PATHS`'s own convention.
- [x] Add `check_q_research_route_rubric_reference()`: bail with a `log_fail` if the fragment
      file is missing; extract the anchor at runtime with `grep -F ... | head -n1 || true` (the
      trailing `|| true` is load-bearing under `set -euo pipefail`, as Check O's own comment
      records); `log_fail` if the anchor comes back empty; then enumerate the population with
      `_check_n_enumerate '*research*agent.md'`, skipping recorded exclusions with a `log_info`
      and whole-file `grep -qF`-ing the rest.
- [x] Assert each exclusion entry still names an existing file, and fail if an excluded file now
      carries the anchor (the recorded exception no longer holds) — mirroring Check J's own
      stale-exclusion guard.
- [x] Register `check_q_research_route_rubric_reference` in `main()` after
      `check_p_dispatch_freshness_precheck`.
- [x] Add a header comment recording why the population is derived from the glob rather than
      curated, and why Check N therefore needs no fourth completeness net — the same reasoning
      Check O's header already records for itself.
- [x] Add fixtures to `scripts/tests/test-lint-agent-contracts.sh`: a positive FAIL (an in-scope
      research-agent fixture missing the paragraph), a near-miss paraphrase FAIL (proving the
      match is verbatim, not loose), an explicit PASS for a conforming fixture, a recorded-exclusion
      skip assertion, and a fragment-missing assertion against the bare scratch tree.
- [x] Repair any pre-existing fixture in that suite whose assertion is "produces no FAIL at all" *(completed: ran the suite after Check Q landed and confirmed, by inspection, that no pre-existing "no FAIL at all" fixture matches `*research*agent.md` -- 73/0 baseline unchanged, no repair needed)*
      and which would newly fail Check Q. That suite's own header documents this exact repair
      obligation for Checks E, L and P; this is in-scope work for this phase, not a follow-up.

**Timing**: 1.5 hours

**Depends on**: 3, 4

**Verification Tier**: local

**Tier Justification**: `test-lint-agent-contracts.sh` is the dedicated fixture suite for this
exact script (it runs the real lint against a scratch `REPO_ROOT` and asserts on exit code and
specific `[FAIL]`/`[PASS]` lines), and `lint-shellcheck.sh` narrowed to the two edited scripts
covers the shell-correctness surface — together they cover this phase's whole edit.
`suite_selection_select`, run once over this phase's whole declared path set, additionally
returns `test-askuserquestion-rehome.sh`, `test-deploy-baseline-lib.sh`,
`test-gate-cache-equivalence.sh`, `test-gate-cache-lib.sh`,
`test-lint-agent-contracts-await-notification.sh`,
`test-lint-agent-contracts-blockers-admission.sh`,
`test-lint-agent-contracts-handoff-section.sh`, `test-lint-agent-contracts-heartbeat.sh`,
`test-run-all-selection.sh`, `test-suite-selection-data-shape.sh` and
`test-verify-deploy-context-budget.sh` — the four sibling per-check suites for this same lint
plus the gate-cache and suite-selection surfaces that cache this lint's result; all eleven are
run explicitly in the criteria below rather than left implicit.

**True-read mechanism**: the suite and the lint are both invoked directly against source-store
paths — `test-lint-agent-contracts.sh` is run from
`agent-system/extensions/core/scripts/tests/` and the lint it exercises resolves
`AGENTS_ROOT="$REPO_ROOT/agent-system/extensions"`; `lint-shellcheck.sh` is given the two edited
source-store paths as explicit positional arguments, which it walks directly rather than falling
back to its default tracked-file scan. No criterion in this phase reads `.claude/**`.

**Scope Hypothesis**: the fixture-repair set is asserted to be the research-agent fixtures in
`test-lint-agent-contracts.sh` that carry a "no FAIL whatsoever" assertion
(`nix-research-agent.md`, `rust-research-agent.md`, `pr-review-research-agent.md` and
`rogue-widget-research-agent.md` are the candidates visible at plan time). Confirm at
implementation time by running the suite after Check Q lands and reading the actual failures,
rather than pre-repairing from this list.

**Files to modify**:
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` - new fragment constant,
  the Check Q exclusion array, the Check Q function itself, and its registration in the main
  dispatcher
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` - Check Q fixtures
  plus the repair of any pre-existing fixture Check Q newly fails

**Verification**:
- `timeout 400 bash agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh`
  exits 0 with 0 failures and a passed count of at least 78 (measured starting baseline: 73
  passed / 0 failed; the five new Check Q assertions raise it).
- `timeout 300 bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` exits 0
  with 0 failures, Check Q reporting 19 passes and 2 recorded-exclusion skips (0 NEW failures
  against the measured 522/12/0 baseline).
- `timeout 120 bash .claude/scripts/lint-shellcheck.sh agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh`
  reports no new findings.
- `timeout 1500 bash .claude/scripts/tests/run-all.sh --only test-askuserquestion-rehome.sh,test-deploy-baseline-lib.sh,test-gate-cache-equivalence.sh,test-gate-cache-lib.sh,test-lint-agent-contracts-await-notification.sh,test-lint-agent-contracts-blockers-admission.sh,test-lint-agent-contracts-handoff-section.sh,test-lint-agent-contracts-heartbeat.sh,test-run-all-selection.sh,test-suite-selection-data-shape.sh,test-verify-deploy-context-budget.sh`
  exits 0 with 0 NEW failures relative to `scripts/tests/known-failures.txt`.
  `test-gate-cache-equivalence.sh` is a registered known failure there (load-sensitive /
  timeout-prone), so its `(EXPECTED)` tag is accepted — but an `(EXPECTED)` tag asserts only a
  basename match against that registry, never that this run's failure has the registered cause,
  so read its actual output before accepting it.
- Gate 5 deferred by name to Phase 6.

---

### Phase 6: Redeploy and verify [COMPLETED]

**Goal**: The source-store changes are deployed, the deployed-vs-source drift gate is clean, and
the suites measured green at the starting commit are still green.

**Tasks**:
- [x] Run `timeout 540 bash .claude/scripts/deploy-headless.sh` with the Bash tool `timeout`
      parameter raised to 600000 ms (NOT its 120000 ms default), in the FOREGROUND — no `nohup`,
      no `&`. This is the bounded-wait idiom `generate-context-line-counts.sh`'s own refusal
      message prints verbatim.
- [x] Confirm the deploy is clean and that the new rubric landed at
      `.claude/context/contracts/research-route-rubric.md` with an index entry in
      `.claude/context/index.json`.
- [x] Run the gate set below and triage every failure against the recorded starting baselines
      before treating it as a regression; per this dispatch's Territory block, an unexpected
      failure in a file outside this task's `file_scope` may be a sibling's in-flight edit.
- [x] Under `/orchestrate`, the complete gate battery is owed once per orchestration invocation
      and is discharged at the orchestration close (Move 4). This phase runs the scoped
      touched-path checks below and defers the complete battery there by name; it does not
      invoke the full battery as its own criterion. A standalone, non-orchestrated run of this
      plan runs the complete set directly instead.

**Timing**: 1.0 hours

**Depends on**: 2, 5

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; the
  reserved sentinel is declared so two otherwise-disjoint-scope tasks that would each regenerate
  the entire deployed tree are serialized by the batch-admission `whole_tree_claim` dimension

**Verification**:
- `deploy-headless.sh` exits 0. *(discharged baseline-relative: measured exit 3
  (`RESULT=landed_verify_red`) — the deploy itself landed cleanly and 41 of 42 fast-gate checks
  passed; the sole failure is gate 20's pre-existing eager-load-over-baseline condition, the same
  one the next bullet documents and discharges baseline-relative. `deploy-headless.sh`'s own exit
  contract (its header comment) defines exit 3 as exactly "landed, but verify-deploy.sh reported
  one or more failures" — distinct from exit 1/2 ("deploy did not land"). No new fast-gate failure
  was introduced by this task.)*
- `timeout 300 bash .claude/scripts/verify-deploy.sh --only-gate 5` passes — the
  deployed-vs-source content-hash parity gate every earlier phase deferred to this one by name.
  Measured PASS at the starting commit, so an absolute clean pass is the right criterion here.
- `timeout 300 bash .claude/scripts/verify-deploy.sh --only-gate 3,6` passes (doc-lint; agent
  contracts lint including the new Check Q). Both measured PASS at the starting commit.
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0, all entries exact.
- `timeout 600 bash .claude/scripts/tests/run-all.sh --only test-validate-return-meta.sh,test-lint-agent-contracts.sh`
  exits 0 with 0 NEW failures.
- `timeout 300 bash .claude/scripts/verify-deploy.sh --only-gate 20`: the criterion is
  baseline-relative, not a clean pass. Gate 20 is RED at the starting commit c01ccafac with an
  eager-load total of 75398 B against a recorded baseline of 72700 B. This phase's criterion is
  that the reported eager-load total is no greater than 75398 B — this task's only new context
  file is `on_demand: true` and should move the figure not at all.
- The complete gate battery (`verify-deploy.sh` with no `--only-gate`, and
  `tests/run-all.sh` unnarrowed) is deferred by name to the orchestration close, where it is owed
  once per invocation.

---

## Testing & Validation

- [x] `test-validate-return-meta.sh`: exit 0, 0 failures, >= 68 passed (baseline 63/0).
- [x] `test-lint-agent-contracts.sh`: exit 0, 0 failures, >= 78 passed (baseline 73/0).
- [x] `lint-agent-contracts.sh`: exit 0, 0 failures (baseline 522 passed / 12 warnings / 0 failed).
- [x] `generate-context-line-counts.sh --check`: exit 0, all entries exact (baseline 605/605).
- [x] `verify-deploy.sh --only-gate 3,5,6`: all pass (3 and 5 measured PASS at the starting commit;
      6 is the lint above).
- [x] `verify-deploy.sh --only-gate 20`: eager-load total <= the measured starting 75398 B
      (gate itself pre-existing RED, not this task's scope).
- [x] `lint-shellcheck.sh` over the three edited shell scripts: no new findings.
- [x] Population arithmetic: 21 glob matches, 19 carrying the rubric anchor, 2 recorded
      exclusions.
- [x] Each of the five research-round verdict values is exercised by a fixture (the existing
      cases 23-27) and the new presence requirement by its own fixture.

## Artifacts & Outputs

- `agent-system/extensions/core/context/contracts/research-route-rubric.md` (new)
- One new entry in `agent-system/extensions/core/index-entries.json`
- Check 8 in `agent-system/extensions/core/scripts/validate-return-meta.sh`
- Check Q in `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh`
- New fixture cases in `test-validate-return-meta.sh` and `test-lint-agent-contracts.sh`
- Rubric reference plus `next` requirement in 19 research-agent definitions
- A redeployed `.claude/**` tree

## Rollback/Contingency

Every phase is a small, independently revertable set of source-store edits, committed per green
sub-step, so the recovery unit is a single commit revert followed by a redeploy — not a
whole-task rollback. If a defensive checkpoint is wanted before the Phase 5 fixture repair (the
one phase expected to make a suite transiently red), use
`bash .claude/scripts/git-snapshot.sh 778 --no-revert`, which is durable without reverting the
working tree; the bare reverting form is for a genuine rollback only and must never be used as a
routine checkpoint on this shared tree. If Check Q proves to require more fixture repair than
Phase 5's budget allows, the recoverable intermediate state is Phases 1-4 landed (rubric, agent
fan-out, validator check — the DONE WHEN clause's substantive requirements) with Check Q's
registration in `main()` withheld, leaving the static lint as the only outstanding piece.
