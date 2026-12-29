# Research Report: Task #905

**Task**: 905 - Make lean-challenge-snapshot.sh carry a dotted declaration name, a
variable-based Challenge block, and a variable line between two declarations.
**Started**: 2026-12-24T08:40:00Z
**Completed**: 2026-12-24T09:05:00Z
**Effort**: ~1 hour (research)
**Dependencies**: None
**Sources/Inputs**:
- `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` (full read)
- `agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh` (full read)
- `agent-system/extensions/lean/scripts/tests/fixtures/challenge/*` (sampled)
- `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` (sampled)
- Live reproduction of all three defects and live verification of both candidate fixes, in a
  scratch scratch-directory sandbox (not the repository), against a real Lean/Lake toolchain
  (`/home/benjamin/.elan/bin/lean`, `/home/benjamin/.elan/bin/lake`) and against the existing
  53-case regression suite run with `TOOL_SRC` pointed at the patched copy.
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- All three defects are confirmed live, reproduced byte-for-byte against the dispatch's own
  description, and root-caused to two specific lines in
  `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh`.
- **Recommended fix is a 2-line change**, both to the shared, `os.environ`-exported pattern
  constants near the top of the script (lines 239 and 267):
  1. Widen `LEAN_IDENT_PATTERN` (line 239) to accept interior dots between validly-shaped
     segments, fixing Defect 1 (dotted declaration names).
  2. Add `variable` to `LEAN_DECL_BOUNDARY_KW` (line 267), fixing Defects 2 and 3 together —
     both are the same root cause (a `variable` command is swallowed into a preceding forced
     declaration's chunk and deleted) observed through two different symptoms (a `--compile`
     failure vs. a direct content inspection).
- Both fixes were verified live: each resolves its target defect, a genuine (non-false)
  ambiguity and a genuine compile failure are both still caught correctly after the fix, and
  **all 53 existing regression cases in `test-lean-challenge-snapshot.sh` still pass** against
  the patched script with no changes to the test file itself — this is a pure widening with no
  observed regression surface.
- Because every consuming site (`extract_goal_names`, `extract_r1`, `extract_r2`, `--check`'s
  Python helper) reads `LEAN_IDENT_PATTERN`/`LEAN_DECL_BOUNDARY_KW` via `os.environ` from the
  one shared `export` line, both fixes propagate to all four sites automatically — no other
  code in the script needs to change.

## Context & Scope

The task names three measured defects in `lean-challenge-snapshot.sh`, each stopping the tool
before a verdict, and asks for the three fixes plus a test for each, with the acceptance bar:
"`--check` gives a verdict on a tree holding a dotted name and `--compile` assembles a
variable-based block unchanged." This research reproduced each defect directly, identified the
exact root cause and smallest correct fix for each, verified both fixes resolve the symptom
without weakening any existing ambiguity/compile-failure detection, and ran the existing
regression suite against the patched script to confirm zero regressions. No code was changed in
the repository itself (research phase); all reproduction and verification ran against scratch
copies outside the repo.

## Findings

### Codebase Patterns

**Shared pattern-constant design.** The script defines three `export`ed shell variables near
its top (`LEAN_IDENT_PATTERN` at line 239, `LEAN_DECL_BOUNDARY_KW`/`LEAN_DECL_NAME_KW` at
lines 267-268, `LEAN_TASK_DIR_PATH_RE` at line 293) that every one of the four separately-quoted
`<<'PYEOF'` Python heredocs reads via `os.environ`, specifically so the Goals-identifier harvest
and the declaration-identifier harvest can never disagree about what a Lean identifier or a
declaration boundary looks like. This is already the file's own stated design intent (see the
large comment blocks immediately preceding each `export` line). Both defect-1 and defect-2/3
fixes slot into this exact mechanism: a one-line widening of the shared pattern, with zero
changes needed at any of the four consuming call sites.

**Three-role boundary/name/body-forcing separation (lines 241-266).** `LEAN_DECL_BOUNDARY_KW`
decides where one declaration's text ends and the next begins (currently
`theorem|lemma|def|instance|abbrev`); `LEAN_DECL_NAME_KW` (narrower:
`theorem|lemma|def|instance`) decides which boundary match contributes a name to the
cross-validated identifier set and gets its body forced to `:= sorry`. This three-role split was
deliberately introduced (per the file's own history, see `R11`-`R13`/`R22` in the test file and
the "Surviving Model-Layer Fixtures" section of `challenge-snapshot.md`) to let `abbrev` and an
anonymous `instance` survive verbatim between two forced theorems without becoming
newly-required Goals or having their own bodies destroyed. `variable` is architecturally
identical to those two cases: it has no name to contribute (its optional-identifier capture
group is `None`, since the token immediately after the keyword is always `(`/`{`/`[`, never a
bare identifier) and its body must never be forced. Adding it to `LEAN_DECL_BOUNDARY_KW` alone
(never to `LEAN_DECL_NAME_KW`) is the same shape of fix already proven out for `abbrev`/anonymous
`instance`.

**Test harness conventions worth reusing.** `test-lean-challenge-snapshot.sh` (1291 lines, 53
cases) has an established per-case shape: a `make_repo <name> <task_number> <plan_fixture>`
helper builds a throwaway git repo from a fixture under `tests/fixtures/challenge/plan_*.md`
(with `{N}` substituted for the task number), `run_tool <repo> [args...]` invokes the tool with
CWD set to the repo, and each case asserts on `rc`/`out` with a `pass`/`fail` helper. Cases
R11-R13/R22-R23 are the closest existing template for a "boundary-widening" test (abbrev
surviving between two theorems, with a paired "contributes no name" regression case and a
paired mutation check proving the test is load-bearing). Cases R9-R10 are the closest template
for the identifier-pattern widening (full-length Unicode name harvested/declared/cross-validated,
plus a negative "truncation-collision" case proving the old ASCII-prefix bug is a real, silent
false match rather than merely "fails loudly"). Cases C1-C5 are the template for `--check`
drift/ambiguity assertions against a committed manifest.

### External Resources

No external library/API documentation was needed — this is a self-contained shell+Python text
tool with no third-party dependency surface relevant to the three defects. The only "external"
system touched is the installed Lean/Lake toolchain (`lean`, `lake` on `PATH`, both present in
this environment at `/home/benjamin/.elan/bin/`), used below to reproduce and resolve Defect 2's
`--compile` exit-74 symptom against a real compiler rather than a stub.

### Generated/Derived Companion Surfaces

None identified. `lean-challenge-snapshot.sh` is listed in
`agent-system/extensions/lean/manifest.json`'s `provides.scripts` (deploy target list), but that
only means it is copied verbatim into consumer `.claude/scripts/` trees at deploy time — it is
not itself generated from another source, and this task's edits land in the source-store copy
under `agent-system/extensions/lean/scripts/`, which is the correct edit target per
`context/standards/source-store-deploy-boundary-narrative.md`. No column or region of the
companion test file (`tests/test-lean-challenge-snapshot.sh`) or the companion domain doc
(`context/project/lean4/domain/challenge-snapshot.md`) is mechanically regenerated from the
script; both are hand-authored and are simply additional files a complete fix should touch (see
Recommendations).

## Recommendations

### Fix 1 (Defect 1 — dotted declaration names)

**Root cause**: `LEAN_IDENT_PATTERN` (line 239) is
`"[^\W\d][\w']*"` — it has no provision for `.`, so it matches only the first dot-free segment
of a dotted/qualified Lean name. This single shared pattern feeds all four identifier-harvest
sites (Goals-bullet backtick tokens, R1 plan-declared-statement names, R2 git-baseline names,
and `--check`'s current-tree header search), so a declaration named e.g. `Ok.adj` is harvested
as the bare `Ok` everywhere a declaration name is read, and a backticked Goals token like
`` `Ok.adj` `` fails to match `TOKEN_RE` at all (the regex requires the identifier to run
directly into the closing backtick, and the dot breaks that), so a Goals bullet naming a dotted
identifier contributes nothing to the harvested Goals set unless the plan author writes only the
bare prefix (`` `Ok` ``) under `**Goals**:` — at which point cross-validation passes vacuously on
the truncated name and the manifest silently records `theorem_names: ["Ok"]` instead of
`["Ok.adj"]`.

**Confirmed failure mode (live reproduction, exact match to the dispatch description)**: with
`theorem_names: ["Ok"]` recorded in the manifest, running `--check` against a tree holding TWO
declarations that both happen to truncate to `Ok` (e.g. `theorem Ok.adj` and `theorem Ok.good` in
the same file) produces:
```
ERROR: 'Ok' resolves to more than one declaration in the current tree: .../Theories/Basic.lean, .../Theories/Basic.lean
```
— the exact "false ambiguity... naming one file twice" symptom named in the dispatch, since both
truncated matches land in the one file holding the two sibling dotted names.

**Fix**: widen the pattern to accept one or more dot-separated identifier segments, each itself
shaped like today's single-segment identifier:
```bash
export LEAN_IDENT_PATTERN="[^\W\d][\w']*(?:\.[^\W\d][\w']*)*"
```
This is a Python-compatible regex (used only inside `os.environ`-read heredocs), requires each
dot-separated segment to independently start with a non-digit word character (so it cannot
swallow a sentence-ending period or an isolated malformed `..`), and is backtick-anchored at the
two Goals-harvest call sites (`TOKEN_RE`/`LEADING_RUN_RE`), so it only ever consumes a dot that is
genuinely inside the backticked token.

**Verified (live, against a patched scratch copy)**:
- `` `Ok.adj` `` under `**Goals**:` with `theorem Ok.adj ... := sorry` under
  `## Lean Challenge Statements` now cross-validates and records `theorem_names: Ok.adj` (full
  name, not truncated).
- The two-sibling-dotted-name false-ambiguity case above now exits `0` ("no drift") — the false
  ambiguity is gone.
- A **genuine** ambiguity (two files each declaring the full name `Ok.adj`) still correctly exits
  `71` naming both files — the fix narrows what counts as "the same name," it does not weaken the
  ambiguity check itself.
- All 53 pre-existing regression cases (including R9/R10, the existing Unicode-identifier
  cases) still pass unchanged against the patched script.

### Fix 2 (Defects 2 and 3 — variable-based Challenge block)

**Root cause (one mechanism, two symptoms)**: `extract_r1()`'s chunk-assembly loop (lines
699-715) builds each declaration's "chunk" as the span from one `LEAN_DECL_BOUNDARY_KW` match to
the *next* one. For a chunk whose boundary match `is_forced()` (a named
theorem/lemma/def/instance), the code finds the chunk's own first top-level `:=`
(`find_top_level_assign`) and **replaces the entire rest of the chunk** — not just the proof body,
but everything up to the next recognized boundary — with `" := sorry\n"`. Because `variable` is
not in `LEAN_DECL_BOUNDARY_KW`, a `variable (...)` command sitting between two forced
declarations is not its own boundary match: it falls inside the *preceding* forced declaration's
chunk and is deleted along with that declaration's real proof body. The identical mechanism
explains both symptoms the dispatch names separately:
- **Defect 3** (content inspection): the assembled module's text is missing the `variable` line
  entirely — confirmed live: `--dry-run` on a plan whose Challenge block reads
  `theorem comm ... := sorry` / `variable (n : Nat)` / `theorem succ_pos (h : n > 0) ... := sorry`
  produces an assembled module with the `variable (n : Nat)` line silently gone (just a blank
  line where it was).
- **Defect 2** (`--compile` exit 74): when the dropped variable's identifier is used in
  *function-application position* in a later declaration's statement (so Lean 4's
  `autoImplicit` cannot silently auto-bind it — the same technique the existing test file's own
  R15-REAL case already documents and relies on), the assembled module fails to elaborate.
  Confirmed live against the real toolchain: a plan with `theorem comm ... := sorry` /
  `variable (f : Nat -> Nat)` / `theorem apply_f (n : Nat) : f n = f n := sorry` produces exit
  `74` with `Function expected at f` — i.e. the dropped `variable` is exactly what breaks
  compilation. (Note for the test-writer: a `variable` whose identifier is only ever used as a
  plain value, not applied as a function, can silently still compile via `autoImplicit` even
  with the variable dropped — Lean invents a same-shaped implicit binder. The `--compile`
  regression test for this defect needs a function-application use, same as R15-REAL's own
  precedent, or it will pass even on the unfixed script.)

**Fix**: add `variable` to the shared boundary alternation (line 267):
```bash
export LEAN_DECL_BOUNDARY_KW="theorem|lemma|def|instance|abbrev|variable"
```
`LEAN_DECL_NAME_KW` (line 268) is left unchanged (`theorem|lemma|def|instance`) — `variable` must
never contribute a name or have its body forced, exactly like `abbrev`/anonymous `instance`
today. Since `variable`'s optional-identifier capture is always `None` (the token right after the
keyword is `(`, `{`, or `[`, never a bare identifier), `is_forced()` is `False` for it under the
existing `m.group(1) in NAME_KW and m.group(2) is not None` predicate with no further change
needed, and its own chunk is appended verbatim by the existing `if not is_forced(mm):
pieces.append(chunk)` branch — the same code path already proven for `abbrev`/anonymous
`instance`.

**Scope note — this is the one change needed for the task's stated acceptance bar.** The same
"swallowed into a preceding forced chunk" problem would, in principle, also apply to other
non-forced top-level commands (`structure`, `class`, `inductive`, `section`, `open`, ...)
sitting between two theorems, and the dispatch description's phrase "a mid-block variable line
**or structure**" gestures at this. The task's own acceptance criterion names only "a
variable-based Challenge block" and "a variable line between two declarations" — not a general
structure/section/namespace case — so this research recommends fixing `variable` only, matching
the stated acceptance bar exactly, and flags the broader class as a follow-up possibility rather
than in-scope here (see Risks & Mitigations).

**Verified (live, against the same patched scratch copy, same two-line diff as Fix 1 above
applied together)**:
- The `variable (n : Nat)` / `succ_pos` case (Defect 3's repro) now assembles with the
  `variable` line intact, verbatim, in its original position.
- The `variable (f : Nat -> Nat)` / `apply_f` case (Defect 2's repro) now compiles successfully
  (`compile: OK`) against the real toolchain — the exit-74 failure is gone.
- All 53 pre-existing regression cases (including R11-R13/R22-R23, the existing
  abbrev/anonymous-instance boundary-widening cases) still pass unchanged.

### Combined verification

Both one-line fixes were applied together to a scratch copy of the script (no edits to the
actual repository), and the full existing 53-case regression suite was pointed at that scratch
copy via a `TOOL_SRC` override (fixtures symlinked, no changes to fixture content or to the test
file's assertions): **53 passed, 0 failed, 0 skipped.** This is strong evidence the two fixes are
independent, minimal, and introduce no observed regression against the suite's own existing
coverage of the related mechanisms (abbrev/anonymous-instance survival, Unicode identifiers,
ambiguity detection at both the `--check` and R2 sites, task-directory exclusion, zero-goal
markers, status-gate refusal, manifest immutability).

### Recommended test additions (one per defect, per the dispatch's own requirement)

1. **Dotted-name test** (new case, model on R9/R10 plus a new false-ambiguity assertion in the
   style of C1-C5): build a repo via `make_repo`, with a plan naming `` `Ok.adj` `` under
   `**Goals**:` and `theorem Ok.adj (n : Nat) : n = n := sorry` under
   `## Lean Challenge Statements`. Run the tool (non-dry-run) to produce the manifest at
   `planned` status, then populate `Theories/Basic.lean` with two real declarations that would
   both have falsely collided under the unfixed pattern (`theorem Ok.adj ...` plus a sibling
   `theorem Ok.good ...` in the same file). Assert `--check` exits `0` ("no drift"), and assert
   `theorem_names` in the manifest is the full `Ok.adj`, not truncated to `Ok`. Add a paired
   negative/invariant case asserting a **genuine** two-file collision on the full name `Ok.adj`
   still exits `71` (mirroring S2/S4's own "invariant preserved" pairing convention). Consider
   also a mutation check reverting `LEAN_IDENT_PATTERN` to the dot-free class and asserting this
   new case goes red (matching the file's own convention, e.g. the R22 mutation check), since
   this case is itself the regression-proof for the fix.

2. **Variable-based block test** (new case, model on R11-R13/R22-R23): a plan whose
   `## Lean Challenge Statements` section reads a forced theorem, a `variable (...)` line, then
   a second forced theorem whose statement *uses* the variable's identifier in function-
   application position (so the defect is detectable by `--compile`, not maskable by
   `autoImplicit` — follow R15-REAL's own documented precedent exactly). Assert (a) via
   `--dry-run` that the assembled module's text contains the `variable (...)` line verbatim in
   its original position (direct content assertion, covering Defect 3), and (b) via `--dry-run
   --compile` with a real or stubbed toolchain that compilation now succeeds where it previously
   exited `74` (covering Defect 2). A single fixture plan can serve both assertions, since they
   are the same root cause. Add a "contributes no name" regression assertion analogous to R13
   (the `variable`'s own identifier, e.g. `f`, must never appear in `theorem_names`), and
   consider a mutation check analogous to R11's own ("reverting `LEAN_DECL_BOUNDARY_KW` to drop
   `variable` turns this case RED").

## Decisions

- **Both defects are fixed by widening the one shared, `os.environ`-exported pattern constant
  each already depends on** (`LEAN_IDENT_PATTERN` for Defect 1; `LEAN_DECL_BOUNDARY_KW` for
  Defects 2 and 3), rather than by introducing any new per-site logic, new flags, or new code
  paths. This follows the script's own stated design precedent (the file's existing comment
  blocks explicitly describe this "define once, read via `os.environ` everywhere" mechanism as
  the reason the Goals-side and declaration-side harvests can never disagree).
- **Defects 2 and 3 are one root cause**, not two independent bugs requiring two separate code
  changes — confirmed by live reproduction of both symptoms from the identical underlying
  mechanism and by observing that the single `variable`-boundary-widening fix resolves both.
  Planning and implementation should treat them as one fix with two regression tests (one per
  symptom), not two separate patches.
- **Scope held to exactly what the acceptance bar names** (`variable`, not the broader
  `structure`/`section`/class of top-level commands the dispatch description mentions only in
  passing as "or structure") — see Risks & Mitigations for the trade-off this makes explicit
  rather than silently deciding.
- `LEAN_DECL_NAME_KW` is deliberately left unchanged in both fixes — neither a dotted name nor a
  `variable` command should ever become newly force-able or newly name-contributing; only the
  boundary-recognition and identifier-matching surfaces are widened.

## Risks & Mitigations

- **Risk**: the dispatch description's own wording ("a mid-block variable line **or structure**
  is deleted outright") hints the same swallow-and-delete bug also applies to `structure`,
  `class`, `inductive`, `section`, `namespace`, and `open` commands sitting between two forced
  declarations, none of which are fixed by the `variable`-only widening recommended here.
  **Mitigation**: the task's own stated acceptance criterion ("a variable-based Challenge
  block") and its three enumerated defects name only `variable`, not these other commands, so
  this research recommends fixing exactly `variable` now and flagging the broader class as an
  explicit, separate follow-up rather than silently expanding this task's scope. If the planner
  judges the broader class in-scope, the identical one-line mechanism generalizes directly:
  add any of `structure|class|inductive|section|namespace|open` to
  `LEAN_DECL_BOUNDARY_KW` with the same "no name, never forced" property already true of
  `variable`/`abbrev`/anonymous `instance` — no other code changes needed, but each additional
  keyword needs its own fixture/regression case to avoid silently widening scope to untested
  shapes (e.g. a `section ... end` block containing another declaration inside it would need
  explicit checking against `find_top_level_assign`'s brace-depth tracking, which does not
  currently track `section`/`end` nesting at all).
- **Risk**: a `--compile`-based regression test for Defect 2 that uses the variable's identifier
  only as a plain value (not applied as a function) will pass even against the UNFIXED script,
  because Lean 4's `autoImplicit` silently invents a same-shaped implicit binder — this is a real
  trap, independently confirmed live in this research (the first reproduction attempt using
  `variable (n : Nat)` / `theorem succ_pos (h : n > 0) : n ≠ 0` compiled successfully even with
  the `variable` line dropped). **Mitigation**: the test MUST use the variable's identifier in
  function-application position, exactly as the existing R15-REAL case's own code comment already
  documents and relies on (`"An unbound identifier used in FUNCTION-APPLICATION position cannot
  be auto-bound ... and genuinely fails"`). The content-inspection assertion (Defect 3's own
  symptom, checking the assembled module's literal text rather than compiling it) does not have
  this trap and should be the primary assertion either way.
- **Risk**: widening `LEAN_IDENT_PATTERN` to admit `.` could in principle let a stray trailing
  period (e.g. end-of-sentence punctuation immediately following an identifier with no
  intervening whitespace) be swallowed into a harvested name. **Mitigation**: the recommended
  regex requires each dot-separated segment to itself begin with a non-digit word character
  (`(?:\.[^\W\d][\w']*)*`), so a bare trailing `.` with no following identifier-shaped segment is
  never consumed; this was not merely assumed but confirmed by running the full existing
  regression suite (including the backtick-anchored Goals-harvest cases R6-R8, R14, R18-R21)
  unchanged against the patched script with zero regressions.
- **Risk**: documentation drift — `challenge-snapshot.md`'s "Surviving Model-Layer Fixtures"
  section currently documents the three-role split using the literal string
  `LEAN_DECL_BOUNDARY_KW = "theorem|lemma|def|instance|abbrev"`, which will be stale text (not a
  version-record issue, just an accuracy issue) once `variable` is added. **Mitigation**: the
  implementation phase should update that literal string and its surrounding prose (and the
  in-script comment block at lines 241-266, which enumerates the same boundary keywords) to
  include `variable`, and should add a short note to the identifier-pattern design comment
  (lines 220-238) documenting that qualified/dotted names are now supported. This is a
  documentation-accuracy recommendation, not a functional requirement for the acceptance bar.

## Context Extension Recommendations

None. This is a narrowly-scoped tool-fix task with no gap in existing `.claude/context/`
documentation; the relevant design record (`challenge-snapshot.md`) already exists and only
needs the accuracy update noted above once the code changes land.

## Appendix

### Root-cause line references (current, unfixed script)

- `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh:239` —
  `export LEAN_IDENT_PATTERN="[^\W\d][\w']*"` (Defect 1 root cause).
- `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh:267` —
  `export LEAN_DECL_BOUNDARY_KW="theorem|lemma|def|instance|abbrev"` (Defects 2 and 3 root
  cause).
- `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh:699-715` — `extract_r1()`'s
  chunk-assembly loop, the exact code whose truncate-at-`:=`-and-discard-the-rest behavior
  deletes a swallowed `variable` line; unchanged by the recommended fix (fixed upstream, by
  widening what counts as a boundary match, not by changing this loop itself).
- `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh:356-360` / `:829-833` — the
  `--check` and R2-fallback `DECL_HEADER_RE` definitions; both read the same two shared
  `os.environ` pattern constants and need no direct edits.

### Live reproduction commands (ad hoc scratch sandbox, not the repository)

Exact false-ambiguity reproduction for Defect 1 (current unfixed script):
```
ERROR: 'Ok' resolves to more than one declaration in the current tree: .../Theories/Basic.lean, .../Theories/Basic.lean
```
(rc=71, two sibling declarations `theorem Ok.adj` / `theorem Ok.good` both truncating to `Ok`,
manifest's `theorem_names` pre-recorded as `["Ok"]` by the same truncation bug.)

Exact `--compile` exit-74 reproduction for Defect 2 (current unfixed script, real toolchain,
`variable (f : Nat -> Nat)` dropped, `apply_f (n : Nat) : f n = f n := sorry` left referencing
`f` in function-application position):
```
error: Function expected at
  f
but this term has type
  ?m.1
...
Hint: The identifier `f` is unknown, and Lean's `autoImplicit` option causes an unknown
identifier to be treated as an implicitly bound variable with an unknown type. ...
```
(rc=74.)

Exact content-drop reproduction for Defect 3 (current unfixed script, `--dry-run`, no compile
needed): the assembled module prints `theorem comm ... := sorry` followed immediately by a blank
line and then `theorem succ_pos ... := sorry`, with the intervening `variable (n : Nat)` line
absent from the output entirely.

### Regression-suite confirmation

`test-lean-challenge-snapshot.sh` (53 cases: R1-R23 plus mutation checks, M1-M6, C1-C5, Z1-Z4,
S1-S6, AV1/AV-S1/AV-S3, G1), re-run unmodified against a scratch copy of the script carrying only
the two one-line changes above (`TOOL_SRC` override, fixtures symlinked unchanged): **53
passed, 0 failed, 0 skipped.**
