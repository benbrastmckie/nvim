# Port Equivalence Case List

The machine-readable record a port module's own stage-6 artifact produces (see
`patterns/port-pipeline-stages.md`): per-suite test-case accounting showing which of the
reference shell suite's cases are carried into the typed port and which are dropped, with a
reason, and the schema `port-case-list-validate.sh` decides a case list against.

## Shape

```json
{
  "suites": [
    {
      "suite": "<reference suite filename>",
      "case_count": <int>,
      "carried_count": <int>,
      "dropped_count": <int>,
      "carried": [
        { "case": "<original case name>", "test": "<new test name>", "module": "<module path>" }
      ],
      "dropped": [
        { "case": "<original case name>", "reason": "<one of the eight dropped-reason kinds>" }
      ]
    }
  ]
}
```

- `suites` -- one entry per reference shell test suite examined.
- `suite.case_count` -- the total number of cases the reference suite exercises. This is the
  subtotal every row below must sum to.
- `suite.carried_count` / `suite.dropped_count` -- the per-row-list lengths, restated as
  integers so the arithmetic self-check below is a pure comparison of declared fields, never a
  recount.
- `suite.carried[]` -- one entry per case carried into the port, naming the test that now states
  it and the module that test lives in. Both fields are mandatory; a carried case naming no test,
  or a test naming no module, is a map-authoring error.
- `suite.dropped[]` -- one entry per case not carried, naming a reason from the eight-kind enum
  below. A reason outside the enum is a map-authoring error.

## The Arithmetic Self-Check, as a Decidable Predicate

For every suite entry `S`, both of the following must hold exactly, as integer equality:

1. `len(S.carried) == S.carried_count`
2. `len(S.dropped) == S.dropped_count`
3. `S.carried_count + S.dropped_count == S.case_count`

A mismatch in any of the three is reported naming `S.suite` by name, the two sides of the
mismatched equality, and which of the three checks failed -- never a bare count with no suite
attribution, since a case list covers multiple suites and an unattributed mismatch leaves the
reader to recheck all of them.

## The Eight-Kind Dropped-Reason Enum

A dropped case's `reason` field is exactly one of these eight tokens, closed -- no other value
is accepted:

1. `argument-grammar` -- the case exercises a script's argv parsing; the port replaces argv with
   a typed parameter, so the case has no typed analogue (see `domain/argument-parsing.md`).
2. `exit-codes` -- the case exercises a numeric exit status; the port's result union replaces it
   (see `domain/exit-code-conventions.md`).
3. `message-strings` -- the case asserts an exact stdout/stderr string the port does not
   reproduce verbatim (a message format change, not a behavior change).
4. `unused-flags` -- the case exercises a flag or option the port's typed surface never exposes
   because no caller in this module uses it.
5. `layer-reassignment` -- the case's behavior moved to a different module during layering (see
   `standards/module-map-schema.md`); it is carried there, not here.
6. `no-owner-in-this-module` -- the case exercises behavior this module never owned to begin
   with (a shared helper, a caller's responsibility); it belongs to another module's own case
   list, not a drop from this one.
7. `suite-self-properties` -- the case tests the shell suite's own test harness (setup/teardown,
   fixture plumbing) rather than the module under test, and has no port-side analogue by
   construction.
8. `dependency-removed` -- the case exercises a dependency (a tool, a subprocess, a library) the
   port removes outright rather than replaces.

## Validator Argument Grammar, Output Format, and Exit-Code Convention

This section is the validator's own interface contract -- the schema above leaves these three
open, and `port-case-list-validate.sh` implements exactly what is written here, nothing left to
the script's own discretion.

**Argument grammar**: `port-case-list-validate.sh <case-list.json>` -- exactly one positional
argument, the path to a case-list JSON file conforming to the shape above. No flags are defined.
A missing or unreadable path is reported as a validator-input error, distinct from a
case-list-content error (see exit codes below).

**Output format**: one line per finding, each prefixed `[port-case-list-validate]`. A clean
case list prints exactly one summary line: `[port-case-list-validate] summary: suites=<N>
carried=<N> dropped=<N> -- all checks passed`. A failing case list prints one line per violated
check, each naming the offending `suite` by its `suite` field value, before the summary line
(whose counts still total across every suite examined, pass or fail).

**Exit-code convention**: `0` -- every suite's arithmetic self-check passes and every dropped
reason and every carried row is well-formed. `1` -- the case-list file is well-formed JSON
conforming to the shape above, but at least one suite fails the arithmetic self-check, names a
dropped reason outside the eight-kind enum, or has a carried row missing `test` or `module`.
`2` -- the input itself cannot be validated at all (missing path, unreadable file, malformed
JSON, or JSON that does not conform to the shape above at all -- missing `suites` key). Exit `2`
is a validator-input error, never conflated with exit `1`'s content-level findings.
