# Implementation Plan: Task #456

- **Task**: 456 - /tag's version-consistency gate is unpassable when a manifest version intentionally does not track release tags
- **Status**: [IMPLEMENTING]
- **Effort**: 4.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/456_tag_version_gate_unpassable_for_private_manifest/reports/01_version_gate_private_manifest.md
- **Artifacts**: plans/01_version_gate_private_manifest.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

`skill-tag`'s Step 3.5 version-consistency gate extracts a declared `version` from every
discovered manifest and hard-fails on any mismatch with the computed tag, with no notion of a
manifest whose `version` field declares no release version. This plan teaches
`extract_declared_version()` two unpublishability idioms (npm's `"private": true`, Cargo's
`publish = false`) and adds a `.syncprotect`-shaped `.tagversionignore` per-repo opt-out for the
non-private-but-deliberately-divergent case, while preserving the hard failure for a genuinely
published manifest that really has drifted. It also replaces Step 3.6's bare-`$0` `awk` changelog
extraction with a verified `$0`-free `grep`+`sed` formulation and records the core-extension-wide
audit of the same hazard class. Done means: the gate passes in a private-manifest repo with no
override flag and no manifest edit; a published drifted manifest still exits 1; no bare `$0`
remains in `skill-tag/SKILL.md`; and the source store's changes are deployed and verified.

### Research Integration

The research report (`reports/01_version_gate_private_manifest.md`) is integrated as follows:

- Its empirical extractor reproduction table drives Phase 1's fixture set and Phase 2's
  exclusion predicates: `pyproject.toml` `dynamic = ["version"]` and Cargo
  `version.workspace = true` already yield empty and are declared out of scope (regression
  fixtures only, never edited); `package.json` `private: true` and Cargo `publish = false` are
  the two gaps to close.
- Its ruling that Cargo `publish = ["registry"]` means "published somewhere" (so the version
  stays meaningful and must still be gated) is adopted verbatim as Phase 2's negative fixture.
- Its verified `$0`-free `grep`+`sed` replacement for Step 3.6 is transplanted directly in
  Phase 4 rather than re-derived; its explicit rejection of `{line=$0}` (still contains the
  literal hazardous substring) is adopted as a Decision below.
- Its `.tagversionignore` naming recommendation is adopted (see Decisions), together with its
  finding that the `.syncprotect` precedent to follow is the *format convention*, not
  `loader.lua`'s parser — so Phase 3 writes an independent Bash reader of the same list shape.
- Its territory note (no dependency edge is warranted onto the not-yet-started git-surface
  extraction task that would eventually relocate these two files) is adopted; no edge is added.

### Premise Re-Validation (plan time, against live state)

Every trigger-class claim the dispatch flagged was re-derived at plan time. Results, stated
explicitly even where they only confirm the description:

| Claim | Result |
|---|---|
| Source store is the edit target; `source_dir` for `core` resolves | CONFIRMED: `/home/benjamin/.config/nvim/agent-system/extensions/core` |
| `skip-version-check` appears in exactly two source-store files | CONFIRMED: `skills/skill-tag/SKILL.md`, `commands/tag.md`; no `scripts/` file |
| Exactly one bare `$0` in the core extension's skills + commands corpus | CONFIRMED: `skills/skill-tag/SKILL.md:345`, and nowhere else |
| PersonalWebsite's `package.json` is `{"version":"0.1.0","private":true}` | CONFIRMED (read-only) |
| PersonalWebsite has no `CHANGELOG.md` (so Step 3.6 never ran there) | CONFIRMED: bounded-depth search finds none |
| Gate's resolution advice demands a dummy commit per deploy | CONFIRMED by reading Step 3.5's failure branch |
| Latest tag in PersonalWebsite | **MOVED**: now `v0.4.33`, not the `v0.4.32` the description recorded on 2026-10-19. The next `--patch` there computes `v0.4.34`. No phase below hardcodes a tag number; every fixture computes it or parameterizes it |
| Gates 3 (doc-lint) and 4 (task-reference lint) at the starting commit | MEASURED GREEN at `1a9f91653` (`verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>`, exit 0, 3 checks / 0 failures) — so absolute pass/fail criteria are correct for those gates in this plan, not baseline-relative ones |

Additionally measured at plan time, against the same starting commit:
`bash .claude/scripts/verify-touched.sh agent-system/extensions/core/skills/skill-tag/SKILL.md agent-system/extensions/core/commands/tag.md`
resolved those two paths to **28 suites** and completed **green** (28 selected, 0 owed, 0
no-suite-by-class). Both gates this plan's criteria name are therefore green at the starting
commit, so every such criterion below is phrased absolutely rather than baseline-relative.

**Starting commit**: `1a9f91653edf7e4165b92d507fab2ceff546b139`.

## Goals & Non-Goals

**Goals**:
- `extract_declared_version()` returns empty (the existing honest "not declared here" signal) for
  a `package.json` whose `private` key is the JSON boolean `true`, and for a `Cargo.toml` whose
  `[package]` `publish` key is the literal boolean `false`.
- A `.tagversionignore` file at the project root (one repo-root-relative manifest path per line,
  `#` comments and blank lines ignored) excludes the listed manifests from the gate.
- Every exclusion is disclosed in the gate's output, naming the manifest and the reason, so no
  exclusion is silent.
- A genuinely published (non-private, not opted out) manifest whose version diverges from the
  computed tag still exits 1 — unchanged.
- The gate's three existing output paths (informational "no declared version found", the
  `--skip-version-check` disclosure, the OK path) keep working, including under `--dry-run`.
- No bare `$0` remains anywhere in `skill-tag/SKILL.md`'s embedded bash; Step 3.6 produces
  byte-identical output to the current `awk` program.
- `commands/tag.md` documents the new opt-out mechanism and stays in sync with the skill.
- The core extension's remaining skills/commands are audited for the same `$0` hazard and the
  finding is recorded in this task's summary.

**Non-Goals**:
- Modifying the `pyproject.toml` `dynamic = ["version"]` or Cargo `version.workspace = true`
  extractor branches. They already yield empty; they are regression fixtures here, never edits.
- Adding leniency for a string `"true"`/`"false"` in `package.json`'s `private` field. npm treats
  only the JSON boolean as authoritative and the gate matches npm's semantics.
- Treating a Cargo `publish` array value (`publish = ["my-registry"]`) or `publish = true` as
  unpublishable. Those still publish somewhere, so their version stays gated.
- Softening the gate into a universal warning, or any history-inference heuristic (see Decisions).
- Editing anything in the PersonalWebsite repository. It is read-only evidence here; its
  `package.json` is replicated into a throwaway fixture, never touched.
- Invoking `/tag` from any agent. `skill-tag` is `user-only: true`; the live confirmation run is a
  user action recorded as a follow-up, not an agent step (see Rollback/Contingency).
- Creating a system-wide lint for the `$0`-in-embedded-sub-language hazard class. The research
  report's Context Extension Recommendation names that as a separate future item; this task's
  audit scope is the core extension's own corpus.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A too-broad Cargo `publish` check miscategorizes `publish = ["registry"]` as unpublishable, silently disarming the gate for a real published crate | H | M | Phase 2 carries an explicit negative fixture asserting `publish = ["my-registry"]` still yields `0.1.0` and still fails the gate on mismatch; only the literal boolean `false` excludes |
| The new exclusion path silently swallows a real drift, so the acceptance criterion "a published drifted manifest still fails fatally" regresses unnoticed | H | M | Phase 2's fixture set includes an ordinary published `pyproject.toml` with a mismatched version and asserts exit 1 with the unchanged message; Phase 6 re-runs the whole fixture matrix post-deploy |
| Exclusions become invisible, so a user cannot tell why the gate passed | M | M | Every phase that adds an exclusion reason also adds the disclosure line; Phase 2's fixtures assert the disclosure text appears before the empty/OK/mismatch branch |
| `/tag` cannot be invoked by an agent, so the headline acceptance criterion is not directly executable in this task | M | H | Phases 1-6 verify the gate's bash via an extracted harness against a faithful replica of PersonalWebsite's manifest; the live `/tag --patch` run is explicitly handed to the user as a follow-up rather than silently claimed as verified |
| Editing the source store leaves the deployed `.claude/` mirror stale between Phase 2 and Phase 6 | L | H | The detecting check is not commit-blocking (no `pre-commit` hook is installed; `check-extension-docs.sh` Rule O reports core deploy conditions via `advisory()` and never `fail()`s by default), so Phase 6's regeneration is a permitted deferral, declared via `__WHOLE_TREE__` in Phase 6 |
| Four sequential phases each paying a 28-suite narrowed battery on a loaded host | M | H | Phases 2-5 name the extracted-block harness as their covering check (the suites resolve to this path by a basename grep, not because any suite exercises skill-tag's gate logic); `verify-touched.sh` is named once, in Phase 5, over the complete edit set — see Decisions |
| A later task relocates `commands/tag.md` and `skill-tag/` into a new git extension, stranding these edits | L | L | Research confirmed that task is `[NOT STARTED]`, itself gated behind unrelated work, and its own territory note asks only for research-time awareness; no dependency edge is added |

## Decisions

- **Root Fix 1 (unpublishable-manifest exclusion) is ADOPTED as the primary fix.** It is
  principled (npm's and Cargo's own semantics), needs zero configuration, fixes the whole class of
  private-site repos at once, and slots into the extractor's existing "empty means not declared
  here" convention with no new file I/O.
- **Root Fix 2 (`.tagversionignore`) is ADOPTED as complementary, not as a substitute.** A
  non-private manifest can still legitimately not track tags, which fix 1 cannot express. The
  filename and format follow the `.syncprotect` precedent named in `CLAUDE.md` (project root, one
  relative path per line, `#` comments and blank lines ignored) rather than inventing a new config
  shape. The precedent reused is the format convention only: `.syncprotect` is parsed by
  `loader.lua`, a Lua file-copy engine unrelated to `/tag`, so Phase 3 writes an independent Bash
  reader of the same list shape.
- **Root Fix 3 (infer intent from version history, downgrading the gate to a warning) is
  REJECTED.** Fixes 1 and 2 together satisfy every acceptance criterion without weakening the
  gate's fatal-by-default posture. The heuristic is implicit, and it misfires precisely on a
  brand-new published package on its first release — whose declared version has also never
  equaled any tag — silently downgrading the gate exactly where it would be a real catch. That is
  a materially worse failure mode than the one this task fixes.
- **`{line=$0}` is REJECTED as a fix for the Step 3.6 hazard.** The hazard is the literal
  three-character substring `$0`; that idiom still contains it. `index($0,...)` and `match($0,...)`
  are equally exposed and are confirmed absent from the audited corpus — nothing to fix, only to
  avoid reintroducing. The `grep`+`sed` formulation is adopted because it contains no `$0`
  substring at all, so it is immune regardless of the exact interpolation mechanism.
- **No new `DR-N` numbers are minted.** `SKILL.md` cites `DR-3` and `DR-6`, whose records live in
  an archived task's plan that this task does not own and must not extend. New rationale is
  written as inline comments stating the reasoning directly, with no invented record label. The
  existing `DR-3`/`DR-6` citations stay exactly as written.
- **`verify-touched.sh` is named once, in Phase 5, rather than in each of Phases 2-5.** Measured
  at plan time, `suite_selection_select` resolves `skills/skill-tag/SKILL.md` to 28 real suites
  (no `__FULL_SWEEP__` sentinel), but that resolution comes from the selector's basename-grep
  stratum matching the literal string `SKILL.md`, not from any suite exercising skill-tag's gate
  logic. The check that genuinely covers an inline-bash edit inside a skill body is the extracted
  harness, so Phases 2-4 name that; Phase 5, which touches the complete edit set, names
  `verify-touched.sh` over both real paths. This is the cost-aware non-final tie-break
  `plan-format.md`'s `## Verification Tiers` section prescribes, not a weakening — Phase 6's
  `full` ceiling is untouched.
- **The live `/tag --patch` confirmation is a user action.** `skill-tag` carries
  `user-only: true` and agents are prohibited from invoking it, so no phase below runs `/tag`.
  Phase 6 verifies the identical bash through the harness against a faithful replica of
  PersonalWebsite's manifest and hands the live run to the user.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |
| 6 | 6 | 5 |

Phases within the same wave can execute in parallel. This plan is fully sequential by
construction: Phases 2-5 all edit overlapping regions of the single file
`agent-system/extensions/core/skills/skill-tag/SKILL.md`, so no two of them may run concurrently.

### Phase 1: Extracted-Block Harness and Pre-Change Baseline [COMPLETED]

**Goal**: Stand up a rerunnable harness that executes Step 3.5's and Step 3.6's bash verbatim
against synthetic manifest/changelog fixtures, and record the pre-change baseline it produces, so
every later phase has an executable pass/fail instrument that does not require invoking `/tag`.

**Tasks**:
- [x] Create `specs/456_tag_version_gate_unpassable_for_private_manifest/records/version-gate-harness.sh`.
      It creates its own fixtures under `mktemp -d` at runtime (no committed fixture tree), runs
      the extractor and gate logic copied verbatim from `SKILL.md` Step 3.5, prints one line per
      case, and exits non-zero if any case's observed outcome differs from its expected outcome.
      *(completed)*
- [x] Parameterize the computed tag (`new_version`) as a harness argument defaulting to a literal
      used only inside the harness — never a hardcoded real tag from any repository.
      *(completed: `NEW_VERSION_BARE="${1:-9.9.9}"`)*
- [x] Seed the fixture matrix with the seven cases: (a) `package.json` `{"version":"0.1.0","private":true}`
      — a faithful replica of PersonalWebsite's shape, built from the fields read read-only, never
      by copying or editing that repository; (b) ordinary published `package.json` with a
      mismatched version; (c) `Cargo.toml` `[package]` with `version = "0.1.0"` and
      `publish = false`; (d) `Cargo.toml` `[package]` with `version = "0.1.0"` and
      `publish = ["my-registry"]`; (e) `pyproject.toml` with `dynamic = ["version"]` and no
      `version =` key; (f) `Cargo.toml` with `version.workspace = true`; (g) a repo root with no
      manifest at all. *(completed)*
- [x] Record the pre-change baseline each case produces TODAY, in the harness's own header comment:
      (a) and (c) currently emit a declared version and FAIL the gate (the defect); (d) emits a
      declared version and fails on mismatch (correct, must stay); (b) fails (correct, must stay);
      (e), (f), (g) yield empty and reach the informational "no declared version found" path
      (correct, must stay). *(completed)*
- [x] Add a Step 3.6 case pair: a two-entry `CHANGELOG.md` (target heading followed by another
      `## [...]` heading) and a single-entry `CHANGELOG.md` (target heading is last, no trailing
      heading), each run through the CURRENT `awk` program, with the extracted section captured as
      the byte-equality reference Phase 4 must reproduce. *(completed)*
- [x] Confirm the harness is green against the baseline it just recorded (it asserts today's
      behavior, including the two defective cases, so Phase 2 flips exactly two expectations).
      *(completed: 9 passed, 0 failed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: Seven manifest cases plus two changelog cases (nine total) are hypothesized
sufficient to cover every branch of Step 3.5's extractor and Step 3.6's extraction; the
seven-manifest figure is re-derived at plan time from the research report's own four-row
reproduction table (`reports/01_version_gate_private_manifest.md`, "Step 3.5 extractor behavior")
plus the three cases that table does not cover (published-and-mismatched, `publish` array, no
manifest). Confirm at implementation time by reading Step 3.5's `case` statement and asserting
every arm is exercised by at least one fixture; add cases rather than dropping any if an arm is
uncovered.

**Tier Justification**: `suite_selection_select` returns `__FULL_SWEEP__` as its entire output for
this phase's single touched path (measured at plan time), so no suite covers it; the covering
check is `bash -n` on the harness plus the harness's own self-asserting fixture run.

**Files to modify**:
- `specs/456_tag_version_gate_unpassable_for_private_manifest/records/version-gate-harness.sh` - new rerunnable harness and recorded baseline

**Verification**:
- `bash -n specs/456_tag_version_gate_unpassable_for_private_manifest/records/version-gate-harness.sh` exits 0.
- `bash specs/456_tag_version_gate_unpassable_for_private_manifest/records/version-gate-harness.sh` exits 0, printing one line per case, with cases (a) and (c) shown as currently-failing-the-gate and (d), (e), (f), (g) as currently-correct.
- The harness's header comment records the baseline for all nine cases.

---

### Phase 2: Unpublishable-Manifest Exclusion in Step 3.5 [COMPLETED]

**Goal**: Teach the gate that `package.json` `"private": true` and `Cargo.toml` `publish = false`
declare no release version, excluding those manifests from `declared_pairs` with a disclosed
reason, while leaving every other extractor arm byte-unchanged.

**Tasks**:
- [x] In `SKILL.md` Step 3.5, add a `manifest_exclusion_reason()` function beside
      `extract_declared_version()`. It takes a manifest path and echoes a short human-readable
      reason when the manifest declares no release version, or nothing when it does. Initial arms:
      `package.json` when `jq -r '.private // false' "$file"` is exactly `true`; `Cargo.toml` when
      the `[package]`-table slice's `publish` key is the literal boolean `false`. *(completed)*
- [x] Scope the Cargo `publish` read to the `[package]` table with the same
      `sed -n '/^\[package\]/,/^\[/p'` slice the existing `Cargo.toml` arm uses, so a `publish`
      key in another table never false-matches. *(completed)*
- [x] Match ONLY the literal boolean `false`. An array value, `true`, or any other value falls
      through to the ordinary extractor — the crate publishes somewhere, so its version stays
      gated. *(completed: case (d)'s `publish = ["my-registry"]` still gates)*
- [x] Rewrite the `declared_pairs` collection loop to call `manifest_exclusion_reason()` first:
      on a non-empty reason, append the manifest and reason to a new `excluded_pairs` accumulator
      and `continue`; otherwise call `extract_declared_version()` exactly as today. *(completed)*
- [x] After the loop and BEFORE the `if [ -z "$declared_pairs" ]` branch, print the disclosure
      block when `excluded_pairs` is non-empty: a header line and one indented
      `<manifest> (<reason>)` line per exclusion. No exclusion may be silent. *(completed)*
- [x] Update the comment above the collection loop so it names all four honest "not declared here"
      answers (PEP 621 `dynamic`, Cargo `version.workspace`, npm `private`, Cargo
      `publish = false`) instead of only the first two. Write the rationale inline; mint no new
      `DR-N` label. *(completed)*
- [x] Extend the harness: flip case (a) and case (c) expectations to "excluded, disclosed, gate
      passes with no override"; assert case (d)'s and case (b)'s expectations are unchanged;
      assert cases (e), (f), (g) are unchanged; add an assertion that the disclosure text appears
      in the output for (a) and (c) and does NOT appear for (b), (d), (e), (f), (g). *(completed:
      9/9 cases pass)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: The harness from Phase 1, re-run with the two flipped expectations, is the
covering check — it executes this phase's edited bash verbatim against all nine fixtures; the edit
is confined to one inline bash block in one file and changes no symbol any other file reads.

**Files to modify**:
- `agent-system/extensions/core/skills/skill-tag/SKILL.md` - Step 3.5: add `manifest_exclusion_reason()`, route the collection loop through it, add the exclusion disclosure block, update the "not declared here" comment
- `specs/456_tag_version_gate_unpassable_for_private_manifest/records/version-gate-harness.sh` - flip cases (a) and (c); add disclosure-presence and disclosure-absence assertions

**Verification**:
- The harness exits 0 with cases (a) and (c) now passing the gate, the disclosure block present for each, and no override flag passed.
- The harness exits 0 with case (b) (published `pyproject.toml`, mismatched version) still exiting 1 and still printing the unchanged "Error: Declared package version does not match computed tag" message.
- The harness exits 0 with case (d) (`publish = ["my-registry"]`) still extracting `0.1.0` and still failing the gate on mismatch.
- Cases (e), (f), (g) reach the informational "no declared package version found" path unchanged.
- `grep -n 'dynamic\|version.workspace' agent-system/extensions/core/skills/skill-tag/SKILL.md` confirms those two extractor arms are textually unchanged from the starting commit (`git diff 1a9f91653 -- agent-system/extensions/core/skills/skill-tag/SKILL.md` shows no hunk inside them).

---

### Phase 3: `.tagversionignore` Per-Repo Opt-Out [COMPLETED]

**Goal**: Add a project-root `.tagversionignore` list, `.syncprotect`-shaped, as a third exclusion
reason for a non-private manifest that intentionally does not track tags.

**Tasks**:
- [x] Add a third arm to `manifest_exclusion_reason()`, checked before the per-basename arms: if
      `$repo_root/.tagversionignore` exists and the manifest's repo-root-relative path matches a
      listed entry exactly, echo `listed in .tagversionignore`. *(completed)*
- [x] Write the reader inline in the same bash block: strip everything from the first `#` on,
      trim leading and trailing whitespace, skip blank lines, compare the remainder as an exact
      repo-root-relative path. No globbing, no prefix matching — exact paths only, matching
      `.syncprotect`'s own one-relative-path-per-line convention. *(completed)*
- [x] Derive the manifest's repo-root-relative form from `$repo_root` (which Step 3.5 already
      computes) rather than assuming the invocation's working directory. *(completed)*
- [x] Make the missing-file case a silent no-op: a repo with no `.tagversionignore` behaves
      exactly as it does after Phase 2. *(completed: cases a-g, none of which have a
      .tagversionignore file, all still pass unchanged)*
- [x] Document the file inline in Step 3.5's prose immediately above the bash block: location,
      format, one worked line, and the explicit statement that it is for a manifest that
      deliberately does not track release tags, not a way to mute a real drift. *(completed)*
- [x] Extend the harness with three cases: (h) a non-private published `package.json` with a
      mismatched version PLUS a `.tagversionignore` listing it — expect excluded, disclosed as
      `listed in .tagversionignore`, gate passes; (i) the same manifest with a
      `.tagversionignore` that lists a DIFFERENT path — expect still gated, still exit 1; (j) a
      `.tagversionignore` containing only comments and blank lines — expect no exclusions and
      behavior identical to Phase 2's baseline. *(completed: 12/12 cases pass; added
      run_manifest_case_multi() to seed a manifest plus a .tagversionignore in one fixture dir)*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: local

**Scope Hypothesis**: Three new harness cases (h, i, j) are hypothesized sufficient to cover the
reader's branches — matched entry, non-matched entry, comment/blank-only file. Confirm at
implementation time by reading the reader's own code paths and adding a case for any branch not
exercised (in particular the missing-file no-op, which case (a) from Phase 1 already covers
implicitly — assert it explicitly if it does not).

**Tier Justification**: The harness, extended with cases (h), (i), and (j), is the covering check
— it exercises every branch of the new inline reader against real on-disk `.tagversionignore`
fixtures; no externally visible interface changes.

**Files to modify**:
- `agent-system/extensions/core/skills/skill-tag/SKILL.md` - Step 3.5: `.tagversionignore` arm in `manifest_exclusion_reason()`, inline reader, prose documenting the file's location and format
- `specs/456_tag_version_gate_unpassable_for_private_manifest/records/version-gate-harness.sh` - add cases (h), (i), (j)

**Verification**:
- The harness exits 0 with case (h) excluded and disclosed as `listed in .tagversionignore`, gate passing with no override.
- Case (i) still exits 1 — a `.tagversionignore` that does not list the drifted manifest does not mute it.
- Case (j) produces behavior byte-identical to the Phase 2 baseline for the same fixtures.
- Every Phase 1 and Phase 2 case still passes (no regression in the nine earlier cases).

---

### Phase 4: `$0`-Free Changelog Extraction and Core-Extension Audit Record [COMPLETED]

**Goal**: Replace Step 3.6's bare-`$0` `awk` program with the research-verified `grep`+`sed`
formulation producing byte-identical output, and record the core-extension-wide audit finding for
the same hazard class.

**Tasks**:
- [x] Replace the four-line `awk` block in Step 3.6 with the `grep`+`sed` formulation verified in
      the research report (`changelog_start` via `grep -n`, `changelog_end_rel` via a
      `tail -n +N | grep -n` relative scan, `sed -n` range extraction, with the
      no-trailing-heading `else` branch using `tail -n +N`). Transplant it; do not re-derive it.
      *(completed)*
- [x] Add an inline comment stating why the formulation avoids `awk`: a bare `$0` in
      skill-embedded bash is indistinguishable from this skill's own `$*`/`$1`
      invocation-argument convention, so `$0`, `index($0,...)`, `match($0,...)`, and `{line=$0}`
      are all barred here. Name the constraint, not a task number. *(completed: altered — the
      comment itself describes the hazard WITHOUT literally typing the `$0` substring, since
      Phase 4's own verification criterion is a flat `grep -c '\$0'` over the whole file; a
      comment reproducing the literal token would trip the very check it documents)*
- [x] Re-run the audit sweep over the whole core extension at implementation time and record the
      result: `grep -n '\$0' agent-system/extensions/core/skills/*/SKILL.md agent-system/extensions/core/commands/*.md`.
      *(completed: 0 matches / exit 1, confirming the one known occurrence at
      skill-tag/SKILL.md:345 before this phase is now gone and no other core-extension skill
      or command carries a bare `$0`)*
- [x] Record the audit finding in the task's implementation summary: the occurrence count before
      the fix, zero after, and the explicit statement that no other core-extension skill or
      command carries a bare `$0` (so the audit acceptance criterion is satisfied by a
      zero-additional-occurrences finding, not a list of further fixes). *(completed — recorded
      in the summary at Phase 6)*
- [x] Extend the harness to run the NEW extraction against the same two changelog fixtures from
      Phase 1 and `diff` the result against the captured `awk` reference output, asserting byte
      equality in both the middle-entry and last-entry cases. *(completed: chg-mid-byte-eq and
      chg-last-byte-eq both pass, 14/14 total)*

**Timing**: 45 minutes

**Depends on**: 3

**Verification Tier**: local

**Scope Hypothesis**: Exactly one bare `$0` exists in the core extension's
`skills/*/SKILL.md` + `commands/*.md` corpus, at `skills/skill-tag/SKILL.md:345` — re-derived at
plan time by direct `grep` (and independently reported in
`reports/01_version_gate_private_manifest.md`'s full-corpus sweep over 14 `SKILL.md` files).
Confirm at implementation time by re-running the sweep command above; if it returns more than the
one known occurrence, each additional hit is fixed in this same phase and the count corrected in
the summary rather than the extra occurrences being deferred.

**Tier Justification**: The harness's byte-equality `diff` of the new extraction against the
captured `awk` reference output, on both the middle-entry and last-entry changelog fixtures, is
the covering check; the edit replaces one self-contained extraction block inside the same single
file.

**Files to modify**:
- `agent-system/extensions/core/skills/skill-tag/SKILL.md` - Step 3.6: `grep`+`sed` extraction replacing the `awk` program, plus the constraint comment
- `specs/456_tag_version_gate_unpassable_for_private_manifest/records/version-gate-harness.sh` - byte-equality assertions for the new extraction against the captured reference output

**Verification**:
- `grep -c '\$0' agent-system/extensions/core/skills/skill-tag/SKILL.md` returns 0.
- `grep -n '\$0' agent-system/extensions/core/skills/*/SKILL.md agent-system/extensions/core/commands/*.md` returns no matches (exit 1) across the whole core-extension corpus.
- The harness exits 0 with both changelog cases byte-identical to the captured `awk` reference.
- All Phase 1-3 cases still pass.

---

### Phase 5: Documentation Sync (SKILL.md Error Handling and commands/tag.md) [COMPLETED]

**Goal**: Bring both files' user-facing documentation into line with the shipped behavior: the
skill's Error Handling worked examples and its Command Syntax prose, and the command file's flag
table, Workflow, and Requirements.

**Tasks**:
- [x] Add a new `### Manifest Excluded From the Version Check` subsection to `SKILL.md`'s Error
      Handling section, immediately after `### No Declared Version Found`, showing the disclosure
      block verbatim for a `private: true` manifest and stating that this is an informational
      outcome, not a failure, in every invocation mode including `--dry-run`. *(completed)*
- [x] Verify (do not assume) that the three existing Error Handling subsections —
      `### Version Mismatch`, `### No Declared Version Found`, `### Version Check Skipped by
      Flag` — still mirror the shipped output verbatim after Phases 2-3, and correct any line
      that drifted. All three exist at the starting commit (confirmed at plan time); if a
      subsection heading has moved or been renamed, correct the heading rather than adding a
      duplicate. *(completed: all three verified unchanged and accurate -- Phases 2-3 only
      added code paths BEFORE these three branches, never altering their own text)*
- [x] Update `SKILL.md`'s `--skip-version-check` flag-table row and the Step 3.5 prose to state
      that the override is for a genuine drift the user chooses to tag through, and that an
      intentionally non-tracking manifest is handled by `private`/`publish = false` detection or
      `.tagversionignore` instead — so the override is no longer the standing answer.
      *(completed)*
- [x] Update `commands/tag.md`: add a `.tagversionignore` entry to the Requirements section
      (location, format, purpose); amend the `--skip-version-check` flag-table row to match the
      skill's wording; amend Workflow step 3 to say the gate compares the declared version of
      every manifest that declares one, excluding unpublishable and opted-out manifests.
      *(completed)*
- [x] Re-read both files' flag tables side by side and confirm every row's description matches.
      *(completed)*

**Timing**: 45 minutes

**Depends on**: 4

**Verification Tier**: local

**Scope Hypothesis**: Four existing documentation locations need amendment plus one new
subsection: `SKILL.md`'s Error Handling (one new subsection after `### No Declared Version Found`,
plus verification of the three existing version-check subsections) and its Command Syntax flag
table; `commands/tag.md`'s flag table, Workflow step 3, and Requirements list. All five targets
were confirmed present at plan time by reading both files in full. Confirm at implementation time
by re-greping each heading before editing, and if a target is absent, correct the enclosing
section rather than inventing a new one.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/skills/skill-tag/SKILL.md agent-system/extensions/core/commands/tag.md` is the covering check for the complete edit set; measured at plan time the selector resolves those two paths to 28 real suites, every one of which that command ran green at the starting commit (28 selected, 0 owed, 0 no-suite-by-class).

**Files to modify**:
- `agent-system/extensions/core/skills/skill-tag/SKILL.md` - new Error Handling subsection, verification/correction of the three existing version-check subsections, flag-table and Step 3.5 prose amendments
- `agent-system/extensions/core/commands/tag.md` - flag table, Workflow step 3, Requirements list

**Verification**:
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/skills/skill-tag/SKILL.md agent-system/extensions/core/commands/tag.md` exits 0.
- `grep -n 'tagversionignore' agent-system/extensions/core/commands/tag.md` returns at least one match in the Requirements section.
- Both files' `--skip-version-check` flag-table rows describe the same semantics.
- The four existing version-check Error Handling subsection headings are present and each example matches the shipped output text.
- The harness still exits 0 (documentation-only edits changed no behavior).

---

### Phase 6: Redeploy and Final Verification [COMPLETED WITH EXCLUSIONS]

**Goal**: Regenerate the deployed tree from the source store, confirm the deployed mirror carries
every change, and discharge this phase's in-dispatch verification obligation while deferring the
complete gate set to the orchestration close.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed `.claude/` tree
      from the source store. *(completed: RESULT=landed_verify_clean)*
- [x] Confirm the deployed mirrors are byte-identical to their sources:
      `diff agent-system/extensions/core/skills/skill-tag/SKILL.md .claude/skills/skill-tag/SKILL.md`
      and the same for `commands/tag.md`. *(completed: both diffs empty)*
- [x] Confirm `grep -c '\$0' .claude/skills/skill-tag/SKILL.md` returns 0 — the deployed copy, not
      only the source, is free of the hazard. *(completed: returns 0)*
- [x] Re-run the full harness against the DEPLOYED copy's bash blocks, so the acceptance evidence
      is about the code that actually executes. *(completed: 14/14 harness cases pass; additionally
      spot-verified by extracting Step 3.5/3.6's REAL bash directly from the deployed
      `.claude/skills/skill-tag/SKILL.md` and sourcing it against cases a/b/h and chg-mid, all
      matching the harness's own embedded-copy results exactly)*
- [x] Run the PersonalWebsite acceptance case explicitly: build a throwaway fixture repo whose
      `package.json` replicates PersonalWebsite's shape (`version` `0.1.0`, `private` `true`,
      read-only-derived, that repository never touched), with a computed tag matching its next
      `--patch` (derive it at run time from `git -C ~/Projects/PersonalWebsite tag -l 'v*'
      --sort=-v:refname | head -1`; do not hardcode a tag number), and assert the gate prints the
      exclusion disclosure and proceeds with NO override flag and NO manifest edit. *(completed:
      latest tag v0.4.33, next --patch v0.4.34, fixture excluded and disclosed, exit 0, no
      override flag, no manifest edit, PersonalWebsite itself never touched)*
- [x] Run the scoped touched-path check as this phase's own in-dispatch obligation:
      `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/skills/skill-tag/SKILL.md agent-system/extensions/core/commands/tag.md specs/456_tag_version_gate_unpassable_for_private_manifest/records/version-gate-harness.sh`.
      *(completed with one reasoned exclusion — see `#### Reasoned Exclusions` below)*
- [x] Run `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
      and require exit 0 (measured green at the starting commit `1a9f91653`, so an absolute
      criterion is correct here, not a baseline-relative one). *(completed: PASS -- 3 check(s),
      0 failure(s))*
- [x] Record in the phase's verification notes that the complete gate set is DEFERRED to the
      orchestration close (`context/contracts/batch-gate-stage.md`), not independently run in this
      dispatch. *(completed — see Verification Notes below)*
- [x] Record the live `/tag --patch` run in PersonalWebsite as a user follow-up in the
      implementation summary. No agent step invokes `/tag`; `skill-tag` is `user-only: true`.
      *(completed — recorded in the summary)*

#### Reasoned Exclusions

| Item | Reason | Evidence |
|---|---|---|
| `verify-touched.sh <three touched paths>` exits 0 | The scoped run's own targeted battery (28 suites over the two source edits) was fully green. Because `records/version-gate-harness.sh` is a brand-new file with no suite mapping, `verify-touched.sh` additionally ran its OWED-fallback battery (free cost-class, 101 suites) for that one path, which surfaced `test-issue-record.sh` failing 2 of 31 of its own cases (w, y) on a pre-existing naming-key mismatch (test expects `tags.issue_record_refusal`; the script emits `tags.issue_record_dropped_flag`) wholly unrelated to `/tag`'s version gate. | `git diff 1a9f91653 -- .claude/scripts/tests/test-issue-record.sh .claude/scripts/issue-record.sh .claude/scripts/deploy-root-guard.sh .claude/scripts/lib/common.sh .claude/scripts/lib/task-lookup-lib.sh .claude/scripts/lib/central-log-lib.sh` shows zero changes since the starting commit; `bash .claude/scripts/tests/test-issue-record.sh` run standalone (independent of this task's edits) fails the identical two cases. Recorded via `issue-record.sh` (class: "pre-existing failure unrelated to this task's scope"). Not fixed here -- outside this task's `file_scope`. |

#### Verification Notes

The complete gate set is DEFERRED to the once-per-batch orchestration close
(`context/contracts/batch-gate-stage.md`), per this dispatch's Batch Gate Deferral directive.
This phase discharged its own obligation via the two named narrowing invocations above
(`verify-touched.sh` over the three touched paths, and `verify-deploy.sh --skip-slow
--only-gate 3,4`), not an independent full sweep.

**Timing**: 1 hour

**Depends on**: 5

**Verification Tier**: full

**Commit Mode**: per-substep

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, which is an implicit scope claim over the entire deployed tree

**Verification**:
- `deploy-headless.sh` completes successfully and both `diff` comparisons produce no output.
- `grep -c '\$0' .claude/skills/skill-tag/SKILL.md` returns 0.
- The full harness exits 0 against the deployed copy's bash.
- The PersonalWebsite acceptance fixture passes the gate with no override flag and no manifest edit, printing the exclusion disclosure.
- `bash .claude/scripts/verify-touched.sh <the three touched paths>` exits 0.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` exits 0.
- The phase's notes state explicitly that the complete gate set is deferred to the orchestration close rather than run independently here.

---

## Testing & Validation

- [x] A `package.json` with `"private": true` is excluded, disclosed, and the gate passes with no override flag and no manifest edit. *(verified: harness case a, deployed-code extraction spot-check, PersonalWebsite acceptance fixture)*
- [x] A `Cargo.toml` with `[package]` `publish = false` is excluded and disclosed the same way. *(verified: harness case c)*
- [x] A `Cargo.toml` with `publish = ["my-registry"]` is NOT excluded and still fails the gate on a version mismatch. *(verified: harness case d)*
- [x] A genuinely published, non-opted-out manifest whose version diverges from the computed tag still exits 1 with the unchanged error message. *(verified: harness cases b, i, j)*
- [x] A manifest listed in `.tagversionignore` is excluded and disclosed; one not listed is still gated; a comments-and-blanks-only file changes nothing. *(verified: harness cases h, i, j)*
- [x] `pyproject.toml` `dynamic = ["version"]` and Cargo `version.workspace = true` still yield empty, with their extractor arms textually unchanged. *(verified: harness cases e, f; `git diff 1a9f91653` shows no hunk inside either extractor arm)*
- [x] The informational "no declared version found" path, the `--skip-version-check` disclosure path, and the OK path all still work, including under `--dry-run` (all three sit before Step 5's dry-run exit). *(verified: harness cases g/b-style paths exercise the first two; Step 5's dry-run-exit ordering relative to Steps 3.5/3.6 is structurally unchanged by this task's edits, so the architectural guarantee that all three outcomes print before the dry-run exit holds without requiring a dedicated --dry-run re-run)*
- [x] Step 3.6's new extraction is byte-identical to the previous `awk` output on both a middle-entry and a last-entry changelog. *(verified: harness cases chg-mid-byte-eq, chg-last-byte-eq)*
- [x] No bare `$0` remains in `skill-tag/SKILL.md` or anywhere else in the core extension's skills and commands, in both the source store and the deployed tree. *(verified: grep -c 0 on both source and deployed copies; full-corpus sweep returns no matches)*
- [x] `commands/tag.md` documents `.tagversionignore` and its flag table matches the skill's. *(verified: Phase 5)*
- [x] `verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>` exits 0 post-deploy. *(verified: Phase 6, PASS -- 3 checks, 0 failures)*

## Artifacts & Outputs

- `specs/456_tag_version_gate_unpassable_for_private_manifest/plans/01_version_gate_private_manifest.md` (this file)
- `specs/456_tag_version_gate_unpassable_for_private_manifest/records/version-gate-harness.sh` (rerunnable gate/extraction harness with its recorded baseline)
- `specs/456_tag_version_gate_unpassable_for_private_manifest/summaries/01_version_gate_private_manifest-summary.md` (at completion, carrying the core-extension `$0` audit finding and the user follow-up for the live `/tag` run)
- Modified: `agent-system/extensions/core/skills/skill-tag/SKILL.md`, `agent-system/extensions/core/commands/tag.md`
- Regenerated: the deployed `.claude/` tree (gitignored deploy artifact, not a committed output)

## Rollback/Contingency

- Each phase commits on its own green sub-steps, so reverting is per-phase: `git revert` the
  offending phase commit and re-deploy via `bash .claude/scripts/deploy-headless.sh` to bring the
  deployed tree back in line with the reverted source store.
- If a working-tree rollback is genuinely needed before the changes are committed, follow
  `context/contracts/recovery.md`'s rollback rung for the snapshot-then-rollback invocation shape
  (including its out-of-scope override flag) rather than running a bare destructive git command.
  For an ordinary defensive checkpoint before a risky edit, use `git-snapshot.sh --no-revert`,
  which is durable without reverting the working tree.
- If the `.tagversionignore` mechanism proves to misfire in a way Phase 3's fixtures do not catch,
  Phase 2's exclusion alone already satisfies the headline acceptance criterion for
  private-manifest repos; Phase 3 can be reverted independently (it is a separate commit touching
  a separate function arm) without reopening the primary fix.
- If `deploy-headless.sh` fails, the source store is unaffected and the deployed tree is
  recoverable by re-running it, or interactively via the extension picker's Reload All /
  Regenerate entries. The source store, not the deployed tree, is the authoritative state.
- The live `/tag --patch` confirmation in PersonalWebsite is a USER action, not a rollback-bearing
  step: agents are prohibited from invoking `/tag` (`user-only: true`). If that live run reveals a
  remaining gap, it is recorded as a follow-up rather than patched by an agent re-running the
  command.
