# Postflight Tool Restrictions Standard

**Created**: 2026-03-17
**Purpose**: Define allowed vs prohibited operations during skill postflight phase
**Audience**: Skill authors, /meta agent, system maintainers

---

## Overview

Skills that delegate to subagents via the Agent tool must maintain a clean separation between agent work and postflight operations. The postflight phase exists solely for:
- State management (updating state.json and TODO.md)
- Artifact linking (recording paths in state.json)
- Git commits
- Cleanup (removing temp files)

The postflight phase **MUST NOT** perform any work that belongs in the agent, including:
- Verification operations
- Build or test commands
- Source file modifications
- Additional tool calls beyond state management

**Scope**: the Allowed/Prohibited tables below, and `scripts/lint/lint-postflight-boundary.sh`'s
enforcement of them, are scoped to skills that delegate to a subagent via the Agent tool. A
direct-execution command body that never delegates carries no agent-work/postflight boundary for
this standard to protect, so a generator or script call from such a body needs no additive
exception of the kind the Conclusion Stage (Move 5) table below carries.

---

## Allowed Operations

### Read Operations

| Tool | Allowed Pattern | Purpose |
|------|-----------------|---------|
| Read | `specs/{NNN}_*/.*` | Read agent metadata files (.return-meta.json) |
| Read | `specs/{NNN}_*/summaries/*` | Verify summary artifact exists |
| Read | `specs/{NNN}_*/reports/*` | Verify report artifact exists |
| Read | `specs/{NNN}_*/plans/*` | Verify plan artifact exists |

### Bash Operations

| Command Pattern | Purpose |
|-----------------|---------|
| `bash .claude/scripts/state-write.sh` | Update task status, link artifacts — the single mutex-guarded `specs/state.json` writer; owns its own private `mktemp` staging and acquire/stage/transform/validate/mv/release sequence internally, so callers never hand-roll `jq ... > tmp && mv` themselves |
| `git add`, `git commit` | Commit changes |
| `rm -f specs/{NNN}_*/.return-meta.json` | **`skill-spawn` only**: inline cleanup of the metadata file, since `/spawn` has no `command-gate-out.sh`/CHECKPOINT 3 consumer downstream to own this deletion instead. Every other skill's postflight (`skill_cleanup()`) does NOT remove this file — deletion is owned by the calling command's own last consumer; see `context/patterns/skill-postflight-flow.md`'s reader table |
| `rm -f specs/{NNN}_*/.postflight-pending` | Cleanup marker file |
| `git log --since=<ts> -- <task_dir>` (count only) | A read-only, **count-only** liveness/staleness probe — specifically a commit-count scoped to the task directory (backing `stall_suspected` in `orchestrate-cycle-postflight.sh`), and an mtime/`dispatch_seq` read of `specs/{NNN}_*/.return-meta.json` or `.orchestrator-handoff.json`. Neither reads a report, plan, summary, or source content — so the Context Flatness Constraint holds — and both are identity/count probes, not verification or source analysis, so they are not the prohibited "analysis" class below. |

**Acting on the probe is loop-level, never postflight-level.** The probe above only computes a
signal (e.g. `stall_suspected`). Acting on it — re-prompting the stalled dispatch — is a
loop-level branch-move action (`skill-orchestrate/SKILL.md`'s Move 4, beside its batched
`AskUserQuestion` relay), never something a per-dispatch postflight body does itself. A
per-dispatch postflight invocation (`orchestrate-cycle-postflight.sh`) MUST NOT issue a dispatch
under any circumstance, including on its own computed signal — it emits the signal and returns.

### Mechanical Enforcement: the Finalizing `postflight:implement` Write Is Lead-Only

This document's prose boundary above ("the postflight phase exists solely for...") has a
mechanical enforcement point for its single most consequential write:
`update-task-status.sh postflight <N> implement` (the call that finalizes an implement-phase
task to `completed`) refuses that write — with a distinct exit code and a non-blocking
`STATE_SYNC_DIVERGENCE` system-defect record — unless the caller carries the cooperative
`UPDATE_TASK_STATUS_LEAD_CALL=1` signal every legitimate lead-side issuer (`skill-base.sh`'s
`skill_postflight_update()`, `command-gate-out.sh`, `reconcile-task-status.sh`, and
`orchestrator-postflight.sh`) now exports as a prefix assignment, or the operator-only
`UPDATE_TASK_STATUS_ALLOW_DIRECT=1` escape hatch. A dispatched agent that calls this write
directly — the exact violation this standard's prose already prohibited — is now refused
mechanically rather than relying on the agent's own compliance. The agent's sanctioned,
no-status-transition remedy for a mid-dispatch scope gap is
`preflight <N> implement <session_id> --file-scope-add='["<path>"]'` instead — see
`agents/general-implementation-agent.md`'s MUST NOT list and
`context/standards/git-staging-scope.md`'s site-2 narrative.

### Edit Operations

| Target Pattern | Purpose |
|----------------|---------|
| `specs/TODO.md` | Update status markers |
| `specs/state.json` | Update task state (via `state-write.sh`, never a direct Edit/hand-rolled `mv`) |

---

## Prohibited Operations

### Edit Tool Restrictions

| Prohibited Pattern | Reason |
|--------------------|--------|
| Edit on `*.lua` | Source modification is agent work |
| Edit on `*.lean` | Source modification is agent work |
| Edit on `*.py` | Source modification is agent work |
| Edit on `*.ts`, `*.tsx`, `*.js` | Source modification is agent work |
| Edit on `*.md` outside `specs/` | Documentation is agent work |
| Edit on `.claude/**/*` (non-specs) | System modification is agent work |

### Bash Command Restrictions

| Prohibited Pattern | Reason |
|--------------------|--------|
| `lake build` | Verification is agent work |
| `nvim --headless` | Verification is agent work |
| `npm run build`, `pnpm build` | Verification is agent work |
| `cargo build`, `cargo test` | Verification is agent work |
| `pytest`, `python -m unittest` | Verification is agent work |
| `grep` on source files | Analysis is agent work |
| `nix build` | Verification is agent work |
| Any MCP tool | Domain tools are agent work |

### Write Tool Restrictions

| Prohibited Pattern | Reason |
|--------------------|--------|
| Write to source files | Implementation is agent work |
| Write to `.claude/` (except specs/) | System modification is agent work |
| Write to summaries | Agent creates summary |

---

## Exceptions

**`skill-orchestrate` only, D4 message-findings recovery**: when
`orchestrate-cycle-postflight.sh` reports `report_missing: true` for a research-phase dispatch
(its report file or `.return-meta.json` was missing or empty, and no outcome was recovered), the
orchestrate lead writes that dispatch's own Agent-tool return text **verbatim** to a local
capture file and calls `orchestrate-recover-message-findings.sh` — a mechanical, narrowly-scoped
script, not the lead's own judgment — to persist it into the task's `reports/` directory under a
clearly-tagged "recovered from agent message" banner. This is preservation of a dispatched
agent's own already-produced text, not authorship of new report content, and it is the ONLY
sanctioned exception to the "Write to summaries" / "Write reports/plans/summaries" prohibitions
above. It is scoped exclusively to `skill-orchestrate`'s own Move 3 and this one script-mediated
path; no other skill's postflight gains a corresponding exception by analogy. Full accounting:
`docs/architecture/handoff-schema.md`'s "Postflight Boundary" section (item 5) and
`skills/skill-orchestrate/SKILL.md`'s own "MUST NOT (Postflight Boundary)" section.

**Both postflight engines, declared derived-artifact staleness probe**: before either engine
writes an `implemented`/`completed` status, it runs every `check_command` the consumer repo
declared under `.claude-extensions.json`'s `derived_artifact_probes` key (via
`scripts/lib/derived-artifact-probe-lib.sh`'s `derived_probe_run_all`, called from
`orchestrate-cycle-postflight.sh`'s WORK (f) preamble and from `command-gate-out.sh` ahead of its
own defensive-correction `update-task-status.sh` call). This is a narrowly-scoped exception to
the Bash Command Restrictions table's "Verification is agent work" rows above, not a general
license: the ONLY command ever run is the exact, repo-declared `check_command` string — never an
open-ended "any build-free command", never a command this postflight script itself chooses or
constructs. The declaring repo accepts the consequence of declaring a command that is not, in
fact, build-free (a bounded timeout treats a slow probe as a loud failure, never a silent pass or
an unbounded block — see that library's header for the full contract). See
`context/standards/repo-level-declarations.md` for the declaration point and the full rationale
for this being the system's first *blocking* staleness gate.

---

## Conclusion Stage (Move 5) Tool Restrictions

**This table is additive, not a replacement.** Every table above governs the per-dispatch
postflight boundary (Move 3) — the existing per-dispatch postflight contract stays exactly as
written for every skill. This section governs a DISTINCT, LATER actor: `/orchestrate`'s own
conclusion stage (Move 5), which runs exactly once per invocation, strictly AFTER Move 4 has
rendered and staged the consolidated output (never emitted it — that happens only at this
stage's own Step 6) and the batch's own state has been closed and committed. The roadmap-update
step (Step 5 below) has ALREADY run by this point too, from Move 4, via its own script — see
that step's entry in the Bash row below. Nothing in this section relaxes the Move 3 tables above
for any skill, and nothing above governs Move 5. See `context/contracts/conclusion-stage.md` for
the stage's full derivation contract and executable body.

### Allowed Tool Surface

| Tool | Scope |
|------|-------|
| `Read` | `specs/{NNN}_*/issues.jsonl` for every task this invocation touched (the stage's sole evidence base) |
| `AskUserQuestion` | Channel (a)'s single approval gate, AND Step 7's single `edges` approval gate for the next-batch edge write — two independent gates, each under its own key; channels (b) and (c) record evidence unconditionally and are never asked about |
| `Agent` | Channel (a)'s dispatch of an implementation agent with the approved fix list |
| `Bash` | `orchestrate-conclusion-aggregate.sh` (`--aggregate`/`--record-approval`/`--check-approval`), `events-append.sh`, `generate-todo.sh`, `orchestrate-conclusion-roadmap.sh` (Step 5's one executable copy — already run from Move 4 by the time this stage's own Bash surface is exercised; named here for completeness, never re-invoked from this body), `orchestrate-suggest-next-batch.sh` (both its default propose-only form and its gated `--write-edges` form), `orchestrate-recap.sh` (its `--write` form only, Step 6's own recap persistence, called after the report renders and before the marker deletion below), `git-commit-scoped.sh`, and (Step 6's own final action) deleting this invocation's conclusion-stage pending marker via `lib/runtime-file-patterns.sh`'s path resolver |
| `Edit`/`Write` on source files | Only INSIDE a channel-(a)-dispatched agent's own turn — never in the stage body itself |

### Prohibited

- No mid-run surfacing of `issues.jsonl` content — this stage is the sole reviewer; the
  capture-only boundary (`context/formats/issue-log.md`) is unconditional elsewhere.
- No channel (a) execution without its own `--check-approval` pass for that exact channel.
- No `orchestrate-suggest-next-batch.sh --write-edges` invocation without its own
  `--check-approval --channel edges` pass — the same posture as channel (a)'s bullet above,
  under its own independent key (`edges` is not a fourth channel; see
  `context/contracts/conclusion-stage.md`'s Step 7).
- No reading `reports/*.md`, `plans/*.md`, `summaries/*.md`, or `handoffs/*.md` — the Context
  Flatness Constraint still binds at this stage exactly as it binds at Move 3; `issues.jsonl` is
  explicitly NOT a member of that excluded set (it is the one artifact this stage is built to
  read).
- No editing `scripts/git-commit-scoped.sh` or the roadmap generator's caller contract
  (`context/patterns/roadmap-update.md`) — both are invoked, never edited.
- No `--prune` on the roadmap generator — only `--regenerate` is in scope (see
  `context/contracts/conclusion-stage.md`'s D3).
- No `lib/roadmap-preflight-lib.sh scaffold` and no `migrate-roadmap-to-milestones.sh` at this
  stage (classify-only) — both are approved-write-only actions and this stage has no approver;
  on any verdict other than `generated` (`absent`, `classic`, `stage`, `unknown`), Step 5 skips
  `--regenerate` and degrades loudly instead (see `context/contracts/conclusion-stage.md`'s
  Step 5).
- No editing another task's archived artifacts.
- No dispatch and no `specs/state.json` write from channels (b) or (c) — both record evidence to
  `specs/events.jsonl` only.

### Commit Surface

Four separately-scoped `git-commit-scoped.sh` invocations, each `--session`- and `--task`-tagged,
and NEVER swept into one undifferentiated commit:

| Commit | In scope to stage | Message action |
|--------|--------------------|-----------------|
| Channel (a) fixes | The approved fix list's own paths (whatever the dispatched implementation agent actually touched) | Describes the fix(es) applied |
| Channel (b) proposals recorded | `specs/events.jsonl` only | Records the classified proposals as evidence |
| Channel (c) proposals recorded | `specs/events.jsonl` only | Records the classified proposals as evidence |
| Roadmap update | The generated roadmap only (`specs/ROADMAP.md`, or the store's `roadmap_context.output_path`) | Records the regeneration |

A contended-path refusal (exit 3) from any of these invocations means defer and re-sequence that
one commit — never widen its pathspec, never force it.

---

## Examples

### Correct Postflight (collapsed-shape domain skill pattern)

Reflects the actual `skill-nix-research/SKILL.md` shape — see
`@.claude/context/patterns/skill-lifecycle.md` for the full Stage-N skeleton and the "Two
Postflight Shapes" section explaining why this collapsed form has no inline git-commit stage
(a higher-level batch commit owns that instead, for this skill family):

```markdown
### Stage 6: Parse Subagent Return (Read Metadata File)
- Read specs/{NNN}_{SLUG}/.return-meta.json
- Extract status, artifacts, summary

### Stage 6a: Validate Artifact Content
- Non-blocking `validate-artifact.sh --fix` pass over the report artifact

### Stage 7, 7a, 8, 8a, 9: Postflight Status, Memory Candidates, Artifact Linking, Notify, Cleanup
- `skill_postflight_update()` — call `update-task-status.sh postflight` (updates state.json and
  regenerates TODO.md), only on a success status
- `skill_propagate_memory_candidates()` — append any memory candidates the agent emitted
- `skill_link_artifacts()` — two-step `jq` add-artifact pattern, then `generate-todo.sh`
- `skill_lifecycle_notify()` — background TTS/tab-color notification
- `skill_cleanup()` — rm -f marker files only (`.postflight-pending`, `.postflight-loop-guard`).
  `.return-meta.json` is deliberately NOT removed here — its deletion is owned by the calling
  command's own last consumer; see `context/patterns/skill-postflight-flow.md`'s reader table

## Return Format
- Return a 3-6 bullet text summary (not JSON)
```

**Git commit**: this skill has no inline commit stage — `skill-orchestrate`'s own dispatch-loop
commit is the sole git-commit mechanism for this collapsed-shape family. `skill-reviser` and
`skill-spawn` instead interleave an explicit inline Stage 9: Git Commit before cleanup — see
`skill-lifecycle.md`'s "Two Postflight Shapes" for both variants.

### Incorrect Postflight (VIOLATION)

```markdown
### Stage 6: Zero-Debt Verification Gate  <-- WRONG: This is agent work
- grep for sorries                        <-- WRONG: Analysis is agent work
- lake build                              <-- WRONG: Verification is agent work

### Stage 7: Update Task Status
- Update based on verification            <-- WRONG: Status based on postflight check
```

The verification gate must move to the agent, which returns verification results in metadata.

---

## Agent Responsibilities

When verification is needed before completion, the **agent** must:

1. Perform verification (build, test, debt check)
2. Record results in metadata:
   ```json
   {
     "status": "implemented",
     "verification": {
       "build_passed": true,
       "debt_free": true,
       "tests_passed": true
     }
   }
   ```
3. If verification fails, return `status: "partial"` with reason

The **skill** postflight then:
1. Reads metadata
2. Propagates status to state.json based on agent's reported status
3. Does NOT re-verify

---

## MUST NOT Section Template

All agent-delegating skills should include this section:

```markdown
## MUST NOT (Postflight Boundary)

After the agent returns -- whether with status implemented, partial, or failed --
this skill MUST proceed immediately to postflight. The skill MUST NOT:

1. **Edit source files** - All implementation work is done by agent
2. **Run build/test commands** - Verification is done by agent
3. **Use MCP tools** - Domain tools are for agent use only
4. **Analyze or grep source** - Analysis is agent work
5. **Write summary/reports** - Artifact creation is agent work

> **PROHIBITION**: If the subagent returned partial or failed status, the lead skill
> MUST NOT attempt to continue, complete, or "fill in" the subagent's work. Report
> the partial/failed status and let the user re-run an implement dispatch (via `/orchestrate`) to resume.

The postflight phase is LIMITED TO:
- Reading agent metadata file
- Updating state.json via `state-write.sh`
- Updating TODO.md status marker via Edit
- Linking artifacts in state.json
- Git commit
- Cleanup of temp/marker files

Reference: @.claude/context/standards/postflight-tool-restrictions.md
```

---

## Enforcement

### Lint Script

The `lint-postflight-boundary.sh` script detects violations:
- Edit tool calls on source files after Stage 5+
- Build commands after "postflight" or Stage 5+
- MCP tool references after delegation

### Pre-Commit Hook

Run `lint-postflight-boundary.sh` directly, or as part of `verify-deploy.sh`'s gate suite.

---

## Related Documentation

- @.claude/context/patterns/thin-wrapper-skill.md - Thin wrapper pattern
- @.claude/context/patterns/skill-lifecycle.md - Complete skill lifecycle
- @.claude/context/formats/return-metadata-file.md - Metadata schema
- @.claude/context/contracts/conclusion-stage.md - The Move 5 conclusion stage's full derivation
  contract and executable body (this file's "Conclusion Stage (Move 5) Tool Restrictions"
  section above is its boundary table)
