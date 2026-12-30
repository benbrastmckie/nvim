# Repo-Level Declarations in `.claude-extensions.json`

## Overview

`.claude-extensions.json`'s top level is open to hand-authored sibling keys beyond the two the
loader itself owns (`extensions`, `version`). This document names the declaration point
generically, documents its survival guarantee, and records the declaration schemas the agent
system currently reads from it: `derived_artifact_probes`, the repo-declared, build-free
derived-artifact staleness probe (see `scripts/lib/derived-artifact-probe-lib.sh` for the reader
and the two call sites that consume it); `uncommittable_paths`, the repo-declared drop list for a
touched, in-repository run-output path that must never be staged (see
`scripts/lib/uncommittable-path-lib.sh` for the reader and `scripts/git-commit-phase.sh`'s
Uncommittable-Path Classification, its one consumer) described below; `coupled_generated_surfaces`,
the repo-declared, advisory plan-authoring completeness check described below;
`generator_owned_paths`, the repo-declared globs of paths a generator rather than a hand owns,
read inline by `scripts/task-landing-verify.sh`'s V4 check and -- unlike every other key in this
list -- able to participate in deciding a verdict, described below; `verification_scope`,
the repo-declared touched-path-verification topology (tree roots, project-owned suite roots, and a
declarable resolver backend) described below; `integration_branch`, the name of the branch the
repository treats as its long-lived integration branch, whose declaration arms the
orchestration admission gate; `worktree_isolation`, the per-repository isolation mode that same
gate reads; `slice_plan_dir`, the tracked directory a durable slice-division plan lives
under; and `landing_lines`, the repository's own declared landing lines -- the branches `/slice`
lands on, each with the modes it is the target of, written by `/slice --config` or by hand.
`integration_branch`, `worktree_isolation`,
`slice_plan_dir`, and `landing_lines` are read by `scripts/lib/batch-admission-lib.sh` and
described in their own sections below.

### Sibling-Key Index

Every top-level key this document records, at a glance, so a future record touching
`.claude-extensions.json` can check for a name collision by reading this list rather than the
whole file:

| Key | One-line purpose |
|-----|-------------------|
| `derived_artifact_probes` | Repo-declared, build-free staleness probes for derived artifacts |
| `uncommittable_paths` | Repo-declared drop list for touched, in-repository run-output paths that must never be staged |
| `coupled_generated_surfaces` | Repo-declared, advisory plan-authoring completeness check |
| `generator_owned_paths` | Repo-declared globs of paths a generator owns, read by landing verification; **can decide a verdict** |
| `verification_scope` | Repo-declared touched-path-verification topology |
| `integration_branch` | The repository's long-lived integration branch; arms orchestration admission |
| `worktree_isolation` | Per-repository isolation mode read by the same admission gate |
| `slice_plan_dir` | Tracked directory a durable, hand-authored `slice-series.sh` plan document lives under (`/slice` itself no longer writes one) |
| `landing_lines` | Repo-declared landing lines -- the branches `/slice` lands on, each with its modes and, for a request line, an optional source line; written by `/slice --config` or by hand |

## Why `.claude-extensions.json` Survives a Hand-Authored Sibling Key

The loader's Lua read/write path (`lua/neotex/plugins/ai/shared/extensions/state.lua`) round-trips
the whole top-level table on every load/unload/redeploy cycle: `M.read` decodes the file's JSON
into one Lua table and only ensures `state.extensions` exists if it is missing; `M.write`
re-encodes and writes back exactly the table it is given. Neither function strips, allowlists, or
otherwise inspects any key beyond `extensions`/`version`. A sibling key a consumer repo adds by
hand therefore survives every load, unload, and redeploy the loader performs — it is simply never
touched.

This was the deciding reason `.claude-extensions.json` was chosen as the declaration point over
the alternatives considered: `project-overview.md` (free-form prose, not machine-read by any
postflight script) and a per-task `state.json` field (task-scoped, not repo-scoped — a
derived-artifact probe describes the REPOSITORY's own components, not any one task).

## The `derived_artifact_probes` Entry Schema

```json
{
  "derived_artifact_probes": [
    {
      "component": "<name, for logging only -- never interpreted or matched against anything>",
      "check_command": "<a single build-free shell command string>",
      "derived_output_dirs": ["<repo-root-relative directory or file path>", "..."]
    }
  ]
}
```

- `component` — a human-readable label used only in diagnostic output (the `DERIVED-STALENESS:`
  lines both engines emit). Never interpreted, matched, or cross-referenced against anything.
- `check_command` — a single shell command string, run verbatim. It MUST be build-free: a
  read-only check of whether a derived artifact is currently consistent with its inputs, never a
  command that regenerates, writes, or otherwise mutates anything. Exit 0 means "consistent";
  any non-zero exit (including a timeout, reported as 124) means "stale" and refuses the
  dispatch's completion this cycle.
- `derived_output_dirs` — an array of repo-root-relative paths (directories or individual files).
  Any file under one of these prefixes that an implementation agent reports as modified is
  treated as in-scope derived output rather than a `file_scope` excursion, so it is committed
  with the change that caused it instead of being silently dropped (see "Containment and the
  Derived-Output Exemption" below).

## The `uncommittable_paths` Entry Schema

```json
{
  "uncommittable_paths": [
    {
      "component": "<name, for logging only -- never interpreted or matched against anything>",
      "paths": ["<repo-root-relative file or directory prefix>", "..."],
      "reason": "<one line, surfaced in the warn line and issue row>"
    }
  ]
}
```

- `component` — a human-readable label used only in diagnostic output (the drop warning and the
  `uncommittable path` issue row). Never interpreted, matched, or cross-referenced against
  anything.
- `paths` (array of non-empty strings, required) — repo-root-relative file or directory prefixes.
  Containment against a `files_touched` entry is exact match or directory-prefix match only
  (trailing slashes normalized on both sides) — no glob expansion, and no
  ancestor-in-either-direction matching the way the Phase-Commit Containment Self-Check's own
  predicate allows. This is deliberately NARROWER than that predicate, because this declaration
  REFUSES a path rather than ADMITTING one, so a looser match here would silently drop more than
  the repository actually declared.
- `reason` (non-empty string, required) — one line, surfaced verbatim in both the drop warning
  and the `uncommittable path` issue row's `--what-happened` text.

**What this declares, and why it is a different shape from `derived_artifact_probes`.** A
`files_touched` path can be genuinely in this repository, truthfully touched (a gate rewrites it
on every run), and still something that must NEVER be staged: a run-output artifact whose
content is a measurement of the run that produced it, never itself consumed as input by anything
downstream. This is the opposite remedy from `derived_output_dirs` above: that declaration
widens containment so a regenerated, checked-in derived surface a gate CONSUMES survives the
Containment Self-Check and gets staged whenever it goes stale; `uncommittable_paths` narrows
containment so a run-output measurement NEVER gets staged, regardless of how stale or fresh it
is. Declaring a path under both keys is coherent, not contradictory ("probe it for staleness,
never stage it") — see the precedence rule immediately below for what happens when a path is
declared under both.

**Precedence over `derived_artifact_probes.derived_output_dirs`: the drop always wins.**
`scripts/git-commit-phase.sh`'s Uncommittable-Path Classification runs immediately after the
Repository Classification block and BEFORE the Containment Self-Check — in particular, before
that check's own derived-output-prefix widening is ever consulted for the classified path. A
path declared under both keys is therefore dropped, never admitted: the widening is never
reached for it.

**No `proposed_file_scope` deposit, not merely by omission.** The classification sits in the
pre-Containment region whose dropped paths never reach the deposit helper
(`propose_file_scope_addition()` in `git-commit-phase.sh`) in the first place, and that helper
additionally carries its own explicit refusal arm for a declared-uncommittable path, mirroring
its existing deployed-tree and repository-classification refusals, in case a future call site
ever reaches it for one. Re-seeding `specs/state.json`'s `file_scope` with a path that must never
be staged would guarantee an identical drop on every future phase — unlike an ordinary
scope-excursion drop, where the deposit exists precisely to widen the declaration toward reality.

**Fail-open-on-absence guarantee** (identical shape to `derived_artifact_probes` above):

| Condition | Result |
|-----------|--------|
| No `.claude-extensions.json` file | `[]` entries, zero effect |
| `jq` unavailable | `[]` entries, zero effect |
| Key absent | `[]` entries, zero effect |
| Key present, empty array | `[]` entries, zero effect |
| One entry missing/empty `reason`, or `paths` absent, non-array, empty, or not an array of non-empty strings | that one entry is DROPPED, with one named warning; every other valid entry still applies |

A repository that declares nothing — this repository included — is byte-for-byte unaffected: no
warning, no behaviour change, no new output; `scripts/git-commit-phase.sh` runs exactly as it did
before this key existed.

**Not unified with `derived_artifact_probes` as a fourth function on that library.** The shapes
and validation differ (no `check_command`, nothing executed), and the precedence rule above is a
consumer-site rule belonging to `git-commit-phase.sh`, not to either library. `uncommittable_paths`
is read by its own library, `scripts/lib/uncommittable-path-lib.sh`, modeled structurally on
`derived-artifact-probe-lib.sh`'s own fail-open shape rather than sharing its code.

## The `coupled_generated_surfaces` Entry Schema

```json
{
  "coupled_generated_surfaces": [
    {
      "trigger_glob": "<repo-root-relative glob identifying the SOURCE paths whose edits move a derived quantity>",
      "generated_paths": ["<repo-root-relative path that goes stale>", "..."],
      "commit_blocking": true,
      "note": "<diagnostic output only, never interpreted>"
    }
  ]
}
```

- `trigger_glob` (string, required) — a repo-root-relative glob identifying the SOURCE paths
  whose edits move a derived quantity.
- `generated_paths` (array of strings, required) — the derived artifacts that go stale when a
  matching source path is edited.
- `commit_blocking` (boolean, optional, default `true`) — whether the detecting check refuses the
  commit outright.
- `note` (string, optional) — diagnostic output only, never interpreted.

**Matching semantics are bash glob matching, not POSIX pathname expansion.** A phase path matches
`trigger_glob` when bash's `[[ path == glob ]]` matches, under which `*` CROSSES `/`.
`FormalSystem/**/*.lean` and `FormalSystem/*.lean` are therefore equally broad under this
matcher; write the simplest glob that expresses the intent and expect directory-crossing rather
than relying on POSIX pathname-expansion intuition.

**Fail-open-on-absence guarantee** (same shape as `derived_artifact_probes` above):

| Condition | Result |
|-----------|--------|
| No `.claude-extensions.json` file | `[]` entries, zero effect |
| `jq` unavailable | `[]` entries, zero effect |
| Key absent | `[]` entries, zero effect |
| Key present, empty array | `[]` entries, zero effect |
| One entry missing/empty `trigger_glob`, or `generated_paths` absent or not an array of non-empty strings | that one entry is DROPPED, with at most one named warning; every other valid entry still applies |

A repository that declares nothing — this repository included — is byte-for-byte unaffected: no
warning, no behaviour change, no new output.

**The one asymmetry against `derived_artifact_probes`.** This declaration is read at
PLAN-ACCEPTANCE time by an ADVISORY check (`scripts/validate-artifact.sh`'s per-phase `plan`
loop) and never executes a command of its own — it only compares declared strings against a
phase's own `Files to modify` entries. It therefore has no timeout, no privilege posture, and no
blocking behaviour; the blocking promotion `derived_artifact_probes` carries at
implement-postflight does not extend to it.

**Why the two schemas are not unified.** `derived_artifact_probes` has no trigger-pattern field
because it answers "is this derived artifact stale NOW?" at implement-postflight, by running a
command; `coupled_generated_surfaces` has no command field because it answers "did the plan
AUTHOR declare this derived artifact?" at plan-acceptance time, by reading the phase's own prose.
Both questions are kept as two separate schemas rather than folded into one, so a future reader
does not conflate a staleness probe with an authoring-completeness check.

**Promotion to a shared library.** `coupled_generated_surfaces` is read by
`scripts/lib/coupled-surface-lib.sh`, modeled on `derived-artifact-probe-lib.sh`'s own
`_derived_probe_load_entries_json` fail-open shape. It started as an inline helper in
`scripts/validate-artifact.sh` and was promoted to this shared library once a second consumer
existed — `scripts/slice-gate-forecast.sh`, in the `agent-system/extensions/git` extension,
which forecasts per-slice predicted gate status by intersecting this reader's declared entries
with `verification_scope.project_gates[].input_corpus`. Both consumers source the library and
call the same four functions (`_cgs_find_repo_root`, `_cgs_resolve_repo_root`,
`_cgs_load_entries_json`, `_cgs_entries`); neither copies the reader.

## The `generator_owned_paths` Entry Schema

```json
{
  "generator_owned_paths": [
    "<repo-root-relative glob identifying a path a generator, not a hand, owns>",
    "..."
  ]
}
```

A flat array of globs — not objects. Each glob names a path whose content a generator rewrites
wholesale on every run, so a later regeneration replacing the bytes a task committed is an
expected event rather than evidence that the task's work was lost.

- Each member (string, required, non-empty) — a repo-root-relative glob. Matching is bash `case`
  glob matching, under which `*` CROSSES `/`, exactly as `coupled_generated_surfaces`'
  `trigger_glob` already matches; `books/*/cert.json` and `books/**/cert.json` are therefore
  equally broad.

**Reader and consumer.** Read inline by `scripts/task-landing-verify.sh`'s V4 check
(`landing_load_generator_owned` / `v4_generator_owned`), not by a shared library: this is its one
consumer, and `coupled-surface-lib.sh` was deliberately not extended (see the asymmetry below).
Should a second consumer appear, the recorded trigger is the same one `coupled_generated_surfaces`
followed — promote the reader out of its single consumer and into `scripts/lib/`.

**Fail-open-on-absence guarantee** (same shape as the two schemas above):

| Condition | Result |
|-----------|--------|
| No `.claude-extensions.json` file | nothing declared, zero effect |
| `jq` unavailable | nothing declared, zero effect |
| Key absent | nothing declared, zero effect |
| Key present, empty array | nothing declared, zero effect |
| Key present, not an array | nothing declared, zero effect |
| One member not a string, or an empty string | that one member is DROPPED; every other member still applies |

"Zero effect" here means the landing verification behaves exactly as it did before this key
existed: a diverged path is refused unless some other V4 disposition covers it. Every absence
condition resolves to "not declared", which forgives nothing.

**The declaration alone never forgives a divergence.** `v4_generator_owned` is a conjunct, never
a verdict: V4 forgives a declared path only when the path ALSO parses as JSON at both the task's
end commit and the branch tip with every structural leaf POINTER of the task's version still
present at the tip (`v4_structure_survived`). A truncated, emptied, or format-changed artifact
loses pointers and is refused however it is declared.

**The asymmetry against `coupled_generated_surfaces`, stated rather than left to be discovered.**
That key is read at PLAN-ACCEPTANCE time by an advisory check with no blocking behaviour. This one
is read at LANDING-VERIFICATION time by a check that can decide a verdict: a declaration here
participates in whether a completed task's landing passes or refuses. The two keys were kept
separate for exactly that reason — adding a verdict-deciding consumer to
`coupled_generated_surfaces` would contradict that key's own stated contract and would require
amending it, where a sibling key leaves the advisory contract intact at the cost of one index row
and this section. The near-duplicate schema is the accepted price.

**What a declaration here does and does not assert.** It asserts that a generator, not a hand,
owns the path. It does NOT assert that any particular regeneration is CORRECT. The landing
verification asks whether a task's work is REPRESENTED on the branch, not whether it is right; a
wrong regeneration is a regression, which is a different gate's question. Pointer presence is
correspondingly a weak assertion — a regeneration that preserved every pointer while changing
every value would be forgiven — and the declaration requirement is what bounds that weakness to
paths a repository has explicitly said a generator owns.

## The `verification_scope` Entry Schema

```json
{
  "verification_scope": {
    "tree_roots": ["<repo-root-relative dir>", "..."],
    "project_suite_roots": ["<repo-root-relative dir>", "..."],
    "resolver": {
      "command": "<a single shell command string>",
      "compose": "union"
    },
    "project_gates": [
      {
        "name": "<short identifier>",
        "command": "<a single shell command string>",
        "input_corpus": ["<repo-root-relative path prefix>", "..."],
        "accepts_paths": false
      },
      "..."
    ],
    "closing_gate": "<a single shell command string emitting ^FINDING -prefixed lines, or omitted>"
  }
}
```

One object, one key, read by `scripts/lib/verification-scope-lib.sh`
(`verification_scope_tree_roots` / `verification_scope_project_suite_roots` /
`verification_scope_resolver_command` / `verification_scope_resolver_compose` /
`verification_scope_closing_gate` / `verification_scope_project_gates`) and consumed by
`scripts/verify-touched.sh`, `scripts/lib/suite-resolver-lib.sh`, `scripts/validate-artifact.sh`,
`scripts/report-suite-coverage.sh`, `scripts/orchestrate-batch-gate.sh`,
`scripts/orchestrate-build-dispatch.sh`, and `scripts/slice-greenness.sh` (the second
`closing_gate` consumer — see that bullet's own note on the two consumers' deliberately
different absence behavior).

- `tree_roots` (array of strings, optional) — the repository tree(s) a touched-path scoped run
  covers (a consumer repository running a copied `.claude/` tree under several deploy roots, or
  with its own project tree alongside it). Default when absent, empty, or malformed: a single
  root, the repository root itself — today's one-tree behaviour.
- `project_suite_roots` (array of strings, optional) — directories holding a consumer
  repository's OWN suites outside the deploy tree (a non-shell test corpus, for example). Default
  when absent: empty — no project-owned suites declared. This field's own schema stays
  deliberately shape-agnostic — it names a directory, not a required layout — but one consumer,
  `validate-artifact.sh`'s advisory Tier-Justification corpus resolution, derives a sibling
  `lib/suite-selection-lib.sh` from each declared root's PARENT directory (i.e. it expects the
  declared root itself to be a `tests/` directory inside a `lib/` + `tests/` mirror, the same
  shape `scripts/lib/` and `scripts/tests/` already have in this repository). A declared root not
  laid out that way simply does not resolve for that one consumer and degrades to its own
  deployed/sibling fallback corpus with a named warning — never a hard failure, and never a
  constraint on this field's schema for its other consumers.
- `resolver.command` (string, optional) — a single shell command invoked by
  `suite-resolver-lib.sh` as the DECLARED backend (see that library's own header for the full
  invocation and output-shape contract). Default when absent: no declared backend; the default
  `suite_selection_select` basename-resolution backend runs alone.
- `resolver.compose` (string, optional, one of `"union"` or `"replace"`) — whether the declared
  backend's selection is unioned with the default backend's or fully replaces it. Default when
  absent or malformed: `"union"`.
- `closing_gate` (string, optional) — a single shell command Move 4's batch gate stage
  (`context/contracts/batch-gate-stage.md`) runs in place of `verify-deploy.sh --findings` for
  BOTH its Capture and Confirm snapshots. Default when absent, empty, or not a string: no
  declared closing gate; `verify-deploy.sh` applies, byte-for-byte today's behavior. The
  declared command MUST emit `^FINDING `-prefixed lines in the same shape
  `verify-deploy.sh --findings` does — that emission contract is what lets the existing
  Capture/Confirm/Attribute pipeline consume either source unmodified. See "Decisions Settled"
  below for the field's own resolution, including the one deliberate loud-failure exception to
  this surface's fail-open posture (a declared-but-unusable command never reads as a clean,
  empty result). **Second consumer, second absence behavior**: `scripts/slice-greenness.sh`'s
  own per-slice greenness check also reads this field, but deliberately does NOT fall back to
  `verify-deploy.sh` on absence the way Move 4's batch gate stage does — see the
  `closing_gate` bullet under "Decisions Settled" for why the two consumers' absence behavior is
  a decision, not an inconsistency.
- `project_gates` (array of objects, optional) — the consumer repository's OWN declared
  project-specific gates (a Lean build, a typst sync check, a module-invariant lint -- anything
  outside the deploy tree's own shell suites). Two consumers read this field directly:
  `scripts/verify-touched.sh` classifies a touched path falling under a declared entry's
  `input_corpus` as covered by that gate — ahead of its own OWED-NOT-PAID classification — and
  invokes the entry's `command` itself (once per matching gate, honoring `accepts_paths`); the
  composed `## Batch Gate Deferral` directive (`scripts/orchestrate-build-dispatch.sh`) ALSO names
  each well-formed entry as a third narrowing form in its own emitted prose, alongside
  `verify-touched.sh` and `verify-deploy.sh --only-gate`, for a reader following the directive by
  hand. Repository-specific gate names are never hardcoded into this agent system; a repository
  that wants one declares it here. Each entry:
  - `name` (non-empty string, required) — a short identifier the directive names in its emitted
    prose.
  - `command` (non-empty string, required) — a single shell command invoked from the repository
    root.
  - `input_corpus` (array of non-empty strings, required, non-empty) — repo-root-relative path
    prefixes this gate covers, the same field shape `scripts/gate-registry.data` already uses for
    its own rows. The directive uses this to tell a reader whether the entry reaches what a phase
    touched.
  - `accepts_paths` (boolean, optional, default `false`) — whether `command` takes explicit
    touched-path arguments appended. An entry with `accepts_paths: true` is named with the
    instruction to append the phase's own touched paths; one without is named with the
    instruction to run `command` DETACHED under a bounded `kill -0` wait
    (`context/patterns/bounded-build-waiter.md`), never as a bare foreground call a dispatch's
    own tool-call ceiling can abandon mid-run.
  A malformed entry (wrong type, missing or empty `name`/`command`/`input_corpus`, or a
  non-string/empty member inside `input_corpus`) is dropped; its well-formed siblings are still
  resolved. Default when the key is absent, not an array (including the legacy placeholder
  string this field once held), or an empty array: no third narrowing form at all -- the
  directive falls to its existing NO APPLICABLE NARROWING FORM clause (`verify-touched.sh`'s own
  OWED-NOT-PAID classification plus the once-per-batch close), never a dead form naming a command
  nobody declared. This absence, by itself, never blocks anything — but if the SAME
  `verify-touched.sh` invocation separately resolves zero real suites and zero
  `NO-SUITE-BY-CLASS` lints while at least one path is owed, that invocation refuses with a
  non-zero exit and a `FINDING`-prefixed verdict rather than printing a pass; see
  `verify-touched.sh`'s own `VERDICT STRINGS` header for the exact condition. Read by
  `verification_scope_project_gates`; see "Decisions Settled" below for the field's resolution.

**Why one key, not three.** `.claude-extensions.json`'s hand-authored-sibling-key surface already
hosts `derived_artifact_probes` and `coupled_generated_surfaces` above; a third concern
(verification topology) reuses the same surface rather than adding a fourth. `project_gates` and
`closing_gate` both resolve on `verification_scope` itself, for the two adjacent records' own
needs, rather than each adding its own sibling key — "not a second declaration surface" applies
across records, not only within one.

**Two entry points, both project-gate-aware, differing only on a path covered by nothing at
all.** `scripts/verify-touched.sh` and `scripts/verify-deploy.sh --gate8-touched` are parallel
mechanisms over the same general problem (turning a touched-path set into a narrowed
verification run), and both now classify a declared `project_gates` entry's covered path ahead
of their own respective fallbacks, via the shared `verification_scope_classify_by_project_gates`
helper: a touched path a declared gate's `input_corpus` covers is invoked through that gate and
never reaches either entry point's own uncovered-path handling. The two entry points still
differ, deliberately, on what happens to a path covered by NOTHING declared at all:
`verify-touched.sh` classifies it (`NO-SUITE-BY-CLASS` / `OWED-NOT-PAID`) ahead of a bounded
fallback battery, and refuses loudly rather than passing when that classification leaves zero
real coverage; `verify-deploy.sh --gate8-touched` falls through to its own `__FULL_SWEEP__`
sentinel instead, all-or-nothing across the whole unmapped remainder (one covered path alongside
one genuinely uncovered path still falls back to the full battery, since Gate 8's only signal is
the sentinel's presence in the aggregate resolver output, not a per-path breakdown). A report
describing an "unmapped path caused a full sweep" symptom despite a declared `project_gates`
entry is attributable to a path that entry's `input_corpus` does not actually cover, or — for
`verify-deploy.sh --gate8-touched` specifically — to a mixed remainder where a sibling path has
no covering gate at all.

**Fail-open-on-absence guarantee** (same shape as `derived_artifact_probes` and
`coupled_generated_surfaces` above):

| Condition | Result |
|-----------|--------|
| No `.claude-extensions.json` file | `tree_roots` = `["."]`, everything else empty/default |
| `jq` unavailable | same as above |
| Key absent | same as above |
| Key present, malformed (wrong type) | same as above, field-by-field |
| `resolver.command` absent | no declared backend; default backend only |
| `resolver.compose` absent or not `union`/`replace` | `"union"` |
| `closing_gate` absent, empty, or not a string | no declared closing gate; the caller's own default (`verify-deploy.sh`) applies |
| `project_gates` absent, not an array (including the legacy placeholder string), or an empty array | no third narrowing form; the directive's existing NO APPLICABLE NARROWING FORM clause applies. A direct `scripts/verify-touched.sh` invocation is unaffected by this absence on its own — it only refuses (see below) if the SAME invocation separately resolves zero real suites and zero `NO-SUITE-BY-CLASS` lints while at least one path is owed |
| A `project_gates` entry malformed (missing/empty `name`, `command`, or `input_corpus`; a non-string/empty `input_corpus` member) | that one entry is dropped; its well-formed siblings are still resolved |
| A declared, well-formed `project_gates` entry's `input_corpus` covers a touched path | `scripts/verify-touched.sh` invokes that entry's `command` directly (once per matching gate, honoring `accepts_paths`) and the path is classified `PROJECT-GATE` rather than OWED — real mechanical coverage, not only the directive's composed prose |
| A `scripts/verify-touched.sh` invocation resolves zero real covering suites, runs zero project gates, and still has at least one owed path | the invocation refuses with a non-zero exit and a `FINDING`-prefixed verdict rather than printing a pass; a repository declaring nothing still sees no behaviour change on any path that resolves to a real suite. A path classified `COVERED-BY-GATE` (see "Resolver vs. Class" below) never counts toward "at least one owed path" and never by itself buys an exemption for a genuinely owed sibling path in the same invocation -- a MIXED set still refuses on the owed path(s), naming the covered path(s) and their declared gate in the same FINDING so a nothing-ran pass can never be misread as a battery pass |

A repository that declares nothing — this repository included — is byte-for-byte unaffected on
any path that resolves: the reader returns exactly today's one-tree, no-project-roots,
default-backend-only behaviour, with no warning and no behaviour change. The one case where
behaviour differs for such a repository is the zero-coverage refusal row above, which fires on
the ABSENCE of real coverage for a given invocation, never on the mere absence of a
`project_gates` declaration.

## Decisions Settled

Records what each of `verification_scope`'s two reserved fields decided once a consuming record
actually needed it, rather than leaving the reservation's own eventual resolution undocumented.

- **`closing_gate`**: resolved. The orchestration-close policy record (Move 4's batch gate
  stage, `context/contracts/batch-gate-stage.md`) is this field's consumer. A declared
  `closing_gate` command is what Move 4's shared gate run invokes for BOTH the Capture and the
  Confirm snapshots, in place of `verify-deploy.sh --findings`, when the resolved project root
  declares one; absent, behavior is byte-for-byte identical to today's `verify-deploy.sh`-only
  path. The command's own output must emit `^FINDING `-prefixed lines in the same shape
  `verify-deploy.sh --findings` does — that is what lets the existing Capture/Confirm/Attribute
  pipeline consume it unmodified. See `scripts/lib/verification-scope-lib.sh`'s
  `verification_scope_closing_gate` function and `scripts/orchestrate-batch-gate.sh`'s own
  consumption for the implementation; `context/contracts/batch-gate-stage.md`'s Evidence Base
  section for the contract note. The one deliberate loud-failure exception to this surface's
  fail-open posture: a declared `closing_gate` command that exits nonzero or produces no
  parseable `FINDING ` line is attributed a synthetic `[CLOSING-GATE-UNUSABLE]` finding by
  `orchestrate-batch-gate.sh`'s `_bg_closing_gate_snapshot`, rather than read as a clean, empty
  result — silently treating an unusable command as "nothing found" would be worse than a loud,
  attributed failure a human can act on.

  **A second, later consumer with the OPPOSITE absence behavior, by design.**
  `scripts/slice-greenness.sh`'s per-slice greenness facility
  (`context/contracts/slice-greenness-check.md`) also reads `closing_gate`
  (`verification_scope_closing_gate`), via its own `deploy_baseline_command_snapshot` primitive
  in `scripts/lib/deploy-baseline-lib.sh` rather than `orchestrate-batch-gate.sh`'s private
  `_bg_closing_gate_snapshot` (the two are a deliberate independent-copy pair; see that
  library's own header). On absence this consumer does **NOT** default to `verify-deploy.sh` —
  it prints an explicit, named, reserved-exit-code skipped report instead. The two consumers'
  defaults diverge because they verify different things: Move 4's batch gate stage verifies
  THIS AGENT SYSTEM'S OWN deploy tree, which is always present, so defaulting to
  `verify-deploy.sh` on absence is still a meaningful check; `slice-greenness.sh` verifies A
  CONSUMING REPOSITORY'S OWN project code, which `verify-deploy.sh` says nothing about —
  defaulting to it there would be a false green, reading as "this slice is clean" when in fact
  no check ran at all. Same field, same reader function, two correct and opposite defaults,
  because the two callers' own absence-fallback semantics differ, not because either one is
  wrong.
- **`project_gates`**: resolved, following the `closing_gate` precedent on the same object. The
  project-sources narrowing record (this one) names two direct consumers of this field:
  `scripts/verify-touched.sh` itself resolves `verification_scope_project_gates` as a
  classification-and-invocation stage ahead of its own OWED-NOT-PAID fallback, so a declaring
  repository gets real mechanical coverage under a plain `verify-touched.sh` invocation, not only
  when a dispatch reads the composed directive's prose by hand; the composed `## Batch Gate
  Deferral` directive (`scripts/orchestrate-build-dispatch.sh`) separately resolves the same field
  and names each well-formed entry as a third narrowing form in its own emitted prose, alongside
  `verify-touched.sh` and `verify-deploy.sh --only-gate`, when the entry's `input_corpus` reaches
  a phase's touched files. Declining-to-supersede was considered and rejected: a bare "cannot
  express a narrowing for this criterion" statement would add words without adding a check, since
  `verify-touched.sh`'s own OWED-NOT-PAID classification plus the once-per-batch close already
  give an unreachable path a durable, never-forgiven debt record. Hardcoding a set of well-known
  project-check names (always try `lake build`, always try a typst checker) directly into the
  composer was also considered and rejected, because it reintroduces the
  repository-specific-names-in-core problem this record exists to avoid. Unlike `closing_gate`,
  this field carries no declared-but-unusable-command failure mode of its own (an entry's
  `command` is only ever invoked when its `input_corpus` actually matches, never invoked
  speculatively just to probe conformance). A SEPARATE, narrower loud-failure path exists at the
  `verify-touched.sh` level regardless of whether any `project_gates` entry is declared at all: a
  direct invocation that resolves zero real covering suites, runs zero project gates, and still
  has at least one owed path refuses with a non-zero exit and a `FINDING`-prefixed verdict rather
  than printing a pass. This refusal is orthogonal to — and does not replace — the
  once-per-batch close, which remains never-forgiven either way: an undeclared or unmatched
  `project_gates` entry still falls to the OWED-NOT-PAID-plus-once-per-batch-close path for the
  composed directive's own purposes; the refusal is what a DIRECT, non-composed invocation
  additionally surfaces. See `scripts/lib/verification-scope-lib.sh`'s
  `verification_scope_project_gates` function for the reader,
  `scripts/verify-touched.sh`'s own `VERDICT STRINGS` header for the refusal's exact condition,
  and `context/contracts/batch-gate-stage.md`'s "Narrowing-invocation paths are resolved, not
  hardcoded" section for the directive's own consumption.

### Resolver vs. Class: The Decision Rule

A repository-specific project check (a Lean build, a typst sync check) can be wired to
`verify-touched.sh` in either of two ways, and the two are NOT interchangeable defaults -- the
rule research had to re-derive (first against the Lean-path OWED gap, see
`scripts/tests/suite-selection-noclass.data`'s `*.lean` row) is:

- **A `project_gates` resolver entry is right only when the gate is NOT already mandatorily run
  elsewhere in the same phase close.** Declaring a `project_gates` entry means `verify-touched.sh`
  itself invokes the gate's `command` the moment a touched path falls under its `input_corpus` --
  a REAL, per-invocation cost (e.g. a Lake build takes real minutes). That cost is justified only
  when nothing else in the phase close already guarantees the gate ran over the touched paths.
- **Otherwise, the zero-cost `COVERED-BY-GATE` class
  (`scripts/lib/unmapped-fallback-lib.sh` disposition (d), declared via a
  `scripts/tests/suite-selection-noclass.data` row whose `lints` field is the reserved
  `UNMAPPED_FALLBACK_COVERED_BY_GATE_SENTINEL` sentinel) is right.** It classifies the path as
  covered -- never owed, never re-run here -- on the assertion that the real gate already runs,
  unconditionally, elsewhere in the same phase close. The Lean case is the worked example: a
  Lean-touching implementation phase cannot close without a whole-library `lake build` already
  having run (`lean-implementation-agent.md`'s Final Verification Stage makes this mandatory at
  every Lean phase-end and again before an `implemented` return), so a SECOND, `verify-touched.sh`
  -invoked `lake build` would be pure redundant cost with no additional coverage. A resolver entry
  would add exactly that redundant cost every time; the class records the existing guarantee at
  zero added cost instead.

The test for which one applies is empirical, not aesthetic: does the consumer repository's own
phase-closing discipline ALREADY run this gate over a superset of the touched paths, independent
of whether `verify-touched.sh` is ever invoked? If yes, declare the class. If the answer is "no"
or "not provably" -- a gate that is merely recommended, or run only on some paths, or run only
sometimes -- declare the resolver instead, so `verify-touched.sh` itself becomes the thing that
guarantees it ran.

## The `integration_branch` Declaration

```json
{
  "integration_branch": "<branch name>"
}
```

A top-level string key naming the branch this repository treats as its long-lived integration
branch. The key name and shape are fixed by ruling R4 of the decision record
`branch-topology-and-landing-strategy.md`. **Live**: it is read at orchestration admission by
`scripts/lib/batch-admission-lib.sh`, called from `scripts/orchestrate-cycle-plan.sh` before any
dispatch is composed and before any mutation.

**Declaring the key is what arms admission.** With a non-empty string declared, an
`/orchestrate` invocation is refused through the cycle plan's `stop` object in one case, and
warned (never refused) in a second:

| Stop reason / warning | Fires when | Tested |
|------------------------|------------|--------|
| `off_integration_branch` (refusal) | the primary working tree's checked-out branch (`git symbolic-ref -q --short HEAD`) is not the declared branch, or `HEAD` is detached | every cycle |
| dirty-tree warning (non-blocking) | a tracked path outside the state territory differs from `HEAD` | computed once, on the first cycle of an invocation only |

A dirty tree outside the state territory never refuses an invocation. `batch_admission_evaluate`
admits and sets a structured warning object (`BATCH_ADMISSION_DIRTY_WARNING`), computed once on
the first cycle and persisted in that invocation's one batch record under the record's additive
`dirty_tree_warning` field. Every later cycle of the SAME invocation replays that recorded
warning verbatim -- never re-reading the working tree for this purpose -- and the replay is
labeled as a first-cycle snapshot (`replayed: true`, carrying the original `computed_at`), never
presented as a fresh read. `scripts/orchestrate-cycle-plan.sh` threads the warning, unchanged,
into the `## Dirty Tree Warning` section of EVERY dispatch file composed for that invocation
(first cycle and later cycles alike), via `orchestrate-build-dispatch.sh`'s `--dirty-warning`
flag. The warning names every offending path; see `batch_admission_dirty_warning_render`'s own
doc block in `batch-admission-lib.sh` for the full per-path cause-guess shape (layer 1-3) and the
do-not-stage instruction's exact wording. "First cycle" means no batch record exists yet for the
session (see `context/standards/orchestrator-runtime-files.md`'s Class Table row for
`specs/.orchestration/batch/{session_id}.json`).

**Only tracked changes are tested.** The dirty test is `git diff --name-only HEAD` with the
state territory excluded by pathspec: modified, deleted, renamed and staged-new tracked paths
count; an untracked file never refuses an invocation.

**State territory** is exactly this repository-root-relative set, fixed in
`batch-admission-lib.sh` and pinned against this document by that library's suite:

- `specs/` (the whole directory)
- `.claude-extensions.json`
- `.memory/` (the whole directory)

A blanket clean-tree test is refused as a design: these three locations are dirtied by ordinary
operation (task state, deploy state and memory-retrieval counters change with no task editing
them), so a repository that tracks them would have every invocation refused.

**Fail-open-on-absence guarantee** (same shape as the schemas above):

| Condition | Result |
|-----------|--------|
| No `.claude-extensions.json` file | undeclared: one advisory, no refusal |
| `jq` unavailable | same as above |
| Key absent | same as above |
| Key present, empty string or not a string | same as above |
| Project root is not a `git` work tree | the branch test, the dirty test and the batch-record write are all skipped silently |

Undeclared, admission prints one named advisory on standard error, on the first cycle only,
naming the key, this declarations file and the checked-out branch it falls back to. The
`off_integration_branch` refusal is not armed, and the dirty-tree warning is not computed
either -- an undeclaring repository gets no refusal and no warning, matching its fail-open
default for the branch test. The checked-out branch is recorded in the batch record with
`integration_branch_declared: false`.

**Second reader: `/slice`'s admission check.** `commands/slice.md`'s STEP 1 reads this same
declaration, at the head of the step, before any target is resolved or proposal shown. It
compares the checked-out branch against `batch_admission_integration_branch`'s resolved value
and refuses, naming both branches, on a mismatch; an undeclared key stays fail-open with one
advisory, matching the guarantee above. This is a second, independent reader of the same value,
not a second declaration surface — the key, its shape and its orchestration-admission reader
stay exactly as documented above.

**Every consumer of the whole-invocation admission predicate, and the presentation-only
wrapper.** `batch_admission_evaluate` is the predicate; it has exactly one production call
site that drives a LIVE invocation, `scripts/orchestrate-cycle-plan.sh`'s
`cycle_plan_admission()`, called once per cycle before any dispatch is composed. A second,
session-free, early-refusal check in `commands/orchestrate.md`'s STAGE 0 calls
`batch_admission_worktree_isolation`/`batch_admission_integration_branch` directly (not the
predicate itself) ahead of session mint, so a doomed invocation on the wrong branch or an
unimplemented isolation mode costs one line rather than a full session-mint-through-queue-
register pass; both call sites build their refusal text through the same `_bal_refusal_message`
helper, so the wording never drifts between them. Three batch-PRESENTING surfaces --
`scripts/orchestrate-predispatch-review.sh`, `scripts/orchestrate-suggest-next-batch.sh`, and
`scripts/lint/lint-roadmap-batch-proposals.sh` -- never call `batch_admission_evaluate`
directly; each calls `batch_admission_present_verdict`, a presentation-only wrapper that
hardcodes `dry_run="true"` internally (the wrapper takes no `dry_run` parameter at all, so no
call site can get it wrong) and prints the up-front refusal banner or the dirty-tree warning
render to its caller's own report channel, writing or pre-empting no batch record. This is how
every surface that presents a batch as runnable agrees with the live cycle's own verdict,
without a second copy of the predicate.

**Distinct from `orchestrate-batch-admit.sh`'s own `dirty_scope_advisory`.** That advisory is a
narrower, PER-CANDIDATE check: it intersects one batch candidate's own declared `file_scope`
with the dirty working tree, flagging only a candidate whose own scope overlaps the dirt --
rendered as Class J by `orchestrate-predispatch-review.sh`. The whole-invocation dirty-tree
warning documented above is unconditional: it names every dirty path outside the state
territory regardless of any candidate's `file_scope`. The two coexist deliberately and are never
merged: Class J keeps its own narrower meaning exactly as it is.

## The Milestone Maturity Predicate Family

Three maturity-shaped predicates range over the same `roadmap_milestones[].id` values, each
answering a different question for a different consumer. This section is an index: it names all
three side by side in one table, gives the one predicate that otherwise lacks a dedicated
writeup (predicate 2 below) its own paragraph, and lists the substitutions between them that are
forbidden. The per-pair reasoning for predicates 1 and 3 already lives in the two sections that
follow this one (`## The Maturity Predicate`, `## The Goal Review-Readiness Predicate`) and is
not restated here.

**Comparison table**

| Predicate | Rule | Home | Consumer(s) | Why it is not one of the others |
|-----------|------|------|-------------|----------------------------------|
| 1. Milestone "ready to cut" | Dispatched (`progress.status` not `planned`) AND every declared member done AND no declared member `partial`/`blocked`. `closed` is deliberately never required. | `milestone_maturity_evaluate` in `scripts/lib/milestone-maturity-lib.sh` | `commands/slice.md` STEP 1 (candidate resolution) and STEP 4 (per-milestone drafting) | It is a single-milestone predicate with no aggregation semantics over a `milestone_ids` set, so it cannot answer either goal-grain question below — wrong arity, not wrong wording. |
| 2. Rendered goal maturity | `$n > 0 and $c == $n`, where `$n` is the count of a goal's *declared* `milestone_ids` and `$c` is the count of those ids that both resolve to a `roadmap_milestones` entry AND carry `progress.status == "closed"`. A dangling (unresolvable) id counts in `$n`, never in `$c`. `$n == 0` omits the Maturity bullet entirely. | `goal_render`'s `$mature` binding inside `MS_RENDER_JQ`, in `scripts/roadmap-integration.sh` | `specs/ROADMAP.md` (rendered goal dashboard) | It is `closed`-based, computed fresh on every render and never stored; the review-readiness predicate below is deliberately NOT `closed`-based, for the reason its own row gives. |
| 3. Goal review-readiness | Every member milestone is REVIEW-READY: `(.status == "closed") or (.b >= 1 and .b_done == .b)`, i.e. closed, or declaring at least one batch with every batch done by the shared done-ness rule. | `GOAL_DERIVE_JQ` and its goal-loop guard, in `scripts/milestone-review-handoff.sh` | The goal review handoff (`specs/goals/<gid>-review-handoff.md`); `/slice`'s goal-cut readiness test (`goal_maturity_evaluate` in `scripts/lib/milestone-maturity-lib.sh`), which restates this SAME rule on `milestone_maturity_done_open` rather than deriving a fourth, independent one | Its `closed` disjunct alone would be vacuous for the handoff's own purpose: the roadmap closing convention empties a closed milestone's `batches`, so a closed-based test supplies no member to list, and the per-task landing-proof listing is the whole substance of this handoff. The non-`closed` disjunct is what lets an open-but-fully-done goal become review-ready at all. |

**Predicate 2's own writeup.** Rendered goal maturity has no dedicated section elsewhere on any
surface; the paragraph above is it. It is computed inside `roadmap-integration.sh`'s
`goal_render` from the already-bound `$ms` array — no second jq invocation, no new library file
— and `roadmap-agent.md` states explicitly that goal maturity is never stored: every reader sees
it freshly derived at render time. `$n` counts the goal's *declared* `milestone_ids`, not the
count that successfully resolves (`$rn` in the jq program), so a dangling id drags `$mature`
toward false rather than being silently dropped from the denominator — a goal naming a
now-missing milestone id can never render mature on that id's account.

**The re-measured divergence this family's predicate 3 rests on.** Predicate 3's `closed`
disjunct and its non-`closed` disjunct are each load-bearing for a reason stated in `## The Goal
Review-Readiness Predicate` below, and that reasoning rests on a measured fact: every closed
milestone in this repository's own `specs/state.json` declares zero batches. Re-measured at this
section's own authoring time with
`jq -c '[.roadmap_milestones[] | select(.progress.status=="closed") | {id, b: ((.batches // [])|length)}]' specs/state.json`,
the result was `M8`, `M16`, `M6`, `M5`, `M10`, `M11`, `M15`, `M9` — eight closed milestones, all
at `b: 0`. The divergence's grounds hold as measured, not merely as asserted.

**Forbidden Substitutions**

- **Never gate the goal review handoff on the `closed`-only rendered-maturity test (predicate
  2).** It is vacuous for a goal whose members are open-but-fully-done — the exact case the
  handoff exists to catch — and a closed member supplies no batches for the handoff to
  enumerate. Using predicate 2 here would make the handoff fire only for goals it has nothing
  left to say about.
- **Never compute the roadmap's rendered maturity from goal review-readiness (predicate 3).** It
  would render a goal mature while no member has actually closed, conflating "declared work is
  done" with "the process around it is complete" — two different claims this family keeps apart
  on purpose.
- **Never substitute `milestone_maturity_evaluate` (predicate 1) for either goal-grain
  predicate.** It has no aggregation semantics over a `milestone_ids` set at all — this is wrong
  arity, not wrong wording, and no amount of wrapping it in a loop recovers the vacuity guards
  the goal-grain predicates carry.
- **Never "fix" the ready-to-cut predicate (predicate 1) by requiring `closed`.** It would be
  false for exactly the milestones a cut targets — a milestone closes only after the merge a cut
  precedes — and the member clause would go vacuously true once closing emptied the batches,
  defeating the predicate's own vacuity guard.
- **Never add a `milestone-maturity-lib.sh` call to the renderer's maturity derivation.** The
  renderer already derives maturity from the already-bound `$ms` in one pass; a second
  derivation would be a second, divergence-prone source of truth for a value the renderer
  already computes correctly without it.

**The goal-level `file_scope` union: merge, never order.** A goal-grain `/slice` candidate spans
several member milestones, each already carrying its own milestone-grain `file_scope` union
(`milestone_maturity_member_file_scope`, a plain set union over that milestone's declared
members' tasks). At goal grain those per-member sets can themselves overlap: two member
milestones can each declare a task touching the same path. The overlap case is resolved by a
forcing argument, not a preference. `ss_check_assignment_and_globs`
(`scripts/slice-series.sh:381`) refuses `path_in_two_slices` (exit 24) the instant one
difference path matches more than one declared slice's `paths`, and that exclusivity test is
independent of any `depends_on` edge between the slices. An ordered pair of slices that each
declare the same path is refused exactly as readily as an unordered pair — `depends_on` orders
*when* a slice lands, never *which* slice a path belongs to. Ordering therefore cannot resolve a
shared path under the existing invariant, and **merging is the only semantics compatible with
it**: two member milestones whose declared `file_scope` sets share a path are merged into ONE
slice, a plain set union that dedupes the shared path by construction; members whose sets are
disjoint stay separate, ordered slices. Member order within and across groups follows the goal's
own declared `milestone_ids` array order — the same order `GOAL_DERIVE_JQ` already uses to walk
a goal's members — since it is the only ordering signal available at goal grain. A closed member
needs no special-casing here: the roadmap closing convention already empties a closed
milestone's `batches`, so `milestone_maturity_member_file_scope` already degrades to empty for
one by construction, and an empty set can never trigger the overlap case.

**The milestone-grain overlap: one owner, by specificity then order.** At milestone grain the
unit of review is the milestone itself, so merging is not available: on a mature branch every
ready milestone's union commonly overlaps some other's, and merging by overlap collapses the
whole cut into one slice. The same exclusivity invariant still holds — a path can be in only one
slice — so the path is given exactly ONE owner for this cut and lands whole in that owner's
slice. The owner is the milestone whose members declare that exact path, ahead of a milestone
that reaches it only through a directory or pattern entry; among equally specific claimants it is
the earlier milestone in `roadmap_milestones` array order, which is the declared series order. A
milestone that is not ready takes nothing from an included one: a path both declare lands with
the included milestone. The rule is applied by `slice-series.sh narrow`, never by hand, and its
report names every path two slices declared together with its owner, so the choice is disclosed
before anything is approved. Bare series order was rejected as the whole rule because it lets
one milestone's coarse directory entry outrank another milestone's exact declaration of a file
inside it. Holding a path back until a not-ready claimant matures was rejected because it
withholds work a ready milestone declares for as long as an unrelated milestone stays open; the
report names each such path instead. The two grains differ only in what they do with an overlap
— goal grain merges,
milestone grain assigns one owner — and **neither removes a declaration**: every claimant's
`file_scope` stays exactly as recorded.

**A task's `file_scope` is target-independent; a slice's `paths` is target-relative.** These two
are related by a derivation, never by equality, and conflating them is the mechanism behind a
whole recurring failure class. `file_scope` records which paths a task touched. It is a
permanent property of the work, true against every ref the repository will ever carry, and
nothing about cutting a review slice makes any entry in it wrong. A slice's `paths`, by
contrast, declares which paths THIS cut carries — a function of one `(target, work_ref)` pair
and of nothing else. The same milestone cut against two targets legitimately yields two
different `paths` arrays from one unchanged `file_scope` union, because a target that already
contains some of that milestone's work simply does not differ on those paths.

It follows that `milestone_maturity_member_file_scope` (and its goal-grain caller
`goal_maturity_member_groups`) returns a drafting **input**, never the answer. The narrowing
step is `slice-series.sh narrow`: it takes a skeleton whose slices carry those unions un-narrowed
and emits the candidate, matching every entry against the live `target`->`work_ref` difference
with the same matcher `check` uses. It is a subcommand rather than prose because the step runs
over several hundred paths, and two readings of one prose rule — exact-string intersection
against glob matching — produce two different candidates from the same unions. An un-narrowed
union produces `25 glob_empty` on declarations that are entirely accurate, and the refusal names
only the first zero-hit entry it finds, so hand-dropping that one entry simply surfaces the next
— the whole set must be narrowed at its source.

The corollary is the repair direction, which is the part that gets reached for backwards: a
`glob_empty` or `path_in_two_slices` refusal is **always** fixed at the candidate level, by
narrowing `paths`, and **never** by editing the implicated task's `file_scope`. One slice state
is outside the `glob_empty` half of that direction entirely: a slice the durable series document
records as `merged` has already landed its content, so its globs matching zero paths of the
difference is the accurate reading of an accurate declaration with nothing left to narrow — it is
exempt from `25 glob_empty` and disclosed as a `merged_slice_glob_exempt=` line, and narrowing
its `paths` would be a repair to a declaration that is not wrong. Deleting a
zero-hit or shared entry from `file_scope` would destroy an accurate record of what that task
touched in order to satisfy one cut, and would then break the next cut against a different
target, where that same entry is live.
Placement follows the two enumerations `check` runs. A declared path whose difference status is
`D` stays in the slice's `paths`: a deletion is part of the `--name-only` enumeration
`ss_check_assignment_and_globs` partitions, so it must be owned like any other path, and placed
in `old_path_claims` instead it is owned by nothing (exit 23). A rename's OLD half belongs in the
`old_path_claims` of the slice owning the NEW half: the old name is absent from that
enumeration, so `paths` cannot hold it (exit 25), while `ss_check_no_unclaimed_deletions`
(exit 36) honors the claim. A member task's declaration of either half is enough — `narrow`
carries the other. An entry matching nothing in this cut's difference is dropped from the cut,
not from the declaration. Re-truing is per cut and ongoing, not a one-time
correction: a milestone whose members are long since archived keeps paying this cost on every new
target, and that cost is a property of the declarations being durable, not a defect in them.

## The Maturity Predicate

`/slice`'s admission check reads a second, separate signal before it reads `integration_branch`
at all: whether the candidate milestone it would cut is "ready to cut" — every declared member
done, none `partial` or `blocked`, and dispatched rather than merely planned. This is computed
entirely from `specs/state.json` (plus the sibling archive), never from `git` and never from a
heuristic.

**Library home and single caller.** `scripts/lib/milestone-maturity-lib.sh` holds the whole
predicate: the member done-ness rule shared with the roadmap renderer
(`milestone_maturity_done_open`), the candidate resolver (`milestone_maturity_candidate` — the
first `roadmap_milestones` entry in array order whose `progress.status` is not `closed`; no
ranking, no scoring), and the predicate itself (`milestone_maturity_evaluate`). `commands/slice.md`'s
STEP 1 is its only caller today.

**The closed five-value clause enum**, each reached only when the one before it did not decide:

| Clause | Meaning |
|--------|---------|
| `milestone_not_found` | the candidate id names no `roadmap_milestones` entry |
| `no_declared_members` | the union of the milestone's `batches[].task_ids` is empty |
| `member_partial_or_blocked` | a declared member's `active_projects` status is `partial` or `blocked` |
| `member_not_done` | a declared member is not done by the shared done-ness rule |
| `milestone_not_dispatched` | `progress.status` is `planned` |

`milestone_not_dispatched` is checked LAST, not first: a `planned` milestone whose only problem
is an unfinished member refuses naming that member, not the weaker "not dispatched" fact. The
predicate returns a verdict (`ready`/`refuse`) plus, on refusal, the one clause and a one-line
operator-facing message naming the specific member or status that decided it — nothing else. No
score, no readiness percentage, and nothing is ever written back to `specs/state.json`.

**What "ready" means here (D1's ruling), and what it deliberately does not mean.** "Ready to
cut" is read as "dispatched, with all declared work done" — never as "the milestone has
closed". A milestone is cut into a slice *before* it closes; the closing convention
(`agents/roadmap-agent.md`'s "Completed members stay while a milestone is open" bullet) drops a
closed milestone's completed members' batches once it closes, which would make the member clause
vacuously true for whatever remained if `closed` were required here instead. The predicate
verifies that the declared work is done; it never verifies that the free-prose `gate` field is
semantically satisfied, and nothing in this predicate checks that prose against anything. The
distance that leaves is what the gate-evidence check below measures, from a separate signal the
entry's own author writes. The two read as one story: this predicate answers "is the declared
work done", the check below answers "is the gate met", and neither answers the other's question.

## The Gate-Evidence Check

Derived done-ness counts batches. A `gate` states in prose what closing the entry actually
requires. These can disagree, and the disagreement has a direction that matters: a milestone
whose every batch is terminal can still carry a gate naming a condition no member established —
the batches were dispatched and completed, but nothing established the thing the gate asks for.
Without a check, a `review.state: none -> prepared` transition can fire, and a slice be invited,
on a count alone.

**The evidence model: authored, executable, co-located.** A roadmap entry — a
`roadmapMilestoneEntry` or a `roadmapGoalEntry` — may carry an optional `gate_evidence[]` array
of `{clause, check_command}` objects beside the `gate` it evidences. `clause` names which part of
the gate the probe evidences; `check_command` is a single build-free shell command run at repo
root under a bounded timeout, where exit 0 means the clause holds. `scripts/lib/gate-evidence-lib.sh`
holds the whole model; `scripts/check-gate-evidence.sh` is its CLI.

Four grounds, in the order of weight they actually carry:

1. **It survives the entry closing.** This is the decisive ground. The closing convention drops
   a closed milestone's completed members' batches, so a closed milestone commonly declares zero
   members. Evidence living on the same object as the gate is unaffected by that; any signal
   derived from members goes undecidable exactly when the entry becomes most complete.
2. **It is the only model that can produce `met` at all.** A gate's predicates are semantic
   assertions about behaviour. Nothing derivable from member state asserts them, so a
   member-derived model can only ever report inability.
3. **Authorship sits where the judgment sits.** Deciding which command settles a clause is the
   same judgment as deciding the clause, so it belongs to the gate's own author, in the same
   authoring pass.
4. **The execution contract already exists.** The bounded-probe posture is
   `scripts/lib/derived-artifact-probe-lib.sh`'s, reused in shape: bounded `timeout`, cwd at repo
   root, output discarded, exit code captured, `124` reported as a named timeout, a malformed
   entry dropped with one named warning. The mechanism is shared; the declaration point is not.

**The three verdicts.** `met` iff `gate_evidence` is non-empty and every probe exited 0; `unmet`
iff non-empty and at least one probe exited non-zero or timed out; `cannot-determine` otherwise,
always carrying one of three named reasons — `no_gate`, `no_authored_evidence`, or
`malformed_evidence`.

**A `cannot-determine` is never a pass, structurally.** One function produces the verdict string,
it has no fallthrough path from an undecided state to `met`, and an unrecognised internal state
resolves to `cannot-determine` with a reason. A timeout takes the same direction: a probe that did
not demonstrably succeed is reported as a failure naming its exit code, never as success. A gate
whose prose names no checkable condition is left unevidenced by its author and reports
`cannot-determine` saying why — the honest outcome, and the one to prefer over a vacuous
always-passing command that would manufacture a false `met`.

### Alternatives Considered

Each of these is a real signal with a real merit. They are set out on their own terms, because the
grounds for choosing between them are the useful part of this record.

| Alternative | Its genuine merit | Why the chosen model is used instead |
|---|---|---|
| A member task's landing proof (attributed commit count and end commit) | Precise, mechanically derived, already written by `scripts/task-landing-verify.sh`, and the right input for the question it already answers: did this member's work actually land | Vacuous for a closed milestone, which declares no members; transient for an open one, since the proof describes a member's landing rather than the gate's condition |
| A member task's summary-artifact existence | Free to compute and durable on disk | Semantically weaker than the batch count already known insufficient — a summary exists because a task finished, which is the same fact the count reports. A reasonable reporting adjunct, not a verdict input |
| A declared `derived_artifact_probes` `check_command` | A built, tested, bounded execution mechanism with a settled fail-open posture | Its entries live in `.claude-extensions.json` with no per-roadmap-entry addressing, so it cannot say which gate a probe evidences. Its *mechanism* is adopted wholesale rather than discarded; only its declaration point is declined |
| A named test suite's pass | Unambiguous and cheap to state | A strict special case of the chosen model: `check_command` can be exactly a suite invocation. It is preserved inside the model rather than lost to it |
| Parsing the `gate` prose into checkable conditions | Needs no authoring act at all, so it would work on the existing corpus immediately | The predicates are semantic assertions about behaviour, not patterns. It yields the same output at greater cost with a real risk of a confident wrong answer, which is the one failure this check must not have |

### Coverage Is Disclosed, Never Asserted

Each verdict line prints the gate's clause-segment count beside the probe count, so evidence
thinner than the gate it claims to cover is visible. That comparison is never promoted to a
threshold. Both candidate thresholds — a probe-per-segment floor, and a fractional-coverage floor
— were measured against the live corpus of authored gates and behave unevenly across it: one
probe can legitimately settle several segments, while an elaborate gate decomposes into segments
no author would evidence separately. A threshold would manufacture findings on well-evidenced
entries and miss thin evidence on terse ones. Disclosure reports the same information without
asserting a conclusion the measurement does not support.

### Verdicts Are Not Rendered Into the Roadmap

`specs/ROADMAP.md` is generated offline and deterministically from stored state, which is why
`review` is a stored field rather than a fetched one. Rendering a gate verdict would require
executing probes at render time, breaking both properties: the same state would render
differently depending on what the probes found, and the renderer would stop being offline. The
verdicts are a check surface, read when asked for.

### Gate Strength: Advisory Only

The check affects no exit code and no status. `check-gate-evidence.sh` exits 0 on any successful
run regardless of findings, reserving a non-zero exit strictly for its own failure to run; the
conclusion-stage caller captures its output, prints it to stderr, and acts on nothing.

The placement is what makes this structural rather than a promise: the advisory block in
`scripts/orchestrate-conclusion-roadmap.sh` sits **after** the `milestone-review-handoff.sh`
block, which is what writes any `review.state` transition and prepares any handoff file. By the
time a verdict is reported, the decision it might otherwise have influenced is already made and
committed, so it cannot gate that transition even in principle.

The reason it starts advisory is stated because it is load-bearing: a false "gate unmet" verdict
on a genuinely closed milestone would block the slice path that works today, which is a worse
failure than the one this check exists to surface. There is also deliberately **no**
`validate-state.sh` wiring — that script's `--strict` mode promotes a WARN into its exit-blocking
finding total, which would make this surface exit-blocking in exactly the mode most likely to run
in CI.

**Promotion criterion.** Whether this ever becomes blocking is a later, separate decision this
record does not pre-empt. What would have to hold first: a corpus with enough authored
`gate_evidence` that a `met` verdict is the common case rather than the rare one, and no observed
instance of a `met`-eligible entry reporting `unmet` or `cannot-determine` for a reason traceable
to the checker rather than to the declaration.

## The Goal Review-Readiness Predicate

A third predicate sits beside the two above, at goal grain. `scripts/milestone-review-handoff.sh`
prepares a review invitation for a goal in `primary_goals` when every member milestone named by
its `milestone_ids` is REVIEW-READY, where a milestone is review-ready when its
`progress.status` is `closed` OR it declares at least one batch and every batch is done by the
shared done-ness rule.

**This is not the goal maturity the roadmap renders, and it must never be called maturity.** The
renderer derives goal maturity from the member milestones' own `progress.status == "closed"`, and
`roadmap-agent.md` states that maturity is never stored. The predicate here is a separate,
separately named signal, and the divergence is a decision with grounds, not a defect awaiting
unification:

- The roadmap closing convention drops a closed milestone's completed members' batches. Every
  closed milestone in this repository's own state consequently declares zero batches. A handoff
  keyed to a closed-based predicate would therefore have no task to list at all — the same
  vacuity argument the milestone-grain maturity predicate above already makes for its own
  deliberate choice of "dispatched, with all declared work done" over "has closed".
- The `closed` disjunct in the member test is load-bearing for the mirror-image reason: without
  it, a goal with any already-closed member could never become review-ready, because closing
  emptied that member's batches and the "at least one batch" test then fails forever.

So the two predicates answer different questions over the same ids, and both answers are
correct for their own question. Unifying them would break one of them.

**Coexist, never replace.** A goal's handoff and each member milestone's own handoff are both
kept: each is the reviewable record of its own grain, and the goal handoff cites each member's
own file by path in its `## Already Prepared` section for work it cannot itself list.

**One printed invitation per pass** is the rule that keeps one body of work from drawing several
invitations. It is a rule about PRINTING and about nothing else: a milestone prepared in the same
pass as a goal that names it keeps its drafted file, its own review-state write and its own
`PREPARED:` stdout line, and loses only its printed invitation line, which is replaced by a
pointer to the goal handoff carrying it. The milestone banners are buffered and flushed after the
goal loop precisely so the suppression decision rests on what actually happened: a goal can still
prepare nothing after its state-derived guards pass, when its integration branch does not
resolve, which no pre-pass predicate over state alone can see.

The rule is PER PASS and claims nothing more. An invitation printed by an earlier invocation
cannot be un-printed. The goal handoff's `## Already Prepared` section is the mitigation, and it
states its own worst case by name: a member that is closed with review state `none` and no
handoff file on disk is neither listable (closing emptied its batches) nor citable, and that gap
is printed as a named line rather than silently omitted.

**The goal's own `review` object is the monotonic once-only marker**, exactly as a milestone's is,
and the fact cannot be derived from the member milestones' review states: a member may be
prepared, `in_review` or `merged` for its own milestone-grain invitation without the goal-grain
one ever having fired. The object carries `state`, optional `request` and optional `updated`, and
no ref property — no goal-level ref exists.

**The landing path is `specs/goals/<gid>-review-handoff.md`.** `specs/milestones/<gid>-...` is
rejected on one ground: goal ids and milestone ids carry no cross-layer uniqueness constraint, so
a goal id colliding with a milestone id would silently overwrite that milestone's own handoff. A
separate directory makes the collision structurally impossible rather than merely unlikely.

**The carried gate verdicts are advisory, and the enforcement of that is structural.** The goal
handoff renders the gate-evidence check's verdict for the goal and for each member milestone, so
the operator reads "every batch is done, the gate reports unmet, here is the evidence" before
running the invitation command. It refuses to prepare on no verdict. The verdict fetch is placed
after the last skip arm in the goal loop, so no branch can consume a verdict, and the test suite
asserts that placement statically rather than trusting prose. The cost is disclosed rather than
optimized away: the conclusion stage already runs every addressable entry's probes once, and this
adds one per goal plus one per member, each under the library's own bound. No shared verdict
cache is introduced.

**`/slice` resolves only at milestone grain.** `commands/slice.md`'s STEP 1 resolves its
candidate through `milestone_maturity_candidate`, STEP 4 drafts one slice per ready milestone, and
nothing in that file reads `primary_goals` anywhere. A goal handoff's invitation line therefore
invites a milestone-grain cut, and the handoff says so in its own `## Next Step` section. A
goal-grain path would need a `goal_maturity_*` sibling in `milestone-maturity-lib.sh`, goal
branches in `slice.md`'s STEP 1 and STEP 4, and a goal-level `file_scope` union across every
member's tasks. That command lives in the git extension, not in core, so it is named here as a
route rather than built.


## The `worktree_isolation` Declaration

```json
{
  "worktree_isolation": "off"
}
```

A top-level string key, beside `integration_branch`, declaring the repository's isolation mode.
Undeclared means `off`.

| Value | Status | Meaning |
|-------|--------|---------|
| `off` (or undeclared) | **Live** | Every dispatch runs in the primary working tree; no worktree and no batch branch exist. |
| `batch` | **Declared, not implemented** | One worktree and one batch branch per orchestration invocation. No machinery builds either; the implementing work is `batch_worktree_creation_when_isolation_on`. |

**`batch` is refused at admission, loudly.** A repository declaring `worktree_isolation: batch`
has every `/orchestrate` invocation stopped with reason `isolation_unimplemented`, the message
naming the declared value and `batch_worktree_creation_when_isolation_on`. Any other
unrecognised value, and any non-string value, is refused with the same reason and a message
naming the bad value. The check needs no `git` and runs every cycle, ahead of the branch test.

This is a deliberate exception to this document's fail-open posture, on the same ground as the
declared-but-unusable `closing_gate` exception recorded under "Decisions Settled" above: a
repository that asks for a mode must never get silence and off-mode behaviour in its place.
Absence stays fail-open; only a declared value the system cannot honour refuses.

| Condition | Result |
|-----------|--------|
| No `.claude-extensions.json` file | `off` |
| `jq` unavailable | `off` |
| Key absent | `off` |
| Key present, `"off"` | `off` |
| Key present, `"batch"` | refused, `isolation_unimplemented` |
| Key present, any other value or type | refused, `isolation_unimplemented` |

## The `slice_plan_dir` Declaration

```json
{
  "slice_plan_dir": "<repo-root-relative directory>"
}
```

A top-level string key naming the tracked directory a durable, hand-authored plan document lives
under: one JSON document per (work-ref, target) pair, each a series document at the proposed
stage (`series_id`, `target`, `work_ref`, `bar`, `not_landing`, `slices`, every slice
`state: "proposed"`) — the same schema `slice-series.sh check` already validates, so declaring
this key adds no second schema. `/slice` itself no longer writes a plan document (it carried a
`--plan` terminal step before being re-authored around the two landing workflows); a plan
document is now hand-authored and hand-validated only, by running
`slice-series.sh check <document-path>` directly against it. **Live**: it is read by
`scripts/lib/batch-admission-lib.sh`'s
`batch_admission_slice_plan_dir`, called from `scripts/slice-series.sh`'s own `reconcile`
subcommand, which still retires a plan document once every slice it describes has landed.

**The default is deliberately outside `specs/`.** Undeclared, the directory is `.slice-plans`
(repo-root-relative). `specs/` is a supported wholly- or partly-gitignored posture in this
system, and `specs/.orchestration/` — where an in-flight series document lives — is always
gitignored by `scripts/lib/runtime-file-patterns.sh`'s `**/.orchestration/` pattern; a plan
needs to be "read, revised, committed and reviewed over days," so its default location must be
tracked under every posture this system supports. A repository with its own tracked convention
for this kind of artifact declares `slice_plan_dir` to name it instead of relying on the
default.

**Fail-open-on-absence guarantee** (same shape as the schemas above):

| Condition | Result |
|-----------|--------|
| No `.claude-extensions.json` file | the default, `.slice-plans` |
| `jq` unavailable | the default |
| Key absent | the default |
| Key present, empty string or not a string | the default |
| Key present, non-empty string with a trailing slash | the slash is stripped; the rest is returned verbatim |

## The `landing_lines` Declaration

```json
{
  "landing_lines": [
    { "id": "dev", "remote": "origin", "branch": "integration/dev", "mode": "stack" },
    { "id": "release", "remote": "origin", "branch": "integration/release-line", "mode": "pr", "source": "dev" }
  ]
}
```

```json
{
  "landing_lines": [
    { "id": "main", "remote": "origin", "branch": "main", "mode": ["stack", "pr"] }
  ]
}
```

A top-level array of objects naming the repository's own landing lines. **A line is a branch**:
the branch a landing series targets, declared once, with every mode it is the target of. The
first example declares two lines, a stack line and a request line that takes its commits from
it; the second declares one branch serving both modes. Each entry:

| Field | Meaning |
|-------|---------|
| `id` | The stable key a milestone's `landed[]` entry names for this line (non-empty string). |
| `remote` | The remote this line's target resolves on (string; may be `""`, matching a series document's own `target.remote`). |
| `branch` | The branch on that remote (non-empty string). |
| `mode` | The mode, or the list of modes, this line is the declared target of: `"pr"`, `"squash"`, or `"stack"`, or a non-empty array of them. `"stack"` is canonicalized to `"squash"` on read, the same canonicalization `ss_check_landing_mode` applies to a series document's own `landing_mode`. The first member is the mode a bare `/slice` resolves for this line, so a single string means exactly what a one-member list means. |
| `source` | Optional. The `id` of another declared line a `--pr` series against this line takes its commits from. Read only when the resolved mode is `pr`; absent, a `--pr` series cuts from the work ref. |

**Written by `/slice --config`, or by hand.** `/slice --config` asks which line each mode lands
on and where `--pr` takes its commits from, and `scripts/slice-series.sh config set` writes the
answers into this key: a text splice over the member's own span, verified against this reader
before it replaces the file, leaving every other key and the file's formatting as they were. A
hand-authored declaration stays valid and is read the same way; `config set` keeps an existing
entry's `id` and every key it does not set. A line it creates takes the literal
`<remote>/<branch>` as its `id`, the value a `landed[]` entry already carries for a target no
line declares. See the git extension's `context/contracts/slice-landing-modes.md`, "Configured
Lines".

**One branch, one line.** A branch that both modes target is one entry with a list `mode`, never
two entries. The `id` is what a milestone's `landed[]` names, so one entry counts once in the
closing quantifier; two entries for one branch would leave the second waiting for a `landed[]`
entry no landing can ever write, because a landing resolves its target to the first entry whose
`remote` and `branch` match. The reader enforces the rule: an entry repeating an earlier entry's
`id`, or its `(remote, branch)` pair, is dropped with a named warning and the first one stands.

**`source` names a line, not a branch.** A literal `<remote>/<branch>` would admit a source the
closing quantifier has never heard of. The reader passes the value through verbatim and neither
resolves nor validates it: a mistyped source must not drop its line from the closing quantifier,
and must not silently read as "no source". The refusal belongs to the one consumer that acts on
the value, `commands/slice.md`'s target resolution, which stops by name on a `source` that is
not a string, names no declared line, or names its own line.

**What the reader echoes.** `scripts/lib/batch-admission-lib.sh`'s `batch_admission_landing_lines`
echoes the surviving entries as compact JSON on one line, or nothing at all. Each echoed entry is
the declared entry with two keys normalized: `modes`, the canonical list (declared order kept,
duplicates removed), and `mode`, that list's first member. Every other key is passed through.

**Consumers.** `commands/slice.md` reads the one declared target of a named mode through
`slice-series.sh config get`, and `source` to decide whether a `--pr` series is cut from the
work ref or promoted from another line (see the git extension's
`context/contracts/slice-landing-modes.md`). The keyed `slice-series.sh landing-mode get` reads
the declared line's `mode` ahead of any last-used record. `slice-series.sh
series-find` enumerates the declared `(remote, branch)` pairs. `ss_cmd_reconcile` resolves a
series' target against the declared `remote`/`branch` pair to find the `id` a `landed[]` entry
should name, falling back to the literal `<remote>/<branch>` for a target this declaration does
not name. The roadmap-closing quantifier (`milestone_landed_on_every_line`), the roadmap
renderer and `validate-state.sh` range over the declared `id`s only.

**A declared `id` must equal the `line` value existing `landed[]` entries carry.** A repository
that landed milestones before declaring its lines holds entries keyed by the literal
`<remote>/<branch>`. Declaring that branch under a different `id` reads every such milestone as
landed on no declared line. Declare the line with the literal as its `id`, or rewrite the
recorded `line` values once.

**Fail-open-on-absence guarantee** (same shape as the schemas above): no `.claude-extensions.json`
file, `jq` unavailable, the key absent, an empty array, or a declaration that validates no entry
all resolve to "no declared lines" -- under which every downstream per-line conjunct is
**skipped**, never evaluated over an empty set, so a repository declaring nothing closes and
renders exactly as one in which the key does not exist. A single dropped entry inside an
otherwise well-formed array is dropped individually, with a named warning, rather than discarding
the whole declared array.

| Condition | Result |
|-----------|--------|
| No `.claude-extensions.json` file | nothing declared |
| `jq` unavailable | nothing declared |
| Key absent | nothing declared |
| Key present, empty array | nothing declared |
| An individual entry missing/empty `id` or `branch`, or a non-string `remote` | that one entry is dropped, with a named warning; every other entry in the array survives |
| An individual entry whose `mode` is neither one of `pr`/`squash`/`stack` nor a non-empty array of them (an empty array, or an array with any other member) | that one entry is dropped, with a named warning |
| An individual entry repeating an earlier surviving entry's `id`, or its `(remote, branch)` pair | that one entry is dropped, with a named warning; the earlier entry is the line |
| An entry carrying `source`, of any type or value | the entry survives with `source` verbatim |

## The Landing-Mode Record (Not a Declaration)

`/slice`'s per-repo landing-mode preference — which of `--pr`/`--stack` a bare `/slice`
invocation resolves to when neither flag is named — lives at
`specs/.orchestration/slice-landing-mode.json`, holding `{"mode": "pr"|"squash"}`.

**The FLAG and the STORED VALUE read differently, and both spellings are deliberate.** The
operator-facing flag for the non-request mode is `--stack`, which names what the mode does: build
a chain of local slice branches and fast-forward the local target onto the last. The value stored
in this record, and in a series document's own `landing_mode`, stays `"squash"`.
`ss_check_landing_mode` refuses an unrecognised value outright, so rewriting the stored value
would make every record and series document written before the rename unloadable — a worse
failure than two spellings. `scripts/slice-series.sh` additionally accepts `"stack"` on read and
canonicalizes it to `"squash"` on write, so a hand-written record using the flag's spelling loads
rather than bricking.

Its only writer is `scripts/slice-series.sh landing-mode set`, called from `commands/slice.md`'s
STEP 1 only when an invocation resolves its mode from an explicit `--pr`/`--stack` flag — every
other resolution branch (an in-flight series' own recorded mode, or a read of this same record)
is a read, never a write. Lifecycle: gitignored (under `specs/.orchestration/`, covered by the same
`**/.orchestration/` pattern the paragraph above already names), machine-written, per-checkout;
its absence reads as `pr` forever, with no retroactive migration of a record or a series document
written before this field existed.

**This is explicitly NOT a `.claude-extensions.json` key and declares nothing here.** The two
storage postures this section already contrasts — `slice_plan_dir`'s tracked default and the
gitignored `specs/.orchestration/` where an in-flight series document lives — now have a third
sibling: small, machine-written preference state that is neither a plan nor an in-flight series
document, and that needs no declaration section or fail-open table of its own because there is no
key to declare.

**`landing_lines` (above) is the first key sited beside this record that *is* a declaration,
where this record deliberately is not.** The two are read together by the keyed `landing-mode
get`'s four-step resolution order — the matching `landing_lines` entry's own `mode` first
(`source=declared`), then `.lines["<ref>|<remote>/<branch>"]` (this record,
`source=last-used`), then the legacy top-level `.mode`, then `pr`. A declared line outranks this
record for the same line, so a stale record cannot override a configured line. They remain two
different things for the same reason `slice_plan_dir` and this record already differ: one is a
repository's own stated intent (declared, versioned with the repo), the other is whatever a
prior invocation happened to resolve (machine-written, gitignored, per-checkout). Declaring `landing_lines` does not retroactively make this record a
declaration, and this record staying undeclared does not block `landing_lines` from existing.

## Fail-Open-on-Absence Guarantee

A repo that declares nothing — no `derived_artifact_probes` key at all, this repo included — is
byte-for-byte unaffected by this mechanism: zero probes run, zero prefixes are added to the
containment comparison, and the implement-postflight code path is identical to what it was before
this mechanism existed. The same holds for every other malformed-input case:

| Condition | Result |
|-----------|--------|
| No `.claude-extensions.json` file | `[]` probes, `[]` prefixes, rc 0, nothing executed |
| `jq` unavailable | `[]` probes, `[]` prefixes, rc 0, nothing executed |
| Key absent | `[]` probes, `[]` prefixes, rc 0, nothing executed |
| Key present, empty array | `[]` probes, `[]` prefixes, rc 0, nothing executed |
| One entry missing `check_command`, or `derived_output_dirs` not an array of strings | that one entry is DROPPED, with a named WARNING on stderr; every other valid entry still runs |

This mirrors `scripts/lib/deploy-freshness-lib.sh`'s own "unknown/absent must never read as a
block" contract, applied here to a BLOCKING caller instead of an advisory one — the blocking
behaviour lives entirely in what a declared, VALIDATED `check_command`'s own exit status says,
never in the absence-detection path itself.

## Bounded Execution and Privilege Posture

Each declared `check_command` runs under a single named timeout
(`DERIVED_PROBE_TIMEOUT_SECONDS`, defined once at the top of
`scripts/lib/derived-artifact-probe-lib.sh`), from the repo root, with no privilege or
environment beyond what the implementation agent dispatching this postflight already has. A
declared command is build-free by the repo's own declaration, so this bound is headroom against
incidental slowness (a cold cache, a slow disk), never a budget for a genuinely slow command — a
probe that exceeds it is a loud, named probe FAILURE attributed to the repo's own declaration,
never a silent pass and never an unbounded block. This follows the same bounded-wait discipline
`context/patterns/external-process-wait.md` documents for a long-running external process: a
bounded inner timeout, never an unbounded foreground wait.

## Containment and the Derived-Output Exemption

Independently of the blocking probe, every declared `derived_output_dirs` prefix is spliced into
the Containment predicate at all three sites `context/standards/git-staging-scope.md`'s "Three
Containment sites, not one" section documents: `orchestrate-cycle-postflight.sh`'s
`file_scope`-excursion containment comparison (Site 1, WORK (h)) at implement-phase postflight,
`git-commit-phase.sh`'s Phase-Commit Containment Self-Check (Site 2) at a mid-dispatch phase
commit, and `git-commit-scoped.sh`'s own V10 gate (Site 3). A regenerated file under one of
these prefixes is no longer dropped as an advisory excursion at any of the three — it is treated
as in-scope derived output and staged with the change that caused it. This closes the half of
the originating incident where a component's gate DID run and its regenerated certificate WAS
reported, but the containment filter dropped it anyway because it fell outside the task's own
declared `file_scope`, leaving `HEAD` internally inconsistent (a changed `check.sh` committed
alongside a stale `digests.txt`). The blocking probe above closes the OTHER half: a component
whose gate never ran at all.

## This Is the System's First *Blocking* Staleness Gate

Every pre-existing drift or staleness check in this codebase is deliberately advisory-only: the
`file_scope` excursion check (detection only, no gate, no exit-code, no verdict effect), the
extension lifecycle hooks (unconditionally non-blocking, with no opt-in blocking mode, and run
AFTER the status write in any case), and `lean-challenge-snapshot.sh --check` (report-only). The
derived-artifact staleness probe documented here is a deliberate, conscious departure from that
convention — it refuses the `implemented`/`completed` transition outright on a non-zero result.

The justification is a measured cost, not a hypothetical one: the motivating incident (an
`/orchestrate` run in a consumer repository) shipped a commit where a changed certificate-identity
input was never regenerated, because only one of two affected components' gates ran. Both the
stale commit and the never-regenerated certificate surfaced only through a manual local CI replay
after the fact; on the remote they would have cost a billed CI run. A blocking gate that catches
this before the status write is cheaper than that.

**This promotion does not extend by analogy.** No other advisory drift check named above —
the `file_scope` excursion advisory, the extension lifecycle hooks, `lean-challenge-snapshot.sh
--check` — is promoted to blocking by this change. Each remains exactly as advisory as it was
before. A future maintainer reading a blocking gate alongside those three advisory ones should
read this as a narrowly-scoped, independently-justified departure, not as the first step of a
general advisory-to-blocking migration.

## See Also

- `scripts/lib/derived-artifact-probe-lib.sh` — the reader and probe-runner this document backs.
- `scripts/lib/verification-scope-lib.sh` — the reader for `verification_scope`, consumed by
  `scripts/verify-touched.sh`, `scripts/lib/suite-resolver-lib.sh`, `scripts/validate-artifact.sh`,
  and `scripts/report-suite-coverage.sh`.
- `scripts/lib/batch-admission-lib.sh` — the reader for `integration_branch` and
  `worktree_isolation`, the admission predicate, and the batch-record writer, called from
  `scripts/orchestrate-cycle-plan.sh`.
- `context/standards/orchestrator-runtime-files.md`'s Class Table — the batch record admission
  writes at `specs/.orchestration/batch/{session_id}.json`.
- `scripts/lib/coupled-surface-lib.sh` — the shared reader for `coupled_generated_surfaces`,
  consumed by `scripts/validate-artifact.sh` (the enforcing consumer
  `context/formats/plan-format.md`'s "Coupled-generated-surface declaration obligation"
  cross-references) and by `scripts/slice-gate-forecast.sh` in the
  `agent-system/extensions/git` extension.
- `context/standards/postflight-tool-restrictions.md`'s Exceptions section — the narrowly-scoped
  Bash exception this mechanism's `check_command` invocation requires.
- `docs/guides/creating-extensions.md`'s Lifecycle Hooks section — why a lifecycle hook is the
  wrong vehicle for a repo-level (rather than per-extension) declaration like this one.
