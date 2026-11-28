# Implementation Plan: Task #723

- **Task**: 723 - Add a `--plan` flag to `/slice` for a durable, revisable slice division
- **Status**: [IMPLEMENTING]
- **Effort**: 4.25 hours
- **Dependencies**: 710, 711, 714, 715, 716, 736 (all `completed`; re-verified live against `specs/state.json` at plan time)
- **Research Inputs**: specs/723_slice_plan_flag_durable_division/reports/01_slice_plan_flag_durable_division.md
- **Artifacts**: plans/01_slice-plan-flag-durable-division.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `925e97fff8bbc9b59aab636d73e5b0b3d0ea3fbb`

## Overview

`/slice` today has no state between "nothing written" and "series in flight": STEP 4 drafts a
candidate series document into a throwaway location, shows it once as a table, and STEP 5 — on
the operator's "approve" — writes the durable series document AND builds refs in the same breath.
This plan adds the missing plan stage as a `--plan` flag that runs STEP 1-4 unchanged and, on
approval, writes the candidate document to a tracked plan path and STOPS; and teaches the no-flag
path to use a present plan as STEP 4's proposal source instead of re-deriving from milestones.
Done when `--plan` leaves a committable plan file with no series document and no refs, the no-flag
path prefers a present plan over milestone derivation while keeping the explicit approve gate, a
stale plan is refused by name rather than silently re-derived, and `slice-series.sh` is byte-for-byte
unchanged.

### Research Integration

The research report settles three of the description's four open items by direct evidence, and
this plan adopts all three:

- **Item 2 (schema)**: no new schema. `ss_load_document` requires exactly six top-level keys
  (`series_id`, `target`, `work_ref`, `bar`, `not_landing`, `slices`) and imposes nothing further;
  a document whose slices are all `state: "proposed"` with empty `ref`/`commit`/`base_commit`/
  `base_slice`/`request_url` is already a fully valid `check` input. A plan **is** a series
  document at the proposed stage. Re-verified live at plan time by reading `ss_load_document`.
- **Item 1 (location), negative half**: `specs/.orchestration/` is ruled out. It is gitignored via
  `runtime-file-patterns.sh`'s `**/.orchestration/` pattern, and `orchestrator-runtime-files.md`
  records the series document's untracked status as deliberate — a tracked series document would
  invite a commit between pushes that moves `HEAD` and kills a live `/please` grant. That hazard
  is a property of an *in-flight* series (refs exist, a grant may be live) and provably does not
  reach a pre-build plan, so the rationale does not transfer; but the gitignore does, and an
  ignored plan cannot be "read, revised, committed and reviewed over days."
- **Item 4 (path argument)**: no `--plan <path>` form. `slice-series.sh check <document-path|->`
  already accepts an arbitrary candidate document and writes nothing; only a documentation line is
  owed.

The report's positive recommendation for item 1 — a new `.claude-extensions.json` top-level
sibling key mirroring `integration_branch` — is adopted and made concrete in Decision D1, and the
report's narrowing of item 3 (the observed collision was a byproduct of the missing plan surface
forcing a manual `cp` onto the live path, leaving only a stale-in-flight-document residual
remediable by `abandon`) is adopted in Decision D4.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context and no roadmap flag is set;
this plan adds no roadmap phases. `specs/ROADMAP.md` was not consulted or modified.

## Premise Re-Validation

The dispatch extracted four description lines matching a Carried-Figure trigger shape. Each is
checked below against the prior research artifact and against live state; the result is stated
explicitly even where it only confirms the description unchanged.

1. **"SOURCE STORE IS THE EDIT TARGET for anything under `agent-system/**` ... REDEPLOY afterwards
   via `deploy-headless.sh`"** — **CONFIRMED live.** `.claude-extensions.json` exists at the
   project root (so `rules/source-store-deploy-boundary.md`'s target-path predicate applies),
   and `agent-system/extensions/core/` is the real source store: `commands/slice.md` (490 lines)
   and `scripts/slice-series.sh` (1205 lines) were both read there at plan time. Every path in
   every phase below is a source-store path; no phase names a `.claude/**` path.
2. **"Measured on a real branch (sf1-engine, integration/work, 2026-11-25): 731 commits and 1,491
   files ahead of main ... nine feature slices ... hand-authored as a committed file
   (`integration/slice-series-seed.json`) ... validated repeatedly with `slice-series.sh check
   <file>` (which already accepts an arbitrary document path and writes nothing)"** —
   **CARRIED-UNVERIFIED**, source: this task's own description (`specs/state.json`,
   `recorded_at: 2026-11-25T19:49:40Z`). sf1-engine is an external repository not present on this
   filesystem; 731, 1,491, the nine-slice count, and the seed's filename cannot be re-derived
   here. **No figure in that line is load-bearing for any phase below** — they motivate the
   record, they do not size or scope it. The one sub-claim that *is* load-bearing is independently
   re-verified live: `check` does accept an arbitrary document path and write nothing — confirmed
   from `slice-series.sh`'s own `CANDIDATE-DOCUMENT` header paragraph ("deliberately NOT the
   durable series path ... the script has no notion of a 'durable' path at all") and from
   `ss_load_document`, which reads the given path or stdin and never writes.
3. **"(b) `/slice` (no flag) with a plan present ... With no plan present, behaviour is exactly as
   now."** — This is a **requirement, not a measurement**; what needs checking is that the
   "exactly as now" baseline is still what the description assumed. **CONFIRMED live**: STEP 4's
   milestone-derivation text is present and unchanged in `commands/slice.md` ("from the declared
   roadmap milestones, never from the diff or the directory structure of the changed paths"), as
   is its `check`-then-table-then-`AskUserQuestion` sequence. Phase 3 preserves that path
   untouched on the no-plan branch.
4. **"THE APPROVE GATE IS UNCHANGED ... and `/slice` remains user-only."** — **CONFIRMED live.**
   `commands/slice.md` carries `**User Only**: YES` and an `## Agent Restrictions` section, and
   `rules/pr-prohibition.md` independently states "Agents MUST NOT invoke the `/slice` command."
   Both constraints are honored: no phase below weakens the prompt-2 approve question, and
   Phase 4's verification explicitly does **not** invoke `/slice`.

Two further carried claims were re-derived rather than trusted:

- **The research report's "exactly five subcommands"** (`check`, `build`, `status`, `next`,
  `abandon`) — **re-confirmed live** at plan time against the script's own `SUBCOMMANDS` header
  and `ss_main`'s `case`. This matters because a standing memory records that this script accretes
  subcommands across separate records; the count is correct as of the starting commit, and this
  plan adds none.
- **The research report's coordination check** ("no open record targeting
  `.claude-extensions.json`'s top level was found open as of this research") — **re-confirmed at
  plan time**: a `specs/state.json` sweep of every non-terminal record's `file_scope` for
  `claude-extensions` returns zero hits. The key name chosen in D1 collides with nothing in
  flight. This closes the research report's own stated residual risk ("the gap between research
  and implementation can admit a new one").

## Goals & Non-Goals

**Goals**:

- `/slice --plan` runs STEP 1-4 as now and, on approval, writes the candidate series document to
  a tracked plan path and stops: no document under `specs/.orchestration/slices/`, no `next`, no
  `build`, no refs, no push line.
- Re-running `/slice --plan` with a plan already present for the work-ref/target pair re-checks
  *that plan* against the current work ref and shows what moved, rather than re-deriving from
  milestones and discarding the operator's edits.
- `/slice` with no flag and a plan present uses the plan as STEP 4's proposal source; it still
  runs `check`, still shows the table, and still requires the explicit "approve".
- `/slice` with no flag and no plan present behaves byte-identically to today.
- A plan whose `check` now fails against the current work ref blocks the no-flag path with
  `check`'s own refusal, naming `/slice --plan` as the remedy.
- A hand-authored plan that is not one-slice-per-milestone is admissible whenever `check` passes.
- `scripts/slice-series.sh` is byte-for-byte unchanged, so its static no-push/no-forge assertion
  passes trivially rather than by re-argument.

**Non-Goals**:

- No new outward-facing capability. `--plan` writes one local file and stops; nothing in this plan
  pushes, checks out, merges, or calls a forge CLI.
- No second source of truth for milestones. The plan records paths and slice identity exactly as a
  series document does; it transcribes no milestone prose, roster, or generated count.
- No reopening of the milestone-derived partition. The default drafter stays milestone-derived,
  the diff stays a defect detector, and no feature-detection heuristic returns.
- No new `slice-series.sh` subcommand, exit code, or schema key, and no change to the existing
  `SS_STANDING_NOT_LANDING` set.
- No relaxation of STEP 1's maturity admission on either path (see Decision D6, which records the
  one case this deliberately leaves unserved).
- No `--plan <path>` argument form (Decision D7).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The plan file, once committed, is itself an unassigned difference path, so `check` refuses with `path_unassigned` and the plan can never be put in flight | H | H (certain, absent a fix) | `--plan` declares the resolved plan dir glob on the candidate document's own existing `not_landing` array (Decision D3). A zero-hit `not_landing` glob is a reported no-op, not a refusal, so this is safe before the plan is ever committed |
| The plan-lookup and refusal logic lives in command prose, not in a script, so no suite can test it | M | H | Accepted deliberately — it is the price of the "ideally `slice-series.sh` needs no change at all" constraint. Mitigated by keeping every new rule in slice.md expressible as a single named predicate over fields the schema already carries, and by stating in Testing & Validation exactly which criteria only the operator can confirm |
| The declared default plan dir lands under a path some consumer repository gitignores, silently making plans undiscoverable | M | L | Default is a repo-root-relative directory outside `specs/` entirely (Decision D2), and the declaration key exists precisely so a repository with a different tracked convention names its own |
| A hand-edited plan drifts from its filename-derived identity and the lookup misses it | M | M | The lookup matches on document *content* (`work_ref.name` plus `target.remote`/`target.branch`), never on filename (Decision D4) — which is also what admits an existing hand-authored seed under its own name |
| Two plans match the same work-ref/target pair and one silently wins (the failure mode actually observed with the series document) | M | L | Ambiguity is refused by name, listing every match, with no write and no fallback to re-derivation (Decision D4) |
| `repo-level-declarations.md` grows past the point where a reader finds the new key | L | M | Add the key in the file's existing section shape, including its own fail-open-on-absence table, and add the sibling-key index the research report's Context Extension Recommendation asks for (Phase 2) |

## Decisions

- **D1 — The plan path is declarable via a new `.claude-extensions.json` top-level sibling key,
  read by `batch-admission-lib.sh`.** Grounds: `context/standards/repo-level-declarations.md`
  documents the loader's round-trip guarantee (`state.lua`'s `M.read`/`M.write` neither strip nor
  allowlist any key beyond `extensions`/`version`), so a hand-authored sibling key survives every
  load, unload and redeploy. `batch-admission-lib.sh` is the right reader home rather than a new
  library: it already owns the `_bal_declared` absence-tolerant reader helper and two sibling-key
  readers (`batch_admission_integration_branch`, `batch_admission_worktree_isolation`), it is
  already `source`d by `commands/slice.md` STEP 1, and `repo-level-declarations.md` already records
  `/slice` as a documented *second reader* of `integration_branch` from that same library — so a
  third declaration read by `/slice` from the same place is the established pattern, not a new one.
  A separate library was rejected because it would duplicate `_bal_declared`, and a second
  declaration reader is a second thing to drift. The `batch_admission_` function prefix is that
  library's naming convention and is not a claim that slice planning is batch admission.
- **D2 — The default plan location, when the key is undeclared, is a repo-root-relative directory
  outside `specs/`.** Grounds: the location must be tracked under every posture this system
  supports. `specs/.orchestration/` is always gitignored (research, re-confirmed above), and a
  wholly- or partly-gitignored `specs/` tree is a supported posture — `rules/git-workflow.md`
  names it explicitly ("A wholly- or partly-gitignored `specs/` tree reports a non-failure skip").
  A `specs/`-rooted default would therefore be undiscoverable in exactly the repositories that
  most need it. A *directory* rather than a single file, because "One invocation, one target" makes
  a plan a per-(work-ref, target) object and two targets are two plans.
- **D3 — `--plan` declares the resolved plan dir on the candidate document's `not_landing` array.**
  Grounds: this closes a loop neither the description nor the research named. A tracked plan file
  outside `specs/` is, once committed, a real path in the `target..work_ref` difference matched by
  no slice's `paths` and no declared `not_landing` glob, so `ss_check_assignment_and_globs`'s
  backstop refuses it (`path_unassigned`, exit 23) — the plan would make itself unbuildable. Three
  cheaper-looking fixes were rejected: adding the plan dir to `SS_STANDING_NOT_LANDING` (a script
  change, and the standing set is documented as not configurable), letting the plan path fall into
  `not_landing` via STEP 4's existing unmatched-path sweep (it would be mislabelled a *defect path
  attributable to no task* on every run), and placing the plan under `specs/` to inherit the
  standing holdback (rejected by D2). An explicitly declared `not_landing` entry costs nothing: the
  `glob_empty` refusal was narrowed to *slice* globs only, so a declared `not_landing` glob
  matching zero difference paths is a reported no-op (`not_landing_degraded=`), which is exactly
  the state before the plan is first committed.
- **D4 — The plan lookup matches on document content, and ambiguity is a named refusal.** The
  no-flag path lists `<plan_dir>/*.json` and selects the document whose `work_ref.name` resolves
  to the current work ref (a live `git rev-parse` comparison, mirroring STEP 2's existing in-flight
  detection, so a renamed branch still matches) **and** whose `target.remote`/`target.branch`
  equal the resolved target. Grounds: the stricter two-field predicate is required because STEP 2's
  existing in-flight detection matches on `work_ref.name` alone, while "One invocation, one target"
  ties a series — and therefore a plan — to exactly one target; the schema already carries both
  fields, so this is a predicate difference, not a schema gap. Content-matching rather than
  filename-matching is what admits an existing hand-authored seed under its own filename. Zero
  matches means no plan present (behaviour exactly as now); more than one match is refused by name
  with every match listed, never resolved by picking one — that silent-pick is the exact failure
  mode already observed with the series document.
- **D5 — "What moved" on a `--plan` re-run is derived from `check`'s own output, never from a
  recorded-count field.** The series document carries no per-slice count field, and adding one
  would be the second schema D-item 2 forbids. So the re-run renders: `check`'s current counts and
  per-slice figures, plus an explicit moved block naming the paths now unassigned and any slice
  glob now matching zero difference paths — both of which are already exactly what `check`
  computes and reports. There is nothing to diff prior counts against and the plan says so rather
  than inventing a store for them.
- **D6 — STEP 1's maturity admission is unchanged on both paths, and this leaves one case
  unserved.** Grounds: the record requires `--plan` to "run STEP 1-4 as now" and requires the
  no-flag path to be unchanged except at STEP 4's proposal source, so relaxing STEP 1 on either
  path is out of scope on the record's own terms; and the intended lifecycle puts maturity *before*
  planning ("a work branch accumulates several features -> it matures -> the operator PLANS the
  division"), so the gate is consistent with the lifecycle rather than an obstacle to it. The
  unserved case, stated rather than hidden: a hand-authored plan on a branch with **no** `ready`
  milestone candidate cannot be put in flight through `/slice`, because STEP 1 refuses before
  STEP 4 is reached. Such an operator retains today's route (`slice-series.sh check <path>` to
  validate, then `build` against a durable path directly) and loses nothing this record promised.
- **D7 — No `--plan <path>` form.** `slice-series.sh check <document-path|->` already validates an
  operator-authored file at any path and writes nothing; a second command surface for the same
  operation would be pure duplication. One documentation line in `commands/slice.md` names it.
- **D8 — The in-flight collision refusal lives in the command, not in the script.** A pre-write
  existence check at STEP 5 against `specs/.orchestration/slices/<series_id>.json`, refusing by
  name and directing the operator to STEP 6's `abandon`, is a pure read-then-stop with zero
  deletion logic. Putting it in `slice-series.sh` as a new `ss_refuse` code (the research report's
  phrasing) was rejected: it would require a script change the record's constraints ask to avoid,
  and it would make the script a second owner of series-document removal policy, eroding the
  single-owner property `abandon` establishes. `abandon` remains the only code path that ever
  deletes a series document.
- **D9 — `orchestrator-runtime-files.md` needs no correction, checked rather than assumed.** The
  `specs/.orchestration/slices/<series id>.json` row's Read-by column already attributes reads to
  "`commands/slice.md` (drives every prompt and the continue step from it)", which covers D8's new
  pre-write existence check without amendment; and the plan file itself is tracked, outside
  `specs/`, and adds no gitignore pattern, so it is not a member of that document's runtime-file
  class and earns no row. Recorded explicitly because a standing memory warns that this table's
  prose columns have no mechanical consumer and are silently falsified by a new reader — the row
  was read at plan time and is accurate as written.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. This plan is fully sequential.

---

### Phase 1: The plan-path declaration reader and its suite [COMPLETED]

**Goal**: `batch-admission-lib.sh` exposes one absence-tolerant reader that resolves the plan
directory — the declared value when the key is a non-empty string, the documented default
otherwise — with the fail-open behaviour its sibling readers already guarantee, pinned by tests.

**Tasks**:

- [x] Add a reader function to `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh`
      alongside `batch_admission_integration_branch`, built on the existing `_bal_declared` helper
      (do not add a second declaration reader): it prints the declared directory when the key is
      present and a non-empty string, and prints the documented default (D2) for every other case
      — file absent, `jq` absent, key absent, key present but empty, key present but not a string.
      It must always return 0, matching every sibling reader in this library. *(completed:
      `batch_admission_slice_plan_dir`, declared key `slice_plan_dir`, default `.slice-plans`)*
- [x] Normalize the returned value to a repo-root-relative directory with no trailing slash, so a
      single call site can compose both `<plan_dir>/*.json` (the lookup glob) and `<plan_dir>/**`
      (the `not_landing` glob of Decision D3) without re-deriving separators. *(completed)*
- [x] Extend the library's `PUBLIC API` header block with the new function's one-line contract, in
      the same shape the three existing entries use, naming the default explicitly. *(completed)*
- [x] Add cases to `agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh`
      covering, at minimum: declared non-empty string returned verbatim; key absent returns the
      default; key present but empty returns the default; key present but a non-string (number,
      array, object, `null`) returns the default; no `.claude-extensions.json` at all returns the
      default; a declared value with a trailing slash normalizes; and the function returns 0 on
      every one of those paths. *(completed: Case 20, 9 new assertions, 101 passed/0 failed)*
- [x] Verify no task-number reference and no record-versioning language entered either file
      (`rules/no-task-references-in-deliverables.md`, `rules/no-record-versioning-in-deliverables.md`
      — both files land under `agent-system/**`, where both prohibitions bind). *(completed: grep
      of added lines against both prohibition pattern sets returns zero hits)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase adds exactly one new public function and no new file, and changes
no existing function's name, arity, or return contract. Confirm at implementation time by diffing
the library's function list before and after (`grep -n '^batch_admission_\|^_bal_' ` on both sides):
exactly one added line, zero changed lines. If the normalization step turns out to need a second
private helper, that is an acceptable widening — record it; what must not change is any existing
public signature.

**Tier Justification**: `local` is the cheapest tier that covers a purely additive function in one
library plus its own suite; the specific covering check is
`bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/batch-admission-lib.sh agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh`,
whose selector resolves this phase's whole `Files to modify` set (measured once over the set at
plan time, not per path) to `test-batch-admission-lib.sh`, `test-force-phases.sh`,
`test-orchestrate-conclusion-roadmap.sh`, `test-orchestrate-cycle-plan.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-orchestrate-unwind-dispatch.sh` and
`test-task-landing-verify.sh`.

**Files to modify**:

- `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh` - one new absence-tolerant sibling-key reader plus its `PUBLIC API` header entry
- `agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh` - new cases pinning the declared, default, malformed, and normalization paths

**Verification**:

- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/batch-admission-lib.sh agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh`
  exits 0 and its narrowed pass reports zero failures. Absolute, not baseline-relative: the
  dominant suite in that set, `test-batch-admission-lib.sh`, was measured GREEN at the starting
  commit `925e97fff` at plan time (92 passed, 0 failed), so an absolute criterion is correct here
  per plan-format.md's escape hatch.
- Every new test case fails when the new reader is temporarily stubbed to return nothing, proving
  the cases bind to the reader rather than to an incidental default elsewhere.

---

### Phase 2: Document the declaration [COMPLETED]

**Goal**: `repo-level-declarations.md` carries the new key's schema, its default, its
fail-open-on-absence table, and its reader, in the shape its existing sections use — plus the
sibling-key index the research report's Context Extension Recommendation asks for.

**Tasks**:

- [x] Add a section to
      `agent-system/extensions/core/context/standards/repo-level-declarations.md` for the new key,
      following the `## The integration_branch Declaration` section's own shape: a fenced JSON
      example, a sentence naming what the key means, a **Live** sentence naming the reader function
      and library from Phase 1, and the key's own fail-open-on-absence table with one row per
      absence/malformation case Phase 1's suite pins. *(completed: `## The slice_plan_dir
      Declaration` section)*
- [x] State the default (D2) in that section as a documented guarantee, not an implementation
      detail, and state that the default is deliberately outside `specs/` — naming the reason
      (`specs/` is a supported wholly- or partly-gitignored posture, and `specs/.orchestration/` is
      always ignored) so a future reader does not "simplify" it back under `specs/`. *(completed)*
- [x] Update the `## Overview` paragraph's enumeration of the declaration schemas this document
      records, so the new key appears there alongside `derived_artifact_probes`,
      `coupled_generated_surfaces`, `verification_scope`, `integration_branch` and
      `worktree_isolation`. *(completed)*
- [x] Add a short top-of-file index listing every declared sibling key and its one-line purpose
      (the research report's Context Extension Recommendation), so a future record touching
      `.claude-extensions.json` can check for a name collision by reading one list. *(completed:
      `### Sibling-Key Index` table, verified to enumerate all six `## The ...` /
      `## ... Entry Schema` headings)*
- [x] Verify no task-number reference and no record-versioning language entered the file; in
      particular describe the new key on its own merits, never as superseding or extending an
      earlier draft. *(completed: grep of added lines against both prohibition pattern sets
      returns zero hits)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that `standards/repo-level-declarations.md` is an indexed
`context/**` file whose `line_count` entry in `agent-system/extensions/core/index-entries.json`
reads `517` at the starting commit, matching the file's live `wc -l` — both measured at plan time.
Editing the file moves that derived quantity, which is why `index-entries.json` is declared in this
phase's `Files to modify` even though this phase does not regenerate it. Confirm at implementation
time by re-reading both the live `wc -l` and the indexed `line_count` before editing; if they
already disagree at that point, the drift is pre-existing and must be reported rather than silently
absorbed into this phase's own regeneration.

**Tier Justification**: `local` is the cheapest tier that covers a single prose file plus its
derived index entry; the specific covering check is
`bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/standards/repo-level-declarations.md agent-system/extensions/core/index-entries.json`,
whose selector resolves this phase's whole `Files to modify` set (measured once over the set at plan
time) to `test-batch-admission-lib.sh`, `test-context-reachability.sh`, `test-deploy-orphans.sh`,
`test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`,
`test-manifest-scripts-sync.sh` and `test-roadmap-command-registration.sh`.

**Files to modify**:

- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - new declaration section, Overview enumeration, and the sibling-key index
- `agent-system/extensions/core/index-entries.json` - this file's `line_count` entry for `standards/repo-level-declarations.md` moves when the prose above is edited; declared here per plan-format.md's coupled-generated-surface obligation, with regeneration deliberately deferred to Phase 4 because the detecting check (`check-extension-docs.sh` Rule R) is NOT commit-blocking in this repository — no `.git/hooks/pre-commit` is installed, verified at plan time — and `deploy-headless.sh` auto-repairs it as a side effect of regeneration

**Verification**:

- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/standards/repo-level-declarations.md agent-system/extensions/core/index-entries.json`
  exits 0 and its narrowed pass reports zero failures.
- The new section's documented default and its fail-open table agree, case for case, with what
  Phase 1's suite actually pins — read both side by side rather than asserting agreement.
- The new sibling-key index lists every top-level key `repo-level-declarations.md` documents, with
  none missing: enumerate the file's own `## The ... Declaration` / `## The ... Entry Schema`
  headings and check the index against that enumeration.

---

### Phase 3: `/slice --plan` and the plan-as-proposal-source path [COMPLETED]

**Goal**: `commands/slice.md` carries the `--plan` surface, the no-flag path's plan-source branch,
the staleness refusal, the in-flight collision refusal, and the plan dir's own `not_landing`
self-exclusion — with the no-plan path byte-identical to today and `slice-series.sh` untouched.

**Tasks**:

- [x] Add argument parsing ahead of STEP 1 so `--plan` is recognized as a flag rather than
      swallowed as the free-text description the `argument-hint` frontmatter advertises. Record
      explicitly that `--plan` and a free-text description compose (the description still steers
      prompt 1 and still never answers prompt 2). *(completed)*
- [x] Resolve the plan directory once, at the head of the command, via Phase 1's reader from the
      already-`source`d `batch-admission-lib.sh`, and print the resolved directory on the STEP 1
      resolution block so the operator can see where a plan would be written or read from.
      *(completed: `plan_dir="$(batch_admission_slice_plan_dir .)"`, printed as `plan dir`)*
- [x] Add the plan lookup as a single named predicate (Decision D4): list `<plan_dir>/*.json`,
      select every document whose `work_ref.name` resolves to the current work ref by live
      `git rev-parse` comparison **and** whose `target.remote`/`target.branch` equal the resolved
      target. Specify all three outcomes: zero matches, exactly one match, more than one match
      (refused by name with every match listed, no write, no fallback to re-derivation).
      *(completed)*
- [x] Extend STEP 4 with the plan-source branch (record item (b)): with exactly one plan matched,
      the plan **is** the candidate document — do not re-derive from `roadmap_milestones`. Keep
      `check`, keep the proposal table, keep the "approve" question verbatim. With no plan matched,
      leave the existing milestone-derivation text untouched and unreferenced by the new branch, so
      the no-plan path is provably unchanged. *(completed: verified by diff read-through — every
      milestone-derivation line appears as unmodified context)*
- [x] Have the draft step declare `<plan_dir>/**` on the candidate document's existing
      `not_landing` array (Decision D3), on both the `--plan` and no-flag paths, and state in the
      command text why: a tracked plan file is otherwise a `path_unassigned` refusal against its
      own series, and a zero-hit `not_landing` glob is a reported no-op rather than a refusal.
      Exclude the plan dir from the defect-path reporting too, so it is never reported as work
      attributable to no task. *(completed)*
- [x] Add the `--plan` terminal step: on "approve", write the candidate document to
      `<plan_dir>/<series_id>.json` (allocating the `series_id` by the same work-ref-and-target
      derivation STEP 5 already uses, so the plan and the series it later becomes share one
      identity), creating the directory if absent, and **STOP**. State explicitly that this path
      writes no document under `specs/.orchestration/slices/`, calls neither `next` nor `build`,
      creates no refs, and prints no `/please push` line. Print instead the plan's path and the two
      lines the operator acts on next: commit/review the plan, or re-run `/slice --plan` after
      editing it. *(completed: STEP 4a)*
- [x] Specify the `--plan` re-run semantics (Decision D5): with a plan already matched, re-run
      `check` against *that* plan and render the current counts plus a moved block naming the paths
      now unassigned and any slice glob now matching zero difference paths. On a refusing `check`,
      print the refusal and the moved block and offer the existing adjust-bar / revise / approve /
      cancel loop — a refusing `check` is the reason the operator ran `--plan`, not a stop. On
      approve, write the corrected plan back to the same path. *(completed)*
- [x] Add the no-flag staleness refusal (record item (d)): with a plan matched whose `check` now
      refuses, print `check`'s own refusal verbatim and one line naming `/slice --plan` as the
      remedy, then **STOP**. Never fall back to milestone re-derivation — that would silently
      discard the operator's division, which is the defect this record exists to close.
      *(completed)*
- [x] Add the STEP 5 pre-write collision refusal (Decision D8): before writing the durable series
      document, check whether `specs/.orchestration/slices/<series_id>.json` already exists; if it
      does, refuse by name, print both the existing document's path and its slice states, direct
      the operator to STEP 6's `abandon`, and write nothing. Pure read-then-stop — no deletion
      logic in this command. *(completed)*
- [x] Add one documentation line (Decision D7) naming
      `bash .claude/scripts/slice-series.sh check <path>` as the sanctioned way to validate an
      operator-authored plan file directly, and one sentence recording that a plan whose slices are
      not one-per-milestone is admissible whenever `check` passes (record item (c)) while the
      default drafter stays milestone-derived. *(completed: `## Hand-authored and declared
      plans` section)*
- [x] Confirm the `allowed-tools` frontmatter already covers every new operation (`Write` for the
      plan file, `Read`/`Glob` for the lookup, `Bash(.claude/scripts/slice-series.sh:*)` for
      `check`) and widen it only if a genuine gap is found; record either outcome. *(completed: no
      gap found — `Write`, `Read`, `Glob`, and `Bash(.claude/scripts/slice-series.sh:*)` were
      already present; frontmatter unchanged)*
- [x] Verify no task-number reference and no record-versioning language entered the file — in
      particular, describe `--plan` as the command's plan stage, never as a revision of an earlier
      version of the command. *(completed: grep of added lines against both prohibition pattern
      sets returns zero hits)*

**Timing**: 1.75 hours

**Depends on**: 2

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that every change is confined to
`agent-system/extensions/core/commands/slice.md` and that `scripts/slice-series.sh` needs no edit
at all — the latter resting on the plan-time reading that `check` already accepts an arbitrary
document path, that `glob_empty` (exit 25) was narrowed to *slice* globs so a zero-hit
`not_landing` glob no longer refuses, and that `ss_load_document` already accepts an all-`proposed`
document. Confirm at implementation time by running `git diff --name-only` at phase close: it must
name `commands/slice.md` and nothing else under `agent-system/extensions/core/scripts/`. If any
step turns out to require a script change, STOP and report it rather than making one silently —
the "no new outward-facing capability" constraint and the static no-push assertion both rest on the
script being untouched.

**Tier Justification**: no suite maps `commands/slice.md` — `suite_selection_select` over this
phase's whole `Files to modify` set returns `__FULL_SWEEP__` and nothing else, measured at plan
time — so the covering check is plan-format.md's markdown sub-case (b) for a source-store,
non-`specs/**` markdown edit: `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>`
with `<repo_root>` the directory holding `.claude-extensions.json`, run together with the `local`
row's diff read-through.

**Files to modify**:

- `agent-system/extensions/core/commands/slice.md` - `--plan` argument parsing and terminal write-and-stop step, the content-matched plan lookup, STEP 4's plan-source branch, the plan dir's `not_landing` self-exclusion, the no-flag staleness refusal, the STEP 5 in-flight collision refusal, and the `check <path>` documentation line

**Verification**:

- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>` exits 0 with zero
  failures. Absolute, not baseline-relative: both gates were measured GREEN at the starting commit
  `925e97fff` at plan time (gate 3 doc-lint PASS plus STRICT_CORE_DEPLOY PASS, gate 4
  task-reference lint PASS, aggregate `PASS -- 3 check(s), 0 failure(s)`), so an absolute criterion
  is correct here per plan-format.md's escape hatch. `<repo_root>` must be the directory holding
  `.claude-extensions.json`, never the source store itself, which has no `.claude/` subdirectory.
- A diff read-through confirming the no-plan branch of STEP 4 is textually unchanged: the existing
  milestone-derivation paragraphs appear in the diff as context only, never as modified lines.
- `git diff --name-only` names no file under `agent-system/extensions/core/scripts/`, so the
  "`slice-series.sh` unchanged" claim is a mechanical fact rather than an assertion.
- Read the three plan-lookup outcomes, the two refusals, and the `--plan` terminal step against
  each other for internal consistency: every path either writes exactly one plan file or writes
  nothing, and no path reaches `next`, `build`, a ref, a push line, or a forge call.

---

### Phase 4: Redeploy, reconcile the derived index, and close the gate [COMPLETED]

**Goal**: the source-store changes are deployed, `index-entries.json`'s `line_count` drift from
Phase 2 is reconciled by regeneration, and the mechanically-checkable half of the record's
verify-by list is confirmed — with the operator-only half named rather than claimed.

**Tasks**:

- [x] Run the redeploy using the bounded-wait idiom: `timeout 540 bash <path>/deploy-headless.sh`
      with the Bash tool timeout set to 600000, per `context/patterns/external-process-wait.md`
      Rule 1. This regenerates the whole deployed tree and, as a side effect, auto-repairs
      `index-entries.json`'s `line_count` entry for `standards/repo-level-declarations.md`.
      *(completed: an interim deploy already ran during Phase 3 to satisfy that phase's own
      gate-3/4 criterion — see Phase 3's deviation note — and this phase's own formal redeploy ran
      again here, confirmatory, landing clean apart from an unrelated, load-correlated gate 24
      timeout in the deploy's internal full-battery check, out of this phase's declared scope)*
- [x] Confirm the reconciliation actually happened rather than assuming it: re-read the indexed
      `line_count` for `standards/repo-level-declarations.md` and the file's live `wc -l` and check
      they agree. If `deploy-headless.sh` did not repair it, repair it explicitly and report that
      the auto-repair assumption was wrong. *(completed: both read 568; the auto-repair fired as
      documented, during the Phase 3 interim deploy)*
- [x] Confirm the deployed `.claude/` copies of all three edited source-store files match their
      sources, so a later session reading the deployed tree sees this work. *(completed: `diff
      -q` on all three — batch-admission-lib.sh, repo-level-declarations.md, slice.md — plus the
      test file, all MATCH)*
- [x] Confirm `slice-series.sh`'s static no-push/no-forge assertion still passes by running
      `agent-system/extensions/core/scripts/tests/test-slice-series.sh`. This phase expects it to
      pass trivially — the script was never edited (Phase 3's own verification proves that
      mechanically) — so a failure here means something else moved and must be reported, not
      worked around. *(completed: 91 passed, 0 failed, including "static check: slice-series.sh
      contains no push/checkout/switch/merge/rebase/replay/gh/glab invocation")*
- [x] Record, in the implementation summary, which of the record's verify-by criteria were
      confirmed mechanically and which are operator-only. The operator-only ones require running
      `/slice`, which no agent may invoke (`rules/pr-prohibition.md`, and the command's own
      `## Agent Restrictions`): `--plan` on a branch with ready milestones leaving a plan and no
      series document or refs; a hand-edit surviving a second `--plan` and appearing in the no-flag
      table; the no-plan path behaving byte-identically; a plan made stale by a new commit refused
      by name; and an existing hand-authored nine-slice seed accepted unmodified. Name them as
      operator verification steps, with the exact invocation for each — never as criteria this
      dispatch met. *(completed: see the implementation summary's Verification section)*
- [x] Run the scoped touched-path check over this phase's own touched paths and record the full
      gate set as deferred to the orchestration close. *(completed:
      `verify-touched.sh --task-dir ... agent-system/extensions/core/index-entries.json` — 6
      suites selected, 6 passed, 0 failed, 0 owed; the complete gate set is deferred to the
      once-per-invocation batch close per this dispatch's Batch Gate Deferral directive)*

**Timing**: 0.75 hours

**Depends on**: 3

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that `deploy-headless.sh` auto-repairs
`index-entries.json`'s `line_count` for the file Phase 2 edited, and that it is the only derived
surface this plan moves. Confirm at implementation time by the explicit re-read task above, and by
checking `git status --short` after the redeploy for any derived file changed that this plan did not
declare — an undeclared one is a finding to report, not to absorb.

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; declared with plan-format.md's reserved slashless sentinel, which is inert against every real path and is read by the batch-admission `whole_tree_claim` dimension
- `agent-system/extensions/core/index-entries.json` - the `line_count` entry for `standards/repo-level-declarations.md` is reconciled here by regeneration, discharging the surface Phase 2 declared

**Verification**:

- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/index-entries.json` exits 0
  with zero failures, as this phase's own in-dispatch scoped obligation.
- `bash agent-system/extensions/core/scripts/tests/test-slice-series.sh` exits 0 with zero
  failures, with its static no-push/no-forge assertion among the passes. Absolute criterion: the
  script under test is unedited by this plan.
- The indexed `line_count` for `standards/repo-level-declarations.md` equals the file's live
  `wc -l`.
- The complete gate set is **deferred to the orchestration close** — the once-per-invocation batch
  gate stage (`context/contracts/batch-gate-stage.md`) — and is NOT independently invoked as this
  phase's own criterion. This phase records that deferral in its own verification notes, per
  plan-format.md's batch-aware deferral directive. A standalone, non-orchestrated run of this phase
  with no orchestration close to defer to would instead run `bash .claude/scripts/verify-deploy.sh`
  directly.

---

## Testing & Validation

Mechanically checkable by the implementer:

- [ ] `test-batch-admission-lib.sh` passes, including the new declared / default / malformed /
      normalization cases (Phase 1).
- [ ] `verify-touched.sh` over each phase's declared paths exits 0 (Phases 1, 2, 4).
- [ ] `verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>` exits 0 (Phase 3) — absolute,
      measured green at `925e97fff`.
- [ ] `test-slice-series.sh` passes, static no-push/no-forge assertion included (Phase 4).
- [ ] `git diff --name-only` names no file under `agent-system/extensions/core/scripts/` after
      Phase 3, proving `slice-series.sh` is unchanged.
- [ ] `index-entries.json`'s `line_count` for `standards/repo-level-declarations.md` matches the
      file's live line count after the redeploy.
- [ ] No task-number reference and no record-versioning language in any file landing under
      `agent-system/**`.

Operator-only — these require running `/slice`, which no agent may invoke:

- [ ] `/slice --plan` on a branch with ready milestones leaves a plan file and **no** series
      document and **no** slice refs.
- [ ] A hand-edit to that plan (regrouping two slices) survives a second `/slice --plan` and
      appears in the no-flag proposal table.
- [ ] `/slice` with no plan present behaves byte-identically to before.
- [ ] A plan made stale by a new commit is refused by name on the no-flag path, naming
      `/slice --plan`.
- [ ] An existing hand-authored nine-slice seed is accepted as a plan unmodified once its directory
      is declared.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh` — one new sibling-key reader.
- `agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh` — new cases pinning it.
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — the new key's
  schema section, the updated Overview enumeration, and the sibling-key index.
- `agent-system/extensions/core/commands/slice.md` — the `--plan` surface, the plan lookup, STEP 4's
  plan-source branch, two named refusals, the `not_landing` self-exclusion, and the `check <path>`
  documentation line.
- `agent-system/extensions/core/index-entries.json` — reconciled `line_count`.
- The regenerated `.claude/` deploy tree.
- `specs/723_slice_plan_flag_durable_division/summaries/01_*-summary.md` — the implementation
  summary, carrying the operator-verification list from Phase 4.

## Rollback/Contingency

Each phase commits independently under `per-substep` mode, so reverting one phase is an ordinary
`git revert` of its own commits — no snapshot is needed for that, and none should be taken as a
routine precaution.

If a genuine rollback of uncommitted work becomes necessary mid-phase, follow
`context/contracts/recovery.md`'s rollback rung for the exact invocation shape, including its
out-of-scope override flag; for an ordinary defensive checkpoint before a risky edit, use
`git-snapshot.sh --no-revert`, which is durable without reverting the working tree.

Three phase-specific contingencies:

- **Phase 3 needs a `slice-series.sh` change.** Stop and report rather than editing the script.
  The "no new outward-facing capability" constraint and the static no-push assertion both rest on
  the script being untouched, so a script change is a scope decision for the record's owner, not an
  implementation detail.
- **The redeploy does not reconcile `index-entries.json`.** Repair the entry explicitly and report
  that `deploy-headless.sh`'s auto-repair did not fire; the declaration in Phase 2 stands either
  way.
- **The whole record must be abandoned after Phase 2.** Phases 1 and 2 are independently coherent —
  a documented, tested, unused declaration reader that every consumer fails open on. Reverting them
  is optional, not required: nothing reads the key until Phase 3 lands.
