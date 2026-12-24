# Translation Context Tree

Pointer index for the shell-to-TypeScript port idiom mapping this extension adds on top of the
`typescript` extension's generic language context. Nothing here duplicates that base tree
(style guide, `tsconfig.json` reference, module systems, path aliases, Zod patterns, the `tsc`
CLI, package-manager detection) -- a port task loads both trees together, this one for the
shell-to-typed translation idiom and the base one for ordinary TypeScript authoring.

## Scope Boundary

This tree answers "what does a shell idiom become in typed code, and how is a module-by-module
port staged and verified." It does not re-explain TypeScript syntax, `tsconfig.json` options, or
generic module-system mechanics -- those questions route to `project/typescript/**` instead.

## Loading Strategy

Every entry below is tagged `load_when.task_types: ["typescript:port"]` and
`load_when.agents` naming only the two port agents (never the shared `planner-agent` -- a
plan-authoring concern loads via the `plan-authoring` keyword on its own entry instead, never by
widening `load_when.agents`).

## Directory

```
context/project/translation/
  README.md                                   # this file
  domain/
    argument-parsing.md                       # argv grammar -> typed parameter
    exit-code-conventions.md                  # exit status -> result union
    jq-to-typed-data.md                       # jq pipeline -> schema/model/store module
    flock-to-typed-lock.md                    # flock -> typed lock module
    subprocess-policy.md                      # which layer may start a process
  patterns/
    port-pipeline-stages.md                   # the nine-stage module order
    shell-native-seam.md                      # the derived-type cutover mechanism
    test-strategy-translation.md              # behaviour-through-index.ts test rules
    known-failing-ledger.md                   # comparison-only verdict discipline
    shared-registration-census.md             # shared files every module task touches
  standards/
    module-map-schema.md                      # the layering map schema and its invariant
```

## Five Idioms, One Mechanism

The five `domain/` files each answer one "what does this shell idiom become" question. They
share a single underlying mechanism for *how* a module task proves the answer correct: carry the
reference-revision case, state it in the new module's own tests, and remove the shell-backed
side in the same commit that lands the native one. `patterns/shell-native-seam.md` and
`patterns/port-pipeline-stages.md` state that mechanism once; the `domain/` files do not repeat
it.
