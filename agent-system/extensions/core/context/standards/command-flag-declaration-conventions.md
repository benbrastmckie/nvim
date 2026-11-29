# Command Flag Declaration Conventions

## Purpose

`lint-dead-command-recommendations.sh` validates a named flag against a per-command
accepted-flag set it derives at run time from the command files themselves, with no hardcoded
flag allowlist anywhere. This document is the single place that names the four positional
conventions the harvester reads, the two negative-context rules that complete the
discrimination, and a worked example pinning the trap those rules close. Read this before adding
a new command flag, and before touching the harvester itself
(`scripts/lint/lint-dead-command-recommendations.sh`'s own `cmdflag_harvest_accepted_flags`).

## The Four Accepted-Flag Conventions

A flag is harvested as accepted for a command if it is named in ONE of these four positions
within that command's `commands/<name>.md` file. Nothing else counts, regardless of how many
times the flag's literal text otherwise appears in the file.

1. **Frontmatter `argument-hint:` line** — every `--flag` token the line contains, e.g.
   `argument-hint: "[--patch|--minor|--major] [--force] [--dry-run]"`.
2. **A numbered Sub-Mode Dispatch list item** — `N. \`--flag\` -> ...`, inside the
   `<argument_parsing>` block's `**Sub-Mode Dispatch** (first match wins, N sub-modes total)`
   list.
3. **A bullet** (optionally indented — e.g. inside `<argument_parsing><step_1>` — and/or
   bold-wrapped) — `- \`--flag\` ...` or `- **\`--flag\`...`.
4. **A Markdown table row** whose first cell is a backtick-wrapped flag —
   `| \`--flag ...\` | description |`.

Convention 3 was widened from "column-0 bullet only" during this lint's own implementation:
`email.md` documents its real `--logos` flag ONLY via an indented bullet inside
`<argument_parsing><step_1>` and a column-0 bullet wrapped in `**bold**`
(`- **\`--logos\` is a live, accepted account**:`); neither matched the original unwrapped,
unindented pattern. Convention 4 was added for the same reason: harvesting over all 52
non-README command files initially surfaced 13 empty accepted-flag sets, not the 2
(`project-overview.md`, `recap.md`) a pre-implementation estimate expected. 11 of the 13 were
confirmed legitimately flag-less commands; the 13th, `certify.md`, documents five real flags
(`--no-build`, `--no-shake`, `--no-write`, `--only`, `--check`) only in a flag-reference table — a
shape also used by 20 other command files (`orchestrate.md`, `lean.md`, `lake.md`, `pr.md`,
`books.md`, `slides.md`, and 14 more).

## Why a Corpus-Wide Declaration Block Was Rejected

The alternative design — requiring every command file to carry a new, explicit
`accepted-flags:` block — was considered and rejected as a corpus-wide change that buys nothing
the positional rule does not already give: every accepted flag in this corpus already lives in
one of the four positions above, because those are the conventions command files were already
using to document their own syntax. Deriving acceptance from where a flag is named, rather than
adding a declaration nothing yet produces, keeps the run-time, no-hardcoded-allowlist property
the command-NAME enumeration already has: adding, removing, or repointing a sub-mode changes the
verdict with no edit to the lint.

## The Two Negative-Context Rules

Position alone is not always sufficient — a mention can land inside one of the four positions
above while still describing a flag the command does NOT accept. Two rules complete the
discrimination:

- **Rule 1 (keyword)**: a candidate line containing a moved/removed/unavailable/deprecated/
  historical signal is excluded from harvesting regardless of position. An entire
  `<error_handling>`/`## Error Handling` block is additionally excluded outright: it routinely
  documents a flag's rejection in the same breath as restating the accepted set
  (`"Unknown flag: {flag}. Available: --a, --b, ..."`), and the four positional conventions above
  already capture every legitimately accepted flag without relying on that block.
- **Rule 2 (absence assertion)**: for the WIDENED matched shape (any backticked/quoted/
  commented `/cmd[ --flag]` reference, not only a `Next:`/`Run` recommendation line), a line
  whose surrounding construction asserts the reference's own non-existence or non-appearance is
  exempt — an explicit "there is no X" / "previously named X" / "was considered" sentence
  (covered by the same keyword set as Rule 1), or a negated match assertion in a test (a retired
  command's name embedded inside a quoted ERE pattern string carries none of Rule 1's keywords
  and is reached by this rule instead).

## Worked Example: The False-Pass Trap

A command file routinely MENTIONS a flag it no longer accepts, in a sentence documenting exactly
that move or removal. Grepping the file for the flag's literal text is therefore not sufficient
— it returns a false PASS. The synthetic fixture below (used verbatim as
`test-lint-dead-command-recommendations.sh`'s Case 6) pins the discrimination:

```markdown
# Command: /fakecmd-434 <!-- builtin-cmd-ok: this is the literal fixture content Case 6 pins verbatim, reproduced here for documentation, not a real command recommendation -->

**Purpose**: Does fake things for this fixture only. `--retired` moved to `/othercmd-434`.

<argument_parsing>
  <step_1>
    **Sub-Mode Dispatch** (first match wins, 1 sub-modes total):
    1. `--live` -> Does the live thing.
  </step_1>
</argument_parsing>
```

`--retired` appears in this file's Purpose paragraph — ordinary prose, matching NONE of the four
positional conventions — so it is never harvested as accepted even before Rule 1's keyword veto
is consulted. `--live` appears in the Sub-Mode Dispatch list (convention 2) and carries no
negative-context signal, so it IS harvested. A recommendation naming `/fakecmd-434 --retired` is
therefore flagged; one naming `/fakecmd-434 --live` is not. <!-- builtin-cmd-ok: fixture command names reproduced for illustration, not a real recommendation -->

## Duplicate Basenames (Q2)

A command name resolving to more than one `commands/*.md` file (e.g. `/sheet`, shipped by both
the `founder` and `filetypes` extensions) is any-may-accept: the occurrence is EXEMPT if ANY
resolving file accepts the named flag, because a bare-prose reference cannot know which
extension's copy is meant. This is not silent — the lint's summary emits exactly one structural
finding per ambiguous basename actually referenced during the scan, naming every resolving file.

## See Also

- `scripts/lint/lint-dead-command-recommendations.sh` — the implementation; its own header
  documents the widened-shape false-positive exclusions (HTTP endpoints, HTML tags, redirect
  rules, the backtick/quote-alternative prose idiom, awk/sed pattern-match syntax, and four
  bounded exception lists) that this document does not restate.
- `scripts/tests/test-lint-dead-command-recommendations.sh` — the fixture suite, including the
  false-pass trap (Case 6), flag-level run-time enumeration (Case 7), the Q2 duplicate-basename
  case (Case 8), the widened-shape false-positive classes (Case 9), and the `.sh`
  runtime-error-message and negated-match-assertion shapes (Case 10).
