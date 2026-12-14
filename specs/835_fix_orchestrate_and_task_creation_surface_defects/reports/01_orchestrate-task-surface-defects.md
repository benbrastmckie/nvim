# Research Report: Task #835

**Task**: 835 - Fix orchestrate and task-creation surface defects
**Started**: 2026-12-13T00:00:00Z
**Completed**: 2026-12-13T00:00:00Z
**Effort**: small (5 independently measured defects, each localized)
**Dependencies**: None declared
**Sources/Inputs**: Codebase read (source store under `agent-system/extensions/core/`), no web search needed (purely internal mechanics)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

All line numbers below were re-derived directly from the source store on 2026-12-13 and are
current as of this research pass (the dispatch itself warned they move).

## Executive Summary

- All five defects named in the task description are confirmed exactly as described, at the
  exact (re-derived) source lines given below. None required re-scoping.
- Defect 1 (bare `$1`/`$2+` in `skill-orchestrate/SKILL.md`) generalizes: the sweep this task's
  OWED item requires found three more skills with the identical bare-positional-token shape
  inside an executable or quoted-script block — `skill-spawn`, `skill-roadmap`, and
  `skill-zulip` — none independently measured as failing, but structurally the same hazard and
  worth a planning-time decision on scope (see Recommendations).
- Defect 4's fix has a natural, already-reserved slot: `git-commit-scoped.sh`'s own header
  records exit code 10 as deliberately unconsumed (a past, unrelated decision record), making it
  the natural new code for "genuine commit failure" distinct from exit 1's "benign no-op."
- Defect 5's fix generalizes to exactly three sites in one file (`test-lint-state-writer-boundary.sh`
  lines 137, 334, 360); the broader sweep across `scripts/tests/` found no other hit of the same
  *hazardous* shape (external, incrementally-writing producer piped into bare `grep -q` under
  `pipefail`) — every other `| grep -q` hit under a `pipefail` script reads from an
  already-materialized, small, fast-closing source (a static file, a bounded `git log -1`/`--stat`,
  a here-string, or a single-value `jq`/`awk` output) and is safe by scale, or is a false positive
  (`||` boolean chaining, not a pipe).
- **Territory collision, not yet acted on**: this task's own declared `file_scope`
  (`skills/skill-orchestrate/SKILL.md`, `scripts/orchestrate-cycle-postflight.sh`, plus three
  others) overlaps two files with concurrent sibling task 836
  (`skills/skill-orchestrate/SKILL.md`, `scripts/orchestrate-cycle-postflight.sh`), both
  scheduled this same `/orchestrate` cycle. See Risks & Mitigations.

## Context & Scope

Five small, independently measured defects in the core extension's orchestrate and
task-creation surfaces, reported after one `/orchestrate` run of three tasks in a consumer
repository. This research phase's job: confirm each defect at its current source location,
establish the precise mechanism (not just the symptom), and determine the minimal, well-grounded
fix direction for each — plus run the two explicitly-required sweeps (defect 1's "no other bare
positional token" check, defect 5's "sweep scripts/tests/ for the same shape"). No implementation
was performed; this is confirmation plus direction-setting for the plan phase.

This task's declared `file_scope` (from `specs/state.json`) is exactly the five files named in
the description:
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`
- `agent-system/extensions/core/commands/task.md`
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`
- `agent-system/extensions/core/scripts/git-commit-scoped.sh`
- `agent-system/extensions/core/scripts/tests/test-lint-state-writer-boundary.sh`

The sweep for defect 1 surfaced three *additional* candidate files outside this declared scope
(`skill-spawn/SKILL.md`, `skill-roadmap/SKILL.md`, `skill-zulip/SKILL.md`) — see Recommendations
for whether/how to fold them in.

## Findings

### Codebase Patterns

**Defect 1 — bare `$1`/`$2+` in `skill-orchestrate/SKILL.md`, confirmed.**
- Line 32: `` `focus_prompt` (free-form `$2+` text after the task number(s) on the `/orchestrate`
  command line `` — prose, inside the Setup section.
- Line 93: `timeout 540 bash -c 'while kill -0 "$1" 2>/dev/null; do sleep 10; done' _ "$pid"` —
  inside the Move 1 fenced bash block.

Mechanism: this skill is dispatched via the Skill tool with a constructed, named-field `args`
string (`commands/orchestrate.md:311`: `args: "task_numbers={task_numbers_json}
waves={waves_json} dependency_graph={dep_graph_json} session_id={batch_session_id}
focus_prompt={focus_prompt} ..."`), not the user's raw `/orchestrate` command line. The harness's
skill-body rendering substitutes literal `$1`/`$2`/`$N+`/`$ARGUMENTS`-shaped tokens against
*that* args string, textually, wherever they occur in the skill body — including inside a
single-quoted `bash -c '...'` literal, where the author intended `"$1"` to be `bash -c`'s own
internal positional parameter (the standard, otherwise-safe idiom for passing an untrusted value
into `bash -c` without string-interpolating it into the script text; this exact idiom is also
`context/patterns/bounded-build-waiter.md`'s own canonical form at its line 109, which is correct
*there* because a `.sh` script is never subject to this rendering — only a skill/command
markdown body is). The author of line 32's prose appears to have been thinking of
`commands/orchestrate.md`'s *own* `$1`/`$2+` convention (where `$1` genuinely is the user's
first CLI token) and carried that reasoning into `SKILL.md`'s different args-string context,
where it does not hold.

Line 93's rendered form (observed): `kill -0 "waves=[[228,229,230]] dependency_graph={...}"` —
proof that whatever the renderer's split, it is driven by the skill's own `args` field, not the
original `/orchestrate` CLI line, and that the nested single-quote does not protect the token.

**OWED sweep ("no other skill or command body in the core extension carries a bare positional
token inside an executable block")** — ran across every `skills/**/SKILL.md` and `commands/*.md`
for bare `$1`/`$2`/`"$1"`/`$2+`/`$@`/`$*` inside fenced ` ```bash ` blocks. Confirmed hits beyond
skill-orchestrate:
- `skills/skill-spawn/SKILL.md:38-39`: `task_number=$1` / `session_id="$2"` /
  `blocker_prompt="$3"` (comment: "May be empty"). Caller `commands/spawn.md:108` passes
  `args: "task_number={N} session_id={session_id} blocker_prompt={blocker_prompt}"` — a
  multi-field named string, structurally identical to skill-orchestrate's own caller shape.
  `commands/spawn.md`'s own Arguments section documents the blocker description as free text
  (`$2...` at the command level) — if `blocker_prompt` is multi-word, `$3` bare (not a `+`/`...`
  form) would plausibly truncate it to its first word, same class as defect 1, just unmeasured.
- `skills/skill-roadmap/SKILL.md:38`: `instruction="$1"`. Caller `commands/roadmap.md:51-52`
  passes `args: "{instruction}"` — a single free-form field, and `commands/roadmap.md`'s own
  Arguments section documents it as `` `$1...` - Optional free-form instruction (quoted if it
  contains spaces) ``, i.e. the command file itself knows this needs the `...`/`+` form; the
  downstream skill's bare `$1` drops that qualifier. A multi-word instruction plausibly loses
  everything after its first word.
- `skills/skill-zulip/SKILL.md:20-21`: `` url=$(echo "$ARGUMENTS" | awk '{print $1}') ``,
  `` output_path=$(echo "$ARGUMENTS" | awk 'NF>=2{print $2}') ``. Caller `commands/zulip.md:70`
  passes `args: $ARGUMENTS` (the whole raw CLI tail, unmodified) — so `$ARGUMENTS` itself is
  resolved correctly here (it is the one placeholder meant to carry the whole string). The
  residual risk is the `$1`/`$2` tokens living inside the *single-quoted awk script* text
  (`awk '{print $1}'`) — these are intended as **awk's own field variables**, evaluated by awk at
  shell-execution time, never meant for harness substitution. Given line 93's demonstrated
  disregard for shell quoting, the same disregard for awk-script quoting cannot be ruled out
  without a live rendering test; if it applies, this is a *worse* failure mode than truncation
  (a corrupted awk literal) rather than silent data loss. Not independently reproduced here.
- `skills/skill-refresh/SKILL.md:4,7` (not in original file_scope): `[[ "$*" == *"--dry-run"* ]]`
  / `[[ "$*" == *"--force"* ]]`. Caller `commands/refresh.md:308` passes
  `args: {flags from command}` — enum-shaped flags only, no free text, so even if `$*` were
  mis-rendered the blast radius is "a cleanup pass runs/skips unexpectedly," not data loss.
  Lower priority than the three above.
- `skills/skill-refresh/SKILL.md:673` is **not** a hit: it is prose describing a *detection*
  pattern (string-matching other processes' command lines at runtime via `ps -eo`), not an
  executable block the harness renders.

No other `skills/**/SKILL.md` or `commands/*.md` in the core extension carries a bare
digit-positional or `$*`/`$@` token inside a fenced bash block beyond the five files above.

**Defect 2 — unguarded `cycle_log` before `echo $! > "$cycle_log.pid"`, confirmed.**
`skill-orchestrate/SKILL.md:74` sets `cycle_log="specs/.orchestration/.cycle-plan-${session_id}.log"`;
line 91 is `"${task_numbers[@]}" >"$cycle_log" & echo $! > "$cycle_log.pid"`, with no guard
between. The two lines are currently inside one continuous fenced bash block (meant as one Bash
tool call, per the prose immediately below it: "One Bash tool call, `timeout` parameter
`600000`"), so within a single call this is safe today. The hazard is a lead/agent splitting the
block across two separate Bash tool calls (shell variables do not persist across calls) — the
second call would see `cycle_log` unset, and `"$cycle_log.pid"` would resolve to literal `.pid`,
written at the repository root. This matches the OBSERVED (not reproduced) 7-byte untracked
`.pid` file at a consumer repository's root with no tracked writer. Fix direction: a loud,
fail-fast guard (`: "${cycle_log:?cycle_log must be set — rerun from the cycle_log= line above}"`)
immediately before line 91's redirect, so a split-block execution fails immediately and visibly
rather than silently writing to the wrong path.

**Defect 3 — `commands/task.md:188` regex cannot match a leading `/`, confirmed.**
`grep -oE '`[^`]*/[^`]*`|[A-Za-z0-9_.-]+(/[A-Za-z0-9_.-]+)+'` — the unbacktick-quoted alternative
requires its first character class (`[A-Za-z0-9_.-]`) to match before any `/`, so an absolute
path like `/home/.../SapienceLogos.typ` matches starting one character late, yielding
`home/.../SapienceLogos.typ` (leading slash dropped). The extracted candidate is then tested with
`[[ -e "$cand" ]]` against the repo root — `home/...` never exists there even though
`/home/.../SapienceLogos.typ` does, so the audit-only `file_scope` derivation silently drops a
real, existing, absolute path named in the description. Fix direction: make the leading slash of
the second alternative optional — `/?[A-Za-z0-9_.-]+(/[A-Za-z0-9_.-]+)+` — so the match starts at
the slash itself when present, and the backtick-quoted alternative is untouched (backtick-quoted
absolute paths already worked, since that branch is `` `[^`]*/[^`]*` `` with no restriction on
the first character).

**Defect 4 — indistinguishable "nothing to commit" vs. "commit failed," confirmed, with a
reserved exit code already available.**
`git-commit-scoped.sh` already computes the distinction internally: `commit_benign_noop`
(set at line ~1517-1524) is `true` only when `commit_output` matches one of git's own three
fixed "nothing to commit" literals, and `false` for every other nonzero `commit_exit` (most
commonly a pre-commit hook refusal). The stderr text already differs correctly: line 1576 prints
the mild `"NOTE: Nothing to commit or git commit failed (non-blocking)"` for the benign case,
while the non-benign `else` branch (just above) prints a loud, named `"ERROR: ...this is
BLOCKING..."` diagnostic with the captured `commit_output`. **But the exit code does not carry
this distinction** — both paths fall through unconditionally to `exit "$commit_exit"` at line
1634, and `commit_exit` (the raw `git commit` exit status) is `1` in both the benign and most
non-benign cases alike. `orchestrate-cycle-postflight.sh`'s caller-side `case "$commit_rc" in ...
1) echo "...WARNING: commit failed for task ${task_number} (non-blocking)..." ;; ...` (line 2672)
therefore prints the scary WARNING for *every* exit-1 return, including the fully-benign case
where every phase was already committed and nothing remained to stage — exactly the MEASURED
symptom (printed for all three already-fully-committed tasks in the originating run).

Confirmed via the script's own header comment (line 425): *"no new gate is introduced, and no
new exit code is consumed — exit code 10 remains unconsumed"* — a past, unrelated decision
record that nonetheless leaves exit code 10 free today (codes 1-9 are all allocated: 1 benign
no-op/generic failure today, 2 usage/V3/contended-path refusal, 3 V5 refusal, 4 V6 all-dropped, 5
V8 integrity mismatch, 6 V9 out-of-repo drop, 7 V10 out-of-scope drop, 8 V13 all-ignored, 9 V13
partial-ignore). Fix direction: reserve exit 1 exclusively for `commit_benign_noop=true`; give
the non-benign fall-through path (today's `else` branch at line ~1578, which already prints the
loud ERROR) a new dedicated exit code (10) instead of falling through to `exit "$commit_exit"`.
Then `orchestrate-cycle-postflight.sh`'s case statement: keep `1)` as fully silent (no warning —
this is the clean case this defect exists to fix), and add a new `10)` branch carrying today's
WARNING text (now accurate, since it only fires on a genuine failure). `git-commit-scoped.sh`'s
own header-comment exit-code table needs a one-line addition documenting code 10's new meaning
(superseding the "remains unconsumed" note at line 425, which itself does not use any forbidden
record-versioning phrasing — it is describing the script's own current design, not a draft
history).

**Defect 5 — `grep -q` under `pipefail` races SIGPIPE against an external writer, confirmed at
exactly three sites, no other hazardous occurrence found in `scripts/tests/`.**
`test-lint-state-writer-boundary.sh:17` sets `set -uo pipefail`. Three sites pipe a live,
incrementally-writing external process directly into `grep -q`:
- Line 137: `bash "$LINT_SCRIPT" --verbose "$RELOCATE_DIR" 2>&1 | grep -q "\[EXEMPT\]"`
- Line 334: `bash "$LINT_SCRIPT" --verbose "$PY_RO_NOMODE_DIR" 2>&1 | grep -q "read-only open()"`
- Line 360: `bash "$LINT_SCRIPT" --verbose "$PY_RO_RMODE_DIR" 2>&1 | grep -q "read-only open()"`

Mechanism (matches the MEASURED description exactly): `grep -q` closes its read end at the
*first* match. If `$LINT_SCRIPT --verbose` is still writing more output afterward, its next write
raises `SIGPIPE` and it exits with the corresponding signal-exit code (141) — nonzero. Under
bash's `pipefail`, the pipeline's reported status is "the last command to exit non-zero" among
the pipeline's stages; with exactly one non-zero exit (the writer, at 141) and `grep -q` itself
exiting 0 (it found its match), the pipeline as a whole reports **141**, not 0 — so
`if pipeline; then` evaluates false even though the intended condition (the string was present)
was true. This is a genuine race (not deterministic), which is why the dispatch's own load test
saw 1-in-3 at one load level and 27-in-27 clean at others: it depends on whether the verbose
lint's remaining output after the matching line is still in flight when `grep -q` closes.

Fix direction (same for all three): capture the sub-process's output into a variable first, then
`grep -q` against the captured string (a pure in-memory operation, no pipe, no SIGPIPE
possibility) — e.g. `out=$(bash "$LINT_SCRIPT" --verbose "$RELOCATE_DIR" 2>&1); if grep -q
"\[EXEMPT\]" <<< "$out"; then`.

Broader sweep (every `pipefail`-bearing file under `scripts/tests/`, every `| grep -q` with a
non-`echo`/`printf` left side — the shape that can plausibly carry a live, slow, multi-line
external producer): no further *hazardous* occurrence. Every other hit reads from an
already-small, already-fast, or already-materialized source and is safe by scale, or is a false
positive from my own sweep's regex matching `||` (boolean OR of two independent direct-file
`grep -q`s, not a pipe at all):
- Safe (bounded/static-file/fast-completing producer): `test-askuserquestion-rehome.sh` (215,
  277, 307 — `head -10`/`awk` over a static doc file), `test-full-sweep-cadence.sh` (177 —
  single-word `jq -s` output), `test-lint-postflight-boundary.sh` (227, 240 — `grep -A20`/`-A8`
  bounded extracts from a static markdown file), `test-orchestrate-context-growth.sh` (313 —
  scoped `git status --porcelain`), `test-lint-dead-command-recommendations.sh` (384, 543, 567,
  573 — first stage reads an already-captured output file, not a live process),
  `test-measure-gate-costs.sh` (234, 245 — static CSV file), `test-roadmap-generation.sh` (824 —
  bounded `sed -n` range), `test-lint-agent-contracts-heartbeat.sh` (202 — bounded `sed -n`
  range), `test-orchestrate-build-dispatch.sh` (298 — bounded `grep -A4` on a static dispatch
  file), `test-stall-reprompt-wiring.sh` (147 — a shell function wrapping a static-file `awk`),
  `test-verify-deploy-context-budget.sh` (346 — scoped `git status --porcelain`),
  `test-orchestrate-cycle-postflight.sh` (multiple sites, all `git log -1`/`--stat`/`for-each-ref`/
  `show --name-only` against a small synthetic fixture repo — single-commit or short-ref-list
  scale), `test-orchestrate-build-aux-dispatch.sh:288` (first stage reads a static subject file).
- Already self-aware and handled: `test-run-all-selection.sh:75` documents the hazard in a
  comment and avoids the shape; `test-phase-heading-patterns.sh:336` deliberately *reproduces*
  the known race inside an isolated subshell for regression-demonstration purposes (not a live
  assertion hazard); `test-resume-scan-nonconformance.sh` carries a dedicated repo-wide guard
  against the bare `nonconforming_phase_headings | grep -q` shape specifically (its own
  `has_nonconforming_phase_headings` helper exists precisely to avoid it) — worth noting as an
  **observation, not an action item for this task**: that guard's regex
  (`nonconforming_phase_headings[[:space:]]*\|[[:space:]]*grep -q`) requires the function name to
  be followed immediately by the pipe with no argument in between, so it would not actually catch
  a real invocation like `nonconforming_phase_headings "$file" | grep -q .` (every real call site
  takes a filename argument) — a pre-existing narrow spot in an unrelated, already-shipped guard,
  out of this task's scope.
- False positives from my own sweep regex (no pipe at all, just `||` chaining two independent
  direct-file `grep -q` calls): `test-orchestrate-cycle-plan.sh:256`,
  `test-orchestrate-build-aux-dispatch.sh:189`, `test-validate-return-meta.sh:256`.

### External Resources

Not applicable — all five defects are internal mechanics of this repository's own skill-rendering
and script conventions; no external documentation informs the fix.

### Generated/Derived Companion Surfaces

None identified. `git-staging-scope.md` *points to* `git-commit-scoped.sh`'s own header as the
authoritative exit-code table (not a generated mirror of it), so a defect-4 fix only needs a
hand-edit to that one header comment, not a regeneration step. `commands/task.md` and
`skill-orchestrate/SKILL.md` are hand-authored skill/command bodies with no generator.
`TODO.md`/`state.json` are unaffected by any of these five fixes.

## Recommendations

- Fix defects 1-5 exactly as scoped in the task description, using the mechanisms and exact fix
  directions established above for each (bare-token removal/named-variable passing for 1; a
  fail-fast guard for 2; an optional leading-slash in the regex for 3; a new exit code 10 plus a
  caller-side case-statement split for 4; capture-then-match for 5's three sites).
- **Scope decision needed in planning**: whether to fold the three additional defect-1 sweep
  hits (`skill-spawn`, `skill-roadmap`, `skill-zulip`) into this task's `file_scope` and fix them
  alongside, or spawn a follow-up task. They are the same defect *class* as defect 1 and were
  found by the OWED check this task's own description required, but they are unmeasured (no
  observed failure, only a structural match) and outside the task's originally declared
  `file_scope`. Given the OWED text explicitly asks for "a check that no other skill or command
  body... carries a bare positional token," and the check surfaced concrete, plausible hits with
  clear remedies, the lower-risk choice is to fix all three alongside defect 1 in the same
  commit/phase (small, mechanical, same root cause) rather than deferring — but this is a
  judgment call for planning, not dictated by the research.
- For defect 4's fix, update `git-commit-scoped.sh`'s own header note at line 425 (which
  currently states code 10 is unconsumed) to instead document code 10's new meaning, rather than
  leaving a stale "unconsumed" claim beside a newly-consumed code.
- No fix needed for the `test-resume-scan-nonconformance.sh` regex gap noted above; it is a
  pre-existing, narrow spot in an unrelated guard, outside this task's scope. Worth a one-line
  mention to the task owner but not an OWED item here.

## Decisions

- Treated `skill-refresh/SKILL.md:673` as prose (a detection-pattern description), not an
  executable hazard — it is never itself rendered as a skill-body command.
- Treated the three `||`-chained direct-file `grep -q` sweep hits as false positives of my own
  search regex, not pipeline hazards — confirmed by reading each site directly (no `|` pipe
  character present; `||` is bash's boolean OR).
- Did not attempt to reproduce the exact character-level algorithm the harness uses to split a
  skill's `args` string into `$1`/`$2`/`$N+` — the task's own dispatch already supplies a
  sufficient MEASURED example (the rendered Move 1 block) to confirm the defect and its general
  class; reverse-engineering the renderer further would not change the fix direction for any of
  the five defects or the three sweep candidates.

## Risks & Mitigations

- **Territory collision with concurrent sibling task 836** (scheduled this same `/orchestrate`
  cycle, per the dispatch's own Territory block): both this task's declared `file_scope` and
  task 836's declared `file_scope` include `skills/skill-orchestrate/SKILL.md` AND
  `scripts/orchestrate-cycle-postflight.sh`. Mitigation: re-read both files immediately before
  editing or committing (per the dispatch's concurrency note); stage and commit only this task's
  own hunks; if a plan is written before 836's own research/plan lands, flag the overlap
  explicitly so the two tasks' edits to the same two files are sequenced (a dependency edge),
  not run in true parallel against the same lines.
- **Defect 4's fix changes an externally-observable exit code.** Any other caller of
  `git-commit-scoped.sh` that currently treats "any nonzero" as uniformly benign-or-not would
  need to be checked for whether it special-cases exit 1 in a way that would now also need to
  recognize 10. A grep for other callers is cheap and should be part of the plan/implementation
  phase's verification, not assumed safe from research alone.
- **Defect 1's sweep hits are unmeasured.** `skill-spawn`/`skill-roadmap`/`skill-zulip`'s exact
  rendered behavior was not independently reproduced here (no live harness rendering test was
  run) — the risk assessment rests on structural analogy to the skill-orchestrate MEASURED case
  plus each caller's own `args:` construction, not a second direct reproduction. Recommend the
  plan/implementation phase either reproduces one of them live before fixing, or treats the fix
  as low-risk/no-regression (removing a bare positional token in favor of a named-variable/env
  mechanism cannot make a currently-working case worse).

## Context Extension Recommendations

None — this is a meta task fixing narrowly-scoped internal defects in already-documented
mechanisms (`bounded-build-waiter.md`, `git-staging-scope.md`'s exit-code pointer); no new
undocumented topic surfaced that would warrant a new or updated context file beyond the
in-script header-comment update already called out under defect 4.

## Appendix

- Searches: direct `grep -n`/`sed -n` reads of `skills/skill-orchestrate/SKILL.md`,
  `commands/task.md`, `scripts/orchestrate-cycle-postflight.sh`, `scripts/git-commit-scoped.sh`,
  `scripts/tests/test-lint-state-writer-boundary.sh`; a fenced-bash-block-scoped sweep of every
  `skills/**/SKILL.md` and `commands/*.md` in the core extension for bare `$1`/`$2`/`$N+`/`$*`/`$@`
  tokens; a repository-wide sweep of every `pipefail`-bearing file under `scripts/tests/` for a
  non-`echo`/`printf`-sourced `| grep -q` pipeline.
- `git-commit-scoped.sh`'s own in-file exit-code table (header comment, lines ~53-425) was read
  in full to confirm the allocation of codes 1-9 and the unconsumed status of code 10.
- `context/patterns/bounded-build-waiter.md` line 109 was read to confirm the canonical
  `bash -c '... "$1" ...' _ "$pid"` idiom is correct *in a `.sh` script*, and that
  `skill-orchestrate/SKILL.md` inlines the same idiom directly in a rendered markdown body, which
  is the actual source of the hazard (not the idiom itself).
- `specs/state.json`'s `project_number==835` entry was read to confirm this task's declared
  `file_scope` matches exactly the five files named in the description.
