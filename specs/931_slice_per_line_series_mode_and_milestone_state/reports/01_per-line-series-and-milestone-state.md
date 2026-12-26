# Research Report: Task #931

**Task**: 931 - Key /slice series, landing mode and milestone landed-state on the landing line
**Started**: 2026-12-26T22:07:54Z
**Completed**: 2026-12-26T22:16:07Z
**Effort**: large (three coupled subsystems: series keying, milestone landed-state, abandon)
**Dependencies**: None declared. **A dependency edge with 932 is recommended below.**
**Sources/Inputs**:
- Codebase: `agent-system/extensions/git/scripts/slice-series.sh`, `.../commands/slice.md`,
  `.../context/contracts/slice-landing-modes.md`, `.../scripts/tests/test-slice-series.sh`
- Codebase: `agent-system/extensions/core/scripts/{lib/milestone-maturity-lib.sh,
  milestone-review-handoff.sh,roadmap-integration.sh,validate-state.sh,state-write.sh,
  orchestrate-conclusion-roadmap.sh,migrate-roadmap-to-milestones.sh}`
- Codebase: `.../core/context/{standards/repo-level-declarations.md,formats/roadmap-entry-template.md,
  formats/roadmap-format.md,schemas/state-schema.json,standards/orchestrator-runtime-files.md}`
- `specs/state.json` (tasks 931/932/933 descriptions and `file_scope`), `.claude-extensions.json`
- No web research: every question this task raises is answerable from the local source store.
**Artifacts**:
- `specs/931_slice_per_line_series_mode_and_milestone_state/reports/01_per-line-series-and-milestone-state.md`
**Standards**: report-format.md, subagent-return.md, source-store-deploy-boundary.md

## Executive Summary

- **Every measured symptom in the dispatch description is reproduced in the code.** The
  series-lock refusal, the in-flight-series detection and the remembered-mode record are all
  keyed on the work ref alone; `abandon` refuses on a bare remote-tracking ref with no request;
  and nothing in the milestone layer is aware of which line content landed on.
- **`series_id` is already derived from (work ref, target)**, so two series against two targets
  already get two distinct documents at distinct paths. The defect is entirely in the *lookup*
  that finds them, not in the storage model. This makes item 1 substantially smaller than it reads.
- **Item 1's three sites live in `commands/slice.md`, which this task's EDIT TARGETS omit** and
  which task 932's `file_scope` owns. The two glob-and-match sites are `slice.md:160` (landing-mode
  resolution) and `slice.md:418` (STEP 2 candidate set); the lock refusal is `slice.md:173-179`.
  Recommended resolution: move the lookup into `slice-series.sh` as a read-only subcommand that
  takes a target, so 931 lands the mechanism and 932's rewrite consumes it; take one narrow
  `slice.md` edit (replace the prose glob with the call) under an explicit `--depends-on-add` edge.
- **Item 2 needs three things the EDIT TARGETS do not name**: `state-schema.json`
  (`additionalProperties: false` on the milestone entry rejects a new `landed` key),
  `roadmap-entry-template.md` and `roadmap-format.md` (both document the milestone entry shape
  and the `merged`-removes-it-from-the-file rule).
- **`review.state` must not be wholly replaced.** It carries two unrelated meanings: a landing
  signal (`merged`, written only by `ss_cmd_reconcile`) and a review-preparation axis
  (`none`/`prepared`/..., written only by `milestone-review-handoff.sh`'s monotonic
  `none -> prepared` transition). Only the first is per-line. Replacing the whole field removes
  the handoff script's own once-per-milestone latch.
- **Item 3 is small and self-contained**: one clause in `ss_cmd_abandon`'s pass 1, two existing
  test cases to re-point, and one `slice.md` STEP 6 sentence that states the old guarantee.

## Context & Scope

Researched: how `/slice` resolves a landing mode, locks a series, reconciles a landing and
abandons a series; how a milestone's landing is recorded, read and acted on across the roadmap
renderer, the review-handoff script, the write layer and the validator; and where a repo-level
declaration of landing lines would sit.

Not researched (out of this task's declared scope): the push-grant surface (task 933), the
commit-range division model and the `/slice` command rewrite (task 932), and the goal-grain
`primary_goals[].review` object (a separate once-only marker with its own schema description).

**Premise re-derivation.** The dispatch's `## Recorded Starting Position` disclaims verification
of the description's claims. Each was re-derived against live code; results are in Findings
below. All four measured claims hold.

## Findings

### Codebase Patterns

**1. The storage model is already per-line; only the lookup is not.**

`series_id` is "short, stable, derived from the work ref and target — never a task number"
(`slice.md:1613`), and the durable document path is
`specs/.orchestration/slices/<series_id>.json`. Two series from one work ref against two targets
therefore already occupy two files. The three work-ref-only sites are:

| Site | What it keys on | Consequence |
|---|---|---|
| `slice.md:158-164` (STEP 1, landing-mode resolution branch 2) | globs `specs/.orchestration/slices/*.json`, keeps the one whose `.work_ref.name` resolves live to the current work ref | a no-flag run adopts the other line's mode whatever target is later chosen |
| `slice.md:173-179` (Series lock refusal) | fires when that same work-ref-only match found a document and the invocation named the other flag | `/slice --stack` for `dev` refused by a `pr` series against the release line |
| `slice.md:417-423` (STEP 2, candidate source 1) | the same glob-and-match | the other line's series is offered as `continue <series_id>` ahead of a fresh target |

Cross-checked with a second, differently-shaped pattern (`grep -n
'orchestration/slices/\*\.json\|specs/.orchestration/slices' slice.md`): exactly two glob sites
exist in the file, lines 160 and 418 — every other occurrence names a concrete
`<series_id>.json` path. By contrast, both *plan*-layer lookups already filter by target
(`slice.md:524-528` and `slice.md:714-733` require `target.remote`/`target.branch` to equal the
chosen target), so the per-line filter this task needs already has a precedent in the same file.

`_ss_reconcile_series_is_current` (`slice-series.sh:3288`) keys on branch identity and is
**correctly** line-agnostic: `reconcile` should process every series on the checked-out branch,
both lines included. It needs no change.

**2. The remembered mode is one unkeyed per-repo file.**

`SS_LANDING_MODE_RECORD="specs/.orchestration/slice-landing-mode.json"`
(`slice-series.sh:3577`) holds exactly `{"mode": "pr"|"squash"}`. `ss_cmd_landing_mode get`
reads `.mode`; `set` writes the whole object. `slice.md`'s STEP 1 writes it on every
flag-resolved invocation, so two alternating lines flip one value. There is no target key
anywhere in the record or in either accessor.

**3. `ss_check_landing_mode` is not part of the lock.** It validates the *document's* optional
`landing_mode` field and sets `SS_LANDING_MODE` (`slice-series.sh:625-638`). It already
tolerates two spellings (`squash`/`stack`) and refuses an unrecognised value with exit `10`.
Nothing about it is work-ref-keyed. The EDIT TARGETS name it, but on inspection the only change
it plausibly needs is a doc-comment cross-reference to the new per-line resolution — the
validation itself is already correct for a per-line world, because the field is per-document and
a document is already per-line.

**4. `abandon` refuses on a bare remote-tracking ref.** `ss_cmd_abandon` pass 1
(`slice-series.sh:3181-3230`) applies two independent tests per slice:

```
request_url non-empty  -> reconcile read-only against the forge; refuse 33 unless closed/merged
refs/remotes/<remote>/slice/<series>/<id> resolves -> refuse 33 unconditionally
```

The second test has no reconciliation path and no request-awareness: a pushed-but-never-opened
branch refuses, and the refusal text's only offered remedy is `git fetch --prune <remote>`,
which does nothing while the remote branch genuinely exists. This reproduces the measured
"refused on eleven pushed branches with no request open" exactly.

**5. The milestone layer has no line awareness at all.**

- `milestone_maturity_evaluate` (`milestone-maturity-lib.sh:262`) decides on membership
  done-ness and `progress.status` only. Its clause ladder has no landing clause and takes no
  target argument.
- `milestone_maturity_candidates` (`:253`) filters on `progress.status != "closed"` alone.
- `ss_cmd_reconcile`'s milestone close (`slice-series.sh:3496-3556`) closes a milestone whose id
  matches a `merged` slice id in **any** series on this branch and all of whose authored members
  (`task_ids + done_ids`) are done, writing `progress.status = "closed"` and
  `review = {"state":"merged","updated":...}` through one `state-write.sh --regen-todo` call.
- `roadmap-integration.sh:438` drops a milestone from the rendered file only when
  `complete and review_state == "merged"`.

So "landed" is a single boolean smuggled into `review.state`, and the close fires on the first
line to land. This is precisely why eleven milestones read `ready` for a `dev` cut while their
content was already on `dev`: no series existed for that line to mark them merged, and nothing
else consults the target.

**6. `review.state` carries two unrelated meanings, with disjoint writers.**

Enumerated with two patterns (`review\.state|review_state|"review"` across `*.md`/`*.sh`/`*.json`,
then a writer-shaped `\.review = |del(\.review)|review: {` across `*.sh`). Writers:

| Writer | Value written | Meaning |
|---|---|---|
| `slice-series.sh:3550` (`reconcile`) | `{"state":"merged"}` | **landing** |
| `milestone-review-handoff.sh:436` | `{"state":"prepared"}` | review preparation; fires once, latched by `review.state != "none"` (`:43`) |
| `milestone-review-handoff.sh:674` | `{"state":"prepared"}` | the goal-grain sibling on `primary_goals[]` — out of scope |
| `state-write.sh:1325` | `del(.review)` | reset, on reopen or member-add, only when the prior state was exactly `merged` |
| `migrate-roadmap-to-milestones.sh:272` | `{"state":"none"}` | migration seed |

Readers: `roadmap-integration.sh:422/438` (render drop), `state-write.sh:1104` (pre-transform
projection for the reset), `milestone-review-handoff.sh:230/260/272` (the latch),
`validate-state.sh:1477` (clause (o): `active` + `merged` WARNs). The four intermediate enum
values (`in_review`, `changes_requested`, `approved`) are written by nothing in the source store
and read by nothing but the latch — they are schema-declared and operator-authored only.

**7. The schema rejects a new milestone field.** `state-schema.json`'s `roadmapMilestoneEntry`
carries `"additionalProperties": false` (line ~1072), so `landed` must be modelled there before
`validate-state.sh --deep` accepts a store carrying it. `validate-state.sh`'s own Check 3
`KNOWN_TOP_LEVEL_FIELDS` / `KNOWN_ENTRY_FIELDS` lists cover top-level keys and
`active_projects[]` entries only — neither reaches a milestone entry, so no list edit is needed
there, but Check 13's clause (o) does need a landed-aware successor.

**8. Where lines could be declared.** `.claude-extensions.json` already carries three
`/slice`-adjacent declarations read by `batch-admission-lib.sh` — `integration_branch`,
`worktree_isolation`, `slice_plan_dir` — each with a documented fail-open-on-absence table and a
row in `repo-level-declarations.md`'s Sibling-Key Index. This repo declares only
`integration_branch: "master"`. The landing-mode record is deliberately documented there as
"**not** a declaration" (`repo-level-declarations.md:1021-1051`) precisely because it has no key
to declare; a `landing_lines` array would be the first key that *does*.

**9. Ordering obstacle for item 2's cut-side filter.** `slice.md`'s milestone maturity loop runs
in STEP 1, **before** the target is resolved in STEP 2. A per-line filter cannot be applied
where the maturity verdicts are computed. The first point at which both the ready set and the
resolved target exist is STEP 4 (the drafter), which is also where `slice_target_ids` is
consumed. STEP 6's append bullet (`slice.md:1886-1899`) has the same shape and already subtracts
"every milestone id the durable document already declares a slice for" — the natural place to
add the landed subtraction too.

### Territory and Sequencing

Tasks 931, 932 and 933 are all open, in no batch, with **no dependency edges among them**.
Shared `file_scope` members:

| Path | 931 | 932 | 933 |
|---|---|---|---|
| `git/scripts/slice-series.sh` | yes | yes | — |
| `git/scripts/tests/test-slice-series.sh` | yes | yes | — |
| `git/context/contracts/slice-landing-modes.md` | yes | yes | — |
| `git/commands/slice.md` | **no** | yes | yes (push step only) |

932 ("Rewrite /slice around the two landing workflows, cut by commit range") re-authors
`slice.md` from ~2,356 lines to a target under 600, and its own DONE WHEN is "from a work ref
with a `pr` series in flight, `/slice --stack` against a second line ... with no refusal and one
approval" — the same outcome as 931's first DONE WHEN clause. Its item 1 moves division from
milestone derivation to commit ranges, and its item 3 removes "the milestone-maturity refusal and
the plan carve-out logic it needs". Its framing sentence already presumes this task's vocabulary:
"each resolving its target and mode from the landing line."

Read together: 931 is the mechanism and 932 is its first consumer. The hazard is that any
`slice.md` prose 931 writes is rewritten wholesale by 932, and that 931's item-2 consumer
(milestone-derived division) is partly removed by 932's item 1 — while the *landed record itself*
survives, because 932's commit ranges are still "one per completed milestone".

### Generated/Derived Companion Surfaces

- `specs/ROADMAP.md` — generated by `scripts/roadmap-integration.sh` from
  `specs/state.json`'s `roadmap_milestones`/`primary_goals`. Any change to the close rule or the
  render-drop condition regenerates it. Regeneration is chained automatically through
  `state-write.sh --regen-todo`, which `ss_cmd_reconcile` already calls. No hand-authored region.
- `specs/TODO.md` — generated by `scripts/generate-todo.sh` from `state.json`; same chaining.
- `.claude/**` — the whole deployed tree is a regenerated mirror of
  `agent-system/extensions/**` (`rules/source-store-deploy-boundary.md`). Every edit belongs in
  the source store; `.claude/` is wiped by the next deploy. No hand-authored region survives,
  with the `.syncprotect` list as the only exception mechanism.
- `.claude/CLAUDE.md` — generated from loaded extension manifests ("This file is generated
  automatically from loaded extensions"). Not touched by this task's edits.
- `.claude-extensions.json` — **partly hand-authored**: the loader round-trips the whole top-level
  table and never strips sibling keys, which is exactly the survival guarantee a `landing_lines`
  key would rely on (`repo-level-declarations.md:39-52`). `extensions`/`version` are
  loader-owned; every declaration key is hand-authored and regenerated by nothing.
- `.claude/context/index.json` — built from each extension's `index-entries.json`; a new context
  file (none is proposed here) would need an entry in the source-store `index-entries.json`.

No `coupled_generated_surfaces` array is declared in this repository, so the advisory
declaration consult is a no-op; the list above comes from reading the generators themselves.

## Recommendations

### R1 — Key the series lookup in the script, not in the command prose

Add one read-only subcommand to `slice-series.sh` that answers "which series, if any, is in
flight for this (work ref, target) pair, and what mode is it locked to", so the lookup exists
once in testable code rather than three times in prose:

```
slice-series.sh series-find --work-ref <ref> --target <remote>/<branch>
  -> one line: series=<id> path=<path> mode=<pr|squash> merged=<n> of <m>
     or:        series=none
```

Resolution: glob `specs/.orchestration/slices/*.json`; keep documents whose `.work_ref.name`
resolves live to `<ref>` **and** whose `.target.remote`/`.target.branch` equal the given target;
report the one survivor. This is the same two-conjunct filter the plan lookups at
`slice.md:524-528` already apply, lifted into the script.

`slice.md` then needs exactly two one-call substitutions (STEP 1's resolution branch 2 and STEP
2's candidate source 1) and one scoping change to the lock refusal text. That is a narrow,
surgical edit to a file 932 will rewrite — small enough to be worth paying twice, and the
subcommand it calls is what 932 inherits.

### R2 — Make the remembered-mode record a keyed map, with legacy read-through

Keep one file, change its shape:

```json
{ "mode": "pr",
  "lines": { "integration/work|origin/dev": "squash",
             "integration/work|origin/release-1.2": "pr" } }
```

- `landing-mode get --work-ref <ref> --target <remote>/<branch>` reads `lines["<ref>|<target>"]`
  first (`source=last-used`), then the declared line's own `mode` (`source=declared`), then the
  legacy top-level `.mode` (`source=last-used-legacy`), then `pr` (`source=default`).
- `landing-mode set <mode> --work-ref <ref> --target <...>` writes only that one key, leaving
  every other key and the legacy `.mode` untouched.
- A bare `landing-mode get`/`set <mode>` with no `--target` keeps today's exact behaviour over
  the legacy `.mode` key, so no migration is needed and no pre-existing record bricks. This is
  the same read-tolerance posture `ss_check_landing_mode` already takes toward `"stack"`.

Keying on the full (work ref, target) pair, as the description states, means a fresh work branch
forgets a line's mode — which the declared line `mode` (R3) then supplies as the fallback. The
two compose: the declaration is the line's default, the record is a per-pair override.

### R3 — Declare landing lines in `.claude-extensions.json`

```json
{
  "landing_lines": [
    { "id": "dev",     "remote": "origin", "branch": "dev",         "mode": "squash" },
    { "id": "release", "remote": "origin", "branch": "release-1.2", "mode": "pr" }
  ]
}
```

- `id` is the stable key a milestone's `landed[]` entry names; `remote`/`branch` resolve a cut's
  target to a line; `mode` is that line's default landing mode (R2's third resolution step).
- Reader: a new `batch_admission_landing_lines`-shaped function in `batch-admission-lib.sh`,
  matching the three existing declaration readers' signature and fail-open table exactly.
- **Fail-open**: no key, no file, no `jq`, an empty array, or a malformed entry all resolve to
  "no declared lines", under which every behaviour below is byte-identical to today.
- Documented with its own section plus a Sibling-Key Index row in `repo-level-declarations.md`
  (in EDIT TARGETS), beside the existing `slice_plan_dir` and Landing-Mode Record sections.

A cut against a target matching no declared line is still a line for *recording* purposes (its
landed entry names the resolved target verbatim) but contributes nothing to the roadmap-closing
quantifier, which ranges over declared lines only. This keeps free-entry targets working.

### R4 — Add `landed[]` beside `review`, do not replace it

```json
"landed": [ { "line": "release", "target": "origin/release-1.2",
              "series": "work-release-1-2", "at": "2026-12-26" } ]
```

- `landed` is an array of objects, append-only, at most one entry per line (a repeat landing on
  the same line updates that entry in place rather than appending a second).
- `line` is the declared `id` when the target matches a declared line, and the literal
  `<remote>/<branch>` otherwise. `target` is always the resolved `<remote>/<branch>`, so an entry
  stays interpretable if a declaration is later renamed.
- `review` keeps the preparation axis (`none`/`prepared`/`in_review`/`changes_requested`/
  `approved`). `ss_cmd_reconcile` **stops writing** `review = {"state":"merged"}` and writes a
  `landed[]` entry instead. The value `merged` stays in the enum for the stores already carrying
  it, and is read as "landed on the primary line" by the migration below.
- `review.state == "merged"` is no longer written by anything, which also makes
  `state-write.sh`'s review-reset trigger (`:1325`) dormant rather than wrong — it fires only on
  a prior value of exactly `merged`. Leave it in place; it is the compatibility path for a store
  written before this change.

**Migration of the existing single state**: no script, no backfill pass. A milestone carrying
`review.state == "merged"` and no `landed[]` is read, at every consumer, as landed on the
repository's *first declared line* (or, with no declaration, as landed on every line — i.e.
closed, which is what it already is). The next `reconcile` that touches such a milestone writes
the explicit entry. This mirrors the landing-mode record's own documented "no retroactive
migration" lifecycle and avoids a migration script for a field whose only ambiguous case is
already terminal.

### R5 — Three per-line predicates, all in `milestone-maturity-lib.sh`

| Function | Answers | Consumer |
|---|---|---|
| `milestone_landed_on_line <state_file> <id> <line-key>` | has this milestone a `landed[]` entry for this line (reading the `review.state == "merged"` compatibility case per R4)? | the cut-side filter |
| `milestone_landed_on_every_line <state_file> <archive> <id> <declared-lines-json>` | is `landed[]` a superset of the declared line set? Vacuously **skipped**, not vacuously true, when no line is declared | `reconcile`'s close predicate |
| `milestone_maturity_evaluate` | unchanged | STEP 1's loop |

Keep `milestone_maturity_evaluate` line-blind. It runs before a target is known
(`slice.md`'s STEP 1), and widening it to take a target would force either a target resolution
earlier in the command or a sixth refusal clause that cannot be evaluated where it is called.
Apply the per-line filter as a *subtraction* at the two places the target is known — STEP 4's
drafter over `slice_target_ids`, and STEP 6's append bullet — printing one line per subtraction
(`milestone <id> already landed on <line>; omitted from this cut`). This also gives the needed
new terminal: "every ready milestone has already landed on `<line>`; nothing to cut for this
line."

`milestone_landed_on_every_line` becomes a conjunct of `ss_cmd_reconcile`'s existing close
candidate filter. With no declared lines the conjunct is skipped entirely (not evaluated as
`[] - [] == []`), so an undeclaring repository closes exactly as today.

### R6 — Scope `abandon`'s remote-ref refusal to an open request

In `ss_cmd_abandon` pass 1, a resolvable `refs/remotes/<remote>/slice/<series>/<id>` with **no**
recorded `request_url` is no longer a refusal. Collect those slices and, in pass 2, print the
delete line for each beside the local-ref removal:

```
ABANDON <id> pushed, no request: git push <remote> --delete slice/<series>/<id>
ABANDON <id> removed ref=refs/heads/slice/<series>/<id>
```

The printed line is a line for the **operator to type** — `slice-series.sh` calls no `git push`
and its own suite asserts that statically over the file's non-comment lines. Keep the existing
refusal for a slice carrying a `request_url` the forge does not report closed/merged, and keep
the fail-closed behaviour when no forge tool is reachable. Also drop the now-misleading
`git fetch --prune` remedy from the refusal text for the no-request case.

### R7 — Suite coverage

Four new fixtures in `test-slice-series.sh`, keyed to the four DONE WHEN clauses:

1. Two targets, one work ref: build a `pr` series against target A and a `squash` series against
   target B from the same work ref; assert both `build` cleanly, neither refuses, and
   `series-find` returns the right document and mode for each target.
2. Landed-on-one-line omission: a milestone with a `landed[]` entry for line A is omitted from a
   draft for A (assert via `milestone_landed_on_line`, and via the new subtraction line) and
   still returned for line B.
3. Roadmap openness: with two declared lines and one landed, `reconcile` does **not** close the
   milestone; after the second lands, it does — assert `progress.status` and the rendered
   `specs/ROADMAP.md`.
4. `abandon` with a pushed, unopened branch: succeeds, prints the delete line, removes the local
   refs and the document.

Two existing cases change: `test-slice-series.sh:1485-1486` ("a remote ref in the local ref
database refuses abandon_open_request (33)") becomes the success case above; the static STEP 1
wiring check at `:4335-4370` must be re-pointed at whatever `slice.md` text R1 leaves behind.
`test-milestone-maturity-lib.sh` gains the two new predicates; `test-validate-state.sh` gains the
clause-(o) successor; `test-roadmap-generation.sh` gains the two-line render case.

### R8 — Sequence 931 before 932, with an explicit edge

Add `932 depends-on 931` via `update-task-status.sh --depends-on-add`, and run them as a
sequence rather than concurrently — they share three files, and CLAUDE.md's Batching section
directs that an unordered overlap gets the edge, never a bare exclusion. Rationale: 932's own
framing ("each resolving its target and mode from the landing line") presumes the mechanism this
task builds, and R1 deliberately puts that mechanism in the script so 932 inherits it rather
than re-deriving it. 933 touches neither shared script and can run independently.

## Decisions

1. **The landing line is keyed by resolved target, not by declared id.** The declaration supplies
   a line's `id` and default `mode`, but a cut against an undeclared target is still a line for
   recording purposes. Decided this way because `/slice`'s STEP 2 offers free entry of any branch
   name, and a keying scheme that could not represent a free-entry target would either refuse
   those cuts or silently mis-record them.
2. **`review` is not replaced; `landed[]` is added beside it.** The description reads as a
   replacement, but the field carries two disjoint meanings with disjoint writers, and only one is
   per-line. Replacing it would remove `milestone-review-handoff.sh`'s once-per-milestone latch.
   Flagged as a departure from the description's literal wording, with the reasoning above.
3. **No migration script.** The only ambiguous legacy value is `review.state == "merged"`, which
   is read as "landed on the first declared line" wherever `landed[]` is absent. A backfill pass
   would guess a line for every historical closure.
4. **`milestone_maturity_evaluate` stays line-blind.** The per-line filter is a subtraction at
   the two call sites where a target is resolved, not a sixth clause in a predicate that runs
   before the target exists.
5. **`ss_check_landing_mode` needs no behavioural change.** It validates a per-document field, and
   a document is already per-line. Only its doc comment gains a cross-reference.
6. **No new context file.** Every concept this task introduces has an existing owner:
   `repo-level-declarations.md` for the declaration, `slice-landing-modes.md` for the landing
   model, `roadmap-entry-template.md` for the milestone entry shape.

## Risks & Mitigations

| Risk | Mitigation |
|---|---|
| **932 rewrites the `slice.md` prose this task edits.** Two of item 1's three sites are prose in a file 932 re-authors wholesale. | R1 puts the mechanism in `slice-series.sh` as a tested subcommand; the `slice.md` edit shrinks to two call substitutions and one refusal-text scoping change. R8's edge makes the consumption order explicit. |
| **Concurrent writers on `slice-series.sh` / `test-slice-series.sh`.** 931 and 932 both declare them with no edge. The recorded memory on `git-commit-scoped.sh` notes it stages the full working-tree content of every named path. | R8's dependency edge; failing that, a first-claim contended-path lease on the three shared files. |
| **Adding `landed` to a milestone breaks `validate-state.sh --deep` in every consumer repo until the schema is deployed.** `additionalProperties: false` rejects it outright, and `--deep` runs in `verify-deploy.sh` gate 10. | Land the `state-schema.json` model in the **same commit** as the first writer, never after. Add `state-schema.json`, `roadmap-entry-template.md` and `roadmap-format.md` to the plan's edit set — the EDIT TARGETS omit all three. |
| **An undeclaring repository's close behaviour silently changes.** Every repository today declares no lines. | The per-line conjunct is *skipped*, not evaluated over an empty set, when no line is declared — the explicit fail-open shape the three existing declarations all document. Assert it with a no-declaration regression case in the suite. |
| **Per-line review preparation is not addressed.** `milestone-review-handoff.sh` fires once per milestone; a milestone needing review on a second line gets no second invitation. | Out of this task's scope (the description makes the *landing* record per-line, not the review record). Recorded here as a known residual, not silently left. |
| **`reconcile` writes to `state.json` for both lines in one invocation.** With two series on one branch, one pass now computes landings for two lines. | `ss_cmd_reconcile` already batches every close into exactly one `state-write.sh --regen-todo` call; extend that call's jq, do not add a second write. |
| **The roadmap stops dropping completed milestones in a two-line repository until both lines land.** Intended, but it makes `ROADMAP.md` longer in exactly the situation that motivated this task. | Intended consequence of the description's own "closes a milestone only when it has landed on every line"; state it in `roadmap-format.md` beside the existing render-drop rule rather than leaving a reader to discover it. |

## Context Extension Recommendations

- **Topic**: Landing lines as a first-class concept (a repository's set of long-lived landing
  targets, each with a default mode, and what a milestone's landing on one means).
  **Gap**: `repo-level-declarations.md` documents `integration_branch` as *the* long-lived branch
  and the landing-mode record as explicitly not-a-declaration; nothing names the plural case.
  **Recommendation**: extend `repo-level-declarations.md` with a `landing_lines` section plus its
  Sibling-Key Index row (already in EDIT TARGETS), and extend
  `git/context/contracts/slice-landing-modes.md`'s "The Flag, the Stored Value, and Why They
  Differ" table with a per-line row (also in EDIT TARGETS). No new file.
- **Topic**: Which of a milestone's two stored review axes a given consumer reads.
  **Gap**: `roadmap-entry-template.md` documents `review.state`'s six values as one enum, with no
  hint that `merged` has a different writer and a different meaning from the other five.
  **Recommendation**: split the row in `roadmap-entry-template.md` when `landed[]` lands, naming
  each axis's own writer. Not in EDIT TARGETS — add it to the plan's edit set.

## Appendix

**Search queries and probes used** (all local; no web search):

- `grep -n "^ss_[a-z_]*()" slice-series.sh` — function inventory
- `grep -rn "series_lock|series lock|slice-landing-mode|landing-mode" agent-system/`
- `grep -n "orchestration/slices/\*\.json|specs/.orchestration/slices" slice.md` — the
  second-shape cross-check on the two glob sites
- `grep -rn "review\.state|review_state|\"review\"" --include=*.md --include=*.sh --include=*.json agent-system/`
- `grep -rn "\.review = |del(\.review)|review: {" --include=*.sh agent-system/extensions/` — the
  writer-shaped second pattern over the same enumeration
- `grep -rn "landing_line|landing line|release line" agent-system/` — zero hits outside two test
  comments; the vocabulary is new
- `jq 'keys[]' .claude-extensions.json`; `jq '{integration_branch, slice_plan_dir, worktree_isolation}'`
- `jq '.active_projects[] | select(.project_number==931 or ==932 or ==933)'` — territory overlap

**References**:

- `agent-system/extensions/git/scripts/slice-series.sh:625` (`ss_check_landing_mode`), `:3181`
  (`ss_cmd_abandon`), `:3288` (`_ss_reconcile_series_is_current`), `:3353` (`ss_cmd_reconcile`),
  `:3496-3556` (milestone close), `:3577` (record path), `:3586` (`ss_cmd_landing_mode`)
- `agent-system/extensions/git/commands/slice.md:158` (resolution branch 2), `:173` (series lock),
  `:318-370` (maturity loop), `:417` (candidate source 1), `:524` (plan lookup, target-filtered),
  `:1613` (`series_id` derivation), `:1886` (STEP 6 append bullet)
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh:241/253/262`
- `agent-system/extensions/core/scripts/roadmap-integration.sh:422/438`
- `agent-system/extensions/core/scripts/state-write.sh:157/1104/1325`
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh:43/436`
- `agent-system/extensions/core/scripts/validate-state.sh:1381/1477` (Check 13 clause (o))
- `agent-system/extensions/core/context/schemas/state-schema.json` (`roadmapMilestoneEntry`,
  `additionalProperties: false`)
- `agent-system/extensions/core/context/standards/repo-level-declarations.md:23` (Sibling-Key
  Index), `:483` (`integration_branch`), `:986` (`slice_plan_dir`), `:1021` (Landing-Mode Record)
- `agent-system/extensions/core/context/formats/roadmap-entry-template.md:39` (`review.state` row)
- `agent-system/extensions/core/context/formats/roadmap-format.md:175/283` (render-drop rule)
