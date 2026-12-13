# Research Report: Task #542

**Task**: 542 - Record the launch-side PID-fidelity condition on the bounded-waiter detach form
**Started**: 2026-12-10T00:00:00Z
**Completed**: 2026-12-10T00:00:00Z
**Effort**: low
**Dependencies**: 439 (completed), 538 (completed)
**Sources/Inputs**: Codebase read (source-store files), `jq` queries over `state.json`/archived
  `state.json`, `grep` sweeps over `agent-system/`
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The two edit targets, their current content, and both dependency tasks (439, 538) are
  confirmed live and already landed — nothing blocks this task from proceeding straight to a
  plan/implementation round.
- The dispatch's own premise claims were checked against live code and all hold, with one
  numeric exception: the "27 agent-file copies" figure in the generated-copy-bullet scope
  boundary has drifted to 24 (the research-agent propagation this file itself documents as
  "now landed" added carriers after that figure was recorded). This does not change the scope
  boundary's substance (the bullet pair must still stay byte-identical, and Check H must still
  pass) but the acceptance criterion should be read as "every existing carrier stays untouched
  and the lint passes," not as a literal count match.
- `agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only <path>`
  is the sanctioned, narrow tool for the `index-entries.json` line-count update this task's
  acceptance criteria require — it recomputes from `wc -l` and writes only the named entry,
  avoiding both the bounded-block-edit hazard and the jq-whole-file-reserialization hazard the
  task description's dependency rationale names.
- The two described dependency-chain task slugs (`jq_rewrite_reserializes_json_record_files`,
  `bounded_block_edit_index_and_assert`) do not resolve to task 542's actual declared
  dependencies in `state.json` (`[439, 538]`); `538` is confirmed to be
  `bounded_block_edit_index_and_assert` (archived, `implemented`), and `439` is
  `audit_cross_extension_bounded_wait_duplication` (archived, `completed`) — not
  `jq_rewrite_reserializes_json_record_files`, which does not exist as a task number in either
  the live or archived `state.json`. Both actually-declared dependencies are satisfied either
  way, so this is a provenance/naming discrepancy, not a blocker.
- Recommended route: `light_plan` — two files, clearly named edit sites, no phase ordering
  needed within this task.

## Context & Scope

Researched: the current text of both edit targets
(`agent-system/extensions/core/context/patterns/bounded-build-waiter.md`,
`agent-system/extensions/core/index-entries.json`), the referenced cross-check file
(`external-process-wait.md`), the generated-copy bullet's live carrier set and lint anchor
(`lint-agent-contracts.sh` Check H), the `validate-bounded-waiter.sh` hook's matching
conjunction, the cited precedent (`skill-orchestrate/SKILL.md` Move 1's PID-file idiom), and the
declared dependency chain's actual resolution in `state.json`/archived `state.json`. No code
outside the source-store prose files is implicated; this is a documentation-only change plus one
mechanical index update.

## Findings

### Codebase Patterns

- **`bounded-build-waiter.md` (516 lines, matches its `index-entries.json` entry exactly)**:
  Rule 2 ("Writer liveness by captured PID, never by name") is stated purely as a liveness-test
  rule (`kill -0` vs. name-matching); it makes no claim about how the writer is launched. This
  confirms the dispatch's central premise: the launch-side assumption Rule 2 depends on (that the
  captured `$!` actually names the writer) is genuinely unstated today.
- **The two passages the dispatch marks "must not be edited"** — symptom 3's quoted incident
  (`## The Defect`, item 3, beginning `nohup timeout 3000 ... check.sh > log 2>&1 & disown`) and
  the generic gate-script conforming example (`## Conforming Examples`,
  `nohup timeout 3000 bash gate.sh >log 2>&1 & pid=$!`) — are both present verbatim at their
  described locations.
- **`## Canonical Agent-Contract Bullet (Generated-Copy Source)`** exists exactly as described:
  a single generated-copy source, propagated by literal text, verified by
  `lint-agent-contracts.sh` Check H (confirmed at
  `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh`, not at the path a naive
  guess might try — it lives under a `lint/` subdirectory of `scripts/`, not directly in
  `scripts/`).
- **Live carrier count is 24, not 27.** `grep -rl "bounded-build-waiter.md's canonical idiom
  VERBATIM" agent-system --include="*.md" | grep "/agents/"` returns 24 files across exactly 14
  distinct extensions (books, core, cslib, email, latex, lean, nix, nvim, python, rust, solver,
  typescript, typst, web) — the "14 extensions" figure matches exactly; the "27 agent files"
  figure does not. The file's own "Research-Agent Bounded-Wait Scope (Measured)" section
  explains why: it documents a *later* propagation pass ("This follow-up has now landed") that
  added research-agent carriers (9 of them) after whatever count produced "27." The scope
  boundary's substance is unaffected — the bullet pair must stay byte-identical and Check H must
  keep passing regardless of the exact carrier count — but an acceptance check that literally
  greps for "27 files" would be checking a stale number. The correct acceptance test is: diff
  every current carrier against its pre-edit text (byte-identical) and confirm
  `lint-agent-contracts.sh` Check H still passes, not a fixed count.
- **`external-process-wait.md` (206 lines, matches its index entry exactly)**: confirmed zero
  `& pid=$!`-shaped detach-launch lines, and exactly two `kill -0` mentions, both of which are
  cross-references to `bounded-build-waiter.md` by name (one in a shape-taxonomy pointer, one in
  a `## Local vs. Remote Waits`-equivalent passage). The dispatch's claim that this file's scope
  has no launch-side work to do is correct as measured.
- **`validate-bounded-waiter.sh`** (the PreToolUse hook named as a deliberately-out-of-scope
  adjacency) is confirmed to match a three-leg conjunction (loop keyword + `sleep` + a
  `pgrep`/`ps|grep` name-match test) and confirmed to have no leg that could detect a
  forking-wrapper shape — the dispatch's characterization of why a hook leg for this record's
  shape would be a separate, harder design question (avoiding a false-positive on legitimate bare
  `setsid` use) is consistent with the hook's own documented three-leg design discipline.
- **The cited precedent, `skill-orchestrate/SKILL.md` Move 1**, is confirmed verbatim at lines
  89-93: `... & echo $! > "$cycle_log.pid"` followed by `pid=$(cat "$cycle_log.pid")`, i.e. the
  PID-file idiom the folded-in change request wants generalized into
  `bounded-build-waiter.md`'s `### Sizing a Wait Near the Per-Call Ceiling` section.
- **Dependency chain resolution**: task 542's actual `state.json` `dependencies` field is
  `[439, 538]`. `439` resolves (in the live `state.json`) to
  `audit_cross_extension_bounded_wait_duplication`, status `completed`. `538` resolves (in the
  archived `state.json`, directory `specs/archive/538_bounded_block_edit_index_and_assert/`) to
  `bounded_block_edit_index_and_assert`, status `implemented` — this is the same task the dispatch
  names as the direct dependency. Its summary confirms it created
  `agent-system/extensions/core/context/patterns/bounded-block-edit.md`, wired both audience
  referrers, and reconciled both `index-entries.json` entries, closing with
  `deploy-headless.sh` reporting `RESULT=landed_verify_clean`. No task number in either the live
  or archived `state.json` has a description matching
  `jq_rewrite_reserializes_json_record_files` — a `grep` for that exact string finds it only
  inside task 542's own description text (the dependency-rationale prose) and inside three other
  tasks' historical record/report prose discussing the general hazard class, never as an actual
  task entry. Both of task 542's real dependencies are satisfied regardless, so this is a
  naming/provenance mismatch worth flagging, not a live blocker.
- **The sanctioned tool for the `index-entries.json` update** is
  `agent-system/extensions/core/scripts/generate-context-line-counts.sh`. Its header documents
  exactly the narrow-write mode this task needs: `--write --only PATH` corrects and writes only
  the entries whose repo-root-relative context-doc path is named, leaving every other entry (and
  every other extension's `index-entries.json`) untouched — the mechanism that avoids both the
  bounded-in-file-block-edit hazard (task 538's own subject) and the jq-whole-file-reserialization
  hazard the dependency rationale names. A memory-context note on this exact script ("Requires
  the full repo-root-relative path (`agent-system/extensions/<ext>/context/<entry.path>`), not
  the bare `index-entries.json` `entry.path`; the bare form is refused with exit 2") applies
  directly: the invocation must name
  `agent-system/extensions/core/context/patterns/bounded-build-waiter.md`, not the bare
  `patterns/bounded-build-waiter.md` form stored as the JSON entry's own `path` field.

### External Resources

None consulted — this is a pure source-store prose/documentation task with no external API,
library, or tooling dependency.

### Generated/Derived Companion Surfaces

- `agent-system/extensions/core/index-entries.json`'s `line_count` field for
  `patterns/bounded-build-waiter.md` (currently `516`, matching `wc -l` exactly) is the one
  companion surface this task's prose edit will make stale, and it is already named as a direct
  edit target by the task's own file scope. Owning generator:
  `generate-context-line-counts.sh --write --only
  agent-system/extensions/core/context/patterns/bounded-build-waiter.md` (see Findings above) —
  no hand-authored region exists in this entry; the whole `line_count` value is mechanically
  derived and should be regenerated, never hand-typed.
- The deployed mirror `.claude/context/index.json` and `.claude/context/patterns/bounded-build-waiter.md`
  are themselves generated/derived from the source store on every `deploy-headless.sh` run (per
  `.claude/rules/source-store-deploy-boundary.md`) and require no separate edit — the task's own
  acceptance criterion (9) already names the required `deploy-headless.sh` re-run as the step
  that regenerates them.
- If a one-sentence pointer is added to `external-process-wait.md` (optional, per the dispatch's
  own "at most one pointer sentence" allowance), its `index-entries.json` entry
  (`patterns/external-process-wait.md`, currently `206`, also matching `wc -l` exactly) would
  need the identical `generate-context-line-counts.sh --write --only
  agent-system/extensions/core/context/patterns/external-process-wait.md` treatment. No other
  generated/derived surface is implicated.

## Recommendations

1. **Add the detach-form condition directly under/adjacent to Rule 2** in `## Required Rules`,
   stated as a positive launch-side property ("the detach form must be one whose `$!` is the
   writer itself") rather than a wrapper blocklist, naming `setsid` (forks to lead a new process
   group) as the concrete breaking instance and `nohup` (`exec`s, PID-transparent) as the
   known-safe contrast — matching acceptance criteria (1)-(3) exactly as specified in the dispatch.
2. **Add the PID-persistence step to `### Sizing a Wait Near the Per-Call Ceiling`** as one
   additional sentence/clause stating: redirect stdout to a log, write `$!` to a PID file in the
   same launching command, and re-read the PID from that file before each subsequent call's
   `kill -0` loop — because Bash-tool shell state does not survive a call boundary. State once,
   inline, that the PID written must be the launch-side writer's own PID (tying back to finding
   #1) — matching acceptance criteria (11) and (14).
3. **Do not touch** the two quoted/example passages, the generated-copy bullet section, or
   `external-process-wait.md`'s body — all three constraints are confirmed still correct against
   live file content (see Findings).
4. **Use `generate-context-line-counts.sh --write --only <full-repo-root-relative-path>`** for
   the `index-entries.json` update rather than a hand edit or a bulk `jq` rewrite — this
   satisfies acceptance criterion (7) mechanically and sidesteps both named hazards.
5. **Use a non-Bash write tool (`Write`/`Edit`) for the prose edit itself**, not a `cat <<'EOF'`
   heredoc — the dispatch's own provenance notes a real, reproducible false-positive in
   `validate-bounded-waiter.sh` against a heredoc whose payload describes the three-leg
   conjunction it guards; this was independently corroborated by this file's own content (the
   hook's three legs are loop keyword + `sleep` + name-match test, and this record's own prose
   necessarily contains all three words when describing the defect).
6. **Run `deploy-headless.sh` after landing the edit** and confirm `RESULT=landed_verify_clean`,
   per acceptance criterion (9) — this also regenerates the deployed `.claude/` mirror.
7. **State in the completion summary** whether a `validate-bounded-waiter.sh` hook leg for the
   forking-wrapper shape is worth proposing as a follow-up (per acceptance criterion (10)) —
   this research found no additional evidence changing the dispatch's own assessment that a safe
   conjunction is a nontrivial, separate design question (a bare `setsid` is legitimate outside
   this shape, so a one-leg match would be a false-positive generator).

## Decisions

- Both of task 542's declared dependencies (439, 538) are confirmed `completed`/`implemented`;
  no further dependency research is needed, and the task is ready for a plan round now.
- The "27 agent-file copies" figure in the dispatch's own scope-boundary section is treated as
  stale (live count: 24, across 14 extensions as described) rather than re-derived as a new
  claim to assert in the landed guidance — the guidance prose itself cites no agent-file count at
  all, so this drift does not affect what gets written; it only affects how a future verifier
  should phrase acceptance criterion (5)'s check (byte-identity + lint pass, not a literal count).
- No action taken on the `jq_rewrite_reserializes_json_record_files` naming discrepancy beyond
  recording it here — it does not block this task, since the actual declared dependencies are
  independently satisfied.

## Risks & Mitigations

- **Risk**: an implementer edits the generated-copy bullet section believing the detach-form
  condition "obviously" belongs there too, since the bullet's MUST half already quotes
  `pid=$!`. **Mitigation**: the dispatch's own hard scope boundary and this report's Finding
  confirm the bullet already binds carriers to the canonical idiom "VERBATIM," so it already
  inherits whatever Rule 2/the idiom section says — no bullet edit is needed or wanted.
- **Risk**: hand-editing `index-entries.json`'s `line_count` field drifts from the true `wc -l`
  value, or a bulk `jq` filter reformats unrelated entries. **Mitigation**: use
  `generate-context-line-counts.sh --write --only <path>` exclusively (see Recommendations #4).
- **Risk**: writing the prose edit via a Bash heredoc trips `validate-bounded-waiter.sh`'s
  three-leg conjunction, since the very words being documented (`setsid`, loop, `sleep`) can
  co-occur in one payload. **Mitigation**: use the `Write`/`Edit` tool directly, never a Bash
  heredoc, for this family of edits (see Recommendations #5).

## Context Extension Recommendations

None — this task's own target files are themselves the context documentation; no gap in
`.claude/context/` coverage was identified.

## Appendix

Search queries / commands used:
- `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh ... 27 542` (freshness precheck,
  result `FRESH`)
- `jq -c '.active_projects[] | select(.project_number==542)' specs/state.json`
- `jq -r '.active_projects[] | select(.project_number==439 or .project_number==538) | ...'`
- `grep -rl "jq_rewrite_reserializes_json_record_files" specs/state.json specs/archive/state.json specs/TODO.md specs/archive`
- `jq -r '.entries[] | select(.path | test("bounded-build-waiter|external-process-wait")) | ...'` against `agent-system/extensions/core/index-entries.json`
- `wc -l agent-system/extensions/core/context/patterns/bounded-build-waiter.md agent-system/extensions/core/context/patterns/external-process-wait.md`
- `find agent-system/extensions/core/scripts -iname "*line-count*"`; read
  `generate-context-line-counts.sh`'s header
- `grep -rl "bounded-build-waiter.md's canonical idiom VERBATIM" agent-system --include="*.md" | grep "/agents/"`
- `find agent-system -iname "validate-bounded-waiter.sh"`; read its header/conjunction comment
- `grep -n "cycle_log.pid\|echo \$! >" agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`
- `grep -n "kill -0\|pid=\$!\|& pid" agent-system/extensions/core/context/patterns/external-process-wait.md`

References:
- `agent-system/extensions/core/context/patterns/bounded-build-waiter.md`
- `agent-system/extensions/core/context/patterns/external-process-wait.md`
- `agent-system/extensions/core/hooks/validate-bounded-waiter.sh`
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh`
- `agent-system/extensions/core/scripts/generate-context-line-counts.sh`
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`
- `specs/archive/538_bounded_block_edit_index_and_assert/.return-meta.json`
