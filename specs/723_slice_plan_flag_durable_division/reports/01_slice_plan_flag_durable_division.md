# Research Report: Task #723

**Task**: 723 - Add a `--plan` flag to `/slice` for a durable, revisable slice division
**Started**: 2026-11-28T00:00:00Z
**Completed**: 2026-11-28T00:00:00Z
**Effort**: medium
**Dependencies**: 710, 711, 714, 715, 716, 736 (all `completed`, re-verified live against
`specs/state.json` at research time — none blocks admission)
**Sources/Inputs**: Codebase (`agent-system/extensions/core/commands/slice.md`,
`agent-system/extensions/core/scripts/slice-series.sh`,
`agent-system/extensions/core/scripts/tests/test-slice-series.sh`), this repository's own live
in-flight series document (`specs/.orchestration/slices/master-origin.json`), repo-level
declaration precedent (`context/standards/repo-level-declarations.md`), the runtime-file
disposition table (`context/standards/orchestrator-runtime-files.md`)
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The series-document schema (`check`'s required keys: `series_id`, `target`, `work_ref`, `bar`,
  `not_landing`, `slices`) already carries everything a plan needs — `target` and `work_ref` are
  both present on the schema today, so a plan can be matched to a work-ref/target pair with zero
  new fields (settles item 2: **no new schema**).
- `specs/.orchestration/` (where every in-flight series document lives today) is gitignored by
  design — `scripts/lib/runtime-file-patterns.sh`'s `**/.orchestration/` pattern — and
  `context/standards/orchestrator-runtime-files.md` names the series document itself "**Durable
  provenance, but untracked**" specifically because a tracked series document would invite a
  commit between pushes that could move `HEAD` and kill a live `/please` grant. **That hazard
  does not exist at the plan stage** (no refs, no pushes, no live grant), so the rationale that
  keeps the series document untracked does not transfer to the plan — the plan needs a path
  outside `specs/.orchestration/` entirely, not a sibling file next to the series documents
  (settles the live half of item 1).
- `repo-level-declarations.md` already documents a working precedent for exactly this kind of
  repo-scoped, hand-authored, survives-every-redeploy declaration (`integration_branch`,
  `worktree_isolation`, `derived_artifact_probes`, `coupled_generated_surfaces`,
  `verification_scope`) in `.claude-extensions.json`'s top level. Adding one more sibling key
  (e.g. `slice_plan_path`/`slice_plan_dir`) for the operator to nominate a tracked location is a
  direct reuse of that surface, exactly as the task description suggests, and composes cleanly
  with the fact that `integration_branch` already lives there.
- The `specs/**` exclusion (716's `SS_STANDING_NOT_LANDING`) holds a path back from a slice's
  diff-matching *only when no slice claims it* — a slice's own glob always wins first. A plan
  placed under tracked `specs/` is therefore not unconditionally excluded from being a
  deliverable; it is excluded from accidental inclusion, which is the exclusion's whole point.
  This narrows item 1's apparent specs/-vs-declared-path tension: the real disqualifier for
  `specs/.orchestration/` is the gitignore, not the 716 exclusion.
- The observed series_id collision (item 3) was a byproduct of the missing plan surface forcing
  a manual `cp` directly onto the exact in-flight path — not an inherent property of the
  mechanism. Once `--plan` writes to its own distinct path, the remaining residual collision
  risk is narrower: a plan's `series_id`, when finally put in flight, could still coincide with
  an *existing stale* in-flight document's filename. The clean remedy already exists
  mechanically: refuse by name (mirroring the staleness-refusal convention in item (d)) and
  direct the operator to 715's `abandon` subcommand on the stale document, rather than silently
  overwriting it.
- `slice-series.sh` exposes exactly five subcommands today (`check`, `build`, `status`, `next`,
  `abandon`, confirmed live against `ss_main`'s `case` statement) — re-verified fresh rather than
  carried from any prior note, per this script's known history of accreting subcommands across
  separate task records.

## Context & Scope

This research covers the four "WHAT TO SETTLE" questions in the task description for a new
`/slice --plan` flag: (1) where a plan document lives; (2) whether it needs a schema beyond the
series document's own; (3) how the no-flag path finds a plan and handles a `series_id` collision
with an in-flight document; (4) whether `--plan` needs its own path-argument form. It also covers
the explicitly-named constraints (no new outward-facing capability; no second source of truth for
milestones; the approve gate stays unchanged) and the explicit non-goal (not reopening the
milestone-vs-diff partition question, which 710 already settled).

Scope is entirely internal/architectural — the mechanism in question (`/slice`,
`slice-series.sh`) is wholly local, user-only tooling with no external library or API surface, so
no web research applies; all findings below come from reading the live source files and this
repository's own real artifacts (not from documentation or examples elsewhere). This task's
`SOURCE STORE IS THE EDIT TARGET` note applies to any future implementation; this report itself
only reads from `agent-system/extensions/core/**`.

## Findings

### Codebase Patterns

**Current STEP 1-5 structure** (`commands/slice.md`). STEP 4 already drafts its candidate series
document from `roadmap_milestones` in array order (710's default-drafter rule is already live,
confirmed by reading STEP 4's own text: "Draft a candidate series document ... from the declared
roadmap milestones, never from the diff"), validates it with `slice-series.sh check` against a
throwaway path or stdin, and only on the operator's explicit "approve" does STEP 5 allocate a
`series_id`, write the durable series document, call `next`, and `build --only <id>` — in the
same breath, exactly as the task description observes. There is no step between "nothing
written" and "series in flight" today.

**The series-document schema is already plan-shaped.** `slice-series.sh`'s header comment (lines
58-112) documents the required top-level keys: `series_id`, `target` (`remote`/`branch`/`commit`),
`work_ref` (`name`/`commit`), `bar`, `not_landing`, `slices[]` (each with `id`, `title`, `paths`,
`depends_on`, `over_bar_reason`, `state`, `ref`, `commit`, `base_commit`, `base_slice`,
`request_url`). `ss_load_document` validates only that these six top-level keys are present and
the document is a JSON object (`ss_load_document`, lines 221-241) — it imposes no further
structural constraint beyond what `check`'s own validation steps (ancestor test, assignment/glob
coverage, `depends_on` graph, bar) enforce. A document whose every slice sits at `state:
"proposed"` with empty `ref`/`commit`/`base_commit`/`base_slice`/`request_url` is already a fully
valid input to `check` — this is exactly the shape of a pre-build plan, and exactly the shape
`sf1-engine`'s hand-authored seed document took per the task description.

**A real, in-repo precedent for this exact shape exists today.** This repository's own
`specs/.orchestration/slices/master-origin.json` is a live series document: one slice (`id: "a"`)
already built, pushed, opened, and merged (`state: "merged"`, a populated `request_url`,
`commit`/`base_commit`/`ref` all filled in). It demonstrates the schema's full lifecycle in situ
and was useful for confirming field shapes against the header-comment documentation rather than
trusting the comment alone.

**`slice-series.sh` has exactly five subcommands**, confirmed live by reading `ss_main`'s `case`
statement (lines 1161-1203): `check`, `build` (with optional `--only <id>`), `status`, `next`,
`abandon`. This agrees with the script's own header enumeration ("SUBCOMMANDS (exactly five...")
and is re-verified here directly rather than carried from any prior finding, since this script is
known to have accreted subcommands (`next`, then `abandon`) across separate task records.

**`specs/.orchestration/` is gitignored, and the series document's untracked status is a
deliberate, reasoned design decision — not an oversight.** `specs/.gitignore` carries a
`**/.orchestration/` pattern sourced from `scripts/lib/runtime-file-patterns.sh`
(`runtime_specs_ignore_block()`), confirmed live: `git check-ignore -v` matches
`specs/.orchestration/slices/master-origin.json`. `context/standards/orchestrator-runtime-files.md`'s
per-file table (the `specs/.orchestration/slices/<series id>.json` row) classifies this
disposition as "**Durable provenance, but untracked**" and states the reason explicitly: "The
series document records refs and commits that are local and unpushed until the operator's own
typed `/please push` line, so a tracked series document would invite a commit between pushes
that moves `HEAD` and kills a live `/please` grant." This hazard is specific to the *in-flight*
document — once slices are built, refs exist, and a `/please push` grant may be live. A plan
document, by this record's own design (item (a): "no series document ... no build, no refs, no
push line"), never reaches that state; it stops at the proposal stage. The rationale that keeps
the series document untracked therefore does not carry over to the plan, and placing the plan
beside the series documents under `specs/.orchestration/slices/` would make it just as untracked
— defeating the stated goal of a plan "that can be read, revised, committed and reviewed over
days."

**The `specs/**` exclusion is an override-able holdback, not an absolute ban on `specs/` paths
landing in a slice.** `SS_STANDING_NOT_LANDING=("specs/**")` (line 219) is consulted only in
`ss_check_assignment_and_globs`'s per-path classification's *final else branch* — "after both a
slice hit and a declared `not_landing` hit have already been ruled out" (script's own header
comment, lines 86-94). A slice that explicitly declares a `specs/`-rooted path in its own `paths`
array still lands that path; the exclusion only prevents *accidental* inclusion via the standing
diff-assignment pass. This means a plan tracked under `specs/` is not unconditionally barred from
ever being a slice's deliverable — only from landing there by default. This nuance narrows, but
does not resolve, item 1's `specs/`-vs-declared-path tension; see Recommendations.

**`repo-level-declarations.md` is a working precedent for a new sibling key.**
`.claude-extensions.json`'s top level already survives round-trips through the Lua loader
untouched for any hand-authored sibling key beyond `extensions`/`version` (confirmed by this
repo's own file: `{"integration_branch": "master", "version": "1.0.0"}` — `integration_branch`
*is* exactly such a sibling key, already in production use and already read by
`scripts/lib/batch-admission-lib.sh`'s `batch_admission_integration_branch`, which STEP 1 of
`/slice` itself calls). The document names this as the deliberate choice over `project-overview.md`
(prose, not machine-read) and a per-task `state.json` field (task-scoped, not repo-scoped). A new
`slice_plan_path` (or similarly named) key fits this precedent directly and requires no new
infrastructure beyond a small reader function mirroring
`batch_admission_integration_branch`'s own shape.

**STEP 2's existing "continue" detection is work-ref-scoped only, not work-ref+target.**
`commands/slice.md` STEP 2 lists `specs/.orchestration/slices/*.json` and matches on
`.work_ref.name` alone (plus a live `git rev-parse` ancestry check), never on `.target`. A plan
lookup for the no-flag path (item 3) needs the stricter work-ref **and** target match, since "One
invocation, one target" (the command's own closing principle) ties a series — and by the same
logic a plan — to exactly one target. The schema already carries both fields, so this is a
lookup-predicate difference to specify precisely during planning, not a schema gap.

**The observed collision (item 3) was a consequence of the missing plan surface, not an inherent
flaw to carry forward.** The task description's own account: the sf1-engine operator bypassed
`/slice` entirely, `cp`-ing a hand-authored seed directly onto the exact live path
`specs/.orchestration/slices/<series-id>.json`, overwriting whatever was there. Once `--plan`
exists and writes to its own, separate path, that particular overwrite mode disappears by
construction. The residual risk that remains is narrower and still real: when a plan is finally
put in flight (STEP 5, on a later no-flag `/slice`), the series document it writes uses some
`series_id` as its filename under `specs/.orchestration/slices/`; if an *existing, stale*
in-flight document already occupies that exact filename (e.g., an abandoned-in-spirit-but-never-
`abandon`ed series from an earlier attempt), a naive write would silently overwrite it. 715's
`abandon` subcommand already provides the clean, two-pass-safe way to remove such a stale
document (refuses-then-deletes, confined to one document plus its own local refs) — the natural
remedy is a named refusal pointing at `abandon`, matching the staleness-refusal pattern item (d)
already specifies for a `check` failure.

### External Resources

Not applicable — this is a self-contained internal command/script design question with no
external library, API, or third-party tool involved. No web search or external documentation was
consulted.

## Decisions

- **Item 2 (schema) is settled by direct evidence, not left open**: a plan requires **no schema
  beyond the series document's own**. `ss_load_document`'s validation (six required top-level
  keys, structural checks performed by `check` itself) already accepts a document whose slices
  are all `state: "proposed"` with empty build-time fields — precisely a plan's shape — and this
  repository's sibling records' "no second schema" framing (item 2's "prefer NONE... a second
  schema is a second thing to drift") is corroborated, not merely asserted, by reading
  `ss_load_document` directly.
- **The `specs/.orchestration/` location is ruled out as the plan's path**, as a direct
  consequence of its confirmed gitignore status and the documented (not assumed) rationale for
  why the series document itself stays untracked there — a rationale that provably does not apply
  to a pre-build plan. This narrows item 1 from "declared path vs. fixed `specs/` path" to
  "declared path vs. some *other* fixed tracked path outside `specs/.orchestration/`" — still an
  open choice for planning, but with one option removed by evidence rather than preference.

## Recommendations

1. **Item 1 (where the plan lives)**: declare a new `.claude-extensions.json` sibling key (for
   example `slice_plan_path`, mirroring `integration_branch`'s existing shape and reader
   pattern) that names a tracked, repo-chosen location for the plan document(s) — defaulting,
   when undeclared, to a fixed tracked path that is explicitly **not** under `specs/.orchestration/`
   (e.g. a new top-level directory, or a plain tracked `specs/` subdirectory with the plan's own
   path explicitly declared in whichever slice should carry it, using the override that always
   wins over the standing `specs/**` holdback). This directly reuses the surface the task
   description itself points at, is consistent with the documented precedent in
   `repo-level-declarations.md`, and sidesteps the proven gitignore hazard. Coordinate the exact
   key name with any other open record also targeting `.claude-extensions.json`'s top level (the
   task description flags this explicitly; no such record was found open as of this research —
   see Context Extension Recommendations).
2. **Item 2 (schema)**: no new schema. Reuse the series-document schema as-is for the plan; the
   only new behavior needed is STEP 4 reading an existing plan document (when present for the
   current work-ref/target pair) as its proposal source instead of re-drafting from milestones,
   exactly as item (b) specifies.
3. **Item 3 (discovery and collision)**: extend STEP 2/4's existing "in-flight series" lookup
   pattern (currently work-ref-only) to a plan lookup matched on **both** `work_ref.name` and
   `target` (remote+branch), reusing the schema fields already present. On the no-flag path
   putting a plan in flight, check whether a document already exists at the computed durable
   path before writing; if so, refuse by name (new reason code, following the existing
   `ss_refuse <code> <reason> <message>` convention) and direct the operator to `/slice`'s STEP 6
   `abandon` action on the stale document, rather than silently overwriting — this is a direct,
   minimal extension of the staleness-refused-by-name pattern item (d) already specifies for
   `check` failures.
4. **Item 4 (path argument)**: no new `--plan <path>` form is needed. `slice-series.sh check
   <path>` already accepts an arbitrary candidate-document path exactly as item 4 anticipates;
   the only gap is documentation. Add one line to `/slice`'s own command doc (or the plan-stage
   section a `--plan` implementation adds) naming `slice-series.sh check <path>` as the
   sanctioned way to validate an operator-authored file directly, without inventing a second
   command surface for the same operation.
5. For the implementation plan: STEP 4's drafting logic already produces the plan's shape
   (milestone-derived default); `--plan` need only change where the approved document is written
   (a declared/fixed plan path instead of the in-flight series path) and stop before `next`/`build`
   — the smallest change consistent with "NO NEW OUTWARD-FACING CAPABILITY."

## Risks & Mitigations

- **Risk**: choosing a plan path under `specs/` without declaring the plan's own path in a
  slice's `paths` could leave the plan silently held back from ever landing, confusing an
  operator who expects it to be reviewable as part of the series it describes. **Mitigation**:
  if `specs/` is chosen as the plan's tracked home, document explicitly (in the implementing
  record) that landing the plan file requires declaring its path in the relevant slice, per the
  override-always-wins rule confirmed above — or prefer the declared-path-outside-`specs/`
  option, which has no such caveat.
- **Risk**: a new `.claude-extensions.json` key could collide in naming or intent with another
  open record simultaneously extending that same file's top level. **Mitigation**: the task
  description already flags this; re-check `specs/state.json` for any other project whose
  `file_scope` touches `.claude-extensions.json` immediately before implementation planning
  begins (this research found none open at research time, but the gap between research and
  implementation can admit a new one).
- **Risk**: a refuse-on-collision implementation for item 3 could itself become a second place
  series_id uniqueness is enforced, drifting from `abandon`'s own authority over stale-document
  removal. **Mitigation**: keep the refusal a pure read-then-stop (check for existing file,
  refuse, point at `abandon`) with zero deletion logic of its own — `abandon` remains the only
  code path that ever deletes a series document, preserving the single-owner property 715
  already established.

## Context Extension Recommendations

- **Topic**: repo-level `.claude-extensions.json` sibling-key registry.
- **Gap**: `repo-level-declarations.md` documents each existing sibling key's schema individually
  but has no single enumerated list of "every sibling key currently in use," making the
  coordination check this task's description asks for ("coordinate with other open records
  targeting that file") a manual grep rather than a documented lookup.
- **Recommendation**: if a `slice_plan_path`-style key is added by this record's eventual
  implementation, consider adding a short top-of-file index to `repo-level-declarations.md`
  listing every declared sibling key and its one-line purpose, so a future task touching
  `.claude-extensions.json` can check for collisions by reading one list rather than the full
  document.

## Appendix

### Search queries / commands used

- `jq` queries against `specs/state.json` for task 723's own record and its six declared
  dependencies' live status.
- `grep -n "series_id"` / `grep -n "\.orchestration/slices"` across
  `agent-system/extensions/core/commands/slice.md` and `scripts/slice-series.sh`.
- `git check-ignore -v specs/.orchestration/slices/master-origin.json` and companion checks
  against `specs/TODO.md`/`specs/state.json` to establish specs/ tracked-vs-ignored boundaries.
- `grep -n "orchestration\|series"` across both copies (deployed and source-store) of
  `orchestrator-runtime-files.md`.
- Direct `cat`/`jq` of this repository's own live series document,
  `specs/.orchestration/slices/master-origin.json`.

### References

- `agent-system/extensions/core/commands/slice.md` (STEP 1-7, Agent Restrictions)
- `agent-system/extensions/core/scripts/slice-series.sh` (header comment lines 1-167;
  `ss_load_document` lines 221-241; `ss_main` lines 1161-1203)
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` (static no-push/no-forge
  assertion, line 174)
- `.claude/context/standards/repo-level-declarations.md`
- `.claude/context/standards/orchestrator-runtime-files.md` (the `specs/.orchestration/slices/<series
  id>.json` row)
- `specs/.gitignore`, `specs/.orchestration/slices/master-origin.json`
- `.claude-extensions.json`
