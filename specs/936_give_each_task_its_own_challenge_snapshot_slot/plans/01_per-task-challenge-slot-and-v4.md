# Implementation Plan: Task #936

- **Task**: 936 - Give each task its own challenge snapshot slot, and decide what V4 asserts for a regenerated path
- **Status**: [IMPLEMENTING]
- **Effort**: 7.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/936_give_each_task_its_own_challenge_snapshot_slot/reports/01_per-task-challenge-slot-and-v4.md
- **Artifacts**: plans/01_per-task-challenge-slot-and-v4.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

Two independent causes make `task-landing-verify.sh`'s V4 check refuse tasks whose work is
complete and verified: a shared repo-root `Challenge.lean` that each later snapshot wholesale
replaces, and a line-granularity exemption predicate that degenerates on a single-line generated
artifact (and, measured here, dies outright on a line over 128 KiB). This plan fixes the writer so
every task gets its own `Challenge{N}` slot, repairs V4's exemption with two independently verified
dispositions plus an unconditional argv-length correctness fix, and then lands the documentation,
the redeploy, and the one repo-level declaration the consumer repository needs so both
already-refused tasks pass with no grant.

### Research Integration

The report's six recommendations map onto this plan directly. R1 (flat `Challenge{N}`, defaulted
after argument parsing) and R2 (widen `--check`'s resolution exclusion to every manifest-recorded
challenge slot) land together in Phase 2 — R2 is a blocking prerequisite measured to convert one
refusal into four exit-71 failures if omitted. R3 (verified pinned anchor), R4 (declared
generator-owned path plus structural leaf-pointer survival), and R5 (the argv-length repair) all
land in Phase 1, in the one function and one decision block they share. R6's fixtures land beside
each. The report's single most load-bearing calibration — that the structural rule must be leaf
*pointer* presence, not leaf *value* equality, because the live regeneration moved exactly one
value (`/identity`) while dropping zero of 11,866 pointers — is carried into Phase 1's task list
verbatim.

The report deliberately left one choice to the plan: reuse `coupled_generated_surfaces` or mint a
new sibling key. This plan picks the new key (see Decisions, D-P1).

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, so no roadmap consultation
was performed and no roadmap item is claimed.

## Premise Re-Validation (Carried-Figure Check)

The dispatch flagged the whole `## Description` as a carried-figure line. Every figure in it was
checked against the research report and against live state on 2026-12-29, and the result is stated
explicitly below even where it only confirms the description unchanged.

| Carried claim | Live check | Result |
|---|---|---|
| Shared repo-root `Challenge.lean`, attributed `task {N}: snapshot lean challenge statements` subject | `lean-challenge-snapshot.sh:129` (`CHALLENGE_MODULE="Challenge"`), `:1148` (`CHALLENGE_REL_PATH="${CHALLENGE_MODULE}.lean"`), `:1157` (subject) | **Confirmed unchanged** |
| V4 exempts only when every net-added line survives verbatim | `task-landing-verify.sh:421-442` (`v4_path_intact`, `grep -qxF`) | **Confirmed unchanged** |
| Two consumer tasks refused today, one on `Challenge.lean` alone and one on `Challenge.lean` + the certificate | `task-landing-verify.sh {163,166} --check` re-run in `/home/benjamin/Projects/Sapience/lean-agents` | **Confirmed still live.** 163 refuses on `Challenge.lean` + `LeanAgentsBook/Execution/book.cert.json`; 166 on `Challenge.lean` alone |
| The refusal withholds the completion status write (exit 12) | Both runs printed `LANDING-REFUSED task N [V4 blob equality]` | **Confirmed** |
| Certificate is a single line of JSON | `git show HEAD:LeanAgentsBook/Execution/book.cert.json \| wc -lc` -> `1  789386` | **Confirmed**, byte-for-byte as the report measured |
| Commit `b058cdc8`, a library-wide recertification | `git show --name-only --format= b058cdc8 \| wc -l` -> 17, all `LeanAgentsBook/*/book.cert.json` | **Confirmed** |
| Witnessed counts unchanged at 88 and 5 | The report's measurement; not independently re-run this round (it is the certificate's own content, not a premise any phase acts on) | **Carried from the report, not re-measured** |
| Argv-length defect (the report's third finding, unnamed in the description) | Task 163's re-run emitted `/run/current-system/sw/bin/grep: Argument list too long` from `task-landing-verify.sh` line 439 | **Confirmed, and now directly witnessed in the refusal output** |

**One premise figure moved, and it does not change the plan.** The consumer repository's tip
advanced from the report's `7be4b6d6` to `605be422`, and its manifest count from 14 to 12. Both
refusals survive the move unchanged, with the same named offender commits, so every phase below
stands. The plan does not hard-code either figure.

## Goals & Non-Goals

**Goals**:

- No task's snapshot can change an earlier task's landing verdict, because no two tasks write the
  same challenge path.
- V4 keeps detecting real loss of a task's work, while no longer refusing a path whose content a
  later commit legitimately regenerated or whose pinned anchor still verifies.
- Neither new V4 disposition is a grant and neither is keyed on a path name: each is a predicate
  recomputed at verification time from a repository's own declarations or a task's own recorded
  pin.
- `v4_path_intact` stops reporting "not intact" for a reason unrelated to content.
- After a redeploy and one repo-level declaration, consumer tasks 163 and 166 pass
  `task-landing-verify.sh --check` with no `task_status_write` grant.
- Fixtures reproduce each of the two refusals and pass after the change, with negative twins that
  still refuse.

**Non-Goals**:

- Repairing `--compare`'s Preflight 3 for manifests already recorded with
  `challenge_module: "Challenge"`. A writer change cannot retroactively rewrite a recorded
  manifest, and leaving those as-is is no worse than today.
- Asserting that a regenerated artifact is *correct*. V4 asks whether a task's work is represented
  on the branch; a wrong regeneration is a different gate's question.
- Migrating existing root-level `Challenge.lean` content into per-task slots, or deleting it.
- Any `git push`, PR, or remote operation in either repository.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Landing R1 without R2 turns one refusal into four exit-71 `--check` failures (measured: bare names `lifts`, `onto`, `starts`, `stepLifts` each appear in 3-4 tasks' `theorem_names`) | H | H | Both land in Phase 2, in that order, with the co-resident-slots fixture as the guard; the phase is not green until that fixture passes |
| A redeploy alone leaves 163 still refusing on the certificate, because the consumer repo declares no generator-owned paths | H | H | Phase 3 treats the one added `.claude-extensions.json` key as part of delivery, and its acceptance criterion names both tasks, not one |
| Pointer-presence is a weak assertion for a generated artifact: a regeneration preserving every pointer while flipping every ruling would be forgiven | M | M | Stated, not papered over. The declaration requirement bounds the blast radius to paths a repository has explicitly said a generator owns; the negative fixture asserts an undeclared path still refuses |
| A new sibling key is a schema surface nothing validates yet | M | M | Phase 3 registers it in `repo-level-declarations.md`'s Sibling-Key Index (the name-collision check surface) and Phase 1 ships a fail-open reader, so every absence condition resolves to today's behaviour |
| `line_count` drift blocks the commit (`INDEX_TRUTH_GATE_MODE` defaults to `hard`) once a context file's length changes | M | H | Phase 3 holds both markdown edits AND both `index-entries.json` regenerations, so the coupled surface moves and is regenerated in one phase |
| The idempotence no-op masks the true blast radius: six further snapshot-taking tasks pass only because a proof already exists at their end commit | L | H | Noted for the record; the fix is correct for them too, and no phase depends on their current green status |
| Pin discovery scanning the task's own directory could match an unrelated JSON object | L | L | The predicate requires all three of `commit`, `content_sha256`, and a key whose string value equals the diverged path, in one object — and then recomputes the hash |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |

Phases within the same wave can execute in parallel. Phases 1 and 2 touch strictly disjoint file
territory (core's verifier and its suite versus lean's writer and its suite), which is why they
share a wave rather than being serialized.

---

### Phase 1: V4 dispositions and the argv repair [COMPLETED]

**Goal**: V4 stops refusing a diverged path whose task-local pin still verifies or whose
regeneration a repository has declared and whose structure survived, without losing its ability to
detect real loss — and stops dying on a long line.

**Tasks**:

- [x] Replace `v4_path_intact`'s `grep -qxF -- "$added"` (task-landing-verify.sh:439) with a form
      that never passes blob content as an argv element — feed the needle on stdin
      (`grep -qxF -f -`) or do the whole containment check in one `python3 -I` pass over both
      blobs. This is R5 and it lands regardless of the two dispositions below. *(completed: one `grep -qxFvf` pass over two files; no blob content in argv)*
- [x] Add a `v4_pinned_anchor <path>` predicate (R3, Part 1 — the `Challenge.lean` direction): scan
      JSON files under the task's own `specs/{NNN}_{SLUG}/` for an object carrying all three of
      `commit`, `content_sha256`, and a key whose string value equals the diverged path; for each
      match, recompute `git show <pin.commit>:<path> | sha256sum` and require it to equal the
      recorded `content_sha256`. Name no file and no module: the predicate reads task-local JSON
      and takes the path from it. *(completed)*
- [x] Add a `v4_generator_owned <path>` predicate (R4, Part 2 — the certificate direction, a
      distinct body of work from the pinned-anchor predicate above, not a variant of it): read a
      new top-level `generator_owned_paths` key from the repository's `.claude-extensions.json`
      under the same guarded-source/fail-open pattern `specs-ignore-lib.sh` already uses at
      `task-landing-verify.sh:175-180`, and match the diverged path against its globs. Every
      absence condition (no file, no `jq`, key absent, empty array) resolves to "not declared",
      which forgives nothing. *(completed: inline fail-open reader of `generator_owned_paths`)*
- [x] Add a `v4_structure_survived <path>` predicate: parse the path as JSON at both `$end_commit`
      and `$tip` under `python3 -I`, and require every structural leaf *pointer* present in the
      task's version to still be present at the tip. **Leaf-pointer presence, never leaf-value
      equality** — the live regeneration moved exactly one value (`/identity`, the certificate's
      own self-digest) while dropping zero of 11,866 pointers, so a value-equality rule would still
      refuse. A path that does not parse as JSON at both ends fails this predicate. *(completed: leaf-pointer presence under `python3 -I`)*
- [x] Wire the three predicates into the V4 decision block (`task-landing-verify.sh:443-464`) in
      this precedence: existing line-survival exemption, then `v4_pinned_anchor`, then
      (`v4_generator_owned` AND `v4_structure_survived`). Record the applying disposition in the
      proof's `v4` field as `pinned_anchor` or `generated_path`, alongside the existing
      `blob_equality` and `exemption` values, and extend the V4 contract prose at
      `task-landing-verify.sh:58-68` to describe both new dispositions. *(completed: per-path dispositions plus a `path_dispositions` proof field)*
- [x] Add the pinned-anchor fixtures to `test-task-landing-verify.sh` (R6): a task commits a file
      and records a `{commit, <path>, content_sha256}` manifest under its own `specs/` dir, a later
      commit replaces the file wholesale -> passes with `jq -r '.v4.disposition'` equal to
      `pinned_anchor`; a negative twin whose recorded hash is wrong -> still refuses 12. *(completed: positive plus wrong-digest negative twin)*
- [x] Add the regenerated-artifact fixtures: a single-line JSON file whose one line exceeds 131,072
      bytes, diverged by a later commit touching only declared `generator_owned_paths`, every leaf
      pointer preserved -> passes with disposition `generated_path`; twin (i) with the declaration
      absent -> refuses 12; twin (ii) with one leaf pointer dropped -> refuses 12. *(completed: positive plus both negative twins, plus a dedicated argv-repair regression case)*
- [x] Leave the existing `core: hand edit` over `src/a.txt` negative case byte-for-byte unchanged
      as the detection regression guard, and assert in the phase close that it still refuses 12. *(completed: byte-for-byte unchanged and still refusing 12)*

**Timing**: 3.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/task-landing-verify.sh agent-system/extensions/core/scripts/tests/test-task-landing-verify.sh agent-system/extensions/core/scripts/lib/landing-pin-lib.sh` is the covering check — measured at plan time, `suite_selection_select` resolves that exact set to `test-task-landing-verify.sh`, `test-postflight-landing-gate.sh`, `test-update-task-status.sh` and `test-orchestrate-cycle-postflight.sh` (the enumerated landing-proof consumers the new `v4.disposition` values are visible to) plus a `__FULL_SWEEP__` member attributable solely to the contingency path `lib/landing-pin-lib.sh`, which does not exist yet and so resolves to no class.

**Scope Hypothesis**: Two figures this phase asserts are hypotheses to confirm at HEAD, not facts.
(1) The per-argv limit is 131,072 bytes on this machine — the long-line fixture must confirm the
threshold it is built around rather than inheriting it from this line. (2)
`challenge/manifest.json` is the only producer of a `{commit, path, content_sha256}` triple today
— re-grep for the triple before relying on the scan being effectively single-source.
**Contingency path**: if the pin reader is worth extracting rather than keeping inline in the
verifier, it lands at `agent-system/extensions/core/scripts/lib/landing-pin-lib.sh`; that path is
declared below even though it may never materialize. The inline form is the default — a single
consumer does not justify a new library, and `coupled-surface-lib.sh` was deliberately not
extended (see D-P1 and D-P2).

**Files to modify**:

- `agent-system/extensions/core/scripts/task-landing-verify.sh` - the argv repair at `:439`, three
  new predicates, the V4 decision block at `:443-464`, the contract prose at `:58-68`
- `agent-system/extensions/core/scripts/tests/test-task-landing-verify.sh` - pinned-anchor and
  regenerated-artifact fixtures with their negative twins
- `agent-system/extensions/core/scripts/lib/landing-pin-lib.sh` - contingency only; created only if
  the pin reader is extracted from the verifier

**Verification**:

- `bash .claude/scripts/verify-touched.sh <this phase's declared path set>` runs its resolved
  battery. **Phrased baseline-relative, because the resolved set is not green at the starting
  commit**: measured at `c99a148dd` via `run-all.sh --quiet --jobs auto --only <the resolved
  suites>`, the result was **7 passed, 2 failed** across the nine suites measured —
  `test-update-task-status.sh` and `test-orchestrate-cycle-postflight.sh` both FAIL, and
  `test-update-task-status.sh`'s own output names the cause as the real `specs/` tree changing
  under it mid-suite (a concurrent-writer artifact of this multi-agent session, not a defect in
  either suite). This phase is green when `test-task-landing-verify.sh` and
  `test-postflight-landing-gate.sh` pass outright and the other two are **no worse than that
  measured baseline**. Re-measure the baseline at HEAD rather than inheriting this line if the
  tree has moved.
- `jq -r '.v4.disposition'` reads `pinned_anchor` on the positive pinned fixture and
  `generated_path` on the positive regenerated fixture.
- Both negative twins and the untouched `core: hand edit` case still refuse with exit 12.
- **Deferred by name**: verify-deploy.sh **Gate 5** (manifest-driven category parity +
  content-hash equality) necessarily FAILS for this phase's edited scripts until the deployed tree
  is regenerated. It is deferred to **Phase 3**, which declares `__WHOLE_TREE__`. Do not assert a
  clean Gate 5 pass here.

---

### Phase 2: Per-task `Challenge{N}` slot and the `--check` resolution exclusion [COMPLETED]

**Goal**: Each task writes its challenge statements to its own slot, and co-resident sibling slots
do not make any task's `--check` ambiguous.

**Tasks**:

- [x] Widen `do_check`'s working-tree resolution exclusion (`lean-challenge-snapshot.sh:438-446`)
      **before** changing the default, so sibling slots are excluded from identifier resolution the
      moment they can exist. Drive the exclusion from the same source the slots are: every
      `challenge_path` recorded by any manifest under `specs/*/challenge/manifest.json` and
      `specs/archive/*/challenge/manifest.json`, unioned with the task's own `challenge_abs`. Keep
      the existing `LEAN_TASK_DIR_PATH_RE` exclusion unchanged. Do not fall back to a root-level
      `Challenge[0-9]+\.lean` pattern — that re-hardcodes the naming scheme in a second place. *(completed: driven by every manifest-recorded `challenge_path`, the task's own seeded first)*
- [x] Change `CHALLENGE_MODULE="Challenge"` (`:129`) to `CHALLENGE_MODULE=""`, and add, immediately
      after `TASK_NUMBER` is validated at `:165-166`,
      `[ -n "$CHALLENGE_MODULE" ] || CHALLENGE_MODULE="Challenge${TASK_NUMBER}"`. An explicit
      `--challenge-module` continues to win. This is a separate body of work from the exclusion
      task above and is ordered after it within this phase. *(completed)*
- [x] Confirm by reading, not by assumption, that the four path-derivation sites need no change
      under a flat single-component name: `CHALLENGE_REL_PATH="${CHALLENGE_MODULE}.lean"` (`:1148`),
      the `--compile` scratch path (`:984`), `lean-comparator-run.sh:305`'s `lakefile_declares_lib`
      grep, and `lean-comparator-run.sh:382`'s synthesised `[[lean_lib]] name = "$CHALLENGE_MODULE"`.
      Record the conclusion for each. *(completed: all four confirmed to need no change — see the phase-2 progress file's objective-3 note for the per-site conclusion)*
- [x] Add a fixture asserting two different task numbers produce two different slots and that
      neither snapshot commit changes the other's file. *(completed: cases S1a/S1b/S1c)*
- [x] Add a fixture asserting two co-resident slots sharing a bare `theorem_names` entry do **not**
      trip the exit-71 "resolves to more than one declaration" check — this is the guard for the
      blocking-prerequisite risk above, and the phase is not green without it. *(completed: case S2a, with S2b proving the exclusion is load-bearing)*
- [x] Change `test-lean-challenge-snapshot.sh` cases **M1** (`:617`) and **M3** (`:650`) to read
      `challenge_path` from the manifest instead of hard-coding
      `git show "${sha}:Challenge.lean"` — a better test regardless, since it asserts the manifest
      is self-describing. *(completed: both read `challenge_path` from the manifest)*

**Timing**: 2.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh` is the covering check — measured at plan time, `suite_selection_select` resolves that exact set to precisely three suites and no `__FULL_SWEEP__` member: `test-lean-challenge-snapshot.sh` plus the two enumerated readers a changed default module name is visible to (`test-lean-challenge-observe.sh`, whose call site passes no `--challenge-module`, and `test-lean-plan-compliance-check.sh`).

**Scope Hypothesis**: This phase asserts that **zero** of the four path-derivation sites need
editing under a flat `Challenge{N}` — a hypothesis the third task list item above exists to
confirm by reading each site, not an established fact. It also asserts the bare-name collision set
(`lifts`, `onto`, `starts`, `stepLifts` across tasks 163/167/168/169) that motivates the
co-residency fixture; the consumer repo's manifest count was **14 in the report and 12 when
re-measured on 2026-12-29**, so re-derive the collision set at HEAD before building the fixture
around any specific name. Deliberately **excluded** from this phase: migrating or deleting the
existing root-level `Challenge.lean`, repairing `--compare` Preflight 3 for manifests already
recorded with `challenge_module: "Challenge"`, and every documentation and registration surface
(all of which Phase 3 owns) — no task above requires any of them.

**Files to modify**:

- `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` - the module default at
  `:129`/`:165-166` and the `--check` resolution exclusion at `:438-446`
- `agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh` - M1/M3
  manifest-driven rewrite, the distinct-slots fixture, the co-residency fixture

**Verification**:

- `bash .claude/scripts/verify-touched.sh <this phase's declared path set>` runs its resolved
  battery. Measured baseline at `c99a148dd`: all three resolved suites
  (`test-lean-challenge-snapshot.sh`, `test-lean-challenge-observe.sh`,
  `test-lean-plan-compliance-check.sh`) **passed**, so this phase's criterion is an outright clean
  pass of the resolved set, not a baseline-relative one.
- The co-residency fixture passes: two slots sharing a bare name do not produce exit 71.
- The distinct-slots fixture passes: neither task's snapshot commit touches the other's file.
- **Deferred by name**: verify-deploy.sh **Gate 5** (manifest-driven category parity +
  content-hash equality), for the same reason as Phase 1, deferred to **Phase 3**.

---

### Phase 3: Declarations, documentation, redeploy, and the acceptance measurement [COMPLETED]

**Goal**: The new declaration key and the per-task slot are documented where a future reader finds
them, both deployed trees agree with the source store again, and both already-refused consumer
tasks pass `task-landing-verify.sh --check` with no `task_status_write` grant.

**Tasks**:

- [x] Document the new key in `repo-level-declarations.md`: its own section (entry schema, the
      fail-open reader, and the explicit statement that this key — unlike
      `coupled_generated_surfaces` — is read by a landing-verification consumer and can decide a
      verdict), plus a `generator_owned_paths` row in the Sibling-Key Index table at `:26-41`. *(completed: own section, Sibling-Key Index row, and the Overview enumeration)*
- [x] Update `challenge-snapshot.md`'s "Where the Challenge Is Stored" section and its "Manifest
      Schema" section (~`:357`, which records `"challenge_module": "Challenge"` /
      `"challenge_path": "Challenge.lean"`) to the per-task slot, and state in the design record
      that manifests written before the change keep the old values and keep resolving. *(completed: both sections, plus the standing resolution of pre-slot manifests)*
- [x] Review `repo-level-declarations.md`'s registration descriptions against its new content and
      reach a stated conclusion about each. Measured at plan time: its `index-entries.json`
      `summary` (core `index-entries.json:4318`) enumerates every key the document records, so it
      needs the new key added; `grep -n "repo-level-declarations" agent-system/extensions/core/README.md`
      returns **no row**, so there is no README row to update — record that finding rather than
      assuming a row exists. *(completed: index summary extended; core README confirmed to carry no row — see the phase-3 progress file's objective-3 note)*
- [x] Review `challenge-snapshot.md`'s registration descriptions against its rewritten content and
      reach a stated conclusion about each rather than assuming either is stable: its
      `index-entries.json` `summary` (lean `index-entries.json:941` — currently "...dotted
      declaration names, manifest schema, exit-code vocabulary, advisory-only gate decision", which
      now understates a changed manifest schema), and the lean extension's `README.md` row at
      `:141`, whose own enumeration ("registration rationale, re-plan behaviour, the `project_root`
      single-repo limitation, and the declined `--check` promotion ruling") names neither storage
      nor manifest schema — so state whether it is still accurate rather than editing it reflexively. *(completed: index summary rewritten; lean README:141 reviewed and found still accurate, so left unedited)*
- [x] Run `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only
      agent-system/extensions/core/context/standards/repo-level-declarations.md,agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md`
      to bring both declared `line_count` values back into agreement with the edited files, then
      confirm with `generate-context-line-counts.sh --check`. *(completed: 2 changed, then --check PASSED with 657/657 exact)*
- [x] Redeploy this repository's own `.claude/` tree so Gate 5, deferred by both earlier phases, has
      a tree to pass against. *(completed: RESULT=landed_verify_clean, verify-deploy PASS 43/0 — Gate 5 discharged)*
- [x] Redeploy the consumer repository `/home/benjamin/Projects/Sapience/lean-agents`, bringing both
      edited scripts into its `.claude/scripts/`. Confirm first — by reading, not assuming — that
      its deployed copies were byte-identical to the source store before the redeploy, which the
      report measured and which makes a plain redeploy sufficient for the script half. *(completed: byte-identical confirmed before and after; the run's landed_verify_red is a pre-existing unrelated task-reference-lint failure in that repository's own content)*
- [x] Add the `generator_owned_paths` key to
      `/home/benjamin/Projects/Sapience/lean-agents/.claude-extensions.json`, declaring the
      certificate glob (`LeanAgentsBook/*/book.cert.json`, the exact shape commit `b058cdc8`'s 17
      paths all match). **Confirm the file exists and carries no such key before editing** — it did
      at plan time, with `coupled_generated_surfaces`, `derived_artifact_probes`, and
      `uncommittable_paths` all absent; if a key is already present, extend it rather than replacing
      it. This is a declaration of fact about that repository, sited at the project root outside
      `.claude/**`, and is the mechanism `repo-level-declarations.md`'s "Why
      `.claude-extensions.json` Survives a Hand-Authored Sibling Key" section documents. *(completed: key confirmed absent, then added as `["LeanAgentsBook/*/book.cert.json"]`; glob re-derived from b058cdc8's 17 paths)*
- [x] Run `bash .claude/scripts/task-landing-verify.sh 166 --session <sid> --check` in the consumer
      repository and confirm it passes with disposition `pinned_anchor`, no grant. *(completed: exit 0, disposition pinned_anchor, no grant)*
- [x] Run `bash .claude/scripts/task-landing-verify.sh 163 --session <sid> --check` in the consumer
      repository and confirm it passes on **both** of its diverged paths — `Challenge.lean` via
      `pinned_anchor` and the certificate via `generated_path` — no grant. If 163 still refuses, the
      declaration glob or the structural predicate is wrong; do not reach for a grant. *(completed: exit 0, pinned_anchor on Challenge.lean and generated_path on the certificate, no grant)*
- [x] Record in the task's issue log whether the consumer repository's commit of the
      `.claude-extensions.json` key is in scope for this task's own commits or belongs to that
      repository's own operator — it is a different git repository, so this task's scoped staging
      must not attempt to stage it (see `context/standards/git-staging-scope.md`'s
      different-repository containment nuance). *(completed: the file is gitignored and untracked there, so there is no commit in either repository and this task's scoped staging has nothing to attempt)*

**Timing**: 1.5 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Scope Hypothesis**: Three figures this phase asserts are hypotheses to confirm at HEAD. (1) The
consumer repository's deployed copies of both edited scripts were byte-identical to the source
store before this task began — re-check before concluding a plain redeploy suffices. (2)
`LeanAgentsBook/*/book.cert.json` is the glob that covers all 17 paths commit `b058cdc8` touched —
re-derive from `git show --name-only --format= b058cdc8` rather than trusting this line. (3) The
consumer's `.claude-extensions.json` carries no `generator_owned_paths`, `coupled_generated_surfaces`,
`derived_artifact_probes`, or `uncommittable_paths` key — re-read before editing, since a key added
by another hand since plan time must be extended, not replaced. The two `line_count` values the
regeneration step corrects were **1259** (`repo-level-declarations.md`) and **463**
(`challenge-snapshot.md`) at the starting commit; both change with the edits, which is why the
regeneration is scheduled here rather than deferred.

**Files to modify**:

- `__WHOLE_TREE__` - both redeploys regenerate an entire deployed `.claude/` tree
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - the
  `generator_owned_paths` section and its Sibling-Key Index row
- `agent-system/extensions/core/index-entries.json` - the `repo-level-declarations.md` entry's
  `summary` (new key) and `line_count` (regenerated)
- `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` - storage and
  manifest-schema sections
- `agent-system/extensions/lean/index-entries.json` - the `challenge-snapshot.md` entry's `summary`
  and `line_count`
- `agent-system/extensions/lean/README.md` - the design-record row at `:141`, if the review above
  concludes it is now inaccurate
- `/home/benjamin/Projects/Sapience/lean-agents/.claude-extensions.json` - the
  `generator_owned_paths` declaration (a different repository; not staged by this task)

**Verification**:

- Under `/orchestrate`, this phase's own in-dispatch obligation is the **scoped touched-path
  check** — `bash .claude/scripts/verify-touched.sh` over the union of every path the three phases
  touched — **plus an explicit deferral of the complete gate set to the orchestration close**. Do
  not invoke an independent full battery as this phase's own criterion.
- verify-deploy.sh **Gate 5**, deferred by name from Phases 1 and 2, is discharged here: after both
  redeploys the deployed copies of `task-landing-verify.sh` and `lean-challenge-snapshot.sh` are
  byte-identical to the source store again.
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` exits 0 with
  no drift for either edited entry.
- Consumer task **166** passes `--check`, disposition `pinned_anchor`, exit 0, no grant.
- Consumer task **163** passes `--check` on both paths, dispositions `pinned_anchor` and
  `generated_path`, exit 0, no grant.
- No `task_status_write` grant was minted or spent at any point in this phase.

---

## Testing & Validation

- [x] Pinned-anchor positive fixture passes with `.v4.disposition == "pinned_anchor"`. *(verified)*
- [x] Pinned-anchor negative twin (wrong recorded hash) refuses with exit 12. *(verified)*
- [x] Regenerated-artifact positive fixture (one line > 131,072 bytes, declared glob, every leaf
      pointer preserved) passes with `.v4.disposition == "generated_path"`. *(verified: the fixture measures the per-argv limit against its own 200,039-byte line rather than inheriting the figure)*
- [x] Regenerated-artifact negative twin (declaration absent) refuses with exit 12. *(verified)*
- [x] Regenerated-artifact negative twin (one leaf pointer dropped) refuses with exit 12. *(verified)*
- [x] Existing `core: hand edit` over `src/a.txt` still refuses with exit 12, unchanged. *(verified: byte-for-byte unchanged)*
- [x] Two task numbers produce two distinct slots; neither snapshot commit changes the other's file. *(verified: cases S1a/S1b/S1c)*
- [x] Two co-resident slots sharing a bare `theorem_names` entry do not produce exit 71. *(verified: case S2a, with S2b confirming the exclusion is load-bearing)*
- [x] `test-lean-challenge-snapshot.sh` M1 and M3 pass reading `challenge_path` from the manifest. *(verified)*
- [x] `generate-context-line-counts.sh --check` exits 0 after both markdown edits. *(verified: 657/657 exact)*
- [x] Consumer tasks 163 and 166 both pass `--check` after redeploy and declaration, no grant. *(verified: both exit 0, with the predicted dispositions and no grant)*

## Artifacts & Outputs

- Modified: `task-landing-verify.sh` (argv repair, two dispositions, contract prose),
  `lean-challenge-snapshot.sh` (per-task slot, widened `--check` exclusion)
- Modified: both test suites, with six new fixtures and two rewritten cases
- Modified: `repo-level-declarations.md` (new key section + Sibling-Key Index row),
  `challenge-snapshot.md` (storage + manifest schema), both `index-entries.json` files, lean
  `README.md` if its row is found inaccurate
- New: a `generator_owned_paths` declaration in the consumer repository's `.claude-extensions.json`
- Regenerated: both deployed `.claude/` trees

## Decisions

- **D-P1. Mint a new `generator_owned_paths` sibling key rather than reusing
  `coupled_generated_surfaces`.** The research report left this choice explicitly open with a
  "marginally preferable" lean toward the new key; this plan takes it. `repo-level-declarations.md`
  states that `coupled_generated_surfaces` is read at plan-acceptance time by an advisory check
  with "no blocking behaviour"; adding a third consumer that can decide a landing verdict would
  contradict that key's own standard and would require amending it. A new key keeps the advisory
  contract intact at the cost of one Sibling-Key Index row and one section. The near-duplicate
  schema is the accepted price.
- **D-P2. The `generator_owned_paths` reader lives inline in `task-landing-verify.sh`, not in
  `coupled-surface-lib.sh` or a new library.** One consumer does not justify a library, and
  extending `coupled-surface-lib.sh` would widen Phase 1's suite selector onto
  `test-slice-gate-forecast.sh` — an unrelated suite — for no coverage gain. The contingency path
  for extraction is declared in Phase 1 in case the implementer finds the inline form unworkable.
- **D-P3. The structural predicate covers JSON only.** A declared path that does not parse as JSON
  at both the end commit and the tip fails `v4_structure_survived` and is refused. Widening to
  further structured formats is deferred until a real path needs it.
- **D-P4. Phases 1 and 2 share Wave 1.** Their file territories are disjoint and neither reads the
  other's output; there is no ordering edge between the verifier half and the writer half, so a
  boundary serializing them would be thematic only.
- **D-P5. Every documentation and registration surface lands in Phase 3, not in the phase whose
  code it describes.** Two reasons, one of them measured. First, the records describe the finished
  shape of both halves, and the `index-entries.json` `line_count` regeneration must observe the
  final markdown — so the coupled generated surface and its input move in one phase, as a
  commit-blocking check (`INDEX_TRUTH_GATE_MODE` defaults to `hard`) requires. Second, measured at
  plan time, adding a context `.md` to a phase's declared path set makes `suite_selection_select`
  return `__FULL_SWEEP__`, and adding an extension `README.md` pulls in 25 further suites; siting
  the docs in the phase that already declares `full` absorbs that at no extra cost, where siting
  them in Phases 1 and 2 would have forced a dishonest narrow tier or two redundant full gate runs.

## Rollback/Contingency

Every edit in Phases 1 and 2 is confined to the source store and is revertible by `git revert` of
the phase's own commit; no deployed tree is regenerated until Phase 3, so an abandoned run before
Phase 3 leaves both repositories' deployed `.claude/` trees exactly as they are today and changes
no verdict anywhere.

If Phase 3's acceptance measurement fails for task 163 after the declaration lands, the correct
response is to fix the glob or the structural predicate and re-run — **not** to mint a
`task_status_write` grant, which the task forbids by name. If it fails for task 166, the
pinned-anchor predicate is wrong, because that task's pin was measured to verify at both the
report's tip and the moved tip.

Before any intentional rollback that a guard would otherwise block, run
`bash .claude/scripts/git-snapshot.sh 936` first. For an ordinary defensive checkpoint before the
Phase 3 redeploys, use `bash .claude/scripts/git-snapshot.sh 936 --no-revert` instead, which is
durable without reverting the working tree.
