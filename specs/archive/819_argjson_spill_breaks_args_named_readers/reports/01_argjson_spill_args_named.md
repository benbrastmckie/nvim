# Research Report: Task #819

**Task**: 819 - A spilled jq binding is unreachable via $ARGS.named, silently nulling a written field
**Started**: 2026-12-13
**Completed**: 2026-12-13
**Effort**: small (one script, one test-suite extension, one header-comment update, one redeploy)
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/state-write.sh` (full read)
- Codebase: `agent-system/extensions/core/scripts/test-state-write-large-payload.sh`,
  `test-state-write-spill-names.sh` (existing regression suites for this mechanism)
- Codebase: `agent-system/extensions/core/agents/meta-builder-agent.md` Stage 6 write template
- `specs/central-errors.jsonl` cross-repo incident log (searched for prior spill-related defects)
- Direct `jq` experimentation (jq-1.8.2) proving the mechanism and a candidate fix
**Artifacts**:
- This report: `specs/819_argjson_spill_breaks_args_named_readers/reports/01_argjson_spill_args_named.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The defect is real and confirmed by direct `jq` experimentation: a binding forwarded through
  `jq --slurpfile __spill_N FILE` plus an `(\$__spill_N[0]) as \$NAME` prefix resolves correctly as
  bare `$NAME`, but is **absent from `$ARGS.named`** — `jq` only ever populates `$ARGS.named` from
  its own `--arg`/`--argjson` CLI bindings, never from an `as` binding synthesized inside the
  filter text. A consumer filter written as `$ARGS.named.NAME` silently reads `null` for a spilled
  value, with no error and exit 0.
- Candidate (a) — "make the spill genuinely transparent" — **is expressible in jq** and was
  verified directly: shadowing the built-in `$ARGS` via `{named: ($ARGS.named + {NAME: $NAME}),
  positional: $ARGS.positional} as $ARGS | ...`, placed once after the existing per-binding `as
  $NAME` prefix chain, makes `$ARGS.named.NAME` resolve to the spilled value for every spilled
  binding, while leaving the bare `$NAME` form, `$ARGS.positional`, and the byte-identical-when-
  nothing-spilled invariant all intact. This was confirmed for multiple simultaneous spilled
  bindings in one call.
- Recommendation: adopt candidate (a) as the fix, at the single `EFFECTIVE_FILTER` construction
  site (the existing spill-prefix block), rather than (b) narrowing the header's claim and
  pushing the burden onto every current and future `$ARGS.named` consumer, or (d) auditing every
  consumer first. (a) closes the whole defect class in one place and makes the header's existing
  transparency claim literally true, for both access styles, with no caller-visible change.
- Of the six `$ARGS.named` fields `meta-builder-agent.md`'s Stage 6 template reads today
  (`.slug`, `.title`, `.desc`, `.topic`, `.route_verdict`, `.route_verdict_history_entry`), **none
  currently binds through the spill mechanism** in the committed template: `slug`/`title`/`desc`/
  `topic` are bound via plain `--arg` (never spills, by construction — only `--argjson`/
  `--argjson-file` can spill), and `route_verdict`/`route_verdict_history_entry` are bound by
  `--route-verdict-creation=<json>`'s own `JQ_ARGS+=(--argjson ...)` append, which bypasses the
  spill-threshold check entirely (it is appended directly to `JQ_ARGS`, outside the `--argjson`
  case arm in the argument-parsing loop where the threshold check lives) and is therefore never
  spilled either. The incident the task description reports — a real task creation where
  `description` was written `null` after the caller reached for `--argjson-file` — is consistent
  with an agent improvising that flag at dispatch time for an oversized description (the Stage 6
  block is agent-interpreted guidance, not a literally-executed script the agent cannot deviate
  from), not with a currently-reproducible defect in the committed template text. The underlying
  mechanism defect is real and script-level regardless; this just means the regression test
  should exercise the mechanism directly (as the existing suites already do) rather than needing
  a change to `meta-builder-agent.md` itself.
- No existing test in `test-state-write-large-payload.sh` or `test-state-write-spill-names.sh`
  reads a spilled binding through `$ARGS.named` — both suites exercise only the bare `$NAME`
  form. This is the exact gap the dispatch's required regression case must close.

## Context & Scope

Scope: `agent-system/extensions/core/scripts/state-write.sh`'s transparent spill mechanism
(Phase 1 of this script's own history: the oversized-`--argjson` auto-spill and the
caller-driven `--argjson-file` flag), and every current reader of `$ARGS.named` against a value
that mechanism might spill. Out of scope per the dispatch: the two already-closed defects in the
same mechanism (the `__spill_N` counter-collision bug and the audit-evidence gate's own
hardcoded `--slurpfile` call sites), and the `two_root_classification_of_remaining_consumers`
held record that also names this file (no dependency edge recorded, per the dispatch's own
Territory Note — that record is on HOLD and cannot run concurrently).

## Findings

### Codebase Patterns

**The spill mechanism (state-write.sh:306-333, 396-445, 722-733).** Two paths spill a binding
into `jq --slurpfile`: an oversized `--argjson` value (`${#3} > SPILL_THRESHOLD`, 100000 bytes,
checked at line 403) and every `--argjson-file NAME PATH` (unconditional, line 440). Both append
a `--slurpfile __spill_N FILE` to `JQ_ARGS` and record the mapping
(`SPILL_PRIVATE_NAMES`/`SPILL_PUBLIC_NAMES`). `EFFECTIVE_FILTER` is then built once
(lines 722-733) by prefixing the caller's own filter with one `(\$__spill_N[0]) as \$NAME |`
clause per spilled binding — this is what makes the bare `$NAME` form work, and it is the ONLY
restoration this script performs. Nothing touches `$ARGS.named`.

**Verified empirically** (jq-1.8.2, run directly, not inside the production script):

```
$ jq -n --slurpfile __spill_0 spill.json '($__spill_0[0]) as $foo | {bound: $foo, named: $ARGS.named}'
{
  "bound": [],
  "named": { "__spill_0": [[]] }
}
```

`$ARGS.named` carries the **private** slurpfile name (`__spill_0`), not the public `NAME` the
caller asked for (`foo`) — confirming the defect exactly as the dispatch describes it. By
contrast, a plain `--argjson`/`--arg` binding always populates `$ARGS.named` under its own public
name, which is why ordinary (non-spilled) callers never see this:

```
$ jq -n --argjson bar '[1,2]' '{bound: $bar, named: $ARGS.named}'
{ "bound": [1,2], "named": { "bar": [1,2] } }
```

**`--route-verdict-creation`'s own bindings never spill.** Its two synthesized bindings
(`$route_verdict`, `$route_verdict_history_entry`, lines 701-706) are appended directly to
`JQ_ARGS` via `JQ_ARGS+=(--argjson route_verdict "$ROUTE_VERDICT_CREATION_JSON")` — this bypasses
the `--argjson` case arm in the argument-parsing `while` loop (lines 396-421) entirely, which is
the only place the `SPILL_THRESHOLD` check and the spill machinery live. So these two bindings
are always plain `--argjson` from jq's perspective, regardless of payload size, and always
populate `$ARGS.named` correctly. (This is a size-limit gap worth flagging separately — an
unbounded `evidence[]` array here could in principle hit `MAX_ARG_STRLEN` — but it is not part of
this defect, and not in scope for this task.)

**`meta-builder-agent.md` Stage 6 (agents/meta-builder-agent.md:399-414).** The write template
reads six fields via `$ARGS.named` (`.slug`, `.title`, `.desc`, `.topic`, `.route_verdict`,
`.route_verdict_history_entry`). As committed, the call binds `slug`/`title`/`desc`/`topic` via
plain `--arg` (line 410-411: `--arg slug "$slug" --arg title "$task_title" --arg desc
"$task_description" --arg topic "$batch_topic"`) and `deps`/`rationale` via plain `--argjson`
(ordinary-sized JSON arrays, not user-authored free text, unlikely to cross 100000 bytes in
practice). None of the six `$ARGS.named`-read fields is bound through a path that can spill in
the current template text. `git log -p` on this file shows no prior occurrence of
`--argjson-file` at all. The incident described in the task — `description` written `null` after
a real task creation used `--argjson-file` — is therefore most plausibly an agent-time
improvisation (Stage 6 is agent-interpreted guidance inside a markdown command file, not a
literally-executed script the dispatched agent is mechanically bound to byte-for-byte; an agent
hitting an overlong `--arg desc` value, or choosing `--argjson-file` for some other reason at
dispatch time, would reproduce exactly the reported symptom). This does not change the finding
that the *mechanism* is defective and must be fixed; it only means the regression case belongs
in the mechanism's own test suites (which already construct exactly this `--argjson-file`
scenario) rather than requiring an edit to `meta-builder-agent.md`'s template, which is not
currently a reproducible instance of the bug.

**No existing regression coverage reads a spilled value through `$ARGS.named`.** Both
`test-state-write-large-payload.sh` (509 lines; Cases A0/A/B/C/D/E/F, all against `--argjson-file`
or oversized `--argjson`, all via the bare `$NAME`/bare-variable form) and
`test-state-write-spill-names.sh` (348 lines; Cases A/B/C/D, all about naming/collision, not
`$ARGS.named` reachability) verify only the bare-`$NAME` path. `test-state-write-large-payload.sh`
Case A (lines 136-163) is the closest existing fixture to extend: it already builds a
>131,072-byte payload file, calls `state-write.sh` once with `--argjson-file bigval
"$PAYLOAD_FILE"`, and checks the written result — adding a parallel case with a filter of
`.+{"big": $ARGS.named.bigval}` (or a second field alongside the existing bare-`$bigval` filter)
exercises exactly the gap, using the fixture already in place. The suite's own cleanup/isolation
pattern (temp root, copied scripts, `pass()`/`fail()` counters) requires no new file.

### Generated/Derived Companion Surfaces

None identified. This defect and its fix are confined to `state-write.sh`'s internal jq
invocation and its own test suites; no generated/derived companion surface (TODO.md,
index-entries.json, etc.) depends on the spill mechanism's internal binding shape.

### External Resources

None consulted — this is a self-contained shell/jq mechanism question, fully resolvable by
reading the script and running `jq` directly. No web research was needed or performed.

## Recommendations

**Adopt candidate (a).** Make the spill genuinely transparent by injecting every spilled
binding's public name into `$ARGS.named`, verified directly to be expressible in jq by shadowing
the built-in `$ARGS` variable with `as $ARGS` (jq's `$ARGS` is an ordinary lexically-scoped
variable from the filter's point of view; shadowing it does not disturb jq's own CLI-level
population of the original `$ARGS`, since that happens before the filter runs at all):

```
$ jq -n --slurpfile __spill_0 descfile.json --slurpfile __spill_1 titlefile.json \
    '($__spill_0[0]) as $desc | ($__spill_1[0]) as $title |
     {named: ($ARGS.named + {desc: $desc, title: $title}), positional: $ARGS.positional} as $ARGS |
     {direct_desc: $desc, via_named_desc: $ARGS.named.desc, via_named_title: $ARGS.named.title, via_named_missing: $ARGS.named.nope}'
{
  "direct_desc": "hello desc",
  "via_named_desc": "hello desc",
  "via_named_title": "my title",
  "via_named_missing": null
}
```

This confirms, for two simultaneously spilled bindings in one call: the bare-`$NAME` form still
works unchanged, `$ARGS.named.NAME` now resolves correctly for each spilled NAME, an
unrelated/non-existent `$ARGS.named` key still correctly reads `null` (no over-claiming), and
`$ARGS.positional` is preserved untouched (jq never populates it here — `state-write.sh` never
uses `--args`/`--jsonargs` — so passthrough is a no-op today but correct for any future caller
that might).

**Where to land it**: the existing spill-prefix construction at `state-write.sh` lines 722-733
(`EFFECTIVE_FILTER` built from `SPILL_PRIVATE_NAMES`/`SPILL_PUBLIC_NAMES`). Append one more clause
to `spill_prefix`, built once from `SPILL_PUBLIC_NAMES` (reusing the arrays already populated),
guarded by the same `if [ "${#SPILL_PRIVATE_NAMES[@]}" -gt 0 ]` check already there — so
`EFFECTIVE_FILTER` stays byte-identical to `JQ_FILTER` whenever nothing is spilled, preserving the
script's own documented invariant. This sits *before* the `--allocate-into` allocation prefix is
prepended (unchanged ordering), and has no interaction with `--route-verdict-creation`'s
bindings, which — per Findings above — never enter the spill machinery at all.

**Why not (b) or (d) as the fix itself**: (b) (narrow the header's claim, make every consumer use
bare `$NAME`) leaves the trap armed for the next template author and does not match the header's
own stated design intent ("no caller-supplied `--argjson-file` CLI flag has to change"). (d)
(audit every consumer first) is good due diligence and costs little, but is not a prerequisite
for (a) to be correct or safe to land — (a) fixes the mechanism for every past, present, and
future `$ARGS.named` consumer uniformly, so an audit would only be confirming the fix's effect,
not gating it. A light pass over the six `$ARGS.named`-reading files found by
`grep -rl '\$ARGS\.named'` (`commands/task.md`, `state-write.sh` itself,
`orchestrate-cycle-plan.sh`, `agents/meta-builder-agent.md`, `skills/skill-spawn/SKILL.md`,
`skills/skill-fix-it/SKILL.md`) is cheap enough to include as a verification step in the plan,
not a separate research round.

**Header comment update**: lines 309-311's existing claim ("no existing or future
CALLER-SUPPLIED `--argjson-file`/`--argjson` CLI flag has to change to benefit from this") becomes
literally true for `$ARGS.named` readers too, once (a) lands — the comment should be extended to
say so explicitly (one sentence), since the current wording is silent on `$ARGS.named` and that
silence is exactly what let this defect go unremarked for two prior fixes in the same mechanism.

**Regression test**: extend `test-state-write-large-payload.sh` (the suite that already builds
the exact `--argjson-file`-over-the-ceiling fixture Case A uses) with one new case that applies a
filter reading the spilled value through `$ARGS.named.NAME` and asserts the written result is
non-null and matches the source payload. Write the case to run **before** the fix lands and
confirm it fails (writes `null`), then confirm it passes after — satisfying the dispatch's
explicit "must fail before, pass after" requirement. `test-state-write-spill-names.sh` is a
secondary candidate (it already has the multi-binding/collision fixture shape) if the plan prefers
to verify `$ARGS.named` reachability for *multiple simultaneous* spilled bindings in one call,
mirroring this report's own two-binding `jq` proof above; either suite, or both, satisfies "extend
the appropriate one rather than adding a new file."

## Decisions

- The design question is resolved: candidate (a) is both expressible and the right scope for the
  fix (closes the defect class at the mechanism, not per-consumer).
- No dependency edge is added against the held `two_root_classification_of_remaining_consumers`
  record, per the dispatch's own Territory Note (HOLD means no concurrent write hazard).
- The regression case belongs in the existing mechanism-level test suite(s)
  (`test-state-write-large-payload.sh` and/or `test-state-write-spill-names.sh`), not as a change
  to `meta-builder-agent.md`, since the committed template text does not currently exercise the
  spill path for any of its six `$ARGS.named` reads.

## Risks & Mitigations

- **Risk**: a future caller writes a filter that relies on `$ARGS.named` NOT containing the
  internal `__spill_N` private names (e.g. iterates `$ARGS.named | keys` and expects an exact,
  closed set). **Mitigation**: the fix's `+`-merge keeps the private `__spill_N` entries present
  in `$ARGS.named` alongside the newly-added public-name entries (verified above: only the
  explicitly-merged public keys and the pre-existing keys appear — the merge does not remove
  `__spill_N`, it is additive). This is a pre-existing surface (every spilled call already adds
  `__spill_N` to `$ARGS.named` today, unfixed), so the fix does not newly introduce it; worth a
  one-line note in the header comment if the plan wants to be explicit about it, but not a
  blocking concern for any current consumer (none iterates `$ARGS.named` keys).
- **Risk**: the shadow technique is fragile against a future jq version change in `$ARGS`
  semantics. **Mitigation**: `as $ARGS` is ordinary jq variable binding (jq 1.5+); this system's
  own `jq-1.8.2` and the repo's general reliance on near-universal jq features make this a low
  risk. The regression test itself is the durable guard against any future jq behavior drift.
- **Risk**: the shellcheck gate and the redeploy step (`deploy-headless.sh`) are both explicit
  verification requirements in the dispatch; a one-line `EFFECTIVE_FILTER` construction change is
  pure bash string-building, already inside an existing `set -euo pipefail` script with an
  existing shellcheck-clean baseline, so no new shellcheck surface is expected. **Mitigation**:
  run the gate as specified; no special handling anticipated.

## Context Extension Recommendations

- **Topic**: jq's `$ARGS.named` vs. `as $NAME` binding distinction.
- **Gap**: no existing context file documents that `jq --slurpfile`/`as $NAME` restoration does
  not populate `$ARGS.named`, nor that `$ARGS` itself can be shadowed via `as $ARGS` to repair
  this. This is exactly the kind of jq-specific pitfall `context/patterns/
  jq-escaping-workarounds.md` already exists to catalogue for a different jq gotcha (`!=`
  escaping).
- **Recommendation**: after the fix lands, add a short section to
  `context/patterns/jq-escaping-workarounds.md` (or a new sibling pattern file if the plan
  prefers) documenting the `$ARGS.named` gap and the `as $ARGS` shadow-merge idiom as the general
  repair technique, so a future script that independently reaches for `--slurpfile`-based
  transparent spilling does not need to rediscover this.

## Appendix

### Search queries / commands used

- `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh ... 1 819` → `FRESH`
- `grep -n 'ARGS\.named\|ARGS\[' agent-system/extensions/core/scripts/state-write.sh`
- `grep -rl '\$ARGS\.named' agent-system/extensions/core` (six files, listed in Findings)
- `grep -rl -- '--argjson-file' agent-system/extensions/core` (three files: `state-write.sh` and
  its two existing test suites — no production caller currently uses this flag)
- `git log -p --follow -- agent-system/extensions/core/agents/meta-builder-agent.md | grep
  'argjson-file'` → no matches in history
- Direct `jq -n` experiments (jq-1.8.2) proving: (1) the defect (`$ARGS.named` carries the
  private `__spill_N` name, not the public `NAME`); (2) the unaffected case (plain `--argjson`
  populates `$ARGS.named` under its own public name); (3) the fix (`as $ARGS` shadow-merge makes
  `$ARGS.named.NAME` resolve correctly for one or more simultaneous spilled bindings, while
  preserving the bare-`$NAME` form and `$ARGS.positional`)
- `specs/central-errors.jsonl` / `specs/events.jsonl` grepped for prior spill/argjson-file
  incidents — found three unrelated cross-repo `MAX_ARG_STRLEN`/argv-length incidents (a
  different Sapience/sf1-engine repo), none bearing on this specific `$ARGS.named` gap
