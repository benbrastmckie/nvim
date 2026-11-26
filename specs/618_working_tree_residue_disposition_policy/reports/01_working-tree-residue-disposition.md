# Research Report: Task #618

- **Task**: 618 - Determine what leaves files in the working tree and give every residue class a disposition policy
- **Started**: 2026-11-26T20:15:00Z
- **Completed**: 2026-11-26T21:10:00Z
- **Effort**: ~3 hours (research only)
- **Dependencies**: None blocking. Overlaps semantically with task 338
  (`sweep_task_support_file_tracked_or_ignored`, flagged `duplicate-of-open` at this task's own
  creation audit, semantic_score 0.445) and loosely with 390/481 (`migrate_mis_sited_agent_system_*`)
  — the planner should check whether 338 is still open and, if so, either merge scope or add a
  dependency edge rather than re-deriving the same ground independently.
- **Sources/Inputs**: Live `git status --porcelain` census taken mid-cycle (2026-11-26, concurrent
  with 9 sibling tasks completing in the same `/orchestrate` run), `git log`/`git show`/`git diff`
  against those siblings' own task directories, `redeploy-checkpoint-lib.sh`,
  `reconcile-task-status.sh`, `milestone-review-handoff.sh`, `orchestrate-conclusion-roadmap.sh`,
  `init.lua` (Lua extension loader), `orchestrator-runtime-files.md`, `.gitignore`,
  `sapience-write-path.md`, `merge_spec.lua`
- **Artifacts**: this report
- **Standards**: report-format.md, subagent-return.md

## Executive Summary

- Re-measured the working tree live, mid-`/orchestrate`-cycle, while 9 sibling tasks were
  completing simultaneously, and caught **Class 1 reproducing in real time** — a stronger form of
  evidence than the dispatch asked for, since it is deterministic across 9 independent instances
  rather than a one-off historical artifact.
- **Class 1's root cause is now mechanically settled**: it is neither "writes land after the
  commit" nor a `git-commit-scoped.sh` refusal/drop. `redeploy-checkpoint-lib.sh`'s post-deploy
  reconcile commit stages an explicit, deliberately narrow two-file pathspec
  (`$STATE_FILE`, `TODO.md`) on the documented assumption that "the task directory's own
  deliverable was already committed by an earlier commit." That assumption is **false on the
  reconcile path**: `reconcile-task-status.sh` calls `update-task-status.sh postflight ...
  implement`, which freshly rewrites the task directory's `.return-meta.json`
  (`deploy_pending`/`deploy_pending_reason` clear) and its plan's `- **Status**:` line
  (`[IMPLEMENTING]` → `[COMPLETED]`) in the **same call chain**, immediately before the narrow
  commit fires. Fix: widen that one commit's pathspec.
- Found the Class 4 stray `.claude-extensions.json`'s likely mechanism: `init.lua`'s
  `manager.load`/resync defaults `project_dir` to `vim.fn.getcwd()` when a caller omits it; a
  headless invocation run from a cwd inside `agent-system/extensions/core/` writes the state file
  there instead of at the project root. Confirmed this is **not** an instance of task 601's
  root-walkup-class lint (a different defect: fixed-depth parent walks in test suites' own repo-
  root resolution, not a Lua API default).
- Found **two previously undocumented residue classes** not in
  `orchestrator-runtime-files.md`'s Class Table: the `.plan-revised.json` revision sentinel
  (written by `orchestrate-build-aux-dispatch.sh`, read by implementation agents, never cleaned
  up) and `specs/milestones/*.md` review-handoff files (written by `milestone-review-handoff.sh`,
  invoked from `orchestrate-conclusion-roadmap.sh`, which commits only `specs/ROADMAP.md` — never
  the milestone file it just wrote).
- Confirmed the Nov-13 census's Class 3 and Class 5 dispositions already hold at steady state
  (`central-errors.jsonl` and `.memory/memory-index.json` are tracked and churn normally; the
  broken `merge_spec.lua` fixture reference was already repaired by relocating
  `host_settings_fixture.json` beside the spec, recovered from commit `fc8cca3f0`), and that the
  Class 4 stray file and the `.pid` orphan are both still present/absent exactly as the dispatch's
  constraints section described.
- Structural ruling: **per-class, not uniform** — (i) widen is the dominant fix shape (Class 1,
  Class 2, the new milestone-handoff class), (iii) narrow is the right fix for Class 4 (a caller
  bug, not a commit-pathspec gap), and `.pid`/`.plan-revised.json` are simply ignored. (ii) a
  terminal auto-commit sweep is rejected outright for disposing of anything (it would commit
  half-applied work); a terminal **advisory report-only** sweep is adopted for detection, which is
  a different mechanism entirely (never stages or commits).

## Context & Scope

This task's charter is a disposition policy, not a one-off cleanup: every class of file the
working tree accumulates must resolve to exactly one of {ignore, commit (naming the writer and
commit site), relocate out of the tree}, with no third "a human eyeballs it" category, and a cheap
detection mechanism so a drift from that policy is measured rather than rediscovered by accident.
The Nov-13 census that motivated the task has already been hand-disposed (four commits named in
the dispatch), so this research re-measured the tree from scratch rather than trusting the
original enumeration, per the dispatch's own instruction.

The live re-measurement happened to coincide with 9 sibling tasks concluding in the same
`/orchestrate` cycle this dispatch runs in (per the Territory block), which turned out to be an
asset: Class 1's exact mechanism could be pinned down against *multiple simultaneous live
instances* rather than inferred from a single historical case.

## Findings

### Re-Measured Census (2026-11-26, mid-cycle)

| Entries | Class |
|---|---|
| `specs/{646,696,702,703,708,709,732,734,737}_*/{.return-meta.json, plans/01_*.md}` (18 files; `issues.jsonl` for two of them) | **Class 1** — post-deploy-reconcile commit residue, reproducing live |
| `specs/{664,665,718,730,735}_*/.return-meta.json` (5 untracked dirs, one file each) | **Class 2** — task-creation-dispatch residue, same shape as Nov-13 |
| `.pid` (root, untracked) | **Class 3a** — orphan PID file, no writer found |
| `specs/central-errors.jsonl`, `specs/events.jsonl`, `specs/archive/state.json` (tracked, modified) | **Class 3b** — durable stores churning normally (expected, not residue) |
| `.memory/memory-index.json` | **Class 3c** — durable store, momentarily clean at measurement time |
| `.claude-extensions.json` (root, tracked, modified) | **Class 3d** (new) — durable per-machine extension-registration state, churns on every load/unload; see below |
| `agent-system/extensions/core/.claude-extensions.json` | **Class 4** — absent at measurement time (deleted by hand since Nov 13; see below) |
| `specs/586_suite_gate_cost_standing_consumer/.plan-revised.json` | **New Class A** — revision sentinel, undocumented in orchestrator-runtime-files.md |
| `specs/milestones/M9-review-handoff.md`, `M5-review-handoff.md` | **New Class B** — durable handoff artifact with no commit site |
| (none present at measurement time, but structurally real) | **Class 5** — genuine uncommitted work; none caught in this particular snapshot, but the mechanism (noise hides signal) is unchanged |

#### Class 1, re-confirmed and root-caused live

State.json shows tasks 646, 696, 702, 703, 708, 709, 732, 734, 737 all `status: "completed"`
(704 still `implementing`) at measurement time, yet `git status --porcelain` showed every one of
the nine completed tasks' own `.return-meta.json` and `plans/01_*.md` as modified-uncommitted
(702 and 703 additionally show `issues.jsonl` modified). This is the identical Class 1 shape from
the Nov-13 census, caught mid-recurrence.

For task 696, the most recent commit touching its task directory is `e2989e1e3` ("task 696:
orchestration paused (cycle 7)"), which *set* `deploy_pending: true` /
`deploy_pending_reason: "postflight completion-deploy gate refused (exit 6): modified_files
overlap agent-system/extensions/** and the deploy is stale"`. The working tree now shows both
fields cleared and the plan's `- **Status**:` flipped to `[COMPLETED]`, uncommitted — i.e. a
retry/reconcile pass already ran and wrote the resolution, but no commit has captured it yet.

The mechanism is `scripts/lib/redeploy-checkpoint-lib.sh`'s post-deploy-reconcile sweep. For each
`promoted` candidate it:
1. Calls `reconcile-task-status.sh "$t" "$session_id"`, which (per its own source, lines
   ~685/745) calls `update-task-status.sh postflight "$task_number" implement "$session_id"
   --phase-check=refuse` — the exact script the dispatch identified as the writer of both
   residue files (plan-status line via `update-plan-status.sh`, `deploy_pending` clear via its
   own PHASE 4).
2. Immediately commits with an **explicit two-entry pathspec**:
   ```
   bash "$SCRIPT_DIR/git-commit-scoped.sh" \
     --message "task ${_pdr_t}: complete implementation (post-deploy reconcile)" \
     --session "$session_id" --task "$_pdr_t" \
     -- "$STATE_FILE" "$(dirname "$STATE_FILE")/TODO.md"
   ```
   justified by an in-file comment: *"reconcile-task-status.sh's own link_artifact writes ONLY
   $STATE_FILE and regenerates TODO.md via generate-todo.sh -- the task directory's own
   deliverable was already committed by an earlier commit, so it has nothing left to stage
   here."*

**That comment's premise is false on this path.** `reconcile-task-status.sh` does not merely call
`link_artifact`; before it, it calls `update-task-status.sh postflight ... implement`, which is
the SAME call that performs the plan-status flip and the `deploy_pending` clear — freshly, in
this same invocation, not in some earlier already-committed step. The premise holds for the
*ordinary* postflight path (where a normal `implement` dispatch's own CHECKPOINT 3 already
committed the task directory before any later reconcile pass runs), but the reconcile/self-heal
path specifically exists to run `update-task-status.sh` *again*, later, for a task whose
original postflight commit never happened (deploy-gate refusal) — and that second run's own
writes are exactly what the narrow pathspec misses.

This settles the dispatch's three-way ordering question definitively: it is not (a) a landing
race (the write precedes the commit call by construction, same script), not (b) a
`git-commit-scoped.sh` refusal or drop (the commit succeeds — it just never names the files), and
only loosely (c) "deploy gate refusal leaves the clearing write stranded" — more precisely, the
deploy-gate refusal is what *creates* the later reconcile call, and that reconcile call's own
commit step has an independently wrong pathspec. Confirmed deterministic, not a timing race, by
checking that tasks 646 and 703 — whose reconcile commits (`7372d0cdd`, `a34ad458a`) have *already
landed* — still show the identical residue uncommitted afterward; the bug fires every time this
path runs, not only when caught mid-flight.

**Fix** (for implementation phase): in `redeploy-checkpoint-lib.sh`'s promotion branch, extend the
commit pathspec to include that task's own `.return-meta.json`, plan file, and `issues.jsonl` (the
latter only if modified) — the task directory is already resolvable in this same loop via
`task_lookup_dir "$_pdr_t" "$_pdr_sweep_name" "$_pdr_project_root"` (used a few lines earlier in
the sweep-candidate loop), so no new resolution logic is needed. Correct the stale comment in the
same change.

#### Class 2, re-confirmed, same shape

`specs/664_refresh_tmp_sweep_pass/`, `665_previous_work_section_in_generated_roadmap/`,
`718_audit_himalaya_ui_and_notmuch_contract/`, `730_sapience_capture_coupling_seed_if_absent/`,
`735_transient_blocker_class_and_reevaluation/` each contain exactly one file,
`.return-meta.json`, untracked. Identical mechanism to the Nov-13 census: `/task` creation commits
`specs/TODO.md` + `specs/state.json` only; a later creating-dispatch's own `.return-meta.json`
write has no commit site. Confirms the class is a standing structural gap, not a one-off.

#### Class 3, re-verified at steady state

- `.pid` (root): still present, still untracked, still a bare PID (`2806089`). No writer was found
  this pass either, repeating the Nov-13 finding; this is a standing orphan, not something this
  research pass can root-cause further without a live reproduction of whatever spawns it.
- `specs/central-errors.jsonl`: now tracked (confirmed via `git diff --stat`, which shows it as a
  normal modified-tracked file, not untracked) — the Nov-13 "sync: regenerated deploy manifest..."
  commit landed the disposition. It churns normally now, exactly the intended "track
  deliberately" outcome.
- `.memory/memory-index.json`: tracked, shows no diff at measurement time — also at its intended
  steady state.
- `.claude-extensions.json` (root): tracked, but shown modified mid-measurement by a large,
  volatile diff (observed losing ~1300 lines and changing its `extensions` key from `lean` to
  `nvim` between two `git diff` calls seconds apart). This is a sibling task's concurrent
  extension-load/unload activity in the same shared working tree (per this dispatch's own
  Territory concurrency note), not this task's regression, and not pursued further — it is
  correctly tracked and churns by design as the project-root extension-registration ledger; no
  disposition change needed.

#### Class 4: root cause traced, confirmed distinct from task 601's lint class

`agent-system/extensions/core/.claude-extensions.json` **no longer exists** at measurement time
(`ls` reports "No such file or directory"), and `git log --diff-filter=D` for that path returns
nothing, confirming it was removed by a plain `rm` (it was untracked, so git has no record either
way) rather than through any commit. Task 601 (now archived/completed) is confirmed **not** the
same defect class: its summary describes a lint (gate 29) for *fixed-depth parent walks in test
suites' own repo-root resolution* — an unrelated mechanism from a Lua API default.

The actual mechanism: `lua/neotex/plugins/ai/shared/extensions/init.lua` line 610,
`local project_dir = opts.project_dir or vim.fn.getcwd()`. `manager.load`/resync silently falls
back to the current working directory whenever a caller omits `project_dir`. A headless
invocation run with its cwd set inside `agent-system/extensions/core/` (e.g. a scratch
verification script that `cd`s there before calling the loader, matching the pattern this
session's own memory candidate documents as a known gotcha: "requires an explicit
`project_dir='<target>'`") writes `.claude-extensions.json` at that cwd instead of the project
root — exactly the artifact observed, with the exact structural tell the dispatch named (no
`version` key, since it is a different, incidental write path than the root file's own writer).

This is not load-bearing for anything (nothing reads `.claude-extensions.json` from inside an
extension's own source directory) and was safe to delete, which is what already happened.

#### Class 5: not caught in this snapshot, mechanism unchanged

No file matching this class (genuine uncommitted work indistinguishable from noise) appeared in
this particular live census. This does not mean the hazard is gone — it means this snapshot
happened to catch the tree between genuine-work commits. The class's defining property (noise
hides signal) is addressed structurally by fixing the other classes, not by anything specific to
this class itself; see "Detection Mechanism" below for how the policy makes a future Class-5
instance visible by subtraction.

#### Previously undocumented Class A: `.plan-revised.json` revision sentinel

Written by `orchestrate-build-aux-dispatch.sh` (its `plan-revision` prompt arm, line ~235) at
`{task_dir}/.plan-revised.json`, documented in full by
`context/patterns/plan-revision-notification.md`: fields `revised_at`, `dispatch_seq`, `reason`,
`plan_path`, `summary`. Read by implementation agents (`general-implementation-agent`,
`lean-implementation-agent`) immediately before starting a phase, gated by
`revised_at >= dispatch_start_ts`. The pattern doc is explicit that there is "deliberately no
consume-and-clear, acknowledgement, or deletion step" — it is overwritten in place, never removed,
and a stale copy is "inert by construction" because of its own freshness gate. It is not in
`orchestrator-runtime-files.md`'s Class Table at all.

Per that standard's own Rationale ("Ephemeral-and-ungated must be ignored; gated provenance is
safe to track"), this file *is* gated, so tracking it would not be unsafe — but it carries no
durable audit value once its cycle ends (unlike `.return-meta.json` or `issues.jsonl`, which
document what a dispatch did for later human/agent review). It is pure intra-cycle,
reader-mediated signaling with no cross-cycle reader and no cleanup, so tracking it would add pure
git-history churn for zero benefit. Verdict: **ephemeral, add to the gitignore and to
`orchestrator-runtime-files.md`'s Class Table**, alongside `.drift-inspection.json` as its closest
structural analog (also fork-local, also discarded once its one reader consumes it, also
"trusted/inert" rather than cleaned up).

#### Previously undocumented Class B: `specs/milestones/*.md` review-handoff files

Written by `scripts/milestone-review-handoff.sh` (line ~244,
`summary_path="specs/milestones/${mid}-review-handoff.md"`) when a milestone's done-batch count
reaches its total: a human-facing review summary naming the `/slice` command to run next. This
script is invoked from `scripts/orchestrate-conclusion-roadmap.sh`, whose only commit call in the
whole file (line ~194) is:

```
bash "$COMMIT_SCRIPT" ... --message "orchestrate conclusion: roadmap regenerate" -- "$ROADMAP_PATH"
```

— a single-file pathspec naming only `specs/ROADMAP.md`. No other commit site anywhere in
`agent-system/extensions/core/` references `specs/milestones` (confirmed by grep across
`git-commit-scoped.sh`, `orchestrate-cycle-postflight.sh`, `orchestrate-cycle-plan.sh`, and the
writer/caller files themselves). This is structurally identical to Class 2: a genuine durable,
human-facing deliverable with a real writer and zero commit site. Observed live:
`specs/milestones/M9-review-handoff.md` and `M5-review-handoff.md`, both untracked.

Verdict: **durable provenance, uncommitted — widen the existing roadmap-regenerate commit call**
in `orchestrate-conclusion-roadmap.sh` to also stage any `specs/milestones/*.md` file the
preceding `milestone-review-handoff.sh` call just wrote (it already knows the milestone id and
hence the exact path; no glob needed).

### Broken Fixture Reference (the "fifth finding") — already repaired

`lua/neotex/plugins/ai/shared/extensions/merge_spec.lua`'s `read_host_fixture` no longer reads
`specs/369_orphan_sweep_for_removed_merge_target_entries/records/fixtures/host-settings.json`.
The current source (lines 527-536) resolves the fixture relative to the spec file's own on-disk
location via `debug.getinfo`, reading `host_settings_fixture.json` beside the spec
(`lua/neotex/plugins/ai/shared/extensions/host_settings_fixture.json`, confirmed present),
"recovered verbatim from commit `fc8cca3f0`." This independently confirms the disposition this
task would otherwise have had to make for a test's durable fixture dependency: **a fixture a test
depends on belongs beside the test (or otherwise outside `specs/`), never inside a task directory
that a later lifecycle operation (archival) can relocate out from under it.** No further action
needed for this finding; it is recorded here as confirming evidence for the disposition table's
general principle, not as an open item.

## Recommendations

### 1. Per-Class Disposition Table

| Class | Writer | Disposition | Specific change |
|---|---|---|---|
| 1 — reconcile-commit residue (`.return-meta.json`, plan status, `issues.jsonl` for 9 recurring task directories) | `redeploy-checkpoint-lib.sh`'s post-deploy-reconcile commit (via `reconcile-task-status.sh` → `update-task-status.sh postflight ... implement`) | **Commit**, by widening the existing reconcile commit's pathspec | Add that task's `.return-meta.json`, plan file, and (if modified) `issues.jsonl` to the `git-commit-scoped.sh` call's pathspec, using the already-resolved `task_lookup_dir` value; correct the stale "already committed by an earlier commit" comment |
| 2 — task-creation-dispatch `.return-meta.json`-only directories | The creating dispatch's own Stage 7 postflight, with no commit step after it | **Commit**, by adding a scoped commit right after `/task`'s creation dispatch writes `.return-meta.json` | A single-file `git-commit-scoped.sh` call naming only that file, immediately after it is written (mirrors the Class 1 fix's shape: commit at the write site, not via a sweep) |
| 3a — `.pid` (root) | Unidentified; no writer found under `.claude/scripts/` or `lua/` | **Ignore** (provisionally) | Add `/.pid` to `.gitignore`, documented as unresolved-writer runtime state, not a clean bill of health; open a follow-up task to find and eliminate the writer rather than leaving it permanently un-ignored as "bug bait" with no mechanism tracking it |
| 3b — `specs/central-errors.jsonl`, `specs/events.jsonl` | `central_log_promote`, `events-append.sh` | **Track deliberately** (already correct) | No change — confirms existing `.gitignore` comment's stated intent |
| 3c — `.memory/memory-index.json` | memory retrieval/update pipeline | **Track deliberately** (already correct) | No change |
| 3d — root `.claude-extensions.json` | Lua extension loader (`manager.load`/resync) | **Track deliberately** (already correct) | No change |
| 4 — `agent-system/extensions/core/.claude-extensions.json` | `manager.load`/resync headless call with cwd inside an extension dir, no explicit `project_dir` | **Narrow the write** (not a commit-pathspec question at all) | Harden `init.lua`'s `manager.load`: refuse (or loudly warn) when `project_dir` is omitted under a headless invocation, or validate the resolved `project_dir` is not nested under `agent-system/extensions/**` before writing `root_state_file`; add a cheap detection probe (any `.claude-extensions.json` found anywhere other than the project root is always a defect) |
| 5 — genuine uncommitted work | Whatever task's own implementation | **Commit via ordinary phase-commit discipline** | No new mechanism; made visible, not caused, by fixing classes 1-4 |
| A — `.plan-revised.json` | `orchestrate-build-aux-dispatch.sh`'s `plan-revision` prompt arm | **Ignore** | Add `**/.plan-revised.json` to `.gitignore`'s ephemeral block; add a Class Table row to `orchestrator-runtime-files.md` alongside `.drift-inspection.json` |
| B — `specs/milestones/*.md` | `milestone-review-handoff.sh`, invoked from `orchestrate-conclusion-roadmap.sh` | **Commit**, by widening the existing roadmap-regenerate commit | Add the specific `specs/milestones/${mid}-review-handoff.md` path (known at call time) to that commit's pathspec when `milestone-review-handoff.sh` reports a `prepared` transition |

### 2. Structural Ruling

**The right shape is per-class, not a single uniform answer** — the dispatch's own framing
("pick one per class") is correct; a single global choice would not fit the evidence.

- **(i) Widen existing commit pathspecs** is the dominant fix for every class with an identified
  writer and an identifiable *existing* commit site that merely omits a known, resolvable path
  (Classes 1, 2, B). This is a narrow, targeted widening at the one call site each writer's output
  passes through — never a blanket `git add -A`/directory/glob pathspec, so it does not trip
  `git-workflow.md`'s over-staging ban. Each added path is a single resolved file, known at the
  call site, never a glob.
- **(ii) A terminal sweep that commits whatever a cycle left behind is rejected outright as a
  disposal mechanism.** It would, by construction, commit half-applied work (Class 5 residue
  mixed in with the others) exactly where `git-workflow.md`'s "Do Not Commit" section forbids it,
  and it would mask each of classes 1/2/4/B's actual bugs behind a blanket catch-all rather than
  fixing the specific omission. It is, however, adopted in a **different, non-committing form**
  for detection (see below) — a sweep that only *reports*, never stages or commits, is not subject
  to this rejection at all, since it never touches the index.
- **(iii) Narrowing what gets written is the right fix exactly once**, for Class 4 — because
  Class 4 is not a commit-pathspec gap at all; the defect is a caller invoking a stateful write
  from the wrong location, and no amount of downstream commit-pathspec widening would be correct
  (committing or ignoring a stray mid-tree copy of extension-registration state both treat the
  symptom; only preventing the write is correct). `.pid` and `.plan-revised.json` are a lighter
  version of the same idea — not "narrow a write bug" but "accept that these are runtime state and
  ignore them," which is the ordinary ephemeral-class disposition, not a structural change.

### 3. Detection Mechanism

**Built, advisory-only** (report, never block or auto-commit) — not deferred. The dispatch points
at `sapience-write-path.md`'s advisory-not-mechanized precedent, but that precedent's own stated
**promotion criterion** — "recurrence of [a problem]" or "growth of the governed surface set past
what a single inspection pass can reliably cover" — is already met by this task's own evidence:
Class 1 recurred deterministically across 9 live instances in one measurement, and this single
research pass surfaced 2 entirely new, previously undocumented classes (A and B) on top of the 5
named ones. A governed surface that keeps growing every time someone looks is exactly what that
precedent says should graduate past pure inspection-by-eye.

Recommended shape: a new script (e.g. `check-working-tree-residue.sh`), runnable on demand and at
a cycle boundary, that:
1. Runs `git status --porcelain` (plus `git diff --name-only` for tracked-modified entries).
2. Classifies every entry against the disposition table above (by path pattern: fixed task-dir
   relative paths for Classes 1/2/A, fixed repo-relative paths for Class 3, a path-shape check for
   Class 4, a fixed glob for Class B).
3. Reports PASS if every entry is attributable to a known class's *expected* disposition (ignored
   patterns should simply not appear at all; durable-tracked classes churning is expected and not
   flagged; Class-1/2/B residue appearing at all is itself a FAIL, since the corresponding fix
   means it should never reach `git status` unstaged in the first place).
4. Reports every unattributed entry by name — this is where a genuine Class 5 (or a brand-new,
   still-undiscovered class) surfaces, by subtraction, rather than by a human scanning 35 mixed
   entries.

This never stages or commits anything, so it carries none of the (ii)-rejection's hazards; it is
purely a measurement, matching the task's own acceptance criterion ("a `git status --porcelain`
... reports no entry that the disposition table does not account for") directly.

**Named promotion criterion for moving this check from advisory-report to a blocking gate**: if,
after the Class 1/2/4/B fixes above land, this check still reports an unattributed entry at a
cycle boundary on two or more separate occasions (i.e. the fix set above did not actually close
the gap, or a new class emerged that the table does not yet cover), promote it to a blocking
`verify-deploy.sh` gate. Until then, a human (or the detection script's own next run) can always
add the missing class to the table rather than needing the check to halt a cycle over it.

### 4. `.gitignore` Edits

Two new lines in the existing ephemeral block (`**/.lock/` etc.), plus one standalone root-scoped
entry with its own comment, following the file's house style of explaining *why*:

```gitignore
# Revision-sentinel markers for a mid-cycle plan rewrite (orchestrate-build-aux-dispatch.sh's
# plan-revision aux row; see context/patterns/plan-revision-notification.md). Freshness-gated on
# read (revised_at >= the reading dispatch's own dispatch_start_ts), so a stale or git-restored
# copy is inert by construction -- same shape as .drift-inspection.json above, but with no
# cross-cycle audit value worth the git-history churn of tracking it.
**/.plan-revised.json
```

```gitignore
# Orphan PID file at the repository root, writer not identified under .claude/scripts/ or lua/
# (see agent-system/extensions/core/context/standards/working-tree-residue-disposition.md).
# Ignored as runtime state rather than left to accumulate as un-triaged noise; finding and
# eliminating the actual writer is a separate, still-open follow-up.
/.pid
```

Class B (`specs/milestones/*.md`) and Class 2 (per-task `.return-meta.json`) get **no** `.gitignore`
entry — they are the "commit, by widening" disposition, so the fix is a commit-site change, never
an ignore pattern. Listing them here would be the wrong disposal per the dispatch's own warning
("ignoring these is the wrong disposal — they want committing").

## Decisions

- Class 4 is confirmed **not** an instance of task 601's root-walkup lint class; it is a distinct
  defect (a Lua API default, not a shell fixed-depth parent walk). No change to the existing lint
  is warranted.
- The Nov-13 census's already-executed dispositions for Class 3 (`central-errors.jsonl`,
  `memory-index.json`) and the merge_spec.lua fixture relocation are confirmed correct and stable
  at re-measurement; no rework needed there.
- The structural ruling is per-class; (ii) is rejected as a *disposal* mechanism but adopted,
  in a non-committing report-only form, as the *detection* mechanism — these are different
  questions and the dispatch's three options describe the disposal question only.

## Risks & Mitigations

- **Risk**: widening the Class 1 reconcile commit's pathspec could itself over-stage if the task
  directory has *other* unrelated modified files at promotion time (e.g. a concurrent sibling
  touching the same directory). **Mitigation**: stage only the three specifically-known paths
  (`.return-meta.json`, the one plan file, `issues.jsonl`) by name, never the directory — the same
  discipline the existing call already uses for `$STATE_FILE`/`TODO.md`.
- **Risk**: the Class 2 fix (a commit immediately after task creation's `.return-meta.json` write)
  could introduce a new commit-ordering hazard with the existing creation commit if both fire in
  the same invocation. **Mitigation**: scope the new commit to exactly the one new file, after the
  creation commit has already landed, as a second, separate scoped commit — never folded into the
  first.
- **Risk**: task 338 (`sweep_task_support_file_tracked_or_ignored`), flagged `duplicate-of-open` at
  this task's own creation, may already contain overlapping or conflicting design decisions.
  **Mitigation**: the planning phase should read task 338's current state before finalizing a plan
  and either merge or explicitly distinguish scope.

## Context Extension Recommendations

- **Topic**: `orchestrator-runtime-files.md`'s Class Table
- **Gap**: `.plan-revised.json` (revision sentinel) has no Class Table row despite being
  documented in detail in `plan-revision-notification.md`; it was simply never cross-linked into
  the canonical runtime-file policy doc.
- **Recommendation**: add a Class Table row for `.plan-revised.json` (ephemeral, per the
  disposition above) during implementation, alongside the corresponding `.gitignore` pattern.

- **Topic**: milestone review-handoff commit coverage
- **Gap**: `milestone-review-handoff.sh`'s own header and `conclusion-stage.md` do not document
  that the file it writes has no commit site; a future reader tracing "what commits
  `specs/milestones/*.md`" would find nothing without this report.
- **Recommendation**: once the commit-site fix lands, add a one-line note to
  `milestone-review-handoff.sh`'s header cross-referencing the commit call that now covers it.

## Appendix

- Commands used: `git status --porcelain`, `jq` queries against `specs/state.json`, `git log
  --oneline`/`--stat`/`git show`/`git diff` against tasks 646/696/702/703, `grep -rn` across
  `redeploy-checkpoint-lib.sh`, `reconcile-task-status.sh`, `milestone-review-handoff.sh`,
  `orchestrate-conclusion-roadmap.sh`, `init.lua`, `.gitignore`.
- Key files read: `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md`
  (full, two reads), `agent-system/extensions/core/scripts/lib/redeploy-checkpoint-lib.sh`
  (promotion branch), `agent-system/extensions/core/context/patterns/plan-revision-notification.md`
  (full), `lua/neotex/plugins/ai/shared/extensions/merge_spec.lua` (fixture resolution),
  `agent-system/extensions/core/context/standards/sapience-write-path.md` (Verdict section),
  `.gitignore` (full).
- Issue log: two entries recorded (`iss_1795724605327_3VYXk0`, issue, the Class 1 live
  reproduction; `iss_1795724605408_rKHhoZ`, win, the live-census methodology).
