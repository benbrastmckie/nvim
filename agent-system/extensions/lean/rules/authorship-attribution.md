---
paths: "**/*.lean"
---

# Authorship Attribution

## Path Pattern

Applies to: `**/*.lean`

## Core Principle

A Lean file's copyright header carries two lines that record different things, and a later
contribution must not conflate them. `Authors:` records who has contributed to the file's
content over time; `Copyright (c) <Year> <Original Author>. All rights reserved.` records the
original copyright and is never rewritten by a later contribution. See
`context/project/lean4/templates/new-file-template.md` for the full header block a new file
starts from; this rule governs how an *existing* file's `Authors:` line is maintained as
contributors change, not how a new file's header is first written.

## When an Edit Earns an Attribution

When an agent materially edits a `.lean` file whose `Authors:` line does not already name the
contributor it is working as, it appends that name to the line. The threshold is stated here,
inline, rather than left to judgment, because without it a mechanical sweep over-attributes
every file it touches — which is as wrong as omission and harder to notice, since it looks like
diligence.

A change EARNS an attribution entry when it alters:
- a declaration (a theorem, definition, lemma, or structure's statement or implementation),
- a proof, or
- the substance of a docstring.

A change does NOT earn an attribution entry when it is:
- an import-list edit,
- a mechanical rename or naming-convention propagation,
- a lint or whitespace repair,
- a typo fix,
- a generated-file regeneration, or
- a merge of someone else's pull request.

## How to Update the Line

- Leave `Copyright (c) <Year> <Original Author>. All rights reserved.` untouched. That line
  records the original copyright, not the current contributor set, and is never rewritten.
- Append the contributor to `Authors:`, comma-separated, with the original author first:
  `Authors: <Original Author>, <Contributor>`.
- Make no change when the `Authors:` line already names the current contributor.

## Example

Before:

```lean
/-
Copyright (c) <Year> <Original Author>. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: <Original Author>
-/
```

After a material edit by a new contributor:

```lean
/-
Copyright (c) <Year> <Original Author>. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: <Original Author>, <Contributor>
-/
```
