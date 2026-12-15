# Research Report: Task #848

**Task**: 848 - Verify touched nix suite mapping
**Started**: 2026-12-15T06:22:29Z
**Completed**: 2026-12-15T14:30:00Z
**Effort**: medium
**Dependencies**: task 854 (satisfied — implementation landed and deployed prior to this round)
**Sources/Inputs**: Codebase (`agent-system/extensions/core/scripts/verify-touched.sh`,
`verify-deploy.sh`, `lib/suite-resolver-lib.sh`, `lib/suite-selection-lib.sh`,
`lib/verification-scope-lib.sh`, `tests/suite-selection-map.data`,
`tests/suite-selection-noclass.data`, `tests/test-verify-touched.sh`), the nix extension's own
rule/context tree (`agent-system/extensions/nix/rules/nix.md`, `.../context/project/nix/**`),
`context/standards/repo-level-declarations.md`, and task 854's own research report and
implementation history (`specs/854_verify_touched_zero_suite_gate_map/`)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The task description's stated reproducing mechanism (an unmapped `.nix` path escalating
  `verify-touched.sh` to a `__FULL_SWEEP__`/90-suite battery) **no longer reproduces**. Task 854
  (completed earlier in this same session, before this dispatch) removed the sentinel from
  `verify-touched.sh`'s own call chain entirely; an unmapped path there now classifies
  `UNRESOLVED` -> `OWED-NOT-PAID` (a small, bounded fallback battery) or, if genuinely zero
  coverage, a loud `FINDING`-prefixed refusal (exit 3) — never a full sweep.
- The symptom **does still reproduce**, but through a different, still-unchanged entry point:
  `verify-deploy.sh --gate8-touched` calls `suite_selection_select` directly (no TSV map
  pre-pass, no `unmapped-fallback-lib.sh`, no `project_gates` awareness), detects
  `SUITE_SELECTION_FULL_SWEEP_SENTINEL` in its output, and explicitly falls back to the complete
  unnarrowed battery on finding it. This is confirmed still live and byte-identical to what task
  854's own research independently found four weeks after it landed.
- The task's own "Landing target" (suite-map entries covering `.nix` paths in
  `tests/suite-selection-map.data`/`suite-selection-noclass.data`) is **mis-scoped**, independent
  of which entry point produced the symptom: both data files are explicitly self-documented as
  covering only this repository's own shipped `agent-system/extensions/...` suite corpus, and no
  suite in that corpus can ever validate a consuming repository's own Nix flake/home-manager
  content (that correctness is host- and repo-specific and can only be checked by running `nix
  flake check`/`nixos-rebuild build`/`home-manager build` against that repository's own flake).
  Adding a row pointing `.nix` paths at an unrelated corpus suite would be the "dishonest
  coverage" both data files' own headers explicitly forbid.
- The already-built, correctly-scoped mechanism for this is `verification_scope.project_gates`
  (declared per consuming repository in its own `.claude-extensions.json`, never hardcoded into
  this shared corpus) — wired into `verify-touched.sh`'s resolution chain by task 854, with test
  coverage (Case M/O in `test-verify-touched.sh`), but **not yet wired into, or even documented
  as the answer for, `verify-deploy.sh --gate8-touched`** nor surfaced anywhere in the nix
  extension's own rule/context tree.
- Recommended re-scoped landing target: (1) document the `project_gates` declaration pattern
  — with a concrete Nix-flavored worked example — in the nix extension's own rule file
  (`agent-system/extensions/nix/rules/nix.md`'s existing "Testing and Verification" section) as
  the stated rule for what a Nix-only touched-path edit should verify; (2) align
  `verify-deploy.sh --gate8-touched`'s unmapped-path handling with the same
  `project_gates`-aware, non-full-sweep classification `verify-touched.sh` already uses, so the
  two entry points stop diverging for exactly this path class.

## Context & Scope

Task 848's description, recorded 2026-12-15T06:22:29Z, asserts that touching only `.nix` paths
in two separate consuming repositories (home-manager module files in one; `flake.nix` plus
`hosts/` files in another) caused `verify-touched.sh` to collapse to the `__FULL_SWEEP__`
sentinel because no suite-map entry matches a `.nix` path, firing a 90-suite battery to verify
three module files, and that the practical workaround observed was `verify-deploy.sh
--only-gate 4` (gate numbering that need not match this repository's own Gate 8 — the two
measured incidents were in other repositories, which may number or declare gates differently).
The description's own "Recorded Starting Position" section already flags that none of this was
independently re-verified against live code at authoring time. This round's scope was exactly
that re-verification, plus determining the correct landing target given what re-verification
found.

This task is declared dependent on task 854 ("task 848 depends on this task, not the reverse" —
854's own report, line 7). Task 854 completed and deployed earlier in this same session
(commits `d34f8bb66` through `138eb8c0d`, 2026-12-15 02:03–02:44 local time), so this round ran
against the **post-854** state of the codebase throughout.

## Findings

### Codebase Patterns

**`verify-touched.sh`'s sentinel is gone; task 854 already closed this half.** Reading
`agent-system/extensions/core/scripts/verify-touched.sh` and
`agent-system/extensions/core/scripts/lib/suite-resolver-lib.sh` directly confirms: the wrapper
`suite_resolver_resolve` calls the default basename-resolution backend ONE PATH AT A TIME,
specifically because the backend's own multi-path call escalates to the `__FULL_SWEEP__`
sentinel the moment any one path is unmappable (`suite-resolver-lib.sh`'s own header, "WHY THIS
WRAPS `suite_selection_select` RATHER THAN CALLING IT MULTI-PATH"). An unmapped path therefore
never reaches the sentinel through this entry point; it becomes `UNRESOLVED`, then is classified
by `unmapped_fallback_classify` as `NO-SUITE-BY-CLASS` (a real corpus lint that scans that path
class) or `OWED` (the bounded `--cost-class free` fallback), or, as of task 854 phase 1, as
`PROJECT-GATE` when a declared `verification_scope.project_gates` entry's `input_corpus` covers
it. If classification leaves zero real suites, zero project gates, and at least one owed path,
`verify-touched.sh` now refuses loudly (`ZERO_COVERAGE_REFUSAL_RC=3`, a `FINDING`-prefixed line)
rather than printing an indistinguishable pass — confirmed at
`.claude/scripts/verify-touched.sh:549-555`, with dedicated test coverage at Case G and Case O
in `.claude/scripts/tests/test-verify-touched.sh`.

**The sentinel is still live in a second, parallel entry point.** `verify-deploy.sh
--gate8-touched` (`.claude/scripts/verify-deploy.sh:1537-1578`) is unrelated code: it sources
`lib/suite-selection-lib.sh` directly and calls `suite_selection_select` on the touched-path set
with no TSV map pre-pass and no `unmapped-fallback-lib.sh` involvement at all. It explicitly
scans its own output for `SUITE_SELECTION_FULL_SWEEP_SENTINEL` and, on finding it, logs "falling
back to the full, unnarrowed battery" and clears `GATE8_SUITES`, causing the full battery to run
at that gate. This code is byte-identical to what it was before task 854's implementation —
confirmed by diffing task 854's own commits (`d34f8bb66` through `138eb8c0d`), none of which
touch `verify-deploy.sh`. `context/standards/repo-level-declarations.md` already names this
divergence explicitly ("Two entry points, diverging unmapped-path behavior" — see lines 259–267)
as a known, currently-accepted fact rather than a closed question: "A report describing an
'unmapped path caused a full sweep' symptom is attributable to whichever of these two entry
points actually produced the run — checking which one is in play is the first thing worth
confirming, since the fix differs by entry point." Task 848's own symptom is exactly this case.

**The suite-map data files are explicitly scoped to this repository's own shipped corpus, and
state the "no dishonest coverage" rule directly.** Both `tests/suite-selection-map.data`'s and
`tests/suite-selection-noclass.data`'s own file headers document that every row names a suite
basename confirmed to genuinely be sensitive to the path class it is paired with — e.g.
`suite-selection-noclass.data`'s header: "A row naming a lint whose own scan behavior is
PER-FIXTURE (unaffected by any real repo file's content ...) does not belong here ... Every row
below was confirmed against the named lint's own live-corpus scan scope, not merely its filename
pairing." Grepping both files for `nix` returns zero rows today, and there is no suite anywhere
in `agent-system/extensions/*/scripts/tests/` whose own live-corpus scan touches a consuming
repository's `.nix` files — confirmed by searching this corpus for any suite referencing `nix` as
part of a content scan (the only `nix`-named surfaces found are the nix extension's own
agent/skill/script files and context docs about the nix extension *itself*, none of which scan a
consuming repository's flake/home-manager content). Adding a `.nix` row pointing at any existing
suite would therefore be exactly the dishonest-coverage case both files forbid in their own
headers, independent of which entry point (gate8-touched or verify-touched.sh) the row is meant
to help.

**The correctly-scoped mechanism already exists, and is already wired into one of the two entry
points.** `verification_scope.project_gates` (schema in
`context/standards/repo-level-declarations.md`'s "The `verification_scope` Entry Schema"
section) is explicitly designed for exactly this situation: "Repository-specific gate names are
never hardcoded into this agent system; a repository that wants one declares it here." Task 854
phase 1 wired this into `verify-touched.sh`'s own resolution chain (confirmed at
`.claude/scripts/verify-touched.sh:385-444`: a touched path under a declared gate's
`input_corpus` prefix is removed from `UNRESOLVED_PATHS`, classified `PROJECT-GATE`, and the
gate's own command is invoked once per matching gate, its exit code folding into `overall_rc`),
with dedicated test coverage (Case M: a declared gate covering an otherwise-unmapped path
classifies `PROJECT-GATE` and writes no owed record; Case O: a non-covering declared gate leaves
an unrelated path's `OWED` classification and the zero-coverage refusal intact). This mechanism
is NOT wired into `verify-deploy.sh --gate8-touched` — that entry point has no notion of
`project_gates` at all — and it is not documented anywhere in the nix extension's own rule or
context tree today (confirmed: `grep -rn "verify-touched\|project_gates\|verification_scope"`
against `agent-system/extensions/nix/` returns zero hits).

**The nix extension's own existing verification guidance names the right commands but not the
right declaration surface.** `agent-system/extensions/nix/rules/nix.md`'s "## Testing and
Verification" section already states, correctly, that `nix flake check` is authoritative (and
runs `statix`/`deadnix`/`nixfmt --check`/`shellcheck` via `checks.<system>.*` flake outputs where
declared), with `nixos-rebuild build --flake .#hostname` / `home-manager build --flake .#user`
as the build-level checks. This is sound guidance for an agent's own manual verification during
implementation, but it has no connection today to the orchestrator-level automated touched-path
narrowing (`verify-touched.sh`/`verify-deploy.sh --gate8-touched`, and the composed `## Batch
Gate Deferral` directive in `orchestrate-build-dispatch.sh` that names `project_gates` entries in
its own emitted prose) — a consuming repository that has loaded the nix extension and follows
this rule's guidance manually still gets OWED-fallback noise (or, via gate8-touched, a full
sweep) from the automated mechanism, because nothing tells that repository to *also* declare
`nix flake check` as a `project_gates` entry in its own `.claude-extensions.json`.

### External Resources

No web research was needed; this is a self-contained codebase question with strong, recently-
built infrastructure already in place (`verification_scope.project_gates`,
`unmapped-fallback-lib.sh`) and a directly relevant prior research report (task 854's) already
on disk.

### Generated/Derived Companion Surfaces

None identified. `.claude-extensions.json`'s `coupled_generated_surfaces` array is absent in
this repository (confirmed: `jq '.coupled_generated_surfaces // "absent"'
.claude-extensions.json` -> `"absent"`), and no derived-artifact coupling touches
`verify-deploy.sh`, `verify-touched.sh`, `lib/suite-resolver-lib.sh`, the nix extension's
`rules/nix.md`, or `context/standards/repo-level-declarations.md`. A documentation-only change to
`rules/nix.md` plus a `verify-deploy.sh` behavior change do not force regeneration of anything.

## Recommendations

1. **Re-scope the landing target away from `tests/suite-selection-map.data`/
   `suite-selection-noclass.data` entirely.** No row added to either file can honestly cover a
   consuming repository's `.nix` content (Findings above); pursuing the task's literal original
   wording would either add a dishonest-coverage row or be a no-op that leaves the actual
   symptom (`verify-deploy.sh --gate8-touched`'s sentinel fallback) untouched.
2. **Document the `project_gates` pattern as the stated rule for a Nix-only edit**, in
   `agent-system/extensions/nix/rules/nix.md`'s existing "## Testing and Verification" section
   (deployed to `.claude/rules/nix.md`, which already carries the `paths: ["**/*.nix"]`
   frontmatter this guidance belongs under). Add a worked example declaring `nix flake check` (and
   optionally the build-level commands) as a `verification_scope.project_gates` entry in the
   consuming repository's own `.claude-extensions.json`, with `input_corpus` naming that
   repository's own actual Nix-relevant paths (e.g. `["flake.nix", "hosts/", "modules/"]` — this
   is inherently repo-specific and cannot be generalized further than a template). This closes the
   gap for `verify-touched.sh` immediately (it already honors `project_gates`) without touching
   the shared corpus's map data at all.
3. **Align `verify-deploy.sh --gate8-touched` with `verify-touched.sh`'s classification instead
   of its own direct `suite_selection_select` call.** Concretely: route `--gate8-touched`'s
   resolution through `suite-resolver-lib.sh`'s `suite_resolver_resolve` (the same function
   `verify-touched.sh` already uses), so an unmapped `.nix` path classifies `PROJECT-GATE` (when
   the consuming repository has followed recommendation 2) or `OWED`/zero-coverage-refusal
   (when it has not) — never a blind full-sweep fallback. This is the concrete fix for the
   "two entry points, diverging unmapped-path behavior" gap `repo-level-declarations.md` already
   names as a known, open fact rather than closing it only on the `verify-touched.sh` side.
   Scope note: this is a `verify-deploy.sh` change, a different file with its own settled design
   history (task 854's recommendation 4 explicitly declined to touch it, calling it "a different
   file with a different, already-settled design history" out of that task's own declared edit
   target) — it is squarely in scope for *this* task, whose whole premise is the gate8-touched
   symptom.
4. **A plan for this task should treat (2) and (3) as separable, orderable phases**, not a single
   atomic edit: (2) is a pure documentation change with no code risk; (3) is a behavior change to
   a load-bearing deploy-verification script that needs its own test-fixture coverage (modeled on
   `test-verify-touched.sh`'s existing Case M/G/O, adapted for `verify-deploy.sh
   --gate8-touched`) and a redeploy step, mirroring task 854's own four-phase shape (wire the
   mechanism, add coverage, correct asserting surfaces/docs, redeploy and confirm no drift).

## Decisions

- **This report treats the task's original "Landing target" wording as superseded**, not merely
  under-specified: adding `.nix` rows to the shared suite-map data files is not a partial or
  weaker version of the right fix, it is a different, structurally invalid fix for this path
  class (Findings, "suite-map data files" paragraph). The plan phase should write new rows
  nowhere in `tests/suite-selection-map.data`/`suite-selection-noclass.data` for this task.
- **This report recommends treating the `verify-deploy.sh --gate8-touched` alignment
  (recommendation 3) as this task's own primary deliverable**, since it is the only unresolved
  half of the "two diverging entry points" gap and is the entry point task 848's own measured
  incidents actually exercised (per task 854's independent confirmation, and this round's direct
  re-confirmation against live code). The nix-extension documentation change (recommendation 2)
  is complementary and lower-risk, not a substitute: without it, a consuming repository gets the
  *correct* refusal/OWED behavior from (3) but still has no declared gate, so it still sees
  narrowing noise until it declares one.

## Risks & Mitigations

- **Risk**: routing `--gate8-touched` through `suite_resolver_resolve` changes `verify-deploy.sh`
  Gate 8's own behavior for every caller, not only a Nix-touching one — including any existing
  caller that currently relies on the sentinel's "fall back to full sweep on any unmapped path"
  as its own (today accidental) safety net. **Mitigation**: the planning phase should enumerate
  every caller of `verify-deploy.sh --gate8-touched` (orchestrator dispatch directives, any
  documented manual invocation) before deciding whether the new classification's default
  (OWED/zero-coverage-refusal rather than full sweep) is acceptable everywhere, the same caution
  task 854's own Decisions section applied to its analogous `overall_rc` question.
- **Risk**: a worked `project_gates` example in `nix.md` that names concrete `input_corpus`
  paths (e.g. `hosts/`, `modules/`) could be read as a universal convention when it is actually
  per-repository. **Mitigation**: write the example explicitly as a template with a comment
  that `input_corpus` must name THIS repository's own actual Nix-relevant directories, not a
  fixed convention — matching how `repo-level-declarations.md` itself already frames
  `project_gates` ("declared per consuming repository, not a shared map row declared once in
  this repo for every consumer").
- **Risk**: this task and task 854 share close file territory (`verify-touched.sh` and its
  surrounding library/test/doc surfaces) even though 854 is already complete; a later
  `--gate8-touched` change could re-disturb files 854 just touched (`repo-level-declarations.md`,
  `orchestrate-build-dispatch.sh`'s directive prose, `index-entries.json`). **Mitigation**: the
  implementation phase should re-read those three files' current state (post-854) before editing,
  rather than assuming the pre-854 shape this task's own description was written against.

## Context Extension Recommendations

- **Topic**: the "two entry points, diverging unmapped-path behavior" fact is currently
  documented only in `context/standards/repo-level-declarations.md`'s prose, with no pointer from
  either entry point's own code comments back to the other.
- **Gap**: a future reader debugging a `__FULL_SWEEP__`/full-battery symptom from
  `verify-deploy.sh --gate8-touched` alone (without having read
  `repo-level-declarations.md` first) has no in-file signal that a sibling entry point
  (`verify-touched.sh`) already solved this for a declared `project_gates` repository.
- **Recommendation**: once recommendation 3 above lands (or is explicitly declined), update
  `verify-deploy.sh`'s own `--gate8-touched` header comment to cross-reference
  `verify-touched.sh`/`suite-resolver-lib.sh` by name, so the two surfaces stop silently
  diverging in a way only discoverable by reading a third file.

## Appendix

### Search queries / commands used

- `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh ... 19 848` (freshness precheck: `FRESH`)
- `diff .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/verify-touched.sh` (confirmed deployed mirror == source store)
- `grep -n "nix" .claude/scripts/tests/suite-selection-map.data .claude/scripts/tests/suite-selection-noclass.data` (zero hits)
- `grep -rn "verify-touched\|project_gates\|verification_scope" agent-system/extensions/nix/` (zero hits)
- `git log` / `git show --stat` on task 854's commits (`d34f8bb66`..`138eb8c0d`) to confirm
  `verify-deploy.sh` was not touched by that task
- Direct read of `.claude/scripts/verify-deploy.sh:1520-1580` (`--gate8-touched` sentinel-fallback logic, confirmed still live)
- Direct read of `.claude/scripts/verify-touched.sh` (full file), `lib/suite-resolver-lib.sh`,
  `lib/verification-scope-lib.sh`, `context/standards/repo-level-declarations.md`
- `grep -n "Case M\|Case O\|PROJECT-GATE" .claude/scripts/tests/test-verify-touched.sh` (confirmed existing test coverage)

### References

- `specs/854_verify_touched_zero_suite_gate_map/reports/01_zero_suite_gate_map_research.md` —
  the directly on-point prior research, independently re-confirmed against live post-854 code by
  this round rather than taken on trust
- `agent-system/extensions/core/scripts/verify-deploy.sh:1520-1580`
- `agent-system/extensions/core/scripts/verify-touched.sh`
- `agent-system/extensions/core/scripts/lib/suite-resolver-lib.sh`
- `.claude/context/standards/repo-level-declarations.md` ("Two entry points, diverging
  unmapped-path behavior")
- `agent-system/extensions/nix/rules/nix.md` ("## Testing and Verification")
