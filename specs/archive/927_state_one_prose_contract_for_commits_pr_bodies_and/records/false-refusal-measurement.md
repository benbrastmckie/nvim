# False-Refusal Measurement — Task #927

Measured at HEAD (commit `9ab2ec80d`, Phase 3 just landed), using the actual shipped library
(`agent-system/extensions/core/scripts/lib/scribe-prose-patterns.sh`) rather than re-deriving
the rules by hand — the same functions `git-commit-scoped.sh` and `guard-commit-citations.sh`
will call in Phase 5.

## Subset Definition

The **conforming subset** is every historical commit whose subject (first line of its message)
matches `$SCRIBE_SUBJECT_SHAPE_ERE` — a task-scoped subject (`task {N}[ phase {P}[.{O}]]:
{text}`, generalized to tolerate multi-task lists, ranges, and OpenCode `OC_{N}` identifiers) or
one of the seven system-operation prefixes (`todo:`, `errors:`, `review:`, `sync:`, `slice:`,
`meta:`, `orchestrate conclusion:`). This is the same subset `context/contracts/scribe-prose.md`
names in its "False-Refusal Measurement Scope" section — scoped deliberately away from the
repository's entire, historically mixed commit log, which contains a large population of
pre-convention, directly human-authored ad hoc subjects (`update`, `cleanup`, `minor`, `Merge
branch '...'`, bare `test`) that predate every convention this contract states and are not
produced by any governed path today.

## Method

A driver script sourced the library, iterated `git log --format="%H<0x02>%B<0x03>"` over the
full history (unique delimiters avoid any collision with real commit text), and for every
record whose subject matched the conforming-subset definition above, ran every BLOCKING-bearing
check function (`scribe_check_subject_length`, `scribe_check_session_trailer`,
`scribe_check_attribution_trailers`) against that commit's real subject/message text, counting
any `BLOCKING:`-prefixed finding as a refusal. `scribe_check_subject_shape` itself is not
separately counted — by construction, every record in the conforming subset already matches
`$SCRIBE_SUBJECT_SHAPE_ERE`, so its own refusal count over this subset is 0 by definition; this
is not a gap in the measurement, just a redundant check avoided.

## Results

```
total commit records:        16,615
conforming subset size:      13,641
max conforming subject len:  412 characters
```

| BLOCKING rule | Refusals against the conforming subset |
|---|---|
| subject-shape | 0 (by definition — see Method) |
| subject-length (500-char bound) | 0 |
| session-trailer (format-if-present) | 0 |
| attribution-trailer (format-if-present) | 0 |

**Zero false refusals across every BLOCKING rule.** This re-confirms, against the actual
shipped library rather than an ad hoc approximation, the measurements made informally during
Phase 1 while designing the contract (which is why the contract's BLOCKING tier already reads
the way it does — e.g. why Session-trailer *presence* is ADVISORY rather than BLOCKING: an
earlier design draft treating presence as mandatory was measured at ~400 false refusals before
Phase 1's contract text was finalized, and corrected before ever being committed; see Phase 3's
progress-file deviation record for that correction's own history).

## DECISION GATE

Every BLOCKING rule measures zero false refusals against the conforming subset. Per the plan's
Decisions section ("any BLOCKING rule that refuses a conforming message in practice is demoted
to ADVISORY ... rather than reverting the contract or the wiring"), no rule triggers that
demotion here — there is nothing to demote. **Proceeding to Phase 5.**
