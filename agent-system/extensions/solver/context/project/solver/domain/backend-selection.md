# Backend Selection: z3 vs. cvc5

How to choose a backend when the host task (or the surrounding tool invocation) admits a
choice, what each backend tends to be stronger at, and the one rule that holds across every
comparison below: **a benchmark figure measured on one backend does not transfer to the other**.
The two solvers use different decision procedures, different default heuristics, and — per
`resource-limits.md` — incompatible resource-accounting units. A problem instance that is fast
under z3's default tactic sequence can be slow under cvc5's, and the reverse, with no reliable
way to predict which from problem shape alone; always measure the actual instance against the
actual backend rather than extrapolating from the other backend's number.

## When the Host Admits a Choice

Some callers choose a backend implicitly (a project already standardized on one, a library only
binds one), and some callers genuinely get to pick. When picking is live:

- **Already-written constraints in one backend's native syntax.** Staying on that backend avoids
  a translation step and the risk of a translation bug; use SMT-LIB2 (see `solver-apis.md`) only
  when the constraint set must move.
- **Need for `cvc5.pythonic`'s z3-shaped porting convenience.** If most of the surrounding
  codebase is z3-flavored Python and only a small constraint set needs cvc5 (e.g. to double-check
  a result independently, see "Cross-Checking" below), `cvc5.pythonic` minimizes the rewrite.
- **Quantifier-heavy problems with no obvious instantiation pattern.** cvc5's enumerative
  instantiation and finite model finding (see `quantifier-instantiation.md`) are more actively
  developed completeness-oriented strategies than z3's; a problem that genuinely needs
  completeness over a finite domain is worth trying on cvc5 even when the rest of a project is
  z3-based.
- **Strings, sets, bags, or sequences theories.** cvc5 has historically carried first-class, more
  actively maintained theory solvers for these than z3; a problem whose core difficulty is in one
  of these theories (rather than arithmetic or bitvectors) is a reasonable candidate to try on
  cvc5 first.
- **Established tactic-level control over the solving pipeline.** z3's `Tactic`/`Goal`/`Then`/
  `OrElse` combinator API (see `smt-patterns.md`) gives fine user-level control over the
  preprocessing-and-solving pipeline that cvc5 does not expose the same way in Python; a workload
  that benefits from hand-tuned tactic sequencing is easier to express on z3.

## Cross-Checking

Running the same problem (via its SMT-LIB2 encoding) through both backends independently is a
legitimate and common practice for increasing confidence in a result — particularly a `sat`
result with a model that will be trusted, or an `unsat` result with no proof requested. Treat the
two runs' resource usage (rlimit, wall time) as independent measurements, never as a basis for
claiming one backend is "N times faster" than the other on this problem class in general.

## What Not to Do

Do not pick a backend based on a benchmark number from documentation, a blog post, or a prior
project's results on a *different* problem, and do not assume a resource-unit count that was fine
on one backend predicts anything about the other (see `resource-limits.md`'s non-comparability
statement). If backend choice matters for a specific instance, measure that instance.
