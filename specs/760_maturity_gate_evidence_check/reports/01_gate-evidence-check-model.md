# Research Report: Task #760

**Task**: 760 - A mechanical check that a goal or milestone gate is met by named evidence
**Started**: 2026-12-05T08:50:00Z
**Completed**: 2026-12-05T09:25:00Z
**Effort**: ~35 minutes, single dispatch
**Dependencies**: 759 (structured primary_goals with derived maturity) -- COMPLETED; its
`roadmapGoalEntry` definition, the 500-char `aim` bound, and the
`progress.status == "closed"` done-ness rule are consumed here as authoritative, not re-derived
**Sources/Inputs**:
- `specs/state.json` -- the live corpus: 4 goals, 21 milestones, 24 authored gates
- `agent-system/extensions/core/context/schemas/state-schema.json` -- `roadmapGoalEntry`,
  `roadmapMilestoneEntry`
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh`
- `agent-system/extensions/core/scripts/orchestrate-conclusion-roadmap.sh`
- `agent-system/extensions/core/scripts/lib/derived-artifact-probe-lib.sh`
- `agent-system/extensions/core/scripts/task-landing-verify.sh`
- `agent-system/extensions/core/scripts/validate-state.sh`
- `agent-system/extensions/typescript/scripts/typescript-verify.sh` -- the
  `ran_pass`/`ran_fail`/`skipped_no_command` precedent
- `agent-system/extensions/core/context/formats/roadmap-entry-template.md` -- the Anti-Fluff Rule
- `/home/benjamin/.config/nvim/.claude-extensions.json` -- this repo's own declarations
- `specs/759_structured_goals_with_derived_maturity/summaries/01_structured-goals-derived-maturity-summary.md`
**Artifacts**:
- `specs/760_maturity_gate_evidence_check/reports/01_gate-evidence-check-model.md`
**Standards**: report-format.md, subagent-return.md, source-store-deploy-boundary.md

## Executive Summary

- **A gate cannot be decided from its own prose, and this is measured, not assumed.** All 24
  authored gates in the live corpus are multi-clause conjunctions (between 87 and 117 clauses in
  total, depending on the split pattern -- both stated below), and the clauses are semantic
  assertions about behaviour ("lake-build-guard refuses a stale replay at both entry points",
  "no core file imports, sources or hard-paths an extension file"). No text analysis decides
  these. The evidence model must therefore be **authored**, not inferred.
- **Member-derived evidence is structurally disqualified, on a fact the corpus settles.** All 8
  closed milestones carry **zero** declared members -- the roadmap closing convention drops a
  closed milestone's task ids. A landing-proof or summary-existence verdict would therefore be
  **non-reproducible across a milestone's own lifecycle**: `met` before closing, flipping to
  `cannot-determine` the moment the milestone closes and its members vanish. A checker whose
  verdict degrades on an entry that got *more* complete is not a checker.
- **Chosen model: an authored `gate_evidence[]` array on the roadmap entry itself**, each element
  a `{clause, check_command}` pair executed under the already-proven bounded-probe contract from
  `derived-artifact-probe-lib.sh`. It lives beside the `gate` it evidences, so it survives
  closing; its author is the author of the gate (`roadmap-agent`); and it reuses an existing,
  tested execution posture rather than inventing one.
- **Honest first-landing behaviour, measured against the live corpus: 25 of 25 entries report
  `cannot-determine`.** No entry carries `gate_evidence` today, because the field does not exist
  yet. This is the correct verdict, not a defect -- and the census of *which* gates lack evidence
  is itself the first-landing signal.
- **Wiring needs no new mechanism.** `orchestrate-conclusion-roadmap.sh` already runs two
  advisory consumers back-to-back under a capture/print-to-stderr/never-act-on-exit-code idiom,
  both positioned **after** the `milestone-review-handoff.sh` block that writes
  `review.state`. A third advisory block there structurally cannot gate `none -> prepared`.

## Context & Scope

### What was researched

The task description names five candidate evidence sources and requires that the evidence model
be settled and stated **before any code**, with rejected alternatives kept on their own merits.
This report settles that model. It does not design the checker's internals beyond what the
evidence model forces, and it does not write code.

### Scope boundary against sibling tasks

Milestone M23's gate decomposes into clauses owned by three different tasks. This task owns
exactly one of them:

> "an advisory checker emits met, unmet or cannot-determine per entry against named evidence,
> never a silent pass"

The adjacent clause -- "a maturing goal prepares one slice invitation carrying those verdicts
without gating on it" -- belongs to task 761 (`Extend the review handoff from mature milestones
to mature goals`), which is `[NOT STARTED]`. **Consequence for this task's design**: the verdicts
must be emitted in a form 761 can consume mechanically, not only as prose on stderr.

### Constraints taken as binding

- **Advisory, never blocking, in this first form.** No exit code, no status transition, no
  refusal. The stated reason is load-bearing: a false "gate unmet" on a genuinely closed
  milestone would block the `/slice` path that currently works.
- **Never a silent pass.** A gate naming no checkable condition reports `cannot-determine` with
  a reason.
- **Source store is the edit target.** Implementation lands under
  `agent-system/extensions/core/**`, never in a deployed `.claude/**` tree.

### What a gate currently is

`gate` is an optional free-prose string, `maxLength: 400`, defined identically on
`roadmapMilestoneEntry` and `roadmapGoalEntry`, described in both as "the criterion that
closes/marks the milestone/goal met -- the criterion itself, never a dated measurement against
it." Both definitions carry `additionalProperties: false`, so any new field requires a schema
change in both.

## Findings

### Codebase and corpus measurements

#### Finding 1: Gate prose is a conjunction, at a measured scale

Live corpus: 4 goals (3 with a gate), 21 milestones (21 with a gate) = **24 authored gates**.

Clause count by two deliberately differently-shaped patterns:

| Split pattern | Total clauses across 24 gates |
|---|---|
| Semicolon-delimited (`tr ';' '\n'`) | 87 |
| Semicolon **or** ` and ` (`tr ';' '\n' \| sed 's/ and /\n/g'`) | 117 |

Both figures are reported because neither is authoritative: the semicolon-only pattern
under-counts the 3 gates that contain no semicolon at all (G1, G3, M20 -- measured, not
estimated), while the wider pattern over-splits noun phrases such as "the containment, parity,
divergence **and** source-store chain". The honest statement is **87-117 clauses**, with the
patterns named so a later reader can re-derive either. Per-gate range: 2 clauses (M19, M20, M21)
to 9 (M5), median approximately 5.

#### Finding 2: The clauses are semantic, not mechanical

A representative sample, taken verbatim from the live corpus:

- M13: "the himalaya tree is gone" -- near-mechanical (a path-existence test)
- M11: "no core file imports, sources or hard-paths an extension file" -- mechanisable only by a
  bespoke lint that already exists elsewhere in the repo
- M7: "the Challenge block has stated precedence, snapshot and measurement rules" -- a prose
  property of a document
- M2: "A collaborator with their own account and a plain Claude Code install goes from a fresh
  clone of a linked repo to a verified project note without help" -- not mechanisable at all
- G1: "the residue deletion left [...] is gone"

The distribution matters: roughly one clause in ten is mechanisable by a short command a reader
could guess; the rest either need a bespoke check somebody must write, or cannot be checked at
all. **No parser over the `gate` string can tell these apart**, which is precisely why the
evidence has to be named by a human-or-agent author rather than derived.

#### Finding 3: A closed milestone has no members -- the decisive structural fact

| Milestone group | Count | Batches |
|---|---|---|
| `progress.status == "closed"` | 8 | **0 in every case** |
| Not closed, with batches | 13 | 1-3 |

This is not an accident of this repo: `milestone-maturity-lib.sh`'s own header documents it as
the reason its maturity predicate needs a vacuity guard -- "the roadmap-closing convention drops
a closed milestone's completed member ids, which would make the member clause vacuously true for
whatever remained."

The consequence for the evidence model is the sharpest finding in this report. Every
member-derived evidence candidate (landing proof; summary-artifact existence) is **vacuous for
exactly the 8 entries whose gates are most worth checking** -- the ones somebody has already
declared closed. And for the 13 open milestones it is worse than vacuous: it is transient. A
member-derived `met` recorded at the moment `b_done == b` cannot be re-derived after closing,
because the members are gone. The checker would be **non-idempotent across the entry's own
lifecycle**, flipping `met -> cannot-determine` on an entry that became more complete, not less.

#### Finding 4: Two of the five named candidates are empty on the only live corpus

Measured directly, because the description required evaluation rather than assumption:

- **`derived_artifact_probes`**: `ABSENT` from `/home/benjamin/.config/nvim/.claude-extensions.json`
  (its top-level keys are exactly `extensions`, `integration_branch`, `version`).
  `repo-level-declarations.md` states the same at its own line 504 ("this repo included").
  An evidence model sourced from `derived_artifact_probes` would therefore find **zero** evidence
  in this repository.
- **Summary-artifact existence**: of **75** declared members across all milestones, only **4**
  carry a `summary`-type artifact in `active_projects`; 62 are present in `active_projects` and
  13 have been archived. Only 3 of the 62 are `completed` (consistent with Finding 3: the
  members that remain declared belong to open milestones).

One correction to an assumption made mid-research and then checked: artifact links **do** survive
archival -- 656 of 704 entries in `specs/archive/state.json` retain an `artifacts` key. So
summary existence is durable; it is sparse and semantically weak, not ephemeral. The rejection
below rests on the weakness, not on a durability claim that measurement did not support.

#### Finding 5: The landing proof proves landing, not gate satisfaction

`task-landing-verify.sh` appends one proof per task to the batch record under
`specs/.orchestration/batch/`, shaped (verified against a real record,
`sess_1795425897_6a25f2.json`):

```
{"task_number":673, "session_id":..., "landed_at":..., "integration_branch":"master",
 "commits":[13], "end_commit":"bab05285...", "tip_at_verification":..., "paths":[17],
 "shared_paths":[], "phases":[7], "source_store_commits":[]}
```

Its own documented predicate (V1-V5) decides "the task's commits are on the integration branch
and nothing was left behind". That is a *landing* property. It is exactly the quantity the
problem statement identifies as insufficient: "the batches were dispatched and completed, but
the gate names a condition no task actually established."

#### Finding 6: The firing site, and why advisory placement is free

`milestone-review-handoff.sh` writes `review.state = "prepared"` under three conditions it checks
in order: `b > 0`, `b_done == b`, and `review_state == "none"`. The transition is monotonic and
fires at most once per milestone. **No gate check exists anywhere in that path** -- confirming
the problem statement's premise.

`orchestrate-conclusion-roadmap.sh` invokes that script at line ~343, then immediately runs two
advisory consumers under an identical idiom:

```
lint_output="$(bash "$LINT_SCRIPT" 2>&1)" || lint_rc=$?
echo "[orchestrate-conclusion-roadmap] advisory lint exit=${lint_rc} (never acted on)" >&2
```

...repeated verbatim in shape for `check-working-tree-residue.sh`. Both are positioned **after**
the handoff block. A third advisory block in the same position is structurally incapable of
gating `review.state`, with no new mechanism and no new posture to argue for.

Live arming state: **no milestone currently has `b_done == b`** (M4 is closest at 2 of 3 batches
done). The transition is not armed right now, so an implementation can land without racing a
live firing.

#### Finding 7: The `skipped_no_command` precedent is real but lives in an extension

`agent-system/extensions/typescript/scripts/typescript-verify.sh` carries exactly the posture the
description points at, and its header states it better than a paraphrase could:

> "Three-state outcome vocabulary per sub-check, never collapsed: ran_pass, ran_fail,
> skipped_no_command. Exit code is unconditionally 0 whenever this script itself ran to
> completion and printed its findings [...] A non-zero exit is reserved for THIS SCRIPT failing
> [...] never for a finding about the target project."

It terminates on a single summary line plus `exit 0`. One accuracy note: this precedent is in the
**typescript extension**, not in core. Core's own equivalents are the `check-*.sh` family
(`check-working-tree-residue.sh` documents "Exit codes: 0 on a successful run (regardless of
findings); nonzero ONLY on the script's own [failure]" and ends `exit 0`). Both precedents agree;
the core one is the naming and placement model.

#### Finding 8: A tension worth stating -- the Anti-Fluff Rule versus the authored corpus

`roadmap-entry-template.md`'s Anti-Fluff Rule applies to `gate` explicitly: "The same discipline
applies to every bounded field: `aim`, `gate`, `progress.note` [...] every one of these is **one
statement**." The live corpus authors gates as 2-9 clause conjunctions. The authored reality and
the stated norm disagree, and the corpus is the thing the checker must handle. This is reported
rather than resolved: narrowing gates to one statement each is a `/roadmap` authoring decision
with its own cost, not something this task can impose.

### External resources

None consulted. The question is entirely internal: the evidence model is a property of this
repository's own roadmap schema, its renderer, its review-handoff path, and its authored corpus.
No external documentation bears on it, and web search would have added nothing an internal
measurement did not settle more precisely.

## Decisions

### D1: The evidence model is an authored `gate_evidence[]` on the roadmap entry

Add an optional array to **both** `roadmapMilestoneEntry` and `roadmapGoalEntry` (both carry
`additionalProperties: false`, so both need the change):

```json
"gate_evidence": [
  { "clause": "<short label naming which part of the gate this evidences>",
    "check_command": "<a single build-free shell command string>" }
]
```

Executed under the bounded-probe contract `derived-artifact-probe-lib.sh` already establishes and
tests: cwd at repo root, one `timeout` bound, a non-zero exit is a named finding, a timeout
(124) is a loud named failure attributed to the declaration rather than a silent pass, and a
malformed entry is dropped with one named warning rather than aborting the read.

**Grounds, in order of weight:**

1. **It survives closing.** Finding 3 disqualifies every member-derived alternative on
   reproducibility grounds. `gate_evidence` lives on the same object as the `gate`, so a closed
   milestone's evidence is exactly as checkable as an open one's. Verdicts are idempotent across
   the entry's whole lifecycle.
2. **It is the only model that can produce `met` at all.** The DONE WHEN requires a fixture
   pinning a met gate. Findings 1 and 2 establish that no prose-derived model can ever return
   `met` honestly. An authored, executable probe can.
3. **Authorship sits where the judgment sits.** `roadmap-agent` writes the `gate`; the 759
   summary records that membership is "a membership judgment this agent owns and no mechanism
   derives". Naming a gate's evidence is the same class of judgment, by the same author, at the
   same moment.
4. **The execution posture is already built and tested.** No new privilege model, no new timeout
   policy, no new fail-open argument.

### D2: Verdict vocabulary and the reason a `cannot-determine` carries

Three verdicts, never collapsed, mirroring the `ran_pass`/`ran_fail`/`skipped_no_command` shape:

| Verdict | Condition |
|---|---|
| `met` | `gate_evidence` is non-empty and **every** probe exited 0 |
| `unmet` | `gate_evidence` is non-empty and **at least one** probe exited non-zero or timed out |
| `cannot-determine` | everything else, always with a named reason |

Named `cannot-determine` reasons, each distinguishable in the output:

- `no_gate` -- the entry carries no `gate` (live case: goal G4)
- `no_authored_evidence` -- a `gate` exists, `gate_evidence` is absent or empty (every one of the
  24 gated entries today)
- `malformed_evidence` -- entries present but none validated

A `cannot-determine` never renders as `met`, and the verdict line always names the probe count
it acted on, so a verdict resting on nothing is visibly resting on nothing.

### D3: Coverage is disclosed, never asserted

Nothing can mechanically verify that N authored probes cover a gate's 2-9 clauses. The checker
therefore reports the gate's clause-segment count beside the authored probe count as a
**disclosure**, and never lets that comparison change a verdict. Rationale is measured in the
Recommendations section below, where the alternative (a parity threshold) was tested against the
live corpus and found to behave unevenly.

### D4: Rejected alternatives, each on its own merits

**Member landing proof** (`task-landing-verify.sh`'s recorded proof). Rejected on Finding 3: it
is vacuous for all 8 closed milestones and transient for the other 13. Also rejected on Finding
5: its V1-V5 predicate is about commits landing, which is precisely the quantity the problem
statement calls insufficient. Its genuine merit, which survives rejection: it is the one evidence
source that is *already recorded automatically* with no authoring cost, and it is the right input
for a different question -- "did this task's work reach the branch" -- which it already answers
for `milestone-review-handoff.sh`.

**Member summary-artifact existence.** Rejected on semantic weakness: a summary's existence
proves a task reached completion and wrote its artifact, which is a strictly weaker claim than
derived batch-done-ness already makes -- so it adds machinery without adding information beyond
the count the problem statement says is already insufficient. Secondarily rejected on sparsity
(4 of 75 members, Finding 4). Its genuine merit: it is free to check and durable across archival
(656 of 704 archived entries retain artifacts), which makes it a reasonable *reporting* adjunct
if a future consumer wants to show a reader where to read.

**Declared `derived_artifact_probes` `check_command`.** Rejected as an *evidence source*, while
its **execution contract is adopted wholesale** by D1 -- the distinction matters. As a source it
fails twice: it is absent from this repository entirely (Finding 4), so it would yield a
100%-`cannot-determine` run indistinguishable from having built nothing; and it is declared at
repo level in `.claude-extensions.json`, with no per-entry addressing, so there is no way to say
which probe evidences which gate. Its genuine merit is its *mechanism*, which is why D1 reuses it
rather than discarding it.

**A named test suite's pass.** Rejected as a distinct model because it is a strict special case
of D1: `gate_evidence[].check_command` can be `bash scripts/tests/test-foo.sh`, which gets suite
evidence with no additional field, no additional vocabulary, and no second execution path. Its
genuine merit -- that a suite pass is strong, already-maintained evidence -- is fully preserved
*inside* D1 rather than lost by this rejection.

**Parsing the `gate` prose into checkable conditions.** Rejected on Findings 1 and 2: 87-117
clauses whose predicates are semantic ("goes from a fresh clone to a verified project note
without help"). A parser would have to return `cannot-determine` for essentially all of them,
which is the same output as `no_authored_evidence` at far greater cost and with a real risk of
a confident wrong answer on the one-in-ten near-mechanical clause.

### D5: Not rendered into `specs/ROADMAP.md` in this first form

Grounds: (a) the schema states the renderer's contract explicitly for the adjacent `review`
field -- "It is a stored field, never fetched at render time, so rendering stays offline and
deterministic" -- and running probes at render time would break exactly that property; (b) 759's
summary records that roadmap regeneration is verified idempotent, and a verdict that depends on
probe execution is not idempotent by construction; (c) a first landing would write 25
`cannot-determine` lines into a committed, user-facing artifact, which is noise, not signal.

## Recommendations

### R1: Build `scripts/check-gate-evidence.sh` in the core extension

Place it beside the existing advisory family (`check-working-tree-residue.sh`,
`check-record-versioning.sh`, `check-task-references.sh`) and copy that family's documented exit
posture: `exit 0` on any successful run regardless of findings; non-zero reserved strictly for
the script's own failure. One verdict line per entry, naming the entry id, the verdict, the
reason (on `cannot-determine`), the probe count acted on, and the failing clause label (on
`unmet`). Terminate on one summary line in the `typescript-verify.sh` shape, e.g.
`met=N unmet=N cannot_determine=N`.

Put the shared logic in `scripts/lib/gate-evidence-lib.sh` -- sourced, never executed, no `exit`,
degrading to a named refusing result -- following `milestone-maturity-lib.sh`'s established shape.
This is what lets task 761 consume verdicts without re-deriving them or shelling out to parse
stderr.

### R2: Wire it as a third advisory block in `orchestrate-conclusion-roadmap.sh`

Immediately after the existing `check-working-tree-residue.sh` block, using that block's idiom
verbatim: capture output, print to stderr, log the exit code with `(never acted on)`, act on
nothing. This placement is after the `milestone-review-handoff.sh` block, which is what makes the
non-blocking guarantee structural rather than a promise in prose.

**Explicitly do not wire it into `validate-state.sh`.** That script's `--strict` mode "promotes
every WARN-level finding [to] the exit-blocking total, so a WARN alone now causes" a non-zero
exit. A WARN there would therefore become exit-blocking under `--strict`, violating the
"affects no exit code" requirement in exactly the mode most likely to run in CI.

### R3: Schema and authoring-guidance changes

- `state-schema.json`: add `gate_evidence` to **both** `roadmapMilestoneEntry` and
  `roadmapGoalEntry` (both are `additionalProperties: false`). Bound it: `clause` as a short
  string, `check_command` as a non-empty string, and a `maxItems` ceiling so a gate cannot
  declare an unbounded probe battery.
- `roadmap-agent.md`: state that naming a gate's evidence is the same authoring act as writing
  the gate, that a clause with no checkable condition should be left unevidenced (producing an
  honest `cannot-determine`) rather than paired with a vacuous `true`-like command, and that
  `gate_evidence` is never required -- absent is a valid, honestly-reported state.
- `roadmap-entry-template.md`: add `gate_evidence` to the field tables for both entry shapes.

### R4: Fixtures -- the four the DONE WHEN names, plus two the corpus argues for

Required by the DONE WHEN: a met gate; an unmet gate on an all-batches-done milestone; a gate
naming no checkable condition; a goal with no milestones.

Two more the measurements above justify:

- **A closed milestone with zero batches but authored `gate_evidence`** -- the Finding 3 case.
  This fixture is what proves the chosen model does the thing every rejected alternative could
  not: return a real verdict on an entry with no members.
- **A probe that times out** -- asserting it reports a loud `unmet` naming exit 124, never a
  silent pass. `derived-artifact-probe-lib.sh` already commits to this behaviour; a fixture pins
  that the new consumer inherits it.

### R5: Report clause-segment count as a disclosure, not a threshold -- tested against the corpus

The tempting mechanical rule is a parity threshold: report `cannot-determine (under-covered)`
when a gate's authored probe count is below its clause count. **That rule was run against the
live corpus before being recommended, and it is not recommended.** Measured results:

- Against the corpus **as it stands today**: all 24 gated entries have zero authored probes, so
  the rule fires on 24 of 24 -- it adds no discrimination over `no_authored_evidence`.
- Against a corpus **with evidence authored**, using the semicolon-delimited clause count as the
  threshold: the rule demands at least **87** authored probes across the 24 gates, which is the
  measured authoring cost it would impose. More importantly it **under-demands unevenly**: G1,
  G3 and M20 contain no semicolon at all, so the rule would accept a single probe for each
  despite their carrying 3, 3 and 2 `and`-joined clauses respectively -- 3 of 24 entries, 12.5%
  of the corpus, where the threshold is satisfiable without covering the gate.
- Switching to the wider ` and `-inclusive pattern raises the demand to 117 and removes the
  under-demand, but over-splits noun phrases (Finding 1), so it would refuse `met` on gates that
  are in fact fully evidenced.

Neither pattern behaves evenly on the live corpus, so promoting either to a verdict-changing
threshold would make the checker wrong in a way the operator cannot predict. **Recommendation**:
print the segment count beside the probe count (`M5: met -- 3 probe(s) over ~9 clause segment(s)`)
and let a reader see thinness directly. A threshold stays available as a later, separately-argued
promotion once a real evidenced corpus exists to calibrate against -- which is the same
advisory-first, named-promotion-criterion shape `validate-state.sh`'s Checks 8-11 already use.

### R6: Emit verdicts machine-readably for task 761

Task 761 needs the verdicts, not a transcript. Recommend a `--json` flag on
`check-gate-evidence.sh` emitting one object per entry (`{id, kind, verdict, reason, probes_run,
probes_failed, failing_clauses}`) on stdout, with every human diagnostic on stderr -- the same
stdout/stderr split `milestone-review-handoff.sh` already enforces for its parsed `PREPARED:`
contract. This keeps 761 from parsing prose and keeps this task from pre-empting 761's decision
about what the slice invitation says.

## Risks & Mitigations

| Risk | Mitigation |
|---|---|
| A `cannot-determine` on all 25 entries at first landing reads as a broken checker | State the expected first-landing census in the implementation summary and in the script's own `--help`; the census is the signal, and R1's summary line makes the zero-evidence cause explicit |
| An author pairs a clause with a vacuous always-passing command, manufacturing a false `met` | R3's authoring guidance states the rule; R5's segment-count disclosure makes thin evidence visible; the advisory posture means a false `met` blocks nothing |
| A probe mutates the repository or is not build-free | Inherited directly from `derived-artifact-probe-lib.sh`'s documented contract: bounded `timeout`, no elevated privilege, and a declaration that is not in fact build-free is a loud named failure attributed to the declaration |
| Probe execution at conclusion-stage adds wall-clock cost to every `/orchestrate` run | Zero probes exist today, so the cost is zero until evidence is authored; the per-probe bound is already named and bounded; if it later matters, the advisory block is trivially gated behind a flag |
| The "one statement" Anti-Fluff Rule and the multi-clause corpus stay in disagreement (Finding 8) | Out of scope here and reported rather than resolved; `gate_evidence[]` being an array accommodates either outcome without a schema change |
| Record-versioning and task-reference rules bite on new `agent-system/**` prose | Both rules are advisory-only under `agent-system/**` for the "no longer"/"previously" family (per a recorded prior finding), so the implementing phase must grep its own new `+` lines rather than rely on a gate |

## Context Extension Recommendations

- **Topic**: The gate-evidence model and its rejected alternatives
- **Gap**: `context/standards/repo-level-declarations.md` already owns both the
  `derived_artifact_probes` schema and "The Maturity Predicate" section (whose own ruling states
  that the predicate "never verifies that the free-prose `gate` field is semantically
  satisfied"). That sentence names exactly the hole this task fills, and nothing documents how it
  is filled.
- **Recommendation**: Add a section to `context/standards/repo-level-declarations.md` recording
  D1-D5 above, anchored off the existing maturity-predicate section so the two rulings read as
  one story. `gate_evidence` is a per-entry state field rather than a repo-level declaration, so
  the field reference itself belongs in
  `context/reference/state-management-schema.md` beside the `primary_goals` /
  `roadmap_milestones` rows that 759 already rewrote, with the standards section carrying the
  decision record and the pointer.

## Appendix

### Measurement commands used

```bash
# Corpus survey: goals, milestones, gate presence, batch counts, review state
jq -r '.primary_goals[] | if type=="string" then "[string]" else .id end' specs/state.json
jq -r '.roadmap_milestones[] | "\(.id) \(.progress.status) \(.review.state // "none") \(.batches|length)"' specs/state.json

# Clause counts, pattern A (semicolon only) -> 87
jq -r '(.primary_goals[]|select(type=="object")|select(.gate)|.gate),(.roadmap_milestones[]|select(.gate)|.gate)' \
  specs/state.json | tr ';' '\n' | grep -c '[A-Za-z]'

# Clause counts, pattern B (semicolon or " and ") -> 117
jq -r '(.primary_goals[]|select(type=="object")|select(.gate)|.gate),(.roadmap_milestones[]|select(.gate)|.gate)' \
  specs/state.json | tr ';' '\n' | sed 's/ and /\n/g' | grep -c '[A-Za-z]'

# Gates containing no semicolon -> G1 G3 M20
jq -r '(.primary_goals[]|select(type=="object")|select(.gate)|"\(.id) \(.gate)"),(.roadmap_milestones[]|select(.gate)|"\(.id) \(.gate)")' \
  specs/state.json | awk '{n=gsub(/;/,";"); if(n==0) print $1}'

# Closed milestones carrying batches -> 0 of 8
jq '[.roadmap_milestones[]|select(.progress.status=="closed" and (.batches|length)>0)]|length' specs/state.json

# Member census: 75 declared, 4 with a summary artifact, 13 archived
# (full expression in the research transcript; reduce-based lookup over active_projects)

# This repo's own declarations -> extensions, integration_branch, version (no probes)
jq -r 'keys[]' .claude-extensions.json
```

### Key reference paths

- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` -- the shared done-ness
  rule and the documented reason a closed milestone's members are dropped
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` -- the
  `review.state: none -> prepared` firing site, with no gate check in its path
- `agent-system/extensions/core/scripts/orchestrate-conclusion-roadmap.sh` -- the two existing
  advisory blocks, positioned after the handoff block
- `agent-system/extensions/core/scripts/lib/derived-artifact-probe-lib.sh` -- the bounded-probe
  execution contract D1 adopts
- `agent-system/extensions/typescript/scripts/typescript-verify.sh` -- the three-state,
  never-collapsed outcome vocabulary and unconditional `exit 0`
- `agent-system/extensions/core/scripts/check-working-tree-residue.sh` -- core's own advisory
  `check-*.sh` naming, placement and exit posture
