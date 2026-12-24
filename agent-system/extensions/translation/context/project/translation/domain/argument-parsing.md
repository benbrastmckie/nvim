# Argument Parsing: `argv` Grammar Becomes a Typed Parameter

A shell script's argument grammar -- positional arguments, `--flag value` pairs, a `--flag=value`
form, short-option clustering -- has no counterpart once the operation is a function: the typed
side receives a parameter (or a small parameter object), not a process invocation with an
argument vector. There is nothing to parse, because there is nothing to re-grammar.

## This Is an Expected Drop, Not a Gap

This is the single largest dropped-case class in a real port's reference case list: it appears as
a dropped reason across most of a module's shell suites. A port research round must not try to
carry these cases forward into the new module's own tests. The case list's dropped-reason entry
for each is simply "the input is a typed value" -- the function takes a value, not an `argv`, so
no case exercising argument-grammar parsing has anything left to assert against.

## What Does Carry

A shell script's argument grammar sometimes encodes a real behavioural distinction that is not
itself about parsing -- for example, a flag that selects between two genuinely different
operations, or a default value a caller silently relies on. That distinction carries, but it
carries as a parameter's default or as two separate typed operations, never as a parsing case.
Distinguish the two before dropping: "this flag's value changes which branch runs" is a carried
case restated as a parameter; "this flag's value had to be a string of a particular shape" is a
dropped parsing case.

## What a Case List Entry Looks Like

A dropped row citing this reason names the specific flag or positional argument and states "the
input is a typed value" (or the near-identical phrasing a research round found at the reference
revision) as the reason -- never a bare "n/a" or "dropped, obviously." The equivalence contract's
arithmetic self-check still applies: a row dropped for this reason is counted in the suite's
dropped total like any other.
