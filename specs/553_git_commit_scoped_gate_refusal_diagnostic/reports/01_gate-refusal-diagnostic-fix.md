# Research Report: Task #553

**Task**: 553 - git-commit-scoped.sh's PARTIAL-commit/non-blocking misattribution on a pre-commit-hook refusal
**Started**: 2026-12-09T11:23:42Z
**Completed**: 2026-12-09T13:40:00Z
**Effort**: medium
**Dependencies**: None (the dispatch's prospective #839/548 sequencing edge is now moot -- see Findings)
**Sources/Inputs**: Codebase (`agent-system/extensions/core/scripts/git-commit-scoped.sh` and its
test suite), a live scratch-repo reproduction of the refusal shape, `specs/state.json`,
`specs/548_plan_contingency_file_scope_and_containment_drop/summaries/01_*.md`
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The defect is confirmed END-TO-END by direct reproduction (upgraded from the dispatch's
  "not yet reproduced" status): a planted pre-commit hook that refuses a staged `.lean`-touching
  commit (mirroring the typst-sync gate's shape) makes `git-commit-scoped.sh` print the V8
  `"PARTIAL commit ... silent-staging-drop defect"` ERROR and the `"non-blocking"` NOTE, while
  `commit_exit` stays `1` (git's own code, unchanged) and the hook's own authoritative text lands
  only on STDOUT via the unconditional `echo "$commit_output"`, never on STDERR where the
  misleading ERROR/NOTE lines live.
- Option (a) -- a generic, hook-agnostic refusal classification -- is sufficient on its own,
  confirmed by reproduction, not just by design preference. No typst-specific text is needed.
- The generic discriminator: on a nonzero `commit_exit`, git's OWN "nothing changed" outcome
  always emits one of a small, fixed set of literal English phrases (`nothing to commit`,
  `nothing added to commit`, `no changes added to commit`) that a refusing hook's own text does
  not reproduce. Absence of all three phrases on a nonzero `commit_exit` reliably means "the
  commit failed for some other reason" -- most commonly a refusing hook -- and the captured
  output is that reason's own text, not a second-hand description of it.
- The recommended fix is a single classification variable plus two small guard changes at the
  existing post-commit reporting block (around git-commit-scoped.sh:1498-1566): gate the existing
  V8 "silent-staging-drop" ERROR print on NOT being this refusal shape, and replace the
  unconditional `"non-blocking"` NOTE with a branch that, for this shape, re-emits the captured
  `commit_output` on STDERR under a new, correctly-labeled, BLOCKING ERROR. No exit code changes.
- The territory concern the dispatch raised (sequencing after record #839, deployed-numbered
  #548) is stale and resolved: #548 is now `[COMPLETED]` and its own summary states explicitly it
  made **no change to `git-commit-scoped.sh`** (Decision 1 rejected a new flag; Decision 2
  rejected widening file_scope) and explicitly excluded `test-git-commit-scoped.sh` from its own
  touched suites. `specs/state.json`'s entry for project 553 carries `depends_on: null`. This
  record can proceed independently; no dependency edge is needed.

## Context & Scope

Researched: (1) whether the dispatch's source-reading-only mechanism claim holds under direct
reproduction; (2) which of the two candidate designs (generic (a) vs. typst-specific (b)) the
evidence supports; (3) the precise code location and minimal-diff shape of the fix; (4) whether
the territory/sequencing concern against record #839/#548 still holds; (5) what the new test
fixture needs to assert. Out of scope (per the dispatch): the typst gate itself, the stray
`947dd9e8d` commit, plan-authoring guidance (owned by record #785), and the two explicitly
excluded findings from the same originating run.

## Findings

### Codebase Patterns

**The exact post-commit control flow** (`agent-system/extensions/core/scripts/git-commit-scoped.sh`,
lines 1490-1619; identical in the deployed `.claude/scripts/git-commit-scoped.sh` copy --
confirmed byte-identical via `diff`):

1. `run_scoped_commit()` (lines 1490-1496) runs `git commit -m "$full_message" --
   "${pathspecs[@]}" 2>&1` (or a bare `git commit` for the unrelated cached-untracking shape) --
   the `2>&1` means a refusing hook's own stderr text is captured into `commit_output` alongside
   anything git itself prints.
2. Lines 1498-1513 set `commit_exit` (with one bounded `index.lock` retry, irrelevant here).
3. Line 1515, unconditional: `echo "$commit_output"` -- this is a plain, unredirected `echo`, so
   it goes to the script's STDOUT. This is the only place the hook's own text is surfaced.
4. Lines 1517-1552: the V8 post-commit integrity gate runs **unconditionally regardless of
   `commit_exit`** (its own header comment at lines 90-94 says so explicitly) and, on any
   mismatch, unconditionally prints the ERROR attributing the mismatch to "Verified Finding
   V8" / "the silent-staging-drop defect" on STDERR (lines 1547-1552) -- with no guard on
   `commit_exit` at the print site at all (only the later *exit-code* decision at lines 1573-1575
   is guarded on `commit_exit -eq 0`).
5. Lines 1564-1566, unconditional on `commit_exit -ne 0`: `echo "NOTE: Nothing to commit or git
   commit failed (non-blocking)" >&2` -- this single NOTE covers both the genuinely benign
   empty-diff no-op AND a hard commit/hook failure, mislabeling the latter as non-blocking.
6. The V8 exit-code decision (lines 1568-1575) is already correctly guarded on
   `commit_exit -eq 0`, so a refusal (nonzero `commit_exit`) never reaches the dedicated exit `5`
   -- the script already falls through to `exit "$commit_exit"` (line 1619), git's own code. This
   confirms the dispatch's claim (4): **the defect is purely textual; the exit code is already
   correct and must not change.**

**Why every path trips V8 on a refusal.** V8's pre-commit intent snapshot (not shown above, taken
before `git add`) records, for every surviving positive pathspec, either its working-tree content
hash or an `absent` sentinel. When a hook refuses the commit, HEAD never advances, so every
snapshotted path's post-commit state is read off the UNCHANGED, pre-attempt HEAD. For a path that
was never tracked before (the common case for a new `.lean` file), that comparison is always
"absent from HEAD" against an intended present-with-content snapshot -- i.e. every refusal of a
new-file commit mechanically mismatches, with no exception. This is why the V8 ERROR fires on
100% of hook refusals that include at least one new/modified case-1 path, not merely sometimes.

### Reproduction (new -- upgrades the dispatch's "not yet reproduced" status)

Built a scratch repo under `/tmp` with `git-commit-scoped.sh` and its runtime dependencies copied
in (mirroring the test suite's own `build_repo`/`run_commit` harness), set
`core.hooksPath=.githooks`, and planted:

```bash
#!/usr/bin/env bash
staged=$(git diff --cached --name-only)
if echo "$staged" | grep -q '\.lean$'; then
  echo "ERROR: staged .lean changes require a regenerated typst/generated/status.typ. Run: lake build && bash scripts/typst-sync-check.sh --fix && git add typst/generated/status.typ" >&2
  exit 1
fi
exit 0
```

Then staged a new `FormalSystem/Foo.lean` and ran
`git-commit-scoped.sh --message "..." --session sess_test -- FormalSystem/Foo.lean`. Measured,
split by stream (`>stdout 2>stderr`):

- Exit code: `1` (git's own code -- unchanged, confirming acceptance criterion 5).
- STDOUT: exactly the hook's own one-line refusal text (the authoritative cause, including its
  own remedy command) -- and nothing else.
- STDERR: the V8 `"PARTIAL commit ... silent-staging-drop defect"` ERROR naming
  `FormalSystem/Foo.lean` as "absent from HEAD", followed by
  `"NOTE: Nothing to commit or git commit failed (non-blocking)"`.

This is an exact, mechanical reproduction of the dispatch's three numbered claims (1)-(3), and
confirms the mechanism is real, not merely plausible from source reading.

### Design Question: Option (a) vs (b)

Confirmed sufficient with option (a) alone, by reproduction, not just by preference:

- Git's own "nothing changed" outcome for the scoped `git commit -- <pathspec>` form this script
  actually uses is always one of three fixed English literals present verbatim in the installed
  git binary (`strings $(which git)`, git 2.54.0): `"nothing to commit"` (and its three
  elaborations), `"nothing added to commit but untracked files present"`, or `"no changes added
  to commit"`. None of these three substrings appeared in the hook-refusal reproduction's
  captured output above, nor would they appear in any other hook's arbitrary refusal text (a
  hook that happened to print one of git's own literal phrases would be a vanishingly unlikely,
  self-inflicted collision, not a design gap).
- A single `grep -qE` check against `commit_output`, gated on `commit_exit -ne 0`, reliably tells
  the benign empty-diff no-op apart from every other commit-failure shape, including but not
  limited to a refusing pre-commit hook, WITHOUT reading or naming any hook's identity.
- The hook's own text already names its remedy (confirmed both by the dispatch's citation of the
  real `.githooks/pre-commit` text and by the synthetic reproduction above); re-emitting it on
  STDERR (where the reproduction shows it currently does NOT reach) is sufficient to satisfy
  acceptance criteria 3 and 4 without any typst-specific string.
- Conclusion: **adopt (a) only.** (b) is unneeded; no repository-specific hook knowledge should
  be hard-coded into the script.

### Recommended Change (minimal diff, textual only)

All line numbers below are current in both the source-store copy
(`agent-system/extensions/core/scripts/git-commit-scoped.sh`) and the deployed mirror
(`.claude/scripts/git-commit-scoped.sh`), confirmed byte-identical at research time -- re-verify
at implementation time, since this is a live file other tasks may also touch.

1. **New classification**, inserted after `commit_exit` is finalized (after line 1513, before the
   unconditional `echo "$commit_output"` at line 1515):

   ```bash
   commit_benign_noop="false"
   if [ "$commit_exit" -ne 0 ] && echo "$commit_output" | grep -qE 'nothing to commit|nothing added to commit|no changes added to commit'; then
     commit_benign_noop="true"
   fi
   ```

2. **Gate the existing V8 ERROR print** (lines 1547-1552) so it no longer fires its
   "silent-staging-drop defect" attribution for a refusal/failure shape (it must keep firing,
   unchanged, for `commit_exit -eq 0` -- the shape it genuinely owns):

   ```bash
   if [ "${#v8_mismatches[@]}" -gt 0 ] && { [ "$commit_exit" -eq 0 ] || [ "$commit_benign_noop" = "true" ]; }; then
     echo "ERROR: ... (unchanged text) ..." >&2
     ...
   fi
   ```

3. **Replace the unconditional NOTE** (lines 1564-1566) with a branch that keeps today's exact
   text for the genuinely benign case and, for every other nonzero-exit case, emits a new,
   correctly-labeled, BLOCKING diagnostic that re-surfaces the already-captured `commit_output` on
   STDERR (it is already on STDOUT via line 1515; duplicating it onto STDERR is what makes it
   reach a caller that only inspects STDERR, which the reproduction shows is exactly the channel
   the misleading ERROR/NOTE currently occupy alone):

   ```bash
   if [ "$commit_exit" -ne 0 ]; then
     if [ "$commit_benign_noop" = "true" ]; then
       echo "NOTE: Nothing to commit or git commit failed (non-blocking)" >&2
     else
       echo "ERROR: git-commit-scoped.sh's commit attempt was refused or failed for a reason other than an empty working-tree diff -- this is BLOCKING, not non-blocking, and is not Verified Finding V8's silent-staging-drop defect (no commit was created, so nothing was silently dropped from one). The authoritative cause is captured verbatim below, from git or the commit hook itself; resolve it -- and run any remedy command it names -- before retrying this commit:" >&2
       echo "$commit_output" >&2
     fi
   fi
   ```

No change anywhere to `commit_exit`, to the V6/V8/V9/V10/V13 exit-code decisions below this
block, or to any gate upstream of the commit attempt (V2-V14). `git-commit-phase.sh`, which
forwards `git-commit-scoped.sh`'s exit code verbatim and never parses its stdout/stderr text,
needs no change and gains the corrected diagnostic for free.

**Residual worth flagging for the plan, not blocking**: the three benign-noop literals are git's
own English-locale strings; the script does not currently force `LC_ALL=C`/`LANG=C` anywhere. A
non-English locale in the invoking shell would make `commit_benign_noop` misclassify a genuine
empty-diff no-op as a hook failure (fails toward the louder, not the silent, diagnostic -- the
safe direction, but still worth a one-line `LC_ALL=C` prefix on the `git commit` call in
`run_scoped_commit()` if the plan phase wants to close it outright).

### Generated/Derived Companion Surfaces

None identified. This change is confined to one script's in-process diagnostic text and does not
touch, regenerate, or depend on any generated artifact (`typst/generated/status.typ` and the
typst gate itself are explicitly out of scope and unmodified by this change).

## Recommendations

- Implement the three-part textual change above at the named line ranges.
- Extend `agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh` (next free
  house-convention label after the suite's current highest, `DD3`, is `EE1`) with a new fixture
  that plants a REFUSING pre-commit hook (`exit 1`, printing a one-line cause+remedy, mirroring
  this report's reproduction) over a new file pathspec, and asserts: exit code equals the hook's
  own propagated code (not V8's dedicated `5`, not V6's `4`); the hook's own text appears on
  STDERR; the STDERR output does NOT contain `"silent-staging-drop"` / `"Verified Finding V8"`;
  and HEAD is unchanged (`rev-list --count` steady). Add a companion negative-control case
  confirming X1's existing hook-exits-0-but-drops-content fixture is unaffected (X1 already
  exists and is unchanged by this design, since it has `commit_exit -eq 0`; a plan can cite X1
  rather than duplicate it).
- Treat the `LC_ALL=C` residual as an explicit, small plan decision point (adopt or explicitly
  decline with a one-line rationale) rather than silently deferring it.

## Decisions

- Adopt option (a) (generic refusal classification) only; option (b) (typst-specific
  pattern-matching) is not needed -- settled by direct reproduction, not merely by the dispatch's
  stated preference.
- No dependency edge against record #548 (deployed-numbered; the dispatch's prospective "#839")
  is needed. `specs/state.json` already carries `depends_on: null` for this task, and #548's own
  summary confirms zero code changes to `git-commit-scoped.sh` or its test suite, so there is no
  structural change to sequence after.

## Risks & Mitigations

- **Risk**: a hook's own refusal text coincidentally contains one of the three benign-noop
  literals, causing `commit_benign_noop` to misclassify a hard refusal as the soft NOTE.
  **Mitigation**: this is already the status quo's own ambiguity surface (the existing V6 gate at
  lines 1554-1562 already accepts this same imprecision for a different drop class, per its own
  header comment at lines 150-163, "deliberately does NOT try to distinguish 'nothing to commit'
  from 'git commit genuinely failed' by parsing commit output"); the new behavior is strictly an
  improvement over today's unconditional mislabeling, not a new failure mode, and the EE1 fixture
  recommended above exercises the one real-world shape (a hook's own prose) that must not trigger
  a false benign classification.
- **Risk**: a locale other than `C`/`en_US` on the invoking shell. **Mitigation**: see the
  `LC_ALL=C` residual above; flagged as a plan decision point, not silently absorbed.
- **Risk**: another in-flight task edits the same post-commit reporting block concurrently.
  **Mitigation**: #548 is confirmed complete with zero edits to this file (see Decisions); no
  other open record was found claiming this exact `file_scope` pair during this research pass
  beyond the already-resolved #548/#839.

## Context Extension Recommendations

- **Topic**: the hook-refusal-vs-silent-drop distinction in `git-commit-scoped.sh`'s own exit-code
  contract.
- **Gap**: `context/standards/git-staging-scope.md`'s existing exit-code table (around its own
  codes `4`/`5`/`non-blocking NOTE` rows) documents V6/V8's existing shapes in detail but has no
  row or section naming the new refusal-classification behavior this change introduces.
- **Recommendation**: once implemented, add one short subsection (or table row) to
  `git-staging-scope.md` naming the `commit_benign_noop` classification and its STDERR
  re-emission, cross-referenced from the exit-code table's existing non-blocking-NOTE prose, so a
  future reader of that standard does not have to re-derive the distinction from the script's own
  source comments.

## Appendix

- Direct source reads: `agent-system/extensions/core/scripts/git-commit-scoped.sh` (full header
  comment, lines 438-1619 of the post-parse body), confirmed byte-identical to
  `.claude/scripts/git-commit-scoped.sh` via `diff`.
- `agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh`: read the X1/X2-X8 V8
  fixture series (lines ~570-800) and the full case-label inventory (`grep -oE` over `"[A-Z]+[0-9]+:`)
  to determine the next free house-convention label (`EE1`) and confirm no existing case already
  exercises a REFUSING (nonzero-exit) hook.
- Live reproduction: scratch repo under `/tmp`, `core.hooksPath=.githooks`, a planted refusing
  pre-commit hook mirroring the typst-sync gate's reported text and remedy, run against the real
  `git-commit-scoped.sh` via the deployed copy's own runtime dependencies
  (`deploy-root-guard.sh`, `task-lock.sh`, `lib/*.sh`).
- `git --version` (2.54.0) and `strings "$(which git)"` grepped for the three benign-noop literal
  families, to ground the generic classification in the actual installed binary rather than
  assumed git documentation.
- `specs/state.json` (`.active_projects[] | select(.project_number==553)`) and
  `specs/548_plan_contingency_file_scope_and_containment_drop/summaries/01_*.md` (full read), to
  re-derive the territory/sequencing claim live rather than trust the dispatch's 35-day-old
  snapshot.
- `agent-system/extensions/core/context/standards/git-staging-scope.md`: grepped for existing
  hook/refusal coverage to ground the Context Extension Recommendation above.
