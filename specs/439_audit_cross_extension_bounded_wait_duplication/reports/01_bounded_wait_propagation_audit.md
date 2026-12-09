# Research Report: Task #439

**Task**: 439 - audit cross-extension duplication of the bounded-wait agent contract
**Started**: 2026-12-08T00:00:00Z
**Completed**: 2026-12-08T00:00:00Z
**Effort**: Small (verification-only; re-ran existing mechanisms, authored no new mechanism)
**Dependencies**: None
**Sources/Inputs**:
- `agent-system/extensions/core/context/patterns/bounded-build-waiter.md` (canonical source, read in full)
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` (Checks H, K, M, N, read and executed)
- Git history (`git log --oneline` on both files above, and a broad commit-message grep)
- Fresh execution of both reproduce commands named in the task description
- Fresh execution of the full lint suite
**Artifacts**: `specs/439_audit_cross_extension_bounded_wait_duplication/reports/01_bounded_wait_propagation_audit.md`
**Standards**: report-format.md, subagent-return.md
**Landing Target**: this task's own record — recommend closing via decision-record note, no
plan/implement phase needed (see Decisions and Recommendations below).

## Executive Summary

- The propagation-architecture question this task was created to answer — one canonical source
  kept in sync by a lint, versus per-file independently-drifting literal copies — was already
  decided and fully implemented by an earlier, separate task, recorded in
  `bounded-build-waiter.md`'s own "Item 1 Ruling: One Shared Home, Rejected Candidates Recorded"
  section: the chosen mechanism is a **generated-copy source plus a lint check** (Check H),
  with two rejected alternatives (a shared always-load pointer, and unmanaged per-agent
  duplication) recorded alongside it.
- The "minimal demonstration" this task's own description asked for (proving the mechanism works
  for at least one agent file) was not merely done minimally — the prior work propagated the
  bullet pair to **all 14** then-existing implementation agents in one pass, then extended the
  identical mechanism to **9 in-scope research agents** (Check M) and added a standing
  contradiction check across **every** dispatchable agent contract (Check K).
- Fresh re-execution of both reproduce commands named in this task's description, and of the
  full `lint-agent-contracts.sh` suite, confirms **zero gaps today**: every implementation agent
  carries the bullet pair (Check H: all PASS), no agent's surrounding prose contradicts it
  (Check K: all PASS, `CHECK_K_EXCLUDED_RELATIVE_PATHS` is empty as the description expected),
  every in-scope research agent carries it (Check M: all PASS), and the curated arrays are
  provably complete against the live file set (Check N nets: all PASS). Full suite: 541 passed,
  12 warnings (unrelated advisory checks), 0 failed.
- The two "prior task already made" decisions this task's description names as binding — the
  lean agents are now in-scope rather than excluded, and `CHECK_K_EXCLUDED_RELATIVE_PATHS` is
  empty — both hold exactly as described.
- **No code change is required.** This task's own scope (a ruling plus a minimal demonstration)
  has no remaining work; the only output this round produces is this confirmation report.

## Context & Scope

This task was proposed to resolve one architectural question for a prohibition shared across
every carrying implementation agent — the MUST/MUST-NOT bullet pair forbidding a dispatched
agent from ending its turn to await a harness completion notification for a backgrounded local
build/gate/test process: should that text live in one canonical place with a lint keeping every
copy in sync, or be restated as an independently-maintained literal copy in each carrying file?
The task's own framing, settled by an earlier task that fixed the lean extension's two
implementation agents, explicitly ruled out re-litigating that earlier fix and explicitly ruled
out treating the then-empty `CHECK_K_EXCLUDED_RELATIVE_PATHS` array as unfinished work. The scope
asked for: (1) the architecture ruling itself, (2) a minimal demonstration if the ruling changed
anything, and (3) a fresh re-run of two named reproduce commands to confirm current coverage.

This round's job was to answer exactly that — not to re-litigate the lean fix, and not to extend
the mechanism to research agents (an explicitly named non-goal in the task description, since
`bounded-build-waiter.md`'s own "Item 4 Ruling" already deferred that as separate follow-up
work).

## Findings

### The architecture question was already answered — by a different, earlier task

`agent-system/extensions/core/context/patterns/bounded-build-waiter.md` already contains a
section titled "Canonical Agent-Contract Bullet (Generated-Copy Source)" with a subsection "Item
1 Ruling: One Shared Home, Rejected Candidates Recorded." That subsection records exactly the
decision this task's description asks for:

- **Chosen**: a single canonical "generated-copy source" section in `bounded-build-waiter.md`,
  propagated as a literal copy into each in-scope agent's `## Critical Requirements` list, kept
  in sync by `lint-agent-contracts.sh` Check H comparing each copy against the source file at
  lint time — not against a string baked into the lint script itself.
- **Rejected (a)**: a shared always-load context pointer every implementation agent already
  includes — rejected because no such universally-included file exists across all 14 target
  agents, and because `@`-references inside an agent body do not auto-resolve when Claude Code
  spawns a subagent, so a bare pointer would never reach a spawned subagent regardless.
- **Rejected (c)**: per-agent duplication with no canonical source at all — rejected as the exact
  anti-proliferation failure the change exists to close.
- **Adopted as a complement, not a substitute (b)**: the agent template
  (`core/context/templates/agent-template.md`) was updated so a newly authored agent inherits the
  bullet pair by construction, but this does not retroactively fix any existing file — the direct
  literal-copy propagation is what closed the measured gap for the 14 agents that already
  existed.

Git history confirms this ruling, the full 14-agent propagation, the lint check, its fixture
suite, and a "final gate -- deliberate-removal demonstration and acceptance sweep" were all
authored and landed under a separate, earlier task (commit sequence
`d511e623c` -> `7d1520cdd` -> `c547da982`/`068c827d6`/`f53236b1d`/`7033c18df` -> `4cfe7086d` ->
`9fc951e2b` -> `ea5a3144b`, with message prefix `task 356 phase N:` throughout). That task's own
implementation-completion commit (`209c49d44 task 356: complete implementation`) predates this
task's own creation commit (`e48bdf862 task 439: create audit cross extension bounded wait
duplication`). The "prior task" this task's description names as having fixed the lean agents is
a *separate* later task (the `task 359`/`task 376`/`task 405` commit sequence, which also added
Check K and Check M) — distinct from the task-356 work that authored the ruling itself, but both
predate task 439.

In short: task 439 was created to decide a question that an earlier task (356) had already
decided and fully executed, and a second earlier task (359/376/405 and its neighbors) had already
extended and hardened. This is a scope-already-resolved finding, not a defect in the current
mechanism.

### Fresh reproduce-command results (re-run today, not trusted from the description)

Reproduce command 1 (Check H's own re-audit shape, from `agent-system/extensions/core`):

```
cd agent-system/extensions && for f in $(find . -name '*implementation*agent.md' | sort); do
  echo "$(grep -c run_in_background "$f") $(grep -c bounded-build-waiter "$f") $f"; done
```

All 14 current implementation-agent files show a nonzero `bounded-build-waiter` count (1, except
`lean/agents/lean-implementation-agent.md` at 6 and the canonical source itself,
`core/agents/general-implementation-agent.md`, at 5 — consistent with it being the contract's
authoritative home, deliberately not carrying the condensed copy of its own source text per the
Classification Rule).

Reproduce command 2 (Check K's own occurrence-set shape):

```
grep -rc 'completion notification' agent-system/extensions/*/agents/*.md
```

Only two files contain the phrase at all: `core/agents/general-implementation-agent.md` (1) and
`lean/agents/lean-implementation-agent.md` (1) — both inside a stated prohibition, not an
instruction to do the forbidden thing (confirmed by Check K passing for both, below).

### Fresh full-suite lint execution (re-run today)

`bash .claude/scripts/lint/lint-agent-contracts.sh` (the deployed copy, verified byte-identical
to the source-store copy via `diff` before running, so no deploy-staleness risk applied to this
result):

- **Check H** (bounded-wait bullet presence, implementation agents): all 14 in-scope files PASS.
- **Check K** (detach-then-await-notification antipattern absence, every dispatchable agent
  contract): all files PASS; `CHECK_K_EXCLUDED_RELATIVE_PATHS` is confirmed empty in the live
  script (lines 1164-1165), matching the task description's "now empty" claim exactly.
- **Check M** (bounded-wait bullet presence, in-scope research agents): all 9 in-scope files
  PASS (`books`, `core`, `cslib`, `nix`, `nvim`, `python`, `rust`, `web`, `z3`
  research agents), and all 11 recorded exclusions are accounted for.
- **Check N** (curated-array completeness nets, Net 1-3): all PASS — the curated in-scope/
  exclusion arrays for both Check H/Check M's underlying glob sets are provably complete against
  the live agent-file set, not merely a manually-maintained snapshot that could silently drift.
- **Full suite total**: 541 passed, 12 warnings (all under unrelated advisory checks — heartbeat
  mechanization adoption, etc. — not bounded-wait-related), **0 failed**.

### The two decisions this task's description names as binding — both confirmed holding

- "The two lean implementation agents now carry the canonical bullet pair verbatim and are
  listed in `BOUNDED_WAIT_IN_SCOPE_RELATIVE_PATHS`... Do not propose removing them from that
  array." Confirmed: `lean/agents/lean-implementation-agent.md` is in the live array and passes
  Check H with the bullet pair present (count 6, the highest of any agent, consistent with the
  file's own additional domain-specific build-guard material referencing the same pattern).
- "`CHECK_K_EXCLUDED_RELATIVE_PATHS` is now EMPTY... the `is_excluded_from_await_notification`
  helper and the empty array remain in place." Confirmed verbatim in the live script.

Neither has regressed. This task does not propose changing either.

### Generated/Derived Companion Surfaces

The canonical fragment (`bounded-build-waiter.md`'s "Copy this exact text" block) is the sole
generator-equivalent source for every literal copy in the 14 implementation-agent files and 9
research-agent files; `lint-agent-contracts.sh` Checks H and M are the staleness detectors, not
regenerators — a drifted copy is caught, not auto-fixed. No hand-authored sub-region inside a
carrying agent file's own copy of the bullet pair survives independently of the source fragment;
the whole point of the mechanism is that it should not. No other generated/derived companion
surface (a rendered doc, an index, a changelog) is implicated by this task's anticipated edits,
because this round made no edits. None identified beyond the lint-checked copies themselves.

## Decisions

- **No new propagation mechanism is proposed.** The existing generated-copy-source-plus-lint
  model (Check H/K/M/N) already satisfies this task's own stated acceptance bar — one canonical
  edit point, a literal reachable copy in every spawned subagent body, and a lint that both
  verifies presence and polices the forbidden contradicting shape — and is already proven at
  full scale (14 implementation agents, 9 research agents), not merely a single-file minimal
  demonstration.
- **This task's remaining scope is a confirmation record, not an implementation phase.** Per the
  task description's own instruction ("this task's own scope is the ruling plus whatever minimal
  demonstration proves the chosen mechanism works... not a full ~14-file migration in one
  pass"), and given that migration is already complete and lint-verified, there is nothing left
  for a plan or implement phase to do.

## Recommendations

- Close this task directly from this research round rather than proceeding through plan and
  implement phases: there is no code, context file, or lint change to make. Record the closure
  rationale as "resolved by prior task 356 (ruling + propagation) and prior task
  359/376/405-and-neighbors (research-agent extension, antipattern-absence check); this round's
  only contribution is a fresh, independent re-verification showing zero regression."
- If a future agent is added to either implementation-agent or research-agent families, route it
  through the existing classification rule in `bounded-build-waiter.md` ("Classification Rule"
  and "Research-Agent Bounded-Wait Scope (Measured)" sections) and the matching curated array in
  `lint-agent-contracts.sh` — Check N's completeness nets will fail loudly if a new file is added
  to the glob but omitted from both the in-scope and exclusion arrays, so no separate audit task
  is needed to catch that case; the mechanism is already self-policing.
- No action needed on `CHECK_K_EXCLUDED_RELATIVE_PATHS` — it is correctly empty and should stay
  that way until a future task finds a genuine, differently-reasoned case for a new exclusion.

## Risks & Mitigations

- **Risk**: a future reader of this task's description (written before task 356's work was
  known/landed, or before it was cross-referenced here) could re-litigate an already-settled
  architecture question. **Mitigation**: this report and the Decisions section above record the
  settled state and point directly at `bounded-build-waiter.md`'s "Item 1 Ruling" section as the
  durable source, so a future task can cite that section rather than re-deriving the choice.
- **Risk**: none identified from this round's own actions — no files were edited, no commands
  were destructive, and the lint suite was run read-only.

## Context Extension Recommendations

None. The relevant context (`bounded-build-waiter.md`) already documents its own ruling,
rejected alternatives, and classification rules in detail sufficient for this audit; no gap in
project context documentation was found.

## Appendix

- Search/verification commands run (all read-only):
  - `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh ... ` (freshness precheck: `FRESH`)
  - `git log --oneline -15 -- agent-system/extensions/core/context/patterns/bounded-build-waiter.md`
  - `git log --oneline -15 -- agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh`
  - `git log --oneline --all | grep -i "439\|bounded.wait\|bounded_wait"`
  - `diff .claude/scripts/lint/lint-agent-contracts.sh agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` (confirmed identical — no deploy staleness)
  - `bash .claude/scripts/lint/lint-agent-contracts.sh` (full run: 541 passed, 12 warnings, 0 failed)
  - Both reproduce commands named in the task description, re-run verbatim (see Findings above)
- Key files read in full: `agent-system/extensions/core/context/patterns/bounded-build-waiter.md`
- Key files read in part (grep + targeted `sed -n`):
  `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh`
