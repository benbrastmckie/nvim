# Research Report: Task #556

**Task**: 556 - Fix validate-handoff.sh crash-as-false-negative and settle the canonical blockers shape
**Started**: 2026-11-30T00:00:00Z
**Completed**: 2026-11-30T00:00:00Z
**Effort**: Medium (ruling + two small file edits + schema/doc reconciliation + test fixtures)
**Dependencies**: None (blocking input for task 472, which already depends on this task)
**Sources/Inputs**: - Codebase (agent-system/extensions/core, agent-system/extensions/lean), git history, specs/state.json, specs/events.jsonl, live script execution against synthetic fixtures
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The literal crash this task describes (Check 7's unguarded `jq '.blockers[$i].phase'` aborting
  under `set -euo pipefail` on a string-shaped blocker, exit 5, no Validation Summary) is **already
  fixed** in the live source store, landed by a prior commit that chose to resolve it by
  **accepting a string-form blocker as valid shorthand** rather than by converting the crash into a
  clean rejection. This is confirmed by direct execution against a synthetic fixture (exit 0, full
  Validation Summary reached, "string shorthand accepted as-is").
- That earlier fix did **not** settle the shape question this task names as primary: the schema
  (`orchestrator-handoff-schema.json`) and the prose documentation
  (`docs/architecture/handoff-schema.md`) both still describe `blockers` as object-only with
  `required: ["phase","target"]`; the validator alone now treats a bare string as fully valid. The
  three-authority disagreement this task's dispatch described has shifted, not resolved.
- One of the three cited authorities is itself stale: the hard-mode-suffixed agent file the
  dispatch names as the source of the string-array instruction was deleted when the six
  hard-suffixed agent files were consolidated into contract injection on the base agents. The
  surviving hard-mode instruction site (the shared wrap-up contract) specifies the **object** shape
  with `verbatim_goal` as one field inside it — not a bare string. The live disagreement is
  narrower than described: {schema, docs, hard-mode contract} agree on object-only; the validator
  alone diverges.
- The actual, confirmed mechanism that produces non-conforming shapes in practice is an
  **instruction gap**, not a contradiction: the hard-mode contract (object shape, with worked
  example) loads only under `--hard`; the always-loaded base implementation-agent instruction gives
  blockers **no element-shape guidance at all** ("`blockers` is a JSON array, and `[]` is normal and
  expected"). A standard-mode writer free-lances. This is corroborated by a live defect record
  whose `dispatched_agent` field names the base (non-hard) implementation agent.
- A third observed shape, `{description, resolution}`, is already caught by the validator as
  malformed (missing both `phase` and `target`) but only ever produces a `[WARN]`, never a
  `[FAIL]` — confirmed directly: the validator's blocker-shape check contains **no `log_fail` call
  at all**, for any malformation, so a handoff can carry an arbitrarily broken `blockers` array and
  still exit 0.
- The "candidate duplicate, not yet ruled" this task's dispatch flagged is resolved by this
  research: task 472 (`handoff_validator_crash_and_defect_record_gap`) already exists in this
  repository (not a foreign repo), is `not_started`, and its own `dependencies` array already
  names this task — the sequencing the dispatch asked the plan to decide is already encoded in the
  task graph. No new dependency edge is needed from this side.

## Context & Scope

This is a meta task: fix `validate-handoff.sh` so a shape surprise in `blockers` never crashes it,
and settle which shape is canonical for `blockers[]` entries, then conform the non-conforming
authority (or authorities) to that ruling. The dispatch named three authorities in disagreement —
the schema, a lean hard-mode agent's prose instruction, and the validator's own Check 7 — plus a
fourth, newly-observed shape. It explicitly asked that the actual distribution of shapes be
established by writer rather than assumed to be a single global shape, and flagged an unruled
candidate-duplicate record in the same family.

Research here is entirely read-only against the live source store
(`agent-system/extensions/core/`, `agent-system/extensions/lean/`) plus direct execution of the
unmodified `validate-handoff.sh` against synthetic fixtures; no file under `agent-system/**` or
`.claude/**` was edited. The dispatch's own literal reproduction path
(`specs/761_ladder_realization_theorem/.orchestrator-handoff.json`) does not exist in this
repository — expected and flagged by the dispatch itself, since this record was migrated from a
different repository's task-number space where that path belonged. Reproduction here instead uses
synthetic fixtures built during this research (paths given in the Findings section below).

## Findings

### Codebase Patterns

**The crash is already fixed, but by widening acceptance rather than by cleanly rejecting.**
`agent-system/extensions/core/scripts/validate-handoff.sh` Check 7 was patched by a prior commit
(`core: type-guard handoff reads, re-resolve dead sapience pins, deploy reconcile`) to probe each
blocker's `type` before indexing it:

```bash
blocker_type=$(jq -r ".blockers[$i] | type" "$HANDOFF_FILE" 2>/dev/null || echo "unknown")
if [[ "$blocker_type" == "object" ]]; then
  has_phase=$(jq -r ".blockers[$i].phase // \"__MISSING__\"" "$HANDOFF_FILE" 2>/dev/null)
  has_target=$(jq -r ".blockers[$i].target // \"__MISSING__\"" "$HANDOFF_FILE" 2>/dev/null)
  if [[ "$has_phase" == "__MISSING__" ]] || [[ "$has_target" == "__MISSING__" ]]; then
    invalid_blockers=$((invalid_blockers + 1))
  fi
elif [[ "$blocker_type" == "string" ]]; then
  # String-form blocker: a valid shorthand with no phase/target fields to check.
  :
else
  invalid_blockers=$((invalid_blockers + 1))
fi
```

Confirmed by running the unmodified, currently-deployed `validate-handoff.sh` against four
synthetic fixtures built during this research (scratchpad paths — ephemeral, for the plan/
implementation agent's reference, not durable artifacts):

| Fixture | Shape | Result |
|---|---|---|
| `/tmp/claude-1000/-home-benjamin--config-nvim/0f664ace-631a-43fa-b1b9-56954d496c94/scratchpad/test-string-blockers.json` | array of 2 plain strings | `[PASS]` "string shorthand accepted as-is", exit 0, no crash |
| `.../test-object-blockers.json` | canonical `{phase,target,verbatim_goal,...}` | `[PASS]`, exit 0 |
| `.../test-malformed-object-blockers.json` | `{description, resolution}` | `[WARN]` "1 blocker(s) missing required fields (phase and/or target)", exit 0 |
| `.../test-null-blockers-entry.json` | `[null, 42]` | `[WARN]` "2 blocker(s) missing required fields", exit 0 |

No fixture crashed. The header's documented exit-code list (`0`/`1`/`3`) currently matches every
reachable exit path in the script as it stands today — the undocumented exit 5 the dispatch
describes is gone.

**But the validator can never FAIL on a blocker-shape problem, regardless of severity.** The
entire blocker-shape check (Check 7) contains **zero `log_fail` calls** — only `log_pass` and
`log_warn`. An object missing both `phase` and `target` (the retired/third shape), a `null`
entry, or any other unprobeable type all collapse to the same advisory WARN and an overall exit
0 ("PASSED WITH WARNINGS"). This is independent of the shape ruling: even once the canonical
shape is settled, nothing in the current script can make a genuinely non-conforming `blockers[]`
entry fail validation. The schema's own `required: ["phase","target"]` is therefore enforced only
as a non-blocking suggestion by the validator that is supposed to check it.

**One of the three cited authorities no longer exists.** The dispatch's authority (b) is
`extensions/lean/agents/lean-implementation-hard-agent.md`. That file — along with five sibling
hard-mode-suffixed agent files — was deleted when hard-mode behavior was consolidated into
contract injection onto the same base agent files (confirmed by `git log --all`: `task 444 phase
6: delete the six hard agent files and the stale cslib-hard fixture`, landed 2026-11-09, i.e.
*before* this research runs and shortly after this record's own creation date). This matches
`CLAUDE.md`'s Hard Mode section, which states `--hard` dispatches the same agent as standard mode
with no separate `-hard`-suffixed agent any more. The surviving instruction site for the
hard-mode handoff contract is `context/contracts/wrap-up.md` (H9), loaded only via `--hard`
contract injection. Its worked example and its own `blockers` bullet both specify the **object**
shape:

```json
"blockers": [
  {
    "phase": 3,
    "target": "exact description of what was attempted",
    "verbatim_goal": "exact text from plan checklist item",
    "what_was_tried": "one sentence",
    "why_it_failed": "one sentence"
  }
]
```

> `blockers`: MUST include verbatim goal text (from the plan checklist) for each blocker.
> Paraphrasing is a defect -- the orchestrator uses verbatim text for re-dispatch prompts.

"Verbatim goal text" names a *field inside the object* (`verbatim_goal`), not an instruction to
replace the whole entry with a bare string. The dispatch's characterization of authority (b) as
yielding "an array of STRINGS" describes a file that, as currently consolidated, specifies the
opposite. The live three-way disagreement is therefore narrower than described: schema, prose
docs, and the surviving hard-mode contract are unanimous on object-only; the validator's Check 7
diverges alone.

**The real mechanism producing non-conforming shapes is an instruction gap in the always-loaded
base agent, not a conflicting instruction.** `agent-system/extensions/core/agents/
general-implementation-agent.md` gives `artifacts[]` an explicit object-shape sentence
("`artifacts[]` entries MUST use that schema's `{type, path, summary}` object shape, never a bare
path string") but gives `blockers` no element-shape guidance whatsoever — only "`blockers` is a
JSON array, and `[]` is normal and expected on a clean ... return." `wrap-up.md`, which states the
object shape explicitly, is loaded **only** for `--hard` dispatches ("STANDARD mode never loads
this file" — its own header). A standard-mode writer therefore has zero written guidance on the
sub-shape of a non-empty `blockers[]` entry and free-lances.

This is corroborated directly: the archived defect for this exact failure mode in this
repository (`specs/archive/418_explicit_lint_fixture_test_subject_resolution`, `events.jsonl`
entry `evt_1794002752727_HhayDZ`, 2026-11-06) carries `"dispatched_agent":
"general-implementation-agent"` — the base, standard-mode agent, not a hard-mode one. The
mechanism is the gap in that always-loaded file, not a contradiction between two explicit
instructions.

**Shape distribution by writer (the dispatch's own request to check, rather than assume a
single global shape), as far as it can be reconstructed from durable records:**

| Observation | Shape | Writer / mode (as recorded) | Source |
|---|---|---|---|
| Original (migrated) incident | array of plain strings | `lean-implementation-agent` (hard-mode territory; exact mode flag not independently recorded) | This task's own dispatch provenance + task 472's description (independent re-derivation, same root cause) |
| This repository, 2026-11-06 | (overwritten before capture; the live defect event is what survives) | `general-implementation-agent` — **standard mode, confirmed** | `events.jsonl` `evt_1794002752727_HhayDZ` |
| This repository, 2026-11-26 | `{description, resolution}` | "a core implementation agent" (per this task's own dispatch appendix) | Dispatch's own appended note |
| Canonical / intended | `{phase, target, verbatim_goal, what_was_tried, why_it_failed}` | hard-mode contract (`wrap-up.md`) + schema | Both machine-checkable and prose authorities |

The pattern is consistent with "shape varies by whether the writer's dispatch loaded the
hard-mode contract," not with pure time-drift: every non-conforming observation traces to a path
that either never loads `wrap-up.md` (standard mode) or predates/postdates it with no visible
object-shape instruction reachable from that dispatch. Note `.resolution` (the third shape's
distinguishing field) is read nowhere in the codebase — a dead field, structurally the same kind
of defect as the already-explicitly-retired `.severity` field from the older `{description,
phase, severity}` shape that `docs/architecture/handoff-schema.md` documents as retired (with a
single labelled recovery read of `.description`, not a general endorsement of that shape).

**No existing test fixture exercises a non-empty `blockers` array of any shape.** Every assertion
in `agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` uses `"blockers": []`.
The acceptance criterion's request for one string-shaped and one object-shaped fixture is
currently fully unmet, not partially — there is no coverage of this field's element shape at any
severity.

**Write-time gate inherits the same (now-widened) judgment.** `hooks/validate-handoff-location.sh`
delegates its content check directly to `validate-handoff.sh`, so whatever that script currently
accepts (including bare strings) also passes the write-time gate silently. There is no second,
independent shape check anywhere in the pipeline.

### External Resources

Not applicable — this is a purely internal agent-system consistency question; no external
documentation or library behavior is in scope.

### Candidate-duplicate resolution

The dispatch flagged, unresolved, whether the source-store repository's record `#472
handoff_validator_crash_and_defect_record_gap` duplicates or overlaps this task, noting neither
record cites a resolvable ID across repositories. This research resolves it directly: **task 472
already exists in this repository** (`specs/472_handoff_validator_crash_and_defect_record_gap`,
`status: not_started`, `task_type: meta`), and its `dependencies` array already lists `556` (this
task) alongside `328, 378, 428, 435, 570`. The sequencing the dispatch asked the plan to decide —
"this record's shape ruling is load-bearing for [the sibling record] ... settle the shape here
first, or fold the two together deliberately" — is already encoded as a dependency edge pointing
the correct direction (472 depends on 556). No new edge needs to be added by this task.

Task 472's own description contains an independent re-derivation of the identical root cause
(Check 7's unguarded `jq` index on a string-shaped `blockers[$i]` under `set -euo pipefail`,
exit 5, Validation Summary never reached) from a separate investigation — corroborating evidence
that this is the correct and complete root cause, not a hypothesis. Task 472's `file_scope` also
still cites the now-deleted `agent-system/extensions/lean/agents/lean-implementation-hard-agent.md`
and is stale on that point in the same way this task's dispatch is; that correction belongs to
whichever future dispatch plans/implements task 472, not to this one.

Task 472's remaining scope — the system-defect recorder's consumer-repo attribution refusal,
`orchestrate-cycle-postflight.sh`'s defect-recording call sites, and `system-defect-record.sh` —
is explicitly outside this task's declared territory (those three files/areas are the ones this
task's dispatch names under "DO NOT TAKE THESE FILES"). This research did not read those files in
depth beyond confirming the dependency direction and is not making any claim about their current
state.

## Recommendations

- **Settle the shape ruling in favor of the object shape**, on the weight of evidence gathered
  here: every authority that gives explicit, current guidance (the schema, the prose
  documentation, and the surviving hard-mode contract) already specifies the object shape with
  `verbatim_goal` as a sub-field; the only authority endorsing a bare string is the validator's
  own crash-fix, which is empirically a side effect of an instruction gap rather than a
  deliberate design choice (no live file currently instructs a writer to emit a bare string).
  Promoting the string shape to canonical instead (schema `oneOf: [object, string]`) would also
  permanently discard `.target` and `.verbatim_goal` for any blocker reported that way, fields the
  hard engine's H5 divergence audit and blocked-escalation re-dispatch flow already read.
- Whichever ruling the plan records, make it bidirectional and explicit about which authority was
  non-conforming and why — the dispatch's acceptance criteria require this stated, not left to
  drift.
- Independently of the shape ruling, close the two **structural hardening gaps measured directly
  in this research**, since both hold regardless of which shape wins:
  1. Check 7 currently cannot ever produce a `[FAIL]` line for a blocker-shape problem (confirmed:
     no `log_fail` call exists in that check, for any malformation including a complete
     `{description, resolution}` mismatch or a `null` entry). If the object shape is ruled
     canonical, a missing `phase`/`target` should escalate from `[WARN]` to `[FAIL]`, matching the
     schema's own `required` list rather than treating it as advisory.
  2. Close the base-agent instruction gap: give `general-implementation-agent.md`'s `blockers`
     bullet the same explicit element-shape sentence its `artifacts[]` bullet already has,
     following the precedent the closed record `pin_handoff_artifacts_element_shape` set for that
     exact field one cycle earlier. Without this, re-tightening the validator alone would turn
     today's silent-accept into a newly-surfaced failure mode for standard-mode writers who still
     have no shape to follow.
- Add the missing test coverage named in the acceptance criteria: at minimum one string-shaped and
  one object-shaped `blockers` fixture in `test-validate-handoff.sh`, plus (recommended, to close
  the hardening gap measured above) a malformed-object fixture asserting a `[FAIL]`, not a
  `[WARN]`, once Check 7 is tightened. The four synthetic fixtures built during this research
  (paths in the Findings table above) are reusable starting points; they are scratchpad files, not
  durable artifacts, and should be recreated or copied into the test suite rather than referenced
  in place.
- Re-verify the header's exit-code documentation after any Check 7 change — it is accurate today
  (0/1/3, no reachable undocumented code) but a new `[FAIL]` path for a shape the plan rules
  non-conforming must still resolve to one of the documented codes (most naturally `1`, the
  existing "invalid" code), not a new one.
- Do not take `orchestrate-cycle-postflight.sh` or `system-defect-record.sh` in this task's own
  implementation — confirmed still correctly out of territory; task 472 already depends on this
  task and owns that remaining half.

## Decisions

- Confirmed, by direct execution against synthetic fixtures, that the specific crash this task's
  dispatch describes (Check 7, unguarded `jq` index, exit 5, no Validation Summary) no longer
  reproduces against the current `validate-handoff.sh` — a prior commit already type-guards that
  probe. This task's remaining work is the shape ruling and the reconciliation/hardening that
  fix left undone, not re-fixing the original crash.
- Confirmed the dispatch's authority (b) (`lean-implementation-hard-agent.md`) no longer exists as
  a file; the live equivalent instruction site is `context/contracts/wrap-up.md`, and it specifies
  the object shape, not a bare string. Treat the dispatch's framing of a three-way contradiction
  as superseded by this finding — the live disagreement is the validator alone against a unanimous
  {schema, docs, hard-mode contract}.
- Confirmed, via `specs/state.json`, that task 472 already exists in this repository, is
  `not_started`, and already depends on this task (556) — the "candidate duplicate, not yet ruled"
  question the dispatch left open is resolved: not a duplicate, a correctly-sequenced sibling, with
  the edge already in place in the direction the dispatch anticipated as the likely right one.
- Confirmed, by code inspection, that Check 7 contains no `log_fail` call for any blocker-shape
  malformation at present — a hardening gap independent of the shape ruling, measured directly
  rather than inferred.

## Risks & Mitigations

- **Risk**: tightening Check 7 to reject bare strings (if the object shape is ruled canonical)
  will newly surface a `[FAIL]` for any in-flight standard-mode dispatch that is still producing
  string-shaped blockers, because the base agent instruction gap identified above has not yet been
  closed. **Mitigation**: land the base-agent instruction fix in the same change as the validator
  tightening, not in a separate follow-up — the recommendation above already sequences this.
- **Risk**: re-deriving the live shape distribution relies on durable records (`events.jsonl`,
  archived task directories, this task's own dispatch provenance) rather than the original
  `.orchestrator-handoff.json` files, which are overwritten every dispatch cycle and were not
  recoverable for the original incident. **Mitigation**: the distribution table above states this
  explicitly per row; treat the "standard mode produces non-conforming shapes" finding as
  confirmed (direct `dispatched_agent` field on a surviving event) and the others as corroborating
  but not independently re-verifiable from this repository's own history.
- **Risk**: task 472's `file_scope` still names the deleted `lean-implementation-hard-agent.md`;
  a future dispatch against 472 could attempt to edit a path that no longer exists. **Mitigation**:
  noted here for visibility; out of this task's territory to correct, since 472 is a separate,
  not-yet-started record this task must not take files from.

## Context Extension Recommendations

None (meta task).

## Appendix

Search/verification commands used (all read-only):
- `jq -r '.extensions.core.source_dir' .claude-extensions.json` / same for `.lean` — resolved the
  source-store edit target per `rules/source-store-deploy-boundary.md`.
- `diff .claude/scripts/validate-handoff.sh agent-system/extensions/core/scripts/validate-handoff.sh`
  — confirmed deployed and source copies are identical (clean diff).
- `git log --all --oneline --grep="handoff" -i` and `git show <sha> -- <path>` — located and read
  the prior fix commit for both `validate-handoff.sh` (Check 7 type-guard) and
  `continuation-pointer-lib.sh` (a parallel, differently-resolved precedent: that fix type-guards
  a deprecated field and falls through to the flat alternative rather than widening acceptance).
- `jq '.properties.blockers'` / `.properties.artifacts` against
  `agent-system/extensions/core/context/schemas/orchestrator-handoff-schema.json` — confirmed the
  schema's object-only, `required: ["phase","target"]` shape is unchanged since the crash-fix
  commit.
- Direct execution of `bash .claude/scripts/validate-handoff.sh <fixture>` against four synthetic
  fixtures (string-shaped, canonical-object, `{description,resolution}`, and
  `[null, 42]`) — table of results in Findings above.
- `git log --all --oneline -- agent-system/extensions/lean/agents/lean-implementation-hard-agent.md`
  — located the deletion commit (`task 444 phase 6: delete the six hard agent files...`,
  2026-11-09) that retired this task's cited authority (b).
- `grep -n "blockers" agent-system/extensions/core/agents/general-implementation-agent.md` and the
  equivalent read of `context/contracts/wrap-up.md`'s `blockers` bullet and worked example —
  confirmed the instruction-gap finding.
- `grep` across `specs/events.jsonl` for `HANDOFF_VALIDATION_FAILED` — located the one surviving,
  durable, this-repository defect event (task 418, 2026-11-06), including its
  `dispatched_agent` field.
- `jq` queries against `specs/state.json`'s `active_projects` — located task 472 and confirmed its
  `status`, `dependencies` (includes 556), and `file_scope`; located the two closed precedent
  records (`specs/archive/099_pin_handoff_artifacts_element_shape`,
  `specs/archive/337_handoff_required_fields_and_dropped_failure`) task 472's own description
  names.
- `grep -rl "orchestrator-handoff-schema.json"` across `scripts/` — confirmed no second,
  independent machine-checkable consumer of the schema exists beyond field-name parity checking
  (`test-handoff-reader-parity.sh`), so no additional schema-consumer needs reconciling.
