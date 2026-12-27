# Research Report: Task #798

**Task**: 798 - Let a task name a prerequisite that lives in another repository, and make the
batch surfaces say so, so a cross-repository ordering constraint stops living only in the
operator's head.
**Started**: 2026-12-23T18:40:00Z
**Completed**: 2026-12-23T19:05:00Z
**Effort**: medium (one new field across a schema/writer/validator/two-surfacing-site/docs/tests
chain, all additive, all under `agent-system/extensions/core/`)
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/{orchestrate-predispatch-review.sh,
  orchestrate-suggest-next-batch.sh, validate-state.sh, update-task-status.sh}`,
  `context/schemas/state-schema.json`, `context/reference/state-management-schema.md`,
  `rules/state-management.md`, `context/patterns/cross-repo-task-migration.md`,
  `context/patterns/file-footprint-overlap.md`, `context/contracts/{route-verdict.md,
  research-route-rubric.md}`
**Artifacts**:
- This report: `specs/798_external_prerequisite_declared_and_surfaced/reports/01_external-prerequisite-declaration.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- A directly-applicable precedent already exists for exactly this shape: `migrated_from`
  (`context/schemas/state-schema.json`) is a documented-optional, per-entry object that names
  another repository and is explicitly "purely informational... MUST never affect dispatch
  eligibility, dependency waves, or admission." The new field should be modeled on it, not
  invented from scratch.
- The codebase has already adjudicated the cross-repo status-reading question, in the opposite
  direction from "build a reader": `file-footprint-overlap.md`'s "Cross-Repository Scope --
  Adjudicated Limitation" subsection records a settled ruling — "SCOPE -- RULED: PER-REPO. ...
  No cross-repo global queue and no global-ready schema requirement" — reached after a concrete
  counterexample. Recommendation: **rule that the surface names the prerequisite without
  claiming its state** (WORK item 4's second option), not the cheap-reader option.
- Recommended field: `external_prerequisites` (array of objects, sibling of `dependencies` and
  `file_scope` on the task entry), each entry `{repo, anchor, note}`. The name and shape are
  chosen specifically to be unmistakable for a gating edge (see Decisions).
- Both surfacing sites have a single, already-existing choke point each: `render_verdict_evidence()`
  in `orchestrate-suggest-next-batch.sh` (the one function both Mode A and Mode B, and the
  Defect-1 second pass, all call to print a per-task line), and a new lettered class
  (`Class L`, next unused letter after K) in `orchestrate-predispatch-review.sh`'s existing
  single-jq-pass Class A/B/F/G query.
- Writer: two new `update-task-status.sh` flags, `--external-prereq-set=<json-array>` and
  `--external-prereq-clear`, unconditioned on `operation`/`target_status` (unlike
  `--hold-reason`), since the field's lifecycle is independent of this task's own phase
  transitions.

## Context & Scope

**What was researched**: how to let a task record declare, advisorily, that it is waiting on a
record in a different repository's `specs/state.json` — without creating any cross-repository
read, write, gate, or admission dependency — and how to surface that declaration at exactly the
two named sites (`orchestrate-suggest-next-batch.sh`, the batch-suggestion command behind `/next`
and `/orchestrate`'s own end-of-run suggestion; and `orchestrate-predispatch-review.sh`, the
pre-dispatch advisory report). The task also asks research to resolve whether a cheap, fail-soft
read of the external record's live status is worth building, or whether the surface should
decline to claim any state at all.

**Constraints respected during research**: additive-only (no admission verdict, defer gate,
cycle charge, or exit-status change may ever depend on this field); no write to another
repository; no synchronization of records between stores; every path considered stays under
`agent-system/extensions/core/`.

**Ground measured**: `dependencies` is indeed a flat array of integers scoped to one
`specs/state.json` (confirmed via `context/reference/state-management-schema.md`'s "Dependencies
Field" section and `scripts/validate-state.sh`'s Check 1/4/5 validation of that shape) — no
existing field expresses a cross-repository edge, and `orchestrate-batch-admit.sh`'s Kahn-wave
computation and `task-lock.sh`'s overlap predicate are both explicitly, by design, scoped to one
repository's own `specs/state.json` (`file-footprint-overlap.md`'s "No cross-repository scope"
Non-Goal, see Findings below).

## Findings

### Codebase Patterns

**`migrated_from` is the load-bearing precedent.** `context/schemas/state-schema.json` already
defines a per-entry, documented-optional object field whose entire purpose is to name another
repository on a task record without ever affecting dispatch:

> "Documented-optional. Provenance stamped on a record relocated from another repository by the
> cross-repo task migration procedure (`context/patterns/cross-repo-task-migration.md`). Purely
> informational: it MUST never affect dispatch eligibility, dependency waves, or admission.
> Records where the record came from and which migration-time decisions were taken, so a reader
> can audit the move without the source repository. The number in `project_number` is the source
> repository number AT MIGRATION TIME and is not stable under that repository's vault
> renumbering — `project_name` is the durable anchor."

This settles two of the four research sub-questions in WORK item 1 by direct precedent: (a) the
field belongs at the per-entry level (`active_projects[]`), not top-level; (b) the durable-anchor
convention is already decided elsewhere in this schema as `project_name` (never a bare
`project_number`, which is renumbered). `migrated_from` is also already present in both
`validate-state.sh`'s `KNOWN_ENTRY_FIELDS` array (Check 4) and the schema's
`definitions.projectEntry.properties`, confirming the two-list-kept-in-sync pattern the new field
must also join (see Risks).

**`context/patterns/cross-repo-task-migration.md`** documents, in prose, the companion procedure
for a record that *moves* between repositories (as opposed to one that merely *names* an
external record it is waiting on, which is this task's scope). Its "Recording the migration"
section gives the `migrated_from` JSON shape verbatim and its own durable-anchor framing:

> "Pair any number in the pointer with a durable anchor — the `project_name` slug, the named
> source-store file, an `iss_*` id. Bare cross-repo numbers are especially unstable."

This is the direct anchor precedent WORK item 1 asks research to resolve ("project_name, title,
or a repo-qualified pair"): **prefer `project_name`** when the author knows the external repo's
slug; fall back to a free-text title only when it is not known or not stable. Unlike
`migrated_from` (recorded by a human/agent performing an actual migration, who necessarily reads
the source record), a declared external prerequisite may be authored by someone who only knows
the external task's human-readable description — so the new field's anchor sub-field should
accept either, as free text, rather than enforcing `project_name` shape.

**The cross-repo status-reading question is already adjudicated — in the "don't build it"
direction.** `context/patterns/file-footprint-overlap.md`'s "## Non-Goals" section states
plainly: "No cross-repository scope: when two repositories' task spaces file work against one
shared source store..., this predicate and every consumer wired to it see only the invoking
repository's own `specs/state.json`... Accepted risk, detected manually." Its own
"Cross-Repository Scope — Adjudicated Limitation" subsection then walks a real counterexample (a
commit that landed from one repository's dispatch while two near-identical task records sat
unstarted in another repository's `specs/state.json`, invisible to either repository's overlap
machinery) and records the settled ruling:

> "SCOPE — RULED: PER-REPO. One queue per repository, living beside the existing session
> registry. No cross-repo global queue and no global-ready schema requirement: file_scope
> conflicts are inherently per-repo, so a global queue would carry no information the per-repo
> one lacks."
>
> "The adjudication. Examined against the counterexample above and upheld on 2026-11-06: no
> cross-repo gate, global queue, or global-ready schema is built."

This ruling is about overlap/queue scope specifically, but its reasoning transfers directly to
"should this advisory surface attempt to read the external repository's live status": the
counterexample shows that even a *same-machine, same-source-store* pair of repositories already
accepts manual detection over building a reader, and the task's own live instances (a Sapience
hackathon record, a primary-source cost check) are exactly this same-machine same-source-store
shape. Building a reader for the advisory surfaces alone would be new cross-repository
infrastructure the rest of the system has deliberately declined to build, for a strictly weaker
case (display-only, not even admission-relevant).

**`render_verdict_evidence()` in `orchestrate-suggest-next-batch.sh`** (line 1088) is the single
choke point for per-task rendering: `suggest_from_candidates()`'s main loop (line ~1354),
`propose_edge_for_pair()`'s re-probe (line ~1182), and the Defect-1 conflict-free-subset second
pass (line ~1402) all call it to print the `  - task ${tn}: admit|defer (...)` line for every
task in a rendered batch. `STATE_FILE` is already a script-global (`line 318`), so a per-task
state.json lookup inside this function is a one-line addition with no plumbing change.

**`orchestrate-predispatch-review.sh`'s existing Class A/B/F/G jq program** (lines ~324-396) is a
single `jq -n -c` invocation over an already-loaded `--slurpfile state_arr "$STATE_FILE"`, scoped
to `$cands` (the invocation's own candidate set) exactly like Class F (missing/null/empty
`file_scope`) already is. A new class reading `external_prerequisites` off each candidate's own
entry fits this exact shape — no subprocess call, no new state read, appended as one more
comma-separated jq generator in the same program, with its own `echo "-- Class L: ... --"` report
section following Class K's pattern (candidate-scoped scan, "0 findings" default line, never
admission-relevant).

**`KNOWN_ENTRY_FIELDS` / schema drift test.** `validate-state.sh`'s Check 4 header states the pair
is drift-tested: "`scripts/tests/test-validate-state.sh` asserts set equality in both directions
between this array and the schema's `definitions.projectEntry.properties`... A one-sided edit
therefore fails that suite outright." Any plan must add the new field name to BOTH
`KNOWN_ENTRY_FIELDS` (`validate-state.sh`) and `definitions.projectEntry.properties`
(`context/schemas/state-schema.json`) in the same change, or the existing test suite fails by
design.

**Validator check numbering.** The highest existing check is Check 16 (`blocked_cause` shape,
WARN-only, base mode). A new shape check for `external_prerequisites` is naturally Check 17,
following the established WARN-only-in-base-mode / `--strict`-promotable pattern already used for
`dependency_rationale` (Check 14), `route_verdict` (Check 15), and `blocked_cause` (Check 16) —
all advisory-first fields with a stated promotion criterion, never hard-FAIL from day one.

**Writer flag precedent.** `update-task-status.sh`'s `--hold-reason=<string>` flag is the closest
existing precedent for "a flag that sets one advisory field," but it is deliberately *restricted*
to one `operation`/`target_status` pair (`preflight`+`hold`) because a hold reason is meaningless
outside a hold transition. `external_prerequisites` has no such coupling to a status transition —
an operator may notice or resolve the external blocker at any point in the task's lifecycle,
independent of this task's own phase — so the new flags should NOT carry an operation/status
restriction, following `--dispatch-seq`'s unconditioned-acceptance precedent instead of
`--hold-reason`'s restricted one.

### External Resources

None consulted — this is a purely internal (`agent-system/extensions/core/`) mechanism question
with no external library, API, or documentation surface. Codebase precedent fully answered every
open question.

### Generated/Derived Companion Surfaces

None identified. `.claude-extensions.json` declares no `coupled_generated_surfaces` entries
(checked directly: the key is absent). The deployed `.claude/` mirror of every source-store file
this task would touch is the ordinary source-store/deploy relationship already governed by
`rules/source-store-deploy-boundary.md` — not a generator-owned companion surface requiring its
own regeneration step beyond the standard redeploy. The one genuine "two places must move
together" pairing in scope is `validate-state.sh`'s `KNOWN_ENTRY_FIELDS` array against
`context/schemas/state-schema.json`'s `definitions.projectEntry.properties` — this is an
existing, already drift-tested parallel-maintenance pair (see Findings above and Risks below), not
a generated/derived surface in the sense this subsection means (nothing regenerates one from the
other; a test merely asserts they stay in sync).

## Recommendations

1. **Field name and placement**: `external_prerequisites`, a per-entry array field on
   `active_projects[]` entries (sibling of `dependencies`, `file_scope`, `migrated_from`), default
   absent/`[]`, state.json-only (no TODO.md rendering — matching `file_scope`'s and
   `research_questions`' own convention, since this is operator/agent-facing advisory metadata,
   not a user-facing status marker).

   **Why this name will not be mistaken for a gating edge**:
   - It shares no vocabulary with `dependencies` (no "depends", "blocks", "requires") or with
     `blocked_cause` (no "blocked") — a reader scanning field names cannot pattern-match it onto
     either existing gating mechanism.
   - It is plural and array-shaped from the start (unlike `dependencies`, whose entries are bare
     integers consumed by a Kahn-wave algorithm), signalling "a list of facts to display," not "a
     list of edges to traverse."
   - Its entries are object-shaped with a `note` (free prose) field — `dependencies[]` entries are
     always bare integers; an object can never be accidentally `index()`-matched against the
     integer array `orchestrate-batch-admit.sh`'s overlap/wave code consumes.
   - `rules/state-management.md`'s new section (Recommendation 6) states the non-gating property
     in the rule text itself, the same place `blocked_cause`'s derived-`[BLOCKED]` distinction is
     already stated — so a reader of the rule, not only the schema, sees the disclaimer.

2. **Per-entry shape**: `external_prerequisites: [{repo, anchor, note}]`, each key a non-empty
   string:
   - `repo` — the other repository's name or path (free text; this is a human-facing label, not a
     resolvable filesystem path — see Recommendation 4).
   - `anchor` — the durable anchor for the external record: prefer the external repository's
     `project_name` slug when known (matching `migrated_from`'s already-settled convention);
     accept a free-text title when the slug is not known or not stable. No separate
     `anchor_kind` discriminator field — the string is self-describing prose, and a fourth schema
     key would be pure bookkeeping no consumer needs.
   - `note` — one sentence (free text, not length-enforced) stating what is being waited on, e.g.
     "proof the offload transport works on a real control rather than a toy."

   This directly matches the task's own two live instances: `{repo: "~/Projects/Sapience/sapience-hackathon",
   anchor: "<external project_name or title>", note: "proof the offload transport works on a
   real control rather than a toy"}` and the analogous primary-source cost-check instance.

3. **Validation** (`scripts/validate-state.sh`, new Check 17, WARN-only in base mode, matching
   Checks 14-16's advisory-first posture and stated promotion criterion): each entry is an
   object; `repo`, `anchor`, `note` are all present and non-empty strings; an off-shape entry (not
   an object, or missing/empty a required key) WARNs naming the task number and the specific
   defect, never FAILs — consistent with `dependency_rationale` (Check 14) and `blocked_cause`
   (Check 16), neither of which is promoted to hard-FAIL at introduction. Add
   `external_prerequisites` to both `KNOWN_ENTRY_FIELDS` (`validate-state.sh`) and
   `definitions.projectEntry.properties` (`context/schemas/state-schema.json`) in the same change
   to satisfy the existing drift test in `scripts/tests/test-validate-state.sh`.

4. **Writer** (`scripts/update-task-status.sh`): two new flags, unconditioned on
   `operation`/`target_status` (unlike `--hold-reason`, which is restricted to
   `preflight`+`hold`):
   - `--external-prereq-set=<json-array>` — validates the array-of-`{repo,anchor,note}` shape
     (same malformed-value-is-a-hard-error posture as `--file-scope-add`/`--research-questions`)
     and overwrites `external_prerequisites` wholesale. Overwrite, not additive-merge, is
     deliberate here (unlike `file_scope`'s additive-only convention): the field is operator- or
     agent-declared advisory state about a small, rarely-changing list, not an accumulating
     discovery log, and "sets... it" is literally the verb the task description uses.
   - `--external-prereq-clear` — removes the key entirely (mirrors the omit-the-key-when-absent
     convention `parent_task`/`dependency_rationale` already use; never writes a literal `null` or
     `[]`).
   - Both ride in the same mutex-guarded `state-write.sh` transform as any other requested change,
     exactly like `--file-scope-add`, `--hold-reason`, and `--route-verdict` already do. No new
     operation/status restriction is added — a plan should actively confirm this absence of
     restriction is intentional, not an oversight, since every other single-field setter flag in
     this script (`--hold-reason`) IS restricted; `external_prerequisites` is the first of this
     family that deliberately is not, and the implementation should say so in a comment at the
     validation site to pre-empt a future "why isn't this restricted like `--hold-reason`" review
     question.

5. **Surfacing site 1 — `orchestrate-suggest-next-batch.sh`**: extend `render_verdict_evidence()`
   (line 1088) to, after printing each task's admit/defer line, do one cheap `jq` lookup of that
   task's own `external_prerequisites` off the already-global `$STATE_FILE` and, when non-empty,
   print one additional indented line per entry, explicitly labelled advisory and non-gating,
   e.g.: `    [external prerequisite, not gated here] repo: ... — anchor: ... — note: ...`. This
   reaches every rendering call site (`suggest_from_candidates()`'s main and second-pass loops,
   `propose_edge_for_pair()`'s re-probe) for free, since all three already funnel through this one
   function.

6. **Surfacing site 2 — `orchestrate-predispatch-review.sh`**: add a new candidate-scoped
   generator to the existing Class A/B/F/G jq program (no new subprocess call, no new state read)
   producing `{class: "L", task_number, entries: [...]}` for any candidate whose
   `external_prerequisites` is non-empty, and a matching `echo "-- Class L: Declared external
   prerequisite (advisory, non-gating) --"` report section following the existing per-class
   pattern (a "0 findings" default line; each finding line explicitly states the surface does not
   check whether the named prerequisite is satisfied). "Charged against nothing" (the task's own
   wording) is automatically satisfied: this script's entire report-only path already never writes
   to `state.json`, never defers, and never affects any cycle/budget accounting.

7. **The status question (WORK item 4) — recommend ruling, not building**: name the prerequisite
   without claiming its state. Do NOT build a cheap/fail-soft read of the external repository's
   live status. Rationale: (a) `file-footprint-overlap.md`'s own adjudicated "SCOPE — RULED:
   PER-REPO... no cross-repo global queue" ruling already declined equivalent (and more
   consequential — overlap/admission-relevant, not merely display) cross-repository reading
   infrastructure for a same-source-store pair of repositories, the exact shape of this task's own
   cited live instances; (b) the task's own CONSTRAINTS section rejects a cross-store read "into
   an admission path" as "large, stateful and failure-prone" — the same three adjectives apply
   undiminished to a read from a display-only path, since resolving `repo` to a readable
   filesystem path, handling "absent," "unreadable," and "mid-write" distinctly, and keeping that
   logic correct under every possible `repo` value (a relative path, an absolute path, a
   non-existent path, a path on an unmounted drive) is exactly the stateful-and-failure-prone
   surface being avoided, just relocated one layer down; (c) the task's own text states plainly
   that "guessing a status is worse than declining to show one," and even a "fail-soft, read-only"
   attempt is a guess the moment `repo` resolves to something that exists but is stale, mid-write,
   or governed by a different filesystem layout than assumed. Under this ruling, every clause of
   WORK item 4's "status" question is satisfied vacuously and honestly: no read is ever attempted,
   so there is nothing to degrade when the other repository is absent, unreadable, or mid-write —
   the surface's own rendered text states this limitation explicitly (e.g. "advisory only; this
   surface does not check whether it is satisfied") rather than leaving it implicit.

## Decisions

- **Field name**: `external_prerequisites` (not `external_dependencies`, `blocked_on_external`,
  or any synonym containing "depend"/"block") — see Recommendation 1's rationale for why this
  specific name resists being mistaken for a gating edge.
- **Shape**: array of `{repo, anchor, note}` objects, not a single object and not a string —
  array because the task description's own WORK item 1 says "per external prerequisite" (plural
  in principle), object-per-entry because a bare string cannot carry the three distinct pieces of
  information (where, which record, what) without inventing an ad hoc delimiter convention.
- **Anchor convention**: free-text string, `project_name`-preferred-but-not-enforced — not a
  structured `{kind, value}` pair. A fourth schema key distinguishing "this is a project_name"
  from "this is a title" has no consumer that would ever branch on it; the distinction is purely
  for a human reader, who reads prose regardless of which kind it is.
- **Status question**: declare without claiming state (Recommendation 7) — explicitly NOT the
  cheap-reader alternative WORK item 4 also offered. This is the one place this report makes a
  judgment call the task description left genuinely open ("either... or..."); the call is made
  here, with full rationale, so a plan does not need to re-litigate it.
- **Writer restriction**: no operation/target_status restriction on the two new flags — contrasts
  deliberately with `--hold-reason`'s restricted precedent; see Recommendation 4.
- **Validator severity**: WARN-only in base mode (not FAIL), matching the already-established
  advisory-first introduction pattern for every structured-object field added since
  `dependency_rationale` (Check 14).

## Risks & Mitigations

- **Risk**: `KNOWN_ENTRY_FIELDS` (`validate-state.sh`) and
  `definitions.projectEntry.properties` (`context/schemas/state-schema.json`) are a hand-kept,
  drift-tested pair (`scripts/tests/test-validate-state.sh`). Adding the new field to only one
  side fails that test outright. **Mitigation**: a plan phase must touch both files together, and
  the implementation agent should run `scripts/tests/test-validate-state.sh` before declaring the
  phase green — this is an existing test, not a new one to write.
- **Risk**: a future reader could, despite the naming care in Recommendation 1, still try to wire
  `external_prerequisites` into `orchestrate-batch-admit.sh`'s overlap/wave computation "for
  completeness." **Mitigation**: the schema description text (modeled on `migrated_from`'s own
  wording) should carry the identical "MUST never affect dispatch eligibility, dependency waves,
  or admission" sentence verbatim, and `rules/state-management.md`'s new section should state the
  non-gating property in rule text (DONE WHEN's own requirement) rather than relying on the
  schema comment alone.
- **Risk**: scope creep toward building the cross-repo status reader after all, once an
  implementer notices "it would be easy to add a `--try-read-status` flag." **Mitigation**:
  Recommendation 7 and the Decisions section state the ruling with its rationale explicitly, so a
  plan or implementation agent re-reads this report's reasoning rather than re-deciding the
  question independently mid-implementation.
- **Risk**: the two surfacing sites could drift in how they label the advisory (one says
  "advisory," the other says "non-gating," a reader infers two different mechanisms).
  **Mitigation**: use one shared phrase across both rendered outputs — e.g. "declared, not
  gated" — stated identically in `render_verdict_evidence()`'s new line and
  `orchestrate-predispatch-review.sh`'s new Class L section header/body.

## Context Extension Recommendations

None. Every fact needed to design this field was already documented in existing context files
(`cross-repo-task-migration.md`, `file-footprint-overlap.md`'s adjudicated-limitation subsection,
`state-management-schema.md`'s field-reference conventions). No gap was found.

## Appendix

- Searches performed: `grep` across `agent-system/extensions/core/context/` for "durable anchor",
  "cross-repository", "external repo", "other repository" (found `cross-repo-task-migration.md`,
  `file-footprint-overlap.md`'s Non-Goals/Adjudicated-Limitation subsections,
  `state-schema.json`'s `migrated_from` definition); `grep` for an existing
  `external_prerequisite`/`external_prereq` naming collision (none found).
- Files read in full or in relevant part: `agent-system/extensions/core/scripts/{orchestrate-predispatch-review.sh,
  orchestrate-suggest-next-batch.sh}` (header comments and the relevant function bodies);
  `agent-system/extensions/core/scripts/validate-state.sh` (Checks 3, 4, 14-16);
  `agent-system/extensions/core/scripts/update-task-status.sh` (flag-parsing and `--hold-reason`
  validation sections); `agent-system/extensions/core/context/reference/state-management-schema.md`
  (Dependencies/Dependency Rationale/Parent Task/File Scope/Research Questions/Route Verdict
  Field sections); `agent-system/extensions/core/context/schemas/state-schema.json` (`migrated_from`
  definition); `agent-system/extensions/core/rules/state-management.md`;
  `agent-system/extensions/core/context/patterns/{cross-repo-task-migration.md,
  file-footprint-overlap.md}`; `agent-system/extensions/core/context/contracts/{route-verdict.md,
  research-route-rubric.md}`.
- No web search was performed — the question is purely internal to this agent system's own
  schema/writer/validator/surfacing conventions.
