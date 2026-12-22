# Creation Runbook

- **Status**: executable as written by a foreground operator with no further composition.
- **Packet**: `records/01_task-set-packet.json` (11 proposals, 7 edges)
- **Audit verdicts**: `records/01_audit-verdicts.ndjson` (11 lines, every proposal's slug present
  as a `.proposal.id`, so no creation write trips `state-write.sh`'s exit-5 audit-evidence gate)
- **Dispositions**: `records/01_audit-dispositions.md`
- **Session id**: `sess_1797553079_1796cc` (substitute the operator's own when run by hand)
- **Baseline to compare against**: `validate-state.sh --deep` at `6b7b7a68d` measured
  23 passed / 19 warnings / 0 failed. Not green. Every criterion below is phrased
  baseline-relative against that measurement.

## Dry-run status, measured

**The eleven creation commands**: each was run with `--dry-run` before any real write. **All
eleven returned exit 0.**

| # | Slug | `--dry-run` exit |
|---|---|---:|
| 1 | `translation_extension_skeleton_and_routing` | 0 |
| 2 | `translation_idiom_mapping_context` | 0 |
| 3 | `translation_pipeline_and_seam_context` | 0 |
| 4 | `translation_equivalence_contract_and_validator` | 0 |
| 5 | `translation_module_layering_lint` | 0 |
| 6 | `translation_port_agents_and_skills` | 0 |
| 7 | `translation_phase_sizing_and_verification_hook` | 0 |
| 8 | `translation_extension_load_and_verify` | 0 |
| 9 | `reviewed_subtractive_file_scope_correction` | 0 |
| 10 | `phase_aware_batch_collision_admission` | 0 |
| 11 | `load_aware_gate_verdicts` | 0 |

**The seven edge commands: a pre-creation dry-run is structurally impossible, and this is a
measured fact rather than a prediction.** `--depends-on-add` validates that every listed
predecessor already exists in `active_projects` and refuses by number when it does not. Probed
directly before creation:

```
$ bash .claude/scripts/update-task-status.sh preflight 889 edge_only sess_... \
    --depends-on-add='[888]' --dry-run
Error: --depends-on-add references nonexistent task number(s): 888
exit 1
```

The plan's requirement that all eighteen commands dry-run green before any write therefore
cannot be met for the seven edge commands by any ordering. The requirement is **relocated, not
waived**: each edge command is dry-run immediately after its endpoints exist and immediately
before its own real call, inside the execution sequence in step 2 below. A non-zero dry-run there
aborts the sequence at that edge.

## Step 0 -- checkpoint before the first write

```bash
cd /home/benjamin/.config/nvim
bash .claude/scripts/git-snapshot.sh 747 --no-revert
```

Non-reverting on purpose: the default reverting form is reserved for a genuine rollback and would
erase the very work this checkpoint protects.

## Step 1 -- the eleven creation commands

Run in the order given. Each allocates its own number inside the same mutex that guards the write
(`--allocate-into`); **never precompute a number from a `next_project_number` read**, which goes
stale the moment any other writer allocates. After each call, read the allocated number back BY
SLUG from `specs/state.json` and bind it for the dependency resolution of later records.

The jq filter is identical for all eleven:

```
.active_projects += [{project_number: $new_num, project_name: $ARGS.named.slug, status: "not_started", task_type: $ARGS.named.ttype, title: $ARGS.named.title, description: $ARGS.named.desc, topic: $ARGS.named.topic, dependencies: $deps, dependency_rationale: $rationale, file_scope: $fscope, artifacts: [], created: $ARGS.named.now, last_updated: $ARGS.named.now} | if (.dependency_rationale | length) == 0 then del(.dependency_rationale) else . end]
```

Common flags for every call:

```
--allocate-into new_num
--audit-verdict specs/747_port_pipeline_and_translation_extension_design/records/01_audit-verdicts.ndjson
--session-id "$SID"
```

Per-call bindings (`--arg slug/title/desc/ttype/topic/now`, `--argjson deps/rationale/fscope`)
are carried in `records/01_task-set-packet.json`; the mechanical driver that assembles them is
reproduced in the summary. The exact shape of one call, with the longest argument elided for
readability only:

```bash
NOW=$(date -u +%Y-%m-%dT%H:%M:%SZ)
bash .claude/scripts/state-write.sh "$FILTER" \
  --allocate-into new_num \
  --arg slug "translation_extension_skeleton_and_routing" \
  --arg title "<title from packet>" \
  --arg desc  "<description from packet>" \
  --arg ttype "meta" --arg topic "core-agent-system" --arg now "$NOW" \
  --argjson deps '[]' --argjson rationale '{}' \
  --argjson fscope '<file_scope array from packet>' \
  --audit-verdict specs/747_port_pipeline_and_translation_extension_design/records/01_audit-verdicts.ndjson \
  --session-id "$SID"
# then, always:
num=$(jq -r --arg s "translation_extension_skeleton_and_routing" \
  '.active_projects[]|select(.project_name==$s)|.project_number' specs/state.json)
```

`file_scope` is set INLINE in the creation write. It must not be added afterwards with
`--file-scope-add`, which is refused outside a research/plan/implement postflight.

Creation order (topological, so every predecessor's number is known before its dependent is
written):


1. `translation_extension_skeleton_and_routing` -- depends on: none
2. `translation_idiom_mapping_context` -- depends on: `translation_extension_skeleton_and_routing`
3. `translation_pipeline_and_seam_context` -- depends on: `translation_idiom_mapping_context`
4. `translation_equivalence_contract_and_validator` -- depends on: `translation_pipeline_and_seam_context`
5. `translation_module_layering_lint` -- depends on: `translation_equivalence_contract_and_validator`
6. `translation_port_agents_and_skills` -- depends on: `translation_module_layering_lint`
7. `translation_phase_sizing_and_verification_hook` -- depends on: `translation_port_agents_and_skills`
8. `translation_extension_load_and_verify` -- depends on: `translation_phase_sizing_and_verification_hook`
9. `reviewed_subtractive_file_scope_correction` -- depends on: none
10. `phase_aware_batch_collision_admission` -- depends on: none
11. `load_aware_gate_verdicts` -- depends on: none

## Step 2 -- the seven edge commands

The positional task number is the task that GAINS the dependency; the JSON array lists its
predecessors. `preflight <N> edge_only` is the no-op-replay pair a `not_started` task requires,
and it is hard-refused unless the same call carries `--depends-on-add`. Each call runs its own
write-time cycle refusal (`validate-state.sh --deep` against a scratch copy with the candidate
edge applied), so a cycle is refused at the point of write rather than discovered later.

Run each `--dry-run` first; abort the sequence on any non-zero.

```bash
# <TO> is the allocated number of the dependent; <FROM> of the predecessor.
bash .claude/scripts/update-task-status.sh preflight <TO> edge_only "$SID" \
  --depends-on-add='[<FROM>]' --dry-run     # expect 0
bash .claude/scripts/update-task-status.sh preflight <TO> edge_only "$SID" \
  --depends-on-add='[<FROM>]'
```

The seven edges, in order:

| # | from (predecessor) | to (dependent) | kind |
|---|---|---|---|
| 1 | `translation_extension_skeleton_and_routing` | `translation_idiom_mapping_context` | semantic |
| 2 | `translation_idiom_mapping_context` | `translation_pipeline_and_seam_context` | serialization |
| 3 | `translation_pipeline_and_seam_context` | `translation_equivalence_contract_and_validator` | serialization |
| 4 | `translation_equivalence_contract_and_validator` | `translation_module_layering_lint` | semantic |
| 5 | `translation_module_layering_lint` | `translation_port_agents_and_skills` | serialization |
| 6 | `translation_port_agents_and_skills` | `translation_phase_sizing_and_verification_hook` | serialization |
| 7 | `translation_phase_sizing_and_verification_hook` | `translation_extension_load_and_verify` | semantic |

Note on `dependency_rationale`: `--depends-on-add` writes `{"kind": "serialization"}` as a
constant and preserves any existing entry rather than overwriting it. The four semantic edges
therefore carry their `{kind, consumes}` rationale from the creation write's own inline
`$rationale` binding, and the edge calls leave it intact.

## Step 3 -- read-back verification (never an exit code)

```bash
# every slug present, with a non-null title, a non-empty file_scope and an audit_verdict
jq -r '.active_projects[]
  | select(.project_name|startswith("translation_") or . == "reviewed_subtractive_file_scope_correction"
           or . == "phase_aware_batch_collision_admission" or . == "load_aware_gate_verdicts")
  | [.project_number, .project_name, (.title != null), ((.file_scope//[])|length),
     (has("audit_verdict")), ((.dependencies//[])|length)] | @tsv' specs/state.json

# the seven edges, read from the file
jq -r '.active_projects[] | select((.dependencies//[])|length > 0)
  | "\(.project_number) \(.project_name) <- \(.dependencies|@json)"' specs/state.json

# the three independent findings carry no edge in either direction
jq -r '[.active_projects[] | select(.project_name=="reviewed_subtractive_file_scope_correction"
        or .project_name=="phase_aware_batch_collision_admission"
        or .project_name=="load_aware_gate_verdicts")
       | {n:.project_number, deps:(.dependencies//[])}]' specs/state.json

# acyclicity and the warning-count baseline comparison
bash .claude/scripts/validate-state.sh --deep
```

**Baseline comparison**: 0 failed is required. The warning count is compared against the 19
measured at `6b7b7a68d`; every delta is named and attributed to this task's own writes or to a
sibling's, never absorbed.

## Step 4 -- regenerate the coupled views

```bash
bash .claude/scripts/generate-todo.sh
bash .claude/scripts/roadmap-integration.sh   # or the repository's own roadmap entry point
```

`specs/ROADMAP.md` is a coupled generated surface because its generator reads `active_projects`
directly. No milestone membership is proposed for any new record, so the regeneration is expected
to add rows and nothing else.

## Abort and rollback

**If a creation write lands partially** -- some records created, some not: **do not retry the
whole sequence**, which would double-allocate. Instead:

1. Read `specs/state.json` and list which of the eleven slugs are present.
2. Resume the creation sequence from the first missing slug, in the order in step 1.
3. Re-resolve every dependency number from the file, never from a remembered value.

**If an edge write fails**: the creations are unaffected (an edge call is a status no-op replay
that touches only `dependencies` and `dependency_rationale`). Fix the cause and re-run just that
edge; the call is idempotent by union-merge, so a partially applied edge set converges on
re-run.

**If a genuine rollback of the landed records is needed**: that is a snapshot-then-rollback
procedure per the recovery ladder, and the non-reverting snapshot taken at step 0 is the restore
point. Never reach for a destructive git operation on this shared working tree without it --
four sibling dispatches share this tree.

**If the audit-evidence gate refuses a write (exit 5)**: the verdict file does not cover that
entry's slug. Do not pass `--audit-override` to get past it; re-run the audit with the proposal's
`id` set to the exact slug the write uses.

