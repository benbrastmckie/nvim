# Roadmap Entry Template

**Purpose**: The concise templates for the roadmap entries in `specs/state.json` — a
`roadmap_milestones` entry and a batch nested under it — giving both the *entry shape* (the JSON
object stored) and the *rendered shape* (the `specs/ROADMAP.md` lines it produces). See
`context/formats/roadmap-format.md` for the full generation contract, and
`context/reference/state-management-schema.md`'s Top-Level Fields table for the schema-level
field reference. This file is the single source for the anti-fluff bound; nothing restates it
elsewhere.

---

## Milestone Entry Shape

A `roadmap_milestones` array entry:

```json
{
  "id": "M2",
  "title": "Generated roadmap",
  "aim": "Render the whole roadmap from state so a reviewer reads milestone status in one screen.",
  "gate": "A second regenerate is byte-identical and the roadmap suites pass from the deployed tree.",
  "progress": { "status": "active", "note": "Renderer landed; migration pending" },
  "review": { "state": "in_review", "ref": "roadmap-milestones", "request": "#12", "updated": "2026-01-15" },
  "landed": [
    { "line": "dev", "target": "origin/dev", "series": "s1", "at": "2026-12-26" }
  ],
  "batches": []
}
```

| Field | Type | Required | Notes |
|---|---|---|---|
| `id` | string | Yes | 1-16 characters, `^[A-Za-z0-9][A-Za-z0-9._-]{0,15}$`, unique. The rendered anchor derives from it; keep it stable across retitles. |
| `title` | string | Yes | <= 80 characters. |
| `aim` | string | Yes | <= 300 characters. What the milestone aims to achieve, in one statement. |
| `gate` | string | No | <= 400 characters. The criterion that closes the milestone — the criterion itself, never a dated measurement against it. |
| `gate_evidence` | array of objects | No | <= 12 elements. Authored, executable evidence for `gate`: each element is `{ "clause": "<which part of the gate>", "check_command": "<build-free shell command>" }`. Absent is valid and reports honestly — see "Evidencing a Gate" below. |
| `progress.status` | enum | Yes | `planned`, `active` or `closed`. |
| `progress.closed` | string | No | The closure date, `YYYY-MM-DD`. Optional and unrendered; set it only when the real date is known, never inferred. |
| `progress.note` | string | No | <= 140 characters, one line. |
| `review.state` (**review-preparation axis**) | enum | Yes when `review` is present | `none`, `prepared`, `in_review`, `changes_requested`, `approved`, `merged`. Written only by `milestone-review-handoff.sh`. `merged` stays in this enum for a store already carrying it, read as the `landed` compatibility case below — `milestone-review-handoff.sh` itself no longer writes `merged`. |
| `review.ref`, `review.request`, `review.updated` | string | No | The branch or ref, the pull/merge request identifier or URL, and the date the state was recorded. |
| `landed[]` (**landing axis**) | array of objects | No | Written only by `slice-series.sh`'s `ss_cmd_reconcile`, one entry per landing line this milestone's content has actually landed on. Disjoint from `review` above: `review.state` records review PREPARATION, `landed[]` records a LANDING fact, and only `reconcile` writes the latter. |
| `landed[].line` | string | Yes within each entry | The declared `landing_lines` entry's own `id` when the resolved target matches one, or the literal `<remote>/<branch>` otherwise (a free-entry target the declaration does not name). |
| `landed[].target` | string | Yes within each entry | The resolved `<remote>/<branch>` this entry landed against, always recorded regardless of whether `line` names a declared id. |
| `landed[].series` | string | Yes within each entry | The `series_id` of the series document whose `reconcile` pass recorded this landing. |
| `landed[].at` | string | Yes within each entry | The date (`YYYY-MM-DD`) this landing was recorded. |
| `batches` | array | Yes (may be empty) | Batch entries, below. |

**Array position is the milestone's order.** Batch and task done-counts are derived at render
time and are never stored. `review` is a stored decision, recorded by whoever changes the review
state; it is not fetched at render time, which is why `updated` exists. `landed[]` is likewise a
stored decision, recorded only by `reconcile`, and is reset to empty on the same two triggers
that already reset the whole `review` key (a reopen from `closed`, or the milestone gaining a
member not already in its batches union) — see `state-write.sh`'s milestone-staleness reset.

**Compatibility read.** A milestone carrying no `landed[]` entries at all, with `review.state ==
"merged"`, reads as landed on the repository's first declared `landing_lines` entry — the case a
store written before this field existed falls back to, with no migration pass over the store
itself. See `milestone-maturity-lib.sh`'s `milestone_landed_on_line`.

## Batch Entry Shape

A `roadmap_milestones[].batches` array entry:

```json
{
  "task_ids": [41, 40],
  "description": "Make the roadmap generated and close the two costs that measurement surfaced",
  "rationale": "The roadmap's judgment lives in prose a generator would overwrite...",
  "flags": "--hard"
}
```

| Field | Type | Required | Notes |
|---|---|---|---|
| `task_ids` | array of integers | Yes, non-empty | Member tasks, in the order rendered on the batch's `/orchestrate` line. |
| `description` | string | Yes | **Hard bound: <= 100 characters.** The anti-fluff field — see below. |
| `rationale` | string | No | Unbounded. The batch's full ordering reasoning, kept in state for the next judgment pass. It is not rendered. |
| `flags` | string | No | An authored CLI flag segment (e.g. `--hard`, `--hard --lit`) appended to the rendered `/orchestrate` line. See `agents/roadmap-agent.md`'s `flags` bullet under "Deciding Batches" for the checkable `--hard` criterion (never "when the batch's own nature calls for one" — that phrasing stated no criterion). |

**Array position is the batch's priority** within its milestone. There is no separate priority
field on a batch entry, and the per-task `priority` enum (`state-management-schema.md`'s Project
Entry Fields table) is never read for batch ordering — see that file's field ruling.

**Readiness and dependency-closure are DERIVED properties, never authored fields** (authored-batch
width work): whether a batch has a ready member, and whether it is dependency-closed, are both
checked at lint time (`lint/lint-roadmap-batch-proposals.sh`'s findings (g) and (h)) directly
from `task_ids` against `active_projects[].status`/`.dependencies`. No field for either exists on
this batch entry shape, and none should be added here -- a future pass that wants to express one
of these facts should extend the lint's check, not this schema.

A store that has not run `scripts/migrate-roadmap-to-milestones.sh` holds the same batch entry
shape in a flat top-level `roadmap_batches` array; see `roadmap-format.md`'s Migration section.

## Goal Entry Shape

A `primary_goals` array entry is EITHER a bare string (<= 500 characters, rendered exactly as
stored, deriving no maturity) OR a goal object:

```json
{
  "id": "G1",
  "title": "Ship the generated roadmap",
  "aim": "The roadmap read by every task dispatch is generated from state, not hand-maintained, so judgment about order and batching lives in one place.",
  "gate": "The generator and its fixtures are green from the deployed tree, and the live roadmap renders from state end to end.",
  "milestone_ids": ["M2", "M23"]
}
```

| Field | Type | Required | Notes |
|---|---|---|---|
| `id` | string | Yes | 1-16 characters, `^[A-Za-z0-9][A-Za-z0-9._-]{0,15}$`, unique across `primary_goals`. |
| `title` | string | Yes | <= 80 characters. A short name for the goal, distinct from its `aim` paragraph. |
| `aim` | string | Yes | <= 500 characters. The operator's own ranking and reasoning — the same prose a bare-string entry holds. A separate property definition from `roadmap_milestones[].aim`, not a `$ref` onto it: the bounds differ (500 here, 300 there). |
| `gate` | string | No | <= 400 characters. The criterion that marks the goal met — the criterion itself, never a dated measurement against it. |
| `milestone_ids` | array of strings | No | Names member `roadmap_milestones[].id` values. Absent or empty means the goal asserts no maturity (the vacuity guard); an id that resolves to no milestone never counts toward maturity. |
| `gate_evidence` | array of objects | No | <= 12 elements, identical shape to the milestone field of the same name. Authored, executable evidence for the goal's own `gate` — see "Evidencing a Gate" below. |

**Maturity is derived, never stored.** `roadmap-integration.sh` computes it at render time from
the named milestones' own `progress.status == "closed"`, reusing the same `$ms` array the
milestone table is rendered from — see `roadmap-format.md`'s Part 1 for the rendered shape. A
bare string remains a fully valid `primary_goals` entry indefinitely; nothing requires rewriting
one into a goal object.

### Worked Examples (goal)

**Compliant** title (28 characters):

> Ship the generated roadmap

A short name for the goal, distinct from its `aim` paragraph, under the bound.

**Non-compliant** title (109 characters):

> The roadmap should be generated from state instead of hand-maintained so judgment about order and batching lives in one place

Fails on two independent counts: it is 109 characters, over the 80-character bound, **and** it
is the goal's `aim` prose copied into `title` rather than a short name — a reader cannot tell the
two fields apart, exactly the failure mode this rule exists to catch.

## Rendered Shape

An open milestone renders as a section; each batch with an open member renders as one line plus
a fenced block:

```
<a id="milestone-m2"></a>
## M2: Generated roadmap

Render the whole roadmap from state so a reviewer reads milestone status in one screen.

- **Progress**: active -- 0/1 batches, 0/2 tasks done -- Renderer landed; migration pending
- **Review**: in_review on `roadmap-milestones`, #12 (updated 2026-01-15)
- **Gate**: A second regenerate is byte-identical and the roadmap suites pass from the deployed tree.

**Batch 1** -- Make the roadmap generated and close the two costs that measurement surfaced
```

followed by a fenced block holding `/orchestrate 41, 40 --hard` and one status line per member.
A batch whose members are all done is the single line `**Batch N** (done) -- {description}`; a
closed milestone renders as one line under its goal, marked `completed, ready to slice`, and
carries no date (see `roadmap-format.md`, which records `progress.closed` as not rendered).

## Evidencing a Gate

A `gate` states in prose what closing the entry requires. Derived done-ness counts batches, which
is a different question: an entry whose every batch is terminal can still have a gate naming a
condition no member established. `gate_evidence` closes that distance by pairing each clause of
the gate with a command that checks it:

```json
"gate": "A second regenerate is byte-identical and the roadmap suites pass from the deployed tree.",
"gate_evidence": [
  { "clause": "second regenerate is byte-identical", "check_command": "bash .claude/scripts/verify-deploy.sh --only-gate 2" },
  { "clause": "roadmap suites pass from the deployed tree", "check_command": "bash .claude/scripts/tests/run-all.sh --only test-roadmap-integration.sh" }
]
```

Four rules govern the field:

- **Naming a gate's evidence is the same authoring act as writing the gate.** It belongs to
  whoever decides the gate, because deciding which command settles a clause is the same judgment
  as deciding the clause.
- **Evidence lives on the same object as the gate it evidences**, so it survives the entry
  closing. A member-derived signal does not: a closed milestone commonly carries zero declared
  members, and a verdict resting on members would go undecidable exactly when the entry became
  most complete.
- **A clause naming no checkable condition is left unevidenced.** That reports
  `cannot-determine` with a named reason, which is the honest outcome. Pairing such a clause with
  a vacuous always-passing command manufactures a false `met` and is an authoring error.
- **`gate_evidence` is never required.** Absent is a valid, honestly-reported state; the census
  of what lacks evidence is itself a useful signal.

Each `check_command` is one build-free shell command run at repo root under a bounded timeout.
Exit 0 means the clause holds; any non-zero exit or a timeout makes the whole entry `unmet` and
names the failing clause. `check-gate-evidence.sh` reads the field and reports; it affects no
exit code and no status. For the evidence model's full decision record and its rejected
alternatives, see `context/standards/repo-level-declarations.md`.

## The Anti-Fluff Rule

A batch `description` is **one line stating what the batch accomplishes and why those members
belong together** — never a paragraph, never a restatement of each member's own title. It is the
only batch prose a reader sees, so it carries the summary judgment; the full reasoning belongs in
`rationale`, not in a longer `description`.

**The bound is on `description` alone, not on a whole rendered line.** A long `task_ids` list
consumes real width on the `/orchestrate` line (eight task ids plus separators run past 50
characters on their own), so a whole-line bound would be unsatisfiable the moment a batch has
more than a few members. Bounding `description` alone keeps the check meaningful regardless of
batch size.

The same discipline applies to every bounded field: `aim`, `gate`, `progress.note`, `flags`, a
goal object's own `title`/`aim`/`gate`, and each bare-string `primary_goals` item — every one of
these is one statement. An item that needs more than its bound belongs in a decision record.

The fields the roadmap actually RENDERS are a subset: a goal's `title` and `aim`, a milestone's
`title` and `aim`, and a batch's `description` and `flags`. Each of those six is bounded, which is
what keeps the rendered file from growing with prose. `gate`, `progress.note` and `review.request`
are bounded too but render nothing; they are read by other consumers. See
`roadmap-format.md`'s State Fields and Bounds table for which is which.

### Worked Examples

**Compliant** (76 characters):

> Make the roadmap generated and close the two costs that measurement surfaced

One line. States what the batch accomplishes (make the roadmap generated) and why its members
belong together (closing the costs measurement surfaced for this batch). Under the bound.

**Non-compliant** (112 characters):

> Fixes the roadmap generator, the next-batch suggester, the backgrounding ceiling, and the memory-retrieval retry

Fails on two independent counts: it is 112 characters, over the 100-character bound, **and** it
restates each member's own title (four member titles strung together) rather than stating the
batch's own unifying judgment — exactly the two failure modes this rule exists to catch.

---

## Related

- `context/formats/roadmap-format.md` — the full generation contract (the four-section order,
  field bounds, the runnability verdict, the completion rule, the migration).
- `context/patterns/roadmap-update.md` — the per-mode caller contract.
- `context/reference/state-management-schema.md` — the `roadmap_milestones` / `primary_goals`
  schema field reference.
