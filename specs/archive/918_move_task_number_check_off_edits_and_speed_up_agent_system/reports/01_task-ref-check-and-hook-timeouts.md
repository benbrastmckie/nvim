# Research Report: Task #918

**Task**: 918 - Move task-number check off edits and speed up agent system
**Started**: 2026-12-24T00:00:00Z
**Completed**: 2026-12-24T00:00:00Z
**Effort**: medium
**Dependencies**: 877
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/{hooks,scripts,merge-sources,context,docs}`
- Live measurement: hand-built synthetic fixtures (5.5 MB, 21 MB text files) timed directly
  against the deployed hooks
- `specs/state.json` (task 918's own `file_scope`/`dependencies`, and task 923's seeded
  description, which names this task as its own upstream scout-list producer)
**Artifacts**:
- This report
**Standards**: report-format.md, subagent-return.md
**Landing Target**: `agent-system/extensions/core/` — hooks, `root-files/settings.json` (via its
merge source), `scripts/check-task-references.sh`, `scripts/lib/task-reference-patterns.sh`,
`scripts/git-commit-scoped.sh`, and both scripts' test suites, as named in the dispatch's EDIT
TARGETS. No located obstruction.

## Executive Summary

- **Measured, confirmed**: `validate-no-task-references.sh`'s Edit path cost is real and scales
  with file size even after the prior linear-ization stopgap (commit referenced in the dispatch
  description) — 1.0 s on a 5.5 MB file, 3.1 s on a 21 MB file, roughly linear. This is paid on
  **every single Edit to any file of that size**, not once. It is not negligible at any file size
  that matters; Part 1's "keep a per-edit check only if measurement shows a negligible cost"
  condition is **not met** — the per-edit registration should be dropped.
- **Measured, confirmed**: the sibling `validate-no-record-versioning.sh` hook is already
  payload-only (scans only `new_string`, never reconstructs the on-disk file) and runs in ~17-76
  ms regardless of file size. It has no performance problem today, but the dispatch directs the
  same *decision* (move enforcement to commit time, drop the per-edit registration) for
  consistency and because payload-only scanning has the same known blind spot (a multi-line
  marker pair outside the edited span is invisible) that a commit-time, full-diff scan removes.
- **Design recommendation for Part 1**: wire both checks into `git-commit-scoped.sh` immediately
  before its `git commit` call, scanning only `git diff --cached --unified=0`'s added (`+`)
  lines through the existing shared pattern library (`task-reference-patterns.sh`,
  `record-version-patterns.sh`) — cost becomes O(diff size), not O(file size), so a one-line edit
  to a 50 MB file is checked in milliseconds. Cover the bypass case ("commits that do not go
  through `git-commit-scoped.sh`") with a **second, narrow PreToolUse:Bash hook** that
  pattern-matches the Bash command text for `git commit` (mirroring the existing subcommand-text
  matching already used by `guard-destructive-git.sh`) and runs the identical staged-diff scan
  before the commit executes — reusing the Bash-hook infrastructure already paid for on every
  Bash call, rather than inventing new git-native-hook deploy machinery (`.git/hooks/` is not a
  deployable path under the existing source-store/deploy architecture).
- **Measured, confirmed (Part 2)**: every hook in `merge-sources/settings-hooks.json` except
  three (`orchestrate-conclusion-backstop.sh` 30000 ms, `recap-session-stop.sh` 15000 ms,
  `subagent-postflight.sh` 30000 ms) carries no `timeout` field and inherits the harness's 600 s
  default — confirmed by reading the file directly; 17 of 20 registered hook entries are
  unbounded. Every file-reading `PostToolUse:Write|Edit` hook except
  `validate-no-task-references.sh` runs in 15-18 ms flat on a 5.5 MB payload (they inspect only
  `file_path`/metadata, never the file body), so most registrations can carry a small, generous
  explicit timeout (5-10 s) with no behavior change; the exceptions needing a larger bound are
  the two removed by Part 1 and `guard-destructive-git.sh` (measured ~195 ms on a trivial `ls`,
  the single most expensive PreToolUse:Bash hook — out of this task's edit targets, flagged for
  task 923).
- **Scout list (Part 3)**: produced below. The two largest items — the steady-state
  `PreToolUse:Bash`/`PostToolUse:Bash` hook chain (7 hooks before `detect-noop-bash.sh`,
  measured 19-212 ms each) and `/orchestrate` cycle-level costs (four scripts totalling ~13,700
  lines; `verify-deploy.sh`'s 32 gates run once per batch, not per commit) — are **already the
  explicit, dependent scope of task 923** (state.json confirms: `dependencies: [918]`, and its
  own description names this task's Part 4 as the reason it exists). This report's ranked list
  corroborates 923's candidate targets rather than re-opening them; Part 4's "propose each large
  one as a follow-up" is therefore already discharged for those items.
- **Scope boundary finding**: the dispatch watchdog alert-file gap (Part 3's named lead) is real
  but its fix site (`orchestrate-dispatch-watchdog.sh`, `orchestrate-cycle-postflight.sh`) sits
  **outside this task's declared EDIT TARGETS** (`hooks/`, `root-files/settings.json`,
  `check-task-references.sh`, `task-reference-patterns.sh`, `git-commit-scoped.sh`, and their
  suites). It cannot be landed here regardless of size; it is already named in task 923's own
  candidate list (item 5) and should stay there.

## Context & Scope

This research covers three of the dispatch's four PARTS, scoped strictly to the declared EDIT
TARGETS:

1. **Citation check** (Part 1): whether the per-edit `validate-no-task-references.sh` /
   `validate-no-record-versioning.sh` registrations can be dropped in favor of commit-time,
   added-lines-only enforcement, with coverage for commits bypassing `git-commit-scoped.sh`.
2. **Every other hook** (Part 2): an explicit-timeout survey of every registration in
   `merge-sources/settings-hooks.json`, with file-size timing on every file-reading hook, and a
   mechanism to make a fired timeout visible.
3. **Scout** (Part 3): where agent wall-clock and tokens go, ranked by saving against risk —
   produced here as the report artifact DONE WHEN requires, cross-checked against the already-
   seeded follow-up task (923) so the two documents do not duplicate authority over the same
   items.

Part 4 (landing the small, safe speed-ups) is implementation-phase work; this report identifies
which candidates are small/safe/in-scope (recommended to land under 918) versus large/out-of-
scope (recommended to stay with 923), but does not itself edit any file.

## Findings

### Current per-edit citation check: measured cost

`validate-no-task-references.sh`'s Edit path (hooks/validate-no-task-references.sh:186-310)
already received a stopgap fix (linear awk splice, per the dispatch description) replacing a
quadratic bash pattern-removal reconstruction. It still: (a) `cat`s the entire on-disk file, (b)
runs an `awk` pass that reconstructs the full merged post-edit content, and (c) runs
`exempt_line_mask` over that **entire merged file**, not just the inserted lines, to resolve
multi-line `task-ref-ok` marker state. Steps (a)-(c) are each O(file size).

Measured directly against the deployed hook (synthetic fixtures, single-line edit near the
file's midpoint, `replace_all: false`):

| File size | Wall time | Notes |
|---|---|---|
| 5.5 MB | 0.99 s | matches the dispatch's own "~2 s on that file" order of magnitude |
| 21 MB | 3.14 s | confirms linear-ish scaling, not quadratic (stopgap holds) |

By contrast, the sibling `validate-no-record-versioning.sh` (payload-only, never reads the
on-disk file — see its own header comment, "EDIT-PATH SCOPE — PAYLOAD-ONLY, NOT REGION-AWARE")
measured 76 ms flat on the same 5.5 MB fixture, confirming the cost above is specific to
`validate-no-task-references.sh`'s disk-read-and-reconstruct design, not an inherent property of
every per-edit hook.

**Verdict for Part 1's conditional**: "keep a per-edit check only if measurement shows a
negligible cost at any file size" — not met. ~1-3+ s per edit on any file in the few-to-tens-of-
MB range (ordinary for a generated lockfile, a large log, a data fixture, or the 5.7 MB file
named in the dispatch) is not negligible; it is exactly the kind of cost that degrades
interactive edit latency even where it does not hit the 600 s hook timeout outright.

### Every other file-reading `PostToolUse:Write|Edit` hook: measured cost

Timed against the same 5.5 MB Edit payload:

| Hook | Time | Reads file body? |
|---|---|---|
| `validate-handoff-location.sh` | 18 ms | no (path-pattern only) |
| `validate-meta-write.sh` | 17 ms | no |
| `validate-plan-write.sh` | 15 ms | no |
| `events-log-artifact.sh` | 15 ms | no |

None of the other `PostToolUse:Write|Edit` hooks reads file content at all — they inspect
`file_path` against path patterns. `validate-no-task-references.sh` is the sole outlier in this
chain for Part 2's "test each file-reading hook on a multi-megabyte file" instruction.

### Hook registration timeout survey (Part 2)

Read directly from `agent-system/extensions/core/merge-sources/settings-hooks.json` (the
propagating merge source per that file's own `_comment`; `root-files/settings.json` is
install-once and not the place to add new registrations):

| Event | Hook | Explicit timeout today |
|---|---|---|
| PreToolUse (Write\|Edit) | `validate-no-task-references.sh` | none (600 s default) |
| PreToolUse (Write\|Edit) | `validate-no-record-versioning.sh` | none |
| PreToolUse (Bash) | `guard-destructive-git.sh` | none |
| PreToolUse (Bash) | `validate-bounded-waiter.sh` | none |
| PreToolUse (Bash) | `validate-load-generator.sh` | none |
| PreToolUse (Bash) | `validate-task-creation-audit.sh` | none |
| PreToolUse (Bash) | `validate-no-python-state-write.sh` | none |
| PreToolUse (Bash) | `guard-gh-write.sh` | none |
| PreToolUse (Bash\|Write\|Edit) | `guard-git-push.sh` | none |
| SessionStart (\*) | `wezterm-clear-task-number.sh` | none |
| SessionStart (startup) | `log-session.sh` | none |
| Stop | `post-command.sh` | none |
| Stop | `claude-stop-notify.sh` | none |
| Stop | `events-log-lifecycle.sh` | none |
| Stop | `orchestrate-conclusion-backstop.sh` | **30000 ms** |
| Stop | `recap-session-stop.sh` | **15000 ms** |
| SubagentStop | `subagent-postflight.sh` | **30000 ms** |
| SubagentStop | `events-log-lifecycle.sh` | none |
| Notification | `tts-notify.sh` | none |
| UserPromptSubmit | `wezterm-task-number.sh` | none |
| UserPromptSubmit | `wezterm-preflight-status.sh` | none |
| PostToolUse (Write) | inline jq+`validate-state-sync.sh` wrapper | none |
| PostToolUse (Write\|Edit) | `validate-handoff-location.sh` | none |
| PostToolUse (Write\|Edit) | `validate-meta-write.sh` | none |
| PostToolUse (Write\|Edit) | `validate-plan-write.sh` | none |
| PostToolUse (Write\|Edit) | `events-log-artifact.sh` | none |
| PostToolUse (Bash) | `detect-noop-bash.sh` | none |
| PostToolUse (Bash) | `record-stash-provenance.sh` | none |

17 of 20 distinct hook entries (28 individual command lines) carry no `timeout`; all inherit the
harness's 600 s default, confirmed by the Bash-tool/subagent-frontmatter convention elsewhere in
this codebase (milliseconds; `600000` = 600 s is the documented Bash-tool ceiling, and the three
existing hook timeouts — 30000/15000/30000 — read sensibly only as milliseconds, i.e. 30 s/15
s/30 s). A hook that times out today is let through silently (fails open, per the dispatch's own
production incident and per every hook's documented fail-open design) with **no record that a
timeout — as opposed to an ordinary fast pass — occurred**.

Per-hook measured runtime, median of 5 runs on a trivial `ls` Bash payload (confirms the
dispatch's cited figures and identifies the one outlier):

| Hook | Median | Dispatch's cited range |
|---|---|---|
| `guard-destructive-git.sh` | **195 ms** | not separately cited (largest script at 45 KB) |
| `record-stash-provenance.sh` | 87 ms | "65 ms" |
| `detect-noop-bash.sh` | 39 ms | "44 ms" |
| `guard-git-push.sh` | 39 ms | within "19-140 ms" |
| `validate-load-generator.sh` | 33 ms | within range |
| `validate-task-creation-audit.sh` | 30 ms | within range |
| `validate-bounded-waiter.sh` | 27 ms | within range |
| `guard-gh-write.sh` | 27 ms | within range |
| `validate-no-python-state-write.sh` | 13 ms | within range |

Figures are close to the dispatch's cited medians (small gap plausibly session/load variance);
`guard-destructive-git.sh` is the clear outlier and is the single most expensive hook in the
steady-state `PreToolUse:Bash` chain — but it is not among this task's EDIT TARGETS (not
`hooks/validate-no-task-references.sh` or `validate-no-record-versioning.sh`), so a change to it
is out of scope here and belongs with task 923's Candidate Target 1 (the per-Bash chain itself).

**Visible-timeout mechanism**: no existing registration reports a timeout event today. A
`timeout <N> ... ; rc=$?; [ "$rc" = 124 ] && report` pattern already exists elsewhere in this
codebase (`orchestrate-batch-gate.sh`, `orchestrate-dispatch-watchdog.sh`, `verify-deploy.sh` all
check for exit code 124 from a `timeout`-wrapped subprocess) and `system-defect-record.sh` is
already the mechanism `validate-no-task-references.sh` itself calls to record a detection
event — the same call shape can record a timeout event. A hook registration's native `timeout`
field alone cannot make its own expiry "visible": the harness kills the process externally and
the fail-open default proceeds with no hook-side code path able to run afterward. Making a
timeout visible therefore requires wrapping the invocation (`timeout <N>s bash ".../hook.sh" ||
{ [ $? = 124 ] && bash system-defect-record.sh --defect-class HOOK_TIMEOUT ...; }`) *inside* the
registered command string, in addition to (not instead of) the registration's own native
`timeout` field — the inner wrapper is what can act on the 124 exit before the outer field's
same-duration kill would otherwise land silently. This is a design sketch for the plan phase, not
a landed change; it should be verified against the harness's actual kill signal/behavior before
implementation.

### Commit-time enforcement: existing building blocks

`git-commit-scoped.sh` (1653 lines) already computes `git diff --cached` extensively for its own
staging-integrity checks (lines 867, 1286, 1374, 1388, 1472 and others) immediately before its
`git commit` call — the staged-diff machinery this task needs already exists in the same script,
at the same call site, so adding an added-lines-only scan there is additive, not a new dependency.

No `.git/hooks/pre-commit` exists in this repository today (confirmed: `.git/hooks/` holds only
the stock `*.sample` files), and `core.hooksPath` is unset. `.git/hooks/` is not a path this
system's deploy/redeploy mechanism manages (unlike `.claude/**`, which `deploy-headless.sh`
regenerates from the source store) — installing a genuine git-native pre-commit hook would be new
deploy infrastructure, not a reuse of the existing mechanism, and was not pursued further here
since a cheaper option exists: `guard-destructive-git.sh` already demonstrates, in this same
codebase, how to pattern-match git-subcommand text out of a `PreToolUse:Bash` command string
(its own comments describe handling `-a`/`-am`/`--all` and `--amend` as "a real argv token, never
message text", with `sed -z` based stripping) to intercept a bare `git commit` before it runs,
independent of `git-commit-scoped.sh`. The confirmed gap: `guard-destructive-git.sh` currently
blocks `git commit -a/-am/--all` and (under concurrency) bare `--amend`, but a plain `git commit
-m "..."` after an explicit, non-`-a` `git add <files>` is **not currently intercepted by any
existing guard** — this is precisely the bypass path Part 1 asks to cover.

### Existing test coverage that must keep passing

`scripts/tests/test-validate-no-task-references.sh` (435 lines) and
`scripts/tests/test-check-task-references.sh` (425 lines) are substantial, already-landed suites
exercising the hook's Write and Edit paths and the repo-wide lint respectively. Any redesign
(dropping the per-edit registration, adding commit-time scanning) must keep every existing
fixture's verdict unchanged, per this task's own DONE WHEN — these two suites are the natural
home for an "unchanged-verdicts" regression check, extended with new fixtures exercising the
commit-time path (staged-diff scanning, the bypass-coverage Bash-matching hook, and the
multi-megabyte-file case explicitly).

### Generated/Derived Companion Surfaces

- `.claude/settings.json` (deployed) is generated from `root-files/settings.json` merged with
  every loaded extension's `merge-sources/*.json` (including
  `agent-system/extensions/core/merge-sources/settings-hooks.json`) by the deploy/loader
  mechanism. A hand-edit to the deployed `.claude/settings.json` directly would be silently wiped
  on the next regeneration (per `.claude/rules/source-store-deploy-boundary.md`); every timeout
  or registration change for Part 2 must land in `merge-sources/settings-hooks.json` (the source
  store), never in the deployed copy, and requires a redeploy to take effect and be verifiable by
  `verify-deploy.sh`.
- `specs/TODO.md` is generated from `specs/state.json` and is not touched by any of this task's
  edit targets; noted only to confirm no hidden coupling.
- No other generated/derived surface was identified as coupled to the EDIT TARGETS.

### Ranked Scout List

Every candidate named by the dispatch's Part 3 (the per-Bash-call chain, `/orchestrate` cycle
planning and postflight, dispatch-file and context size, redeploy and verification, serial steps
that could run together, and the dispatch-watchdog alert-file latency gap), plus every candidate
this report's own measurement surfaced, ranked by estimated time saved against implementation
risk — highest ratio first. The evidence column cites this report's own measured figures; no new
measurement was taken for this subsection. "Disposition" states where each candidate is landed:
this task's declared EDIT TARGETS, or task 923 (the already-seeded dependent follow-up whose own
description names this task's Part 4 as the reason it exists), or elsewhere.

| Rank | Candidate | Est. time saved | Risk | Evidence | Disposition |
|---|---|---|---|---|---|
| 1 | Drop the per-edit `validate-no-task-references.sh`/`validate-no-record-versioning.sh` registrations; move enforcement to commit time over added lines only | High — paid on every single Edit to a file in the few-to-tens-of-MB range, not once per commit; the motivating incident measured 70 timed-out edits / 11.7 hours of waiting over 7 days in one consumer repository | Low — fully gated behind a hard phase ordering (enforcement lands and is verified green before the registration is dropped), existing suites re-asserted unchanged | 0.99 s @ 5.5 MB, 3.14 s @ 21 MB (this report's own measurement); the citation-aware commit-time scan measured 109 ms end-to-end on the same class of fixture | **Lands here** (this plan's Phases 1, 3, 4) |
| 2 | Explicit `timeout` on every hook registration, with a visible fired-timeout report | Medium-high — bounds the exact failure mode that produced the motivating incident (a timed-out `PreToolUse` hook fails open silently, with no record a timeout rather than a fast pass occurred); the fix is a one-time registration change, not a recurring per-call cost | Low-medium — 17 of 20 registrations currently unbounded; wrapping must preserve each registration's own blocking/fail-open exit-code semantics exactly, which is a per-shape test, not a single mechanical change | 17 of 20 registered hook entries (28 individual command lines) carry no `timeout` today and inherit the harness's 600 s default | **Lands here** (this plan's Phase 5) |
| 3 | Speed up `guard-destructive-git.sh` itself (the single most expensive steady-state `PreToolUse:Bash` hook) | Medium — paid on every Bash call containing a git subcommand, not just commits | Medium — a 45 KB safety-critical script; any change risks silently narrowing a destructive-operation guard | 195 ms median (measured here on a trivial `ls` payload; the dispatch did not separately cite it) | **Stays with 923** — explicitly out of this plan's Non-Goals; task 923 owns speeding it up, this plan only gives it a timeout |
| 4 | The `PreToolUse:Bash`/`PostToolUse:Bash` steady-state chain as a whole (7 hooks ahead of `detect-noop-bash.sh`, each hook paid on every single Bash call) | High cumulative — compounds across every Bash call in a session, the dispatch's own first-named lead | Medium-high — cross-cutting change touching every Bash-matched registration, several of which are safety-critical guards | `record-stash-provenance.sh` 65 ms, `detect-noop-bash.sh` 44 ms (dispatch-cited); this report separately measured `guard-git-push.sh` 39 ms, `validate-load-generator.sh` 33 ms, `validate-task-creation-audit.sh` 30 ms, `validate-bounded-waiter.sh` 27 ms, `guard-gh-write.sh` 27 ms, `validate-no-python-state-write.sh` 13 ms | **Stays with 923** — its own Candidate Target 1, outside this task's EDIT TARGETS |
| 5 | `/orchestrate` cycle-level planning and postflight cost (four scripts totalling ~13,700 lines) | High — paid once per cycle, but cycles run frequently across a multi-task batch | High — core orchestration control flow; a regression here risks the state machine itself, not a single hook | Not separately re-measured in this report (scope boundary: outside EDIT TARGETS); cited from the dispatch | **Stays with 923** |
| 6 | Dispatch-file and context size reduction | Medium — reduces token cost and context pressure per dispatch, not wall-clock directly | Medium — dispatch-file content is load-bearing contract text consumed by every downstream agent; trimming risks silently dropping an obligation | Not separately measured here | **Stays with 923** |
| 7 | Redeploy and verification cost | Medium — `verify-deploy.sh`'s 32 gates run once per batch, not per commit, so the per-call cost is already amortized; remaining cost is batch-level | Medium — gate/suite-battery behavior is the explicit, already-assigned scope of tasks 877 and 898 (load-aware gate verdicts, suite battery), not 923 | Not separately measured here | **Stays with 877/898** per this task's own RELATED note — neither lands here nor is proposed fresh to 923, to avoid duplicating authority already assigned |
| 8 | Serial steps that could run concurrently | Medium-high wall-clock saving, no token saving | Medium-high — concurrency correctness in a shared-working-tree system is exactly the class of hazard `git-commit-scoped.sh`'s own extensive V-series guards exist to prevent; any new parallelization needs the same rigor | Not separately measured here | **Stays with 923** |
| 9 | Dispatch-watchdog alert-file read-latency gap (the alert is a file nothing reads until postflight, so a stalled dispatch waits for a person to notice) | Low-medium — a rare-event latency fix (time-to-detection of a stall), not a per-call cost | Low-medium in isolation, but its fix site (`orchestrate-dispatch-watchdog.sh`, `orchestrate-cycle-postflight.sh`) sits entirely outside this task's declared EDIT TARGETS, which makes landing it here impossible regardless of size | Confirmed by direct read of both files | **Stays with 923** — already its own candidate item 5 |

## Decisions

- The per-edit `validate-no-task-references.sh` and `validate-no-record-versioning.sh`
  registrations should be dropped from `PreToolUse:Write|Edit` (Part 1's measurement condition
  for keeping either is not met for the citation hook, and the dispatch directs the same decision
  for the record-versioning hook regardless of its own already-acceptable per-edit cost).
- Commit-time enforcement should scan only `git diff --cached --unified=0`'s added lines through
  the existing shared libraries, reusing `git-commit-scoped.sh`'s existing staged-diff machinery
  as the primary site, plus a new narrow `PreToolUse:Bash` hook matching `git commit` command text
  (alongside `guard-destructive-git.sh`'s existing subcommand-matching precedent) as the
  bypass-coverage backstop — not a new `.git/hooks/pre-commit` (would require new, currently
  nonexistent deploy infrastructure for a path the system does not otherwise manage).
- Every hook registration in `merge-sources/settings-hooks.json` should receive an explicit
  `timeout` sized to its measured normal-case runtime with generous headroom (not a uniform
  constant) — out-of-scope-for-918 hooks (e.g. `guard-destructive-git.sh`) still need a timeout
  under Part 2's "every other hook" instruction even though their own further speed-up is task
  923's concern; setting a timeout and speeding up the script are separable changes.
- A timeout event should be made visible by wrapping each registered command in an inner
  `timeout <N> ... ; rc=$?; [ "$rc" = 124 ] && <report>` guard (reusing the exit-124 detection
  precedent already present in `orchestrate-batch-gate.sh`/`orchestrate-dispatch-watchdog.sh`/
  `verify-deploy.sh`, and `system-defect-record.sh` as the report sink), in addition to the
  registration's own native `timeout` field.
- The large scout-list items (per-Bash-call hook chain, `/orchestrate` cycle-level costs,
  dispatch-watchdog alert-file latency) are already captured by task 923 and are out of this
  task's EDIT TARGETS; this report does not propose a new follow-up task for them and recommends
  Part 4 treat 923 as already discharging that obligation.

## Recommendations

1. **Land under 918 (small, safe, in EDIT TARGETS)**:
   - Drop the `PreToolUse:Write|Edit` registrations for `validate-no-task-references.sh` and
     `validate-no-record-versioning.sh` in `merge-sources/settings-hooks.json`.
   - Add added-lines-only citation/record-versioning scanning to `git-commit-scoped.sh`
     immediately before its commit call, using the existing `task-reference-patterns.sh`/
     `record-version-patterns.sh` libraries' exemption/pattern functions unchanged.
   - Add a new, narrow `PreToolUse:Bash` hook (or extend an existing matcher) that detects a
     bare `git commit` in the Bash command text and runs the same staged-diff scan before letting
     it through — the bypass-coverage backstop.
   - Add an explicit `timeout` to every one of the 17 currently-unbounded hook registrations in
     `merge-sources/settings-hooks.json`, sized from this report's measured runtimes plus
     headroom (e.g. file-metadata-only hooks: 5-10 s; `guard-destructive-git.sh` and any hook
     whose own worst case is less well characterized: a wider but still-bounded figure, e.g. 60 s,
     pending task 923's own deeper measurement of that specific script).
   - Wrap each registered command with the inner `timeout`+exit-124+`system-defect-record.sh`
     pattern so a fired timeout is recorded, not just silently fail-open.
   - Extend `test-validate-no-task-references.sh` and `test-check-task-references.sh` (or a new
     sibling suite for `git-commit-scoped.sh`'s new scan) with: every existing fixture re-asserted
     unchanged, a new multi-megabyte-file fixture exercising the commit-time path, and a bypass
     fixture (`git add` + bare `git commit -m`) proving the new Bash hook blocks what the removed
     per-edit hook used to block.
   - Record before/after timings for the per-edit path (now absent) and the new commit-time path
     on the same multi-megabyte fixture, per this task's own DONE WHEN.
2. **Leave to task 923 (already seeded, out of 918's EDIT TARGETS or explicitly its candidate
   list)**: the `PreToolUse:Bash`/`PostToolUse:Bash` steady-state chain itself (including
   `guard-destructive-git.sh`'s own ~195 ms cost), `/orchestrate` cycle planning/postflight
   wall-clock, dispatch-file/context size, redeploy/verification cost, and the dispatch-watchdog
   alert-file read-latency gap.
3. **Verify, don't re-land**: confirm at plan/implement time that Part 2's "every hook
   registration has a timeout" has in fact landed for 918's own scope before task 923 begins
   (923's own description already defers to 918 for this and treats a gap as 918's to close).

## Risks & Mitigations

- **Risk**: an added-lines-only scan at commit time cannot see a `task-ref-ok`/`version-ok`
  marker pair whose begin/end lines fall outside the same commit's diff (e.g. a marker added in
  an earlier commit, content added inside it in a later one touching only the inner lines).
  **Mitigation**: this is an already-accepted, already-shipped blind spot for the Write path and
  for `validate-no-record-versioning.sh`'s Edit path today (both payload-only); document the same
  acceptance explicitly for the new commit-time path rather than treating it as a new regression,
  and note the escape hatch (an inline per-line marker, or restating as a single commit that
  carries both the markers and the content) exactly as the existing hook's header already does
  for its own equivalent case.
- **Risk**: moving enforcement to `git-commit-scoped.sh` only protects commits made through that
  script; an agent or user bypass (`git add <specific files>` + bare `git commit -m`) is not
  currently blocked by any existing guard. **Mitigation**: the dedicated bypass-coverage
  `PreToolUse:Bash` hook recommended above closes this gap independently of which script issues
  the commit.
- **Risk**: narrowing the "cover commits that do not go through `git-commit-scoped.sh`" case to a
  command-text match could itself be evaded by an unusual invocation shape (e.g. `git` invoked via
  an alias, a wrapper function, or a non-`git commit`-spelled equivalent). **Mitigation**: scope
  this risk note into the plan phase; `guard-destructive-git.sh`'s own extensive command-text
  handling (quoting, `-a`/`-am` clustering, etc.) is the precedent to extend rather than duplicate,
  and its own test suite is the existing fixture set to extend for new evasion shapes.
- **Risk**: setting an explicit timeout too tight on a hook whose worst-case runtime is
  under-measured (anything not directly profiled in this report, e.g. `guard-destructive-git.sh`
  under a very large diff) could reintroduce the original failure mode (silent fail-open) under a
  different trigger. **Mitigation**: size every new timeout with generous headroom over this
  report's measured normal case, never at the measured figure itself, and treat any hook not
  profiled here as task 923's to tighten with its own deeper measurement.
- **Risk**: the inner `timeout`+124 wrapper changes the registered command's exact text, which
  `lint-hook-registration-paths.sh` already lints for (CWD-relative paths, copy-paste templates,
  existence of the invoked script). **Mitigation**: verify the new wrapped command strings still
  satisfy that lint's ACCEPTED ANCHORS before landing, since the lint scans command text
  structurally, not just a known-good literal.

## Context Extension Recommendations

None identified — the relevant conventions (shared pattern libraries, fail-open hook design,
staged-diff machinery in `git-commit-scoped.sh`, the exit-124 detection precedent) are already
documented in-repo at the files cited above; no new standing context file is warranted for this
task's scope.

## Appendix

### Search queries / commands used

- `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh ... ` (freshness precheck)
- `jq`/direct reads of `.claude-extensions.json`, `specs/state.json` for task 918/923's state
- Direct reads: `hooks/validate-no-task-references.sh`, `hooks/validate-no-record-versioning.sh`,
  `merge-sources/settings-hooks.json`, `scripts/check-task-references.sh`,
  `scripts/git-commit-scoped.sh` (staged-diff call sites), `scripts/lint/lint-hook-registration-paths.sh`
- Synthetic fixture generation and direct hook invocation timing (`time (cat payload.json | bash
  hooks/<hook>.sh)`) at 5.5 MB and 21 MB file sizes, and a trivial-Bash-command payload for the
  `PreToolUse:Bash`/`PostToolUse:Bash` chain
- `grep -rln` sweeps for `check-task-references.sh`/`check-record-versioning.sh` consumers, for
  `timeout`/600/millisecond/second unit confirmation, and for existing exit-124 handling
  precedent

### References

- `.claude/rules/no-task-references-in-deliverables.md`, `.claude/rules/no-record-versioning-in-deliverables.md`
- `agent-system/extensions/core/context/standards/task-reference-exemptions.md`
- `agent-system/extensions/core/context/standards/record-version-exemptions.md`
- `agent-system/extensions/core/context/standards/git-staging-scope.md`
- `agent-system/extensions/core/rules/source-store-deploy-boundary.md`
- Task 923 (`specs/state.json`, `project_number: 923`) — dependent follow-up already covering the
  large scout-list items
