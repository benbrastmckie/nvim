# Research Report: Task #730

**Task**: 730 - sapience capture coupling: seed-if-absent
**Started**: 2026-12-05T00:00:00Z
**Completed**: 2026-12-05T00:00:00Z
**Effort**: small (one bash file edit, one test-file edit, one doc-amendment edit, one cross-repo handover record)
**Dependencies**: None
**Sources/Inputs**: Codebase read (`setup-sapience-mcp.sh`, `upload.py`, `sapience-mcp-register-project.sh`, `test-sapience-mcp-registration.sh`, `per-repo-scoping.md`, `index-entries.json`)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The dispatch's diagnosis is confirmed exactly as stated by direct code read: `process_capture_set()`'s `on` branch (`agent-system/extensions/sapience/scripts/setup-sapience-mcp.sh:359`) treats `before == disabled` as drift and overwrites it with `on`, while the vendor's own `capture_sync()` (`~/.sapience/upload.py:1090-1129`) is already fully bidirectional and timestamp-arbitrated. No re-derivation was needed; this is a verification pass.
- The fix is a one-line condition change at `setup-sapience-mcp.sh:359`: compare `before` against `absent` instead of against `enabled`.
- None of the file's 72 existing test cases currently assert the old (buggy) overwrite-disabled behavior, so the fix introduces no regressions against the current suite as written — but the suite also contains **no case at all** proving the new seed-if-absent semantics (an existing `disabled` entry left untouched when `on` fires). That gap is the one piece of "also in scope" work that needs net-new cases, not edits to existing ones.
- `per-repo-scoping.md`'s "Capture/Activation Reconciliation" subsection needs a dated amendment, not a rewrite: its "no second writer exists to disagree with it" claim is correct for byte-level serialization and silent about the intent conflict this task resolves.
- The cross-repository correction to `~/.dotfiles/docs/sapience.md` cannot be made from this repository; it has been recorded as an owner handover issue-log entry under this task (see Decisions below) rather than edited.

## Context & Scope

Scope is an edit to the sapience extension's **source store** at
`agent-system/extensions/sapience/` (resolved from `.claude-extensions.json`'s
`.extensions.sapience.source_dir`, confirmed to equal
`/home/benjamin/.config/nvim/agent-system/extensions/sapience`), never the deployed
`.claude/**` mirror. Three files inside that source store are in scope for implementation:
`scripts/setup-sapience-mcp.sh`, `scripts/tests/test-sapience-mcp-registration.sh`, and
`context/project/sapience/domain/per-repo-scoping.md`. A fourth location,
`~/.dotfiles/docs/sapience.md`, is out of edit scope (different repository) and is handled by a
handover record instead.

Research here verifies the existing diagnosis, pins exact line numbers and the exact
one-condition fix, audits the existing test suite against the new semantics to identify exactly
which cases are affected, and reads the doc section that needs the dated amendment.

## Findings

### Codebase Patterns

**The bug, confirmed at `scripts/setup-sapience-mcp.sh:345-384`** (`capture_state_for_path()`
then `process_capture_set()`):

```bash
# capture_state_for_path (lines 319-338): exact-path (never longest-prefix) lookup against
# ~/.sapience/config.json's capture.projects[], echoing "enabled" | "disabled" | "absent".
# process_capture_set (lines 352-384):
if [ "$value" = "on" ] && [ "$before" = "enabled" ]; then      # line 359 -- asymmetric
    log "sapience capture already enabled for $target. No changes needed."
    return 0
fi
if [ "$value" = "off" ] && { [ "$before" = "disabled" ] || [ "$before" = "absent" ]; }; then
    log "sapience capture already ${before} for $target. No changes needed."
    return 0
fi
# ... falls through to `sapience_cli "$value" "$target"` for a disabled-but-wanted-on entry
```

For `value=on`, the only steady state that short-circuits is `before=enabled`. `before=disabled`
and `before=absent` both fall through to `sapience_cli on "$target"`, so a deliberately-disabled
entry is treated identically to a never-seen project and gets `on`-asserted on every session
start where the extension is active. The `off` branch is already symmetric by design (skips on
both `disabled` and `absent`) and is explicitly out of scope per the dispatch's settled owner
decision (a).

**The vendor's bidirectional sync, confirmed at `~/.sapience/upload.py:1090-1129`**
(`capture_sync()`): on each run it `GET`s `/v1/capture`, and if the panel's `panel_at` is newer
than (or not yet applied relative to) the machine's own `capture_panel_at`, it rewrites local
`config.json`'s `capture` key from the panel's value before doing anything else. It then always
`POST`s the machine's own (now possibly panel-adopted) capture map back with `'from': 'machine'`.
This two-way, timestamp-arbitrated exchange is unconditional and independent of this
extension — the hook's own re-assertion on `on` is the only thing in this codebase that can
clobber a panel-originated `disabled` before the next `capture_sync()` round trip gets to
reconcile it, because the hook writes through the same `sapience projects on <path>` CLI path
`capture_sync()` itself uses, at session start, ahead of any sync.

**The fix.** Change line 359's steady-state test from `[ "$before" = "enabled" ]` to
`[ "$before" != "absent" ]`:

```bash
if [ "$value" = "on" ] && [ "$before" != "absent" ]; then
    log "sapience capture already ${before} for $target (seeded only when absent). No changes made."
    return 0
fi
```

This is the entire functional change required in `setup-sapience-mcp.sh`. `capture_state_for_path`
itself (exact-path, never longest-prefix) is correctly left untouched per the dispatch's explicit
instruction — it is load-bearing for the sibling-child-prefix case (test case 60) and is already
documented as such in the function's own header comment (lines 308-318).

**`sapience-mcp-register-project.sh`** (the `SessionStart` hook) needs no code change: it calls
`setup-sapience-mcp.sh --capture-set on|off --project <checkout> --quiet` unconditionally on its
active/inactive branches (hook lines ~230-237) and relies entirely on the writer's own
steady-state check to decide whether anything actually happens. The fix is fully contained in the
writer.

### Generated/Derived Companion Surfaces

- `agent-system/extensions/sapience/index-entries.json` carries a `line_count: 656` entry for
  `project/sapience/domain/per-repo-scoping.md`, which currently matches the file's live line
  count exactly (`wc -l` confirms 656 as of this research pass). Any amendment added to that
  file's "Capture/Activation Reconciliation" subsection will change its line count, and this
  index entry must be updated to the new count in the same change — it is a hand-tracked
  numeric field inside a generated-looking index file, not something a build step recomputes.
  No `line_count` entries exist for `setup-sapience-mcp.sh` or
  `test-sapience-mcp-registration.sh` in `index-entries.json`, so those two files have no
  companion surface to keep in sync.
- No other generated/derived surface (TODO.md rendering, state.json schema, deploy mirror) is
  implicated: this is a source-store-only change and the deploy `.claude/**` mirror is
  regenerated independently, not hand-edited.

### External Resources

- None consulted; this is a pure codebase-diagnosis task with no external library/API surface.

## Test Suite Audit (`scripts/tests/test-sapience-mcp-registration.sh`)

The file currently defines 72 numbered cases. Dispatch-named ranges and their actual relationship
to the fix:

**Writer-level capture-set cases (56-61)** — all **remain valid, unmodified**, under the new
semantics, because none of them exercises `before=disabled` with `value=on`:

| Case | Fixture `before` | `value` | Old behavior | New behavior | Needs edit? |
|------|------------------|---------|---------------|---------------|-------------|
| 56 | absent (no entry) | on | calls `projects on` | calls `projects on` | No |
| 57 | enabled | off | calls `projects off` | calls `projects off` | No (off branch unchanged) |
| 58 | enabled | on | skip (steady state) | skip (steady state) | No |
| 59 | absent, no `sapience` binary | on | silent exit 0 | silent exit 0 | No |
| 60 | absent (exact), enabled (parent prefix) | on | calls `projects on` for child | calls `projects on` for child | No |
| 61 | absent, `--dry-run` | on | reports would-call, no mutation | reports would-call, no mutation | No |

**Hook-coupling cases (66-71)** — same result, all **remain valid, unmodified**:

| Case | Fixture `before` | Branch | Needs edit? |
|------|------------------|--------|-------------|
| 66 | absent | active (on) | No |
| 67 | enabled | inactive (off) | No |
| 68 | enabled (steady state re-run of 66) | active (on) | No |
| 69 | absent, then settled; no binary on second run | active (on) | No |
| 70 | (worktree path-keying; `before` not the variable under test) | active (on) | No |
| 71 | absent for current repo; enabled for vanished sibling (reap path) | active (on) + reap-capture | No |

**The actual gap**: no case in the entire file (56-72, nor anywhere earlier) sets up
`before=disabled` and then calls `--capture-set on` (writer level) or runs the hook against an
`inactive→active` or steady-state-active repo whose exact entry is `enabled: false` (hook level).
This is precisely the scenario the dispatch's Description calls out as the owner-decided behavior
to lock in: "an existing `disabled` entry is left untouched for an active repository." Fixing the
code without adding this case would leave the regression invisible to the suite — the existing
72 cases would all stay green whether or not the fix is present, since every one of them already
starts from a state the fix doesn't change the handling of.

**Recommendation for the plan/implementation phase**: add two **new** cases rather than
renumbering 56-72 (cheap: the file has no case-number cross-references outside its own inline
comments, and inserting mid-sequence would force renumbering every case after the insertion
point for no benefit):

1. A writer-level case (e.g. appended after case 61, numbered 73) — fixture: `capture.projects`
   has one exact-path entry at `enabled: false` for `$PROJ`; invoke
   `--capture-set on --project "$PROJ" --quiet`; assert `CALLS = 0` (stub never invoked) and the
   entry's `enabled` is still `false` after the call. This is the direct unit-level proof of the
   fix, mirroring case 58's structure but with `enabled: false` in the fixture instead of `true`.
2. A hook-level case (e.g. appended after case 71, numbered 74) — fixture: repo's
   `.claude-extensions.json` shows `status: active`; `capture.projects` already has an exact
   entry at `enabled: false` for the checkout; run the hook; assert no stub call, the entry
   stays `enabled: false`, and the hook's output is `{}` (the steady-state silent case, matching
   case 68's assertion shape). This closes the loop at the layer the dispatch's acceptance
   criterion ("an active repository with a `disabled` exact-path entry is left untouched across
   a session start") is actually phrased at.

Both new cases reuse existing harness helpers already in the file (`build_sapience_stub`,
`sapience_stub_call_count`, `sapience_stub_last_args`, `WRITER_SRC`/`HOOK_SRC` fixture copying) —
no new test infrastructure is needed.

## Recommendations

- Apply the one-line condition change at `setup-sapience-mcp.sh:359` exactly as shown above
  (`!= "absent"` in place of `= "enabled"`), updating the `log` message text to name the
  seed-if-absent rule so an operator reading `--quiet`-off output understands why nothing
  changed.
- Add the two new test cases described above (writer-level and hook-level disabled-untouched)
  as new case numbers appended after the existing suite rather than renumbering it.
- Amend (not rewrite) `per-repo-scoping.md`'s "Capture/Activation Reconciliation" subsection with
  a dated amendment note stating the new precedence plainly — see Decisions below for the exact
  wording constraint this must satisfy under `no-record-versioning-in-deliverables.md`.
- Update `index-entries.json`'s `line_count` for `per-repo-scoping.md` to match the file's new
  line count after the amendment lands.
- Do not attempt to edit `~/.dotfiles/docs/sapience.md` from this repository; rely on the
  recorded handover (see Decisions).

## Decisions

- **Scope boundary respected**: `capture_state_for_path`'s exact-path lookup is left untouched,
  per the dispatch's explicit instruction and the function's own header rationale (a
  longest-prefix idempotence decision would make a child repo under an enabled parent prefix
  never acquire its own entry — test case 60 exists specifically to pin this).
- **Off-branch unchanged**: confirmed the `off` branch's existing symmetric skip
  (`disabled` or `absent` → skip) requires no change, consistent with owner decision (a) in the
  dispatch (unloading stays an unambiguous, asserting stop).
- **Test-case strategy**: append new case numbers (73, 74) rather than renumber 56-72, since no
  existing case needs to change and renumbering offers no benefit while forcing every subsequent
  case's comment/number to be touched.
- **Doc amendment phrasing constraint**: `per-repo-scoping.md`'s "Capture/Activation
  Reconciliation" subsection must be amended as a **dated, cross-document-style amendment to a
  decision the subsection itself owns** (`no-record-versioning-in-deliverables.md`'s permitted
  exception: `**Amended by** <doc>, <date>:`-shaped note), stating the new precedence plainly —
  "an existing `enabled` or `disabled` exact-path entry is never overwritten by session-start
  re-assertion; only an `absent` entry is seeded" — without using forbidden record-versioning
  language ("supersedes", "previously", "no longer", "v1/v2" framing). The existing claim ("no
  second writer exists to disagree with it") is not wrong and should not be deleted or walked
  back as an error; it is scoped correctly to byte-level serialization identity, and the
  amendment should say so explicitly (that claim holds for serialization, not for intent) rather
  than reading as a correction of a prior mistake.
- **Cross-repository handover, recorded not edited**: `~/.dotfiles/docs/sapience.md`'s "Adding a
  repository" section states "Turning capture off for a repository whose extension stays loaded
  therefore does not hold — unload the extension instead," which this change falsifies. Per the
  dispatch's explicit instruction, this was recorded as an `issue-record.sh` entry under this
  task directory (`kind: issue`, `class: documentation/spec accuracy`, `severity: minor`,
  `evidence_path: ~/.dotfiles/docs/sapience.md (Adding a repository section)`) rather than edited
  from this repository, following the precedent already used for a cross-repo dotfiles
  correction on a prior sapience task. A diagnosis-confirmation `kind: win` entry
  (`class: research-confirmed-hypothesis`) was also recorded, per the issue-log's capture-as-it-
  arises mandate, noting that both halves of the dispatch's stated diagnosis were verified
  correct on direct code read with no re-derivation needed.

## Risks & Mitigations

- **Risk**: a future reader of `per-repo-scoping.md` could misread the dated amendment as
  contradicting the existing "no second writer" claim. **Mitigation**: phrase the amendment to
  explicitly distinguish byte-level serialization identity (still true, still one writer) from
  intent-level precedence (the new thing this task settles), rather than implying the earlier
  claim was wrong.
- **Risk**: a renumbered test suite (if the implementer chooses to insert cases mid-sequence
  instead of appending) could silently break any out-of-file reference to a specific case
  number. **Mitigation**: none found in this codebase (no cross-reference to a specific
  `test-sapience-mcp-registration.sh` case number exists outside the file itself), but appending
  rather than inserting avoids the question entirely and is the recommended approach above.
- **Risk**: the `index-entries.json` `line_count` field for `per-repo-scoping.md` could be missed
  during implementation since it is easy to forget a non-code companion file.
  **Mitigation**: called out explicitly above and in the dispatch's own "Also in scope" text;
  implementation's own verification step should re-run `wc -l` and diff against the index entry.

## Context Extension Recommendations

None identified — the existing `per-repo-scoping.md` "Capture/Activation Reconciliation"
subsection and the test file's own header comments already document this coupling area
thoroughly; the gap found here is a test-coverage gap, not a documentation-coverage gap.

## Appendix

- Files read: `agent-system/extensions/sapience/scripts/setup-sapience-mcp.sh` (lines 1-45,
  300-390), `~/.sapience/upload.py` (lines 1090-1129),
  `agent-system/extensions/sapience/hooks/sapience-mcp-register-project.sh` (lines 1-70),
  `agent-system/extensions/sapience/scripts/tests/test-sapience-mcp-registration.sh` (lines
  34-43, 660-1140, 793-990, case-number inventory via `grep -oE "Case [0-9]+"`),
  `agent-system/extensions/sapience/context/project/sapience/domain/per-repo-scoping.md` (lines
  429-565), `agent-system/extensions/sapience/index-entries.json`.
- Commands used: `jq -r '.extensions.sapience.source_dir' .claude-extensions.json`;
  `wc -l` on the three in-scope files; `grep -n`/`grep -oE "Case [0-9]+"` for case inventory;
  `grep -n '"enabled": false\|disabled'` to confirm no existing case covers the gap.
- Issue-log entries recorded under this task: one `kind: issue` (cross-repo handover,
  `class: documentation/spec accuracy`) and one `kind: win`
  (`class: research-confirmed-hypothesis`), both `phase: research`, `dispatch_seq: 1`.
