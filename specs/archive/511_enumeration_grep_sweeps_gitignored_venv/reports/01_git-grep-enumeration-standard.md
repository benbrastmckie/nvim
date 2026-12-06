# Research Report: Task #511

**Task**: 511 - Require git grep, not plain grep, for scope-hypothesis counts
**Started**: 2026-12-05T17:00:00Z
**Completed**: 2026-12-05T17:10:00Z
**Effort**: small
**Dependencies**: None
**Sources/Inputs**: Codebase exploration (source store `agent-system/extensions/core/context/`
and `agent-system/extensions/core/scripts/census-count.sh`), the cited issue-log entry, the
archived task-419 plan, no external web research (self-contained repo convention)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The incident is real and already fixed in place once (task 419's plan): a plain recursive
  `grep` over `agent-system/extensions/literature` swept in 24+ vendored files from the
  extension's gitignored `scripts/literature-pyenv/venv/`, inflating a 3-file Scope Hypothesis
  into a 10-tracked-file-plus-venv-noise count; re-running as `git grep` corrected it to the
  real 10 tracked files. No standing rule anywhere in the context store currently tells a future
  author to do this by default.
- The repo already has exactly the right authoritative home for this rule and it is currently
  silent on this specific bug class: `context/standards/census-methodology.md` ("the standard
  method for producing and trusting any repo-wide count"), which documents three recurring "Bug
  Classes" a repo-wide count goes wrong by, plus the shipped tool (`scripts/census-count.sh`)
  and cross-check discipline for each. This is the fourth bug class, not yet named.
- Discoverability from "the testing standard" is already half-built: `context/standards/
  shell-script-testing.md`'s own `## Related` section already points to census-methodology.md
  as "the standard method for deriving and cross-checking repo-wide counts." Authoring the new
  rule *inside* census-methodology.md therefore makes it discoverable from the testing standard
  with zero new pointer required there; new pointers are still needed from the two other named
  contexts (plan-format.md's Scope Hypothesis field, report-format.md's enumeration-completeness
  obligation), neither of which references census-methodology.md today.
- A live, mechanical instance of the exact same defect exists today inside the shipped tool
  itself: `census-count.sh`'s `occurrences` subcommand resolves a directory `--path` via plain
  `find "$path" -type f -name "$file_glob"` (scripts/census-count.sh:184) with no gitignore
  awareness at all — the same bug class the convention is meant to prevent, built into the
  reference tool. No existing call site in the corpus passes a directory `--path`, so fixing
  this carries negligible corpus-breakage risk, but it is a defect worth fixing alongside the
  documentation change, not only documenting around.

## Context & Scope

Task 511 asks for an enumeration *standard*, not a one-off fix: establish that a count or file
set measured for a Scope Hypothesis, an audit-result table, or a verification criterion should
prefer `git grep`/`git ls-files` (or an explicit prune of gitignored/vendored paths) over a plain
recursive `grep`/`find`, and record where that rule lives so it is discoverable from the testing
standard. The research scope was: (1) confirm the originating incident and its fix, (2) survey
the existing context-store architecture for where a cross-cutting
"count/enumeration-measurement" rule already lives or should live, (3) check for an existing
`git grep`/`git ls-files` convention precedent elsewhere in the corpus, (4) check whether the
shipped tooling itself is vulnerable to the same bug class, and (5) determine what, if anything,
needs a new pointer from "the testing standard" specifically.

No external research was needed or performed — this is entirely a question of this repository's
own documented conventions and shipped tooling.

## Findings

### Codebase Patterns

**The originating incident (re-derived live, not carried unverified).** The cited issue entry
(`specs/archive/419_enforce_state_write_convention_python_channel/issues.jsonl`, entry
`iss_1793956472656_kB4iUI`, class `scope hypothesis miss`) reads: a Phase 2 Scope Hypothesis
assumed 3 literature-extension Python JSON writers; a plain recursive `grep` over
`agent-system/extensions/literature` found the 10 real tracked script files but also swept in
24+ vendored third-party package files from `scripts/literature-pyenv/venv/` (gitignored,
environment-local); fixed by switching to `git grep`. The task-419 plan's own Phase 2 text
confirms the same story and records the corrected control-case wording: "enumeration found 10
real tracked files via `git grep`, not 3 ... a plain recursive `grep` over the directory was
rejected because it would sweep in the extension's own gitignored, environment-local venv's
vendored third-party packages." `context/patterns/deploy-orphan-detection.md`'s own runtime-
artifact table independently confirms `scripts/literature-pyenv/venv/` is `.gitignore`d at the
project root, corroborating why a plain filesystem walk there is unsafe.

**No standing rule exists yet.** A repo-wide search of `agent-system/extensions/core/context/`
for `git grep` turns up zero hits outside test fixtures, and for `scope hypothesis` /
`gitignore` in combination with an enumeration-tooling recommendation, zero hits. The 18-class
issue-log seed enum (`context/formats/issue-log.md`) already carries the class `plan
scope-hypothesis wrong` ("A plan's stated scope hypothesis ... did not match what was actually
found"), which is exactly the *symptom* taxonomy this bug falls under, but the enum is a
diagnostic label, not a prevention rule — it does not itself tell an author what tool to use.

**The authoritative home already exists and is silent on this exact bug class.**
`context/standards/census-methodology.md` opens: "This is the standard method for producing and
trusting any repo-wide count in this agent system — a count of occurrences, a count of files, a
count of anything else derived by scanning the tree. It exists because repo-wide counts are easy
to get wrong in one of three specific, recurring ways." It documents exactly three bug classes
today:
1. A keyword inside a comment/string, miscounted as a real occurrence (addressed by
   `census-count.sh occurrences`'s naive-vs-real split).
2. A file present in the tree but outside the declared build/target graph (addressed by
   `census-count.sh membership`'s tree-vs-declared diff).
3. A separator/suffix variant missed by a naive regex (addressed by `occurrences --pattern`
   accepting a caller-supplied ERE).

The task-419 incident is a distinct, fourth bug class — a plain filesystem walk (`find`/
`grep -r`) sweeping in content that exists on disk but is outside version control entirely
(gitignored, vendored, environment-local) — not yet named anywhere in this document, even
though the document's own stated purpose ("a count of files... derived by scanning the tree")
is precisely the class of operation this bug attacks.

**Existing `git ls-files` precedent, already load-bearing elsewhere in this corpus.** The
*mechanism* this task asks to standardize is not new to the codebase — it is already the
sanctioned primitive for a different, narrower purpose. `context/standards/
task-reference-exemptions.md` (line 88): "`scripts/check-task-references.sh` enumerates every
git-tracked file in the repository via `git ls-files` (so gitignored/vendored/generated paths
are excluded by construction)." The same pattern recurs in `record-version-exemptions.md`
(line 140) for the sibling version-language lint. These are lint-script-internal enumerations
for a different domain (deliverable-content scanning), not a general-purpose authored rule aimed
at a human/agent typing an ad hoc Scope Hypothesis confirmation command — but they are strong,
already-accepted precedent that `git ls-files`/`git grep` is this codebase's standing answer to
"how do I enumerate only what's actually in the repository."

**Discoverability chain from "the testing standard" is already half-built.**
`context/standards/shell-script-testing.md`'s own `## Related` section (near end of file) already
reads: "`context/standards/census-methodology.md` — the standard method for deriving and
cross-checking repo-wide counts. Its shipped tooling and fixture suite follow this doc's
conventions." `census-methodology.md`'s own `## Related` section points back the same way. This
means a reader who starts at "the testing standard" (`shell-script-testing.md`) already has one
hop to the correct authoritative location — authoring the new rule *inside*
`census-methodology.md` costs zero new cross-references to satisfy the "discoverable from the
testing standard" requirement for that specific path. Nothing currently points from
`plan-format.md`'s Scope Hypothesis field or `report-format.md`'s Carried-Figure Discipline /
Enumeration completeness sections to `census-methodology.md` at all (a repo-wide grep for
`census-methodology` under `context/` returns only the one file that already references it,
`shell-script-testing.md`) — those two are the other named contexts in the task description
("a scope hypothesis," "a verification criterion") and currently have no path to this rule.

**The architecture precedent for where a cross-cutting measurement-discipline rule should live.**
`context/formats/report-format.md`'s `## Carried-Figure Discipline` section already governs a
closely related but distinct failure mode: its "Enumeration completeness" subsection addresses
*under*-counting (a self-derived enumeration asserted complete that actually missed sites),
requiring the search pattern to be stated, a second differently-shaped pattern to cross-check,
or a `COVERAGE-UNVERIFIED` marker. That subsection's own "Placement record" explicitly rejected
duplicating the rule in both `report-format.md` and `plan-format.md`, keeping one authoritative
location with a pointer from the other. The task-511 bug is the mirror-image failure
(*over*-counting from gitignored/vendored noise, not under-counting from a missed site) — a
sibling concern to Enumeration completeness, not an instance of it, and the existing precedent
("one authoritative location named once, pointed to rather than restated") is the right
structural model to reuse, with `census-methodology.md` as that one location rather than
`report-format.md`, since `census-methodology.md` already explicitly claims the broader "any
repo-wide count in this agent system" territory and already ships the tooling and cross-check
discipline this rule would slot into as a fourth bug class.

**The shipped tool itself has the live instance of this exact bug.** Read directly against
`agent-system/extensions/core/scripts/census-count.sh` (current content, not carried from any
other record): `cmd_occurrences()`'s directory-path branch resolves files via

```bash
find "$path" -type f -name "$file_glob" -print0 | sort -z   # line 184
```

with no gitignore awareness, no `.git` exclusion, nothing. Pointing `occurrences --path` at a
directory that contains gitignored/vendored content (a venv, a build cache, `node_modules`)
reproduces the exact task-419 incident through the tool that is supposed to make counts
trustworthy. `cmd_membership()`, by contrast, takes caller-supplied `--tree-cmd`/`--declared-cmd`
shell commands verbatim (so the caller already controls whether the tree-side command is
`find`-based or `git ls-files`-based — this is a caller-discipline matter, which is exactly what
the new documentation rule would govern, not a tool defect). Confirmed directly: a repo-wide
search for `census-count.sh occurrences` outside `census-methodology.md`'s own worked examples
and `test-census-count.sh`'s fixtures finds no other call site in the corpus (only the script's
own usage/help text and its self-describing `produced_cmd` string), so changing the directory
walk to be git-aware carries negligible risk of breaking an existing caller.

### External Resources

None consulted. This is a self-contained repository-convention question with no external
library, API, or published best-practice dependency; `git grep`/`git ls-files`'s gitignore-
respecting behavior is standard, well-known git functionality and needs no external citation.

## Recommendations

1. **Author the new rule as a fourth bug class in `context/standards/census-methodology.md`**
   (source store: `agent-system/extensions/core/context/standards/census-methodology.md`), sibling
   to the existing three, e.g.:

   > ### Bug class 4: a plain recursive grep/find sweeps in gitignored or vendored content
   > invisible to the tracked corpus
   >
   > A plain `grep -r`/`find` walks the literal filesystem, including any locally-provisioned,
   > gitignored content (a Python venv, vendored third-party packages, a build cache) that may
   > exist on one contributor's machine but is tracked by nothing. Counting or enumerating
   > against the literal filesystem this way silently inflates a Scope Hypothesis count, a
   > `membership` tree-side count, or an ad hoc audit-result file list with files outside the
   > corpus the count claims to measure.
   >
   > **Addressed by**: prefer `git grep` (content search) or `git ls-files` (enumeration,
   > optionally piped through `grep`) over a plain `grep -r`/`find` whenever the measured corpus
   > is "the repository" or "an extension/directory within it," rather than a deliberately
   > filesystem-level check (e.g. confirming a provisioned runtime artifact actually exists on
   > disk — see `context/patterns/deploy-orphan-detection.md`'s runtime-artifact class, which IS
   > a legitimate case for a plain filesystem check). This governs any Scope Hypothesis
   > confirmation command (`context/formats/plan-format.md`'s `**Scope Hypothesis**:` field), any
   > `census-count.sh membership --tree-cmd`, and any ad hoc enumeration backing an audit-result
   > table or a verification criterion. When a plain filesystem walk is genuinely required
   > because gitignored content IS the subject being measured, say so explicitly rather than
   > leaving it implicit.

   This reuses the document's own established "Bug Class N / Addressed by" shape rather than
   inventing a new structure, and slots into the document's own stated scope ("a count of
   files... derived by scanning the tree").

2. **Add one pointer each from the two other named contexts to `census-methodology.md`**, since
   neither currently references it: a short cross-reference line in `plan-format.md`'s `###
   Counts-are-hypotheses obligation` section (where `**Scope Hypothesis**:` is defined — this is
   the exact field the originating incident's confirmation command populated), and one in
   `report-format.md`'s `## Carried-Figure Discipline` section (near "Enumeration completeness,"
   as the sibling over-counting failure mode). No pointer is needed from
   `shell-script-testing.md` ("the testing standard") itself — it already links to
   `census-methodology.md`, so placing the rule there satisfies that discoverability requirement
   immediately, at zero additional edit.

3. **Fix `census-count.sh`'s own `occurrences` directory walk** (line 184) to resolve files via
   `git ls-files -- "$path"` filtered by `$file_glob` when the invocation is inside a git working
   tree, falling back to the current plain `find` only outside one (or behind an explicit opt-out
   flag for the deliberate-gitignored-subject case named in recommendation 1). Verified above:
   no existing call site in the corpus passes a directory `--path`, so this is a low-risk fix
   that closes the live instance of the bug inside the reference tool itself, rather than leaving
   the tool vulnerable to the exact defect its own documentation would now warn callers about.
   `cmd_membership()` needs no code change — its `--tree-cmd`/`--declared-cmd` are already
   caller-supplied, so the new documentation rule governs how a caller writes them, not the
   tool's own logic.

## Decisions

- The authoritative home for this rule is `context/standards/census-methodology.md`, as a fourth
  named bug class, not a new standalone document and not `shell-script-testing.md` itself —
  matching this corpus's own stated anti-duplication policy (one authoritative location per
  rule, pointed to rather than restated, as already established for Carried-Figure Discipline /
  Enumeration completeness).
- "Discoverable from the testing standard" is satisfied by the existing
  `shell-script-testing.md` -> `census-methodology.md` cross-reference once the rule is authored
  there; no new edit to `shell-script-testing.md` is required for that specific linkage.
- The scope-hypothesis and verification-criterion contexts named in the task description
  (`plan-format.md`, `report-format.md`) currently have no path to `census-methodology.md` and
  should each receive one new pointer line, scoped narrowly to a cross-reference rather than a
  restatement.
- `census-count.sh`'s own `occurrences --path <dir>` directory walk is a live instance of the bug
  class being documented, confirmed to have no existing corpus call site that would be broken by
  fixing it; recommended for the same task's implementation phase rather than deferred, since
  documenting a rule a shipped reference tool itself violates would undercut the rule's
  credibility.

## Risks & Mitigations

- **Risk**: adding a fourth bug class to `census-methodology.md` without updating its own
  "Three Bug Classes" heading / "three specific, recurring ways" prose would leave the document
  internally inconsistent (saying "three" while listing four). **Mitigation**: the implementation
  phase must update the heading and the opening paragraph's "one of three specific, recurring
  ways" phrasing to "four," not just append a new `### Bug class 4` subsection.
- **Risk**: fixing `census-count.sh`'s directory walk to prefer `git ls-files` could silently
  change behavior for a caller running the tool outside a git working tree (e.g. against a
  tarball extract) or deliberately wanting the plain-filesystem semantics. **Mitigation**:
  detect "inside a git working tree" via `git rev-parse --is-inside-work-tree` (or equivalent)
  before switching behavior, and preserve the plain `find` fallback outside one, exactly as
  recommended above; do not remove the `find` path outright.
- **Risk**: `git ls-files -- "$path"` returns tracked files only — it will not surface a file
  that is new, unstaged, and not yet `git add`ed, which a plain `find` would catch. This is a
  narrower corpus than "everything on disk," which is the point for the gitignored/vendored case
  this task is about, but it is a real behavior change worth naming explicitly in the fix's own
  commit/plan text so a future reader does not mistake a missing uncommitted file for a tool
  regression.

## Context Extension Recommendations

- **Topic**: cross-reference completeness between the count/enumeration-discipline documents.
- **Gap**: `context/formats/plan-format.md` (Scope Hypothesis / Counts-are-hypotheses obligation)
  and `context/formats/report-format.md` (Carried-Figure Discipline / Enumeration completeness)
  both govern how a count or enumerated set is asserted in an artifact, but neither currently
  references `context/standards/census-methodology.md`, which governs how such a count should be
  *produced* in the first place. The two concerns (how to assert a count honestly vs. how to
  derive one correctly) are complementary and currently undiscoverable from each other.
- **Recommendation**: the two pointer additions in Recommendation 2 above close this gap as part
  of this task; no additional follow-up task is needed beyond what this task's own implementation
  phase should do.

## Appendix

- Search queries used: `grep -rln "git grep" agent-system/extensions/core/context/`; `grep -rln
  "scope hypothesis" agent-system/extensions/core/context/`; `grep -rln "gitignore"
  agent-system/extensions/core/context/standards/`; `grep -rn "git ls-files"
  agent-system/extensions/core/context/standards/*.md agent-system/extensions/core/context/
  patterns/*.md`; `grep -rln "census-methodology" agent-system/extensions/core/context/`; `grep -n
  "cmd_occurrences\|cmd_membership" -A40 agent-system/extensions/core/scripts/census-count.sh`;
  `grep -n "census-count.sh occurrences" agent-system/extensions/core/` (call-site check).
- References: `specs/archive/419_enforce_state_write_convention_python_channel/issues.jsonl`
  (entry `iss_1793956472656_kB4iUI`); `specs/archive/419_enforce_state_write_convention_python_
  channel/plans/*.md` (Phase 2, Scope Hypothesis and control-case text);
  `agent-system/extensions/core/context/standards/census-methodology.md`;
  `agent-system/extensions/core/context/standards/shell-script-testing.md`;
  `agent-system/extensions/core/context/standards/task-reference-exemptions.md`;
  `agent-system/extensions/core/context/standards/record-version-exemptions.md`;
  `agent-system/extensions/core/context/patterns/deploy-orphan-detection.md`;
  `agent-system/extensions/core/context/formats/plan-format.md` (Counts-are-hypotheses
  obligation); `agent-system/extensions/core/context/formats/report-format.md` (Carried-Figure
  Discipline, Enumeration completeness); `agent-system/extensions/core/scripts/census-count.sh`.
