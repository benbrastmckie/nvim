# Research Report: Task #456

**Task**: 456 - /tag's version-consistency gate is unpassable when a manifest version
intentionally does not track release tags
**Started**: 2026-11-29T00:00:00Z
**Completed**: 2026-11-29T00:00:00Z
**Effort**: medium
**Dependencies**: None (territory-adjacent to task 727, see Risks & Mitigations)
**Sources/Inputs**: Codebase (agent-system/extensions/core/skills/skill-tag/SKILL.md,
commands/tag.md, all 14 core-extension SKILL.md files), scratch-directory shell experiments
reproducing the extractor and awk logic, specs/TODO.md cross-reference
**Artifacts**: - specs/456_tag_version_gate_unpassable_for_private_manifest/reports/01_version_gate_private_manifest.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The dispatch's root-cause diagnosis is confirmed empirically: `extract_declared_version()` in
  `skill-tag/SKILL.md` Step 3.5 extracts a declared version from `package.json` and `Cargo.toml`
  even when the manifest is marked unpublishable (`"private": true` / `publish = false`), so a
  private/never-published manifest's inert version field is compared against the computed tag
  and can never match deploy-marker tags that don't track it.
- The two "already correct" extractor behaviors the dispatch says not to touch
  (`pyproject.toml` `dynamic = ["version"]`, Cargo `version.workspace = true`) were verified to
  already yield empty — confirmed by running the live extractor logic against synthetic
  manifests. Do not modify those branches.
- Root fix 1 (exclude `private: true` / `publish = false` manifests from the gate) is the
  correct primary fix and is cleanly implementable: both conditions are machine-detectable from
  the same manifest file already being read, with no new file I/O.
- Root fix 2 (a per-repo opt-out file, modeled on `.syncprotect`) is a sound complementary
  escape hatch for a non-private manifest that still diverges deliberately. Recommend naming it
  `.tagversionignore` (project root, one relative manifest path per line, `#`-comments and
  blank lines ignored) to mirror the `.syncprotect` convention exactly, per the dispatch's
  explicit instruction not to invent a new config shape.
- Root fix 3 (infer-from-history, implicit downgrade to a warning) should be recorded as
  considered-and-rejected: fixes 1+2 together cover every case in the task's acceptance
  criteria without weakening the gate's fatal-by-default posture for a genuinely drifted
  published manifest, so the weaker, implicit option is unneeded.
- The Step 3.6 bare-`$0` hazard is confirmed on-disk at exactly one location
  (`skill-tag/SKILL.md:345`, inside the changelog-extraction `awk` program) and is unique to
  this file: a full sweep of all 14 `SKILL.md` files under `agent-system/extensions/core/skills/`
  and all `commands/*.md` files found zero other bare-`$0` occurrences. A verified
  grep+sed replacement (no `$0` anywhere, functionally identical output on both a middle-entry
  and a last-entry/no-trailing-heading changelog) is included below for the implementation
  phase to use directly.

## Context & Scope

Researched task 456's two folded defects in `agent-system/extensions/core/skills/skill-tag/SKILL.md`
(the source-store file; `.claude/skills/skill-tag/SKILL.md` is its deployed mirror and was
confirmed byte-identical) and `agent-system/extensions/core/commands/tag.md`:

1. Step 3.5's version-consistency gate has no notion of a manifest whose declared `version`
   field is inert (never published), so it hard-fails permanently for such repos.
2. Step 3.6's changelog-extraction `awk` program contains a bare `$0` token that is reported to
   get corrupted when the skill body is loaded with real invocation arguments.

Per the dispatch's "Recorded Starting Position" obligation, every claim about current on-disk
behavior below was re-derived directly against the live files and small reproduction scripts
during this research pass, not accepted from the task description as given. One claim could
**not** be re-derived — see the explicit flag in Findings below.

## Findings

### Codebase Patterns

**Step 3.5 extractor behavior (`skill-tag/SKILL.md:212-243`), verified by direct reproduction**:

`extract_declared_version()` dispatches on file basename:
- `package.json` -> `jq -r '.version // empty' "$file"`
- `Cargo.toml` -> `sed -n '/^\[package\]/,/^\[/p' "$file" | grep -m1 '^version[[:space:]]*=' | sed ...`
- `pyproject.toml` -> same `[project]`-scoped `sed`/`grep`/`sed` pipeline

Running this logic verbatim against four synthetic manifests confirmed:

| Manifest | Content | Extractor output |
|---|---|---|
| `pyproject.toml` | `[project]` with `dynamic = ["version"]`, no `version =` key | `` (empty) — already correct, do not touch |
| `Cargo.toml` | `[package]` with `version.workspace = true` | `` (empty) — already correct, do not touch. The `grep -m1 '^version[[:space:]]*='` anchor requires `=` to follow `version` after only whitespace; `version.workspace = true` has a literal `.` in between, so it never matches |
| `package.json` | `{"version":"0.1.0","private":true}` | `0.1.0` — **the declared pair is still emitted**, i.e. the gate has no private-manifest carve-out today |
| `Cargo.toml` | `[package]` with `version = "0.1.0"` and `publish = false` | `0.1.0` — same gap for the Rust analog |

This directly confirms the dispatch's diagnosis: there is currently no code path anywhere in
Step 3.5 that inspects `.private` (package.json) or `publish` (Cargo.toml); the gate will
always see and compare these manifests' version fields.

**Fix 1 implementation shape**: in `extract_declared_version()`, after/alongside the existing
`package.json` and `Cargo.toml` branches, add a check that returns empty (the same "not
declared here" signal `dynamic`/`workspace` already use) when:
- `package.json`: `jq -r '.private // false'` is `true` (note: only the JSON boolean `true`
  counts — npm's own semantics treat the field as a boolean; do not special-case a string
  `"true"`)
- `Cargo.toml`: a `publish` key inside the `[package]` table is the boolean literal `false`
  (NOT an array like `publish = ["my-registry"]`, which means "publish restricted to specific
  registries" — the crate is still published somewhere, so its version remains meaningful and
  must still be gated)

This slots into the existing "yields empty = not declared here" convention with zero new
false-"already correct" risk, and needs no new file I/O since the same manifest file is already
open.

**Step 3.6 `$0` hazard, verified by full-corpus sweep**: Searching every `SKILL.md` under
`agent-system/extensions/core/skills/` (14 files) and every `agent-system/extensions/core/commands/*.md`
file for a bare `$0` token (word-boundary, so `$0` is not confused with other `$`-prefixed
names) found exactly **one** occurrence in the entire core extension:

```
agent-system/extensions/core/skills/skill-tag/SKILL.md:345:      $0 ~ "^## \\[" ver "\\]" { found=1; next }
```

No other core-extension skill or command file contains a bare `$0`. The hazard is confined to
this single line. For context, the surrounding `awk` program (Step 3.6, `skill-tag/SKILL.md:344-348`):

```bash
changelog_section=$(awk -v ver="$new_version_bare" '
  $0 ~ "^## \\[" ver "\\]" { found=1; next }
  found && /^## / { exit }
  found { print }
' "$changelog_file")
```

Here `$0` is awk's own "whole input record" variable — correct, ordinary awk syntax, and (per
the dispatch) the on-disk text is confirmed correct. The hazard is that the skill's own Step 1
convention uses bare `$*`/`$1` (real shell positional parameters, e.g. `"$*" == *"--minor"*` at
lines 44-59, and `local file="$1"` at line 213 inside a real function) to mean "the arguments
this /tag invocation was given." Nothing in the skill or its surrounding tooling scopes that
convention to exclude `$0`, so a `$0` token occurring for an unrelated reason (awk's own syntax,
here) is textually indistinguishable from an invocation-argument placeholder when the skill
body is loaded/interpreted with the real arguments in view. The dispatch's reproduction
(corrupted output `--patch ~ "^## \\[" ver "\\]"` when `/tag --patch` was run) is consistent with
the whole-invocation-argument string being substituted for the bare `$0` token specifically,
leaving `$*`/`$1` elsewhere untouched because those are not themselves "$0".

I could not independently re-run the actual skill-loading pipeline to pin down the exact
substitution mechanism (that happens at agent-interpretation time when the skill is dispatched
live, not in any script this research pass can execute standalone) — this is the one dispatch
claim this report flags as **not independently re-verified**, per the Recorded Starting
Position obligation. What *is* independently verified is (a) the on-disk text is syntactically
correct awk, (b) it is the only bare-`$0` occurrence in the audited corpus, and (c) a
replacement with no bare `$0` anywhere is both possible and functionally equivalent (next
section) — so the fix does not depend on nailing down the exact substitution mechanism, only on
eliminating the token.

**Verified `$0`-free replacement for Step 3.6**, reproduced against two cases (a changelog
entry followed by another `## [...]` heading, and a changelog entry that is the last heading in
the file with no trailing heading to terminate the range) and confirmed byte-identical output to
the current `awk` program in both:

```bash
changelog_start=$(grep -n "^## \[${new_version_bare}\]" "$changelog_file" | head -1 | cut -d: -f1)
changelog_end_rel=$(tail -n "+$((changelog_start + 1))" "$changelog_file" | grep -n "^## " | head -1 | cut -d: -f1)
if [ -n "$changelog_end_rel" ]; then
  changelog_end=$((changelog_start + changelog_end_rel - 1))
  changelog_section=$(sed -n "$((changelog_start + 1)),$((changelog_end - 1))p" "$changelog_file")
else
  changelog_section=$(tail -n "+$((changelog_start + 1))" "$changelog_file")
fi
```

This contains no `$0` substring anywhere (only named bash variables and the real `$changelog_file`
variable), so it is immune to the hazard regardless of the exact substitution mechanism. I also
checked the dispatch's own suggested fallback, `{line=$0}` (an awk idiom that assigns the record
to a named variable before testing it) — that idiom still contains the literal three-character
substring `$0`, so it does **not** resolve the hazard and should be explicitly rejected in the
plan, not adopted as a middle option. The dispatch's other two named idioms, `index($0,...)` and
`match($0,...)`, are correctly flagged as equally exposed (same literal substring) and were not
found anywhere in the audited corpus — there is nothing else to fix of that shape, only to avoid
reintroducing.

**`.syncprotect` precedent (CLAUDE.md "Syncprotect" section, confirmed against
`agent-system/extensions/core/context/guides/loader-reference.md`)**: a plain project-root
dotfile, one relative path per line, `#`-comments and blank lines ignored, consulted by file-copy
logic to decide what never to touch. It is parsed by `loader.lua` (a Lua file-copy engine
unrelated to `/tag`), so the precedent to follow for Step 3.5 is the **format convention**, not
the Lua parser — a new, independent Bash reader of the same simple list format is the correct
and sufficient reuse; no existing Bash helper already reads an opt-out list of this shape for
reuse from `/tag`.

**Territory note (specs-only, not a blocker)**: `specs/TODO.md` records an open, not-yet-started
task (727, "Extract the agent system's git surfaces into a git extension," `[NOT STARTED]`,
itself gated behind three `/slice` feature records) that would eventually move
`commands/tag.md` and `skills/skill-tag/` out of core into a new extension. That task's own
"TERRITORY NOTES" section explicitly names this task's record and says to "coordinate at
research time rather than declaring edges" — i.e. it is aware of this edit and does not require
a dependency edge. Since task 727 is `[NOT STARTED]` and itself blocked behind unrelated
dependencies, there is no live concurrent-edit risk to this task's own `commands/tag.md` /
`skill-tag/SKILL.md` changes; no dependency edge is warranted.

### External Resources

Not applicable — this is a pure in-repo skill-authoring/bash-correctness task with no external
library or API surface. No web research was needed or performed.

## Recommendations

1. **Adopt Root Fix 1 (private/unpublishable-manifest exclusion) as primary.** Extend
   `extract_declared_version()`'s `package.json` branch to return empty when
   `jq -r '.private // false'` is `true`, and its `Cargo.toml` branch to return empty when the
   `[package]` table's `publish` key is the literal boolean `false` (not an array). This
   directly satisfies the acceptance criterion "`/tag --patch` in PersonalWebsite passes... with
   NO override flag and NO package.json edit" and preserves the hard-fail for a genuinely
   published, drifted manifest (verified: neither new check fires for an ordinary published
   manifest with no `private`/`publish` key at all, since the default in the lookup is `false`/
   absent).
2. **Adopt Root Fix 2 (per-repo `.tagversionignore` opt-out) as a complementary, not
   alternative, mechanism.** Project root, one relative manifest path per line,
   `#`-comments and blank lines ignored — exactly the `.syncprotect` shape. A manifest path
   listed there is excluded from `declared_pairs` the same way a `private`/`publish=false`
   manifest now is. This covers the non-private-but-intentionally-divergent case the dispatch
   calls out as the reason fix 1 alone is insufficient.
3. **Reject Root Fix 3 (implicit history-based downgrade) explicitly in the plan**, as
   considered-and-rejected: fixes 1+2 together already satisfy every stated acceptance
   criterion without softening the gate's default fatal behavior for a real drift, and an
   implicit "never matched a tag before, so just warn" rule would silently weaken the gate for
   any manifest that happens to have never been updated yet (e.g. a brand-new published package
   on its first release) — a materially different, worse failure mode than the one this task
   fixes.
4. **Use the verified grep+sed replacement above for Step 3.6**, verbatim or near-verbatim — it
   has already been checked against both the general case and the no-trailing-heading edge case
   with byte-identical output to the current `awk` program, so the implementation phase does not
   need to re-derive or re-test the core logic, only transplant it and update the surrounding
   prose/comments (including the `DR` numbering convention already present at lines 230/262, if
   the plan wants to number the new decisions similarly).
5. **Update both `Error Handling` subsections that document Step 3.5's output** (`skill-tag/SKILL.md`
   "Version Mismatch" at line ~649, "No Declared Version Found" at ~663, and "Version Check
   Skipped by Flag" at ~675) to add a worked example of the new private/opt-out exclusion
   outcome, and update `commands/tag.md`'s Requirements section (line ~73) and flag table to
   document the `.tagversionignore` mechanism. The dispatch's acceptance criteria require these
   three existing paths to keep working unchanged under `--dry-run`, which the plan should treat
   as a regression check, not just a new-feature addition.
6. **No dependency edge needed onto task 727** (the git-surface-extraction task) — see Findings;
   simply proceed with the edits in `agent-system/extensions/core/` as scoped.

## Decisions

- Confirmed via direct reproduction that `pyproject.toml` `dynamic = ["version"]` and Cargo
  `version.workspace = true` already yield empty from the existing extractor; these branches
  are out of scope for implementation and must not be modified.
- Confirmed the `$0` hazard is isolated to exactly one line in the entire core extension
  (`skill-tag/SKILL.md:345`); the audit acceptance criterion ("the rest of the core extension's
  skills are audited... and findings recorded") is satisfied with a "zero additional
  occurrences" finding, not a list of further fixes.
- Rejected `{line=$0}` as a candidate fix for the `$0` hazard (still contains the literal
  hazardous substring); the grep+sed replacement above is the recommended fix shape.
- `.tagversionignore` is the recommended opt-out filename (project root, `.syncprotect`-shaped),
  chosen for direct analogy to the only existing precedent named in CLAUDE.md; the plan should
  treat this as a naming recommendation, not a final ruling the plan is locked into if a better
  name surfaces during planning.

## Risks & Mitigations

- **Risk**: a future `publish` value shape in Cargo.toml (e.g. an explicit registry list) could
  be miscategorized as "unpublishable" by an overly broad check. **Mitigation**: the
  implementation must treat only the literal boolean `false` as the exclusion signal, never an
  array or any other truthy/non-`false` value — verified above that an array value still means
  "published somewhere."
- **Risk**: a string `"true"`/`"false"` instead of a JSON boolean in a malformed `package.json`
  `private` field could silently fail to exclude. **Mitigation**: this is an existing-manifest
  malformation outside this task's scope; npm itself treats only the JSON boolean as
  authoritative, so the gate should match npm's own semantics rather than add leniency.
- **Risk**: task 727 (git-surface extraction) could eventually relocate `commands/tag.md` and
  `skill-tag/` to a new extension, and a future reader might expect this task's edits to have
  already accounted for that move. **Mitigation**: no action needed now — task 727 is
  `[NOT STARTED]` and itself gated behind unrelated `/slice` work; its own territory note
  already acknowledges this task's edits and asks only for research-time awareness, not an
  edge or a deferred implementation.

## Context Extension Recommendations

- **Topic**: skill-embedded bash argument-interpolation hazard class.
- **Gap**: there is no existing context file documenting that a skill's own `$*`/`$1`-style
  invocation-argument convention can collide with an embedded sub-language's identically-shaped
  token (here, awk's `$0`). This is a reusable hazard class, not specific to `/tag`.
- **Recommendation**: a future meta/documentation task could add a short pattern note (e.g.
  under `context/patterns/`) naming this class explicitly — "a skill-embedded bash snippet must
  not contain a bare `$0`/`$1`/`$*`-shaped token belonging to an embedded sub-language (awk,
  sed, perl -e, etc.), because the skill's own argument-interpolation convention cannot
  distinguish the two" — so future skill authors can grep for the pattern proactively rather
  than discovering it live. Not created here since this task's own scope is the one affected
  file, not a system-wide lint.

## Appendix

- Searches/commands used: `grep -n '\$0\b'` / `'\$1\b'` / `'\$\*'` / `'\$@'` across
  `skill-tag/SKILL.md`; `find agent-system/extensions/core/skills -name SKILL.md` (14 files) and
  `agent-system/extensions/core/commands/*.md`, each swept for bare `$0`; `grep -rln
  "skip-version-check"` re-confirmed exactly the two dispatch-named edit targets; `grep -n
  "syncprotect"` across `agent-system/extensions/core/` to locate the precedent's canonical
  description; `specs/TODO.md` cross-reference for task 727's territory note.
- Reproduction scripts: synthetic `pyproject.toml`/`Cargo.toml`/`package.json` fixtures run
  through the extractor's literal `sed`/`grep`/`jq` pipeline (copied verbatim from
  `skill-tag/SKILL.md`); a synthetic two-entry and single-entry `CHANGELOG.md` run through both
  the original `awk` program and the proposed grep+sed replacement, diffed for byte equality.
- Files read in full or by targeted range:
  `agent-system/extensions/core/skills/skill-tag/SKILL.md` (all 767 lines, in three passes
  covering Steps 1-3.6, Steps 4-8, and Error Handling),
  `agent-system/extensions/core/commands/tag.md` (85 lines, full file),
  `agent-system/extensions/core/context/guides/loader-reference.md` (syncprotect section),
  `specs/TODO.md` (task 727's full description and territory/ordering sections).
