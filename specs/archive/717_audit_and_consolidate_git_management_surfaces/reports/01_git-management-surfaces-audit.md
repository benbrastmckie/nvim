# Research Report: Task #717

- **Task**: 717 - Audit and consolidate the agent system's git-management surfaces
- **Started**: 2026-12-02T23:52:22Z
- **Completed**: 2026-12-02T23:57:57Z
- **Effort**: ~1 session (research only)
- **Dependencies**: 501 (partial, serialization only), 704 (completed), 716 (completed)
- **Sources/Inputs**:
  - Codebase: the seven read-only subject-matter scripts (`commit-source-store-path.sh`,
    `git-commit-phase.sh`, `git-commit-scoped.sh`, `git-push-granted.sh`, `git-snapshot.sh`,
    `slice-series.sh`, `task-landing-verify.sh`), `skills/skill-git-workflow`,
    `commands/please.md`, `commands/slice.md`
  - This record's three in-scope docs: `agent-system/extensions/core/rules/git-workflow.md`,
    `agent-system/extensions/core/context/standards/git-workflow-narrative.md`,
    `agent-system/extensions/core/context/standards/git-staging-scope.md` (read in full, source
    store)
  - `specs/state.json` (`active_projects`) and `specs/archive/state.json` for the ten named
    backlog records' current status, `file_scope`, and `dependencies`
- **Artifacts**: `specs/717_audit_and_consolidate_git_management_surfaces/reports/01_git-management-surfaces-audit.md` (this report)
- **Standards**: report-format.md, subagent-return.md
- **Landing Target**: document-or-manual-section — the eventual plan this report feeds edits
  `agent-system/extensions/core/rules/git-workflow.md` and
  `agent-system/extensions/core/context/standards/git-workflow-narrative.md` (cross-reference
  convention fix, push-grant pointer addition); no script edit lands under this task per its own
  constraints.

## Executive Summary

- All seven audited scripts should **stay separate**. Each occupies a distinct point in the
  commit/push/snapshot/landing lifecycle, and three (`git-commit-phase.sh`,
  `commit-source-store-path.sh`, `git-push-granted.sh`) are deliberately layered on top of or
  beside `git-commit-scoped.sh` rather than duplicating it. No merge is warranted.
- The ten-record backlog cross-check found the dependency graph **already correctly ordered**:
  every record that shares a path with this task's file_scope already has (directly or
  transitively) a dependency edge ordering it after task 717. No blocking edge is missing.
  One non-blocking, legibility-only edge is optional (see Recommendations).
- Two of the ten named records are already closed and genuinely redundant for this audit's
  purposes, but for a reason distinct from the audit tool's own path-overlap signal: one
  (`task_landing_target_requirement`) turned out, on reading its own summary, to be an
  **unrelated same-named concept** (a task-creation "landing target" field, not git branch
  landing) that happens to share no paths with this task and needed no edge in the first place.
- One genuine, narrow documentation gap was found: `git-push-granted.sh` — the fail-closed,
  consent-gated push wrapper — is named only once across the two in-scope rule/narrative files,
  and only in a negative ("never calls ... itself") context. Its mechanism is otherwise
  documented only in `commands/please.md` (read-only subject matter, not edited here).
- One mechanical, low-risk cross-reference inconsistency was found and is cheap to fix in a
  follow-on plan: references to `git-staging-scope.md` from `rules/git-workflow.md` and
  `context/standards/git-workflow-narrative.md` are split between the bare `context/standards/...`
  form and a `.claude/context/standards/...`-prefixed form for the *same* target file, while
  every reference to `git-workflow-narrative.md` itself consistently uses the bare form.

## Context & Scope

This task is research-first and documentation-only by its own constraints: it must not change
any of the seven scripts, and any script change this research concludes is warranted becomes a
proposed successor record rather than work performed here. Its own `file_scope` is three
documentation surfaces only (`rules/git-workflow.md`, `context/standards/git-workflow-narrative.md`,
`context/standards/git-staging-scope.md`, all under `agent-system/extensions/core/`, the source
store this task's description names as its edit target). The seven scripts and three commands
named as "subject matter" were read for understanding only, never edited.

The task asks for four deliverables: (1) a stay-or-collapse verdict per script; (2) a
reconciliation against ten named backlog records; (3) any missing dependency edges among those
records; (4) doc consolidation findings limited to the three in-scope files. All four are
addressed below. This report's own terminus, per the task description, is a plan plus
dependency-edge proposals — no script or doc edit was made in this phase.

## Findings

### 1. Per-script stay/collapse verdict

| Script | Lines | Verdict | Reason |
|---|---|---|---|
| `git-commit-scoped.sh` | 1495 | **Stay separate** (the base primitive) | "The single sanctioned implementation of the scoped-commit contract": owns the add+commit mutex serialization, the V2/V3/V5/V6/V8/V9/V10/V13 gate family, and the honest-index-rows addendum. Every other commit-producing script in this audit either calls it directly or is intentionally orthogonal to it. |
| `git-commit-phase.sh` | 954 | **Stay separate** (a deliberate layer above `git-commit-scoped.sh`) | Exists to close one specific, documented incident (a hand-typed `stage_paths` array silently dropping one of ten regenerated files). It derives the stage list mechanically from a phase's own progress file, runs the Phase-Commit Containment Self-Check, and then **invokes `git-commit-scoped.sh` unpiped internally** — confirmed by direct read of its invocation site (`bash "${SCRIPT_DIR}/git-commit-scoped.sh" ...`). Collapsing it would either lose the mechanized derivation (reintroducing the incident) or duplicate `git-commit-scoped.sh`'s own gate family inline. |
| `commit-source-store-path.sh` | 175 | **Stay separate** | Commits exactly one path in a **second repository** (a different git toplevel from the one running the phase commit), under its own dedicated, FAIL-OPEN-UNCONDITIONALLY contract and its own exit-code vocabulary that never collides with `git-commit-scoped.sh`'s. `git-commit-scoped.sh` has no notion of a second repository at all. Merging would force a single script to carry two incompatible failure postures (`git-commit-scoped.sh`'s own gates are not globally fail-open; this script's caller is explicitly told it must *never* treat a non-zero exit as fatal). |
| `git-push-granted.sh` | 141 | **Stay separate** | Explicitly documented as diverging from `git-commit-scoped.sh`'s own mutex posture: `git-commit-scoped.sh` fails OPEN on a lock-acquire failure; this script FAILS CLOSED on every verification step (grant lookup, HMAC check, categorical exclusion) because there is no safe residual for an unauthorized push the way there is for a commit race. The header comment says this explicitly: "Do not inherit git-commit-scoped.sh's fail-open direction into this file." A push and a commit are different consent models (local, agent-initiated vs. remote, human-gated) and must not share an implementation. |
| `git-snapshot.sh` | 710 | **Stay separate** | A pre-destructive-operation backup/recovery mechanism (stash, WIP branch, or non-reverting backup plus a short-lived freshness marker `guard-destructive-git.sh` consumes), not a commit mechanism. Its one commit-adjacent touchpoint is `--branch` mode's WIP commit on a scratch branch, which is a recovery artifact, not a task commit. No overlap in trigger, caller, or purpose with the six commit/push scripts. |
| `task-landing-verify.sh` | 414 | **Stay separate** | Verifies, after the fact and read-only (except for appending one proof record), whether a task's already-landed commits are actually on the integration branch, attributable, and not superseded or missing from the working tree (V1-V5). It changes no ref and writes no commit; it runs from `update-task-status.sh`'s postflight landing gate, a different lifecycle point from any commit script. |
| `slice-series.sh` (git extension) | 1280 | **Stay separate** | Lives in a different extension (`git`, not `core`), is driven exclusively by the user-only `/slice` command, and by its own header's explicit, test-asserted constraint **never calls `git commit`, `git push`, `git checkout`, `git switch`, `git merge`, `git rebase`, `gh`, or `glab`**. It builds and advances per-slice refs via `git commit-tree` + compare-and-swap `git update-ref`, an entirely different mechanism from the HEAD-based scoped commits the other six scripts produce. No shared code path, no shared caller, no shared trigger. |

**Overall verdict**: none of the seven should collapse into another. The apparent redundancy
("many scripts touch git") dissolves once each script's actual trigger, caller, and failure
posture are read: three pairs/one set of layered scripts were deliberately designed this way,
not organically duplicated. This matches the task's own warning not to merge for count's sake.

### 2. Backlog reconciliation (the ten named records)

| Record | # | Status | Shares a path with 717's file_scope? | Verdict |
|---|---|---|---|---|
| `task_landing_target_requirement` | 479 | completed (archived) | No | **Already redundant/closed**, and for a reason the audit tool's path signal cannot see: reading the archived summary shows this record implemented an unrelated same-named concept — a task-creation-time "landing target" declaration field (library module / theorem-index-row / document-or-manual-section / tracked probe), nothing to do with git branch landing or `task-landing-verify.sh`. No action needed. |
| `shared_extension_metadata_commit_containment` | 508 | completed | No | **Already redundant/closed.** `file_scope` was `manifest.json`/`creating-extensions.md`/sync-script territory, disjoint from this task's three docs. |
| `enumeration_grep_sweeps_gitignored_venv` | 511 | not_started | No | **Still needed, unrelated.** `file_scope` is `context/standards/shell-script-testing.md` only (a `git grep` vs. plain `grep` scoping rule for a different standard). No edge to 717 required. |
| `phase_commit_boundary_mechanical_check` | 513 | completed | No | **Already redundant/closed.** `file_scope` was `phase-closure.md`/`system-defect-discrimination.md`/`skill-base.sh`/`system-defect-record.sh` — the phase-closure mechanism, not this task's three docs. |
| `scoped_commit_staged_vs_worktree_divergence` | 524 | not_started | **Yes** — `git-staging-scope.md` (+ `git-commit-scoped.sh`) | **Still needed; already correctly ordered.** `dependencies: [461, 484, 501, 717]` — already depends directly on 717. This is the record most likely to extend the very prose this task may touch, so the existing edge is correct and sufficient. |
| `source_store_commit_and_registration_review` | 536 | not_started | **Yes** — `git-staging-scope.md` (+ `git-commit-scoped.sh`) | **Still needed; already correctly ordered,** transitively: `dependencies: [524]`, and 524 depends on 717. |
| `git_commit_scoped_gate_refusal_diagnostic` | 553 | not_started | No (only `git-commit-scoped.sh` + its test; not the docs) | **Still needed; already correctly ordered,** transitively: `dependencies: [536, 548]`, chaining through 536→524→717. |
| `stall_signal_counts_unattributed_commits` | 570 | completed | **Yes** — `git-staging-scope.md` (shared, but closed) | **Already redundant/closed.** Shared a path at the time it was open, but it is done; no edge needed now. |
| `branch_aware_orchestration_and_squash_landing` | 655 | not_started | **Yes** — all three in-scope docs, plus `git-commit-scoped.sh`/`git-commit-phase.sh` | **Still needed; already correctly ordered.** `dependencies` already includes both `513` and `717` directly (plus `553`, itself chained to 717). This is the highest-overlap record the audit tool flagged, and it is already wired correctly. |
| `two_root_contract_dispatch_and_commit_scripts` | 670 | **hold** | **Yes** — `git-staging-scope.md` (confirmed via this task's own `audit_verdict.verdicts_detail`, `shared_paths: ["...git-staging-scope.md"]`) | **Still needed (held); already ordered transitively, no edge strictly missing.** `dependencies: [513, 536, 553, 567, 669]` — no direct edge to 717, but 670→553→536→524→717 (and 670→536→524→717) already orders it after 717 in every resolvable path. See Recommendations for an optional, non-blocking direct edge. |

**Reconciliation summary**: of the ten, four are already completed/archived and need no action;
one (511) is open but genuinely unrelated; five (524, 536, 553, 655, 670) touch this task's
docs or neighboring scripts and are **already** either directly or transitively ordered after
717 — the backlog's existing dependency graph is sound for this subset, confirming the
dispatch's own "BACKLOG AUDIT" note that the real overlap was "addressed by construction."

### 3. Missing dependency edges

**None are strictly missing.** Every one of the five open, overlapping records (524, 536, 553,
655, 670) already resolves to a path through the dependency graph that orders it after 717,
either directly (524, 655) or transitively through 524/536/553 (536, 553, 670). A graph-walk
confirms no record in this ten-item set can be admitted for dispatch ahead of 717 while
honoring its existing declared edges.

One **optional, non-blocking** edge is worth recording for legibility even though it changes no
admission outcome: `670` (`two_root_contract_dispatch_and_commit_scripts`, currently on hold)
could carry a direct `717` entry in its own `dependencies` array, alongside its existing `536`
edge, so a future reader does not have to walk three hops to see that it is ordered after this
task. Because 670 is held, this is a clarity improvement only, not a correctness fix, and should
not be spent effort on ahead of the two genuine documentation findings below.

### 4. Documentation consolidation (within this task's three in-scope files)

The three files are a deliberate, already-well-executed three-layer design, not organic
duplication:

- `rules/git-workflow.md` — the eager core: every commit-format table, forbidden-operation
  list, and write-gating prohibition an agent must know *before* acting.
- `context/standards/git-workflow-narrative.md` — explicitly "the lazily-loaded companion":
  mechanism detail, incident records, and narrative, never itself a pre-action gate.
- `context/standards/git-staging-scope.md` — the deep, separately-scoped staging-scope contract
  (per-operation scopes, the full V-gate exit-code table, cross-process serialization).

Reading all three in full against each other turned up no outright contradiction — every
cross-referenced claim (branch admission refusal conditions, the destructive-git exemption
list, the history-rewrite permitted-forms list, the `git-commit-scoped.sh` exit-code table
mirrored in `git-staging-scope.md`) is consistent between files, and the narrative file's own
header already states its non-duplicative intent ("The eager core keeps X in full; the detail
behind it is Y"), which the actual text honors. Two genuine, narrow findings, both cheap to fix
and both suited to a plan rather than action here (this record is documentation-audit-only, not
a doc-edit record):

- **Finding A — inconsistent cross-reference form for `git-staging-scope.md`.** Within
  `rules/git-workflow.md` itself, three references to `git-staging-scope.md` use the bare
  `context/standards/git-staging-scope.md` form (lines 44, 50, 61 in the source-store copy) and
  three use the `.claude/context/standards/git-staging-scope.md`-prefixed form (lines 79, 110,
  184) — for the *same* target file. `context/standards/git-workflow-narrative.md` carries the
  same split for its own two references to `git-staging-scope.md` (line 34 prefixed, line 56
  prefixed) while every reference anywhere in these three files to `git-workflow-narrative.md`
  itself (nine occurrences, confirmed by `grep`) consistently uses the bare form. This repo's own
  stated convention (`.claude/CLAUDE.md`: "plain backticked path references resolved on demand")
  is the bare form; the `.claude/`-prefixed occurrences naming `git-staging-scope.md` are the
  outliers. This is textual drift, not a deliberate distinction — nothing in either file explains
  why `git-staging-scope.md` alone gets a mixed, inconsistent treatment relative to its sibling
  narrative file. Low risk, mechanically verifiable, and cheap: five occurrences to normalize to
  the bare form (`rules/git-workflow.md` lines 79, 110, 184; `git-workflow-narrative.md` lines 34,
  56).
- **Finding B — `git-push-granted.sh` is a documentation gap in these two files.** Across
  `rules/git-workflow.md` and `git-workflow-narrative.md` combined, `git-push-granted.sh` is
  named exactly once (`git-workflow-narrative.md`'s Milestone Completion section), and only in a
  negative context ("never ... calls ... `git-push-granted.sh` ... itself"). Unlike
  `git-snapshot.sh`, `git-commit-scoped.sh`, `git-commit-phase.sh`, `task-landing-verify.sh`, and
  `commit-source-store-path.sh` — each of which gets a dedicated explanatory treatment somewhere
  in these two files — `git-push-granted.sh`'s own mechanism (grant-consume, the documented
  fail-CLOSED divergence from `git-commit-scoped.sh`'s fail-open mutex posture, `--revoke`,
  upstream-tracking repoint-and-report) is positively documented only in `commands/please.md`
  (read-only subject matter here, not edited by this task). `rules/git-workflow.md`'s own push
  bullet names only the `/please` exception and `pr-prohibition.md`, never the script. Given that
  the fail-closed-vs-fail-open divergence is a genuine safety-relevant fact (an agent reading only
  `rules/git-workflow.md`/`git-workflow-narrative.md` would have no reason to expect push
  verification behaves more strictly than commit verification), a short named pointer from
  `rules/git-workflow.md`'s "Never Run" push bullet to `git-push-granted.sh` (mirroring the
  existing pointer pattern for `git-snapshot.sh` two bullets below it) would close this gap without
  duplicating `please.md`'s own usage documentation.

No other duplication or contradiction was found in the three in-scope files. In particular, the
exit-code table `git-staging-scope.md` mirrors from `git-commit-scoped.sh`'s own header is an
explicitly declared, intentional duplication-for-reader-convenience ("this subsection mirrors
that table here so a reader of this document is not left to open the script for it") — a real,
accepted two-copy maintenance point, but a pre-existing, deliberate design choice, not a new
finding.

## Decisions

- No script collapse is proposed: all seven audited scripts stay separate, on the evidence in
  Finding 1.
- No dependency edge is required among the ten named backlog records to correctly order them
  relative to 717: the existing graph is sound. One optional, non-blocking edge (670→717) is
  named in Recommendations for legibility only.
- Doc consolidation is scoped to two narrow, low-risk fixes (Findings A and B above); no
  restructuring of the three-file layered design is proposed, since that design is already sound.

## Recommendations

1. **Plan item (doc fix, Finding A)**: normalize the five `.claude/context/standards/git-staging-scope.md`-prefixed
   cross-references (`rules/git-workflow.md` lines 79, 110, 184; `git-workflow-narrative.md`
   lines 34, 56, source-store line numbers) to the bare `context/standards/git-staging-scope.md`
   form, matching the convention already used for every reference to `git-workflow-narrative.md`
   itself. Mechanical, low-risk, no content change.
2. **Plan item (doc fix, Finding B)**: add one short, named pointer from `rules/git-workflow.md`'s
   `git push --force` / `/please` exception bullet to `git-push-granted.sh`, naming its
   fail-closed divergence from `git-commit-scoped.sh`'s fail-open mutex posture (one sentence,
   cross-referencing `git-workflow-narrative.md` for any further detail if the plan judges one
   needed there too). Does not duplicate `commands/please.md`'s own usage documentation.
3. **Optional, non-blocking**: add `717` to `670`'s (`two_root_contract_dispatch_and_commit_scripts`)
   `dependencies` array alongside its existing `536` entry, for direct legibility. Not required
   for correctness (already transitively ordered) and the record is on hold regardless — defer
   this to whichever operator action next touches that held record, rather than spending a
   dedicated action on it now.
4. **No further action** on the other eight backlog records: four are closed and correctly so
   (479, 508, 513, 570), one is open but genuinely unrelated (511), and the remaining open,
   overlapping three (524, 536, 553) already carry correct edges.

## Risks & Mitigations

- **Risk**: a future plan for this task scope-creeps into editing one of the seven scripts
  (e.g. "while we're there, also fix X in `git-commit-scoped.sh`"). **Mitigation**: the task's
  own constraint is explicit — any script change concluded warranted becomes a proposed successor
  record, never work done here; this report proposes none.
- **Risk**: the two doc fixes (Findings A/B), though small, land inside files several other open
  records (524, 536, 553, 655, 670) also declare in their own `file_scope`. **Mitigation**:
  both fixes are additive/cosmetic (a path-prefix normalization and one new sentence) rather than
  restructuring, minimizing merge-conflict surface with those records' own eventual edits; the
  existing dependency edges already serialize 524/536/553/655 behind this task's completion.
- **Risk**: landing-verification or phase-commit-boundary breakage, which the task's own
  constraints explicitly forbid. **Mitigation**: this research touched no script and proposes no
  change to `task-landing-verify.sh` or `git-commit-phase.sh`'s Containment Self-Check; both are
  recommended to stay exactly as they are.

## Context Extension Recommendations

None. This is a `meta` task operating entirely within the existing, already-indexed
`context/standards/git-staging-scope.md` / `git-workflow-narrative.md` / `rules/git-workflow.md`
trio; no new topic was discovered that lacks a home in existing context documentation.

## Appendix

- Scripts read in full or by targeted section: `commit-source-store-path.sh` (full, 175 lines),
  `git-push-granted.sh` (full, 141 lines), `git-commit-phase.sh` (header + invocation site,
  954 lines total), `git-commit-scoped.sh` (header, 1495 lines total), `git-snapshot.sh` (header,
  710 lines total), `task-landing-verify.sh` (header, 414 lines total), `slice-series.sh` (header,
  1280 lines total, `git/scripts/`).
- Docs read in full: `rules/git-workflow.md` (219 lines), `context/standards/git-workflow-narrative.md`
  (325 lines), `context/standards/git-staging-scope.md` (1362 lines) — all source-store copies
  under `agent-system/extensions/core/` (the deployed `.claude/` tree is stale relative to these
  per this dispatch's own deploy-freshness-context; source store read directly throughout).
- Commands read for context (not edited): `agent-system/extensions/git/commands/please.md`
  (header + usage sections).
- Backlog lookups: `jq` queries against `specs/state.json`'s `active_projects[]` (by
  `project_number` and by `project_name`) and `specs/archive/state.json`'s `archived_projects[]`,
  plus this task's own `audit_verdict.verdicts_detail` array for the `shared_paths` signal on
  record 670.
- grep queries used for Finding A: `grep -n "git-staging-scope.md\|git-workflow-narrative.md"`
  run independently against each of the three in-scope files.
