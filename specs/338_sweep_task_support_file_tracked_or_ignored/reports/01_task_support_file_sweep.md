# Research Report: Task #338

**Task**: 338 - Sweep every task-support file a producer writes under specs/ and classify each
as tracked or ignored
**Started**: 2026-11-30
**Completed**: 2026-11-30
**Effort**: ~3 hours (research)
**Dependencies**: None blocking; depends on an already-completed sibling task (`.plan-revised.json`,
29th ephemeral class member) whose shape this report's primary recommendation directly mirrors.
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md`,
  `agent-system/extensions/core/context/standards/working-tree-residue-disposition.md`,
  `agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh`,
  `agent-system/extensions/core/context/formats/progress-file.md`,
  `agent-system/extensions/core/context/patterns/subagent-continuation-loop.md`,
  `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`,
  `agent-system/extensions/core/scripts/orchestrate-build-aux-dispatch.sh`,
  `agent-system/extensions/core/context/formats/issue-log.md`
- Live repo state: `git ls-files`, `git status`, `git log --all` against this same repository
  (the "nvim" consumer repo the task's own WHY section measured)
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The two 57-day-old premises behind this task are **partially stale**: the lib has grown from
  the "42-pattern enumeration" cited in the task description to a **29-member** canonical class
  (confirmed live in `runtime-file-patterns.sh` and `orchestrator-runtime-files.md`'s Class
  Table), and a **second, broader** disposition document
  (`working-tree-residue-disposition.md`, with its own advisory checker
  `check-working-tree-residue.sh`) now exists and already correctly classifies several things
  this task's WHY section worried were uncovered (`records/*.jsonl`, `.decisions.json`,
  `issues.jsonl`, `metrics.jsonl` — Class D). Re-deriving against live code, not the task
  record's own figures, was essential: `42` is wrong by the task's own re-check, `29` is right.
- Of the four numbered items in the WHY section, two are **still live, unaddressed gaps**
  (`progress/` family, `.blocker-research.json`), one (`tools/` under a task directory) has **no
  live producer** and is not a runtime-file-patterns candidate at all, and one (whole untracked
  task directories, items 193/335) is **resolved by task-number churn and normal archival** — the
  two cited paths no longer exist under those names/slugs because task numbers were reused by a
  vault operation since the record was drafted, and the task genuinely named by the adjacent
  slug (335, now `specs/archive/335_gate_modified_files_excursion_at_staging/`) has already
  completed and is cleanly tracked.
- **New finding beyond the task's own WHY section**: `.spawn-return.json` (core, `skill-spawn`)
  and `.vet-findings.json` (cslib, `skill-cslib-vet`) are the same single-dispatch-scratch shape
  as `.blocker-research.json`/`.drift-inspection.json` — written by one agent, consumed once by
  the orchestrating skill, no freshness gate — and are currently untracked only by the accident
  of being `rm -f`'d (spawn) or never cleaned up at all (vet-findings) before any commit runs,
  never by a gitignore pattern. `.vet-findings.json` is cslib-owned (out of this task's
  `agent-system/extensions/core/**` edit target) and is flagged as a follow-up, not fixed here.
- **Recommended ruling on `progress/`** (the dominant volume item, ~3,975 currently tracked
  instances in this repo alone): classify as a new, 30th **Ephemeral** (directory-class) member,
  pattern `**/progress/`, by the standard's own freshness-gate test — confirmed by direct
  inspection of its one read site (`general-implementation-agent.md`: "The progress file is the
  primary resume point") and corroborated by the codebase's own `issue-log.md`, which already
  states a progress file "is itself overwritten across continuations" and routes anything worth
  keeping through `issue-record.sh` instead. Already-tracked instances are untracked via the
  existing, generic `init-specs.sh` mechanism — no new migration code needed.
- **Recommended ruling on `.blocker-research.json`**: new, 31st Ephemeral member, structurally
  identical to the existing `.drift-inspection.json` entry (same aux-dispatch chain, same
  consumed-once-then-deleted lifecycle, same absence of any freshness gate) — the clearest,
  lowest-risk fix in this report. One already-tracked instance exists in
  `specs/archive/372_conclusion_stage_report_block_and_caller_split/.blocker-research.json` and
  needs the standard `git rm --cached` remediation.

## Context & Scope

This is a `meta` task; the edit target is `agent-system/extensions/core/**` (never `.claude/**`),
per `rules/source-store-deploy-boundary.md`. This research phase enumerates and classifies; it
makes no source-store edits — those are APPLY-phase (plan/implement) work. The task's own
CONSTRAINTS section was honored: every WHY-section claim was re-verified by grep/`git` against
live state rather than trusted from the 57-day-old record (see "Carried-Figure Discipline"
below), and the bare-vs-suffixed `.return-meta.json` distinction and the
`.orchestrator-handoff.json`/`.return-meta.json` tracked status were both left untouched and
unquestioned throughout.

## Findings

### Carried-Figure Discipline: re-verifying the task record's own premises

| Claim in the dispatch (recorded 57 days ago) | Live re-check | Verdict |
|---|---|---|
| "the 42-pattern enumeration the lib already renders" | `RUNTIME_FILE_PATTERNS` in `runtime-file-patterns.sh` has **29** entries today (confirmed by direct array count and the file's own header: "Exports one canonical record per class member (29 total)") | **Stale** — the lib has been extended five times since this record's figures were taken (through `.decisions-lock`/`.issues-lock`/`.metrics-lock`/`.central-errors-lock`/`gate-cache`/`gate-lock`/`untracked-backup`/`.plan-revised.json`, per the lib's own comment history), not grown to 42. Use 29 as the current baseline for any plan/implement phase, not 42. |
| "~2,000 such [`progress/`] files are TRACKED in nvim's history... 391 phase-1-progress.json, 382 phase-2..." | `git ls-files -- 'specs/**/progress/*'` returns **3,975** currently tracked files today | **Directionally confirmed, magnitude understated** — the family has roughly doubled since the figure was taken; the underlying problem (unbounded growth with zero gitignore coverage) is unchanged in kind, worse in scale. |
| `.blocker-research.json`: "ZERO mentions in the standard, ZERO in the lib... FOUR live scripts write or read it" | Confirmed: zero hits in `orchestrator-runtime-files.md`/`runtime-file-patterns.sh`; `orchestrate-build-aux-dispatch.sh`, `orchestrate-cycle-plan.sh`, `orchestrate-cycle-postflight.sh`, and `territory-contention-lib.sh` all reference it live | **Confirmed, still live** |
| `tools/` under `specs/193_improve_docs_presentation/` | That task number now resolves to a **different** task (`specs/archive/193_carry_territory_in_base_mode_dispatch_briefs/`) — task numbers are reused across vault operations (see `rules/state-management.md`), so the cited path is gone by renumbering, not by a fix. No live producer of `specs/*/tools/` exists anywhere in `agent-system/extensions/` today (`grep` across all extensions' scripts/agents/skills for a `tools/`-under-task-dir write returns nothing), and no `tools/` directory exists anywhere under `specs/` or `specs/archive/` today. | **Un-re-derivable as a recurring class** — it was a one-off agent choice, not a scripted mechanism; see Recommendations. |
| `specs/335_gate_modified_files_excursion_at_staging/` untracked because never staged | That exact slug is now `specs/archive/335_gate_modified_files_excursion_at_staging/` — **completed and cleanly tracked** (`git log` shows five phase commits plus a final "complete implementation" commit, and the task was later archived in a bulk `todo: archive 39 completed tasks` commit) | **Resolved**, independently of this task |

### The `progress/phase-{P}-progress.json` family

**Producer**: every implementation-capable agent across every extension (confirmed in core's
`general-implementation-agent.md` at least twice, and the format doc
`context/formats/progress-file.md` documents it as a cross-extension convention), created at
phase start and updated after each objective.

**Reader**: the SAME dispatch, mid-phase; a successor subagent after a context-exhaustion
handoff (`subagent-continuation-loop.md`'s `continuation_context.progress_path`); and a human
operator reading a handoff's `## Current State` pointer.

**Freshness gate at the read site — NONE.** `general-implementation-agent.md` line 62 states
plainly: "The progress file is the primary resume point." No mtime check, no
`dispatch_start_ts` comparison, and no `session_id` check gate this read anywhere in
`subagent-continuation-loop.md` — contrast this directly with the SAME document's own treatment
of the loop guard's session-ID check (used only to abort a continuation, not to validate the
progress file itself) and with the handoff artifact's own documented mtime gate in
`handoff-schema.md`. This is an exact match for the two-class split's own stated ephemeral test:
"a file a resume/read site trusts with NO freshness check is ephemeral, because a stale
git-restored copy would silently corrupt live state."

**Corroborating evidence from the codebase's own design intent**: `context/formats/issue-log.md`
line 326 already states, independent of this audit, that a failed approach recorded in a
progress file's `approaches_tried[]` "is itself overwritten across continuations" and that
anything worth keeping past the current phase should ALSO go through `issue-record.sh` — i.e.
the system already treats the progress file as transient scratch and routes durable record-
keeping elsewhere. The classification this report recommends is not introducing a new judgment;
it is making the gitignore policy match a design intent the codebase already states in prose.

**Current git disposition**: tracked, unconditionally, at volume — 3,975 files today across this
one repo, growing by roughly one new file per implementation phase across every task in every
extension, never cleaned up (no cleanup site is documented anywhere for this family; it survives
indefinitely once an objective completes).

### `.blocker-research.json`

**Producer**: `orchestrate-build-aux-dispatch.sh`'s `blocker-research` aux-dispatch kind, which
instructs a forked research agent to "Write compact JSON to
`${TASK_DIR_ABS}/.blocker-research.json`... Write this file every time, unconditionally."

**Reader**: the very next cycle's `orchestrate-cycle-plan.sh`, which — per that script's own
comment at line ~1530 — "is cleared only when a later cycle confirms a parseable
`.blocker-research.json` carrier," inlines its `summary`/`root_cause`/`solution_path` into the
following plan-revision hop's dispatch prompt, and **deletes it** (`rm -f` at line 1659) in the
same pass that consumes it.

**Freshness gate — none.** This is structurally identical to the already-classified
`.drift-inspection.json` (6th class member): both are per-task aux-dispatch outputs, written by a
fork, read and deleted by the very next `orchestrate-cycle-plan.sh` invocation, with no mtime or
session check anywhere in the chain. `orchestrate-cycle-plan.sh`'s own header literally groups
them together ("the blocker-research/drift-inspection CHAIN").

**Current git disposition**: one already-tracked instance exists at
`specs/archive/372_conclusion_stage_report_block_and_caller_split/.blocker-research.json` —
exactly the kind of accidental tracking the ephemeral class exists to prevent, caught here
because this file has no gitignore coverage at all.

### `tools/` under a task directory — not a recurring producer

The WHY section's third item cited `specs/193_improve_docs_presentation/tools/{reflow.py,
before-after.md, gates-after.txt}` as evidence of an uncovered family. Re-derivation found: (a)
the cited path is gone by task-number reuse, not fix; (b) no script, skill, or agent definition
anywhere in `agent-system/extensions/` writes a `tools/` subdirectory under a task directory
today; (c) no `tools/` directory exists anywhere under `specs/` (active or archived) in this
repo right now. This was a one-off, ad hoc write by an implementation agent doing its own
scratch-tooling, not a scripted mechanism with a stable name `runtime-file-patterns.sh` could
match against. Task 335's own completed work (the `modified_files`-vs-`file_scope` excursion
gate) already establishes, as a **deliberate, documented exemption**, that a write inside a
task's own directory is never flagged as an excursion regardless of what subdirectory name it
uses — so `tools/`-shaped writes are not a bug to gate, they are simply undocumented. See
Recommendations for the proportionate response (a documentation note, not a new ephemeral class
member).

### Whole untracked task directories (WHY item 4) — resolved, not reproduced

Both cited instances (193, 335) no longer exist under those paths; 335's genuinely-matching
successor task completed cleanly and is fully tracked in `specs/archive/`. The general class this
item points at — "a task directory whose producer never staged it" — is already named and
covered, at the advisory-detection level, by `working-tree-residue-disposition.md`'s Class 5
("genuine uncommitted work... the reason the other classes matter") and its `check-working-
tree-residue.sh` detector, which this task's own research did not find any unattributed instance
of in this repo's current `git status` (the working tree's untracked entries at research time —
`specs/664_*`, `specs/718_*`, `specs/730_*`, `specs/735_*`, two `specs/milestones/*` files — are
all freshly-created task directories or milestone artifacts mid-cycle, not stale orphans).

### Already correctly covered (confirmed, not re-litigated)

`metrics.jsonl`, `issues.jsonl`, `.decisions.json`, and the `records/*.jsonl` family (e.g.
`records/full-sweep-owed.jsonl`, `records/close-battery-red.jsonl` — a family this task's own
sweep surfaced as not literally named in the WHY section but present in the lib's broader sibling
document) are all Class D in `working-tree-residue-disposition.md`: "Track deliberately (already
correct)." Confirmed live: `records/full-sweep-owed.jsonl` is currently tracked in both active
and archived task directories, consistent with its documented durable, append-only, freshness-
gated disposition.

### New finding: `.spawn-return.json` and `.vet-findings.json`

Neither is named in the task's WHY section; both surfaced from a broader enumeration sweep
across every extension (not only core), per SCOPE item 1's "by grep over the source store rather
than from this list" instruction.

- **`.spawn-return.json`** (core: `spawn-agent.md`, `skill-spawn/SKILL.md`): written by
  `spawn-agent`, read once by `skill-spawn`'s postflight to create tasks from it, then explicitly
  `rm -f`'d (`skill-spawn/SKILL.md` lines 238 and 647 both remove it). No freshness gate. Not
  currently tracked anywhere in this repo (`git ls-files` returns nothing) — but only because the
  `rm -f` always wins the race against the next commit today; nothing stops a future error path
  from leaving it on disk long enough to be swept into a broad commit. In scope for this task's
  edit target (core).
- **`.vet-findings.json`** (cslib: `cslib-vet-agent.md`, `skill-cslib-vet/SKILL.md`): written by
  `cslib-vet-agent`, read by `skill-cslib-vet`'s postflight for `suggested_fix_tasks`. No cleanup
  site was found anywhere in either file (no `rm -f` of this path), and no freshness gate. Not
  currently tracked in this repo, but has no `rm -f` safety net at all, making it a stronger
  candidate for accidental tracking than `.spawn-return.json`. **Out of this task's edit target**
  (`agent-system/extensions/cslib/**`, not core) — flagged as a cslib-owned follow-up.

### Domain-extension artifact families (surveyed, not classified as residue)

A broader cross-extension grep for task-directory writes also surfaced several domain-specific
durable artifact families with no bearing on the ephemeral/durable split: `book.observation.json`
(books), `budget-metrics.json`/`cost-metrics.json`/`financial-metrics.json`/`funding-metrics.json`
and `budgets/{MM}_*.md`/`drafts/{MM}_*.md` (founder), `pr-description.md`/`pr-response.md`
(cslib), `zulip-response.md` (zulip skill). These follow the same shape as `reports/`, `plans/`,
`summaries/` — per-task durable artifacts a human or a later phase reads deliberately, not
orchestrator control-flow scratch — and are not evaluated further here; they belong to their own
extensions' documentation, not to `runtime-file-patterns.sh`, which is deliberately
extension-agnostic core machinery.

## Recommendations

1. **Add `progress/` as a 30th, directory-class Ephemeral member** of
   `scripts/lib/runtime-file-patterns.sh` (pattern `**/progress/`, probe
   `specs/000_probe/progress/phase-1-progress.json`, Check B regex `/progress/[^/]+\.json$`,
   dir-class flag `1`, basename `progress`). Record the ruling explicitly in
   `orchestrator-runtime-files.md`'s Class Table with the reasoning captured in this report
   (no freshness gate at the one documented read site; the codebase's own `issue-log.md` already
   treats the file as transient). State explicitly, per SCOPE item 3's own requirement, that the
   ~3,975 already-tracked instances are untracked (not deleted) via the existing, already-generic
   `init-specs.sh` untrack mechanism — this requires no new migration code, only running the
   existing mechanism after the pattern is added, exactly as happened for `.plan-revised.json`'s
   four already-tracked instances. This is a plan/implement-phase action, not performed in this
   research dispatch.
2. **Add `.blocker-research.json` as a 31st Ephemeral member**, mirroring `.drift-inspection.json`
   exactly (pattern `**/.blocker-research.json`, non-directory). Untrack the one already-tracked
   instance at `specs/archive/372_conclusion_stage_report_block_and_caller_split/.blocker-research.json`
   via `git rm --cached` per the standard's existing remediation recipe.
3. **Add `.spawn-return.json` as a 32nd Ephemeral member** (core-owned, in scope), on the same
   consumed-once-then-deleted reasoning as `.blocker-research.json`/`.drift-inspection.json`,
   as a defense against the currently-unprotected error path where the `rm -f` is skipped.
4. **Do not add a `runtime-file-patterns.sh` member for `tools/`.** It has no live, scripted
   producer today — adding a gitignore pattern for a name nothing writes would be speculative
   coverage, exactly what `orchestrator-runtime-files.md`'s own "Retired conventions" section
   argues against for the opposite case (a dead convention). Instead, add one sentence to
   `progress-file.md`'s "Directory Structure" section (or an equivalent canonical list of
   sanctioned task-directory subdirectories) naming the five sanctioned subdirectories
   (`reports/`, `plans/`, `summaries/`, `handoffs/`, `progress/`) as the closed set an
   implementation agent should use, and noting that any other ad hoc subdirectory an agent
   creates for its own scratch tooling is the agent's own responsibility to clean up or
   explicitly commit — never left for an automated sweep to discover.
5. **File a cross-extension follow-up** (not performed here, outside this task's core-only edit
   target) for `.vet-findings.json` in the cslib extension: it has the same no-freshness-gate,
   consumed-once shape as the core-owned files above but, unlike `.spawn-return.json`, has no
   cleanup site at all. The cslib extension's own `scripts/lib/`-equivalent (or a cslib-specific
   gitignore pattern) should cover it; this is outside `agent-system/extensions/core/**`.
6. **Leave a check so the enumeration cannot silently fall behind again** (SCOPE item 6): this is
   already structurally in place for the ORCHESTRATOR-runtime subset via
   `scripts/check-runtime-file-tracking.sh`'s Check B (tracked-file scan against the lib's own
   regex array) and, more broadly, via `scripts/check-working-tree-residue.sh`'s advisory
   per-class table. The concrete gap this report identifies is not the absence of a checking
   mechanism — it is that `progress/`, `.blocker-research.json`, and `.spawn-return.json` were
   never added as entries for either existing mechanism to check. No new check script is
   recommended; adding the three members above (Recommendations 1–3) is what makes the existing
   mechanisms cover them.

## Decisions

- Treat the task description's "42-pattern enumeration" figure as superseded; a plan/implement
  phase for this task must re-derive against the live 29-member lib, not the stale figure.
- `tools/` under a task directory is explicitly ruled OUT of `runtime-file-patterns.sh`
  membership — a documentation note is the proportionate response, not a gitignore pattern for a
  name with no live producer.
- `.vet-findings.json` is explicitly ruled OUT of this task's own APPLY scope (cslib-owned, not
  core) and recorded as a named follow-up rather than silently left unmentioned.
- The two WHY-section instances of "whole untracked task directories" (193, 335) are treated as
  resolved by task-number reuse and normal task completion respectively, not as evidence of a
  live, reproducible defect needing a new mechanism in this task.

## Risks & Mitigations

- **Risk**: gitignoring `progress/` at scale (3,975 files) and running `init-specs.sh`'s untrack
  mechanism is a large, repo-wide `git rm --cached` operation. **Mitigation**: the mechanism is
  already generic and already proven at smaller scale (`.plan-revised.json`'s four instances);
  the implement phase should stage this as its own isolated, clearly-labeled commit per
  `rules/git-workflow.md`'s commit-scoping rules, separate from any other change in the same
  phase, so a reviewer can see exactly what was untracked and why.
- **Risk**: a future reader might assume `progress/`'s reclassification discards useful
  implementation history. **Mitigation**: state explicitly in the Class Table entry (as
  recommended above) that the design intent was always transient (citing `issue-log.md`'s own
  prose), and that anything worth preserving is expected to go through `issue-record.sh` or the
  phase's own summary, exactly as the codebase already documents.
- **Risk**: adding `.spawn-return.json`/`.blocker-research.json` patterns could theoretically mask
  a bug if one of these files were ever expected to persist for debugging. **Mitigation**: both
  are explicitly, unconditionally deleted by their own consumer today; gitignoring them changes
  nothing about their on-disk lifetime, only whether an accidental leftover gets committed.

## Context Extension Recommendations

- **Topic**: sanctioned task-directory subdirectory names.
- **Gap**: no single canonical list states which subdirectories under `specs/{NNN}_{SLUG}/` are
  sanctioned artifact locations versus ad hoc agent scratch (the `tools/` finding above).
- **Recommendation**: add a short "Sanctioned task-directory subdirectories" list (reports/,
  plans/, summaries/, handoffs/, progress/, records/, .dispatch/, .lock/) to
  `context/formats/progress-file.md` or a new small standards note, cross-referenced from
  `orchestrator-runtime-files.md`, so a future one-off write like `tools/` is recognizable as
  non-sanctioned at a glance rather than requiring a fresh sweep like this one.

## Appendix

### Search queries used

- `grep -rn "phase-progress\|phase-N-progress.json\|progress/phase\|progress_file\|PROGRESS_FILE" agent-system/extensions/core/{scripts,context,skills,agents}`
- `grep -rln "blocker-research" agent-system/extensions/core/`
- `git ls-files -- 'specs/**/progress/*' | wc -l` → 3975
- `git ls-files -- 'specs/**/.blocker-research.json'` → one archived instance
- `git log --all --oneline -- 'specs/335_*'`
- `find specs -type d -name tools` (repo-wide) → empty
- `grep -rohE 'specs/\{[A-Za-z_]+\}[A-Za-z0-9_./${}-]*\.(json|jsonl|md|lock|patch|log|txt)' */scripts/*.sh */agents/*.md */skills/*/SKILL.md` across all `agent-system/extensions/*`
- `grep -rln "spawn-return"` / `"vet-findings"` across all extensions

### References

- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md`
- `agent-system/extensions/core/context/standards/working-tree-residue-disposition.md`
- `agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh`
- `agent-system/extensions/core/context/formats/progress-file.md`
- `agent-system/extensions/core/context/patterns/subagent-continuation-loop.md`
- `agent-system/extensions/core/agents/general-implementation-agent.md`
- `agent-system/extensions/core/context/formats/issue-log.md`
- `agent-system/extensions/core/scripts/orchestrate-build-aux-dispatch.sh`
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`
- `agent-system/extensions/core/agents/spawn-agent.md`, `core/skills/skill-spawn/SKILL.md`
- `agent-system/extensions/cslib/agents/cslib-vet-agent.md`, `cslib/skills/skill-cslib-vet/SKILL.md`
- `specs/archive/335_gate_modified_files_excursion_at_staging/summaries/`
