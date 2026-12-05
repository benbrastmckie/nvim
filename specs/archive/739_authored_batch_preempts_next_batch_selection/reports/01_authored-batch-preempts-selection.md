# Research Report: Task #739

**Task**: 739 - authored_batch_preempts_next_batch_selection
**Started**: 2026-11-29
**Completed**: 2026-11-29
**Effort**: large (six distinct measured causes, each with its own sub-decisions)
**Dependencies**: None (adjacent to, not blocked by, `previous_work_section_in_generated_roadmap`)
**Sources/Inputs**: Codebase (`agent-system/extensions/core/`), no web search needed — every
claim below is grounded in a line-numbered read of the live source store.
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- All six measured causes in the dispatch are confirmed by direct code reading, with exact
  line/section citations below. None is stale or already fixed.
- The ownership line (Decision 2) is **already settled architecture**, not an open question:
  `roadmap-agent`/`skill-roadmap` is the sole author of batch composition; `orchestrate-suggest-
  next-batch.sh` and `orchestrate-conclusion-roadmap.sh` are consumer/renderer-only by their own
  binding header contracts. What is missing is not a new ownership rule but operational teeth —
  readiness/closure/width checks on the authoring side, and suppression/queue machinery on the
  rendering side.
- Recommended direction for Decision 1: make the roadmap-batch short-circuit **conditional on a
  width floor** (Decision 5a) rather than unconditional — render the authored batch alone when it
  meets the floor, render it **plus** the mechanical options when it does not.
- Recommended direction for Decision (b)/4b: a new **generated cross-milestone dispatch queue**,
  computed by the dependency-wave logic `generate-task-order.sh` already implements, placed in
  the roadmap's **intro** (before any milestone section) — never a schema relaxation, never left
  in the trailing `roadmap_context` section.
- Recommended width target (5a): a **range**, not a constant — floor 3, ceiling 7, strictly below
  the existing hard `MAX_TASKS=8` cap — shrinking as candidate size grows, taken directly from the
  operator's own stated numbers.
- The lint's 487 findings (Decision 3) are **all territory under-inclusion, cap, or broken-
  citation findings** — the lint implements none of the readiness/closure/cross-milestone checks
  this record's causes 1–4 actually need. Making the existing lint blocking would not fix any of
  the six causes; new findings are needed, kept advisory, never promoted to auto-repair (the
  lint's own header already forbids that).

## Context & Scope

Task 739 (`task_type: meta`) targets the source store at
`agent-system/extensions/core/` (confirmed via `.claude-extensions.json`'s `core.source_dir`).
The dispatch records six independently-measured causes, each carrying its own sub-decisions, plus
one separately-flagged small defect. This report verifies every claim against the live source
files and answers each "DECIDE, DO NOT ASSUME" item with a concrete, grounded recommendation, so
the planning phase has a decided design rather than a restated problem list.

Surfaces read in full or in the cited ranges: `scripts/orchestrate-suggest-next-batch.sh` (1259
lines, read whole), `scripts/roadmap-integration.sh` (545 lines, read whole),
`agents/roadmap-agent.md` (read whole), `context/contracts/conclusion-stage.md` Steps 5 and 7,
`context/formats/roadmap-entry-template.md` (read whole),
`context/patterns/batch-orchestration-guardrails.md`'s selection-criteria and Gate Catalogue
sections, `scripts/orchestrate-batch-admit.sh`'s comparison-set and dependency-edge-exemption
comments plus its jq implementation, `scripts/orchestrate-cycle-plan.sh`'s eligibility-
classification block (~line 1690–1730), `scripts/lint/lint-roadmap-batch-proposals.sh`'s header
contract, and `context/guides/hard-mode-routing.md`'s "When to Use `--hard`" list.

## Findings

### Cause 1 (conclusion-stage short-circuit) — confirmed

`scripts/orchestrate-suggest-next-batch.sh:1145-1147`:
```bash
if suggest_from_roadmap_batches; then
  exit 0
fi
```
`mode_next_batch()` calls this **before** building the three mechanical selection-doctrine
criteria (territory/topic/width), and a successful authored-batch render exits immediately — the
mechanical multi-option path (`MAX_BATCH_OPTIONS=3`, lines 270-277) is never reached for that
invocation. This is an unconditional short-circuit, not merely a priority ordering.

### Cause (6a) flags never read by the suggester — confirmed

`grep -n flags scripts/orchestrate-suggest-next-batch.sh` returns **zero** matches. The same
field is read and rendered by `roadmap-integration.sh:256,300` (`.flags`,
`.value.flags // ""`). `read_roadmap_batches()` (suggest-next-batch.sh:410-416) extracts only
`task_ids`, `milestone`, `ordinal`, `description` from each authored batch object — `flags` is
simply not in its projection. A batch the roadmap renders as `/orchestrate 1,2,3 --hard` is
recommended by the conclusion stage as a bare `/orchestrate 1,2,3`.

### Cause 1 (roadmap-agent's missing composition rules) — confirmed

`agents/roadmap-agent.md`'s "Deciding Batches" section (lines 96-116) states membership/order/
description/rationale/flags fields and exactly one composition instruction: group by "a shared
theme, a shared blocking relationship, a shared extension — not an arbitrary bucket of the next N
ready tasks." There is no readiness rule, no dependency-closure rule, and no `MAX_TASKS`
reference anywhere in the file.

### Cause 2 (cross-milestone unrepresentability) — confirmed

`roadmap-entry-template.md:66-68` and `roadmap-agent.md:98-99` both state the schema invariant:
"every batch sits under exactly one milestone." `orchestrate-cycle-plan.sh`'s eligibility
classification (~1690-1730) explicitly distinguishes `pending_preds_in_batch` (silently fine —
later cycle handles it) from `pending_preds_out_of_batch`, commented: "this task can NEVER become
eligible this run, because nothing in the batch will ever advance that predecessor." A batch
confined to one milestone literally cannot contain an out-of-milestone predecessor, so any batch
whose closure requires one is structurally unrepresentable within the schema as written.

### Cause 3 (unconditional command emission) — confirmed

`roadmap-integration.sh`'s `bsection()` jq function (lines 247-263): the only guard on rendering
the `/orchestrate ...` fenced-block line is `if (.open | length) == 0` (render the "(done)" one-
liner instead). There is no check of per-member readiness/dependency-closure before emitting the
command for a non-empty `.open` set — `status_token()` (lines 174-196) computes a rich per-member
readiness token (`HOLD`/`IN FLIGHT`/`BLOCKED`/`PARTIAL`/`EXT-BLOCKED`/`blocked:N`/`ready`) that is
rendered **per member row**, but never consulted by `bsection()` to gate the command line itself.

### Cause (2a) transitive dependency-edge exemption — confirmed

`orchestrate-batch-admit.sh:1084-1085`:
```jq
(($c_deps | index($t.project_number)) == null) and
((($t.dependencies // []) | index($c)) == null)
```
Both sides are plain array `index()` membership tests against the **direct** `dependencies[]`
array — no closure walk. The script's own header (A1, lines 426-439) explains and defends an
unrelated asymmetry (self-modification vs. collision) but never claims the collision-exemption
comparison is transitive; its "Comparison set" prose (463-471) says "any task connected... by a
dependencies[] edge" without qualifying direct-only, which is a documentation gap against the
actual (direct-only) implementation — worth flagging to whoever implements the fix.

### Cause (4a) milestone array order vs. dependency graph — confirmed by design, not by bug

`roadmap-integration.sh:294` renders `(.roadmap_milestones // [])[]` in array order with no
graph-awareness; `roadmap-agent.md:73-75` states array position *is* milestone order, with no
dependency check mentioned. This is accurate current behavior, not a latent bug — the gap is the
absence of any check, mechanical or in agent guidance, that would catch the measured C1-before-O1
case.

### Cause (4b) `roadmap_context` renders last — confirmed

`roadmap-integration.sh:342-352`: the milestone sections (`$ms[]`) render first, then the
`roadmap-context` anchor and its `Repository`/`Rules`/`Conventions` lists render after every
milestone. There is today no generated section that could carry a cross-milestone dispatch queue
anywhere earlier than this trailing block.

### Cause 5 (no target width exists) — confirmed

`orchestrate-suggest-next-batch.sh` defines `MAX_TASKS=8` (205) and `MAX_BATCH_OPTIONS=3` (277)
and nothing else width-related.
`context/patterns/batch-orchestration-guardrails.md`'s "The batch-size cap (MAX_TASKS)" section
(128-141) and its three selection criteria (41-118) describe only a ceiling and a dominance order
among criteria — no floor, no target, anywhere in this file or any sibling file (`grep -rn
"MIN_TASKS\|minimum batch\|target width"` over the whole source store returns nothing). The
"Unmet predecessor" row of the Gate Catalogue (batch-orchestration-guardrails.md:342) independen-
tly confirms a structural fact load-bearing for Decision 5b: an unmet predecessor is classified as
an ORDERING CONSTRAINT, never grounds to silently narrow or exclude — so a below-target batch
must say why, not merely render short.

### Cause 6 (flags criterion) — the field exists, the criterion does not

`roadmap-entry-template.md:64` documents `flags` with exactly one sentence of guidance ("an
authored CLI flag segment ... when the batch's own nature calls for one"), restated identically
in `roadmap-agent.md:113-114`. `context/guides/hard-mode-routing.md`'s "When to Use `--hard`"
list (130-139) is the nearest existing checkable criterion set, but every one of its six items is
phrased at **per-task dispatch-history** granularity (plan-version churn, analysis-paralysis,
in-`[IMPLEMENTING]`-N-cycles, "deflection"/"stuck" markers) except two that are purely **state-
checkable** at authoring time: item 3 (formal verification, i.e. `task_type` lean4/z3) and item 4
(literature-based implementation). No criterion anywhere names when a model flag such as
`--fable` is warranted at batch-authoring time.

### Lint's actual coverage (bears directly on Decision 3)

`scripts/lint/lint-roadmap-batch-proposals.sh`'s own header ("FINDINGS IMPLEMENTED") lists exactly
three live findings: (a) territory under-inclusion, (c) `MAX_TASKS` overflow, (f) broken path
citations in bounded prose fields. It explicitly does **not** implement a terminal/unresolvable-
member check (ceded to `validate-state.sh` Check 13) and explicitly rejects "a non-terminal
dependent of an in-batch prerequisite absent from the batch" as a finding by design. **None of its
three live findings detects a zero-ready-member batch, a non-dependency-closed batch, or a cross-
milestone-blocked batch** — the 487-count growth measures worsening territory under-inclusion,
not the causes this record is about.

## Recommendations

**Decision 1 — short-circuit vs. side-by-side.** Make the short-circuit conditional on the width
target from Decision 5a, not unconditional. When `suggest_from_roadmap_batches()`'s rendered batch
meets the target floor (>= 3, or is itself the whole admissible pool — see 5b), keep today's
behavior: render it alone and `exit 0`. When it renders **below** the floor (including the
single-task case that is not independently justified per 5b), render it, then **continue** into
the existing `mode_next_batch()` mechanical-criteria loop (labelled distinctly, e.g. "Mechanical
options (the authored batch above is narrower than the target width)"), sharing the same
`MAX_PROBE_INVOCATIONS`/`MAX_BATCH_OPTIONS` budget that already exists. This reuses all existing
machinery; the only new control-flow change is turning one `exit 0` into a conditional branch.

**Decision 2 — ownership line.** Affirm the existing split (`roadmap-agent` authors; the
suggester and renderer only consume and verify) rather than inventing a new rule; it is already
stated as permanent in `roadmap-agent.md`'s Overview ("The split is deliberate and permanent: the
agent decides, the script renders") and independently in `conclusion-stage.md` Step 5's "has no
approver... NEVER scaffolds, migrates or auto-writes." The work this record actually needs is
giving the authoring half real acceptance criteria and the rendering half real suppression/queue
logic, not re-drawing the line.

- **(a) Batch-composition properties, authored vs. mechanically derived**: all three should be
  **mechanically checked**, never trusted to authoring alone, because readiness and closure are
  properties of the live graph that drift between roadmap-agent passes. Concretely: add two new
  advisory lint findings reusing `orchestrate-suggest-next-batch.sh`'s own `build_ready_set()`/
  `task_is_ready()` predicate through a shared lib (never a second copy, mirroring that script's
  own "reuse, never fork" convention) — (i) zero-ready-member batch, (ii) non-dependency-closed
  batch (a member whose predecessor is non-terminal and NOT itself in the batch or in an already-
  closed milestone). `MAX_TASKS` overflow is already finding (c); just document it in
  `roadmap-agent.md` as an acceptance criterion rather than leaving it purely renderer-side.
- **(b) Cross-milestone dispatch order**: a **new generated section carrying one ordered dispatch
  queue over the whole open graph**, not a schema relaxation. `generate-task-order.sh` already
  computes the needed wave/order logic and is already read by `roadmap-agent.md`'s own "Building
  the Working Picture" step 3 — this is a placement/rendering addition on top of an existing
  computation, not a new algorithm. Reject the schema-relaxation alternative: milestones are
  explicitly defined as independently-reviewable/approvable units (`roadmap-agent.md:74-75`), and
  letting one batch span two milestones breaks that approval unit's integrity for no offsetting
  gain, exactly the risk the dispatch's own "it is not thereby the correct one" caveat flags.
- **(c) Renderer behavior for a non-dispatchable batch**: suppress the bare `/orchestrate` command
  line **and** state the blocking out-of-batch predecessor inline, both together — not one or the
  other. The dispatch's own fourth-cause evidence already proves stating the reason alone is
  insufficient (roadmap-agent annotated "not dispatchable" and the renderer still emitted the
  refused command verbatim beneath it), so the renderer-side suppression in `bsection()` is
  mandatory; the inline reason is equally mandatory per the Gate Catalogue's own stance that
  silence about an ordering constraint is a defect. Implementation: `bsection()` needs a per-batch
  (or per-member) "blocked-by-out-of-batch-predecessor" fact, most naturally produced as a
  byproduct of computing (b)'s ordered dispatch queue and threaded into the same jq render pass.

**Decision 3 — lint disposition.** Keep the three existing findings advisory (the file's own
header documents the "exit 0 always" divergence as deliberate and pin-tested; reversing it is an
orthogonal, disruptive change this record's actual causes do not require). Add the two new
findings from 2(a) above, also advisory. Do **not** promote any finding — old or new — into
automatic batch repair: the lint's own header states "VALIDATOR, NEVER PROPOSER... must NEVER
author, suggest, rank, or print a trimmed/corrected batch," and auto-repair would both violate
that explicit constraint and recreate the drift risk `orchestrate-suggest-next-batch.sh`'s own
binding constraint (a) exists to prevent (a second, independently-evolving copy of selection
logic).

**Decision 4a — milestone order vs. graph.** Checked, not constrained. Add one new advisory check
(lint or `validate-state.sh`) flagging a milestone ordered before another open milestone that is a
transitive predecessor of one of its own batch members (the measured C1-before-O1 case). Do not
make array order a hard function of the dependency graph: milestones carry independent review/
approval lifecycles a human may legitimately want to sequence differently from pure topological
order. Add one bullet to `roadmap-agent.md`'s "Deciding Milestones" section instructing the agent
to check this at authoring time, with the lint as the cross-pass backstop.

**Decision 4b — placement.** Render the new ordered dispatch queue (2b) in the roadmap's
**generated intro**, immediately after the milestone status table and before the first milestone
section — never in the trailing `roadmap_context` block. This is forced by the dispatch's own
measurement: `roadmap_context` renders after every per-milestone `/orchestrate` line, so anything
placed there structurally cannot "correct" a reader who already acted on an earlier line.

**Decision 5a — target width shape.** A range, function of candidate size, matching the operator's
own stated numbers verbatim: floor 3, ceiling 7 — kept strictly below the existing hard
`MAX_TASKS=8` so the new advisory band never conflicts with the existing cap. Size estimate: plan
`phases_total` where a plan exists (greppable from `plans/*.md` phase headings, or the `handoff`/
`mt_state_file` field the engine already derives per `orchestrate-cycle-postflight.sh`), else
`file_scope` cardinality. Shrink the target toward the floor as candidates' size grows, so a batch
of large tasks is not force-filled to 7 merely to hit a number.

**Decision 5b — below-target rendering.** Extend the existing explicit-messaging convention
`suggest_from_roadmap_batches()` and `mode_next_batch()` already use (e.g. "No authored roadmap
batch admissible: checked N...", "omitting not-ready member(s)...") with one additional summary
line stating how many ready/admissible candidates existed in total versus how many were rendered,
and why the remainder is absent (not-ready, territory-sequenced-elsewhere, or the admissible pool
is genuinely exhausted). A single-task render is correct exactly when that line shows the
admissible pool itself had fewer than the floor, or the one candidate's own size estimate already
fills the size budget alone.

**Decision 5c — whose target.** Both, split by moment: `roadmap-agent` targets the band when
composing (authoring-time intent); the mechanical selector in `orchestrate-suggest-next-batch.sh`
is authoritative at suggestion time, since only it re-derives the live admissible pool on every
invocation. When the authored batch falls short, the mechanical selector's own width-aware options
(via Decision 1's conditional continuation) are what actually backfills it — the same "agent
decides, script renders/verifies" split already settled in Decision 2, applied to width.

**Decision 5d — amend roadmap-agent.md's composition sentence.** Append, don't replace: keep the
existing cohesion-over-arbitrary-bucket sentence (it still guards against a real, different
failure mode), and add one bounded clause stating the 3–7 target band and that a batch narrower
than it must state why (per 5b). Coherence and adequate width are complementary once width has an
explicit floor to check against — the current single sentence failed only because it was the one
and only word on width, not because it was wrong on cohesion.

**Decision 6a — fix the read.** Extend `read_roadmap_batches()` (suggest-next-batch.sh:410-416) to
also project the batch's `flags` field, and append it to the rendered `/orchestrate` line in
`suggest_from_roadmap_batches()`/`suggest_from_candidates()`'s rendering, the same cleaning
convention `roadmap-integration.sh:256` already applies (`if .flags == "" then "" else " " +
flags`). Purely mechanical; no judgment call.

**Decision 6b — flag criterion.** Reuse `hard-mode-routing.md`'s existing "When to Use `--hard`"
list rather than inventing new criteria, but apply only its two state-checkable items at batch-
authoring granularity: set `--hard` on a batch's `flags` when any member's `task_type` is
`lean4`/`z3` (item 3) or the batch is literature-based implementation per `--lit` context (item
4). The other four criteria (plan-version churn, analysis-paralysis, stuck-in-`[IMPLEMENTING]`,
"deflection"/"stuck" markers) are run-history facts the per-dispatch engine already owns and
should keep owning — they are not authoring-time facts roadmap-agent can see about a not-yet-run
batch. For the model flag (`--fable` for "deep thinking"), no existing checkable criterion exists
anywhere in the surfaces read for this report; per the dispatch's own instruction not to invent a
new flag or routing mechanism, this report does **not** fabricate one — record it as an explicit
open gap for a human (or a follow-up record) to decide, leaving `rationale` as the field where an
agent may note a judgment call it cannot yet express as a criterion.

**Separate small defect — transitive dependency edges.** Close the exemption over the transitive
closure of `dependencies[]` in both directions, rather than keeping the redundant-direct-edge
authoring burden. Both measured instances (139→138→137; 150→149→148) required a human to add a
provably-redundant direct edge purely to satisfy a predicate whose own stated purpose ("an
explicit dependency edge already serializes that pair," `orchestrate-batch-admit.sh:470-471`) a
transitive edge already satisfies just as truly: if A depends on B and B depends on C, A can never
dispatch before B, which can never dispatch before C, so a file_scope collision between A and C
poses no concurrent-write hazard. The graph is a DAG by construction (`update-task-status.sh`'s
`--depends-on-add` mandatory write-time cycle refusal, confirmed at that script's lines 722-754),
so a bounded transitive-closure walk terminates safely. Note the stated interaction: reaching the
5a target width will surface strictly more file_scope collisions, making this fix load-bearing
rather than incidental once width-floor work lands.

## Decisions

- Decision 1: conditional short-circuit, gated on the Decision 5a width floor — not unconditional,
  not always-side-by-side.
- Decision 2 ownership: affirm the existing "agent decides, script renders/verifies" split as
  already-settled architecture; this record adds acceptance criteria and renderer suppression, it
  does not redraw the line.
- Decision 2(b): a new generated cross-milestone dispatch queue (reusing `generate-task-order.sh`'s
  existing computation) — reject the schema-relaxation alternative.
- Decision 2(c): suppress the unrunnable `/orchestrate` line AND state the blocking predecessor —
  reject "one or the other."
- Decision 3: keep the three existing lint findings advisory; add two new advisory findings
  (zero-ready-member, non-closed); never promote to auto-repair.
- Decision 4a: checked via a new advisory finding, not hard-constrained in the schema.
- Decision 4b: the cross-milestone queue renders in the generated intro, never in the trailing
  `roadmap_context` section.
- Decision 5a: target band 3–7, strictly inside the existing `MAX_TASKS=8` ceiling, shrinking with
  candidate size (plan phase count, else `file_scope` cardinality).
- Decision 5b: a below-target render must state the admissible-pool size and the reason for the
  shortfall, extending the existing explicit-messaging convention.
- Decision 5c: both the authoring agent and the mechanical selector own the target, split by
  moment (authored intent vs. suggestion-time verification/backfill).
- Decision 5d: append a width-band clause to roadmap-agent.md's composition sentence; do not
  replace the existing cohesion guidance.
- Decision 6a: fix the suggester's `flags` read — mechanical, no judgment call.
- Decision 6b: reuse hard-mode-routing.md's two state-checkable `--hard` criteria at batch
  granularity; explicitly decline to fabricate a model-flag criterion, per the dispatch's own
  instruction not to invent a new flag/routing mechanism.
- Separate defect: make the dependency-edge collision exemption transitive, not direct-only.

## Risks & Mitigations

- **Risk**: widening batches toward the 3–7 target (5a) surfaces more file_scope collisions than
  today's narrow batches do. **Mitigation**: this is the stated, expected interaction (dispatch's
  own "Note the interaction" paragraph) — the transitive-edge fix and the existing
  `--depends-on-add` propose-by-default path are the intended remedy, not a defect of the width
  work; land the transitive-edge fix alongside or before the width-floor work so the two land in
  the right order rather than the width change landing first and silently degrading into more
  single-task renders for a different reason.
- **Risk**: adding readiness/closure checks to roadmap-agent's authoring guidance without also
  adding the matching lint findings would leave the checks un-enforced prose, repeating this
  record's own root problem (guidance with no mechanical teeth). **Mitigation**: land the two new
  lint findings (2a) in the same unit of work as the `roadmap-agent.md` guidance update, not as a
  follow-up.
- **Risk**: the cross-milestone dispatch-queue section (2b/4b) could be perceived as a second
  authoring surface competing with `roadmap_milestones[].batches[]`. **Mitigation**: it must be
  purely derived/rendered (like every other renderer output), never hand-authored or written by
  roadmap-agent — it is a view over the existing dependency graph, not a new state field roadmap-
  agent decides.
- **Risk**: over-fitting the 3–7 constants to one operator quote. **Mitigation**: the quote is
  explicit and specific ("at least 3 to, maybe more, 5 or 7"), and the band sits inside the
  existing, already-accepted `MAX_TASKS=8` ceiling with headroom to spare, so adopting it verbatim
  carries low risk of contradicting any other documented constant.

## Context Extension Recommendations

- **Topic**: batch-width targets. **Gap**: `batch-orchestration-guardrails.md` documents the
  `MAX_TASKS` ceiling and the three selection criteria but has no floor/target concept at all.
  **Recommendation**: once Decision 5a lands, add a "Batch-size floor (target width)" subsection
  to that file alongside its existing "The batch-size cap (MAX_TASKS)" section, so the two bounds
  are documented side by side rather than the floor living only in `roadmap-agent.md` prose.
- **Topic**: transitive dependency-edge semantics. **Gap**: no file currently documents that the
  `file_scope_collision` exemption is direct-edge-only; `orchestrate-batch-admit.sh`'s own header
  prose (463-471) reads as if it already covers "any task connected... by a dependencies[] edge,"
  which is misleading against the direct-only implementation. **Recommendation**: once the
  transitive-closure fix lands, update that header comment to state the closure semantics
  explicitly, closing the documentation/implementation gap this report measured.

## Appendix

- Search/read strategy: resolved `core.source_dir` via `.claude-extensions.json`; read every
  script/doc surface named in the dispatch's SURFACES/ADDITIONAL SURFACES sections in full or in
  the cited ranges; grepped for `flags`, `dependencies`, `MIN_TASKS`/target-width terms, and
  `phases_total` to verify absence/presence claims before stating them.
- No web search was used or needed — every claim is a direct code/doc citation.
- Issue log: nothing blocking or deviation-worthy arose during this research pass; no
  `issue-record.sh` call was made for this dispatch.
