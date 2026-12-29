# Research Report: Task #928

**Task**: 928 - Add `scribe-agent` and a per-task postflight documentation pass
**Started**: 2026-12-27T07:17:01Z
**Completed**: 2026-12-27
**Effort**: medium
**Dependencies**: None (task 927's `scribe-prose.md` contract already landed; task 933/929 are
concurrent siblings in adjacent but non-overlapping territory — see Risks)
**Sources/Inputs**: Codebase exploration (agent-system/extensions/core and git source stores),
existing scribe-prose contract, doc-layer registry library, aux-dispatch infrastructure,
agent-frontmatter standard, slice PR-body mechanics
**Artifacts**: specs/928_add_scribeagent_and_a_pertask_postflight_documenta/reports/01_scribe-agent-postflight-pass.md
**Standards**: report-format.md, subagent-return.md, source-store-deploy-boundary.md

## Executive Summary

- The two hardest-looking pieces of this task already exist and need no new design: the
  doc-layer registry (`scripts/lib/doc-layers-lib.sh`, `doc_layers_resolve`/`doc_layers_match`)
  and the prose contract for commit/PR/comment text (`context/contracts/scribe-prose.md`,
  `scripts/lib/scribe-prose-patterns.sh`, built by the predecessor task). Task 928's job is to
  build the three missing consumers on top of these: `scribe-agent`, `skill-scribe`, and
  `/scribe`, plus the single mechanically-anchored postflight call site.
- The cleanest mechanical anchor for "dispatched once per task" is the existing
  `aux_pending[task]` → `aux_dispatch[]` seam (`orchestrate-cycle-postflight.sh` writes the
  former; `orchestrate-cycle-plan.sh` + `orchestrate-build-aux-dispatch.sh` turn it into the
  latter next cycle). This is the same idiom `divergence-audit`/`drift-inspection`/
  `blocker-research`/`probe` already use for "fixed-agent, never task-type-routed, dispatched
  from postflight, cost nothing when not triggered."
- Recommend `model: sonnet` for `scribe-agent` — the comparison corpus of every other agent that
  reconciles output against an already-written standard and drafts prose (not one that must
  itself originate judgment about priorities or architecture) is uniformly sonnet; `opus` is
  reserved for agents like `roadmap-agent`/`meta-builder-agent`/`reviser-agent` that decide
  structure, not agents that execute a declared reconciliation.
- The open "how does a draft reach `/slice`'s own PR body" question has a concrete, low-risk
  answer: `/slice`'s `ss_write_pr_body_if_absent()` already treats
  `specs/.orchestration/slices/<series_id>/<id>.md` as write-once and never overwrites an
  existing file there. The scribe should never write directly into that path (the series/slice
  id does not exist yet at task-completion time), but a task-level scribe draft can become the
  single upstream input that function reads before falling back to its own milestone-derived
  synthesis — see Findings below for the concrete seam and the scope boundary against task 933.

## Context & Scope

Researched: what already exists in the source store that this task should build on rather than
duplicate (doc-layer registry, prose contract, postflight dispatch idioms, model-tier
convention, artifact-path convention, slice PR-body mechanics); and the four items the dispatch
marks `OPEN FOR RESEARCH` (postflight sequencing, model tier, draft artifact path/format, cost
ceiling). Out of scope: writing the actual `scribe-agent.md`, `skill-scribe/SKILL.md`,
`commands/scribe.md`, or any manifest/CLAUDE.md edit — this is a research round; implementation
is a later phase. Also out of scope: editing `agent-system/extensions/git/scripts/slice-series.sh`
or any `git` extension file — concurrent sibling task 933 holds adjacent git-extension territory
this cycle (see Risks).

## Findings

### Codebase Patterns

**The doc-layer registry is already fully built and already has one consumer (lint-only).**
`agent-system/extensions/core/scripts/lib/doc-layers-lib.sh` exposes `doc_layers_resolve()`
(reads every loaded extension's `manifest.json` `documentation` block into one TAB-separated
registry: `manifest, ext_name, layer_id, paths, relative_to, standard, trigger, lint,
lint_tier`) and `doc_layers_match()` (filters that registry against a set of changed paths using
bash glob matching, the same idiom `validate-artifact.sh`'s `coupled_generated_surfaces`
consumer already uses for `trigger_glob`). Its only current caller is
`scripts/check-extension-docs.sh` (a lint-time validator, not a postflight dispatcher). Core's
own `manifest.json` already declares five layers today: `readme-extension-md`, `docs-tree`,
`context-tree`, `generated-claudemd` (all `lint_tier: blocking`, lint=`check-extension-docs.sh`),
and `specs-artifacts` (no lint, `standard` is the two no-task-references/no-record-versioning
rule files). No other loaded extension's manifest declares a `documentation` block yet. This
means: task 928's "mechanical pre-check matches the task's changed paths against the doc-layer
registry" step is `doc_layers_resolve | doc_layers_match "${changed_paths[@]}"` verbatim — no new
registry format needs inventing, and the changed-paths input is whatever the postflight
transition already has on hand (the task's own `file_scope`, or a `git diff` of files touched
since dispatch start, mirroring how `run-task-observers.sh`/`postflight-sapience-notes.sh` are
each handed already-resolved inputs rather than re-deriving them).

**The `aux_pending`/`aux_dispatch` seam is the existing idiom for "postflight decides, next
cycle dispatches a fixed, non-task-type-routed agent."** `orchestrate-cycle-postflight.sh`
already writes `aux_pending[task] = {kind: "...", ...}` for four kinds today
(`divergence-audit`, `drift-inspection`, `blocker-research`, `probe`); `orchestrate-cycle-plan.sh`
reads it next cycle and, via `orchestrate-build-aux-dispatch.sh`, resolves a **fixed agent per
kind** (never task-type-routed — stated as a hard MUST NOT in that script's own header) and
writes `specs/{NNN}_{slug}/.dispatch/{seq}-aux-{kind}.md` plus an `aux_dispatch[]` row the batch
engine then dispatches like any other row. `orchestrate-build-aux-dispatch.sh`'s `kind` argument
is a closed five-member case statement
(`drift-inspection|blocker-research|plan-revision|divergence-audit|probe`); adding a sixth,
`scribe-pass`, with a fixed `agent="scribe-agent"`, is a minimal, structurally-identical
extension of an already-proven pattern, not a new mechanism. The prompt built for this kind
would forward the due-layers list (whatever `doc_layers_match` returned) the same way
`divergence-audit`'s prompt forwards `--target`/`--verbatim-goal`.

Two consequences worth flagging for the plan phase:
- This seam is inherently **next-cycle**, not synchronous-within-the-same-postflight-call like
  `postflight-sapience-notes.sh` (which only issues an HTTP call, not an LLM dispatch, so it can
  run inline). A task that completes via this path transitions to `[COMPLETED]` in the SAME
  postflight call that discovers a layer is due; the scribe dispatch itself necessarily happens
  afterward, on the next `/orchestrate` cycle. The dispatch description's "at the
  `[IMPLEMENTING]` -> `[COMPLETED]` transition... a mechanical pre-check" is satisfied by the
  pre-check running exactly there (same call, same transition); "the pass runs" (the actual
  agent dispatch) running one cycle later is consistent with every existing aux-dispatch
  precedent and should be stated as such in the plan rather than attempted as a synchronous
  in-transition LLM call, which no existing postflight script does and which would require
  blocking the transition's own exit on a full agent dispatch — a materially riskier design than
  reusing the proven seam.
- `orchestrate-cycle-plan.sh`'s per-kind escalation-cap machinery
  (`MAX_BLOCKER_ESCALATIONS`/`MAX_DRIFT_INSPECTIONS`/`MAX_PROBES`, `*_escalation_count` maps) is
  built for kinds that can be **re-triggered** (a blocker-research that didn't resolve gets
  re-escalated). `scribe-pass` has no retry story in the task description — "a failed or
  timed-out scribe pass never blocks a task's completion; it is logged... and reported" — so it
  should NOT reuse that escalation-cap machinery; it is dispatched at most once per
  `aux_pending` write and, on failure, simply logged via `issue-record.sh`, never re-queued.

**Both completion paths funnel through the same transition call.** `docs/architecture/
task-status-model.md`'s `postflight:pr_ready -> completed` mapping (cited in the deployed
`.claude/CLAUDE.md`'s Status Markers section) means the `[PR READY] -> [COMPLETED]` path and the
planless-direct `[IMPLEMENTING] -> [COMPLETED]` path both resolve through
`update-task-status.sh postflight`'s shared machinery — there is one real transition site to
instrument, not two to keep in sync, which matches the task description's "runs on both
completion paths" requirement without needing a second call site.

### Model Tier (agent-frontmatter-standard.md)

Surveyed every agent file's `model:` frontmatter across all loaded extensions (grep across
`agent-system/extensions/*/agents/*.md`). The split is sharp and consistent: `opus` is used only
by agents whose job is to **originate** structure or judgment with no prior standard to check
against — `meta-builder-agent`, `planner-agent`, `reviser-agent`, `roadmap-agent`, plus every
`*-research-agent` for a domain with inherently open-ended literature search
(`cslib-research-agent`, `formal-research-agent`, `logic-research-agent`, `math-research-agent`,
`physics-research-agent`, `legal-analysis-agent`, `legal-council-agent`, `lean-research-agent`,
`lean-implementation-agent`). Every agent whose job is to **reconcile output against an
already-declared standard** and write conforming prose — every `*-implementation-agent`,
`code-reviewer-agent`, `scout-agent`, `spawn-agent`, `cslib-vet-agent` — is `sonnet`.
`scribe-agent`'s stated job ("reconciles each due layer against the standard the layer
declares," "runs the layer's own lint," "writes DRAFT... text under the prose contract") is
squarely the second category: every layer it will touch already names its own governing
standard file (`doc_layers_resolve`'s `standard` field) and its own lint (`lint`/`lint_tier`), and
`context/contracts/scribe-prose.md` already states exactly what the drafted PR-body/comment text
must say. There is no open architectural judgment left for the agent to originate — it is
executing a reconciliation whose correctness criteria are already written down. **Recommend
`model: sonnet`**, consistent with the dominant pattern and cheaper for a pass that is meant to
cost "no agent call" when nothing is due and a bounded one when something is.

### Draft Artifact Path and Format (artifact-formats.md)

`artifact-formats.md`'s versioned-artifact system (`MM_{short-slug}.md`, one shared sequence
number per round, `type` drawn from a closed enum currently `report|plan|summary|implementation|
handoff` per `return-metadata-file.md`) is built around the research/plan/implement lifecycle,
not a completion-time side-channel draft. Two live precedents show a task directory already
holds content outside that versioned-artifacts system without issue: `handoffs/` (free-form,
timestamped, read by a resuming dispatch, never entered into `artifacts[]`) and `records/`
(machine-written JSONL logs such as `close-battery-red.jsonl`, likewise outside `artifacts[]`).
**Recommend**: scribe drafts land under a new sibling directory,
`specs/{NNN}_{SLUG}/scribe/` — e.g. `scribe/pr-body.md` for the draft PR/MR body and
`scribe/comments/NN-{slug}.md` for each drafted comment — following the same "task-directory
convention outside the versioned-artifacts enum" precedent as `handoffs/`/`records/`, rather than
extending the `type` enum (which would also require updating every reader that switches on it:
TODO.md's artifact-link renderer, `return-metadata-file.md`'s schema, and the append-only/
same-type-supersession logic in `state-management.md`). This keeps the change surface to "one new
conventional subdirectory," not a schema migration.

### Reaching `/slice`'s Own PR-Body File Without a Second Source of Truth

`agent-system/extensions/git/scripts/slice-series.sh`'s `ss_write_pr_body_if_absent()` (around
line 2239) writes `specs/.orchestration/slices/<series_id>/<id>.md` **only if that file does not
already exist** — "an existing body is left untouched (it is editable until the request is
opened)." Absent a pre-existing file, it synthesizes a body mechanically from the roadmap
milestone's own title/aim/gate and member task titles — "no agent dispatch, no model call, no
summarization." This is precisely the seam the dispatch's "without a second source of truth"
language is pointing at: the series/slice id does not exist at task-completion time (it is
minted later, by the human running `/slice`, and can span multiple tasks), so the scribe cannot
write directly into `specs/.orchestration/slices/**`. But `ss_write_pr_body_if_absent()` already
refuses to overwrite a pre-existing file at that path — meaning a **small, additive** read-path
change there (check each member task's own `specs/{NNN}_{SLUG}/scribe/pr-body.md`, when present,
and fold it into the body instead of falling through to the milestone-only synthesis) would let
the scribe's task-level draft become the actual upstream input for the one real PR-body file
`/slice` opens, with no second file that could diverge from what actually gets published. This
avoids inventing any new "draft register" and keeps the existing write-once guarantee intact.

**Scope note**: `slice-series.sh` is NOT listed in task 933's (concurrent sibling, this same
cycle) declared `file_scope` (which touches `commands/please.md`, `commands/slice.md`,
`context/contracts/slice-greenness-check.md`, `context/contracts/slice-landing-modes.md`,
`hooks/please-grant.sh`, and related test/lib files — never `scripts/slice-series.sh` itself), so
a future task implementing the read-path addition above would not collide with 933's current
territory. This task (928) should NOT attempt that `slice-series.sh` edit itself, though — it is
one more moving part than the DONE WHEN bar requires, and doing it in the same task that builds
`scribe-agent` from scratch risks spreading this task's own territory into the `git` extension's
space during a cycle where a sibling is already editing adjacent files there. **Recommend**:
state the hand-off contract (the `scribe/pr-body.md` path and its content shape) as this task's
deliverable, and record the `slice-series.sh` consumption step as explicit follow-up work for a
later task, not as part of 928's own DONE WHEN.

### Postflight Sequencing (relative to observers and sapience notes)

`orchestrate-cycle-postflight.sh`'s own header enumerates its WORK items in order; item (m) is
`dispatch-metrics.sh`, item (n) is `run-task-observers.sh`, explicitly sited "AFTER (m)'s
dispatch-metrics.sh call" because observers need to read "this dispatch's already-written
issue-log and metrics records." `postflight-sapience-notes.sh` is called "at the `[IMPLEMENTING]`
-> `[COMPLETED]` transition, on both completion paths" per its own header — the same transition
language task 928's dispatch uses for the scribe pass. Both sapience notes and the scribe
pre-check are reads of the completing dispatch's own `.return-meta.json`/changed-paths state, and
neither depends on the other's output. **Recommend**: site the scribe pre-check (the
`doc_layers_match` call and the `aux_pending[task]` write) immediately alongside the sapience-notes
call, both still after (m)/(n) so every record the scribe pass might later want to read
(issue-log, metrics, sapience notes already posted) is already on disk — order between the two
siblings themselves does not matter since neither reads the other, but both should stay after
the observer/metrics writes for the same "read a complete record" reason `run-task-observers.sh`
states for its own position.

### Per-Task Cost Ceiling

No existing single-agent-dispatch cost ceiling in this codebase caps *work within one dispatch*
by task-content size — the closest things found are RE-TRIGGER caps
(`MAX_BLOCKER_ESCALATIONS`, `MAX_DRIFT_INSPECTIONS`, `MAX_PROBES`), which bound how many times a
kind is re-queued across cycles, not how much a single dispatch may do. Since `scribe-pass` is
explicitly not re-triggered (see above), that family doesn't apply. The one frontmatter-level
lever that does exist for bounding a single dispatch's own work is `maxTurns` (agent-frontmatter
standard table, status "Unverified" but documented as "Maximum agentic turns before the agent is
stopped"). **Recommend**: carry this open item into the plan phase as a concrete choice between
(a) a `maxTurns` frontmatter cap on `scribe-agent` itself, and (b) a due-layer-count cap enforced
by the dispatch prompt (e.g., reconcile at most N due layers per pass, logging the remainder as a
follow-up issue) — this task's research did not find a measured precedent to settle which is
better, so it is flagged rather than resolved here.

### Generated/Derived Companion Surfaces

- **`.claude/CLAUDE.md`** (repo root, deployed) is wholly generated from every loaded
  extension's `merge-sources/claudemd.md` (hand-authored) via `merge_targets.claudemd`; it
  carries the explicit header "generated automatically... Do not edit directly." Registering
  `/scribe` and `skill-scribe` means adding one row to core's own
  `agent-system/extensions/core/merge-sources/claudemd.md` Command Reference table (mirroring the
  existing `/roadmap`/`/spawn` rows at lines 115/117) and one row to its Skill-to-Agent Mapping
  table (mirroring `skill-roadmap | roadmap-agent` at line 170) — never editing the deployed
  `.claude/CLAUDE.md` directly, consistent with `rules/source-store-deploy-boundary.md`.
- **`.claude/context/index.json`** is generated from every extension's hand-authored
  `index-entries.json` (`merge_targets.index`). If this task adds any new context/doc file for
  the scribe pass (e.g. a pattern doc explaining the `aux_pending` `scribe-pass` kind), it must
  register a new `index-entries.json` entry at the source-store level; `context/index.json`
  itself is pure generation with no hand-authored sub-region to preserve.
- **`agent-system/extensions/core/manifest.json`**'s `provides.agents`/`provides.skills`/
  `provides.commands` arrays are flat filename lists (confirmed by inspection: `roadmap-agent.md`
  and `spawn-agent.md` are NOT present in `routing_agents` — only in `provides` — since neither
  is task-type-routed). `scribe-agent.md`, `skill-scribe`, and `scribe.md` need the same
  flat-list registration and, like `roadmap-agent`/`spawn-agent`, no `routing_agents` entry at
  all, since the scribe is dispatched by fixed kind through the aux-dispatch seam, never by
  task-type.
- `scripts/lint/lint-agent-contracts.sh`'s `SUPPORTED_KEYS` and `docs/templates/agent-template.md`
  are hand-maintained, not generated — unaffected unless this task introduces a genuinely new
  frontmatter field (it does not; `model`/`tools` suffice).

## Recommendations

1. Add a sixth `kind` (`scribe-pass`) to `orchestrate-build-aux-dispatch.sh`'s closed case
   statement, fixed `agent="scribe-agent"`, no task-type routing — structurally identical to the
   existing four kinds, forwarding the due-layers list `doc_layers_match` already computes.
2. Site the mechanical pre-check (`doc_layers_resolve | doc_layers_match "${changed_paths[@]}"`,
   writing `aux_pending[task] = {kind: "scribe-pass", due_layers: [...]}` only when non-empty)
   inside `orchestrate-cycle-postflight.sh`, alongside (not necessarily before or after)
   `postflight-sapience-notes.sh`'s call, both after items (m)/(n) in that script's existing
   ordering.
3. `model: sonnet` for `scribe-agent`, consistent with every other reconcile-against-a-declared-
   standard agent in this codebase; `opus` is reserved for agents that originate structure.
4. Draft PR-body/comment artifacts land at `specs/{NNN}_{SLUG}/scribe/pr-body.md` and
   `scribe/comments/NN-{slug}.md` — a new conventional subdirectory outside the versioned
   `artifacts[]` enum, following the `handoffs/`/`records/` precedent rather than a schema
   migration.
5. Do not touch `slice-series.sh` in this task. State the hand-off contract (the `scribe/`
   directory shape) as the deliverable and record the `ss_write_pr_body_if_absent()` consumption
   step as explicit follow-up work, avoiding territory overlap with concurrent sibling task 933.
6. Carry the per-task cost ceiling forward as an explicit plan-phase decision between a
   `maxTurns` frontmatter cap and a due-layer-count cap in the dispatch prompt; no existing
   precedent settles which is preferable.
7. `scribe-pass` must NOT reuse the `MAX_BLOCKER_ESCALATIONS`-style escalation-cap machinery —
   it is dispatched at most once per `aux_pending` write and never re-queued on failure, per the
   task description's own "never blocks... logged and reported" clause.
8. Before any implementation edit, measure and record `bash .claude/scripts/verify-deploy.sh`'s
   current baseline exit/finding count (the task's own DONE WHEN bar requires "no worse than its
   pre-change baseline, measured and recorded before any edit") — this is an implementation-phase
   step, flagged here so the plan schedules it as Phase 0 rather than an afterthought.

## Decisions

- Treat the doc-layer registry (`doc-layers-lib.sh`) and the prose contract (`scribe-prose.md` +
  `scribe-prose-patterns.sh`) as complete, reusable infrastructure — no redesign of either is in
  scope for this task.
- Treat the `aux_pending`/`aux_dispatch` seam as the mechanical anchor for "dispatched once per
  task," accepting that the actual agent dispatch lands one `/orchestrate` cycle after the
  `[IMPLEMENTING] -> [COMPLETED]` transition that discovers a layer is due, while the mechanical
  pre-check itself runs synchronously in that same transition.
- Defer any `slice-series.sh` edit to a follow-up task; this task's scope ends at defining and
  populating the `scribe/` draft directory.

## Risks & Mitigations

- **Risk**: sibling task 933 (concurrent, this cycle) is editing `commands/slice.md`,
  `context/contracts/slice-landing-modes.md`, `context/contracts/slice-greenness-check.md`, and
  `hooks/please-grant.sh` in the `git` extension. **Mitigation**: this task's recommended scope
  (recommendation 5) never touches any file in that list or `slice-series.sh`; the two tasks'
  territories do not overlap as currently declared.
- **Risk**: sibling task 929 (concurrent, this cycle, research phase) touches several
  extensions' `manifest.json` files (`books`, `typst`, `lean`, `literature`, `git`, `sapience`)
  and `docs/guides/creating-extensions.md`, but NOT `core`'s `manifest.json`. **Mitigation**:
  task 928's own manifest edit is scoped to `agent-system/extensions/core/manifest.json` only, no
  overlap.
- **Risk**: the `aux_pending`/`aux_dispatch` seam's escalation-cap machinery is tightly coupled
  to the four existing kinds (e.g. `aux_clear_pending`, confirm-then-clear semantics for
  `blocker-research`/`probe`). Adding `scribe-pass` without reusing that cap machinery (per
  Recommendation 7) needs care in the implementation plan to avoid accidentally inheriting a
  retry/escalation behavior that doesn't apply.
- **Risk**: four tracked source-store paths outside this task's territory were already dirty
  before this dispatch began (`roadmap-entry-template.md`, `check-gate-evidence.sh`,
  `gate-evidence-lib.sh`, `test-gate-evidence-lib.sh` — per the dispatch file's Dirty Tree
  Warning). **Mitigation**: none of these were touched by this research round; any future commit
  from this task must stage only this task's own files, never these.

## Context Extension Recommendations

- **Topic**: the `aux_pending`/`aux_dispatch` seam's full kind vocabulary and its
  escalation-cap/no-escalation split.
- **Gap**: no single context doc currently states "which aux kinds are re-triggered vs.
  one-shot" as a general rule — the distinction currently lives only inside
  `orchestrate-cycle-plan.sh`'s comments, discovered by direct script reading in this round.
- **Recommendation**: when the plan/implementation phase adds `scribe-pass` as a sixth kind,
  also add a short pattern doc (e.g.
  `context/patterns/aux-dispatch-kind-taxonomy.md`) stating the one-shot vs. re-triggered
  distinction explicitly, registered via `index-entries.json`, so a future aux kind addition
  does not have to re-derive this from source again.

## Appendix

### Search queries / commands used

- `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh ... 11 928` (freshness precheck)
- `grep -ril "doc.layer\|doc_layer\|documentation.layer\|doc-registry" agent-system/`
- Read: `scripts/lib/doc-layers-lib.sh` (full), `context/contracts/scribe-prose.md` (full)
- `grep -rln "doc_layers_resolve\|doc_layers_match" agent-system/` (consumer census)
- `jq '.documentation' agent-system/extensions/core/manifest.json`; loop over all
  `agent-system/extensions/*/manifest.json` checking `has("documentation")`
- Read: `orchestrate-cycle-postflight.sh` header (WORK items (m)/(n), postflight-sapience-notes
  framing), `orchestrate-build-aux-dispatch.sh` (full header + kind case statement + prompt
  bodies), `orchestrate-cycle-plan.sh` (`aux_pending`/`aux_dispatch`/escalation-cap grep)
- `grep` for `model:` across every `agent-system/extensions/*/agents/*.md` (model-tier census)
- Read: `docs/reference/standards/agent-frontmatter-standard.md` (Supported Fields table)
- `grep -rn "specs/.orchestration/slices"` across the `git` extension; read
  `slice-series.sh`'s `ss_write_pr_body_if_absent()` in full
- `jq '.provides'`, `jq '.routing_agents'`, `jq '.routing_exempt'` on core's `manifest.json`
- `grep -n "roadmap\|spawn"` in `merge-sources/claudemd.md`
- Read: `roadmap-agent.md` frontmatter, `skill-roadmap/SKILL.md` stage headers, `commands/
  roadmap.md` frontmatter (shape precedent for `scribe-agent`/`skill-scribe`/`/scribe`)
- `grep` for `records/` directory usage, inspected `check-gate-evidence.sh` and a sample
  `records/close-battery-red.jsonl` (ruled out as unrelated to scribe drafts; confirmed as
  precedent for non-`artifacts[]` task-directory conventions)

### References

- `agent-system/extensions/core/scripts/lib/doc-layers-lib.sh`
- `agent-system/extensions/core/context/contracts/scribe-prose.md`
- `agent-system/extensions/core/scripts/lib/scribe-prose-patterns.sh`
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`
- `agent-system/extensions/core/scripts/orchestrate-build-aux-dispatch.sh`
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`
- `agent-system/extensions/core/scripts/postflight-sapience-notes.sh`
- `agent-system/extensions/core/scripts/run-task-observers.sh`
- `agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md`
- `agent-system/extensions/core/manifest.json`
- `agent-system/extensions/core/merge-sources/claudemd.md`
- `agent-system/extensions/core/agents/roadmap-agent.md`,
  `agent-system/extensions/core/skills/skill-roadmap/SKILL.md`,
  `agent-system/extensions/core/commands/roadmap.md`
- `agent-system/extensions/git/scripts/slice-series.sh`
  (`ss_write_pr_body_if_absent`, around line 2239)
- `agent-system/extensions/core/docs/guides/creating-extensions.md`
  (`index-entries.json`, `merge_targets` mechanics)
