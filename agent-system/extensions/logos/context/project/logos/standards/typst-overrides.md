# Overrides of the `typst` extension's own standards

Rule L41: this extension names, by this extension's own rule number, every `typst` extension
standard it overrides for a document under `typst/**/*.typ` that this house style governs. This
file repairs nothing in `agent-system/extensions/typst/` — the `typst` extension's own standards
remain correct and unchanged for every document that is not under this house style. Where a
document is under both (any `.typ` file matches `typst/**/*.typ` regardless of which house style
it also follows), the override below takes precedence for that document, because it is the more
specific rule.

## L41. The five overrides

| # | `typst` standard (overridden) | Overriding `logos` rule | What changes |
|---|---|---|---|
| 1 | Proof placed "immediately after the statement it proves" (`typst/context/project/typst/standards/semantic-element-usage.md`'s Proof section, "Legal placement") | `proofs-in-appendix.md` L18 | A proof never follows its statement in the body; it stands in the appendix, reached from the statement by a `#proof-of` back-link. |
| 2 | "Intuitive Previews Allowed": "We will make this precise below..." permitted ahead of a formal definition (`typst/context/project/typst/standards/textbook-standards.md`'s Definition Ordering Principle, "Intuitive Previews Allowed") | `ordering-and-references.md` L22 and L25 | No informal preview promises a later formal statement. The introduction may *describe* later content in ordinary words (L25); it may not *promise* to make something precise later, anywhere, including in the introduction. |
| 3 | A chapter's required "Introduction" section must give a "Chapter outline" (`typst/context/project/typst/standards/textbook-standards.md`'s Chapter Structure, "Required Sections") | `ordering-and-references.md` L22 | No chapter outline: an outline is a forward reference to the chapter's own later sections by name, which L22 bars. A chapter instead opens with one sentence naming what it establishes and one line of backward-only dependencies (see `revision-protocol.md`'s Pass 1). |
| 4 | "End-of-section summary for long sections" (`typst/context/project/typst/standards/textbook-standards.md`'s Chapter Structure, "Core Sections") | `writing-style.md` L13 | No summary, end-of-section or end-of-chapter: a summary restates content the reader has already read, which L13 forbids outright. |
| 5 | A required "Exercises" section, "2–3 pages", "graded difficulty" (`typst/context/project/typst/standards/textbook-standards.md`'s Chapter Structure, "Required Sections") | (no corresponding `logos` rule states a replacement; the absence is the override) | No exercises section. A manual under this house style is read for its definitions, results, and proofs; working exercises is out of this house style's scope, not covered by a replacement rule of its own. |

- Why: the `typst` extension's standards were written for a general mathematical-textbook genre
  that expects informal previews, chapter outlines, section summaries, and exercises; this house
  style's owner has, for the Logos-over-Veil manual genre specifically, ruled against all five in
  favor of strict no-forward-reference, proof-in-appendix discipline (see the Decisions table
  carried into this task's implementation summary for the full rationale behind each ruling).
  Naming the override explicitly, by rule number on both sides, is what lets a reviewing agent
  tell a deliberate override from an unnoticed contradiction.
- Compliant: a chapter under `typst/**/*.typ` matched by this extension's rule file
  (`../../../rules/logos-manual.md`) that opens with the stated-establishment sentence and the
  backward-dependency line, carries no outline, no summary, and no exercises, and places every
  proof in the appendix.
- Non-compliant: the same chapter carrying a "Chapter outline" subsection listing its own later
  sections by name — compliant with the base `typst` standard, non-compliant with this override.
- Check: by-the-reader. The five items above are each covered individually by the mechanical
  checks their overriding rule names (`proof-placement` for #1, `forward-refs` for #2 and #3);
  #4 and #5 have no mechanical check of their own (`writing-style.md` L13 is already
  by-the-reader, and #5 has no corresponding rule to check).
