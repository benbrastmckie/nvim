# Implementation Summary: Task #456

- **Task**: 456 - /tag's version-consistency gate is unpassable when a manifest version intentionally does not track release tags
- **Status**: [COMPLETED]
- **Started**: 2026-11-29T22:48:00Z
- **Completed**: 2026-11-30T00:10:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_version_gate_private_manifest.md, records/version-gate-harness.sh
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`skill-tag`'s Step 3.5 version-consistency gate previously hard-failed for ANY manifest whose
`version` field diverged from the computed tag, with no notion of a manifest that legitimately
declares no release version (an unpublished npm package, a Cargo crate opted out of publishing).
This implementation teaches the gate npm's and Cargo's own unpublishability semantics
(`"private": true`, `publish = false`), adds a `.syncprotect`-shaped `.tagversionignore`
per-repo opt-out for the non-private-but-deliberately-divergent case, and replaces Step 3.6's
bare-`$0` `awk` changelog extraction with a verified `$0`-free `grep`+`sed` formulation —
closing both defects named in the dispatch while preserving the gate's hard-fail behavior for a
genuinely published, drifted manifest.

## What Changed

- `agent-system/extensions/core/skills/skill-tag/SKILL.md` — Step 3.5: added
  `manifest_exclusion_reason()` (checks `.tagversionignore` first, then `package.json`
  `private: true` and `Cargo.toml` `publish = false`), rewrote the `declared_pairs` collection
  loop to route through it with a new disclosed `excluded_pairs` block, updated the
  "not declared here" comment, and documented `.tagversionignore` in prose. Step 3.6: replaced
  the bare-`$0` `awk` changelog extraction with a `grep`+`sed` formulation containing no `$0`
  substring anywhere. Error Handling: added a new `### Manifest Excluded From the Version
  Check` subsection; verified the three pre-existing version-check subsections still match
  shipped output. Updated the `--skip-version-check` flag-table row and Step 3.5 prose to state
  the override is for a genuine drift, not the standing answer for a non-tracking manifest.
- `agent-system/extensions/core/commands/tag.md` — updated the `--skip-version-check` flag-table
  row to match the skill's wording, amended Workflow step 3 to describe the exclusion/opt-out
  behavior, and added a `.tagversionignore` entry to the Requirements section.
- `specs/456_tag_version_gate_unpassable_for_private_manifest/records/version-gate-harness.sh` —
  new rerunnable harness (created in Phase 1, extended through Phases 2-4) exercising the
  extractor/gate logic and changelog extraction copied from `SKILL.md`, against synthetic
  `mktemp -d` fixtures. 14 cases total, all passing against both the source-store and the
  deployed copy's bash.
- Regenerated: the deployed `.claude/` tree (gitignored deploy artifact), via
  `deploy-headless.sh`. Both touched files confirmed byte-identical between source and deployed
  copies.

## Decisions

- **Root Fix 1 (unpublishable-manifest exclusion) adopted as primary**: principled (npm's/Cargo's
  own semantics), zero configuration, fixes the whole class of private-site repos at once.
- **Root Fix 2 (`.tagversionignore`) adopted as complementary**, covering a non-private manifest
  that still legitimately doesn't track tags — not a substitute for Fix 1.
- **Root Fix 3 (history-inference downgrade) rejected**: would silently weaken the gate exactly
  where it would be a real catch (a brand-new published package on its first release).
- **`{line=$0}` rejected** as a Step 3.6 fix candidate — still contains the literal hazardous
  substring; the `grep`+`sed` formulation contains none.
- Exclusion reason strings were written without any `:` character, since `excluded_pairs`
  entries are parsed with the same `IFS=: read` convention `declared_pairs` already uses — a
  reason containing a colon would corrupt that parse.
- The Phase 4 inline comment explaining the `$0`-avoidance rationale was written WITHOUT
  reproducing the literal `$0` substring anywhere, since Phase 4's own verification criterion is
  a flat, non-bash-aware `grep -c '\$0'` over the whole file that cannot distinguish a comment
  from code.

## Plan Deviations

- **Phase 2 (harness)** — altered: generalized `run_manifest_case()` to a variadic
  `--require`/`--forbid` interface (plus a `run_manifest_case_multi()` sibling for Phase 3) in
  place of Phase 1's fixed single-substring signature. Functionally transparent — all Phase 1
  cases continued passing unchanged.
- **Phase 4 (inline comment)** — altered: rewrote the plan's suggested `$0`-avoidance comment
  wording to avoid literally typing the hazardous substring, since that wording would have
  tripped the phase's own verification criterion. See Decisions above.
- **Phase 6 (verify-touched.sh check)** — completed with one reasoned exclusion: the scoped
  check's OWED-fallback battery (triggered by the new harness script having no suite mapping)
  surfaced `test-issue-record.sh` failing 2 of 31 of its own cases on a pre-existing naming-key
  mismatch (`tags.issue_record_refusal` vs. the script's actual `tags.issue_record_dropped_flag`)
  confirmed unrelated to this task (zero diff on all subject files since the starting commit;
  identical standalone failure). Not fixed here — outside this task's `file_scope`. Full record
  in the plan's Phase 6 `#### Reasoned Exclusions` table.

## Verification

- Build: N/A (no build step for this skill-authoring task)
- Tests: Harness 14/14 passing (source store and deployed copy); `verify-touched.sh` over the
  two source edits, re-run post-deploy, 28/28 suites green (the one pre-deploy failure was the
  anticipated deploy-staleness condition, now resolved); the harness script's own OWED-fallback
  battery (triggered because it has no suite mapping), 100/101 suites green — one reasoned
  exclusion, see above; `verify-deploy.sh --skip-slow --only-gate 3,4` PASS (3 checks, 0
  failures)
- Files verified: Yes — both source-store edits confirmed byte-identical to their deployed
  mirrors; `grep -c '\$0'` returns 0 on both copies

### `$0` Audit Finding (Secondary Defect)

Before this task: exactly **one** bare `$0` occurrence in the entire core extension's
`skills/*/SKILL.md` + `commands/*.md` corpus, at `skill-tag/SKILL.md:345` (inside Step 3.6's
`awk` program's whole-record-variable reference). After Phase 4's fix: **zero** occurrences, in
both the source store and the deployed tree. No other core-extension skill or command carries a
bare `$0` — the audit is satisfied by this zero-additional-occurrences finding, confirmed by
`grep -n '\$0' agent-system/extensions/core/skills/*/SKILL.md
agent-system/extensions/core/commands/*.md` returning no matches.

## Impacts

- `/tag --patch` (and `--minor`/`--major`) in any repo whose only version-bearing manifest
  declares `"private": true` or `publish = false` (e.g. PersonalWebsite) now passes the
  version-consistency gate with no override flag and no manifest edit — the gate's own
  disclosure names the excluded manifest and the reason.
- A genuinely published manifest whose version has actually drifted from the computed tag still
  hard-fails exactly as before — unchanged.
- Any repo with a `CHANGELOG.md` is no longer exposed to the bare-`$0` changelog-extraction
  hazard; Step 3.6 produces byte-identical output via a formulation immune to the skill's own
  `$*`/`$1` argument-interpolation convention.

## Follow-ups

- **User follow-up (required)**: run the live `/tag --patch` confirmation in the PersonalWebsite
  repository. `skill-tag` is `user-only: true` and no agent step in this task invoked it; this
  implementation's evidence is a faithful throwaway-fixture replica (package.json
  `{"version":"0.1.0","private":true}`, computed tag `v0.4.34` derived live from that repo's
  actual latest tag `v0.4.33`) run through the real deployed bash, not a live invocation.
- A future task should reconcile `test-issue-record.sh`'s naming-key mismatch
  (`tags.issue_record_refusal` expected vs. `tags.issue_record_dropped_flag` actual) — pre-existing,
  unrelated to this task, discovered incidentally via Phase 6's OWED-fallback battery. See the
  plan's Phase 6 Reasoned Exclusions table for full evidence.
- The complete gate set remains deferred to the once-per-batch orchestration close per this
  dispatch's Batch Gate Deferral directive (`context/contracts/batch-gate-stage.md`).

## References

- Plan: `specs/456_tag_version_gate_unpassable_for_private_manifest/plans/01_version_gate_private_manifest.md`
- Research report: `specs/456_tag_version_gate_unpassable_for_private_manifest/reports/01_version_gate_private_manifest.md`
- Harness: `specs/456_tag_version_gate_unpassable_for_private_manifest/records/version-gate-harness.sh`
- Starting commit: `1a9f91653edf7e4165b92d507fab2ceff546b139`
