# Lean citation

Rules L37 to L39.

## L37. `#leansrc` and `#leanref`

`#leansrc("Module", "name")` is a block-level pointer, placed after the statement or definition
it formalises, printed as "Lean: `name` in `Module`". `#leanref("name")` is an inline pointer to
the same declaration, printed in raw text. Both arguments are string literals on one line of
source — never split across lines, never built from a variable — which is what lets a mechanical
check resolve them against the Lean library without evaluating Typst code.

- Why: a block pointer after a statement and an inline pointer within prose serve two different
  reading situations (citing the Lean counterpart of a whole result, versus citing it in passing
  within a sentence), and keeping the arguments as literal strings on one line is what makes
  L39's resolution check possible without a Typst evaluator.
- Compliant: `#leansrc("Veil.Frame", "StepsIn")` on its own line after a `theorem` statement;
  `#leanref("StepsIn")` used inline elsewhere.
- Non-compliant: `#leansrc("Veil." + modname, "StepsIn")` — the module argument built from a
  variable rather than written as a literal.
- Check: `lean-names` (mechanical) resolves the literal arguments; the one-line, string-literal
  requirement itself is `by-the-reader`.

## L38. The `correspondence.typ` table

A document directory that needs a table of Lean correspondence holds one `correspondence.typ`
file. Each entry names a statement by its label, gives a status (`proved`, `defined`, `differs`,
or `none`), and lists the Lean declarations that correspond to it — each declaration given as
`module: "Module", name: "name"` on a line of its own, which is what lets L39's check resolve a
`correspondence.typ` entry the same way it resolves a `#leansrc` call. An entry of status `none`
lists no declaration; an entry of any other status lists at least one.

- Why: a reader comparing the manual's results against their Lean formalisation benefits from
  one table, separate from the inline pointers L37 provides at each individual statement; keeping
  the declaration lines in the same `module: "...", name: "..."` shape as a `#leansrc` call lets
  one resolution routine (L39) check both.
- Compliant: `(label: "thm:widgets-exist", status: "differs", lean: ((module: "Demo.Steps", name:
  "widget"),), note: [...])`, one declaration on its own line.
- Non-compliant: an entry of status `"proved"` with an empty `lean:` list, or a status outside the
  four named values.
- Check: `lean-names` resolves each declaration line the same way it resolves a `#leansrc` call
  (mechanical); whether every statement that needs a row has one is `by-the-reader`.

## L39. Resolving a Lean name

Every `#leansrc`, `#leanref`, and `correspondence.typ` declaration line names a declaration of
the Lean library the document is checked against. A short name is accepted only where it picks
out exactly one declaration; where it is ambiguous, the full qualified name must be written
instead. The module argument of a `#leansrc` names a file of the library (`Module.Sub` names the
file `Module/Sub.lean`).

- Why: a Lean pointer that names no real declaration, or that names one ambiguously among
  several candidates, misleads a reader into trusting a formalisation that does not exist or
  that is not the one intended.
- Compliant: `#leansrc("Veil.Frame", "StepsIn")` where `Frame.lean` under a directory named
  `Veil` declares exactly one `StepsIn`.
- Non-compliant: `#leanref("mem")` where the Lean library declares three unrelated declarations
  ending in `.mem`, none of them the one intended, and the short name does not disambiguate.
- Check: `lean-names` (mechanical; builds a declaration index from the Lean root named by
  `--lean-root DIR` and resolves every pointer against it. A document with neither a Lean pointer
  nor a `correspondence.typ` declaration needs no Lean root and the check reports a clean SKIP in
  that case, per this extension's clean-degradation contract — see
  `../../../scripts/logos-verify.sh`.)
