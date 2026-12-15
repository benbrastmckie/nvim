# Research Report: Task #854

**Task**: 854 - Stop verify-touched.sh passing silently when it selects no suites
**Started**: 2026-12-15T07:56:00Z
**Completed**: 2026-12-15T08:30:00Z
**Effort**: medium
**Dependencies**: None (848 depends on this task, not the reverse)
**Sources/Inputs**: Codebase (`agent-system/extensions/core/scripts/verify-touched.sh`,
`scripts/lib/{suite-resolver-lib.sh,suite-selection-lib.sh,unmapped-fallback-lib.sh,
verification-scope-lib.sh}`, `scripts/verify-deploy.sh`, `scripts/orchestrate-batch-gate.sh`,
`scripts/orchestrate-build-dispatch.sh`, `context/standards/repo-level-declarations.md`,
`specs/central-errors.jsonl`, `specs/TODO.md` task 848)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The described "0 suites selected, 5 paths OWED-NOT-PAID, reads as a pass" symptom is real and
  reproduces today, grounded against `verify-touched.sh:379-442` and
  `unmapped-fallback-lib.sh:141-168`: an UNRESOLVED path with no map row and no class row becomes
  `OWED`, the run executes only the generic `--cost-class free` fallback battery, and the overall
  exit code is 0 as long as that generic battery happens to pass — regardless of whether anything
  that actually exercises the owed path ever ran.
- The root cause is a genuine **structural gap**, not a cosmetic wording issue:
  `verification_scope.project_gates` — the repo-level declaration schema built exactly for "the
  consumer repository's OWN declared project-specific gates... anything outside the deploy tree's
  own shell suites" — exists and is documented, but `verify-touched.sh` never reads it.
  `scripts/lib/verification-scope-lib.sh`'s own header states plainly: "`scripts/verify-touched.sh`
  (the entry point; reads (a)-(d))" — `project_gates` is reader (f), consulted only by
  `orchestrate-build-dispatch.sh`'s prose-composed `## Batch Gate Deferral` directive, which is
  advisory guidance for a dispatched agent to act on by judgment, never a mechanical check inside
  `verify-touched.sh` itself.
- A second, deeper finding, re-derived rather than assumed: the "owed, never forgiven" ledger's
  own discharge condition (`orchestrate-batch-gate.sh:561-565`) fires on *any* clean, full-scope,
  non-dry-run batch-gate close, regardless of whether that close's command (`verify-deploy.sh`, or
  a declared `closing_gate`) has any power to re-verify the specific owed path. For a consuming
  project's own custom gate scripts with no declared `closing_gate`, the debt is marked
  `discharged_ts` by a run that never touched the path at all — the safety net the ledger is
  supposed to provide does not actually hold for exactly the path class this task is about.
- A third finding directly bears on the mandatory batching with task 848 (nix suite mapping):
  848's own description names the `__FULL_SWEEP__` sentinel and a "90-suite battery" as its
  measured symptom, but re-derivation against the live code shows `verify-touched.sh` cannot
  produce that outcome any more (task 650 replaced it with the identical OWED-NOT-PAID path this
  task's own symptom uses). The sentinel-to-full-sweep collapse still lives, but in a *different*,
  older entry point — `verify-deploy.sh --gate8-touched` (`verify-deploy.sh:1537-1578`), which
  calls `suite_selection_select` directly and never consults `suite-resolver-lib.sh` or
  `unmapped-fallback-lib.sh` at all. 848's description is most plausibly describing that path, not
  `verify-touched.sh`'s current behavior — but see "Decisions" below for what this does and does
  not change about the batching requirement.
- Recommended fix direction (see Recommendations): wire `verification_scope_project_gates` into
  the resolution chain (`suite-resolver-lib.sh` or `verify-touched.sh` itself) as a third
  classification source ahead of OWED, AND independently harden the verdict so a fully-OWED
  selection is reported with a visibly distinct, loud disposition rather than the plain
  "touched-path run complete" pass line — the two are complementary, not alternatives, because the
  gate-map wiring alone does not fix the case where nobody declared `project_gates` at all.

## Context & Scope

Researched whether `verify-touched.sh`'s behavior on a zero-suite, OWED-only selection matches
the dispatch's measured description, what the actual code path is, whether a declared
per-project gate map already exists anywhere in this system (it does, but disconnected), and
whether the stated batching rationale with task 848 holds up against the current code rather than
against the symptom description as originally written.

Out of scope: actually implementing a fix (this is a research dispatch only); researching task
848's own fix in depth (covered only to the extent needed to assess the shared-territory claim,
since 848 is dependency-blocked on 854 and not dispatched this cycle).

## Findings

### Codebase Patterns

**Current OWED-NOT-PAID mechanics (`verify-touched.sh` + `unmapped-fallback-lib.sh`, built by
task 650).** `suite_resolver_resolve` (`suite-resolver-lib.sh:198-289`) resolves each touched path
through the default basename backend plus an explicit TSV map pre-pass
(`scripts/tests/suite-selection-map.data`), then a declared `resolver.command` backend if one
exists. Anything left `UNRESOLVED` is handed to `unmapped_fallback_classify`
(`unmapped-fallback-lib.sh:141-168`), which checks a second TSV
(`scripts/tests/suite-selection-noclass.data`) for a lint-suite match (`NO-SUITE-BY-CLASS`) and,
failing that, emits `OWED` plus a durable `records/full-sweep-owed.jsonl` row. `verify-touched.sh`
then runs `MAIN_SUITES` (resolved + no-class suites) if non-empty, and separately runs the OWED
fallback via `run-all.sh --cost-class free` if any OWED paths exist
(`verify-touched.sh:423-432`). The final verdict (`verify-touched.sh:441-445`) sets
`overall_rc` from whichever of those two `bash` invocations ran, and is silent about the
*composition* — "0 suite(s) selected, 5 owed" is printed in the pass-line text, but the exit code
is identical to a run that resolved real suites for every path.

**`verification_scope.project_gates` already exists and already matches the deliverable's "(a)
declared per-project gate map" almost verbatim, but is wired to the wrong consumer.**
`context/standards/repo-level-declarations.md`'s `## The verification_scope Entry Schema`
describes `project_gates[]` as `{name, command, input_corpus, accepts_paths}` — "the consumer
repository's OWN declared project-specific gates ... anything outside the deploy tree's own shell
suites" — precisely the shape needed for "this project's own gate scripts." It is read by exactly
one production consumer today: `orchestrate-build-dispatch.sh`'s composed `## Batch Gate
Deferral` directive (lines ~1181-1327), which prints each declared gate's name/command/corpus
into a dispatched agent's own prompt as a "third narrowing form" the agent may choose to run by
hand. `verification-scope-lib.sh`'s own header is explicit that `verify-touched.sh` reads only
readers (a)-(d) (`tree_roots`, `project_suite_roots`, `resolver.command`, `resolver.compose`) —
`project_gates` (reader f) and `closing_gate` (reader e) are never read by `verify-touched.sh`
itself. This is the structural gap: the declaration surface the deliverable needs already exists,
it is simply invisible to the one mechanical resolver that classifies a touched path as OWED.

**The once-per-batch "never forgiven" safety net does not actually hold for this path class.**
`orchestrate-batch-gate.sh:539-573` discharges every open `full-sweep-owed.jsonl` row for a task
the moment `gate_exit_code -eq 0 && dry_run != "true" && bg_scope == "full"` — i.e. the next clean,
unnarrowed close, full stop. That close runs `verify-deploy.sh` (this agent system's own deploy-
tree battery) unless the repository declares a `closing_gate`. Neither `verify-deploy.sh` nor an
undeclared `closing_gate` has any way to re-exercise a consuming project's own custom gate
scripts. Re-reading the discharge condition confirms it is keyed to "a full, clean close
happened," never to "the owed path was actually re-verified" — so for exactly the path class this
task is about (a project's own gates, outside this system's own suite corpus, with no declared
`closing_gate`), the debt is marked paid by a check that could not possibly have paid it. The
measured incident (`cen_1797170088198_19bf9e`, see below) shows the working operator already knew
this and ran the project's own gates "directly and individually instead" — i.e. the actual
coverage in that incident happened entirely out-of-band, not through either of this system's two
built-in discharge mechanisms.

**848's stated symptom does not reproduce through the current `verify-touched.sh`.**
`suite-resolver-lib.sh`'s own header states directly (lines 11-17) why it was built: the OLD
`suite_selection_select` escalates a WHOLE multi-path call to the `__FULL_SWEEP__` sentinel the
moment one path is unmappable, and the wrapper calls it one path at a time specifically "so one
new/unmapped file in a touched set never drowns out the real suites" — i.e. task 650 already
eliminated the sentinel from `verify-touched.sh`'s own call chain entirely.
`_srl_default_resolve_one` (`suite-resolver-lib.sh:101-130`) checks `suite_selection_unmapped`
first and falls through to the TSV map lookup *without ever calling* `suite_selection_select` for
an unmapped path, so the sentinel can never reach `verify-touched.sh`'s caller. An unmapped `.nix`
path today classifies exactly like an unmapped project-gate path: `UNRESOLVED` -> `OWED-NOT-PAID`
-> the small `--cost-class free` fallback, never a 90-suite battery. The sentinel *is* still live,
but in a separate, older entry point: `verify-deploy.sh --gate8-touched`
(`verify-deploy.sh:1537-1578`) calls `suite_selection_select` directly (no TSV map pre-pass, no
`unmapped-fallback-lib.sh`), detects `SUITE_SELECTION_FULL_SWEEP_SENTINEL` in its output, and on
finding it, explicitly falls back to the complete, unnarrowed battery
(`verify-deploy.sh:1567-1569`). 848's own description names the exact workaround
("`verify-deploy.sh --only-gate 4`") consistent with this being the path that was actually
exercised, not `verify-touched.sh`.

Re-derivation detail for the "Recorded Starting Position" obligation: task 650's commits
(`b618b3352`, `f7b9d2ce8`) landed 2026-11-18, roughly four weeks before task 848 was created
(2026-12-15). Task 848's description was not re-verified against the current `verify-touched.sh`
before being recorded — its citation of `__FULL_SWEEP__` and a "90-suite battery" is accurate
evidence of a real, reproducing defect, but attributes it to the wrong script.

**Both files' declared scope is self-limiting in a way that forecloses the "add rows to the TSV
map" fix for either task.** `scripts/tests/suite-selection-map.data` and
`suite-selection-noclass.data` both document themselves (in their own file headers) as covering
`agent-system/extensions/...` paths — this repository's own shipped suite corpus. A consuming
repository's `.nix` home-manager modules, or its own custom gate scripts, are neither; there is no
generic suite in this agent system that could ever validate them. This means 848's own literal
"Landing target: suite-map entries covering .nix paths" is very likely also mis-scoped: a `.nix`
glob row in this repo's own map would only ever matter if it also solved the gate8-touched
sentinel path, which it structurally cannot (confirmed above: `suite_selection_select` does not
read `suite-selection-map.data` — only `suite-resolver-lib.sh`'s own pre-pass does). Both tasks'
real fix converges on the SAME declaration surface this project already has for exactly this
situation: `verification_scope.project_gates`, declared per consuming repository, not a shared
map row declared once in this repo for every consumer.

### External Resources

No web research was needed; this is a self-contained codebase defect with strong existing
infrastructure (`verification_scope`, `unmapped-fallback-lib.sh`) already built by prior tasks.

### Generated/Derived Companion Surfaces

None identified. `.claude-extensions.json`'s `coupled_generated_surfaces` array is absent in this
repository (confirmed: `jq '.coupled_generated_surfaces // "absent"' .claude-extensions.json` ->
`"absent"`), and no other derived-artifact coupling touches
`scripts/verify-touched.sh`/`scripts/lib/unmapped-fallback-lib.sh`/
`context/standards/repo-level-declarations.md`.

## Recommendations

1. **Wire `verification_scope_project_gates` into the resolution chain as a third classification
   source, ahead of OWED.** The natural seam is `suite-resolver-lib.sh`'s `suite_resolver_resolve`
   (or a thin addition inside `verify-touched.sh` itself, right before the
   `unmapped_fallback_classify` call): for each `UNRESOLVED` path, check whether it matches a
   declared `project_gates[].input_corpus` prefix; if so, emit a new disposition (e.g.
   `PROJECT-GATE <path> <name>`) instead of handing it to `unmapped_fallback_classify`, and have
   `verify-touched.sh` actually invoke the matched gate's `command` (respecting `accepts_paths`,
   same contract `orchestrate-build-dispatch.sh`'s directive already documents) as part of its own
   run, folding its exit code into `overall_rc`. This closes the gap at its root: a project that
   declares its own gates gets real, automatic coverage instead of a generic fallback that cannot
   possibly exercise them, and the once-per-batch discharge hazard becomes moot for these paths
   because they never become OWED in the first place.
2. **Independently, hold the structural-correctness recommendation above to its own re-derivation
   obligation before landing it**: whether widening `project_gates` matching into a glob-free
   substring/prefix test (the shape `input_corpus` already uses) measurably changes which currently-
   OWED paths resolve, and whether any currently-declared `project_gates` entry (none exist in
   this repository today — it is a schema with no live declarer yet) would behave differently under
   the new matching path, should be checked against a live corpus once any consuming repository
   actually declares one, rather than assumed correct from the schema alone.
3. **As a backstop, make a fully-OWED selection loudly distinct in `verify-touched.sh`'s own
   verdict**, independent of recommendation 1 — because recommendation 1 only helps a repository
   that actually declares `project_gates`; an undeclared repository (today: all of them) still
   needs the "0 suites selected, N owed" case to be impossible to mistake for a real pass. Concretely:
   when `MAIN_SUITES` is empty and `OWED_PATHS` is non-empty, print a `FINDING`-prefixed line (the
   same convention `verify-touched.sh`'s own preflight already uses) stating that zero real
   coverage ran this invocation and naming the owed paths, without necessarily changing
   `overall_rc` (changing the exit code is a bigger, separable decision — see Decisions below for
   why this report does not resolve it).
4. **Separately flag the discharge-condition gap to whoever owns `orchestrate-batch-gate.sh`'s
   ledger semantics** (out of this task's own file territory, per the dispatch's declared edit
   target of `agent-system/extensions/core/`'s `verify-touched.sh`/map data — `orchestrate-
   batch-gate.sh` is in scope for this extension but is a different file with a different,
   already-settled design history): the discharge condition at `orchestrate-batch-gate.sh:561-565`
   marks an owed row paid on "a full close happened," never on "the owed path was actually
   re-verified." This is a real latent defect independent of 854's own deliverable, worth a
   follow-up task rather than folding into this one's scope.
5. **For task 848 specifically** (not actioned here, since it is dependency-blocked on this task
   and not this dispatch's own target): its description should be corrected before planning
   begins to name `verify-deploy.sh --gate8-touched`'s sentinel-to-full-sweep collapse
   (`verify-deploy.sh:1537-1578`) as the actual reproducing mechanism, rather than `verify-
   touched.sh`, and its "Landing target" should be re-scoped toward a `project_gates`-shaped
   declaration (a consuming NixOS/home-manager repository declaring its own `nix flake
   check`/`home-manager build` as a `project_gates` entry) rather than `.nix` rows in this
   repository's own shared `suite-selection-map.data`, for the reason given in Findings: that map
   is scoped to this repository's own shipped suite corpus and cannot validate an external
   consumer's Nix config regardless of how many rows it gains.

## Decisions

- **This report recommends the gate-map wiring (recommendation 1) as the primary fix, with the
  loud-refusal backstop (recommendation 3) as a complementary, not competing, second change** —
  not an either/or as the dispatch's deliverable line poses it. Reasoning: the gate-map wiring
  alone does nothing for the (today: universal) case where no repository has declared
  `project_gates` yet; the loud-refusal change alone does nothing to give a declaring repository
  real automatic coverage instead of a generic fallback. Both were measured against the same two
  incidents and both close a real, distinct piece of the gap.
- **This report does not decide whether the loud-refusal change should also flip `overall_rc` to
  non-zero.** That is a behavior change with consequences for every existing caller of
  `verify-touched.sh` (including the `orchestrate-build-dispatch.sh` directive's own prose, which
  currently treats a clean OWED-only run as an acceptable scoped discharge) and belongs in the
  planning phase, where the full caller list can be enumerated and a decision made with that
  enumeration in hand, rather than asserted here from code reading alone.
- **This report leaves task 848's own description correction to that task's own research
  dispatch** rather than editing it directly: 854's own dispatch instructs edits to land under
  `agent-system/extensions/core/` as the source store, and a correction to 848's task description
  in `specs/state.json`/`TODO.md` is a different task's own artifact, out of this dispatch's
  declared edit target. The finding is recorded here so the batching/planning step sees it before
  either task's plan is written.

## Risks & Mitigations

- **Risk**: implementing recommendation 1 without a live `project_gates` declarer anywhere in
  this repository's own corpus means the new code path is untested against a real declaration
  until a consuming repository adopts it. **Mitigation**: the implementation phase should add a
  test fixture (modeled on `test-verify-touched.sh`'s existing Case G for OWED) that declares a
  synthetic `project_gates` entry and asserts the new disposition, rather than relying on
  production use as the first test.
- **Risk**: folding a `project_gates` command's own exit code into `verify-touched.sh`'s
  `overall_rc` changes what counts as "the touched-path run failed," which could surface in CI/
  batch-gate contexts not anticipated here. **Mitigation**: scope to the planning phase, with the
  full caller enumeration recommendation above.
- **Risk**: correcting 848's premise (recommendation 5) without actually editing that task risks
  the correction being lost if the batching note is read literally ("DO NOT RUN ALONE") and both
  tasks are dispatched together on 848's uncorrected premise. **Mitigation**: this report is
  itself the durable record task 848's own research dispatch (or its planning phase) should read
  before accepting 848's description at face value.

## Context Extension Recommendations

- **Topic**: the two-tier sentinel/narrowing split (`verify-touched.sh` vs. `verify-deploy.sh
  --gate8-touched`) is not documented anywhere as a named pair of parallel mechanisms with
  diverging unmapped-path behavior.
- **Gap**: a future reader investigating "why did an unmapped path cause a full sweep" has no
  single page pointing out that the answer depends on which of the two entry points was used, and
  that only one of them (`verify-touched.sh`) was ever upgraded to the classified OWED/NO-SUITE-BY-
  CLASS fallback.
- **Recommendation**: `context/standards/repo-level-declarations.md`'s `verification_scope`
  section (or a new short note beside `scripts/verify-deploy.sh`'s own `--gate8-touched` flag
  documentation) should name both entry points side by side and state explicitly that
  `--gate8-touched` still uses the pre-650 sentinel-to-full-sweep behavior, so a future defect
  report is attributed to the right file on the first pass.

## Appendix

### Search queries / commands used

- `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh ... 2 854` (freshness precheck: FRESH)
- `grep -rn "WEoMN3\|BDJ3eO" specs/` -> located both issue entries in `specs/central-errors.jsonl`
- `git log --oneline -- scripts/lib/unmapped-fallback-lib.sh scripts/verify-touched.sh` ->
  `b618b3352`, `f7b9d2ce8` (task 650, landed 2026-11-18)
- `jq -r '.active_projects[] | select(.project_number==848) | .description' specs/state.json`
- `grep -rn "__FULL_SWEEP__" agent-system/` -> confirmed sentinel still lives in
  `suite-selection-lib.sh`, `verify-deploy.sh`, `validate-artifact.sh`; confirmed absent from
  `verify-touched.sh`'s own call chain
- `jq -c '.coupled_generated_surfaces // "absent"' .claude-extensions.json` -> `"absent"`

### References

- `agent-system/extensions/core/scripts/verify-touched.sh` (lines 1-101 header, 379-447 OWED/
  verdict logic)
- `agent-system/extensions/core/scripts/lib/unmapped-fallback-lib.sh` (full file)
- `agent-system/extensions/core/scripts/lib/suite-resolver-lib.sh` (full file)
- `agent-system/extensions/core/scripts/lib/verification-scope-lib.sh` (lines 60-96, 193-231)
- `agent-system/extensions/core/scripts/verify-deploy.sh` (lines 1530-1589)
- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` (lines 539-573)
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` (lines 1171-1345)
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` (`## The
  verification_scope Entry Schema`, `## Decisions Settled`)
- `specs/central-errors.jsonl` lines 7166, 7504 (`cen_1797023351794_2c531f`,
  `cen_1797170088198_19bf9e`)
- `specs/TODO.md` task 848 description (lines 507-514)
