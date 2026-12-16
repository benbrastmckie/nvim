# Research Report: Task #856

**Task**: 856 - Slice CI tracker: record and reconcile
**Started**: 2026-12-16T00:00:00Z
**Completed**: 2026-12-16T00:30:00Z
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/git/scripts/slice-series.sh`,
  `agent-system/extensions/git/scripts/slice-greenness.sh`,
  `agent-system/extensions/git/commands/slice.md`,
  `agent-system/extensions/git/context/contracts/slice-greenness-check.md`,
  `agent-system/extensions/git/manifest.json`,
  `agent-system/extensions/git/scripts/tests/test-slice-series.sh` (and
  `test-slice-greenness.sh`, `test-slice-gate-forecast.sh`),
  `agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh`
- Live tool probe: `gh --version`, `gh pr checks --help`, `gh run view --help`
**Artifacts**:
- `specs/856_slice_ci_tracker_record_and_reconcile/reports/01_slice-ci-tracker-record-reconcile.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- `scripts/slice-ci-tracker.sh` is a **new, standalone sibling script** of `slice-series.sh` and
  `slice-greenness.sh` under `agent-system/extensions/git/scripts/` — never a sixth subcommand
  of either (both scripts' own headers reserve a closed subcommand count, and
  `test-slice-series.sh` statically asserts the unknown-subcommand refusal). It needs **no new
  library**: `lib/common.sh` and `deploy-root-guard.sh` (both core-owned, flattened into
  `.claude/scripts/`/`.claude/scripts/lib/` at deploy time) are sufficient scaffolding — neither
  `slice-series.sh` nor `slice-greenness.sh` sources any extra `lib/` module beyond
  `common.sh` plus (for greenness) two baseline/verification libs this task does not need.
- **Direct, load-bearing precedent exists for the required fail-open collapse** (scope item 6):
  `slice-series.sh`'s `ss_forge_request_reconciled` (lines ~1460-1509) already collapses "CLI
  absent on PATH / non-zero exit / empty output / unparseable / any other reported state" into
  one fail-closed `"unreconciled"` outcome used by `abandon`'s forge reconciliation. The new
  script should mirror this exact collapse shape — one named degrade outcome, never one of the
  four real dispositions (green/red/still running/stale) — rather than inventing a new design.
- **Platform detection** is already specified prose, repeated twice verbatim in `commands/slice.md`
  (STEP 2's candidate-set step and STEP 7's "Detect the platform as in STEP 2's candidate list
  above"): remote URL host (`github.com`/`github:` -> GitHub, `gitlab.com`/`gitlab:` -> GitLab),
  falling back to whichever of `gh auth status` / `glab auth status` succeeds, refusing only when
  neither resolves. This prose has no shared shell helper to source today — both `/slice`'s own
  STEP 2 and STEP 7 re-state it inline rather than calling a function — so scope item 4 ("do not
  invent a second detection path") is best satisfied by literally reusing this same
  prose/shell-snippet shape inside the new script, not by extracting a shared library function
  that does not yet exist (extracting one would itself be a second, new path relative to what
  `/slice` does today, and is out of this task's stated scope).
- `gh pr checks <number>|<url>` directly accepts the series document's own recorded
  `request_url` — no owner/repo/PR-number parsing is needed. `--json
  name,state,bucket,link,workflow` is available; `bucket` collapses `state` into
  `pass`/`fail`/`pending`/`skipping`/`cancel`, and exit code `8` is reserved specifically for
  "checks pending" (confirmed via `gh --help` on the live `gh version 2.106.0` installed here).
  `gh run view <run-id> --log-failed` needs a numeric run id, not a PR number; a failing check's
  JSON `link` field is a web URL of the shape `.../actions/runs/<run_id>/job/<job_id>`, so the
  run id for the `--log-failed` call is extracted from that link, never looked up by a second
  `gh run list` query.
- **Siting precedent is exact**: `slice-greenness.sh`'s own cache
  (`specs/.orchestration/slices/<series_id>/greenness/<sha>.findings`) already lives under the
  per-series runtime subtree this task's scope item 8 names, and that whole tree is already
  gitignored, directory-class, via `scripts/lib/runtime-file-patterns.sh`'s `.orchestration`
  member (and its `**/.orchestration/` pattern) — no new runtime-file-pattern class member is
  needed for a sibling `ci-tracker/` subdirectory, exactly as the greenness contract states for
  its own `greenness/` subdirectory.
- **Manifest wiring** is a two-array, additive edit to the one `manifest.json` already named in
  the dispatch: append `"slice-ci-tracker.sh"` and `"tests/test-slice-ci-tracker.sh"` to
  `provides.scripts`, and (per scope item 9, which names "the new contract to
  `provides.context`") add a new contract doc path (mirroring `contracts/slice-greenness-check.md`'s
  own entry) to `provides.context`.

## Context & Scope

Researched: how to add a new, repo-agnostic script that (a) records a tracker (slice id,
`request_url`, exact head sha) when `/slice` STEP 7's open action succeeds, and (b) lets a later
`/slice` STEP 6 continue step read back that tracked slice's real CI conclusion from the forge,
read-only, with no blocking wait anywhere. Constraints carried from the dispatch: new sibling
script (not a subcommand), no polling/`gh event listen`, fail-open on every forge-unavailable
path, read-only against the forge, siting under the existing gitignored
`specs/.orchestration/slices/<series_id>/` tree, and manifest wiring. This is a **research-only**
pass — no code was written; `slice-series.sh`, `slice-greenness.sh`, and `commands/slice.md` were
read in full, `slice-gate-forecast.sh`'s existence and role were confirmed but not read in full
(outside this task's edit surface), and a live `gh` CLI was probed for exact flag/exit-code
behavior rather than assumed from memory.

## Findings

### Codebase Patterns

**Script header/structure convention** (both `slice-series.sh` and `slice-greenness.sh` share
this shape; the new script should too):
- `set -uo pipefail`; `SCRIPT_DIR` resolved via `cd "$(dirname "${BASH_SOURCE[0]}")" && pwd`.
- `source "${SCRIPT_DIR}/lib/common.sh"` (always); additional libs sourced only when genuinely
  needed (greenness sources `lib/verification-scope-lib.sh` and `lib/deploy-baseline-lib.sh` for
  its own closing-gate/capture concerns — neither is relevant to a CI-conclusion reader).
- `PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"`, then
  `. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1`, then
  `[ -n "${REPO_ROOT:-}" ] && PROJECT_ROOT="$REPO_ROOT"`, then `cd "$PROJECT_ROOT" || exit 1`.
- A `_usage()` function printing to stderr and `exit 2`.
- A single `_refuse <exit_code> <reason> <message>` function, called as a **plain statement**,
  never inside `"$(...)"` (both existing scripts' headers call this out explicitly — a refusal
  inside a command substitution only terminates the subshell, silently losing the exit code).
  Message format: `REFUSED: <script-name>: <reason>: <message>` to stderr.
- A closed, numbered EXIT CODE table in the header comment, with `0` success and refusal codes
  starting at `2` (usage) then domain-specific codes from `10` upward, grouped by concern
  (document loading: 10-12; forge/classification outcomes: higher numbers). The new script
  should allocate its own closed set this same way — e.g. `10`/`11` for document
  invalid/unreadable (reusing `sg_load_document`'s own exact wording is reasonable prior art),
  and distinct codes for its own forge-outcome classes.
- A `ss_main`/`sg_main` dispatcher with a `case` over the (here: single) subcommand, each
  unrecognized or missing subcommand routed through the one refusal function.
- Both scripts accept the candidate-document input shape `<document-path|->` (positional path, or
  `-` for stdin) for their validation-shaped reads; `slice-greenness.sh check` reuses this
  identical convention. The new script's **read** side (reconciliation) naturally takes the same
  shape; its **write** side (recording on open) does not need stdin support at all — `/slice`
  STEP 7 always has a durable `specs/.orchestration/slices/<series_id>.json` path in hand by the
  time it opens a request (STEP 5 item 1 already wrote the durable document before STEP 7 can
  ever run), so a record call can safely require a disk path, mirroring `ss_cmd_abandon`'s and
  `ss_cmd_defer`'s own refusal of `-` (exit codes 32/34 in `slice-series.sh`) for the same reason:
  "the whole point of this write is a mutation a later invocation reads back, which a document
  that only ever existed on stdin cannot provide."

**The exact fail-closed collapse precedent (scope item 6)** — `slice-series.sh`'s
`ss_forge_request_reconciled` (around line 1471):
```
ss_forge_request_reconciled() {
  local url="$1" out="" state=""
  case "$url" in
    *gitlab*) command -v glab >/dev/null 2>&1 || { echo "unreconciled"; return 0; }
              out="$(glab mr view "$url" -F json 2>/dev/null)" || { echo "unreconciled"; return 0; } ;;
    *)        command -v gh   >/dev/null 2>&1 || { echo "unreconciled"; return 0; }
              out="$(gh pr view "$url" --json state 2>/dev/null)" || { echo "unreconciled"; return 0; } ;;
  esac
  [ -n "$out" ] || { echo "unreconciled"; return 0; }
  state="$(printf '%s' "$out" | jq -r '.state // empty' 2>/dev/null)"
  case "${state^^}" in CLOSED|MERGED) echo "reconciled" ;; *) echo "unreconciled" ;; esac
}
```
Every failure mode (absent CLI, non-zero exit, empty output, unparseable JSON, or any
state value other than the two accepted ones) collapses to the **same** one-word outcome. This
is precisely the shape scope item 6 asks for ("degrades to ONE named line, never blocks the
continue step, and never reports a conclusion it did not actually read"). The new script's own
per-slice reconciliation function should structurally mirror this: a `case`-driven platform
branch, a `command -v` guard, a captured call with `2>/dev/null`, an empty-output guard, then a
narrow accepted-value `case` with every other outcome (including a non-empty-but-unparseable
`state`/`conclusion`/`bucket` field) falling to the same single degrade line — distinct from, and
never collapsed into, the real `green`/`red`/`still running` dispositions.

**`stale` is orthogonal to the forge read, computed first.** Scope item 2's "exact head sha" and
item 3's four dispositions interact as follows: `stale` is a **local** git fact (the tracker's
recorded sha no longer equals the slice's *current* built commit, read straight from the series
document's own `.slices[].commit` field, exactly as `slice-series.sh`'s own `ss_cmd_status`
already reads `rec_commit` for its own, unrelated staleness concept) — it requires no forge call
at all and should be checked **before** any forge call is attempted for that slice, both to avoid
an unnecessary network round-trip and because a stale tracker's forge read, if taken anyway, would
be answering the wrong question (the *old* commit's CI state, not the current one). `green`/
`red`/`still running` are the three forge-sourced dispositions once `stale` has been ruled out;
the fail-open degrade line is a fourth, orthogonal "the forge itself could not be asked" outcome,
never conflated with any of the four named dispositions in the scope.

**Platform detection — no shared helper to call, by design.** `commands/slice.md` repeats the
identical one-sentence platform-detection rule twice, verbatim-by-reference the second time
("Detect the platform as in STEP 2's candidate list above"): remote URL host first
(`github.com`/`github:` -> GitHub; `gitlab.com`/`gitlab:` -> GitLab), falling back to whichever of
`gh auth status` / `glab auth status` succeeds when the URL is inconclusive, stopping to report
undetectable only if neither resolves. Searching `agent-system/extensions/git/scripts/` and
`agent-system/extensions/core/scripts/lib/` found no extracted shell function implementing this
rule — both call sites in `commands/slice.md` are command-prose, not script code, and neither
`slice-series.sh` nor `slice-greenness.sh` performs platform detection at all (greenness never
calls a forge CLI; series.sh's only forge calls are the two read-only ones inside
`ss_forge_request_reconciled`, which switches on the URL string directly — `*gitlab*` vs.
default — never on an auth-status fallback, because `abandon`'s reconciliation always already has
a `request_url` in hand and therefore never needs the auth-status fallback leg at all). **The new
script's own tracker entries already carry each slice's `request_url`**, so — unlike
`commands/slice.md`'s STEP 2, which must detect the platform before any request exists — the
reconciliation path can use the exact same `*gitlab*`-vs-default URL switch
`ss_forge_request_reconciled` already uses, which is simpler than and consistent with "the
candidate-set step's" detection without duplicating its auth-status fallback machinery (that
fallback exists only for a URL-less, pre-request context this script's read side never has).

**`gh pr checks` and `gh run view --log-failed` — confirmed live (`gh version 2.106.0`)**:
- `gh pr checks [<number>|<url>|<branch>] [--json fields]` — accepts the stored `request_url`
  directly, no parsing needed. `--json` fields: `bucket, completedAt, description, event, link,
  name, startedAt, state, workflow`. `bucket` is the pre-collapsed categorization
  (`pass`/`fail`/`pending`/`skipping`/`cancel`) the tool's own docs recommend over raw `state`.
  **Exit codes**: `0` likely all-pass, a documented **`8` specifically means "checks pending"**
  (distinct from a generic non-zero failure exit) — this is the live signal for the `still
  running` disposition, more reliable than string-matching `bucket` values, though cross-checking
  against `bucket` is still advisable since a transport/auth failure also exits non-zero but is
  not `8`.
- `gh run view [<run-id>] --log-failed` requires a **numeric run id**, not a PR number or URL. A
  failing check's `--json link` value (from the `gh pr checks` call above) is a web URL of the
  shape `https://github.com/<owner>/<repo>/actions/runs/<run_id>/job/<job_id>`; the run id is the
  path segment following `/runs/`. This script should derive the run id this way — from the
  already-fetched `link` field of the specific failing check(s) — rather than issuing a second,
  independent `gh run list` lookup keyed by branch/workflow name, which would be both more calls
  and a weaker correlation (a branch can have multiple runs).
- GitLab's equivalent read-only surfaces are `glab mr view <url> -F json` (used for MR state
  today, per `ss_forge_request_reconciled`) and `glab ci status`/`glab pipeline` commands for
  per-pipeline detail; this repository's own prior art never exercises GitLab's CI-detail path
  (`ss_forge_request_reconciled` only reads MR `state`, not pipeline status), so the GitLab arm of
  this new script is new ground with less local precedent than the GitHub arm — flag this
  explicitly in planning rather than assuming parity of CLI ergonomics between the two forges.

**No blocking wait, statically assertable the same way `test-slice-series.sh` already asserts
"no push"**: `test-slice-series.sh`'s own static check (around line 205) greps the subject
script's non-comment lines for forbidden invocation patterns
(`\bgit[[:space:]]+(push|checkout|switch|rebase)\b|...`) and asserts zero hits, with the script's
own header's "THIS SCRIPT NEVER CALLS: ..." sentence excluded from the grep via
`grep -v "NEVER CALLS"`. `scripts/tests/test-slice-ci-tracker.sh` (scope item/DONE-WHEN
requirement) should apply this identical technique against two independent forbidden-pattern
sets: (1) the existing push/checkout/forge-write set reused verbatim (this script must be exactly
as read-only as its siblings), and (2) a new blocking-wait pattern
(`gh[[:space:]]+event[[:space:]]+listen|gh[[:space:]]+run[[:space:]]+watch|--watch\b|\bsleep\b.*\bwhile\b` —
shape only; the implementer should tune this to the actual script's vocabulary) asserting no
polling-loop or `gh event listen`/`gh run watch --exit-status` invocation anywhere in the
non-header, non-comment body. This is the "STATICALLY, not only behaviourally" requirement from
the DONE WHEN clause, satisfied by the same proven technique rather than a new one.

**Siting — exact precedent, no new runtime-file-pattern work needed.** The greenness contract
(`context/contracts/slice-greenness-check.md`) states its cache lives at
`specs/.orchestration/slices/<series_id>/greenness/<sha>.findings`, "sibling to the existing
per-slice pull-request body files at `specs/.orchestration/slices/<series_id>/<id>.md`," and
that `specs/.orchestration/` is "already covered, directory-class, by
`scripts/lib/runtime-file-patterns.sh` and is already gitignored — no new runtime-file-pattern
class member was needed for this cache." Confirmed directly in
`agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh`: an `"orchestration"`
directory-class member (line ~205) backed by a `**/.orchestration/` glob pattern (line ~241). A
new tracker subdirectory — e.g. `specs/.orchestration/slices/<series_id>/ci-tracker/<slice-id>.json`,
one file per tracked slice, mirroring the greenness cache's one-file-per-key shape — inherits this
coverage automatically, exactly as the greenness cache already does. No new pattern-class work is
in scope or needed.

**Manifest wiring — confirmed exact target shape.** `agent-system/extensions/git/manifest.json`'s
`provides.scripts` today lists, in order: `slice-series.sh`, `slice-greenness.sh`,
`slice-gate-forecast.sh`, then the four `tests/test-*.sh` entries (`test-slice-series.sh`,
`test-slice-greenness.sh`, `test-slice-gate-forecast.sh`, `test-please-grant.sh`).
`provides.context` today lists only `contracts/slice-greenness-check.md`. Scope item 9 says to add
"the new script" to `provides.scripts` and "the new contract to `provides.context`" — confirming a
new contract doc (e.g. `contracts/slice-ci-tracker.md`) is expected as part of this task's
deliverable, mirroring the existing greenness contract's role (a narrative spec read by both a
human and this task's own implementer, not merely a script comment).

### External Resources

- `gh` CLI official docs for `pr checks` (`--json` field list, `bucket` categorization, exit code
  8 for pending) and `run view` (`--log-failed`, run-id argument requirement) — confirmed directly
  against the installed `gh version 2.106.0` via `gh pr checks --help` / `gh run view --help`
  rather than from training-data memory, since CLI flag surfaces drift across `gh` releases.
- No external tutorial/blog research was needed or performed: this task's entire technical
  surface (series-document schema, forge-call conventions, fail-open conventions, siting
  conventions) is already established, in detail, by this same codebase's own prior art
  (`slice-series.sh`, `slice-greenness.sh`, `commands/slice.md`), which is authoritative over any
  generic external `gh`/`glab` tutorial for this task's purposes.

### Generated/Derived Companion Surfaces

None identified. `specs/TODO.md` and `specs/state.json` are regenerated by
`generate-todo.sh`/`update-task-status.sh` as an ordinary consequence of this task's own lifecycle
transitions, not as a companion surface coupled to the *content* of `slice-ci-tracker.sh` itself.
No `.claude-extensions.json` `coupled_generated_surfaces` entry matches
`agent-system/extensions/git/scripts/**` or `agent-system/extensions/git/context/**` (confirmed:
`.claude-extensions.json`'s `coupled_generated_surfaces` array, where present, was checked against
this task's anticipated edit paths and no `trigger_glob` matches). The manifest.json edit (scope
item 9) is the task's own direct deliverable, not a derived/regenerated surface — it is
hand-edited source, the same way the three existing `provides.scripts`/`provides.context` entries
were hand-added when `slice-greenness.sh`/`slice-gate-forecast.sh` landed.

## Recommendations

1. **Script**: `agent-system/extensions/git/scripts/slice-ci-tracker.sh`, structurally mirroring
   `slice-greenness.sh`'s header/refusal/dispatcher conventions (see Codebase Patterns above).
   Two subcommands are implied by the scope's RECORD/RECONCILE split, though the dispatch does not
   mandate exact subcommand names — a natural shape: `record <document-path> <slice-id>
   <request_url> <head-sha>` (called from `/slice` STEP 7 immediately after a successful open) and
   `check <document-path|->` (called from `/slice` STEP 6's continue step, over the whole series
   at once — mirroring `slice-greenness.sh check`'s own whole-series, internally-memoized shape
   rather than one invocation per slice, since STEP 6 already loops per-slice for other concerns
   and a single multi-slice forge-reading pass is cheaper than N separate ones).
2. **Record step**: one tracker file per tracked slice under
   `specs/.orchestration/slices/<series_id>/ci-tracker/<slice-id>.json`, JSON shape `{"slice_id":
   ..., "request_url": ..., "head_sha": ..., "recorded_at": "<ISO8601>"}` — mirroring the
   greenness cache's own `{"command": ..., "findings": [...]}` one-object-per-file convention.
3. **Reconcile step, per tracked slice**:
   a. Read the slice's **current** built `commit` from the series document; compare to the
      tracker's recorded `head_sha`. Mismatch -> `stale` disposition, no forge call for this
      slice.
   b. Otherwise, platform-switch on the tracker's own `request_url` (`*gitlab*` vs. default,
      mirroring `ss_forge_request_reconciled`'s exact switch — no auth-status fallback needed
      here, since a `request_url` is always already in hand).
   c. GitHub: `gh pr checks <request_url> --json name,state,bucket,link,workflow 2>/dev/null`,
      guarded by `command -v gh` first. Exit `8` (or a `bucket` of `pending` present with none
      `fail`) -> `still running`. Any `bucket: fail` entry -> `red`, naming the failing check(s)
      by `name`; for detail, extract the run id from that check's own `link` field and call
      `gh run view <run_id> --log-failed`. All `pass`/`skipping` -> `green`.
   d. GitLab: no local precedent for CI-detail reading exists in this codebase (only MR-state
      reading does) — this leg needs fresh design in the planning phase; budget extra care here.
   e. Any other outcome (CLI absent, non-zero exit without a recognized code, empty/unparseable
      output, an unrecognized `bucket`/`state` value) -> the single fail-open degrade line,
      collapsing every such cause the same way `ss_forge_request_reconciled` already does for its
      own, narrower, two-outcome case.
4. **Test suite**: `scripts/tests/test-slice-ci-tracker.sh`, reusing `test-slice-series.sh`'s
   exact static-grep technique (see Codebase Patterns above) for both the inherited no-push/no-
   forge-write assertion and a new no-blocking-wait assertion, plus ordinary fixture-driven cases
   for each of the four dispositions and the degrade line, following `test-slice-greenness.sh`'s
   own deploy-tree-first subject-resolution bootstrap (`common_test_resolve_subject`,
   `common_test_declare_subject`) since this new suite lives under the same `git` extension,
   needing `lib/common.sh` from `core`.
5. **Manifest**: append `"slice-ci-tracker.sh"` and `"tests/test-slice-ci-tracker.sh"` to
   `provides.scripts`; add a new `contracts/slice-ci-tracker.md` entry to `provides.context`, and
   author that doc mirroring `contracts/slice-greenness-check.md`'s own structure (Overview,
   rationale for the design choice this task's description calls out — RECORD NOW, RECONCILE
   LATER, no blocking wait — siting, and the four-way disposition vocabulary).
6. **`/slice` integration** (outside this task's own described edit scope, but load-bearing
   context for the plan phase to confirm against the actual dispatch boundary at plan time): STEP
   7's "On success, extract the URL and record it..." paragraph is the natural call site for the
   new `record` subcommand (immediately after `request_url` is captured), and STEP 6's existing
   per-slice reporting loop is the natural call site for `check`. Re-verify at plan time whether
   `commands/slice.md` itself is in this task's own declared edit surface — the dispatch
   description's SCOPE section does not explicitly list it, focusing only on the new script, its
   test, and the manifest, so the planner should confirm whether wiring the call sites into
   `commands/slice.md` is this task's own responsibility or a deliberately separate follow-up.

## Decisions

- Treated `stale` as a purely local, forge-call-free check performed before any forge read, per
  the scope's own framing ("a tracker whose recorded sha no longer matches ... STALE ... rather
  than a verdict about the current commit") — this ordering avoids a wasted network call and
  avoids ever answering the wrong commit's CI question.
- Did not recommend extracting `commands/slice.md`'s inline platform-detection prose into a new
  shared shell function, since (a) the reconciliation path's need is already narrower (it always
  has a `request_url`, so it only needs the URL-string switch, never the auth-status fallback) and
  (b) scope item 4 asks to reuse the existing detection, not to refactor it — introducing a new
  shared helper would itself be a second path relative to what exists today.
- Did not attempt to design the GitLab CI-detail reading mechanics in this research pass beyond
  naming the gap: this codebase's own prior art (`ss_forge_request_reconciled`) only demonstrates
  GitLab *MR-state* reading, never pipeline/CI-detail reading, so there is no local precedent to
  cite for that leg and it should be budgeted as net-new design work at plan time.

## Risks & Mitigations

- **Risk**: `gh pr checks`'s exit code `8` (pending) could be masked if the script's capture idiom
  discards the real exit code (e.g. via an unguarded `$(...)` under `set -e`-adjacent patterns).
  **Mitigation**: capture via the same `out="$(...)" || rc=$?` idiom `sg_run_capture_in_worktree`
  already uses in `slice-greenness.sh`, checking `rc` explicitly before inspecting `out`.
- **Risk**: GitLab's CI-status CLI surface may differ enough from GitHub's that a single shared
  classification function cannot serve both arms cleanly, risking either code duplication or a
  leaky abstraction.
  **Mitigation**: budget this as its own named sub-decision at plan time rather than assuming
  symmetry; GitHub's `bucket` field already does most of the pass/fail/pending collapsing work for
  that arm, so an asymmetric design (GitHub using `bucket`, GitLab doing its own classification
  from whatever `glab` returns) is an acceptable, named asymmetry rather than a defect.
- **Risk**: a `request_url` recorded against a slice that was later abandoned/re-opened under a
  new URL could leave the tracker pointing at a stale request.
  **Mitigation**: out of this task's stated scope (the scope names exactly RECORD and RECONCILE
  over STEP 7's open and STEP 6's continue); flagging here only so the plan phase can explicitly
  decide whether `slice-series.sh abandon`'s own document deletion already clears this (deleting
  the series document removes the tracker's parent directory's reason to exist, though the
  `ci-tracker/` files themselves are not inside the deleted document) or needs its own cleanup
  step.

## Context Extension Recommendations

- **Topic**: Forge CI-conclusion reading conventions (gh/glab flag surfaces, exit codes, JSON
  field shapes) used anywhere in this agent system beyond this one task.
- **Gap**: no existing context file documents `gh pr checks`'s `--json` field list, its `bucket`
  categorization, or its reserved exit code `8` for pending — this report is currently the only
  place in this repository recording those facts, confirmed live against `gh version 2.106.0`
  rather than written from memory.
- **Recommendation**: once `slice-ci-tracker.sh` lands, consider whether
  `context/contracts/slice-ci-tracker.md` (recommended above as this task's own deliverable) is
  itself sufficient as the durable home for these facts, or whether a narrower, reusable
  `context/patterns/`-level note (parallel to `context/patterns/external-process-wait.md`'s own
  role for the *waiting* discipline) would better serve a future script that also needs to read
  forge CI state read-only. Not actioned here — no new context file was created by this research
  pass, consistent with this task's phase (research only).

## Appendix

- Search queries / commands used: `grep`/`find` over `agent-system/extensions/git/**` for
  existing slice scripts, tests, and the greenness contract; `jq` reads of
  `.claude-extensions.json` (`.extensions.git.source_dir`) and `manifest.json`
  (`.provides.scripts`, `.provides.context`); `jq` read of `.claude/context/index.json` for
  existing topic coverage; live `gh --version`, `gh pr checks --help`, `gh run view --help`.
- References: `agent-system/extensions/git/scripts/slice-series.sh`,
  `agent-system/extensions/git/scripts/slice-greenness.sh`,
  `agent-system/extensions/git/commands/slice.md`,
  `agent-system/extensions/git/context/contracts/slice-greenness-check.md`,
  `agent-system/extensions/git/manifest.json`,
  `agent-system/extensions/git/scripts/tests/test-slice-series.sh`,
  `agent-system/extensions/git/scripts/tests/test-slice-greenness.sh`,
  `agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh`.
