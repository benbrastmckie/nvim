# Books Domain Context

A **lean book** is a certified unit inside a Lake package, named by a `book <Name>` command in
its own book module. Its metadata splits three ways: **facts** are declared in Lean
(`@[book_export]`, `book_layer`), **judgments** are authored in `book.toml`, and **everything
else is computed** by the certifier into `book.cert.json`. That split, and the nineteen decisions
that follow from it, are the books convention.

**The normative design record is owned by the consuming repository, not by this extension.** It
was split: `books/convention.md` is now a **slim index** (277 lines, measured 2026-10-06 at
git `724414b2`) over one file per decision under `books/convention/NN-slug.md` (nineteen
accepted decisions) plus its paired exercise-history evidence under
`books/evidence/NN-slug.md`, with `books/schema/book-toml-v2.md` and
`books/schema/book-cert-v2.md` as its normative schemas, plus `records/architecture-decisions.md`.
This corpus explains, grounds and dates that record for an agent working inside it; where the
two disagree, the record wins and this corpus is stale.

- **Convention version**: 0.4.1
- **Measured at commit**: 724414b2

The two bullets above are this corpus's own pin of the record's text (`manifest.json`'s
`convention_version` and `measured_at_commit` keys) -- see "Convention version pin and
staleness comparison" below for the full procedure.

**Read `domain/known-gap-register.md` first.** Large parts of the design record describe
contracts with no live instance. The register is the dated projection of what is and is not
built, and every document below defers its gap claims to it rather than re-caveating.

Every document here is reachable **on demand only** -- by the path in the table below, or by
grep. None is auto-loaded into a dispatch. This README is the only entry point.

## Navigation

| Document | Subject | Read this when |
|---|---|---|
| `domain/known-gap-register.md` | Dated projection of the nineteen `Validated by` markers, thirteen named gaps, and the live in-flight register | Always, first -- and before trusting any contract described anywhere else here |
| `domain/layer-vocabulary-and-matrix.md` | The twelve `book_layer` values, the may-import matrix row by row, restricted layers and the fail-closed execution-construct gate | Assigning a layer to a module, or diagnosing a matrix refusal |
| `domain/book-toml-v2.md` | `book.toml` v2: fifteen fields across seventeen keys, the vocabularies, and what is computed instead of authored | Authoring or reviewing a `book.toml` |
| `domain/certificate-ledger-and-records.md` | `book.cert.json`'s twenty top-level keys and sixteen-key ledger rows; and the two different side records | Reading a certificate, or deciding which record an artifact is |
| `domain/identity-and-versioning.md` | Per-export Merkle digests, the three identities, chaining, and the version bump table | Deciding whether a change needs a version bump, or reading an identity diff |
| `domain/status-and-trust-vocabularies.md` | The three `status` words and four trust verdicts, what each licenses and forbids, and the six ground classes | Setting `status` or a `[trust]` verdict, or reading one |
| `domain/gate-tiers.md` | Each verification tier: what it checks, what it does NOT check, and the cheapest catcher per error class | Choosing which check to run, or explaining a green build that the gate then refused |
| `domain/approvals-detection.md` | The detection-seam ruling, the pinned absent-or-stale approvals-stage message signature, the three owner-offer options and their semantics, and the never-suppress prohibitions | A component gate's approvals leg goes red, or implementing/reviewing the recognizer that offers the owner a review path |
| `patterns/authoring-workflow.md` | The AUTHOR -> BUILD/TEST -> CERTIFY -> DOCUMENT checklist, end to end | Bringing a new book or a new component into the book graph |
| `patterns/warning-driven-convergence.md` | Driving `book_requires` off the compiler's own warning stream instead of off a human reading the source | Facing a wall of `book-requires-undeclared` or `axiom-outside-book-axioms` output |
| `patterns/gate-collision-ledger.md` | Six measured collisions between the books convention and a component's pre-existing gate, with fixes | Before integrating books into a component that already has a gate |
| `standards/metadata-split.md` | Where each piece of metadata is allowed to live; the exact command syntax; the `book_policy` subject-placement rule | Writing a code module or a book module, or reviewing one |
| `standards/forgery-probe-discipline.md` | Every gate predicate gets a forgery probe; a predicate shipped without one is a reviewable defect | Adding or reviewing any gate predicate, in Lean or in shell |
| `standards/reconciliation-contract.md` | What a documentation reconciliation may read and write; agents write prose, people write records | Updating a book's prose after a certification changed a digest |
| `tools/tooling-inventory.md` | What each piece of the tooling directory reads and writes, and what to consume rather than reimplement | Looking for an existing tool, or about to write a new one |
| `tools/typst-template-contract.md` | The three-tier Typst template: tiers, modes, the certificate-only data input, label mechanics, pins | Authoring or compiling a book's Typst document |
| `tools/certify-guide.md` | Operating the certifier economically, and what its output does and does not warrant | Running `books/scripts/certify.sh`, or reading a run that looks green |
| `standards/observation-record.md` | The OBSERVATION record schema `books-observe.sh` writes: the seven dimensions, paired burdens, vacuous passes, omit-never-zero, and the digest-is-a-pointer rule | Reading or reasoning about `book.observation.json`, or writing anything that consumes it |
| `patterns/signal-tagging.md` | How working agents populate `tags.dimension`/`tags.polarity`/`tags.burden` on an `issues.jsonl` entry, with one worked example per dimension | Tagging a signal mid-dispatch so it survives into the observation record |
| `patterns/books-review-submode.md` | The complete and only specification for `/books --review`: per-dimension figures and trends, WHAT IS UNMEASURED, cost/issue-class/burden reporting, and the funnel to `--revise` | Running or modifying `/books --review` |
| `patterns/books-revise-submode.md` | The complete and only specification for `/books --revise`: the mandatory decision-record research step, the binding-clause research-and-escalate fork, backlog reconciliation, lead-session-only gates, and the watermark | Running or modifying `/books --revise` |
| `patterns/record-maintenance.md` | Where the record-editing diagnostics live, their blocking/advisory split, and the probe-ownership boundary | Amending the convention record, or deciding which check certifies what |

## Reading order, by what you are doing

Not every document is relevant to every dispatch. Three starting sets, each beginning with the
register:

- **Authoring a book, or tagging a component's modules.**
  `domain/known-gap-register.md`, then `standards/metadata-split.md`,
  `domain/layer-vocabulary-and-matrix.md`, `domain/book-toml-v2.md`, and
  `patterns/authoring-workflow.md` as the checklist to work through. Read
  `domain/gate-tiers.md` before declaring a tagging phase green -- a green `lake build` is not
  one.
- **Integrating books into a component that already has a gate.**
  `domain/known-gap-register.md`, then `patterns/gate-collision-ledger.md` and
  `domain/gate-tiers.md` before writing anything, then
  `patterns/warning-driven-convergence.md` when the warnings start.
  `patterns/gate-collision-ledger.md` exists so that the six collisions in it are read rather
  than rediscovered at ten minutes per gate run.
- **Certifying, or reading a certificate.**
  `domain/known-gap-register.md`, then `tools/certify-guide.md` for operation,
  `domain/certificate-ledger-and-records.md` for what comes out, and
  `domain/identity-and-versioning.md` plus `domain/status-and-trust-vocabularies.md` for what it
  means.

`tools/tooling-inventory.md` is the reference to consult whenever the question is "does something
already do this?"; `standards/forgery-probe-discipline.md` applies whenever a gate predicate is
added or changed. The two documentation contracts
(`tools/typst-template-contract.md`, `standards/reconciliation-contract.md`) describe a stage
that **no real book exercises today** -- read their opening measured-state notes before acting on
either.

## Conventions this corpus follows

- **Every figure carries a date and a measured marker.** A figure without one is a defect. The
  consuming repository is under active development, so a figure measured in one document may be
  stale in another; the date is what makes that detectable.
- **Paths are always full** (`books/scripts/certify.sh`), never a bare directory reference
  standing alone, so the pending `books/` -> `bookkit/` rename is a mechanical replacement.
- **Cross-references inside this corpus are plain backticked paths**, never eager `@`-imports.
- **Citations are durable anchors**: a file path, a `file:line`, a decision number, a script name,
  or a consuming-repository artifact path. Never an ephemeral task reference.
- **Where the design record describes something unbuilt, the document says so in the same
  breath**, and points at `domain/known-gap-register.md` for the detail.

## Convention version pin and staleness comparison

`manifest.json` carries two top-level keys, `convention_version` and `measured_at_commit`: this
corpus's own pin of the record's text, and the consuming-repository commit it was pinned against.
The record's own authority for this value is its second header bullet,
`- **Convention version**: X.Y.Z` (optionally `X.Y.Z-pre`), in `books/convention.md` --
Decision 19's "one handle" (`books/convention/19-convention-versioning-and-lockstep.md`, in
the consuming repository).

The whole comparison, stated once here rather than restated at each consuming site:

1. Read `- **Convention version**:` from the consuming repository's `books/convention.md`.
2. If it is present and differs from this corpus's pinned `convention_version`: report **once**
   that the record wins and this corpus is stale.
3. If the line is absent: report **once** that the record is unversioned (this corpus's own pin
   then has nothing live to compare against).
4. **Never blocking.** This extension has no hook (`manifest.json`'s `"hooks": []` stays empty)
   and gains none for this -- the comparison is a reported observation, never a gate. This
   mirrors Decision 19's own severity split: a record-vs-manual mismatch is blocking *inside the
   consuming repository's own check*, but an extension-pin mismatch is advisory there precisely
   because the extension is deployed on its own schedule from another repository; this corpus's
   own non-blocking posture is the mirror image on this side.
5. No new script, no new rule file, no new command or flag performs this. It is a documented
   procedure an agent dispatched into `/books`'s sub-modes (or `/reconcile`) follows by reading
   the two values and reporting per the rule above -- the four consuming sites below each carry a
   one-line pointer here rather than a second copy of the procedure.

**Consuming sites** (pointer only, not a restatement): `skills/skill-books-review/SKILL.md`'s
Shared Sub-Mode Skeleton step 1 (Edge Case Checks), each sub-mode's own Edge Case Checks in
`patterns/books-review-submode.md` and `patterns/books-revise-submode.md`, and
`skills/skill-books-reconcile/SKILL.md`'s own Edge Case Checks.

**`convention_version` is also an optional field** on the canonical observation record
(`standards/observation-record.md`), carrying the pin value a given task's dispatch was measured
against, sourced from the same `- **Convention version**:` marker.
