# Roadmap retained prose

The authored `roadmap_context` overview, rules and conventions, written out before they
were removed from `specs/state.json`. The generated roadmap no longer renders them and
`roadmap-agent` no longer writes them, so this file is the only copy: `specs/` is
gitignored in some repositories and git cannot restore it.

Written 2026-12-17 from `specs/state.json`.

## Repository

- Batch worktree isolation and the two-root contract are held in no batch -- 670, 671, 672, 674, 686, all from one decision record. They collide with the M4 chain on git-commit-scoped.sh and orchestrate-cycle-plan.sh, and no edge can order a held task, so the keep-or-retire call comes first.
- `skill-email-cleanup`'s Stage 7 harvest (email-preference-harvest.sh) still reads `.memory/memory-index.json`, a substrate the deleted memory extension owned. 498 is the repair and is on hold, so nothing schedules it; lifting that hold is the open operator call.
- A closed milestone stays in the roster: no retirement or archival mechanism exists for an entry, and --prune is an alias for --regenerate. It renders as one `Closed <date>` line with no batches and is the only durable record of its own closure date and review state.

## Rules

- **Agent-system defects get filed here.** A fix in a consuming repo's `.claude/` is wiped on reload.
- **`.claude/**` is a deploy artifact.** Edit `agent-system/extensions/**`, then resync. `settings.json` and `settings.local.json` are **install-once** — copied only when absent; put hook registrations in a fragment surface (decision 18).
- **`/slice` is the one path to review.** A slice is a roadmap milestone cut from the work-branch tip; its file set is its members' scope minus `specs/`, and any other path belonging to no task is a reported defect, never a synthetic slice. Target chosen at the prompt; no review base.
- **`TODO.md` is generated from `state.json`.** Edit `description` via `state-write.sh`, then `generate-todo.sh`. Same for this file's counts and rosters — generate them.
- **Propose, then apply, across repos.**
- **Verify by execution, not by reading.** Re-measure before acting. *CARRIED-UNVERIFIED* figures must be re-derived.
- **The lead never reads a report, plan, summary, description or context file during the loop.**
- **This file describes the current plan only.** No revision history, no pass numbers.
- **A scope cut justified by an unverified premise is not a scope cut.** Test the premise before dropping the work it would make unnecessary.
- **A redundancy census is re-derived, never remembered.** Fan-out, unordered-overlap counts and duplicate readings all change with every edge and every closure. Compute from `state.json` plus `scripts/lib/file-scope-overlap.sh` with transitive closure as the ordering test.
- **Work held by operator direction is sited in no batch.** `/orchestrate` refuses a held task, so siting one renders a command an operator cannot run as printed. It stays visible under *Open tasks in no batch* with its `HOLD` token until the hold lifts.

## Conventions

- `orchestrate-cycle-plan.sh --dry-run --state-file specs/state.json <tasks>` — space-separated. Admits what you expect; `md5sum specs/state.json` unchanged.
- `validate-state.sh --deep` -- measure before your work too; baseline 0 failed, 15 warnings (2026-12-14), the extra rows being unknown-entry-field and non-enum dependency_rationale kinds.
- `verify-deploy.sh --skip-slow` — before and after, and compare. **Never concurrently with the battery.** A standing red is not permission to ignore a new one.
- To tell a working dispatch from a stranded one, read artifact mtimes and live child processes. Absent `.orchestrator-handoff.json` is NOT a stall signal — research never writes one.
- Edges go through `update-task-status.sh preflight <N> edge_only $SID --depends-on-add="[M]"` -- array form, and the `edge_only` arm resolves to `not_started`, so it fits exactly a `not_started` task. Confirm acyclicity after with `validate-state.sh --deep`. No edge-removal flag exists.
- If a dead owner holds the gate lock -- `.gate-lock` under `specs/`, which exists only while it is held -- release it by its own token (`task-lock.sh gate-release <token>`). Gate 8 traps `INT`/`TERM`/`HUP`, so only `SIGKILL` leaks it, self-healing after 1800 s.
- **Batch of one.** One engine; single-task is a batch of one. Team mode deleted; hard mode kept, per-invocation.
- **The orchestrator never asks and never decides.** Only an agent-surfaced `user_decision` reaches the user, once, at cycle end. `blocking: false` proceeds on the agent's recommendation.
- **Research-first is the default** for a fresh task; `--fast` restores planner-first.
- **`--dry-run` prints the plan it would dispatch.** No separate dry-run report.
- **No fixed consumer validation gates.** The checks above are recommended, not blocking.
- **A linear chain of small tasks serializing on one file is one task with phases** — at creation time, and applied late when it was not.
- **`file_scope` warnings are live input.** In-batch collisions block, cross-batch are advisory. Decision 17 does not weaken this: an *unordered* overlapping pair shares a wave and writes concurrently.
- **Skeleton plans terminate through the completion-claim gate.** No `pr_ready` outside `type=pr`.
- **No third automated deploy-trigger site.** Exactly two: `command-gate-out.sh` + `orchestrate-cycle-plan.sh`, per `test-lint-deploy-caller-wrap.sh`.
- **One grant mechanism.** A single-use token bound to action, remote, branch and sha, minted only where the harness can prove the user typed it. Nothing the model writes is a grant. Opening a pull request stays user-only, through `/slice`.
- **A grant may authorize a plain push of the default branch.** Every force form on the default branch, bare `--force` anywhere, and all bulk/deletion refspecs stay excluded, checked before any grant lookup.
- **`known-failures.txt` is the only known-failing list.** Advisory; never changes which suites run. Never keep a prose copy elsewhere. A `needs-owner` row is a known gap owed a follow-up task. **Shell suites only** — plenary Lua specs have no baseline at all.
- A chain longer than MAX_TASKS has no dependency-closed partition, so lint findings (g) and (h) are unavoidable on its tail batch. The renderer prints `No command until N lands` for it -- the designed rendering, not a defect to author around.
- `lint-roadmap-batch-proposals.sh` finding (a) is advisory and largely unsatisfiable: most hits trace to hub paths (plan-format.md, the index-entries.json files, __WHOLE_TREE__, specs/state.json) no batch under MAX_TASKS could cover. Batch on specific paths; re-derive, never carry the count.
