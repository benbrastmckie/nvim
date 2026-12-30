# Research Report: Task #940

**Task**: 940 - Fix the slice-series merged-slice validation bind
**Started**: 2026-12-29T23:48:00Z
**Completed**: 2026-12-30T00:00:00Z
**Effort**: Small (one check function, one test fixture, two doc corrections)
**Dependencies**: None
**Sources/Inputs**:
- `agent-system/extensions/git/scripts/slice-series.sh` (5332 lines, read in the four relevant regions)
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` (fixture helpers, the existing `glob_empty` case)
- `agent-system/extensions/git/commands/slice.md` (STEP 6's re-cut arm)
- `agent-system/extensions/core/context/standards/repo-level-declarations.md`
- `specs/.orchestration/slices/master-origin.json` (this repository's only live series document)
- Four synthetic sandbox probes, preserved under this task's `records/`

**Artifacts**:
- `specs/940_fix_slice_series_merged_slice_validation_bind/reports/01_merged-slice-validation-bind.md`
- `specs/940_fix_slice_series_merged_slice_validation_bind/records/three-way-bind-probe.sh`
- `specs/940_fix_slice_series_merged_slice_validation_bind/records/remedy-b-build-stall-probe.sh`
- `specs/940_fix_slice_series_merged_slice_validation_bind/records/remedy-a-prototype.py`
- `specs/940_fix_slice_series_merged_slice_validation_bind/records/remedy-b-prototype.py`

**Standards**: report-format.md, subagent-return.md, source-store-deploy-boundary.md

## Executive Summary

- **The three-way bind is real and was reproduced mechanically**, exit-for-exit as described:
  `25 glob_empty` with the merged slice kept, `26 depends_on_unknown` with it dropped,
  `29 locked_slice_paths` with the dependent's `depends_on` edited. Probe:
  `records/three-way-bind-probe.sh`.
- **Of the two remedies the task offers, only the first is viable.** Remedy A (exempt a merged
  slice from the zero-hit `glob_empty` refusal) was prototyped and verified end-to-end: `check`
  exits 0 and `build` then builds the still-open slice on the target tip. Remedy B (let
  `ss_check_depends_on` accept a durable-merged absent target) **unblocks `check` but leaves
  `build` in a silent permanent stall** — `SLICE <id> waiting unmerged_depends_on=<dropped-id>`,
  exit 0, nothing built. Remedy B as scoped is strictly worse than the refusal it removes,
  because exit 0 reads as success. Probe: `records/remedy-b-build-stall-probe.sh`.
- **Recommended: Remedy A, keyed on the durable document's state, with a disclosure line.** One
  edit site in `ss_check_assignment_and_globs`; every downstream consumer already handles a
  declared merged slice correctly (`build` skips it by name, its `dstate` filter excludes it from
  `unmerged_deps`, `ss_check_bar` measures it at zero).
- **The remedy-A prototype passes the full existing suite**: 340 passed, 0 failed, identical to
  the unpatched baseline, run in a hermetic mirror of the `core` and `git` extensions.
- **Two companion corrections are required, not optional.** `commands/slice.md` STEP 6 asserts
  `check` "never refuses any of these three", naming dropping a merged id as one — verified false
  (26 fires). And `slice-series.sh`'s own exit-code table entry for 25 does not mention the
  exemption.
- **One premise of the dispatch did not survive re-derivation**: this repository's only live
  series document declares a single merged slice with no dependents, so the "observed on a live
  series" half could not be confirmed here. The code-level defect stands on its own.

## Context & Scope

Scope is `ss_check_assignment_and_globs`'s zero-hit refusal and its two named alternatives, plus
one covering test case. Everything below was derived against live code in the source store
(`agent-system/extensions/git/`, resolved via `.claude-extensions.json`'s
`extensions.git.source_dir`), never against the deployed `.claude/` mirror — which is byte-identical
today but is a disposable deploy artifact.

Constraint observed throughout: no probe touched the shared working tree. Several other agents are
live in this repository, so the deployed `.claude/scripts/slice-series.sh` was deliberately left
untouched even temporarily; the suite run against the prototype used a hermetic copy of the
`core` and `git` extension trees instead.

## Findings

### The bind, reproduced

A sandbox with slice `a`'s content already in the target commit and slice `b`'s content only in
the work ref, a durable document declaring `a` merged and `b` open with `depends_on: ["a"]`:

| Candidate configuration | Result |
|---|---|
| merged slice kept (candidate = durable document) | `REFUSED: glob_empty: slice 'sliceA' glob 'sliceA/*' matches zero paths of the difference`, exit 25 |
| merged slice dropped, dependent's `depends_on` kept | `REFUSED: depends_on_unknown: slice 'sliceB' depends_on unknown slice 'sliceA'`, exit 26 |
| merged slice dropped, `depends_on` edited to drop it | `REFUSED: locked_slice_paths: slice 'sliceB' is pushed/open/merged; its declared depends_on is immutable`, exit 29 |

Check order matters and is worth naming for the implementer: `ss_cmd_check` runs
`ss_check_assignment_and_globs` **before** `ss_check_locked_slice_paths`, which runs before
`ss_check_depends_on` (`slice-series.sh:2047-2049`, and identically at `:3115-3121` for `build`).
So configuration 1 never reaches the durable-document comparison at all.

### Codebase patterns

- **`ss_check_assignment_and_globs`** (`slice-series.sh:1345`) builds one flat glob table from a
  single `jq` pass emitting `kind\x1fowner\x1fpattern` records, where `kind` is `slice` or
  `notland`. The zero-hit loop at `:1428-1443` refuses 25 for `slice` and, for `notland`,
  records a degraded note instead. **That `notland` branch is the in-repo precedent for the
  fix**: a zero-hit `not_landing` glob was itself once a refusal and is now "a reported no-op,
  never a refusal" with an always-printed disclosure (`ss_print_degraded_notes`, `:1762`). The
  merged-slice case is the same shape of fact — a declaration that is accurate but has nothing
  left to match.
- **`build` already handles a declared merged slice correctly.** `slice-series.sh:3154` skips it
  by name (`SLICE <id> already merged; skipped`), and the dependency filter at `:3209-3213`
  excludes any dep whose `state` is `merged` from `unmerged_deps`, so a dependent builds on the
  target tip. This is why remedy A needs no second edit and remedy B needs two.
- **`_ss_plan_is_spent`** (`slice-series.sh:3888`) already reads the very fact remedy A exempts —
  "each slice's own declared paths match zero paths of the live difference ... the same fact
  `ss_check_assignment_and_globs`'s `25 glob_empty` reports per slice at check time" — and treats
  it as a legitimate retirement signal rather than a fault. The semantics remedy A needs are
  already acknowledged in the script's own prose; only the refusal has not caught up.
- **`ss_check_locked_slice_paths`** (`slice-series.sh:1598`) is the only reader of the durable
  document; it derives `specs/.orchestration/slices/<series_id>.json` from the candidate's own
  `series_id` locally. There is no shared durable-document loader or global, so keying the
  exemption on durable state needs a small helper (or a hoisted read).

### Why remedy B fails

With the merged slice dropped from the candidate, `build`'s own `dstate` lookup
(`slice-series.sh:3209`) reads `.slices[] | select(.id == $d) | .state` from the **candidate** and
gets the empty string, so the dangling dep lands in `unmerged_deps`. `ss_resolve_unmerged_base`
(`:2902`) then looks for that id's `.commit`, also in the candidate, finds nothing, and returns
`waiting`. Measured output on the remedy-B prototype:

```
SLICE sliceB waiting unmerged_depends_on=sliceA
exit=0
```

`status` reports the same condition as `base_state=waiting`. Making remedy B work therefore needs
the identical durable-document fallback at **three** sites — `ss_check_depends_on` (`:1865`),
`build`'s `dstate` filter (`:3209`), and `status`'s equivalent (`:3598`) — and missing any one of
them fails silently at exit 0. Remedy A needs one site and fails loudly if wrong.

### Generated/Derived Companion Surfaces

- `.claude/scripts/slice-series.sh` — the deployed mirror of the edited script, regenerated by
  the extension loader / `deploy-headless.sh` from `extensions.git.source_dir`. Verified
  byte-identical to the source today (`diff -q`). Wholly regenerated; no hand-authored region.
- `.claude/scripts/tests/test-slice-series.sh` — same relationship for the test file.
- `.claude/commands/slice.md` — same relationship for the command-text correction below.
- `.claude-extensions.json` declares **no** `coupled_generated_surfaces` array, so the advisory
  manifest consult is a no-op here; the three surfaces above were found by reading the manifest's
  `installed_files` and the source/deploy boundary rule directly.
- No contract golden, lint fixture, or generated table references exit code 25 or the
  `glob_empty` reason string outside the script, its test file, and the two prose documents named
  under Risks below. Search patterns: `grep -rn "glob_empty" --include=*.sh --include=*.md
  agent-system/` (7 hits, all accounted for) cross-checked with `grep -rn "depends_on_unknown"`
  and a scan of `commands/slice.md` for `merged`.

## Recommendations

1. **Implement remedy A in `ss_check_assignment_and_globs`.** Emit the slice's state as part of
   the existing `jq` glob-table pass (a third `kind` value, e.g. `slice_merged`, keeps the change
   to one enumeration and one branch), treat it as an ordinary slice owner everywhere the
   partition checks 23/24 consult `kind`, and skip only the zero-hit `25 glob_empty` refusal for
   it. The prototype that does exactly this is preserved at `records/remedy-a-prototype.py`; it
   passes all 340 existing cases and the end-to-end check-then-build probe.

2. **Key the exemption on the durable document's state, not the candidate's.** The candidate's
   own `state` is self-declared and, per the `ss_check_locked_slice_paths` constraint recorded in
   this session's memory context, is *not* compared against the durable document at all — a
   re-drafted candidate that resets `state` to `proposed` passes 29 and would then lose the
   exemption and refuse 25 again, reopening the bind by a different door. The durable document is
   already D9's authority on locked-ness and should be its authority here too. Factor
   `ss_check_locked_slice_paths`'s durable-path derivation (`:1600-1606`) into a small shared
   helper rather than duplicating the four lines.

   *Scope note, stated rather than assumed*: the prototype verified above keys on the candidate's
   state, because that is the configuration the live bind presents (the candidate IS the durable
   document). The durable-keyed variant is the same one-branch change with a different state
   source and was not separately run against the suite — the implementer should re-run it.

3. **Disclose the exemption; do not silently swallow it.** Follow `not_landing`'s own precedent
   and print one line per exempted zero-hit glob, so `check`'s output still says that a declared
   glob matched nothing and why it was not a fault. Today the prototype's `check` output names
   the merged slice only as a zero-measurement `SLICE sliceA files=0 lines=0` row, which does not
   say that a declared glob went unmatched.

4. **Correct `commands/slice.md` STEP 6 in the same change.** Its claim that `check` "never
   refuses any of these three" — the three being an ordinary re-cut, dropping a merged id, and
   the narrow deletion-superset allowance — is false for the second: dropping a merged id whose
   dependent still declares it refuses 26. With remedy A landed, the correct guidance inverts:
   **keep** a merged slice declared rather than dropping it. This matters because the task
   description cites the drop as "the documented remedy"; leaving the text uncorrected leaves the
   next operator walking into 26.

5. **Update the `25 glob_empty` entry in the script's own exit-code table** (`:569-574`) to name
   the merged-slice exemption, alongside the `old_path_claims` exemption already documented
   there, and extend `ss_check_assignment_and_globs`'s doc comment.

6. **Test coverage — two cases, sited beside the existing `glob_empty` case** (`test-slice-series.sh:369-375`):
   - *Narrow contrast*: the existing fixture with `.slices[0].state = "merged"` added to the same
     `jq` that gives it a zero-hit glob. Same document, one field flipped, exit 25 becomes exit 0.
     Reads as a direct inverse of the case above it.
   - *End-to-end bind regression*: a new fixture repo (slice A's content in the base/target
     commit, slice B's only in the work commit) plus a durable document at
     `specs/.orchestration/slices/s1.json` declaring A merged and B open with `depends_on: ["A"]`;
     assert `check` exits 0 **and** `build` reports the open slice built rather than `waiting`.
     Without the build half, remedy B would pass this test too — which is precisely the failure
     mode the build assertion exists to catch. `records/three-way-bind-probe.sh` is the working
     fixture to adapt; the suite's own `make_repo`/`base_doc` helpers do not produce it, since
     both put every slice's content in the work commit.

## Decisions

- **Remedy A over remedy B**, on mechanical grounds rather than taste: B does not reach a
  buildable state, and making it do so needs three coordinated edits whose failure mode is a
  silent exit-0 stall.
- **Research probes were kept out of the shared working tree.** With other agents live in this
  repository, the deployed script was not patched even temporarily; the prototype suite run used a
  hermetic 23 MB mirror of the `core` and `git` extension trees, which was first confirmed to
  reproduce the 340-pass baseline unpatched before the patch was applied.
- **The dispatch's stale-premise instruction was honoured rather than noted**: the live-series
  claim was checked against `specs/.orchestration/slices/` and is reported as unconfirmed below,
  not carried forward as established.

## Risks & Mitigations

- **`narrow` produces the unvalidatable configuration on its own, and remedy A does not fix it.**
  Verified: run against a series with a merged slice, `slice-series.sh narrow` reports
  `omitted_slices: ["sliceA"]` and strips that id from the remaining slice's `depends_on`
  (`slice-series.sh:2424` does the strip by construction). That output is configuration 3, which
  refuses 29 whenever the remaining slice is locked. Remedy A fixes re-checking and rebuilding the
  durable document; it leaves `narrow`'s own output unvalidatable for this series shape.
  *Mitigation*: out of scope for this fix as written, but it should be filed — the honest framing
  is that remedy A closes the bind on the path the operator reaches through STEP 6, not on every
  path that can produce the configuration. Recommended follow-up: have `narrow` retain a
  durable-merged slice instead of omitting it, which composes with remedy A rather than needing
  remedy B's three-site change.
- **A candidate can self-exempt by falsely declaring `state: "merged"`** if the exemption is keyed
  on candidate state. *Mitigation*: recommendation 2 (key on the durable document). Note this
  hazard is not new — a candidate falsely claiming merged is already skipped by `build` today —
  but keying on the candidate would add a second place it pays off.
- **A merged slice whose globs match a non-zero number of paths is unaffected and still silently
  dropped by `build`.** If the work ref carries further edits to a merged slice's own paths, those
  paths are assigned to a slice `build` skips, so they land in no slice. *Mitigation*: none needed
  here — the exemption fires only at zero hits, so it neither creates nor widens this case. Flagged
  because a reader of the new exemption may reasonably wonder whether it does.
- **`repo-level-declarations.md:778-787`** states the repair direction for `25 glob_empty` as
  "always fixed at the candidate level, by narrowing `paths`". That stays true for a `proposed`
  slice and is now incomplete for a merged one. *Mitigation*: a one-sentence carve-out there is
  worth adding, but it is secondary to the `commands/slice.md` correction, which is actively
  misleading rather than merely incomplete.

## Context Extension Recommendations

- **Topic**: converting a check-time refusal into a reported no-op.
  **Gap**: the `not_landing` zero-hit degrade (`ss_print_degraded_notes`) and `_ss_plan_is_spent`'s
  limb 2 are two independent instances of the same judgment — "this declaration is accurate but
  has nothing left to match, which is information, not a fault" — and a third is recommended here.
  Nothing in `.claude/context/` names the pattern, so each instance re-argues it from scratch in a
  doc comment.
  **Recommendation**: a short pattern note under `context/patterns/` capturing the shape
  (exempt + always-print a disclosure line, never a silent skip), referencing all three sites.

## Appendix

### Probes (all preserved under this task's `records/`)

| File | What it establishes |
|---|---|
| `three-way-bind-probe.sh` | The 25/26/29 bind, one sandbox, three candidate configurations |
| `remedy-b-build-stall-probe.sh` | Remedy B's `check` pass and `build`/`status` stall |
| `remedy-a-prototype.py` | The one-site remedy-A patch, applied to a copy |
| `remedy-b-prototype.py` | The `ss_check_depends_on` durable-fallback patch, applied to a copy |

### Verification runs

- Unpatched suite, real source store: `340 passed, 0 failed`.
- Unpatched suite, hermetic mirror: `340 passed, 0 failed` (mirror fidelity confirmed).
- Remedy-A-patched suite, hermetic mirror: `340 passed, 0 failed`.
- Remedy-A `check` on the bind sandbox: exit 0, `assigned=1 unassigned=0 in_two_slices=0`.
- Remedy-A `build` on the bind sandbox: `SLICE sliceA already merged; skipped` /
  `SLICE sliceB built commit=... base_commit=<target> base_slice=-`.

### Key source locations

| Location | Role |
|---|---|
| `agent-system/extensions/git/scripts/slice-series.sh:1345` | `ss_check_assignment_and_globs` — the edit site |
| `agent-system/extensions/git/scripts/slice-series.sh:1428-1443` | the zero-hit loop and its `notland` precedent |
| `agent-system/extensions/git/scripts/slice-series.sh:1598-1606` | `ss_check_locked_slice_paths`, the only durable-document reader |
| `agent-system/extensions/git/scripts/slice-series.sh:1841-1877` | `ss_check_depends_on` — remedy B's site |
| `agent-system/extensions/git/scripts/slice-series.sh:3154` | `build`'s already-merged skip |
| `agent-system/extensions/git/scripts/slice-series.sh:3209-3213` | `build`'s merged-dependency filter |
| `agent-system/extensions/git/scripts/slice-series.sh:569-574` | the `25 glob_empty` exit-code table entry |
| `agent-system/extensions/git/scripts/tests/test-slice-series.sh:369-375` | the existing `glob_empty` case |
| `agent-system/extensions/git/commands/slice.md:814-828` | STEP 6's incorrect "never refuses any of these three" |
