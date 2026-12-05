# Working-Tree Residue Disposition Policy

## Overview

The working tree accumulates files from several distinct mechanisms. Most of these are
commit-site omissions or write-location defects with an identified writer, each closed at its
own writer rather than by a catch-all sweep; two are genuine ephemeral runtime state, correctly
ignored; several more are durable stores that churn as a side effect of normal operation and are
not residue at all. This record is the single per-class disposition table for the whole
repository's own working tree — a broader scope than
`context/standards/orchestrator-runtime-files.md`'s ephemeral/durable-provenance split for
`specs/{NNN}_{slug}/` runtime files specifically, which this record sits beside and
cross-references rather than duplicates.

`scripts/check-working-tree-residue.sh` is the advisory, cheap, on-demand check that measures
drift from this table going forward, so a new residue class is noticed by subtraction rather
than by a human scanning dozens of mixed `git status` entries.

## Per-Class Disposition Table

| Class | What it is | Writer | Disposition | Specific change / covering mechanism |
|-------|-----------|--------|--------------|---------------------------------------|
| 1 | A completed task's own `.return-meta.json` and plan file left modified (the `deploy_pending`/`deploy_pending_reason` clear and the plan-status rewrite from a replayed postflight) | `scripts/lib/redeploy-checkpoint-lib.sh`'s post-deploy-reconcile promotion branch, via `reconcile-task-status.sh` + `update-task-status.sh postflight ... implement` | **Widen the existing commit pathspec** | The promotion commit now resolves the candidate's task directory via `task_lookup_dir` and appends `.return-meta.json`, the single `plans/*.md` match, and `issues.jsonl` — each only when present — to the pathspec it already builds for `$STATE_FILE`/`TODO.md`. |
| 2 | A newly created task directory holding only a bare `.return-meta.json`, left untracked because the task-creation commit never named it | `meta-builder-agent` (via `skill-meta`'s documented postflight commit) and `/task`'s own Step 7 commit (identical two-entry pathspec, though `/task`'s direct-execution path rarely produces a `.return-meta.json` itself) | **Widen the existing commit pathspec** | Both documented commit blocks now build a `commit_paths` array and conditionally append the created task's own `.return-meta.json`, appended only when it exists. |
| A | `.plan-revised.json`, the plan-revision sentinel `orchestrate-build-aux-dispatch.sh` writes under a task directory, read by implementation agents under an explicit `revised_at >= dispatch_start_ts` freshness gate | `orchestrate-build-aux-dispatch.sh`'s plan-revision arm | **Ignore, through the canonical generator** | New 29th member in `scripts/lib/runtime-file-patterns.sh`'s six parallel arrays (`plan-revised`, pattern `**/.plan-revised.json`); `specs/.gitignore`'s managed block regenerated via `init-specs.sh` (never hand-edited), which also untracked four already-tracked instances found under `specs/archive/`; the root `.gitignore`'s ephemeral block gained the same pattern alongside `.drift-inspection.json`. |
| B | A prepared review-handoff file left untracked because nothing ever committed it — `specs/milestones/{mid}-review-handoff.md` at milestone grain, and `specs/goals/{gid}-review-handoff.md` at goal grain, both covered by this same disposition and the same second commit site | `scripts/milestone-review-handoff.sh` | **Widen coverage via a new, second commit site** (not a widening of an existing one — see the structural ruling below for why) | `milestone-review-handoff.sh` now prints one `PREPARED: <path>` stdout line per prepared milestone, on the real path only, documented as a parsed stdout contract. `orchestrate-conclusion-roadmap.sh` captures that stdout separately from stderr, parses the `PREPARED:` lines, and fires a second, separate `git-commit-scoped.sh` commit (message `orchestrate conclusion: milestone review handoff`) naming each prepared path plus `specs/state.json`, non-fatal on any nonzero exit, skipped entirely when nothing was prepared. That parse reads the `PREPARED:` prefix alone and never the grain, so a `specs/goals/<gid>-review-handoff.md` path is committed by the same site with no change to the parse. |
| 4 | `agent-system/extensions/core/.claude-extensions.json`, a stray deploy-artifact-shaped file written INSIDE an extension's own source directory instead of at the project root | `lua/neotex/plugins/ai/shared/extensions/state.lua`'s `M.write`, reached whenever a caller omits `project_dir` and it defaults to `vim.fn.getcwd()`, which happened to resolve to a source-store subdirectory | **Narrow the write at its single chokepoint** (never ignore or commit after the fact — that would enshrine a defect's output) | `M.write` now refuses, loudly (`vim.notify` ERROR, returns `false, err`), when the resolved `project_dir` contains an `agent-system/extensions/` path segment. Covered by a new both-direction spec, `state_spec.lua` (no prior spec existed for this module). |
| 3a | The root `.pid`, a bare process-id file naming an already-dead process, with no writer found anywhere in this codebase after a bounded sweep (`.claude/scripts/`/`agent-system/extensions/`, `lua/`, `hooks/`, `systemd/`) | Unknown | **Ignore, provisionally — not a closed question** | Root-scoped `/.pid` entry added to `.gitignore`, with a comment naming the sweep result and pointing at this record; finding the writer is a named follow-up, not an open-ended hunt this task undertook. |
| 3b | `specs/central-errors.jsonl`, `specs/events.jsonl` — tracked, modified, churning normally | `central_log_promote` (`scripts/lib/central-log-lib.sh`), `scripts/events-append.sh` | **Track deliberately (already correct)** | No change. Confirmed by the existing `.gitignore` comment's own stated intent. |
| 3c | `.memory/memory-index.json` — tracked, churns as a side effect of the memory retrieval/update pipeline | The memory subsystem | **Track deliberately (already correct)** | No change. |
| 3d | Root `.claude-extensions.json` — tracked, modified on every extension load/unload/resync | `lua/neotex/plugins/ai/shared/extensions/init.lua`'s `manager.load`/`manager.unload`/`manager.resync_all`, via `state.lua`'s `M.write` | **Track deliberately (already correct)** | No change. |
| D | A task's own `records/*.jsonl` family (e.g. `records/close-battery-red.jsonl`) and `issues.jsonl`/`metrics.jsonl`/`.decisions.json` | Whichever script owns that per-task durable store | **Track deliberately (already correct)** | No change; a durable, freshness-gated, append-only store, same disposition family as the bare `.return-meta.json`/`.orchestrator-handoff.json`. |
| 5 | Genuine uncommitted work mixed in with every noise class above, indistinguishable from it in `git status` output at a glance | Whoever wrote it | **No disposition change — this is the reason the other classes matter** | Already committed by hand before this task began (see the dispatch's own commit list); the detection mechanism (below) is what keeps a future instance from hiding again. |
| (new, open) | A bare, untracked `.return-meta.json` at the REPOSITORY ROOT, written by a `/meta` prompt-mode (`mode_target: global`) dispatch that created new tasks but has no task directory of its own to write its own Stage 7 return-meta.json into | The dispatch harness's standard return-meta write path, for a dispatch whose own "task directory" resolves to the repo root | **Open finding, not resolved by this task** | Discovered live, by the detection mechanism itself, while verifying this record — correctly caught as unattributed rather than silently missed. The root cause (how a global-prompt-mode dispatch's own return-meta write path resolves when no task directory exists) sits outside every file this task's `file_scope` names; left as a named follow-up rather than a speculative same-task fix. |
| A2 | `specs/{NNN}_{slug}/progress/phase-{P}-progress.json` — ~3,988 instances already tracked (measured live), the dominant volume in the whole tracked/ignored sweep | Every implementation-capable agent across every extension | **Ignore, through the canonical generator** | 30th member in `scripts/lib/runtime-file-patterns.sh` (`progress`, pattern `**/progress/`); the already-tracked instances are untracked via `init-specs.sh` Step 6, same mechanism as Class A — no migration code, git history untouched. See `context/standards/orchestrator-runtime-files.md`'s "The `progress/` already-tracked history" subsection for the full argued ruling, including the explicitly rejected alternative (leave existing tracked, ignore only new ones). |
| A3 | `specs/{NNN}_{slug}/.blocker-research.json` — one instance already tracked (`specs/archive/372_conclusion_stage_report_block_and_caller_split/.blocker-research.json`) | `orchestrate-build-aux-dispatch.sh`'s blocker-research aux-dispatch arm | **Ignore, through the canonical generator** | 31st member in the lib (`blocker-research`, pattern `**/.blocker-research.json`); structurally identical to Class A's `.plan-revised.json`. `.spawn-return.json` (32nd member, zero tracked instances) joins the same generator as a defensive addition, not a remediation. |
| E | The tracked-shape scan's own first live run (`check-working-tree-residue.sh`'s new advisory scan, added by this task) surfaced ~50 further unattributed tracked-file shapes beyond `progress/`/`.blocker-research.json`, almost all one-off evidence files (`baseline*.{json,txt,md}`, `measurements*.md`, `*-findings.txt`, etc.) committed inside already-COMPLETED/archived task directories as that task's own deliberate deliverable content — plus one anomaly (`specs/.meta-return-sess_1790832109_5bf444.json`, an instance of the already-documented *retired* `.meta-return-*` convention this standard's own "Retired conventions" section describes as already remediated) and two false positives against currently IN-FLIGHT sibling tasks' own declared `file_scope` (`specs/559_.../task-proposals.json`/`task-proposals-audit.ndjson`, `specs/522_.../fixtures/*`) | Whoever wrote each one — a different agent/task per instance, no shared scripted producer | **Named, not remediated by this task** | This is NOT a recurring scripted class the way `progress/`/`.blocker-research.json` are: each archived instance is a one-off content choice by that task's own producer, the mirror image of Class 5 on the `git ls-files` axis rather than the `git status` axis. Per this task's own Scope Hypothesis ("do not silently widen the allowlist to make the scan quiet"), only genuine, citable, recurring specs-root conventions (`README.md`, `CHANGE_LOG.md`, `reviews/`, `telemetry/`, `decisions/`, `vault/`, `books-evidence/`, `certificates/`, `milestones/`) were added to the scan's durable-provenance allowlist; the one-off archive debris, the `.meta-return` anomaly, and the in-flight-task false positives are left as a named, open finding. The scan does not consult `specs/state.json` for in-flight status the way the `git status`-axis scan above does — a genuine gap, named here rather than silently worked around. Promotion/remediation of any of this is future work, governed by the same "two or more separate occasions" promotion criterion documented below. |

## The Structural Ruling

Three different shapes were available, and this record picks a different one per class rather
than a single uniform answer — each is argued on its own merits, including the two rejected
here:

1. **Widen an existing commit pathspec so the step that produced the output also commits it**
   (Classes 1 and 2) — chosen because the writer is already committing SOMETHING at that exact
   point; the gap is that its pathspec omits a file it itself freshly dirtied in the same call
   chain. Widening costs nothing structurally and closes the gap at its source.
2. **Add a commit site where none existed, rather than widen an adjacent one that looks similar**
   (Class B) — `orchestrate-conclusion-roadmap.sh`'s existing roadmap-regenerate commit fires
   BEFORE `milestone-review-handoff.sh` is even invoked, so the prepared file does not exist yet
   at that commit's own time; widening it is not merely wrong in spirit, it is impossible in
   practice. A second, separate, non-fatal scoped commit after the handoff call is the only shape
   that can work.
3. **Narrow the write at its single chokepoint, so the stray output is never produced** (Class 4)
   — rejected the alternative of ignoring or committing the stray file after the fact, because
   either would enshrine a write-location defect's output as acceptable rather than closing the
   defect. A guard at the one write chokepoint (`state.lua`'s `M.write`) is cheaper and more
   correct than guarding all thirteen read/resolve sites that could theoretically produce the
   same bad `project_dir`.
4. **Ignore, through the canonical generator** (Classes A and 3a) — for genuine ephemeral
   scratch state with no freshness gate hazard (Class A) or a genuinely unidentified writer
   (Class 3a, provisional). Always through `scripts/lib/runtime-file-patterns.sh` and
   `init-specs.sh`, never a hand-edited `.gitignore` pattern list — the file's own header
   forbids it, and a hand-copy is exactly the drift this mechanism exists to prevent.
5. **No change, for a durable-tracked store** (Classes 3b, 3c, 3d, D) — these already have the
   correct disposition; the only "fix" available is confirming it, which this task did.

### Two Alternatives Considered and Rejected

- **A terminal auto-commit sweep** (commit everything left in the tree at the end of a cycle,
  unconditionally) — rejected because it would commit half-applied work, which
  `rules/git-workflow.md`'s "Do Not Commit" section bans outright, and because it would mask
  each specific commit-pathspec omission behind a catch-all that never gets fixed at its source.
  A sweep that "just commits whatever is left" cannot distinguish Class 1/2/B residue (a bug to
  fix) from Class 5 (someone's genuine unfinished work, which must never be force-committed) —
  exactly the distinction a human scanning `git status` cannot make at a glance either, and the
  reason this task exists.
- **A global narrowing of what gets written into the tree at all** (e.g. gitignoring
  `.return-meta.json` broadly to make the whole problem disappear) — rejected because the root
  `.gitignore`'s own comment states explicitly that the bare `.return-meta.json` is durable,
  freshness-gated provenance that MUST stay tracked; narrowing it away would discard real
  provenance to avoid fixing the three specific commit-site gaps that actually caused the
  residue.

## The Detection Mechanism: Advisory Posture and Promotion Criterion

`scripts/check-working-tree-residue.sh` classifies every `git status --porcelain` entry against
the table above and exits 0 unconditionally on a successful run — a finding, attributed or not,
never fails the check. This repository has a strong local preference for advisory-first
detection (see `rules/sapience-write-path.md`'s "Verdict: Advisory, Not Mechanized" section and
its own promotion criterion as the local model for how to argue this choice), and the same
reasoning applies here: the classifier is new, its class list will need to grow as new writers
are discovered (as this very task discovered a sixth, unresolved class live while verifying it —
see the table's last row), and a blocking gate on a classifier that is still finding its own
false negatives would block legitimate work for a detector defect, not a real residue problem.

**Promotion criterion**: if, after the fixes in this record land and are deployed, the check
still reports an unattributed entry at a cycle boundary on two or more separate occasions, it
should be promoted to a blocking `verify-deploy.sh` gate. Until then, the remedy for a reported
finding is to add the missing class to this table and to `check-working-tree-residue.sh`'s own
classifier, not to silence or bypass the check.

## Fixture Siting: Where a Test's Durable Fixture Belongs

A durable fixture a test depends on belongs BESIDE the test, never inside a task directory that
a later lifecycle operation (archival, a vault reset) can move out from under it. This is the
same policy question the rest of this record argues, from the opposite direction: a fixture
filed inside `specs/{NNN}_{slug}/` is itself a kind of residue-prone placement, since its task
directory's own lifecycle is unrelated to the test's.

`lua/neotex/plugins/ai/shared/extensions/merge_spec.lua`'s `read_host_fixture` was found, on
inspection, to already resolve `host_settings_fixture.json` relative to the spec file's own
on-disk location (via `debug.getinfo`), reading a file that already lives beside the spec in
`lua/neotex/plugins/ai/shared/extensions/`. The broken reference the fifth dispatch finding
named (a path under an archived task directory,
`specs/369_orphan_sweep_for_removed_merge_target_entries/records/fixtures/host-settings.json`)
had already been repaired before this task began; running the spec confirms the fixture resolves
and reads correctly. Running the full spec surfaces one unrelated, pre-existing assertion
failure (a hook-registration orphan count mismatch caused by live hook-declaration drift against
the frozen fixture's assumed count) — out of this record's scope, not a fixture-siting defect,
and recorded separately rather than papered over here.

## Related

- `context/standards/orchestrator-runtime-files.md` — the Ephemeral/Durable-provenance split
  for `specs/{NNN}_{slug}/` runtime files specifically, which this record sits beside.
- `rules/git-workflow.md` — the "Do Not Commit" and over-staging bans this record's structural
  ruling honors.
- `rules/sapience-write-path.md` — the local precedent for an advisory-first detection posture
  and its own promotion criterion, the model this record's promotion criterion follows.
