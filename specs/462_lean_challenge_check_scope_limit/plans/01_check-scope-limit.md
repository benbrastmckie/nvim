# Implementation Plan: Task #462

- **Task**: 462 - Give `lean-challenge-snapshot.sh` identifier resolution a scope limit so a research prototype parked under a numbered task directory cannot trigger a false ambiguity failure
- **Status**: [IMPLEMENTING]
- **Effort**: 4.75 hours
- **Dependencies**: None blocking. Both records named in the dispatch's "Dependencies and why" section (`lean4_plan_with_zero_lean_goals`, `snapshot_lean_challenge_at_plan_time`) are archived `[COMPLETED]`; their shared-file-territory serialization concern has already discharged itself.
- **Research Inputs**: specs/462_lean_challenge_check_scope_limit/reports/01_check_scope_limit.md
- **Artifacts**: plans/01_check-scope-limit.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting Commit**: d0b279f18

## Overview

Both identifier-resolution sites in `lean-challenge-snapshot.sh` enumerate every `.lean` file in
the target project and treat each as a candidate for a pinned name, so a compiled research
prototype parked under a numbered task directory collides with the landed library declaration and
forces an unconditional hard exit 71. The fix introduces one shared, exported, Python-compatible
exclusion pattern matching the numbered-task-directory shape, consumed by both enumeration sites,
applied to the candidate FILE LIST before any ambiguity logic runs — so the ambiguity check itself,
and its genuine-ambiguity hard-failure behaviour, stay byte-for-byte unmodified while their input
set narrows. Tests, the script's own exit-code header, and the design record follow, then one
redeploy closes the source-store/deploy boundary.

### Research Integration

The research report's central finding reshapes the dispatch's own candidate (a): the exclusion must
be anchored to the **numbered task-directory subtree** (`specs/(archive/)?{NNN}_{slug}/...`), not to
all of `specs/`. `specs/evidence/**/*.lean` is a real, documented convention for committing genuine
proof-relevant Lean content deliberately outside the resolved library roots, and a sibling script
(`lean-plan-compliance-check.sh`) already had to be widened once because scoping too narrowly made
declarations there invisible. A blanket `specs/` exclusion would reintroduce that same
false-negative class from the opposite direction. The report also settles the dispatch's exit-code
caution: the zero-goal record added `72` and left `71` untouched, so no new code is introduced here,
and it rejects candidate (b) (a `--scope`/`--include` flag — the one non-human call site,
`lean-challenge-observe.sh`, invokes with a fixed minimal argument list, so a flag pushes
correctness onto every call site) and candidate (c) (reading `state.json`'s `file_scope` — a
descriptive, never-filesystem-validated field whose lifecycle is under separate active revision).

### Premise Re-Validation (Carried-Figure Discipline)

Every trigger-class line the dispatch extracted was re-derived live against the source store at
plan time. Result stated explicitly, including where it only confirms the description:

| Dispatch claim | Live verdict at d0b279f18 |
|----------------|---------------------------|
| `--check` has no scope limit; a prototype under `specs/**` forces a false ambiguity failure and exit 71 | **CONFIRMED.** `find_lean_files()` is now at lines 377-382 (`os.walk`, `dirnames` filtered only against `.git`/`.lake`/`lake-packages`); the comparison loop at 384-398 skips only `challenge_abs`; the ambiguity branch and its exit 71 are at 411-414. |
| A second enumeration site in the R2 fallback, with its own ambiguity hard-exit at "~L652-660" | **CONFIRMED, line numbers drifted exactly as the dispatch predicted.** `git ls-tree -r --name-only` is at line 760, the `.lean` filter at line 764 (no exclusions of any kind, not even `.lake`), and the R2 ambiguity message plus exit 71 at lines 822-832. |
| A committed prototype under `specs/` reaches the same defect by the second path | **CONFIRMED structurally.** R2's candidate list is every `.lean` path in the tree at the approval commit, unfiltered. One qualification the dispatch did not state: R2 is reachable only from snapshot mode, never from `--check` directly, so the two sites fail on different invocations of the same tool. |
| Two declarations of a pinned name in the LIBRARY must remain a hard failure | **CONFIRMED as live design intent** and preserved by this plan's mechanism, which filters the input list and leaves both ambiguity branches unmodified. Phase 2's library-duplicate case pins it. |
| The measured incident's "five of seven pinned names resolved to two declarations each" | **NOT RE-VERIFIABLE HERE and not relied on.** It is a cross-repo figure whose cited prior-art path does not resolve in this repository (the dispatch flags it `CARRIED-UNVERIFIED`). Nothing in this plan's phases, criteria, or acceptance depends on that ratio; the defect is established by direct read of the two enumeration sites above instead. |

Two further live facts the dispatch did not carry, both load-bearing below:

- The script's own exit-code header documents `71` as covering an identifier-set mismatch, an
  identifier resolvable by neither route, and (in `--check` mode) a named identifier absent from
  the current tree — it does **not** mention the ambiguity condition at all, at either site. The
  header is therefore already incomplete before this task touches it, and acceptance (d)'s
  "documented in the script's own exit-code header" requires closing that gap, not only adding the
  new scope note.
- `challenge-snapshot.md`'s "Gate Strength: Advisory Only" section rests its promotion ruling on
  "two independent grounds", the first of which is this very false-ambiguity defect. Landing the
  fix makes that sentence self-contradictory, so Phase 3 restates the paragraph on its own current
  merits rather than leaving a stale ground standing.

### Prior Plan Reference

No prior plan. This is the task's first planning round.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch and no `roadmap_flag` was set, so no roadmap
consultation applies and no roadmap-review or roadmap-regeneration phase is added.

### Verification Baseline (measured at plan time, starting commit d0b279f18)

`suite_selection_select` was run once over each phase's whole `Files to modify` set, and every
suite it named was executed at the starting commit. All nine were green, so every phase criterion
below is phrased absolutely rather than baseline-relative:

| Suite | Result at d0b279f18 |
|-------|---------------------|
| `test-lean-challenge-snapshot.sh` | 41 passed, 0 failed, 0 skipped |
| `test-lean-challenge-observe.sh` | 29 passed, 0 failed |
| `test-lean-plan-compliance-check.sh` | 28 passed, 0 failed |
| `test-context-reachability.sh` | 15 passed, 0 failed |
| `test-deploy-orphans.sh` | 8 passed, 0 failed |
| `test-index-entries-schema.sh` | 9 passed, 0 failed |
| `test-install-uninstall-extension.sh` | 17 passed, 0 failed |
| `test-manifest-scripts-sync.sh` | 21 passed, 0 failed |
| `test-roadmap-command-registration.sh` | 14 passed, 0 failed |

## Goals & Non-Goals

**Goals**:

- One shared, exported exclusion pattern for the numbered-task-directory shape, defined once and
  consumed by BOTH enumeration sites, so the two cannot drift on what counts as out of scope.
- A `--check` run in a tree containing a `.lean` file under `specs/{NNN}_{slug}/` that declares a
  pinned name resolves to the library declaration and exits 0 (acceptance (a)).
- Two declarations of a pinned name in library source still fails hard with exit 71 at both sites
  (acceptance (b)).
- The chosen mechanism documented in the script's own exit-code header and in
  `challenge-snapshot.md`, including why the two rejected candidates lose (acceptance (d)).
- Regression coverage in `scripts/tests/test-lean-challenge-snapshot.sh` for the positive case, the
  preserved library-duplicate invariant, the R2 site, and the two negative-match path shapes that
  must stay scannable (acceptance (e)).

**Non-Goals**:

- Relitigating the advisory-vs-blocking status of the `--check` verdict. Phase 3 restates the
  promotion paragraph's own grounds for internal consistency; it does not promote the gate.
- Changing drift detection (the whitespace-normalized header comparison) itself.
- Introducing a new exit code, a new CLI flag, or any coupling to `state.json`'s `file_scope`.
- Excluding all of `specs/`, or restricting enumeration to `lean-src-roots.sh`'s resolved library
  roots — both lose `specs/evidence/**/*.lean`, which must stay scannable.
- Centralizing the task-directory regex into a shared core library. The report recommends it as a
  future core-level candidate; it is outside this task's file scope and is not attempted here.
- Hand-authoring anything under a deployed `.claude/` tree.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The exclusion is widened to all of `specs/` for simplicity, silently hiding `specs/evidence/**/*.lean` | H | M | Phase 2's dedicated negative-match case asserts an evidence-shaped path is still enumerated. This is the report's central finding and must survive implementation intact. |
| The genuine-ambiguity hard failure is weakened accidentally | H | L | The mechanism filters the candidate file list BEFORE any ambiguity logic executes; both `ambiguous` branches and both exit-71 messages stay unmodified. Phase 2's library-duplicate cases pin this at both sites. |
| An optional group immediately preceding a required separator resolves ambiguously against an unintended input | M | L | The pattern requires `[0-9]{3}_` immediately after the optional `archive/` segment, which a `specs/archive/state.json`-shaped path cannot satisfy. Phase 2 tests that path shape explicitly rather than trusting the anchoring. |
| The two sites diverge because each gets its own literal copy of the pattern | M | M | One exported shell variable, read via `os.environ` inside each separately-quoted heredoc — the convention `LEAN_IDENT_PATTERN` and `LEAN_DECL_BOUNDARY_KW` already establish in this same file. Phase 1 adds no second literal. |
| A name that exists ONLY under a task directory now reports as missing rather than ambiguous, and the existing diagnostic does not say why | M | H | This is correct behaviour, but the `--check` missing-identifier message currently claims it searched "under {project_root}, excluding the pinned Challenge itself". Phase 1 amends that message to name the task-directory exclusion too. |
| Forbidden phrasing lands in a new comment or test string (no write-time hook enforces the record-versioning rule under `agent-system/**`) | M | M | Every phase's tasks state the constraint, and Phase 4 greps the task's own added lines for task-number references and record-versioning phrasing before the closing commit. |
| A sibling task editing `plan-format.md` / `planner-agent.md` / core harvest scripts this same cycle collides | L | L | Declared sibling scope (task 509, research phase) is disjoint from every path below. Standing concurrency discipline applies: re-read each file immediately before editing, stage only this task's own hunks, never `git-snapshot.sh` in reverting mode. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2, 3 |

Phases within the same wave can execute in parallel. Phases 2 and 3 touch disjoint files, so the
wave-2 pairing is real rather than nominal.

---

### Phase 1: Shared task-directory exclusion, consumed by both enumeration sites [COMPLETED]

**Goal**: Define the exclusion pattern once and apply it at both identifier-resolution sites, so a
`.lean` file under a numbered task directory is never a resolution candidate, while every ambiguity
branch and exit code stays exactly as it is. Document the mechanism and the previously undocumented
ambiguity condition in the script's own exit-code header.

**Tasks**:

- [x] Re-read `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` immediately before
      editing (a sibling task is dispatched this same cycle) and re-derive the four live anchors:
      `find_lean_files()` (~377-382), the `--check` comparison loop (~384-398), the R2 `.lean`
      filter (~764), and the R2 ambiguity branch (~822-832). *(completed: anchors confirmed at
      current line numbers before editing)*
- [x] Add one exported pattern beside the existing `LEAN_DECL_NAME_KW` export (~256), following the
      same documented convention: a single exported shell variable read via `os.environ` inside each
      separately-quoted `<<'PYEOF'` heredoc, because no shell expansion reaches inside a quoted
      heredoc. Suggested name `LEAN_TASK_DIR_PATH_RE`, value
      `^specs/(?:archive/)?[0-9]{3}_[^/]+/` — a **Python-compatible** regex (non-capturing group),
      since both consumers are Python, not bash. Its comment block states: what it matches; that it
      is anchored at the start of a path relative to the target project root; that the
      `[0-9]{3}_` requirement is what keeps non-numbered siblings such as `specs/evidence/` and a
      bare `specs/state.json` outside the exclusion; and that a numbered task directory holds
      task-management artifacts, which may legitimately include a research prototype re-declaring a
      pinned name, so such a file is never library source for resolution purposes. *(completed)*
- [x] Apply the exclusion in the `--check` site. `os.walk(project_root)` yields paths prefixed by
      whatever `project_root` was passed (the CLI argument verbatim — often `.`), so the exclusion
      test needs `os.path.relpath(path, project_root)` with separators normalized to `/`, computed
      per yielded file. Keep the existing depth-agnostic `dirnames[:]` membership filter for
      `.git`/`.lake`/`lake-packages` exactly as it is and add the relative-path regex test as a
      separate step rather than folding an anchored, root-relative pattern into that filter.
      *(completed)*
- [x] Apply the same exclusion in the R2 fallback site. `git ls-tree -r --name-only` already yields
      repo-relative paths, so the identical regex applies directly with no path computation.
      *(completed)*
- [x] Verify by reading the resulting diff that both `ambiguous` computations, both ambiguity
      messages, and both `sys.exit(71)` calls are textually unchanged — the input list narrows,
      the ambiguity logic does not. The R2 message's "Extraction ambiguity is a hard error, never a
      best-effort guess" stance is deliberate and stays verbatim. *(completed: confirmed via diff
      read-through)*
- [x] Amend the `--check` missing-identifier diagnostic (~404-405), which currently claims it
      searched "under {project_root}, excluding the pinned Challenge itself", so it also names the
      task-directory exclusion. Without this, a name that exists only under a task directory now
      reports as missing with a diagnostic that does not explain where the tool declined to look.
      *(completed)*
- [x] Update the script's exit-code header (~77-86 and the `--check` flag description ~72-77): add
      the ambiguity condition to `71`'s enumeration, which the header does not currently mention at
      either site, and add a short clause stating that identifier resolution excludes `.lean` files
      under a numbered task directory. *(completed)*
- [x] Confirm no added comment or string carries a task-number reference or record-versioning
      phrasing — this file lands under `agent-system/**`, where both rules apply and no write-time
      hook enforces the second. *(completed: grepped added lines, none found)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: Exactly two enumeration sites exist in this script, both in Python heredocs,
and the exclusion needs no change to any other site. Confirm at implementation time by grepping the
file for `os.walk`, `ls-tree`, and `endswith(".lean")` and checking that the hit set is exactly the
two sites named above; if a third candidate enumeration appears, decide and record whether it also
resolves pinned identifiers before extending or deliberately skipping it.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh`
resolves to `test-lean-challenge-snapshot.sh`, `test-lean-challenge-observe.sh`, and
`test-lean-plan-compliance-check.sh`, which together cover this one-file edit's only behaviour
consumers (the tool's own regression suite and its sole automatic call site), so no broader tier
adds coverage.

**Files to modify**:
- `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` - new exported exclusion pattern with its rationale comment; the exclusion test added at both enumeration sites; the `--check` missing-identifier diagnostic amended; exit-code header extended with the ambiguity condition and the scope note

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh`
  passes, with `test-lean-challenge-snapshot.sh` at 41 passed / 0 failed,
  `test-lean-challenge-observe.sh` at 29 passed / 0 failed, and
  `test-lean-plan-compliance-check.sh` at 28 passed / 0 failed (all three green at the starting
  commit, so any failure is this phase's own regression).
- `bash -n agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` is clean.
- Diff read-through confirms both ambiguity branches and both exit-71 calls are textually
  unchanged.

---

### Phase 2: Regression coverage for the narrowed scope and the preserved invariant [COMPLETED]

**Goal**: Pin acceptance (a) and (b) at both enumeration sites, pin the two path shapes that must
remain scannable, and prove the positive case is non-vacuous by showing it fails against the
pre-fix script.

**Tasks**:

- [x] Re-read `agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh`
      immediately before editing, and reuse its established fixture conventions (`make_repo`,
      `set_status`, `run_tool`, `pass`/`fail`/`info`/`skip`, the `WORKDIR` mktemp + `trap EXIT`
      cleanup) rather than inventing a parallel harness. *(completed)*
- [x] **Case S1 — acceptance (a), `--check` site, positive.** Build on Case M6's shape:
      `make_repo` with `plan_r1.md` (pins `comm`), snapshot it, copy `solution_honest.lean` to
      `Theories/Basic.lean`, and additionally write a colliding
      `theorem comm (n m : Nat) : n + m = m + n := sorry` to
      `specs/{padded}_proj/prototype/helpers.lean` in the same repo. Assert `--check` exits 0.
      *(completed)*
- [x] **Case S2 — acceptance (b), `--check` site, invariant preserved.** Same setup, but the second
      colliding declaration goes to a second LIBRARY path (`Theories/Other.lean`) instead of under
      `specs/`. Assert exit 71 and that the message names `comm`. *(completed)*
- [x] **Case S3 — acceptance (a) and (c), R2 site.** Model on Case R3, which is built manually
      rather than via `make_repo` precisely because R2 resolves declarations at the plan's approval
      commit, so the baseline declaration and the plan must land in the SAME commit. Add a
      colliding `specs/{padded}_proj/prototype/helpers.lean` declaration to that same commit and
      assert the snapshot resolves the single `Theories/Basic.lean` candidate and succeeds
      (`--dry-run`, route `git-baseline`). *(completed)*
- [x] **Case S4 — R2 site, invariant preserved.** The S3 repo with the second colliding declaration
      in a second library path instead, committed alongside; assert exit 71 and that the message is
      the R2-specific one. *(completed)*
- [x] **Case S5 — negative match, the finding this task turns on.** A declaration under
      `specs/evidence/<name>/helpers.lean` must still be enumerated, so a pinned name declared both
      there and in library source is still a genuine ambiguity (exit 71). This is the assertion that
      stops a future simplification from widening the exclusion to all of `specs/`. *(completed)*
- [x] **Case S6 — negative match, path-shape guard.** Assert the pattern does not match a
      `specs/archive/state.json`-shaped path (an optional-group-plus-separator shape that has been
      observed to resolve unexpectedly in a bash ERE). Test the pattern directly against both
      `specs/archive/state.json` and `specs/evidence/foo.lean` rather than inferring safety from the
      anchoring. *(completed)*
- [x] **Anti-vacuity check for S1 and S3.** Extract the pre-fix script to a scratch path
      (`git show <starting-commit>:agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh`
      into the suite's own `WORKDIR`, never a working-tree mutation and never a destructive git
      operation) and confirm S1 and S3 FAIL against it while passing against the fixed script.
      Record the observed pre-fix exit codes in the case comments. The suite's existing AV1/Z4
      cases establish this discipline; these two cases carry it. *(completed: both observed rc=71
      at the starting commit, recorded in the case comments)*
- [x] Extend the suite's header comment block with a numbered paragraph for the new case family,
      matching the existing per-family documentation style. *(completed)*
- [x] Confirm no added comment or assertion string carries a task-number reference or
      record-versioning phrasing. *(completed: grepped added lines, none found)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: Six new cases plus two anti-vacuity assertions are sufficient for acceptance
(a), (b), (c), and (e), and they fit the existing fixture helpers without new fixture files beyond
inline heredocs. Confirm by running the suite after each case lands; if a case needs a fixture file,
add it under `scripts/tests/fixtures/challenge/` following the existing naming pattern rather than
reshaping the helpers.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh`
resolves to exactly `test-lean-challenge-snapshot.sh`, which is the suite containing every case this
phase adds, so running it IS the complete check for this edit.

**Files to modify**:
- `agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh` - six new cases (S1-S6), two anti-vacuity assertions against the pre-fix script, and a new header paragraph documenting the family

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh`
  passes with 0 failures and at least 47 passing cases (41 green at the starting commit plus the six
  new ones; the anti-vacuity assertions may add further `[PASS]` lines).
- S1 and S3 are each observed FAILING against the pre-fix script extracted from the starting commit,
  and the observed pre-fix exit codes are recorded in their case comments.
- `bash -n` on the suite is clean.

---

### Phase 3: Document the mechanism and the rejected alternatives in the design record [COMPLETED]

**Goal**: Record in `challenge-snapshot.md` what the scope limit is, why it is anchored to the
numbered-task-directory shape rather than to all of `specs/`, and why the flag and `file_scope`
candidates lose — and restate the promotion paragraph so it no longer rests on a ground this work
removes.

**Tasks**:

- [x] Re-read `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md`
      immediately before editing. Confirmed present at plan time: the `### Fail-loud on partial
      resolution` subsection (line 81), the `## Exit-Code Vocabulary` table (line 254), the
      `## Gate Strength: Advisory Only` section (line 268), and the
      `## Alternatives Evaluated and Rejected` section (line 327). If any heading has moved or been
      renamed, locate its current equivalent and edit that; do not create a parallel section.
      *(completed: all four headings confirmed present at their predicted lines before editing)*
- [x] Add a new subsection near `### Fail-loud on partial resolution` stating the resolution scope:
      identifier resolution at both sites ignores `.lean` files under a numbered task directory
      (live or archived), because a numbered task directory holds task-management artifacts that may
      legitimately include a research prototype re-declaring a pinned name. State explicitly that
      the exclusion narrows WHERE the tool looks and never WHETHER genuine ambiguity fails, and that
      both sites consume one shared pattern rather than two copies. *(completed: new "Identifier-
      Resolution Scope" subsection)*
- [x] In that subsection, record the `specs/evidence/` reasoning as the reason the exclusion is
      anchored to the numbered shape specifically: that convention commits genuine proof-relevant
      Lean content outside the resolved library roots, so it must stay enumerable, and a blanket
      `specs/` exclusion would make real declarations there invisible. *(completed)*
- [x] Add the two rejected candidates to `## Alternatives Evaluated and Rejected`, each on its own
      merits: a `--scope`/`--include` flag (the tool's sole automatic call site invokes with a fixed
      minimal argument list, so a flag distributes the correctness burden across every present and
      future call site instead of fixing it once inside the tool); and reading `state.json`'s
      `file_scope` (a descriptive, never-filesystem-validated field whose lifecycle is owned
      elsewhere — not a sound foundation for a hard-failure condition). *(completed)*
- [x] Amend the `## Exit-Code Vocabulary` table's `71` row so it enumerates the ambiguity condition
      at both sites, matching the script header's own extended wording from Phase 1. The row
      currently omits it entirely. *(completed)*
- [x] Restate the `## Gate Strength: Advisory Only` promotion paragraph. It currently declines
      promotion on "two independent grounds", the first being the false-ambiguity defect this work
      removes, which leaves the paragraph self-contradictory. Rewrite it to stand on its own current
      merits — one ground: accumulated evidence from real runs at the observer call site, which this
      section's own promotion test already requires. Per the record-versioning rule this file is
      subject to, state the current position directly; do not write "no longer", "previously", or
      any supersession framing, and do not cite a task number. *(completed: restated on the single
      accumulated-evidence ground, grepped clean of forbidden phrasing)*
- [x] Describe the scenario generically throughout ("a research prototype parked under a numbered
      task directory") — never this task's number, never the originating cross-repo issue
      identifier. *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: prose

**Scope Hypothesis**: Four edit locations in one file suffice for acceptance (d)'s design-record
half, and `agent-system/extensions/lean/index-entries.json` is DECLARED here but deliberately NOT
edited in this phase — the `line_count` drift this prose edit causes is detected by a non-blocking
check and is reconciled by Phase 4's deploy, which runs the regenerator. Confirm by checking that
the four headings above are present and that no task in this phase requires writing
`index-entries.json`; the declaration exists so the moved quantity is visible in this phase's own
scope, not so this phase writes the derived file.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md agent-system/extensions/lean/index-entries.json`
resolves to `test-context-reachability.sh`, `test-deploy-orphans.sh`,
`test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`,
`test-manifest-scripts-sync.sh`, and `test-roadmap-command-registration.sh`, which cover index and
deploy-surface integrity for this prose-only edit's only mechanical consequence (its index entry);
the edit itself has no compile or elaboration surface.

**Files to modify**:
- `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` - new resolution-scope subsection; two new rejected-alternative entries; the `71` exit-code row extended with the ambiguity condition; the promotion paragraph restated on one ground
- `agent-system/extensions/lean/index-entries.json` - coupled generated surface: this file's `line_count` entry for `challenge-snapshot.md` (342 at plan time) is derived from the file's length and moves with the prose edit above; declared here, regenerated in Phase 4

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md agent-system/extensions/lean/index-entries.json`
  passes, with all six resolved suites at 0 failures (all green at the starting commit).
- Diff read-through confirms every changed hunk is prose inside the design record, and that the
  restated promotion paragraph contains no supersession phrasing, no "previously"/"no longer"
  family wording, and no task-number reference.
- The new subsection and the two rejected-alternative entries each name the mechanism and the reason
  the alternative loses, not merely that it was rejected.

---

### Phase 4: Redeploy and close the source-store boundary [COMPLETED]

**Goal**: Regenerate the deployed tree from the source store so the fixed script, its tests, and the
design record reach `.claude/**`, reconcile the derived `line_count`, and discharge this dispatch's
own scoped verification obligation while deferring the complete gate set to the orchestration close.

**Tasks**:

- [x] Re-read `git status --short` and confirm the only modified paths are this task's own three
      source-store files plus whatever the deploy and the regenerator write. A foreign commit, a
      foreign uncommitted modification, or a running build this dispatch did not start is a STOP
      condition: check `git log` to confirm the work is not this task's own, then report rather than
      proceed. *(completed: confirmed via git log that the only commits since the starting commit
      are this task's own three phase commits; dirty paths at that point were the declared
      concurrent sibling (task 509, plan phase, disjoint file scope) plus pre-existing untracked
      batch clutter present before this dispatch began)*
- [x] Run the deploy so the source-store edits reach the deployed tree. `deploy-headless.sh`
      invokes `generate-context-line-counts.sh` itself before deploying, which reconciles
      `agent-system/extensions/lean/index-entries.json`'s `line_count` for `challenge-snapshot.md`;
      if the deploy path taken does not run it, invoke
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write`
      explicitly and confirm with `--check`. *(completed: deploy-headless.sh resynced 9
      extension(s); generate-context-line-counts.sh --check confirms 613/613 exact, 0 mismatch,
      including challenge-snapshot.md's own entry)*
- [x] Confirm the deployed `.claude/scripts/lean-challenge-snapshot.sh` and
      `.claude/context/project/lean4/domain/challenge-snapshot.md` now mirror the source store, and
      that no hand-authored content was written under `.claude/**` at any point in this task.
      *(completed: diff -q confirms all three deployed files byte-identical to their source-store
      counterparts; no file under `.claude/**` was ever directly edited by this dispatch)*
- [x] Grep this task's own added lines across all three source-store files for task-number
      references and record-versioning phrasing, since no write-time hook enforces the second rule
      under `agent-system/**`. *(completed: `git diff d0b279f18` on all three files, grepped for
      the forbidden-phrasing family, clean)*
- [x] Walk the dispatch's five acceptance criteria (a)-(e) and record, for each, the specific
      artifact or test case that discharges it. *(completed — see below)*

  **Acceptance walk:**
  - **(a)** A `--check` run resolving to the library declaration and exiting 0 with a colliding
    task-directory prototype present — discharged by Case S1 (`--check` site) and Case S3 (R2
    site), both in `test-lean-challenge-snapshot.sh`.
  - **(b)** Two library declarations still fail hard — discharged by Case S2 (`--check` site,
    exit 71 naming `comm`) and Case S4 (R2 site, exit 71 with the R2-specific ambiguity message).
  - **(c)** Both enumeration sites share the scope notion — discharged by Phase 1's single
    exported `LEAN_TASK_DIR_PATH_RE` pattern consumed at both sites (no second literal), exercised
    at the R2 site by Cases S3/S4, and documented in `challenge-snapshot.md`'s new
    "Identifier-Resolution Scope" subsection.
  - **(d)** The mechanism documented in the script's own exit-code header and in
    `challenge-snapshot.md` — discharged by Phase 1's header/flag-description edit and Phase 3's
    four design-record edit locations (new subsection, extended `71` row, two rejected
    alternatives, restated promotion paragraph).
  - **(e)** Test coverage in `test-lean-challenge-snapshot.sh` for (a) and (b) — discharged by
    Cases S1-S4 directly, with S5/S6 pinning the two path shapes that must remain scannable and
    AV-S1/AV-S3 proving S1/S3 are non-vacuous (both observed rc=71 against the pre-fix script at
    the starting commit).

**Timing**: 0.75 hours

**Depends on**: 2, 3

**Verification Tier**: full

**Scope Hypothesis**: The deploy writes only into the deployed tree plus the regenerated
`line_count` values, and touches no other source-store file. Confirm with `git status --short`
before and after the deploy; if the deploy modifies a source-store file this task did not edit,
stop and report it rather than committing it.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration of the deployed tree, an implicit scope claim over that whole tree that no real declared path can express
- `agent-system/extensions/lean/index-entries.json` - `line_count` for `challenge-snapshot.md` reconciled here by the regenerator the deploy runs

**Verification**:
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` reports no
  mismatch for any entry.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this task's touched paths
  (the three source-store files plus `index-entries.json`) passes with 0 failures. This scoped
  touched-path check is this phase's own in-dispatch obligation under `/orchestrate`.
- The complete gate set (`verify-deploy.sh`, unnarrowed) is explicitly DEFERRED to the orchestration
  close, which owes it once per invocation. This phase does not invoke the full battery
  independently; the obligation is deferred, never forgiven.
- Acceptance (a)-(e) each mapped to a named artifact or test case.

---

## Testing & Validation

- [ ] (a) `--check` exits 0 in a tree where a `.lean` file under `specs/{NNN}_{slug}/` declares a
      pinned name that also exists in library source — Case S1.
- [ ] (b) Two declarations of a pinned name in library source still exit 71 at the `--check` site
      (Case S2) and at the R2 site (Case S4).
- [ ] (c) Both enumeration sites consume the same exported pattern — asserted by Phase 1's
      single-definition constraint and exercised at the R2 site by Cases S3 and S4.
- [ ] (d) The mechanism appears in the script's exit-code header and in `challenge-snapshot.md`,
      with both rejected candidates recorded on their own merits.
- [ ] (e) `test-lean-challenge-snapshot.sh` carries the new cases and passes with 0 failures.
- [ ] `specs/evidence/`-shaped and `specs/archive/state.json`-shaped paths are both confirmed
      outside the exclusion — Cases S5 and S6.
- [ ] S1 and S3 are each observed failing against the pre-fix script (non-vacuity).
- [ ] No file under `agent-system/**` gained a task-number reference or record-versioning phrasing.

## Artifacts & Outputs

- `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` — shared exclusion pattern
  applied at both enumeration sites; extended exit-code header; amended missing-identifier
  diagnostic.
- `agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh` — Cases S1-S6 plus
  two anti-vacuity assertions.
- `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` — resolution-scope
  subsection, two rejected alternatives, extended `71` row, restated promotion paragraph.
- `agent-system/extensions/lean/index-entries.json` — reconciled `line_count`.
- The regenerated deployed tree mirroring all of the above.

## Rollback/Contingency

Every phase is a separate commit against a tree that is green at the starting commit, so reverting
is `git revert` of the phase commits in reverse order followed by a redeploy — no snapshot-and-reset
is needed, and `git-snapshot.sh` must not be run in its reverting default mode while a sibling task
is dispatched on this same working tree. If Phase 1's exclusion turns out to need a different
anchoring than the numbered-task-directory shape, Phase 1 is revertible on its own: Phases 2-4 all
depend on it, so nothing downstream has landed independently. If a case in Phase 2 cannot be made to
fail against the pre-fix script, treat that as evidence the case does not exercise the defect and
rewrite the case rather than dropping the non-vacuity requirement. If the deploy in Phase 4 fails,
the source-store edits are already committed and correct; re-running the deploy is safe and
idempotent, and the deployed tree is a disposable artifact that carries no state of its own.
