# Research Report: Task #480

- **Task**: 480 - Advisory detector for research tasks stranded at RESEARCHED with artifacts but
  no named landing target
- **Started**: 2026-12-15T00:00:00Z
- **Completed**: 2026-12-15T00:00:00Z
- **Effort**: low
- **Dependencies**: 479 (`task_landing_target_requirement`) — terminal/completed; this record is
  its named, explicit follow-up (see that record's own Follow-ups section).
- **Sources/Inputs**:
  - Codebase: `agent-system/extensions/core/context/standards/task-creation-standard.md`,
    `scripts/validate-state.sh`, `scripts/assess-repo-health.sh`,
    `context/patterns/task-abandon-mode.md`, `context/formats/return-metadata-file.md`,
    `context/schemas/state-schema.json`, `context/reference/state-management-schema.md`,
    `commands/todo.md`, `context/standards/shell-strict-mode.md`,
    `scripts/check-deploy-freshness.sh`, live `specs/state.json`/`specs/archive/state.json`,
    live `.return-meta.json`/report files for the two currently-RESEARCHED tasks, live
    `.claude-extensions.json` / `git log` deploy-freshness comparison.
  - No web search was needed; this is a purely internal-codebase detection/wiring question.
- **Artifacts**: this report
  (`specs/480_stranded_research_task_detector/reports/01_stranded-research-task-detector.md`)
- **Standards**: report-format.md, subagent-return.md
- **Landing Target**: a library module (new script
  `agent-system/extensions/core/scripts/check-stranded-research.sh`), wired into
  `scripts/assess-repo-health.sh` (not `scripts/validate-state.sh` — see Decisions/Findings
  below), with its relationship to the landing-target definition recorded as a document section
  in `context/standards/task-creation-standard.md`.

## Executive Summary

- The landing-target definition this detector checks against is already live:
  `task_landing_target_requirement` (record 479) is completed/archived, and its
  `return-metadata-file.md` output already names `stranded_research_task_detector` by slug as
  the `landing_target` field's own "retrospective consumer." The dependency is satisfied; nothing
  blocks scoping this detector now.
- **Wiring ruling (the dispatch's central open question): `scripts/assess-repo-health.sh`, not
  `scripts/validate-state.sh`.** `validate-state.sh`'s `--strict` flag promotes its ENTIRE
  `WARNINGS` counter to exit-blocking with no per-check carve-out — any check added there via the
  existing `log_warn` idiom would, under a future `--strict` invocation, violate the dispatch's
  own hard constraint that this check's exit code must never change. `assess-repo-health.sh` has
  no such mechanism: its exit code is categorically never a function of content findings (0 on
  success regardless of status; nonzero only for usage/tool-unavailable errors), which makes the
  hard constraint hold by construction rather than by convention.
- Confirmed, live-reading `validate-state.sh`, that under this ruling the file needs **no edit at
  all**: it only checks that the top-level key name `repository_health` is a KNOWN top-level
  field (line 881); it never validates that object's own sub-shape, so a new sub-field added
  there is invisible to it.
- Run live against the real backlog: of the two tasks currently at `[RESEARCHED]`
  (`#679 sapience_collaborator_setup_for_plain_claude_code`, `#640 guard_derived_percentage_claims`),
  **both** would be flagged — neither's `.return-meta.json` carries a `landing_target` field, and
  neither report states one in its metadata, even though both were produced well after record
  479 landed (Dec 6 and Dec 8, against a Nov 29 landing). The gap is not in old pre-contract
  backlog debt; it is that no research agent definition (e.g. `general-research-agent.md`, the
  very agent writing this report) was ever updated to actually emit the field the contract
  requires. That gap is outside this task's file scope but is the direct, concrete reason the
  detector's first real run will report 100% (2/2).
- A second, repository-conditional finding undercuts the dispatch description's own "leaves
  version control" framing as written: this repository's `.gitignore` does **not** exclude
  `specs/archive/` (confirmed by grep and by `git ls-files` on an already-archived task
  directory, #479 itself, which is fully tracked post-archival). `task_landing_target_requirement`'s
  own Decision 4 already established this precisely — "the archival-loss risk... is a property
  of a repository whose `.gitignore` excludes `specs/archive/`, which this repository's does
  not." The detector's output text must phrase the loss conditionally, not as an unconditional
  claim true of this repository today.
- A third ambiguity needs the planner's explicit ruling, not mine: `task-creation-standard.md`
  states in so many words that "a located obstruction is a complete outcome, not a failure **and
  not a stranding**" — yet a located obstruction is exactly the `resolved: false` case, which
  also "names no landing target" in the literal sense the dispatch's acceptance text uses. I
  recommend NOT flagging a `resolved: false` entry that carries a complete obstruction object
  (consistent with the standard's own word choice), flagging only a genuinely absent
  `landing_target` field or a malformed/incomplete obstruction — see Decisions below for the
  full reasoning and the alternative reading.

## Context & Scope

Task 480 builds a periodic, backlog-wide, advisory-only detector for a `[RESEARCHED]` task that
carries vehicle-only artifacts (a report, or a hypothetical future "probe" artifact type) and no
declared landing target — the backlog-wide counterpart to the single-task, archival-time check
`commands/todo.md` Step 3 already runs (`landing_target_warnings[]`). The detector's own
definition of "no landing target" is supplied entirely by `task_landing_target_requirement`
(record 479), which is complete; this research round's job was to (a) confirm that dependency is
genuinely satisfied and pin down its exact mechanics, (b) resolve the dispatch's own explicit
open question — which of two candidate surfaces (`validate-state.sh` or
`assess-repo-health.sh`) should own the check, and why — and (c) surface every concrete
constraint (schema, exit-code, shellcheck, fixture-test, redeploy) the plan phase will need. No
code was written this round; this is a research-only dispatch per `/orchestrate`'s phase
contract.

## Findings

### The Landing-Target Definition (record 479, already live)

`context/standards/task-creation-standard.md` (133 lines, confirmed both by direct read and
against its `index-entries.json` row) defines **landing target** exactly once: a durable
artifact OUTSIDE `specs/`, one of four admissible kinds — (1) a library module, (2) a
theorem-index-or-ledger row, (3) a document or manual section, (4) a tracked probe under
`specs/evidence/` (a narrow, repository-conditional kind, not a universal). A report under
`specs/{NNN}_{SLUG}/reports/` is explicitly a non-example — "the vehicle that carries a finding,"
never the destination.

The **Research-Phase Completion Contract** section requires a research dispatch to name its
landing target in BOTH places: the report's `## Metadata (required)` `- **Landing Target**:`
line (added to `report-format.md`), and the return metadata's top-level `landing_target` object
(added to `return-metadata-file.md`'s `### landing_target (optional)` section), with this exact
shape:

```json
{
  "resolved": true,
  "kind": "library-module | theorem-index-or-ledger-row | document-or-manual-section | tracked-probe",
  "target": "path or description",
  "obstruction": null
}
```

— or, when a target genuinely cannot be named, `resolved: false` with a non-null `obstruction`
object carrying four required parts (what was sought, which candidates were examined and
rejected, what would resolve it, who/what resolves it). The standard states this explicitly:

> "A located obstruction is a complete outcome, not a failure and not a stranding... A located
> obstruction keeps the research dispatch's `status` at `researched`, never `partial`, `blocked`,
> or `failed`."

`return-metadata-file.md`'s own `landing_target` field section already names this task by its
durable slug, confirming the dependency edge is real and already anticipated rather than
invented for this report: "`stranded_research_task_detector` is this field's retrospective
consumer, by its durable slug — a periodic check over the backlog for a `[RESEARCHED]` task
carrying no declared landing target."

**Where the field lives, mechanically**: `landing_target` is a top-level key of a task's own
`specs/{NNN}_{SLUG}/.return-meta.json` — NOT persisted into `specs/state.json` (confirmed: no
hit for `landing_target` in `state-schema.json`, `update-task-status.sh`, or
`validate-state.sh` — unlike `route_verdict`, which does get a `state.json`
`route_verdict`/`route_verdict_history` mirror). `.return-meta.json` is the correct source for
this detector to read regardless: it is durable, tracked, freshness-gated provenance (explicitly
carved out of the ephemeral-runtime-file `.gitignore` rules, which instead target only the
timestamped `.return-meta-*.json` variants), and the "Multiple Sequential Writers" convention
means the file's current content already reflects the LATEST round for a task currently at rest
— exactly the moment a detector reads it.

### Live Backlog Check (both currently-RESEARCHED tasks would be flagged)

```
jq -r '.active_projects[] | select(.status=="researched") | .project_number' specs/state.json
=> 679, 640
```

Both carry exactly one `report`-type artifact and nothing else. Both post-date record 479's
landing (completed 2026-11-29T09:45:00Z):

| Task | Report completed | `landing_target` in `.return-meta.json` | `- **Landing Target**:` in report |
|------|-------------------|-------------------------------------------|-------------------------------------|
| #679 `sapience_collaborator_setup_for_plain_claude_code` | 2026-12-06 | absent | absent |
| #640 `guard_derived_percentage_claims` | 2026-12-08 | absent | absent |

Both would be flagged by the detector as specified. This is not old pre-contract debt; it
traces to a gap just outside this task's own file scope: `general-research-agent.md` (the agent
definition producing this very report) was never updated by record 479 to actually emit the
`landing_target` field or metadata line — record 479's own "What Changed" list touches
`report-format.md` and `return-metadata-file.md` (the field DEFINITIONS) but no agent definition
file (the field's PRODUCERS). Flagging this explicitly rather than silently working around it:
the detector built by this task will be correct and will report real findings, but those
findings will currently be nearly 100% of the live `[RESEARCHED]` population until a separate,
follow-up change wires agent definitions to the contract. That follow-up is out of this task's
scope (no agent-definition file is in the stated file scope) but is worth a named pointer in the
detector's own output or docstring so a reader does not mistake a 100% flag rate for a bug in the
check — consistent with the dispatch's own "if it is large, that is a finding about the backlog,
not a defect in the check" framing.

### The "leaves version control on archival" Framing Is Repository-Conditional, Not Universal

The dispatch description frames the loss as "leave version control when `/todo` moves the task
directory into the **gitignored** `specs/archive/`." Checked directly against this repository's
`.gitignore` (no `archive` entry at all, confirmed by full-file grep) and against a real
archived task directory:

```
git ls-files specs/archive/479_task_landing_target_requirement/ | head -5
=> specs/archive/479_task_landing_target_requirement/.orchestrator-handoff.json
   specs/archive/479_task_landing_target_requirement/.return-meta.json
   specs/archive/479_task_landing_target_requirement/handoffs/phase-1-handoff-...md
   ...
```

Every file in that archived directory is fully tracked. This repository's `specs/archive/` is
**not** gitignored, so archival here does not currently remove anything from version control.
This matches `task_landing_target_requirement`'s own Decision 4 verbatim: "`specs/evidence/` is
defined as a narrow, repository-conditional admissible kind, not a framework universal — the
archival-loss risk it hedges against is a property of a repository whose `.gitignore` excludes
`specs/archive/`, which this repository's does not." `context/patterns/task-abandon-mode.md`'s
own abandon-mode section states the same conditional framing for a sibling mechanism ("In a
repository whose `.gitignore` excludes `specs/archive/` (not a property of this framework
universally...)").

**Consequence for the plan**: the detector's advisory text must phrase the loss conditionally —
e.g. "would leave version control on archival, in a repository whose `.gitignore` excludes
`specs/archive/`" — and should compute that condition live (a one-line `git check-ignore` or a
`.gitignore` grep against `specs/archive/`) rather than asserting it unconditionally. An
unconditional claim would be actively false for THIS repository right now, which undercuts the
dispatch's own "make the loss concrete" goal — a false "this removes 3 files from version
control" line is worse than no line at all.

### The Wiring Decision: `assess-repo-health.sh`, Not `validate-state.sh`

Both candidates the dispatch names were read in full.

**`validate-state.sh`** (1955 lines) carries 17 numbered, state.json-level checks (`Check 1`
through `Check 16`, plus an unnumbered duplicate-`project_number` check), every one of which
reports via three shared counters (`PASSED`/`WARNINGS`/`FAILED`, via `log_pass`/`log_warn`/
`log_fail`). Its `--strict` flag (opt-in, no live caller passes it today — confirmed by the
script's own header's caller enumeration: `commands/task.md`, `scripts/verify-deploy.sh` Gate
10, two test suites, none with `--strict`) folds the ENTIRE `WARNINGS` counter into the
exit-blocking total:

```bash
if [[ "$STRICT_MODE" == "true" ]]; then
  total_issues=$((FAILED + WARNINGS))
else
  total_issues=$FAILED
fi
```

There is no per-check exemption from this promotion — every existing `WARN`-level check
(including the judgment/business-rule checks closest in spirit to this one, Check 14's
`dependency_rationale` consistency and Checks 15/16's `route_verdict`/`blocked_cause` shape
checks) is subject to it. Adding a new `Check 17` for stranded-research detection via the same
`log_warn` idiom would be FINE for every caller that exists TODAY, but would silently become
exit-blocking the first time any caller — an operator running `validate-state.sh --strict`
directly, or a future caller this dispatch cannot anticipate — passes `--strict`. The dispatch's
own acceptance criterion is unconditional ("The check's exit code is unaffected by **any**
finding it emits") and its hard constraint is phrased the same way ("never change an exit code
that something else consumes"). A design that depends on every future caller happening not to
pass one specific flag is not that guarantee; it is a latent trap the next `--strict` adopter
walks into.

**`assess-repo-health.sh`** (267 lines) has no such mechanism at all. Its own header states the
invariant directly in its Exit codes section: `0` on success, unconditionally, regardless of
`status`/`build_errors`/any emitted content; its only nonzero exits are usage errors (unknown
flag, missing `--root` argument) and a missing-`jq` environment error. Content findings
(`build_errors > 0`, `status: critical`) never touch the exit code by construction — the same
property `scripts/check-deploy-freshness.sh` documents explicitly for itself ("ALWAYS EXITS 0...
never changes an admission decision"). This makes the dispatch's hard constraint hold
structurally, not conventionally, for every present and future caller without exception.

**Confirmed independently**: `validate-state.sh` line 881 only checks that the top-level key name
`repository_health` is a recognized field — it never inspects that object's own sub-shape. A new
sub-field added under `repository_health` is therefore invisible to `validate-state.sh`'s
existing checks either way. Combined with the exit-code argument above, **`validate-state.sh`
needs no edit at all** under this ruling, despite being named a "candidate wiring site" in the
dispatch's stated file scope.

**On the dispatch's own follow-up question** ("decide whether a stranded count is that metric
[`manageable`/`concerning`] or a separate advisory entirely"): `status` in `assess-repo-health.sh`
is derived **solely** from `build_errors` (a structural-soundness probe: parseable/syntax-valid,
explicitly NOT "does this project's build/lint/test pass" per that script's own header). A
stranded-research count is a backlog-hygiene signal, categorically unrelated to structural
soundness. Folding it into `status`'s derivation would corrupt an already-tested, single-purpose
derivation with a second, unrelated concern. **Ruling: a separate, new field** (e.g.
`stranded_research_count`, optionally paired with a `stranded_research_tasks` array of
`{project_number, project_name, artifact_paths}`), never touching `status`'s own derivation or
the reserved `manageable`/`concerning` enum members.

**Natural fit with `/todo`'s own periodic cadence**: `assess-repo-health.sh` is invoked by
`commands/todo.md` Step 6.5 on EVERY `/todo` run (`health_json=$(bash
.claude/scripts/assess-repo-health.sh)`), independent of what gets archived that run — this is
already the periodic, backlog-wide surface the dispatch asks for, and already adjacent to the
single-task archival-time check in Step 3 the dispatch explicitly asks to stay consistent with
rather than duplicate.

### Concrete Scope Beyond the Dispatch's Stated File List

Following the `assess-repo-health.sh` ruling, these additional touch points were found necessary
that are NOT in the dispatch's stated three-file scope (which the dispatch itself says "the
planner may narrow or widen with cause" — this is that cause, stated explicitly):

- `agent-system/extensions/core/scripts/assess-repo-health.sh` — add the call to the new script
  and merge its output fields into the emitted JSON object; it does not currently read
  `specs/state.json` at all, so this is a genuinely new capability for it, scoped narrowly.
- `agent-system/extensions/core/context/schemas/state-schema.json` — `repository_health` carries
  `"additionalProperties": false` (confirmed, line ~79); a new sub-field is schema-invalid
  without an added property entry there.
- `agent-system/extensions/core/context/reference/state-management-schema.md` — its own
  "Repository Health Fields" table (a second, prose documentation site, distinct from the JSON
  schema) also enumerates every current sub-field; it needs the matching new row.
- `agent-system/extensions/core/scripts/tests/test-assess-repo-health.sh` — the existing
  fixture suite should gain assertions for the new field(s), alongside the dispatch's own
  required new `test-check-stranded-research.sh` (auto-discovered by
  `scripts/tests/run-all.sh`'s naming convention — no explicit registration needed for either
  test file, confirmed by that runner's own discovery-by-glob documentation).

Conversely, as established above, **`scripts/validate-state.sh` can likely be dropped from the
file scope entirely** under this ruling — it requires no edit.

### Shell Conventions for the New Script

`context/standards/shell-strict-mode.md`'s own admission tests classify a "keep going and report
everything" script as **Class B** (`set -uo pipefail`, no `-e`) — exactly
`check-deploy-freshness.sh`'s and `assess-repo-health.sh`'s own shape (neither sets `-e`;
`assess-repo-health.sh` uses `set -uo pipefail` explicitly). The new `check-stranded-research.sh`
should follow the same class: accumulate every stranded finding and report all of them, never
aborting partway through the backlog on one task's malformed `.return-meta.json`. `shellcheck`
(version 0.11.0, confirmed present on `PATH`) is already wired as Gate 22
(`lint-shellcheck.sh`) in `scripts/verify-deploy.sh` and as a suite in
`scripts/tests/run-all.sh` — no new lint plumbing is needed, only a shellcheck-clean script.

### Deploy Freshness, Re-Derived Live (Contradicts the Dispatch's Stated Premise)

The dispatch description asserts "The originating repo's `.claude/` currently reports STALE
against its source store." Re-derived live (not trusted from the description, per this
dispatch's own "Recorded Starting Position" note and the description's own instruction to
re-derive before citing):

```
recorded core source_git_head: d4126f241fd4f2defe2dcf8bb519e5ed1be1be2a
actual   core source_git_head: d4126f241fd4f2defe2dcf8bb519e5ed1be1be2a   -- FRESH
```

The `core` extension (the one every file in this task's scope lives under) is currently FRESH,
not stale — `bash .claude/scripts/check-deploy-freshness.sh` emits no WARN line for it. (A
different, unrelated extension, `git`, IS currently stale against a very recent commit; that is
outside this task's scope and territory and is not acted on here.) This does not change this
task's own obligation to redeploy after ITS edits land — any edit under
`agent-system/extensions/core/**` makes `core` stale again by construction, and the dispatch's
own acceptance criterion ("the tree is redeployed and no longer STALE") still applies to the
state the implementation phase itself produces, not to the state recorded at dispatch-composition
time 40 days ago.

### "Report or Probe Artifacts" — No Live "Probe" Artifact Type Exists Today

Checked across both the active and archived `state.json` stores:

```
jq -r '[.active_projects[].artifacts[]?.type] | unique' specs/state.json
=> ["implementation","plan","report","summary"]
jq -r '[.archived_projects[]?.artifacts[]?.type, .completed_projects[]?.artifacts[]?.type] | unique' specs/archive/state.json
=> ["handoff","implementation","plan","record","report","research","summary"]
```

No artifact anywhere in the live or archived backlog carries `type: "probe"`. The `artifactEntry`
schema's `type` field is a free string ("research, plan, summary, implementation, or an
extension-defined type"), not a closed enum, so "probe" is a forward-looking, currently-vacuous
case rather than a live one. The most coherent operational reading, consistent with
`commands/todo.md` Step 3's existing precedent (`non_report_artifact_count` = artifacts whose
`type != "report"`; a task with zero of those has no durable landed work) generalized one step:
treat any artifact whose type is in a small "vehicle-only" set — `report`, plus `probe` if/when
it is ever emitted — as NOT evidence of durable landing, and any other type (`plan`,
`implementation`, `summary`, `handoff`, or an unrecognized extension type) as evidence the task
already has durable follow-through, which should make it ineligible for this check regardless of
`landing_target`. This mirrors, rather than duplicates, the existing single-task check's own
logic, per the dispatch's own instruction to stay consistent with it.

## Decisions

1. **Wiring site: `scripts/assess-repo-health.sh`, not `scripts/validate-state.sh`.** Decisive
   reason: `validate-state.sh --strict` has no per-check exemption from its WARNINGS-to-FAIL
   promotion, which cannot coexist with the dispatch's unconditional "never change an exit code"
   hard constraint; `assess-repo-health.sh`'s exit code is structurally never a function of
   content. See Findings above for the full comparison.
2. **New metric field, not the reserved `manageable`/`concerning` status values.** `status` stays
   derived solely from `build_errors` (structural soundness); a stranded-research count is an
   unrelated backlog-hygiene signal and gets its own field(s), never folded into that enum.
3. **Detection source: each flagged task's own `.return-meta.json` `landing_target` field**,
   read per task directory resolved from `specs/state.json`'s `project_number`/`project_name`
   (the same zero-padding idiom used throughout this codebase's scripts — no dedicated shared
   helper exists or is needed for this). Absence of the field at all is the primary flag
   condition.
4. **Recommended (not mine to finalize): do not flag a complete located obstruction**
   (`landing_target.resolved == false` with a fully-populated `obstruction` object) — the
   standard's own words ("not a stranding") are explicit and more authoritative than the
   dispatch description's shorter "no landing target" phrasing. Flag only a genuinely absent
   `landing_target` field, or a `resolved: false` entry whose `obstruction` object is missing or
   incomplete (a malformed, not a located, outcome). This is presented as a recommendation with
   full reasoning, not a unilateral research-phase ruling, because it is a genuine reading
   question the planner should resolve explicitly against the acceptance criteria's own wording
   before implementation, and record the choice either way.
5. **The "leaves version control" claim must be computed live and phrased conditionally**, never
   asserted unconditionally — this repository's `specs/archive/` is not gitignored today, so an
   unconditional claim would currently be false here.
6. **File scope should be widened** (per the dispatch's own "may narrow or widen with cause"
   clause) to add `scripts/assess-repo-health.sh`, `context/schemas/state-schema.json`,
   `context/reference/state-management-schema.md`, and
   `scripts/tests/test-check-stranded-research.sh`, and can likely **drop**
   `scripts/validate-state.sh` entirely, per Decision 1.

## Recommendations

1. Build `agent-system/extensions/core/scripts/check-stranded-research.sh` as a standalone,
   `set -uo pipefail` (Class B), shellcheck-clean script modeled structurally on
   `check-deploy-freshness.sh` (always-exit-0-on-success invariant) and
   `test-assess-repo-health.sh`'s fixture-test shape (a clean control, a fires-direction fixture,
   and an enum-conformance check). Support both a human-readable advisory listing (project
   number, title, the concrete vehicle-only artifact paths, and the conditional archival-loss
   phrasing) and a `--json` machine-readable mode for `assess-repo-health.sh` to consume.
2. Wire it into `assess-repo-health.sh` as a new optional call that adds `stranded_research_count`
   (and, if the planner wants the concrete list surfaced through `repository_health` too,
   `stranded_research_tasks`) to the emitted JSON — never touching `status`'s own derivation.
   Do not also wire it into `validate-state.sh`, per Decision 1 — the dispatch explicitly asks
   for exactly one owning surface.
3. Add the new `repository_health` sub-field(s) to `context/schemas/state-schema.json` (next to
   the existing `phantom_paths` property, same object) and the matching row to
   `context/reference/state-management-schema.md`'s "Repository Health Fields" table.
4. Record the detector's relationship to the landing-target definition in
   `context/standards/task-creation-standard.md` as a short, additive section or paragraph (not
   a restatement of the four kinds or the gate contract — per that file's own "one definition,
   many pointers" principle) pointing at `check-stranded-research.sh` by path and explicitly
   cross-referencing the same located-obstruction language quoted in Findings above, so the
   not-a-stranding reading (Decision 4) is anchored at the definition site itself, not only in
   this report.
5. Ship the detector's output text with the conditional archival-loss phrasing from Decision 5,
   computed live against the running repository's own `.gitignore`, not hardcoded.
6. State explicitly in the new script's own header/docstring, and in whichever doc records the
   wiring decision, that promotion to blocking is NOT part of this change — per the dispatch's
   own hard-constraint instruction to say so explicitly in the deliverable.
7. Run the finished detector against the real backlog as the acceptance criterion requires, and
   report the count honestly (today, 2 of 2) along with the root-cause note from Findings (no
   research-agent definition yet emits `landing_target`) so a reader does not mistake the
   100% rate for a defect in the check.
8. After the edits land, redeploy via `deploy-headless.sh` (bounded-wait idiom, `timeout 540`)
   and re-run `check-deploy-freshness.sh` to confirm `core` is fresh again.

## Risks & Mitigations

- **Risk**: implementing the check inside `validate-state.sh` anyway (following the dispatch's
  literal file-scope list rather than this report's ruling) would pass every test today (no
  caller passes `--strict`) but plant a latent exit-code hazard for the first `--strict` caller,
  directly contradicting the acceptance criterion. **Mitigation**: this report's Decision 1 and
  its full reasoning; the planner should cite this report rather than re-litigate the comparison.
- **Risk**: an unconditional "removes N files from version control" line in the detector's
  output would be false for this repository today. **Mitigation**: Decision 5 — compute and
  phrase the condition live.
- **Risk**: flagging a complete located obstruction as "stranded" would contradict
  `task-creation-standard.md`'s own explicit "not a stranding" language, teaching operators to
  distrust the advisory. **Mitigation**: Decision 4's recommended reading, left for the planner
  to finalize and record explicitly either way.
- **Risk**: the detector's first real run reporting 100% (2/2) could be misread as a bug.
  **Mitigation**: Recommendation 7 — report the root cause (unwired producer agents) alongside
  the count.
- **Risk (non-goal, stated for completeness)**: this task does not and should not touch any
  research-agent definition file to make it actually emit `landing_target` — that is a separate,
  not-yet-filed gap this report surfaces but does not file a task for (per this agent's own
  Stage 3 instructions, context-gap documentation is reported, not auto-filed as a task).

## Context Extension Recommendations

- **Topic**: research-agent `landing_target` emission.
- **Gap**: no agent definition under `agent-system/extensions/core/agents/**` (confirmed for
  `general-research-agent.md`, the agent producing this very report) has been updated to emit
  the `landing_target` field or the report's `- **Landing Target**:` metadata line that record
  479 defined. This is the direct, confirmed cause of the 100% flag rate noted in Findings above.
- **Recommendation**: file a separate, future task (not this one — out of file scope) to wire
  `landing_target` emission into `general-research-agent.md`'s Stage 6/7 (and any
  extension-specific research agent's equivalent stages), so the contract record 479 already
  defines is actually exercised going forward rather than only retroactively detected by this
  task's output.

## Appendix

- Search queries / commands used: `grep -rn "task_landing_target_requirement"`,
  `jq` queries over `specs/state.json` and `specs/archive/state.json` (status/artifact-type
  enumeration, task 679/640 detail), `git ls-files specs/archive/479_...`, full-file grep of
  `.gitignore` for `archive`, `git log -1 --format=%H -- <source_dir>` cross-checked against
  `.claude-extensions.json`'s recorded `source_git_head` for every loaded extension,
  `bash .claude/scripts/check-deploy-freshness.sh`, `bash
  .claude/scripts/orchestrate-check-dispatch-fresh.sh` (freshness precheck, verdict `FRESH`).
- Key files read in full or in relevant part: `context/standards/task-creation-standard.md`,
  `context/patterns/task-abandon-mode.md` (lines 55-80), `context/formats/return-metadata-file.md`
  (lines 760-870), `commands/todo.md` (lines 142-330, 816-869),
  `scripts/validate-state.sh` (header; lines 1420-1601; line 881; summary/exit block
  1922-1955), `scripts/assess-repo-health.sh` (in full, 267 lines),
  `context/standards/shell-strict-mode.md` (in full), `scripts/check-deploy-freshness.sh`
  (header), `context/schemas/state-schema.json` (`repository_health` and `artifactEntry`
  definitions), `context/reference/state-management-schema.md` (`repository_health`
  documentation, lines 31-37 and 735-744),
  `specs/archive/479_task_landing_target_requirement/summaries/01_landing-target-requirement-summary.md`.
