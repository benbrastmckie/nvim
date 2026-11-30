# Implementation Plan: Task #727

- **Task**: 727 - Extract the agent system's git surfaces into a git extension
- **Status**: [IMPLEMENTING]
- **Effort**: 7.5 hours
- **Dependencies**: 723, 724, 725, 732, 733 (all `completed`; re-verified in the research pass)
- **Research Inputs**: specs/727_git_extension_extraction/reports/01_git-extension-extraction-boundary.md
- **Artifacts**: plans/01_git-extension-extraction.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Create a new `git` extension at `agent-system/extensions/git/` holding the three user-only git
commands (`/slice`, `/please`, `/tag`), their scripts, their test suites, the `/please` mint hook,
the `skill-tag` skill, and the one `/slice`-only contract document — while leaving every
default-deny enforcement surface and every lifecycle-commit script in core. The organizing
principle, taken from the research pass and upheld here, is that the **enforcement** of "no agent
ever pushes" stays in core and is unconditionally registered, while only the **exception-granting
mint path** moves; unloading the extension therefore removes the ability to grant an exception and
never the block itself. Definition of done: `verify-deploy.sh` is clean with the extension loaded
and again with it unloaded, the three moved suites pass from their new home, and a full
`/orchestrate` phase transition still commits normally with the extension unloaded.

### Research Integration

The research report's per-surface verdict table is the plan's starting point and is adopted
wholesale except where plan-time checks against live code refuted it (see `## Decisions`). Adopted
unchanged: `hooks/guard-git-push.sh`, `hooks/guard-destructive-git.sh` and
`scripts/lib/push-grant-lib.sh` stay in core (the report's highest-leverage finding — moving the
lib would make `guard-git-push.sh`'s `[ -r "$LIB" ] || exit 0` / `source "$LIB" || exit 0` prologue
fail **open**); `scripts/slice-greenness.sh`, `scripts/tests/test-slice-greenness.sh` and
`context/contracts/slice-greenness-check.md` move as candidate-list omissions; `commands/merge.md`
is already deleted and there is nothing left to exclude; the `EXTENSION.md` +
`merge_targets.claudemd` pattern (not core's `merge-sources/claudemd.md` convention) is the
CLAUDE.md mechanism.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch and no roadmap flag was set; no roadmap
consultation applies.

### Premise Re-Validation

The dispatch's Premise Re-Validation section extracted two lines. Both were checked against live
state at plan time, and the result is stated even where it only confirms the description:

1. **"SOURCE STORE IS THE EDIT TARGET for anything under `agent-system/**` … resolve the edit
   target by reading `.extensions.core.source_dir` from `<project-root>/.claude-extensions.json`"**
   — **confirmed, unchanged.** `.extensions.core.source_dir` reads
   `/home/benjamin/.config/nvim/agent-system/extensions/core`, i.e. the source store lives inside
   this same repository, so every edit target in this plan is named as an ordinary in-repo path of
   the form `agent-system/extensions/<name>/...`. Every one of the 11 moving surfaces was
   confirmed present at its named core path, and `commands/merge.md` was confirmed absent — which
   independently corroborates the research report's `/merge` correction.
2. **"RESEARCH-FIRST: the extraction boundary must be determined by research, never assumed from
   the candidate list"** — **confirmed and acted on, with the boundary moved further than the
   report moved it.** The candidate list was wrong in three places on the `/please` side, two of
   which the report caught and one of which it did not (`scripts/git-push-granted.sh`; see
   `## Decisions`).

Separately, the dispatch's `<deploy-freshness-context>` block claims the deployed tree is stale
for `core`. **Confirmed**: the plan-time baseline run below reports exactly that drift
(`scripts/tests/test-issue-record.sh`), under two gates.

### Recorded Baseline (verify-deploy.sh at the task's starting commit)

Starting commit: **`523cbf136f9244456e0ee13f2b62132454d9931f`** (`task 727: complete research`).

`bash .claude/scripts/verify-deploy.sh --skip-slow --findings` at that commit exits **1** with
**3 of 42 checks failed**:

| Gate | Finding | Disposition |
|------|---------|-------------|
| gate10 | `TODO.md is OUT OF SYNC with specs/state.json (regenerated content differs)` | Pre-existing, unrelated to this task's edit scope. **Held at baseline.** |
| gate3 | `[core] FAIL: deployed script content drift: scripts/tests/test-issue-record.sh` | The stale-deploy drift the dispatch already flagged. **Expected to clear** once Phase 5's redeploy lands. |
| gate5 | `core: Content differs from source: scripts/tests/test-issue-record.sh` | Same single underlying cause as the gate3 finding. **Expected to clear** at Phase 5. |

Gate 31 (the slow cost-class shell suites) SKIPs under `--skip-slow`, so the 42 measured checks
above exclude it. A separate `verify-deploy.sh --only-gate 31 --findings` run at the same starting
commit was launched detached under a 540 s bound and **exited 124 (timed out) without producing a
verdict**, so gate 31 has **no plan-time baseline** — stated as the unmeasured quantity it is
rather than assumed green. Phase 6's first task measures it under a larger bound before any
comparison, and until that measurement exists no gate 31 failure may be dismissed as pre-existing.

**Phase 6 gate 31 measurement (post-redeploy, git extension loaded)**: run detached with no fixed
upper bound (completed in ~560 s, longer than the plan-time attempt's 540 s bound). Verdict:
**PASS — 1 check, 0 failures**, with a `WARN-FINDING` noting the slow-bucket's own `run-all.sh`
result (`8 passed, 1 failed (1 expected, 0 NEW), 0 skipped, 9 total`) — the one failure is
declared-expected, not a new regression from this task's edits.

**Phase 5/6 note on this table's three baseline findings**: the second `deploy-headless.sh` run
in Phase 5 (after fixing two genuine regressions this task caused — a residual
`lint-option-rendering.sh` hardcoded path and an eager-load context-budget overage, both
recorded in Phase 5's own issue log) reported `verify-deploy.sh` **PASS — 42 check(s), 0
failure(s)**: gate3/gate5 cleared as expected, and gate10's `TODO.md is OUT OF SYNC` baseline
finding also cleared (not attributed to this task's own edits). Phase 6's own
`--skip-slow --findings` re-run confirmed the same clean result, with one isolated exception:
gate6 (`lint-agent-contracts.sh`) hit its 30 s timeout once under a `[CONTENTION]` flag
(concurrent batch load), re-ran clean immediately after (`PASS — 1 check(s), 0 failure(s)`) —
an infra flake under host contention, not a content regression.

Because this aggregate gate is not green at the starting commit, every criterion in this plan that
names `verify-deploy.sh` is phrased **per-check**, never as a bare "exits 0" — see
`plan-format.md`'s "Baseline-relative criteria for a gate that is not green at the starting
commit".

## Goals & Non-Goals

**Goals**:
- A loadable, unloadable `git` extension holding exactly the 11 surfaces ruled as moving, with
  `manifest.json`, `EXTENSION.md`, `README.md`, `index-entries.json` and `settings-hooks.json`
  wired the way the `books` and `sapience` siblings already wire theirs.
- Zero unguarded core-to-extension references after the move, in either direction of the
  reference-direction requirement.
- `rules/pr-prohibition.md` and `rules/git-workflow.md` keep universal, extension-independent
  force, with the `/please` exception's conditionality stated explicitly.
- A clean `verify-deploy.sh` in both load states, and a working lifecycle commit path with the
  extension unloaded.

**Non-Goals**:
- Moving `commands/merge.md` (already deleted from the source store) or touching the
  `remove_merge_command` record's territory.
- Moving any lifecycle-commit script (`git-commit-scoped.sh`, `git-commit-phase.sh`,
  `git-snapshot.sh`, `commit-source-store-path.sh`, `task-landing-verify.sh`) or
  `skills/skill-git-workflow`.
- Consolidating or refactoring the core-staying git-management scripts — that is the open
  `audit_and_consolidate_git_management_surfaces` record's question, cited here with no dependency
  edge per the dispatch's own instruction.
- Changing any moved file's **deployed** path. Every moved surface keeps the flat deployed path it
  has today, so no consumer reference is rewritten.
- Creating the generalized "enforcement stays, exception-granting moves" standard the research
  report's Context Extension Recommendations proposes; it would need re-grounding in this
  extraction's realized outcome.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `deep_merge` joins per exact-string matcher, so the extension's `UserPromptSubmit` `"*"` block folds into core's existing `"*"` block rather than forming a second one | M | H | Expected, not a defect. Assert the registration SET — (event, matcher, hook identity) — never the array shape; Phase 7 confirms unmerge removes exactly the one hook item and leaves the sibling wezterm entries intact. |
| An already-deployed tree carries the historical `please-grant.sh` registration under core's tracked `merged_sections`; unloading the extension alone would not retract it | H | M | The loader's `build_hook_valid_set` orphan sweep reasons from what the currently-loaded extensions' CURRENT fragments and `root-files/<basename>` declare, so removing the registration from BOTH core surfaces plus a redeploy converges it. Phase 7 asserts the unloaded tree's `settings.json` has no `please-grant.sh` entry. |
| A dangling registration pointing at an absent hook script fires `bash .../please-grant.sh` on every prompt with no fail-open suffix | H | M | Same mitigation as above, asserted directly in Phase 7 rather than inferred. |
| Moving a test suite out of core silently reduces core's own regression coverage in the unloaded state | H | M | Only a suite whose SUBJECT moves is moved. `test-guard-git-push.sh` stays, and `scripts/git-push-granted.sh` stays with it, so core's push-guard coverage (block side AND grant-consume side, including the tamper guard) is complete with the extension absent. |
| The three moved suites bootstrap core's `lib/common.sh` via `$SCRIPT_DIR/../lib/common.sh`, which does not resolve from a non-core extension's source-store tree | H | H | Phase 2 adopts the documented sapience two-candidate bootstrap verbatim, and re-points each moved subject's source-store fallback from `$EXT_ROOT/core/...` to `$EXT_ROOT/git/...` while leaving core-owned subjects' fallbacks alone. |
| `audit_and_consolidate_git_management_surfaces` later collapses some core-staying scripts in a way that touches this extraction's manifest edits | L | M | None needed now; the records are deliberately unordered relative to each other and this plan cites rather than depends. |
| `please_confirm_remote_ref_probe` / `tag_version_gate_unpassable_for_private_manifest` edit `/please` and `/tag` surfaces | L | L | Both re-verified `completed` in the research pass; no live territory contention. |

## Decisions

- **`scripts/git-push-granted.sh` STAYS in core**, overriding the research report's "Moves"
  verdict. The report's reason was a caller count ("only real caller is `commands/please.md`"),
  which plan-time checks against live code refuted on three grounds: (a)
  `scripts/tests/test-guard-git-push.sh` — core's own regression suite for a core-staying
  enforcement hook — holds an unguarded source-store path to it
  (`WRAPPER="$SCRIPT_DIR/../../scripts/git-push-granted.sh"`) and copies it into every fixture
  repo across 15+ invocation sites, so moving the wrapper would either break that suite or force
  core's own guard coverage into an extension; (b) `hooks/guard-git-push.sh` names its deployed
  path as the sanctioned remedy inside its own refusal message, which would point at an absent
  file whenever the extension is unloaded; (c) the wrapper is the grant-**consume** side,
  structurally paired with `push-grant-lib.sh` and `guard-git-push.sh`, both of which the report
  already placed in core — it reads a grant and never mints one, so the report's own organizing
  principle puts it on the core side. With the extension unloaded the wrapper is present and
  refuses, because no grant can be minted: the safe direction.
- **`scripts/tests/test-please-grant.sh` moves; `scripts/tests/test-guard-git-push.sh` stays.**
  The research pass issued no verdict on either. The rule applied is subject ownership: a suite
  travels with the surface it tests. `test-please-grant.sh`'s primary subject is the moving mint
  hook; `test-guard-git-push.sh`'s subjects (`guard-git-push.sh`, `git-push-granted.sh`) both stay.
- **The `please-grant.sh` registration is removed from TWO core surfaces, not one.** The research
  pass named only `merge-sources/settings-hooks.json`. `root-files/settings.json` carries the same
  registration as the install-once seed, and the loader's `build_hook_valid_set` treats a loaded
  extension's `root-files/<basename-of-target>` content as just as authoritative as a
  resync-reachable fragment when computing the orphan sweep's valid set. Leaving it there would
  keep the registration permanently un-sweepable in the unloaded state. `settings.json` carries no
  `AUTHORITATIVE_ROOT_FILE_KEYS` entry, so the removal is seed-only and affects no already-deployed
  tree except through the sweep.
- **The reference-direction mechanism** (dispatch requirement 2) is settled as three concrete
  rules, each verified against live code rather than asserted:
  1. *Core never hard-paths an extension file.* After Phase 3 the only such reference in the tree
     — `test-orchestrate-build-dispatch.sh`'s Group 16 `MINT_HOOK="$SCRIPT_DIR/../../hooks/please-grant.sh"`
     — becomes an existence-guarded two-candidate resolution that records a `common_test_info`
     skip when absent. `hooks/guard-destructive-git.sh`'s optional `[ -r "$PG_LIB_CANDIDATE" ]`
     source of `push-grant-lib.sh` is unaffected (that lib stays, so the guard's target is
     satisfied unconditionally), and `test-deploy-propagation.sh`'s `bare_hooks` sweep already
     classifies an absent hook as informational by design.
  2. *An extension references core at the flat deployed path at runtime* (`.claude/scripts/...`,
     `.claude/hooks/...`), and, in a source-store-only checkout, through a deployed-path-first
     two-candidate resolution with an `$EXT_ROOT/core/...` fallback — the extension-to-core
     direction, which is allowed.
  3. *A core-owned data row naming an extension suite is not a dependency.*
     `scripts/tests/suite-classification.data`'s own SCOPE NOTE already states that it is
     core-owned but covers every extension's suites once they land in the merged deployed tests
     directory, and its enforcing lint has no reverse orphan-row direction, so the three rows for
     the moving suites stay in core unchanged.
- **The `git` extension's settings fragment targets the committed `.claude/settings.json`, not
  `settings.local.json`,** following `agent-system/extensions/books` — the one existing non-core
  precedent — because a push-grant mint hook is required functionality rather than a personal
  MCP/permission preference, and `settings.local.json` is gitignored in a consumer repo and
  invisible to the deploy's own registration gate. The fragment's matcher stays byte-identical to
  core's (`"*"`) and the registration stays bare: a `2>/dev/null || echo '{}'` wrapper would
  convert the hook's refusal exit into exit 0 and silently disable it.
- **The moved contract document keeps its deployed path and its index row verbatim.** The entry
  moves from core's `index-entries.json` to the extension's with `path`, `domain: "core"`,
  `subdomain: "contracts"` and every other field unchanged, and the source file lands at
  `agent-system/extensions/git/context/contracts/slice-greenness-check.md`. The loader copies
  `context` entries per entry (`file_or_dir`), so an extension providing a single file into a
  directory core also provides is additive and conflict-free; `generate-context-line-counts.sh`
  resolves each entry as `agent-system/extensions/<ext>/context/<entry.path>`, which this layout
  satisfies. Relocating the file under `context/project/git/` was rejected: it would rewrite every
  referring path for no gain.
- **Neither rule splits** (dispatch requirement 4). Both `rules/pr-prohibition.md` and
  `rules/git-workflow.md` already state the prohibition in extension-independent terms, are
  auto-loaded by the harness from their own `paths:` frontmatter independent of the CLAUDE.md
  import list, and — decisively — the surfaces that ENFORCE the prohibition
  (`guard-git-push.sh`, `guard-destructive-git.sh`, `push-grant-lib.sh`, `git-push-granted.sh`)
  all stay in core and stay unconditionally registered in core's own settings surfaces. Unloading
  the extension removes only the mint path, which makes the posture strictly more conservative,
  never less. The named failure mode — a push prohibition that silently stops applying when an
  extension is unloaded — is prevented structurally, not documented around.
- **The honest second consequence of unloading is recorded rather than left implicit.**
  `please-grant.sh` is the sole mint path for EVERY grant type, so unloading the extension also
  removes the `/please`-mediated exemption for `guard-destructive-git.sh`'s narrower classes (a
  foreign `stash pop`/`apply`, an operator-requested `reset --hard`/`clean -fd` override), not
  only `/please`'s push exception and `/tag`'s release path. This is the correct trade, and it is
  stated in the extension's own `README.md` — not in `EXTENSION.md`, which is capped at 60 lines
  by the doc-lint's Rule U.
- **Gate exposure was checked rather than assumed** (dispatch requirement 5). Four gate behaviors
  are load-blind and therefore need no work: the dead-command-recommendation lint enumerates valid
  commands from `agent-system/extensions/*/commands/*.md` in the SOURCE STORE, so `/slice`,
  `/please` and `/tag` stay valid with the extension unloaded and no core prose needs rewriting;
  the doc-lint's Rule E unions every extension's `provides.scripts` plus the subject extension's
  own `provides.hooks`, and `please-grant.sh` appears in core's Rule-E scan surface only through
  `commands/please.md` and `skills/skill-tag/SKILL.md`, both of which move; the
  hook-registration-path lint's fragment-coverage check accepts a fragment-only registration and
  scans every extension's fragment regardless of load state; and `common_test_repo_root`'s
  git-aware resolution with a 5-level fallback is depth-identical between
  `core/scripts/tests/` and `git/scripts/tests/`, so no root-resolution change is owed. One gate
  does need work: the extension-README-table lint diffs the real `agent-system/extensions/*/`
  directory set against the `## Available Extensions` table, so a new directory with no table row
  is a hard failure.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3, 4 | 1 |
| 3 | 5 | 2, 3, 4 |
| 4 | 6 | 5 |
| 5 | 7 | 6 |

Phases within the same wave can execute in parallel.

### Phase 1: Relocate the Git Surfaces and Rewire Both Extensions' Declarations [COMPLETED]

**Goal**: Move all 11 ruled surfaces from core into a new `agent-system/extensions/git/`, and
move every declaration that names them — both manifests, both index files, core's CLAUDE.md merge
source, both core settings surfaces, and the extensions README table — so the source store is
consistent again at the end of the phase.

**Tasks**:
- [x] Create `agent-system/extensions/git/` and `git mv` each surface to its mirrored sub-path:
      `commands/{slice,please,tag}.md`, `scripts/{slice-series,slice-greenness}.sh`,
      `scripts/tests/{test-slice-series,test-slice-greenness,test-please-grant}.sh`,
      `hooks/please-grant.sh`, `skills/skill-tag/` (whole directory), and
      `context/contracts/slice-greenness-check.md`.
- [x] Write `agent-system/extensions/git/manifest.json` using `agent-system/extensions/books/manifest.json`
      as the template: `name: "git"`, `dependencies: ["core"]`, `routing_exempt: true` (the
      extension adds no `task_type`), `provides.commands` (3 entries), `provides.hooks`
      (`please-grant.sh`), `provides.skills` (`skill-tag`), `provides.scripts` (5 entries:
      `slice-series.sh`, `slice-greenness.sh`, and the three `tests/...` entries),
      `provides.context` (`contracts/slice-greenness-check.md`), empty `provides.agents` and
      `provides.rules`, and `merge_targets` for `claudemd` (source `EXTENSION.md`, target
      `.claude/CLAUDE.md`, `section_id: "extension_git"`), `index` and `settings` (source
      `settings-hooks.json`, target `.claude/settings.json`).
- [x] Write `agent-system/extensions/git/settings-hooks.json` carrying ONLY the one
      `UserPromptSubmit` block for `please-grant.sh`, matcher `"*"` byte-identical to core's, and
      the registration bare (no `2>/dev/null || echo '{}'` suffix). Carry a manifest `_comment`
      on the `settings` merge target recording both constraints, mirroring the `books` precedent.
- [x] Write `agent-system/extensions/git/EXTENSION.md` with an `## Git Extension` H2, holding the
      `/slice`, `/please` and `/tag` rows lifted from core's Command Reference table, a
      `skill-tag | (user-only)` skill row, and a one-line statement that the extension provides
      the grant-mint path only and that core keeps the enforcement. Keep it at or under 60 lines
      (doc-lint Rule U).
- [x] Write `agent-system/extensions/git/README.md`: membership, the reference-direction rules
      from `## Decisions`, and the full unload consequence (including the destructive-action
      grant classes that lose their exemption).
- [x] Write `agent-system/extensions/git/index-entries.json` with the
      `contracts/slice-greenness-check.md` entry copied verbatim from core's `index-entries.json`
      (same `path`, `domain`, `subdomain`, `summary`, `keywords`, `topics`, `load_when`,
      `on_demand`; `line_count` reconciled in Phase 5).
- [x] Remove the moved entries from `agent-system/extensions/core/manifest.json`'s
      `provides.{commands,hooks,skills,scripts}`. Leave `provides.context`'s `contracts` entry in
      place — core still provides other contracts.
- [x] Remove the `contracts/slice-greenness-check.md` entry from
      `agent-system/extensions/core/index-entries.json`.
- [x] Remove the `/slice`, `/please` and `/tag` rows from
      `agent-system/extensions/core/merge-sources/claudemd.md`'s Command Reference table, the
      `skill-tag | (user-only)` row from its Skill-to-Agent Mapping table, and the `(skill-tag)`
      example from its User-Only Skills bullet (reword the bullet to keep its general statement
      without naming a skill the extension now owns). Leave `## Git Commit Conventions` and every
      other git-related core section untouched.
- [x] Remove the second `UserPromptSubmit` `"*"` block (the `please-grant.sh` one) from
      `agent-system/extensions/core/merge-sources/settings-hooks.json`, leaving the first
      (`wezterm-*`) block byte-identical.
- [x] Remove the same block from `agent-system/extensions/core/root-files/settings.json`.
- [x] Add a `git` row to `agent-system/extensions/README.md`'s `## Available Extensions` table
      (first column `git`, `Task Type: -`), matching the surrounding rows' shape.
- [x] Confirm no file landing under `agent-system/**` in this phase carries a task-number
      reference or record-versioning language.
- [x] Static consistency check before committing: every `provides` entry in both manifests
      resolves to a file on disk, and both `index-entries.json` files plus both settings JSON
      files parse under `jq empty`.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: full

**Commit Mode**: atomic-batch

**Scope Hypothesis**: 11 moving surfaces and 7 declaration files edited (core's `manifest.json`,
`index-entries.json`, `merge-sources/claudemd.md`, `merge-sources/settings-hooks.json`,
`root-files/settings.json`, plus the top-level `agent-system/extensions/README.md`, plus 5 new
extension files). Carried from the research report's Recommendation 1, which enumerated 11 moving
files; this plan's `## Decisions` already corrected that set by removing
`scripts/git-push-granted.sh` and adding `scripts/tests/test-please-grant.sh`, so the count is net
unchanged but the membership is not. Confirm at implementation time by diffing the realized
`provides` arrays of both manifests against the on-disk file set rather than against this count.

**Tier Justification**: Core's `manifest.json`, `root-files/settings.json`,
`merge-sources/settings-hooks.json` and `merge-sources/claudemd.md` are global deploy
configuration that every extension-deploy consumer reads — the cross-cutting surface no narrower
tier reaches, since the suite selector resolves this phase's touched set to more than eighty
suites, which is a full sweep in all but name.

**Files to modify**:
- `agent-system/extensions/git/manifest.json` - new; extension declaration and merge targets
- `agent-system/extensions/git/EXTENSION.md` - new; the moved CLAUDE.md rows, under 60 lines
- `agent-system/extensions/git/README.md` - new; membership, reference rules, unload consequence
- `agent-system/extensions/git/index-entries.json` - new; the moved contract's index entry
- `agent-system/extensions/git/settings-hooks.json` - new; the one `UserPromptSubmit` block
- `agent-system/extensions/git/commands/slice.md` - moved from core
- `agent-system/extensions/git/commands/please.md` - moved from core
- `agent-system/extensions/git/commands/tag.md` - moved from core
- `agent-system/extensions/git/scripts/slice-series.sh` - moved from core
- `agent-system/extensions/git/scripts/slice-greenness.sh` - moved from core
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - moved from core
- `agent-system/extensions/git/scripts/tests/test-slice-greenness.sh` - moved from core
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` - moved from core
- `agent-system/extensions/git/hooks/please-grant.sh` - moved from core
- `agent-system/extensions/git/skills/skill-tag/SKILL.md` - moved from core
- `agent-system/extensions/git/context/contracts/slice-greenness-check.md` - moved from core
- `agent-system/extensions/core/commands/slice.md` - removed by the move (the `git mv` source side, declared so the deletion is in scope)
- `agent-system/extensions/core/commands/please.md` - removed by the move
- `agent-system/extensions/core/commands/tag.md` - removed by the move
- `agent-system/extensions/core/scripts/slice-series.sh` - removed by the move
- `agent-system/extensions/core/scripts/slice-greenness.sh` - removed by the move
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` - removed by the move
- `agent-system/extensions/core/scripts/tests/test-slice-greenness.sh` - removed by the move
- `agent-system/extensions/core/scripts/tests/test-please-grant.sh` - removed by the move
- `agent-system/extensions/core/hooks/please-grant.sh` - removed by the move
- `agent-system/extensions/core/skills/skill-tag/SKILL.md` - removed by the move
- `agent-system/extensions/core/context/contracts/slice-greenness-check.md` - removed by the move
- `agent-system/extensions/core/manifest.json` - remove the 10 moved `provides` entries
- `agent-system/extensions/core/index-entries.json` - remove the moved contract's entry
- `agent-system/extensions/core/merge-sources/claudemd.md` - remove the 3 command rows, the skill row, the user-only example
- `agent-system/extensions/core/merge-sources/settings-hooks.json` - remove the `please-grant.sh` block
- `agent-system/extensions/core/root-files/settings.json` - remove the `please-grant.sh` block
- `agent-system/extensions/README.md` - add the `git` row to the Available Extensions table

**Verification**:
- Every `provides` entry in both manifests resolves to an existing file; no on-disk file under
  either extension's declared categories is undeclared.
- `jq empty` passes on `git/manifest.json`, `git/index-entries.json`, `git/settings-hooks.json`,
  `core/manifest.json`, `core/index-entries.json`, `core/merge-sources/settings-hooks.json` and
  `core/root-files/settings.json`.
- `grep -c please-grant` over both core settings surfaces returns 0; the `wezterm-*`
  `UserPromptSubmit` block in each is byte-identical to the starting commit.
- `agent-system/extensions/git/EXTENSION.md` is at most 60 lines (`wc -l`).
- `bash .claude/scripts/verify-touched.sh <this phase's Files to modify paths>` for the scoped
  touched-path discharge, with the complete gate set explicitly deferred to the orchestration
  close per `plan-format.md`'s Batch-aware deferral — this phase does not run an independent full
  battery.

---

### Phase 2: Repair the Moved Suites' Bootstrap and Subject Resolution [COMPLETED]

**Goal**: Make the three moved test suites run correctly from a non-core extension's source-store
tree, where neither `$SCRIPT_DIR/../lib/common.sh` nor an `$EXT_ROOT/core/...` fallback for a
moved subject resolves any more.

**Tasks**:
- [x] In each of the three moved suites, replace the bare `source "$SCRIPT_DIR/../lib/common.sh"`
      with the two-candidate bootstrap already documented and in use in
      `agent-system/extensions/sapience/scripts/tests/test-sapience-remember.sh`: prefer
      `$SCRIPT_DIR/../lib/common.sh` (the deployed, flattened tree), fall back to
      `$SCRIPT_DIR/../../../core/scripts/lib/common.sh` (the source-store-only checkout), and
      `exit 2` with a named error if neither resolves. Carry the same one-paragraph bootstrap note
      the sapience suite carries, explaining why a non-core extension needs it.
- [x] In `test-slice-series.sh`, re-point the source-store fallback candidate of each MOVED
      subject from `$EXT_ROOT/core/...` to `$EXT_ROOT/git/...`: `slice-series.sh` and
      `commands/slice.md`. Leave `deploy-root-guard.sh`'s `$EXT_ROOT/core/...` fallback untouched
      — that subject stays in core.
- [x] In `test-slice-greenness.sh`, re-point `slice-greenness.sh`'s source-store fallback to
      `$EXT_ROOT/git/...`. Leave the deliberate derive-GUARD-and-LIBDIR-as-siblings-of-the-resolved-subject
      logic intact, including its header comment explaining why it does not independently
      re-resolve them.
- [x] In `test-please-grant.sh`, re-point `PHOOK` to the moved hook and give `GHOOK`
      (`guard-git-push.sh`) and `LIB` (`scripts/lib/push-grant-lib.sh`) a deployed-path-first
      two-candidate resolution with an `$EXT_ROOT/core/...` fallback, so the suite reaches core's
      staying surfaces from its new home. Preserve the existing preflight existence loop over the
      three resolved paths.
- [x] Run each of the three suites from its new source-store home and confirm it passes.

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/git/scripts/tests/test-slice-series.sh agent-system/extensions/git/scripts/tests/test-slice-greenness.sh agent-system/extensions/git/scripts/tests/test-please-grant.sh`
covers this phase, selecting exactly `test-please-grant.sh`, `test-record-stash-provenance.sh`,
`test-slice-greenness.sh` and `test-slice-series.sh`.

**Files to modify**:
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - two-candidate `common.sh` bootstrap; `$EXT_ROOT/git/...` fallback for `slice-series.sh` and `commands/slice.md`
- `agent-system/extensions/git/scripts/tests/test-slice-greenness.sh` - two-candidate `common.sh` bootstrap; `$EXT_ROOT/git/...` fallback for `slice-greenness.sh`
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` - two-candidate `common.sh` bootstrap; moved `PHOOK`; two-candidate `GHOOK`/`LIB` resolution into core

**Verification**:
- Each of the three suites exits 0 when invoked directly from
  `agent-system/extensions/git/scripts/tests/`.
- Each suite still exits 0 when invoked from the deployed `.claude/scripts/tests/` path (checked
  again in Phase 6, after the redeploy makes that copy current).
- No suite contains an unconditional fixed-depth parent walk for repo or extensions root (the
  test-root-resolution lint's class).

---

### Phase 3: Guard Core's One Residual Hard Reference to a Moved File [COMPLETED]

**Goal**: Remove the last unguarded core-to-extension reference in the tree, so core's own test
battery neither breaks nor silently depends on the extension being present.

**Tasks**:
- [x] In `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh`'s
      Group 16, replace `MINT_HOOK="$SCRIPT_DIR/../../hooks/please-grant.sh"` with a resolution
      that tries the deployed path first, then `$EXT_ROOT/git/hooks/please-grant.sh`.
- [x] When neither candidate resolves, record a `common_test_info` skip naming the absent
      extension and skip ONLY the non-vacuity sub-check that needs a real mint — never
      `common_test_fail`, and never skip the guard-blocks-the-push assertion above it, which
      depends on nothing that moved.
- [x] Add a short comment recording that this is a deliberately optional, existence-guarded
      reference into an extension, and that a core suite must degrade to a skip rather than a
      failure when that extension is absent.
- [x] Confirm nothing else in core reaches a moved file by a source-store path: re-grep core for
      `hooks/please-grant.sh`, `scripts/slice-series.sh`, `scripts/slice-greenness.sh`,
      `skills/skill-tag` and `commands/{slice,please,tag}.md` as `$SCRIPT_DIR`- or
      `$EXT_ROOT/core`-rooted paths.
- [x] Update the "core + books" aside in `test-deploy-propagation.sh`'s `bare_hooks` comment to
      name the `git` extension as a third owner, leaving its already-correct
      absent-hook-is-informational behavior unchanged.

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh`
covers this phase, selecting `test-consumer-freshness.sh`, `test-deploy-freshness.sh`,
`test-deploy-orphans.sh`, `test-deploy-propagation.sh`,
`test-orchestrate-build-aux-dispatch.sh`, `test-orchestrate-build-dispatch.sh`,
`test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh` and
`test-run-all-shared-fixture.sh`.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` - existence-guarded two-candidate `MINT_HOOK` with a skip, not a failure, when absent
- `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` - comment-only: name `git` as a third `bare_hooks` owner

**Verification**:
- `test-orchestrate-build-dispatch.sh` exits 0 with the extension's hook present (Group 16's
  non-vacuity check passes) and exits 0 with it absent (that one check reports a skip).
- A grep of `agent-system/extensions/core` finds no `$SCRIPT_DIR`- or `$EXT_ROOT/core`-rooted
  source-store path naming any moved surface.
- `test-deploy-propagation.sh` exits 0.

---

### Phase 4: Settle the Rule Disposition [COMPLETED]

**Goal**: Keep both push-prohibition rules universal and extension-independent while stating the
`/please` exception's conditionality explicitly, so a reader cannot mistake an unloaded extension
for a lapsed prohibition.

**Tasks**:
- [x] Add one sentence to `agent-system/extensions/core/rules/pr-prohibition.md`'s "Scoped
      exception" line recording that `/please`'s exception requires the `git` extension to be
      loaded, and that the prohibition itself — enforced by `guard-git-push.sh` with
      `scripts/lib/push-grant-lib.sh`, both core-provided and unconditionally registered —
      applies in every load state.
- [x] Add the equivalent single sentence to `agent-system/extensions/core/rules/git-workflow.md`
      at its own `/please` exception mention under "Never Run", with the same two halves: the
      exception is conditional, the block is not.
- [x] Do not split, relocate, or scope either rule's `paths:` frontmatter. Both stay core-provided
      and harness-auto-loaded.
- [x] Confirm neither added sentence introduces a task-number reference or record-versioning
      language, and that neither claims a behavior the enforcement surfaces do not have.

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/rules/pr-prohibition.md agent-system/extensions/core/rules/git-workflow.md`
covers this phase, selecting exactly `test-guard-destructive-git.sh`,
`test-plan-file-scope-harvest.sh`, `test-validate-no-task-references.sh` and
`test-validate-wiring.sh`.

**Files to modify**:
- `agent-system/extensions/core/rules/pr-prohibition.md` - one sentence on the `/please` exception's conditionality
- `agent-system/extensions/core/rules/git-workflow.md` - the same sentence at its own `/please` exception mention

**Verification**:
- Both rules still state the prohibition in extension-independent terms, and each names the
  core-provided enforcement surface by file.
- Neither file's `paths:` frontmatter changed.
- The task-reference and record-versioning write-time gates accept both edits.

---

### Phase 5: Load the Extension and Converge the Deployed Tree [COMPLETED]

**Goal**: Register the `git` extension in `.claude-extensions.json` and regenerate the deployed
tree so every moved surface lands at its unchanged deployed path, the merged `CLAUDE.md` and
`settings.json` reflect the new split, and the stale-deploy drift recorded in the baseline clears.

**Tasks**:
- [x] Reconcile the derived `line_count` values for both extensions' `index-entries.json` by
      running `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write`
      (the deploy also runs it, but run it explicitly so the source store is correct before the
      deploy rather than as a side effect of it).
- [x] Load the `git` extension into this project. Either the extension picker's load entry, or
      the headless manager call: `nvim --headless --clean --cmd "set rtp+=/home/benjamin/.config/nvim"`
      with `require('neotex.plugins.ai.shared.extensions.init').create(... .claude('/home/benjamin/.config/nvim')).load('git', {confirm=false, force=true, project_dir='/home/benjamin/.config/nvim'})`.
- [x] Redeploy with the bounded-wait idiom: `timeout 540 bash .claude/scripts/deploy-headless.sh`,
      with the Bash tool's own `timeout` parameter raised to 600000.
- [x] Confirm `.claude-extensions.json` now carries a `git` entry whose `installed_files` lists
      every moved surface's deployed path, and that core's entry no longer claims them.
- [x] Confirm the merged `.claude/CLAUDE.md` carries exactly one `/slice`, one `/please` and one
      `/tag` row — no duplicate left behind by the row move — and a `## Git Extension` section.
- [x] Confirm the deployed `.claude/settings.json` registers `please-grant.sh` exactly once, bare,
      under `UserPromptSubmit`, and that the `wezterm-*` registrations are intact. Record which
      matcher block it landed in: `deep_merge` joins per exact-string matcher, so folding into
      core's existing `"*"` block is the expected outcome, not a defect.

**Timing**: 1 hour

**Depends on**: 2, 3, 4

**Verification Tier**: full

**Commit Mode**: atomic-batch

**Scope Hypothesis**: This phase regenerates the entire deployed tree, so its real write set is
not enumerable in advance beyond the three source-store and state files named below plus the whole
`.claude/**` tree — declared via the reserved `__WHOLE_TREE__` sentinel rather than by listing
deployed paths, which a plan may never name. Confirm at implementation time from the deploy's own
reported per-extension copied/skipped counts, not from a predicted file list.

**Tier Justification**: Whole-tree regeneration plus a merged `settings.json` and merged
`CLAUDE.md` rewrite is the cross-cutting surface no narrower tier reaches: no suite subset covers
the deployed tree's own consistency, which only the deploy's own verify pass observes.

**Files to modify**:
- `__WHOLE_TREE__`
- `agent-system/extensions/git/index-entries.json` - reconciled `line_count`
- `agent-system/extensions/core/index-entries.json` - reconciled `line_count`
- `.claude-extensions.json` - loader-written `git` entry and core entry update

**Verification**:
- `deploy-headless.sh` completes within the bounded wait and reports no copy error.
- `.claude/commands/{slice,please,tag}.md`, `.claude/scripts/{slice-series,slice-greenness}.sh`,
  `.claude/scripts/tests/{test-slice-series,test-slice-greenness,test-please-grant}.sh`,
  `.claude/hooks/please-grant.sh`, `.claude/skills/skill-tag/SKILL.md` and
  `.claude/context/contracts/slice-greenness-check.md` all exist at exactly the paths they had at
  the starting commit.
- `jq` over `.claude/settings.json` finds exactly one `please-grant.sh` registration, bare.
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0.
- Scoped touched-path discharge via `bash .claude/scripts/verify-touched.sh` over this phase's
  named source-store paths, with the complete gate set explicitly deferred to the orchestration
  close — this phase does not run an independent full battery.

---

### Phase 6: Acceptance in the Loaded State [COMPLETED]

**Goal**: Establish that the extraction is correct with the `git` extension loaded: the deploy
verifies per-check against the recorded baseline, the moved suites pass from their deployed home,
the push-grant battery passes, and all three commands resolve.

**Tasks**:
- [x] Measure gate 31's slow cost-class bucket, which has no plan-time baseline (the plan-time
      attempt timed out at 540 s with no verdict): run
      `bash .claude/scripts/verify-deploy.sh --only-gate 31 --findings` DETACHED under
      `context/patterns/bounded-build-waiter.md`'s bounded `kill -0` wait with a bound above
      540 s, and record its verdict alongside the plan's Recorded Baseline table. Until that
      verdict exists, no gate 31 failure may be dismissed as pre-existing.
- [x] Run `bash .claude/scripts/verify-deploy.sh --findings` and read the result PER CHECK against
      the Recorded Baseline table above, not by exit code alone.
- [x] Run the three moved suites from `.claude/scripts/tests/` and confirm each exits 0.
- [x] Run the push-grant battery — `test-guard-git-push.sh` and `test-please-grant.sh` — and
      confirm both exit 0, with `test-guard-git-push.sh` still reaching its grant-consume and
      tamper-guard cases through the core-staying `git-push-granted.sh`.
- [x] Confirm `/please`, `/tag` and `/slice` each resolve to a deployed command definition, and
      that `skill-tag` resolves to a deployed skill.
- [x] Run `bash .claude/scripts/check-extension-docs.sh --quiet` and confirm no `[git]` finding —
      specifically no undeclared-file finding (Rules A/H/Q), no index `line_count` or schema
      finding (Rules R/T), and no `EXTENSION.md` length finding (Rule U).

**Timing**: 1 hour

**Depends on**: 5

**Verification Tier**: interface

**Tier Justification**: This phase writes nothing; it is a read-only observation pass over the
deployed tree whose own criteria name the checks directly, so the covering check is the
`verify-deploy.sh` run the task list already performs — no narrower suite subset would add
anything, and no wider tier is owed by a phase with an empty write set.

**Files to modify**:
- none planned - read-only verification phase

**Verification**:
- `verify-deploy.sh`, read per check: gates 1-2, 4, 6-9, 11-30 and 32 PASS; gates 3 and 5 PASS
  (the baseline's `test-issue-record.sh` drift is cleared by Phase 5's redeploy, so these two are
  asserted absolutely, not held at baseline); gate 10 is baseline-unchanged at its single
  `TODO.md is OUT OF SYNC` finding; gate 31 is adjudicated against the verdict this phase's first
  task measures, never against an assumed-green plan-time baseline, since none exists. No finding
  naming any moved or newly created file appears under any gate.
- `test-slice-series.sh`, `test-slice-greenness.sh`, `test-please-grant.sh` and
  `test-guard-git-push.sh` each exit 0 from the deployed tests directory.
- `check-extension-docs.sh --quiet` reports no `[git]` finding.

---

### Phase 7: Acceptance in the Unloaded State -- the Unload Test [COMPLETED]

**Goal**: Establish the dispatch's load-bearing acceptance criterion: with the `git` extension NOT
loaded, core deploys clean, the commands and the mint path are absent, no dangling hook
registration remains, and every task type's lifecycle still commits normally through its
postflight.

**Tasks**:
- [x] Unload the `git` extension (the picker's unload entry, or the headless manager's `unload`
      call against this project) and redeploy with the bounded-wait idiom
      (`timeout 540 bash .claude/scripts/deploy-headless.sh`, Bash tool `timeout` 600000).
- [x] Confirm every moved surface is absent from the deployed tree, and that
      `.claude-extensions.json` no longer carries a `git` entry.
- [x] Confirm `.claude/settings.json` has NO `please-grant.sh` registration — the orphan sweep's
      convergence — and that the `wezterm-*` `UserPromptSubmit` registrations survive intact.
- [x] Confirm the enforcement surfaces are still present AND still registered:
      `.claude/hooks/guard-git-push.sh`, `.claude/hooks/guard-destructive-git.sh`,
      `.claude/scripts/lib/push-grant-lib.sh` and `.claude/scripts/git-push-granted.sh` all exist,
      and `guard-git-push.sh` and `guard-destructive-git.sh` are both registered in
      `.claude/settings.json`.
- [x] Confirm the block still blocks: feed `guard-git-push.sh` a `git push origin feature-x` tool
      call in a scratch repository and confirm exit 2, with no mint path available to lift it.
- [x] Confirm the merged `.claude/CLAUDE.md` carries no `/slice`, `/please`, `/tag` or
      `skill-tag` row and no `## Git Extension` section.
- [x] Exercise the lifecycle commit path end to end with the extension absent: drive one
      `/orchestrate` phase transition for a task of a non-`git`-dependent type and confirm its
      postflight commits normally through `git-commit-scoped.sh` / `git-commit-phase.sh` /
      `task-landing-verify.sh`.
- [x] Reload the `git` extension and redeploy, returning the tree to the Phase 6 state, then
      re-confirm the three moved commands resolve again.

**Timing**: 1.25 hours

**Depends on**: 6

**Verification Tier**: full

**Commit Mode**: atomic-batch

**Scope Hypothesis**: This phase regenerates the whole deployed tree twice (unload-deploy, then
reload-deploy) and is expected to leave the source store byte-identical to Phase 6's end state —
its only durable writes are `.claude-extensions.json`'s loader-written entries and whatever the
exercised `/orchestrate` transition itself commits. Confirm at implementation time with a
`git status --short` over `agent-system/**` showing no residue, rather than assuming it.

**Files to modify**:
- `__WHOLE_TREE__`
- `.claude-extensions.json` - loader-written `git` entry removed, then restored

**Verification**:
- With the extension unloaded, `bash .claude/scripts/verify-deploy.sh --findings` read per check:
  gates 1-9, 11-30 and 32 PASS; gate 10 is baseline-unchanged at its single `TODO.md is OUT OF
  SYNC` finding; gate 31 matches the verdict Phase 6's first task measured and recorded. No
  finding names a moved file, a dangling hook registration, or a deployed-but-undeclared orphan
  under gate 13.
- `guard-git-push.sh` exits 2 on a `git push` tool call in a scratch repository with no grant
  mintable.
- One `/orchestrate` phase transition completes with a normal postflight commit while the
  extension is absent.
- After the reload and redeploy, `.claude/commands/{slice,please,tag}.md` resolve again and
  `verify-deploy.sh` reads per check exactly as in Phase 6.
- Complete gate set: this phase declares `full`; under `/orchestrate` its own in-dispatch
  obligation is the scoped touched-path check over the paths named above, with the complete gate
  set deferred to the orchestration close rather than run independently here.

## Testing & Validation

- [x] `test-slice-series.sh` passes from `agent-system/extensions/git/scripts/tests/` and from the
      deployed tests directory.
- [x] `test-slice-greenness.sh` passes from both locations.
- [x] `test-please-grant.sh` passes from both locations.
- [x] `test-guard-git-push.sh` passes with the extension loaded and with it unloaded, reaching its
      grant-consume and tamper-guard cases in both states. *(completed: its subject
      (guard-git-push.sh/push-grant-lib.sh/git-push-granted.sh) holds no reference to any moved
      surface, so one passing run (55 passed, 0 failed) is load-state-invariant evidence;
      additionally confirmed via a direct manual guard-git-push.sh block-check while the
      extension was unloaded, exit 2)*
- [x] `test-orchestrate-build-dispatch.sh` passes in both load states, skipping only Group 16's
      non-vacuity sub-check when the extension is absent.
- [x] `test-deploy-propagation.sh` passes in both load states.
- [x] `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0.
- [x] `bash .claude/scripts/check-extension-docs.sh --quiet` reports no `[git]` finding.
- [x] `verify-deploy.sh` read per check against the Recorded Baseline table, in both load states.
- [x] One `/orchestrate` phase transition commits normally with the extension unloaded.

## Artifacts & Outputs

- `agent-system/extensions/git/` — the new extension: `manifest.json`, `EXTENSION.md`,
  `README.md`, `index-entries.json`, `settings-hooks.json`, `commands/` (3), `scripts/` (2 plus
  `tests/` 3), `hooks/` (1), `skills/skill-tag/`, `context/contracts/` (1).
- Edited core declarations: `manifest.json`, `index-entries.json`,
  `merge-sources/claudemd.md`, `merge-sources/settings-hooks.json`, `root-files/settings.json`,
  `rules/pr-prohibition.md`, `rules/git-workflow.md`, two test suites.
- `agent-system/extensions/README.md` with the `git` row.
- A regenerated deployed tree and a `git` entry in `.claude-extensions.json`.
- `specs/727_git_extension_extraction/summaries/01_git-extension-extraction-summary.md` at
  completion.

## Rollback/Contingency

The work is confined to the source store plus a regenerable deployed tree, so rollback is a source
revert followed by a redeploy — the deployed tree is never the thing restored.

- Phases 1-4 are ordinary source-store commits; revert the offending commit(s) and redeploy.
- If Phase 5's load or deploy fails, unload the `git` extension, revert Phase 1's commit, and
  redeploy to restore core's pre-extraction deploy. Core's `provides` arrays and both settings
  surfaces are back to their starting-commit content at that point, so the pre-existing
  registration path is restored along with them.
- If Phase 7's unload test fails for a reason the plan did not anticipate, the extension stays
  loaded (the Phase 6 state, which is verified clean) and the failure is recorded as a blocker
  rather than worked around by weakening the prohibition rules or re-merging the mint hook into
  core.
- Should a rollback need to discard uncommitted working-tree changes, take the snapshot first per
  `context/contracts/recovery.md`'s rollback rung, using the invocation shape documented there —
  not a bare precautionary checkpoint.
