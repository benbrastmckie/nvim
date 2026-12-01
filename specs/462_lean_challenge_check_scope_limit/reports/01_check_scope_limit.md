# Research Report: Task #462

**Task**: 462 - Give `lean-challenge-snapshot.sh --check` a scope limit so a research prototype
parked under `specs/` cannot trigger a false ambiguity failure
**Started**: 2026-12-01T17:46:00Z
**Completed**: 2026-12-01T18:10:00Z
**Effort**: ~1 session (research only)
**Dependencies**: None blocking (the two sibling records on the same two files,
`lean4_plan_with_zero_lean_goals` and `snapshot_lean_challenge_at_plan_time`, are both archived/
completed — see Findings)
**Sources/Inputs**: Direct read of `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh`
(source store), its design record, its regression suite, two completed sibling tasks' summaries,
and three other lean-extension scripts (`lean-src-roots.sh`, `lean-plan-compliance-check.sh`,
`check-working-tree-residue.sh`) for established scoping precedent. No web search was needed —
this is a self-contained internal-tooling defect with no external-library dimension.
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Root cause re-derived and confirmed live** (the dispatch's carried line numbers had drifted
  but the shapes match exactly): `do_check()`'s `find_lean_files()` (now lines 377-382 of the
  source-store script) and the R2 fallback's `git ls-tree` enumeration (now lines 760/764) both
  walk the **entire** `project_root`, excluding only `.git`/`.lake`/`lake-packages` (do_check) or
  nothing at all (R2). Neither excludes `specs/`, so a `.lean` file parked under
  `specs/{NNN}_{slug}/` that happens to declare a pinned name is a comparison candidate, and two
  candidates for the same name is an unconditional hard `71` ambiguity failure at both sites.
- **This exact defect is already named, unfixed, in the design record** —
  `challenge-snapshot.md`'s "Promotion ruling: DECLINED" paragraph cites "a known false-ambiguity
  defect in the `--check` verdict (a research prototype under `specs/` can declare a pinned name
  that is never meant to satisfy the drift check)" as one of two reasons `--check` is not yet a
  blocking gate. This task closing is a stated precondition recorded by a prior, now-completed
  sibling task (see below).
- **`--check` now has a real, automatic call site**, which raises the stakes beyond a
  hypothetical: the completed `snapshot_lean_challenge_at_plan_time` task wired a post-task
  observer that runs `--check` automatically at every implement-side resting status
  (`implementing`/`partial`/`pr_ready`/`completed`) for every qualifying lean4 task. The false
  ambiguity this task exists to fix is no longer something only a manual invocation could hit —
  any lean4 task that happens to park a `.lean` research artifact under its own `specs/` directory
  will now trip it automatically and invisibly (the observer is non-blocking, but the degraded
  manual-fallback cost the design record already describes is real).
- **Recommended mechanism — a narrowed, path-anchored version of candidate (a)**: exclude only
  the **numbered task-directory subtree** (`specs/(archive/)?[0-9]{3}_[^/]+/...`), not the
  entirety of `specs/`. This is narrower than the dispatch's candidate (a) ("exclude `specs/`")
  and is the one choice that survives a concrete, previously-landed counter-example found during
  this research: `specs/evidence/**/*.lean` is a real, documented, non-numbered convention for
  committing genuine proof-relevant `.lean` content *outside* the resolved Lean source roots, and
  a sibling script (`lean-plan-compliance-check.sh`) was recently widened specifically because
  scoping too narrowly made declarations under `specs/evidence/` invisible and produced false
  `[MISSING]` failures (see Findings — Codebase Patterns, "The `specs/evidence/` counter-example").
  A blanket `specs/` exclusion would reintroduce that exact class of defect from the opposite
  direction. The numbered-task-directory regex is not a new invention: it already exists,
  independently, in `check-working-tree-residue.sh` (`^specs/(archive/)?([0-9]{3})_([^/]+)/`),
  giving this choice a concrete, load-bearing precedent in the same codebase.
- Candidates (b) (`--scope`/`--include` flag) and (c) (read the task's own `file_scope`) both lose
  for the reasons the dispatch already anticipated, now confirmed concretely: (b) would require
  threading a new flag through the one non-human call site, the `lean-challenge-observe.sh`
  observer, which invokes this script with a fixed, minimal argument list and would need its own
  edit to supply a scope value correctly on every call — a second place the fix could silently go
  stale. (c) would couple this script's enumeration to `state.json`'s `file_scope`, whose lifecycle
  is explicitly under active, separate revision elsewhere in this task list (the "File Scope
  Lifecycle" topic) and is documented as advisory/anticipated rather than filesystem-validated —
  not a sound foundation for a hard-failure gate.
- No exit-code change is needed or recommended. The sibling task that was revising this script's
  exit-code vocabulary (`lean4_plan_with_zero_lean_goals`) is complete and settled on adding `72`
  for the zero-goal case only; it left `71` as the ambiguity/config-error code, untouched. This
  task's fix narrows *where* the script looks, not *what code* a genuine ambiguity reports, so `71`
  stays exactly as it is.

## Context & Scope

Researched: the live source of the described defect in both enumeration sites of
`lean-challenge-snapshot.sh`; the status of both dependency tasks named in the dispatch; whether
any established scoping mechanism already exists in this codebase that the three candidate
designs (a/b/c) in the dispatch did not anticipate; and what the acceptance criteria require from
a test-coverage standpoint. Out of scope per the dispatch's own Non-Goals: relitigating the
advisory-vs-blocking status of `--check`'s verdict, changing drift detection itself, or touching
any deployed `.claude/` tree (all edits belong in the source store at
`agent-system/extensions/lean/...`, with a redeploy afterward, during the implement phase).

## Findings

### Codebase Patterns

**The two enumeration sites, confirmed live** (line numbers in the current source-store script,
not the dispatch's carried — and explicitly flagged as drifted — numbers):

- `do_check()`'s `find_lean_files()` (lines 377-382): `os.walk(root)` with `dirnames[:] = [d for d
  in dirnames if d not in (".git", ".lake", "lake-packages")]` — a flat membership-list exclusion
  applied at every depth, regardless of parent. The comparison loop (lines 384-398) skips exactly
  one further path, `challenge_abs` (the pinned Challenge module itself). Everything else — most
  relevantly, any `.lean` file anywhere under `specs/` — is a comparison candidate. The ambiguity
  check and its exit-71 message are lines 401-414.
- The R2 fallback (`extract_r2`, only reachable in **snapshot** mode, never from `--check`
  directly, but exercised by the same measured incident when a legacy plan with no `## Lean
  Challenge Statements` section is snapshotted against a tree containing a colliding prototype):
  `tree = git("ls-tree", "-r", "--name-only", commit)` (line 760) then `lean_files = [p for p in
  tree.stdout.splitlines() if p.endswith(".lean")]` (line 764) — **no exclusions of any kind**,
  not even `.lake`/`lake-packages`. Its own ambiguity check and exit-71 message are lines 822-832.

Both sites confirm the dispatch's re-derived root cause exactly; only the specific line numbers
had drifted (as the dispatch itself anticipated and instructed re-deriving before acting on).

**The defect is already documented as a known, named gap**, not merely suspected. From
`agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md`'s "Promotion
ruling: DECLINED" paragraph: *"a known false-ambiguity defect in the `--check` verdict (a research
prototype under `specs/` can declare a pinned name that is never meant to satisfy the drift check)
is an open, unlanded precondition for promoting this verdict to blocking."* This confirms both the
defect's shape and that resolving it is a recognized precondition for a decision other tasks are
already waiting on (promoting `--check` from advisory to blocking), not a cosmetic nice-to-have.

**Both dependency tasks named in the dispatch are complete, not in-flight.** The dispatch's
"Dependencies and why" section lists `lean4_plan_with_zero_lean_goals` and
`snapshot_lean_challenge_at_plan_time` as serialization partners sharing the same two files. Both
are now archived with `[COMPLETED]` status (`specs/archive/385_lean4_plan_with_zero_lean_goals/`,
`specs/archive/451_snapshot_lean_challenge_at_plan_time/`):

- `lean4_plan_with_zero_lean_goals` (the "zero-goal task" the dispatch's Exit-Code Caution section
  points to) settled the exit-code vocabulary question already: it added `72` for the zero-goal
  marker case specifically and left `71`'s existing uses — including the ambiguity case this task
  addresses — completely unchanged. There is no pending exit-code revision to "adopt"; the
  settled state is exactly what the live script already shows. **Implication for this task: do
  not introduce a new exit code. The ambiguity-detected path keeps exit `71`.**
- `snapshot_lean_challenge_at_plan_time` gave `--check` its first-ever real, automatic call site
  (the `lean-challenge-observe.sh` post-task observer, firing at every implement-side resting
  status). Its own summary explicitly records: *"`--check` promotion [to a blocking gate] remains
  declined pending 462's false-ambiguity fix and accumulated real-run evidence from this seam's
  new call site"* — i.e., this task is the named, specific blocker for that follow-on decision.
  This also means the observer is a **second real caller** of this script beyond manual/CLI
  invocation, and it calls with a fixed, minimal argument list
  (`--check <task_number> <project_root>`, with `project_root` always `.`) — relevant directly to
  evaluating candidate (b) below.

**The `specs/evidence/` counter-example — the decisive finding against a blanket `specs/`
exclusion.** `lean-plan-compliance-check.sh` (a sibling script performing a related but distinct
check: that every plan-named Goal identifier exists as a real declaration somewhere in the
project) carries an extensive, dated comment (around its own lines 88-98) describing a real,
already-landed incident of the *opposite* defect: its existence check was scoped too narrowly to
`lean-src-roots.sh`'s resolved Lean source roots, and a plan following "this repository's
evidence-probe convention" — pinning Goals in a `.lean` file deliberately **outside** those
resolved roots, specifically under `specs/evidence/**/*.lean` — caused every such Goal to report
`[MISSING]` and fail the whole check even though the declaration genuinely existed, exactly where
the plan said it would. The fix widened the search to union the resolved roots with plan-derived
paths rather than narrow the universe further. `specs/evidence/` is a real, documented,
**non-numbered** top-level convention (confirmed via further grep: `task-creation-standard.md`
describes "a tracked probe under `specs/evidence/`" as a qualifying standards item, and several
lean4 domain context files cite real files under
`specs/evidence/seam-gluing-ray-product/*.lean`). Because it is a sibling top-level directory of
`specs/`, not a subdirectory of a numbered task directory, it is **structurally distinguishable**
from the research-prototype convention this task's own incident describes
(`specs/{NNN}_{slug}/prototype/*.lean`). A literal, blanket "exclude everything under `specs/`"
rule (the dispatch's candidate (a) as literally stated) would silently exclude `specs/evidence/`
too, reintroducing — for `--check`'s own name-resolution step — the same false-negative failure
mode `lean-plan-compliance-check.sh` had to be fixed to stop producing. This was not something the
dispatch's three candidates anticipated, and it is the single most load-bearing finding of this
research pass: **the correct exclusion granularity is the numbered task-directory subtree, not
"all of `specs/`."**

**A precedent for exactly that narrower pattern already exists in this codebase.**
`agent-system/extensions/core/scripts/check-working-tree-residue.sh` (line 157) matches task
directories — live or archived — with the anchored bash ERE
`^specs/(archive/)?([0-9]{3})_([^/]+)/`. This pattern is anchored at the start of a repo-relative
path, requires the literal `specs/` (optionally `specs/archive/`) prefix, and requires the
immediate child component to be exactly `{3-digit}_{slug}`-shaped — which `evidence` does not
match, so `specs/evidence/...` is correctly left untouched by this pattern while
`specs/849_.../prototype/helpers-compiled.lean` (the shape the measured incident names) and its
archived-task equivalent are both correctly matched. This regex is not centralized in a shared
library today (`check-working-tree-residue.sh` defines it locally), so reusing its exact shape in
`lean-challenge-snapshot.sh` would be a second independent copy, not a shared import — see Context
Extension Recommendations below — but it is nonetheless the right shape to copy, since it is
already proven correct against this exact directory convention.

**`lean-src-roots.sh` was investigated and is not directly reusable without extra plumbing.** This
script already resolves a project's genuine Lean library roots (from `lakefile.toml`/
`lakefile.lean`) and is the established mechanism three other call sites already use
(`lean-sorry-census.sh`, `lean-implementation-agent.md`'s final verification, and
`lean-plan-compliance-check.sh`'s caller) to avoid hardcoding a literal directory name. It looked
initially like the strongest "positive allowlist" alternative to a `specs/`-shaped denylist.
However, two things rule it out as *this* task's mechanism: (1) it is invoked as `lean-src-roots.sh`
*by the caller*, which then passes the resolved roots as positional arguments —
`lean-challenge-snapshot.sh` would need a new code path to shell out to it, parse its output, and
compute "walk only these roots plus the Challenge module path" semantics, a materially larger
change than a path-exclusion filter; and (2) more fundamentally, `specs/evidence/` is proof that
"outside the resolved Lean source roots" is not synonymous with "not real" in this ecosystem —
restricting to `lean-src-roots.sh`'s roots alone would reintroduce the exact false-negative this
section already flagged, for the same reason a blanket `specs/` exclusion would. It is documented
here so a future reader does not re-propose it without re-deriving this same conclusion.

### External Resources

Not applicable. This is a self-contained, internal shell/Python tooling defect with a design
record, a dependency graph, and a regression suite entirely inside this repository; no external
library, API, or published best-practice source bears on the fix.

## Recommendations

1. **Mechanism: exclude the numbered task-directory subtree, not all of `specs/`.** Apply a
   single, shared exclusion test — matching the shape `^specs/(archive/)?[0-9]{3}_[^/]+/` against
   each candidate file's path **relative to `project_root`** — at both enumeration sites:
   - `do_check()`'s `find_lean_files()` (R1/`--check` site): currently filters `os.walk`'s
     `dirnames` by flat membership (`.git`/`.lake`/`lake-packages`); the new task-directory
     exclusion needs the file's path relative to `project_root`, which this function does not
     currently compute, since it only has the walk's own `dirpath`/`root`. A per-yielded-file
     relative-path regex test (computed once, after excluding the three existing literal dirnames
     as today) is the natural fit, rather than trying to fold an anchored, `specs/`-relative
     pattern into the existing depth-agnostic `dirnames[:] = [...]` filter.
   - R2's `lean_files = [p for p in tree.stdout.splitlines() if p.endswith(".lean")]`: these
     paths are already repo-relative (from `git ls-tree`), so the same regex test applies directly
     with no extra path computation.
   - Define the pattern once (mirroring this file's own existing `LEAN_IDENT_PATTERN`/
     `LEAN_DECL_BOUNDARY_KW` convention of an exported shell variable consumed via `os.environ`
     inside each separately-quoted heredoc) so the two sites cannot independently drift on the
     exact shape, satisfying the dispatch's acceptance criterion (c) by sharing rather than by
     justifying a divergence.
2. **No exit-code change.** Keep exit `71` for genuine ambiguity at both sites, unconditionally.
   `72` (zero-goal) and the rest of the settled vocabulary from the completed
   `lean4_plan_with_zero_lean_goals` task are untouched.
3. **Documentation (acceptance (d))**: update two places, both living under
   `agent-system/extensions/lean/...` (source store, per the dispatch's own instruction — never
   the deployed `.claude/` tree):
   - The script's own file header (near the existing `71`/`65` exit-code bullets, lines ~83-86 and
     the `--check` flag description, lines 72-77): a short clause noting that identifier
     resolution excludes `.lean` files under a numbered task directory
     (`specs/(archive/)?{NNN}_{slug}/...`), since those are task-management artifacts (which may
     legitimately include a research prototype re-declaring a pinned name), not library source.
   - `challenge-snapshot.md`'s design record: a new subsection (near "### Fail-loud on partial
     resolution") stating the mechanism, citing the `specs/evidence/` counter-example as the
     reason the exclusion is scoped to numbered task directories specifically rather than all of
     `specs/`, and explicitly recording that candidates (b) (a `--scope`/`--include` flag) and (c)
     (reading `state.json`'s `file_scope`) were considered and rejected, with the concrete reasons
     found in this research (the observer call site's fixed argument list for (b); the unstable,
     non-filesystem-validated `file_scope` lifecycle for (c)). **Per
     `rules/no-task-references-in-deliverables.md` and `rules/no-record-versioning-in-deliverables.md`**
     (both of which apply to this file, since it lives under `agent-system/**`), this subsection
     must describe the scenario generically — "a research prototype parked under a numbered task
     directory" — and must NOT cite this task's own number, the originating cross-repo issue
     identifier, or any "previously"/"now fixed" framing relative to an unstated past version.
4. **Test coverage (acceptance (e))**, in `scripts/tests/test-lean-challenge-snapshot.sh`: two new
   cases, built on the existing `make_repo`/`run_tool` fixture conventions already used by Cases
   C1-C4 and M6:
   - **Positive case (acceptance (a))**: `make_repo` with `plan_r1.md` (pins `comm`), snapshot it,
     then write the honest re-implementation to `Theories/Basic.lean` (as Case M6 already does)
     **and additionally** write a second, colliding `theorem comm ... := sorry` declaration under
     `specs/{padded}_proj/prototype/helpers.lean` inside the same repo. Before the fix this
     reproduces exit `71` ("resolves to more than one declaration"); after the fix, `--check`
     must resolve only `Theories/Basic.lean` as the candidate and exit `0`.
   - **Invariant-preservation case (acceptance (b))**: the same setup, but with the SECOND
     colliding declaration placed under a second **library** path (e.g. `Theories/Other.lean`)
     instead of under `specs/`. This must still exit `71` — the fix narrows WHERE the script
     looks, never WHETHER a genuine library-side duplicate is caught.
   - A third case covering the R2 fallback site specifically is advisable for full "both sites"
     coverage: model it on the existing manually-built Case R3 (`plan_legacy.md`, a baseline
     declaration in `Theories/Basic.lean`, committed in the same commit as the plan so R2's
     approval-commit resolution sees it), with a colliding `specs/{padded}_proj/prototype/*.lean`
     declaration added to that same commit. Before the fix, a snapshot attempt against this tree
     hits the R2 ambiguity exit `71`; after the fix, it should resolve to the single
     `Theories/Basic.lean` candidate and succeed (`--dry-run`, route `git-baseline`).

## Decisions

- **Adopt the narrowed candidate (a)**: exclude the numbered task-directory subtree
  (`specs/(archive/)?[0-9]{3}_[^/]+/...`), not all of `specs/`. This is not a rejection of the
  dispatch's candidate (a) but a correction of its stated scope, made necessary by the
  `specs/evidence/` counter-example found during this research — a blanket `specs/` exclusion
  would have reintroduced a different, already-once-fixed false-negative defect from the opposite
  direction.
- **Reject (b) (`--scope`/`--include` flag)**: the one non-human call site
  (`lean-challenge-observe.sh`) invokes this script with a fixed, minimal argument list; a flag
  pushes the correctness burden onto every present and future call site (including that observer,
  which would need its own coordinated edit) rather than fixing it once, centrally, inside the
  tool itself.
- **Reject (c) (read the task's own `file_scope`)**: `file_scope` is documented
  (`state-management.md`) as descriptive/anticipated and explicitly never filesystem-validated,
  and its lifecycle is under separate, active revision elsewhere in this task list (the "File
  Scope Lifecycle" topic). Coupling a hard-failure ambiguity gate to a field with that profile is
  not sound.
- **No new exit code.** Exit `71` remains the ambiguity code at both sites, consistent with the
  now-settled vocabulary from the completed `lean4_plan_with_zero_lean_goals` task.
- **Both enumeration sites share one exclusion test**, not two independently-maintained copies —
  satisfying acceptance criterion (c) by sharing rather than by argued divergence.

## Risks & Mitigations

- **Risk**: an exclusion scoped too broadly (literally "all of `specs/`") silently reintroduces a
  false-negative identical in kind to the one `lean-plan-compliance-check.sh` already had to fix
  for `specs/evidence/`. **Mitigation**: the recommended mechanism is anchored specifically to the
  numbered task-directory shape (`[0-9]{3}_[^/]+`), which `specs/evidence/` does not match by
  construction; this is the central finding of this report and must not be dropped during
  planning or implementation for simplicity's sake.
- **Risk**: a bash ERE with an optional group immediately preceding a required separator can
  resolve ambiguously for certain inputs (a verified, unrelated prior finding: `^specs/(archive/)?
  ([^/]+)/.+$` matched `specs/archive/state.json` with the wrong capture group in one observed
  case). **Mitigation**: the regex recommended here (`^specs/(archive/)?[0-9]{3}_[^/]+/`) differs
  from that problematic shape in one load-bearing way — the component immediately after the
  optional group must additionally match `[0-9]{3}_`, which `state.json`-shaped inputs cannot
  satisfy — but the implementer should still explicitly test the regex against a bare
  `specs/archive/state.json`-style path (and an evidence-shaped `specs/evidence/foo.lean` path) as
  a dedicated negative-match test case, not assume the anchoring alone is sufficient without
  verification.
- **Risk**: duplicating the task-directory regex a second time (this script would be the second
  independent copy, after `check-working-tree-residue.sh`) risks future drift between the two
  copies if the directory-naming convention ever changes (e.g., a new prefix format). **Mitigation**:
  documented as a Context Extension Recommendation below rather than blocking this task on a
  refactor of an unrelated script; not a reason to delay this fix.
- **Risk**: the R2 site's "hard error, never a best-effort guess" stance (explicitly called out in
  the dispatch as deliberate and to be preserved) could be weakened accidentally if the new
  exclusion is implemented as a broader "skip anything under `specs/` that looks ambiguous" rather
  than a precise path filter applied before the ambiguity check runs at all. **Mitigation**: the
  recommended implementation filters the candidate FILE LIST before any ambiguity logic executes,
  so the ambiguity check itself — and its genuine-ambiguity hard-failure behavior — is completely
  unmodified; only its input set narrows.

## Context Extension Recommendations

- **Topic**: a shared, centrally-defined regex (or small shell/Python library function) for "is
  this repo-relative path inside a numbered task directory (live or archived)."
  **Gap**: this pattern currently exists only as one independent, locally-defined copy in
  `check-working-tree-residue.sh`; this task's fix will create a second independent copy in
  `lean-challenge-snapshot.sh`. Neither script imports a shared definition.
  **Recommendation**: a small shared library (e.g. under
  `agent-system/extensions/core/scripts/lib/`) exporting this one regex, consumed by both current
  sites and any future one, would remove the drift risk flagged above — but this is a small,
  independent, core-level refactor outside this lean-extension task's own file scope and is noted
  here as a future candidate, not created as a task per this phase's standing instruction.

## Appendix

- Direct reads: `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` (full file, both
  enumeration sites and the design-record cross-references in its header comments),
  `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` (full file),
  `agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh` (header, `make_repo`/
  `run_tool` helpers, Cases R3/R4/M4-M6), `agent-system/extensions/lean/scripts/lean-src-roots.sh`
  (header/precedence rules), `agent-system/extensions/lean/scripts/lean-plan-compliance-check.sh`
  (lines 70-140, the `specs/evidence/` widening comment and its issue citation
  `iss_1791842368633_NJQxnS`), `agent-system/extensions/core/scripts/check-working-tree-residue.sh`
  (lines 145-170, the existing numbered-task-directory regex).
- Archived summaries read in full: `specs/archive/385_lean4_plan_with_zero_lean_goals/summaries/
  01_zero-lean-goals-plan-shape-summary.md`, `specs/archive/451_snapshot_lean_challenge_at_plan_time/
  summaries/01_challenge-snapshot-observer-wiring-summary.md`.
- Greps run: `specs/evidence` across `agent-system/` and `specs/` (confirmed the convention is
  real, documented, and distinct from numbered task directories); `lean-src-roots` across the lean
  extension (confirmed its three existing consumers and call-site shape); task-directory regex
  patterns across `agent-system/extensions/core/scripts/` (located the existing precedent in
  `check-working-tree-residue.sh`).
- `.claude-extensions.json` consulted to resolve `source_dir` for the `lean` extension
  (`agent-system/extensions/lean`) and confirm the deployed `.claude/scripts/lean-challenge-
  snapshot.sh` is a mirror of it, per the source-store/deploy-boundary rule.
