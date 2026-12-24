# Exit-Code Conventions: Exit Statuses Become a Result Union

A shell script's exit status is a single integer collapsing every outcome -- success, a declared
failure mode, an unexpected crash -- into one axis a caller tests with `$?` or `if`. The typed
replacement is a result union: a value the operation returns, whose members are the outcomes the
caller's own logic decides between.

## The Governing Distinction

A member of the result union is an outcome the calling loop decides on. A rejected promise (an
uncaught throw) is a programming error, not a modelled outcome. This distinction is the whole
point of the translation: a shell script's "exit 1 because the config file was missing" and its
"exit 1 because of an unhandled bash error" are both just "exit 1" to the caller, but the typed
side must tell them apart -- the first is a union member the caller's logic branches on, the
second is a bug.

## Worked Shape

A result type with roughly this shape, generalised from the kinds of failure an exit status was
standing in for:

```typescript
type Outcome<T> =
  | { kind: "ok"; value: T }
  | { kind: "failure"; reason: KernelFailure };

type KernelFailure =
  | "exited"        // the external process the shell side shelled out to exited non-zero
  | "timed-out"      // a bounded wait expired
  | "not-started"    // the operation's precondition was never met
  | "bad-line"       // output in an unexpected shape
  | "unavailable";   // a dependency the operation needs is not present
```

A caller pattern-matches on `kind`; nothing throws for a case the union already names.

## What a Case List Entry Looks Like

A dropped row citing this reason states that a return type replaces a process status -- the case
itself is not dropped if its underlying behavioural distinction is preserved as a union member;
only the *exit-status-as-the-mechanism* framing is dropped. A carried row for an exit-code case
names which union member now states it.
