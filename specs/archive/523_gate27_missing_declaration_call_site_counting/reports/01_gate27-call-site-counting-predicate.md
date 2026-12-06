# Research Report: Task #523

**Task**: 523 - Make Gate 27 MISSING_DECLARATION count call sites, not whole-file substring mentions
**Started**: 2026-12-06
**Completed**: 2026-12-06
**Effort**: low
**Dependencies**: Task 448, Task 511
**Sources/Inputs**: Codebase (direct read of the source store at creation time, re-verified live), a sibling lint's existing precedent, a live empirical scan of the entire scan corpus
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The defect is real and exactly as described: `classify_file()`'s `MISSING_DECLARATION` check in
  `agent-system/extensions/core/scripts/lint/lint-subject-resolution-declaration.sh` (current
  lines 240-248) counts whole-file `grep -c` substring occurrences of
  `common_test_resolve_subject` and `common_test_declare_subject`, so a header comment that
  names the resolver identifier without also naming the declarer identifier is enough to flip a
  fully compliant suite to resolve-count > declare-count.
- This codebase already has a proven fix for exactly this shape of problem in a sibling lint:
  `lint-test-harness-adoption.sh`'s `call_re()` helper anchors a bare-name match to COMMAND
  POSITION (preceded by start-of-line, a command separator, or a shell keyword; followed by
  whitespace and an argument-looking character) and excludes full-line comments. Reusing that
  exact pattern for `common_test_resolve_subject`/`common_test_declare_subject` closes the
  reported defect.
- I mechanically verified the proposed predicate against every file in the live scan corpus
  (`agent-system/extensions/core/scripts/tests/*.sh`, 201 files). Exactly one file's raw
  resolve/declare counts change (the lint's own self-test fixture, already permanently
  allowlisted at Layer 2 for an unrelated, pre-existing reason) and its final pass/fail verdict
  does not change either way. Every other file's verdict is identical under both predicates.
  Gate 27 stays green end to end under the proposed fix.
- Recommended direction: **Candidate (2)** from the task description (call-shape anchoring, with
  full-line-comment stripping folded in for free since the sibling lint's `call_re` shape already
  excludes comment lines) -- not candidate (1) alone (too weak: still substring-based, still
  trips on a quoted description string) and not the fuller candidate (3) (quoted-fixture-body
  tracking buys nothing extra on the live corpus; the one file that would need it is already
  allowlisted for a separate reason, and a regex-only lint cannot reliably track quoting anyway,
  per that same sibling lint's own stated limitation).

## Context & Scope

Scope is narrow and explicit per the task description: only check 3 (`MISSING_DECLARATION`)'s
counting predicate is in question. `HAND_DUP`, `INLINE_LOOP`, and `UNMIGRATED_IMPLICIT_ORDER`
(checks 1, 2, and 4) are settled and untouched by anything below; nothing in this report
revisits them. The Layer-2 file allowlist mechanism, its existing permanent entries, and the
deliberately narrow `scripts/tests/` scan corpus are likewise out of scope and unchanged.

I re-derived every file, line number, and script behavior directly against the live source store
at research time (2026-12-06), per the task's own PROVENANCE instruction; line numbers below are
current, not copied from the task description (which itself warns that line numbers move).

## Findings

### Codebase Patterns

**The exact defect, re-verified live.** `lint-subject-resolution-declaration.sh`'s
`classify_file()` (current lines 240-248):

```bash
    resolve_subject_count="$(grep -c 'common_test_resolve_subject' "$f" 2>/dev/null || true)"
    declare_subject_count="$(grep -c 'common_test_declare_subject' "$f" 2>/dev/null || true)"
    resolve_subject_count="${resolve_subject_count:-0}"
    declare_subject_count="${declare_subject_count:-0}"
    if [[ "$resolve_subject_count" -gt "$declare_subject_count" ]]; then
        hits="$hits MISSING_DECLARATION"
    fi
```

Confirmed by direct construction: a fixture with one genuine, correctly-paired
`common_test_resolve_subject`/`common_test_declare_subject` call plus a single header comment
reading "the shared resolve-subject helper" would NOT trip this (the comment doesn't contain the
literal identifier). But a comment that instead names the identifier literally --
`# ... for common_test_resolve_subject below` -- does trip it: measured 2-vs-1 on a
one-call-pair fixture carrying exactly that comment, confirming the false-positive mechanism
exactly as the task describes.

**A proven, in-corpus precedent for the fix exists and should be reused rather than
reinvented.** `agent-system/extensions/core/scripts/lint/lint-test-harness-adoption.sh` solves
the structurally identical problem (bare-name detection that must not trip on prose) for
`pass`/`fail`/`info`. Its `call_re()`:

```bash
call_re() {
  local name="$1"
  printf '(^|[;&|(){]|\bthen\b|\bdo\b|\belse\b|\belif\b)[[:space:]]*%s\b[[:space:]]+["'"'"'$A-Za-z0-9_-]' "$name"
}
```

combined with excluding full-line comments (`grep -vE '^[0-9]+:[[:space:]]*#'` on the
`grep -n` output) is exactly candidate (2) from the task description, already battle-tested in
this codebase, with its own documented KNOWN LIMITATION paragraph (regex-only, cannot see
through a variable-indirected call, cannot fully distinguish an in-command-position match
inside a quoted string from a real call without a real shell parser) that doubles as the
starting point for this lint's own rewritten limitation block.

**Empirical validation against the full live corpus (not just the cited files).** I ran both the
current predicate and the proposed call-shape-anchored predicate over every `*.sh` file in the
default scan root (`agent-system/extensions/core/scripts/tests/`, 201 files found by the lint's
own `find`) and diffed the resulting MISSING_DECLARATION verdict per file. Search pattern used
for the sweep: `for f in agent-system/extensions/core/scripts/tests/*.sh; do <old-count> vs
<new-count via call_re> ; done`, cross-checked by a second, independently-shaped pass that lists
every line matching the bare substring per function and subtracts the lines also matched by the
call-shape regex, to catch any call site the new regex might silently drop. Result:

- **Exactly one file's verdict changes under the raw count**:
  `scripts/tests/test-lint-subject-resolution-declaration.sh` goes from `(6,6,not flagged)` to
  `(3,2,flagged)`. This file is this lint's own fixture test and already carries a *permanent*
  Layer-2 allowlist entry for an unrelated, pre-existing reason (its own seeded-violation
  fixtures are heredoc-embedded literal strings reproducing the bad shapes, necessarily present
  to prove the lint detects them). Because the allowlist exemption is independent of the raw
  count, the file's final pass/fail outcome is unchanged either way -- it was already exempt, and
  stays exempt.
- **No other file's verdict changes.** The five already-reworded suites named in the task
  description (`test-force-phases.sh`, `test-lint-json-channel-discipline.sh`,
  `test-orchestrate-build-dispatch.sh`, `test-orchestrate-suggest-next-batch.sh`,
  `test-reconcile-demote-stranded.sh`) and the four cited as "accidentally balanced"
  (`test-dispatch-metrics.sh`, `test-common-lib.sh`, `test-lint-test-harness-adoption.sh`,
  `test-validate-state.sh`) all stay `not flagged` under the new predicate too, confirmed
  individually.
- Live run of the lint itself, today, on the unmodified source store: `Files checked: 201`,
  `Files exempted: 4`, `Total violations: 0`, exit 0. Gate 27 is currently green.
- The second-pass cross-check (lines matching the bare substring but NOT the call-shape regex)
  surfaced two categories of genuine call sites the call-shape regex does not individually count:
  (a) a small number of calls in `test-common-lib.sh` prefixed by an inline environment-variable
  assignment (`CORE_TEST_SUBJECT_MODE="source-store" common_test_resolve_subject ...`) -- that
  file is already permanently allowlisted (it is the function's own regression suite), so this
  has no effect on any live verdict; (b) two suites
  (`test-orchestrate-conclusion-roadmap.sh`, `test-orchestrate-recap.sh`) route the resolve call
  through a one-line local wrapper function (`resolve() { common_test_resolve_subject ... ; }`),
  so the identifier's call-shape line appears once per file no matter how many times the
  wrapper is invoked -- but since the paired `common_test_declare_subject` calls in both files
  are direct (16 and 4 occurrences respectively), the imbalance runs the "safe" direction
  (declare-count far exceeds resolve-count) and neither file is at risk of a false positive from
  this. No live file is pushed toward a false MISSING_DECLARATION by either category.

**The documentation describing this lint is already written for the call-shape behavior, not
the mention-counting behavior.** `context/standards/shell-script-testing.md` (current lines
289-295) reads: "flags a new suite reintroducing any of the three undeclared shapes above, or a
`common_test_resolve_subject` **call** with no paired `common_test_declare_subject`". Adopting
the call-shape predicate makes this sentence literally true as written -- no documentation edit
is needed in this specific sentence if candidate (2) is chosen. (It would need a correction only
if the predicate stayed substring/mention-based, which is not the recommended direction.) I
found no other file in the repository describing the counting behavior that would need
reconciling.

### External Resources

Not applicable -- this is a pure codebase-internal shell-lint defect with an in-repo precedent
already covering the fix shape; no external library or documentation was consulted.

### Generated/Derived Companion Surfaces

- `agent-system/extensions/core/index-entries.json`'s entry for
  `standards/shell-script-testing.md` carries a mechanically-generated `line_count` field
  (currently `1603`), owned by `agent-system/extensions/core/scripts/generate-context-line-counts.sh`.
  If the KNOWN LIMITATION rewrite (and the VERIFICATION OBLIGATION's optional doc correction, if
  any wording changes) alters that file's line count, this field goes stale and must be
  regenerated: `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only context/standards/shell-script-testing.md`
  (the narrowed `--only` form, since this task shares the working tree with concurrent siblings
  and must not sweep in unrelated drift). Only the `line_count` field is generated; the entry's
  `summary`/`keywords`/`domain` fields are hand-authored and are not touched by this generator.
  No other field of that entry, and no other generated surface, is implicated: the lint script
  and its test suite are hand-authored, not generated, and `gate-registry.data`'s Gate 27 row
  (`scripts/gate-registry.data:166`) names only the script path and corpus glob, carrying no
  behavior description that would go stale.

## Recommendations

1. **Adopt candidate (2): call-shape anchoring, reusing `lint-test-harness-adoption.sh`'s
   `call_re()` pattern verbatim (renamed to avoid any identifier clash, e.g. `subj_call_re()`),
   applied to both `common_test_resolve_subject` and `common_test_declare_subject`, with
   full-line comments excluded from the match** (the same `grep -vE '^[0-9]+:[[:space:]]*#'`
   step the sibling lint already uses). Concretely, replace the two `grep -c` lines in
   `classify_file()` with, for each of the two identifiers:
   ```bash
   count="$(grep -nE "$(subj_call_re "$ident")" "$f" 2>/dev/null \
            | grep -vcE '^[0-9]+:[[:space:]]*#' || true)"
   ```
   I confirmed this exact pipeline shape, with the trailing `|| true`, returns `0` (not a script
   abort) under `set -euo pipefail` when a file has zero matches, and returns the correct count
   otherwise -- verified against both a zero-match file and `test-force-phases.sh` (11 resolve /
   11 declare, matching its real call-site count exactly, comments excluded).
2. **Do not pursue candidate (1) alone** (comment-stripping with no call-shape anchor): it still
   substring-matches a quoted prose description or a heredoc-embedded fixture string, so it does
   not close the full false-positive class the task asks to close, and candidate (2) subsumes it
   at no extra cost here.
3. **Do not pursue the "quoted fixture body" half of candidate (3)** as part of this fix. The
   only live file where it would matter (the lint's own self-test, whose heredoc fixtures are
   genuine call-shaped code) is already permanently allowlisted for an independent, pre-existing
   reason, so tracking quote state buys zero additional live-corpus correctness, and a
   regex-only lint cannot do so reliably anyway (the sibling lint's own KNOWN LIMITATION
   concedes exactly this: "no regex-only lint can fully distinguish 'inside a string literal'
   from 'in command position' without a real shell parser"). Candidate (2) alone is the right
   altitude.
4. **Rewrite the KNOWN LIMITATION block** (current lines 42-51) to drop the "regex-only,
   FILE-level (not call-site-level) content lint" framing for check 3 specifically (it becomes
   genuinely call-site-anchored) while keeping it accurate for checks 1, 2, and 4 (which remain
   file-level structural checks, unchanged). State plainly that check 3 now requires the
   identifier to appear in command position and excludes full-line comments, but still cannot
   see through a variable-indirected call or a heredoc/string-literal fixture that happens to be
   call-shaped (the one case still carried by the existing Layer-2 allowlist entry, unaffected by
   this change).
5. **No change needed to `context/standards/shell-script-testing.md`'s lines 289-295** under
   this recommendation -- see Findings above; that sentence becomes accurate as written once the
   predicate is call-shape-anchored. If a different direction is chosen at plan/implement time
   (predicate stays substring-based), that sentence would instead need an explicit correction
   stating comments are not exempt from the count.
6. **Verification obligation checklist carried forward to plan/implement**, each already
   confirmed feasible in this research pass: Case 3 of
   `test-lint-subject-resolution-declaration.sh` (current lines 110-133) stays green unmodified
   (the new predicate still flags its seeded missing-declaration fixture: 1 call-shaped resolve,
   0 declare). A new case must be added, RED on the current predicate and GREEN after the fix,
   using a fixture shaped exactly like the one constructed during this research:
   ```bash
   #!/usr/bin/env bash
   # This suite sources lib/common.sh for common_test_resolve_subject below.
   SUBJECT="$(common_test_resolve_subject "foo" "deployed" "/a/foo.sh" "/b/foo.sh")"
   common_test_declare_subject "$SUBJECT"
   EOF
   ```
   asserting exit 0 (not flagged). Gate 27 in `verify-deploy.sh` (current lines 2754-2772) needs
   no changes; it only invokes the lint with `--verbose` and stays green per the empirical sweep
   above.

## Decisions

- **Counting predicate direction**: call-shape anchoring (candidate 2), reusing
  `lint-test-harness-adoption.sh`'s `call_re()` precedent verbatim rather than inventing a new
  pattern. Rationale: it is already proven correct in this exact codebase for the identical
  class of problem, it closes 100% of the live false-positive risk measured, and it costs
  nothing extra over candidate (1) while candidate (3)'s extra complexity buys nothing
  measurable here.
- **"Restoring the de-identified prose" (VERIFICATION OBLIGATION's open question)**: do this in
  the same implementation pass, not as deferred follow-up. All five suites
  (`test-force-phases.sh` lines 25/50/90, `test-lint-json-channel-discipline.sh` line 18,
  `test-orchestrate-build-dispatch.sh` line 9, `test-orchestrate-suggest-next-batch.sh` line 68,
  `test-reconcile-demote-stranded.sh` line 33) are a small, mechanical reword back to naming the
  identifier directly, and doing it here is the only way to demonstrate end-to-end, on the real
  corpus, that the standing trap is actually gone for the next author -- not merely that a
  synthetic fixture passes. Re-derive the exact line set by grep before editing, per the task's
  own caution that two of the five may predate the workaround for unrelated reasons; re-reading
  each site in context (not just grepping the phrase) is still required before rewording it.
- **Documentation**: no edit to `shell-script-testing.md`'s behavior-describing sentence is
  needed under the chosen direction (see Findings/Recommendations above); only the lint script's
  own KNOWN LIMITATION header needs rewriting, as the task already requires.

## Risks & Mitigations

- **Risk**: the call-shape regex could miss a real call site shaped unusually (e.g. assembled
  behind an environment-variable prefix or a wrapper function), systematically under-counting
  one side and reintroducing a false positive elsewhere in the corpus that this research did not
  happen to construct. **Mitigation**: the full-corpus empirical sweep above is the direct
  answer -- it is not a sample, it is every file the lint actually scans by default (201 files),
  and it shows zero new false positives beyond the one file already allowlisted for an unrelated
  reason. Re-run the same sweep after the real edit lands, before considering the fix complete,
  since a hand-transcribed regex can differ subtly from what was tested here.
- **Risk**: a future new suite could still trip a false positive if it indirects BOTH
  `common_test_resolve_subject` and `common_test_declare_subject` through wrapper functions
  called an unequal number of times (e.g. a wrapper calling resolve once internally but the
  caller invoking declare directly many times, or vice versa in the unsafe direction). This is a
  real residual limitation of any call-site-counting approach, not fully closed by this fix.
  **Mitigation**: name it explicitly in the rewritten KNOWN LIMITATION block (candidate action
  item 4 above) rather than leaving it to be rediscovered as a fresh incident; the Layer-2
  allowlist remains the correct escape valve for any suite that genuinely needs such an
  indirection shape.
- **Risk**: rewording the KNOWN LIMITATION block's prose (and, if needed, any other sentence in
  `shell-script-testing.md`) shifts line counts and stales the generated `line_count` index
  field for the doc, as flagged under Generated/Derived Companion Surfaces. **Mitigation**:
  explicit `--only`-scoped regeneration call named above; trivial to run as the final step of
  implementation, before the deploy-and-verify cycle.

## Context Extension Recommendations

None. This is a narrow, already-well-documented corner of an existing, already-documented
convention (`shell-script-testing.md`'s "Explicit deployed/source-store subject resolution"
section); no new standing context file is warranted, and the existing KNOWN LIMITATION
header-comment convention this cluster of lints already follows (shared across
`lint-verdict-extraction-anchoring.sh`, `lint-state-writer-boundary.sh`, and
`lint-test-harness-adoption.sh`) is sufficient as a home for the rewritten limitation text.

## Appendix

Search queries / commands used (all direct shell commands against the live source store, no web
search was needed):

- `grep -n` sweeps of `classify_file()`, the KNOWN LIMITATION block, and the Layer-2 allowlist in
  `lint-subject-resolution-declaration.sh`.
- Construction and live execution of a minimal false-positive fixture (comment naming the
  resolver identifier only, one correctly-paired real call) against both the current `grep -c`
  predicate and the proposed call-shape predicate, confirming the 2-vs-1 flag / 1-vs-1 no-flag
  split.
- A full-corpus comparison script iterating every `*.sh` file under
  `agent-system/extensions/core/scripts/tests/` (the lint's own default scan root, 201 files),
  computing both predicates' resolve/declare counts and diffing the resulting flagged/not-flagged
  verdict per file.
- A second, independently-shaped cross-check: for each file and each of the two identifiers,
  listing every line matching the bare substring that the call-shape regex does NOT also match,
  to find any real call site the new regex silently drops, and inspecting each such line's
  context directly (`test-common-lib.sh`'s env-var-prefixed calls; the two files routing through
  a one-line `resolve()` wrapper).
- Direct read of `lint-test-harness-adoption.sh`'s `call_re()`/`def_re()` implementation as the
  reuse precedent.
- Direct read of `common.sh`'s `common_test_resolve_subject`/`common_test_declare_subject`
  definitions and header comments to confirm the real call shapes these functions are invoked in.
- `grep -n` against `context/standards/shell-script-testing.md`,
  `scripts/gate-registry.data`, and `scripts/verify-deploy.sh` to confirm Gate 27's wiring and the
  documentation's current wording.
- `grep -n "shell-script-testing"` against `agent-system/extensions/core/index-entries.json` and
  a read of `generate-context-line-counts.sh`'s header to confirm the generated `line_count`
  companion-surface finding.
- Live execution of `lint-subject-resolution-declaration.sh --verbose` against the unmodified
  source store, confirming the current green baseline (201 checked, 4 exempted, 0 violations).
