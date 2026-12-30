# Challenge Statement Snapshot: Design Record

This file records the design decisions behind
`agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh`, which establishes the trusted
Challenge module that Comparator integration requires but that this system has never produced
(the "no Challenge exists today" constraint recorded in
`comparator-integration.md`). It exists so a future maintainer — in particular whoever wires the
Comparator compare step or promotes it to a hard gate — does not have to re-derive the
R1-vs-R2 decision or the immutability mechanism from scratch.

## What a Challenge Is, and Why This System Has None

`lean-comparator-run.sh` compares an untrusted `Solution.lean` against a trusted `Challenge.lean`
naming the exact intended theorem statements (bodies optionally `sorry`). It never synthesises
`Challenge.lean` content itself — both `--challenge-module` and `--solution-module` must already
exist as committed `.lean` source in the target project's git tree at the checked-out commit.

Before this task, this system's plans record goal *identifiers* only
(`- **Goals**: ... proves \`comm\` ...`), never the *statement*. `lean-implementation-agent.md`'s
own compliance check is a name-existence grep over the roots resolved by `lean-src-roots.sh`,
not a statement check — a same-named, weakened restatement passes it silently. Nothing upstream of that check has ever
recorded what the theorem was supposed to say. This gap is closed by fixing the intended
statement *before* the implementation agent runs, and by making it immutable thereafter — a
Challenge the agent can rewrite certifies nothing.

## R1-vs-R2 Decision

**Decision: R1 (plan-declared statements) is the primary Challenge source. R2 (git-baseline
extraction) is a logged, loudly-degraded fallback for legacy plans only — never silent, never
primary.**

| | R1 (plan-declared) | R2 (git-baseline extraction) |
|---|---|---|
| Greenfield theorem (no existing declaration) | Works — the plan is written before any code exists | **Cannot work** — nothing to extract. This is the case this task exists to close, and most proof tasks in this system start exactly here: a goal identifier with no existing partial declaration. |
| Cost to shared format | Touches `plan-format.md`, but additively and gated on `task_type: lean`/`lean4` | None to `plan-format.md` |
| Fidelity to planner intent | Exact — the planner writes the literal signature | Only as good as whatever declaration already happens to sit in the tree; a plan that *changes* an existing signature (e.g. generalising a hypothesis) would extract the **old**, wrong statement |
| Mechanism complexity | A markdown section + fenced-block extraction — the same class of text parsing as the existing `**Goals**:` backtick regex | A git-history walk plus a declaration-boundary extractor from raw Lean source (harder: brace/`:=`-balanced parsing, multi-line signatures, `@[...]` attribute prefixes, `noncomputable`/`private`/`protected` modifiers) |
| Requires import-context reconstruction | Planner supplies imports directly in the fenced block | Extractor must also lift the source file's own `import` lines, or the extracted signature may not type-check standalone |

R1 wins because **R2 structurally cannot serve the greenfield case at all** — a plan proposing a
theorem that does not yet exist has nothing in the tree to extract. A route that only sometimes
produces a Challenge is not a foundation the Comparator compare step can build a uniform
`--compare` flag on top of. R2 is retained only so a lean plan authored *before* this feature
existed (no `## Lean Challenge Statements` section) is not simply unable to produce a Challenge —
but R2 is used only when every named identifier already resolves to a real declaration in the
tree at the plan's approval commit; any identifier resolvable by neither route is a hard failure,
never a silently incomplete Challenge (see "Fail-loud on partial resolution" below).

## Where the Challenge Is Stored, and What Stops Regeneration

**Storage**: the authoritative artifact is a **git commit in the target project's own
repository** — the same mechanism `lean-comparator-run.sh --commit REF` already assumes when it
`git worktree add --detach`s a checked-out commit. `lean-challenge-snapshot.sh` writes the
assembled module at the target project's root, `git add`s it, and commits it as an isolated
commit. A pointer to that commit — never a copy of its content treated as authoritative — is
recorded in a manifest at `specs/{NNN}_{SLUG}/challenge/manifest.json` (see schema below). The
specs-side manifest is a pointer, not the trust boundary: the trust boundary is that
`git show <SHA>:<path>` (and therefore `lean-comparator-run.sh --commit <SHA>`) always retrieves
exactly the bytes committed at that SHA regardless of what the working tree or `HEAD` looks like
afterward.

**One slot per task.** The module name defaults to `Challenge{task_number}`, so the file is
`Challenge{task_number}.lean` and each task's snapshot lands on a path no other task writes.
The default is computed after the task number is validated rather than at variable-initialisation
time, and an explicit `--challenge-module NAME` still wins. The name is flat and
single-component, not dotted: `Challenge{task_number}` needs no module-to-path translation at any
of the four sites that derive a path or a `lean_lib` name from it (`CHALLENGE_REL_PATH`, the
`--compile` scratch path, `lean-comparator-run.sh`'s `lakefile_declares_lib` grep, and its
synthesised `[[lean_lib]] name = ...` block), where a dotted `Challenge.Task{task_number}` would
need one at each. It is also deterministic from the task number alone, which is what
`lean-challenge-observe.sh` — the one reader that passes no `--challenge-module` — needs in order
to find the slot at all.

A single shared root-level `Challenge.lean` is what the per-task slot replaces, and the reason is
not tidiness. On one shared path every later snapshot wholesale-replaced the previous task's
committed lines, which (a) made the landing verification refuse a task whose implementation was
complete and verified, because none of its added lines survived at the branch tip, and (b) broke
the Comparator preflight's tip-hash check for every task but the newest snapshot-taker, since the
tip copy no longer hashed to any earlier task's recorded `content_sha256`. Both follow from the
shared path alone; neither needed any task to do anything wrong.

**Manifests recorded before the change keep resolving.** An existing manifest carrying
`"challenge_module": "Challenge"` / `"challenge_path": "Challenge.lean"` keeps working wherever
the path is read from the manifest and the bytes from the pinned commit: `--check` and
`lean-plan-compliance-check.sh` both do exactly that, and the pinned retrieval is unaffected by
what the tip copy looks like. The one thing a writer change cannot retroactively repair is
`--compare`'s Preflight 3 for those older manifests, which hashes the *tip* copy of the recorded
path; that stays as it was, which is no worse than before the change.

**`--check` excludes every recorded slot, not only the task's own.** Because per-task slots are
co-resident at the project root, a sibling task's slot is an identifier-resolution candidate for
this task's pinned names, and a bare name recurring across tasks would otherwise trip `--check`'s
"resolves to more than one declaration" refusal (exit `71`). The exclusion set is therefore every
`challenge_path` recorded by any manifest under `specs/*/challenge/manifest.json` and
`specs/archive/*/challenge/manifest.json`, unioned with the task's own — driven by the same source
the slots themselves are, rather than by a root-level `Challenge[0-9]+\.lean` name pattern, which
would re-hardcode the naming scheme in a second place and stop working the moment an explicit
`--challenge-module` is used.

**What stops regeneration**, at two independent layers:

1. **Process-level status gate**: the script reads the task's status from `specs/state.json`
   before writing or overwriting a manifest. Any status past `planned` (`implementing`,
   `pr_ready`, `completed`, ...) is refused with exit `73`, naming the task, its current status,
   and the fact that a Challenge must predate implementation to certify anything. This is a loud
   refusal, not a silent no-op.
2. **Mechanism-level SHA pin**: even a `--force`-bypassed regeneration cannot retroactively change
   what an *already-recorded* SHA points to. `git show <original-SHA>:<path>` returns the
   original bytes forever, independent of any later commit. `content_sha256` (a hash of the
   assembled module computed independently of git) is recorded alongside the commit SHA as a
   second, git-independent immutability witness — one that still lets a caller detect tampering
   even if the target project's own repository were somehow rewritten.

`--force` past `planned` still succeeds (an operator override is sometimes genuinely needed) but
prints an incident-shaped warning naming the task, its status, and the fact that any previously
recorded manifest SHA is now stale for callers still holding it — never a quiet success. See
Phase 4's test cases for the exact assertion.

### Fail-loud on partial resolution

Any `theorem_names` identifier resolvable by neither R1 nor R2 is a hard `71` (`config_error`)
failure naming the specific missing identifier. The script never emits a partial Challenge
omitting an unresolvable name — Comparator would silently accept that as "no theorem named here
to check," which is exactly the failure mode this task exists to prevent.

### Identifier-Resolution Scope

Identifier resolution, at both the `--check` site (which walks `project_root` with `os.walk`)
and the R2 git-tree fallback site (which lists `git ls-tree -r --name-only` at the plan's
approval commit), excludes any `.lean` file under a numbered task directory — live
`specs/{NNN}_{slug}/...` or archived `specs/archive/{NNN}_{slug}/...` — from the candidate set
before any ambiguity logic runs. A numbered task directory holds task-management artifacts,
which may legitimately include a research prototype re-declaring a pinned name; such a file is
never library source for identifier-resolution purposes, so it is excluded at the input stage
rather than treated as a resolution candidate that then happens to collide.

This narrows **WHERE** identifier resolution looks. It never changes **WHETHER** a genuine
ambiguity among library declarations fails — both sites' `ambiguous` computations and their
hard `71` exits are unmodified: two declarations of a pinned name outside any numbered task
directory are still a hard failure, at either site. Both sites consume one shared, exported
pattern (`LEAN_TASK_DIR_PATH_RE`, defined beside `LEAN_IDENT_PATTERN`/`LEAN_DECL_BOUNDARY_KW`/
`LEAN_DECL_NAME_KW` in the script itself) rather than two independently maintained copies, so
the two sites cannot drift on what counts as out of scope.

The exclusion is anchored to the numbered-task-directory shape specifically
(`specs/(?:archive/)?[0-9]{3}_[^/]+/...`), never to all of `specs/`. `specs/evidence/**/*.lean`
is a real, documented convention for committing genuine proof-relevant Lean content deliberately
outside the resolved library roots, and it must stay a resolution candidate: a pinned name
declared both there and in library source is still genuine ambiguity, not a false positive to
suppress. A blanket `specs/` exclusion would make a real declaration under `specs/evidence/`
invisible to resolution — the opposite failure mode from the one this scope limit fixes.

### Zero-Goal Marker

A lean/lean4 plan with no theorem deliverable declares that intentionally by placing the literal
marker line

```
<!-- lean-challenge-statements:none -->
```

inside a *present* `## Lean Challenge Statements` section that contains no ```` ```lean ````
fenced blocks (plain-substring match against the section text, after fenced-block extraction
already confirmed the block count is zero). The authoring-side statement of this shape lives in
`plan-format.md`'s `### Zero Lean Goals (no theorem deliverable)` subsection; this subsection
documents the recognition and reporting mechanics on the tool side.

- **`**Goals**:` must also be empty.** The marker alone is not sufficient: if `**Goals**:` names
  one or more identifiers while the marker is present, that is a genuine self-inconsistency (the
  plan claims zero goals via the marker while also naming goals to prove) and stays a hard `71`,
  naming the offending identifier(s) — never the new `72`.
- **A merely-empty section without the marker stays a hard `71`.** A `## Lean Challenge
  Statements` section that is present but contains no fenced blocks AND no marker is malformed,
  not a zero-goal declaration, and is reported identically to how it always has been.
- **An absent section is a different case entirely.** A plan with no `## Lean Challenge
  Statements` section at all is not recognized as zero-goal; it falls through to the R2
  git-baseline legacy route exactly as before the marker was introduced.
- **`--compare`/Comparator disposition (settled, no code change).** A zero-goal plan never
  produces `specs/{NNN}_{SLUG}/challenge/manifest.json` — exit `72` is a side-effect-free early
  exit before any manifest write, module assembly, or git commit. `lean-implementation-agent.md`'s
  existing advisory `challenge_missing` preflight verdict (triggered by the manifest's absence) is
  therefore already the correct and intended outcome for such a plan, and `--compare` is in effect
  inapplicable to it by decision, not by omission.

## Surviving Model-Layer Fixtures (`abbrev` / Anonymous `instance` / `variable`)

A Challenge statement can depend on a **model-layer fixture** — a declaration that supplies
shared vocabulary (a type alias, an auxiliary definition, a typeclass instance, a shared binder)
a theorem's own *statement* needs, without itself being a goal to prove. `extract_r1()`'s
declaration-boundary recognition decouples three roles, so a fixture can sit between two theorems
(or lead/trail the whole block) without being swallowed into either neighbor's chunk, while
remaining exempt from the force-to-`sorry` rewrite that every real goal gets:

- **BOUNDARY role** (`LEAN_DECL_BOUNDARY_KW = "theorem|lemma|def|instance|abbrev|variable"`):
  recognizes every keyword that starts a declaration, with an OPTIONAL identifier (an anonymous
  `instance` or a multi-binder `variable` line has none the boundary match itself needs). This
  decides where one declaration's text ends and the next begins — a `variable` line sitting
  between two forced theorems is recognized as its own boundary precisely so the PRECEDING
  theorem's chunk stops before it, rather than extending through it and truncating it away at
  that theorem's own top-level `:=`.
- **NAME-HARVEST role** (`LEAN_DECL_NAME_KW = "theorem|lemma|def|instance"`, narrower): only a
  boundary match whose keyword is `theorem`/`lemma`/`def`/named `instance` contributes a name to
  the cross-validated declared-identifier set. An `abbrev`, an anonymous `instance`, or a
  `variable` contributes none.
- **BODY-FORCING role** (the same predicate as name-harvest): only a name-harvest match has its
  body overwritten to `:= sorry`. An `abbrev`, anonymous `instance`, or `variable` keeps its real
  content verbatim — forcing `abbrev Foo := sorry` would break every downstream reference to
  `Foo`, and forcing a `variable (f : Nat -> Nat)` line to `:= sorry` would destroy the binder
  every later forced declaration in the same module needs in scope.

**(a) Implemented option.** The three-role split above, with `LEAN_DECL_BOUNDARY_KW` widened to
recognize `abbrev`, an unnamed `instance`, and `variable` as boundaries while `LEAN_DECL_NAME_KW`
stays narrow. This makes a fixture-dependent statement expressible: a theorem's own STATEMENT may
name a surviving `abbrev` (e.g. `theorem doubled_eq (n : Nat) : Doubled n = n + n := sorry`, where
`Doubled` is a surviving `abbrev`), and the assembled module both keeps `Doubled`'s real
definition intact and still forces `doubled_eq`'s body to `sorry` — pinned by the suite's R11
(an unreferenced fixture surviving nearby), R12 (the anonymous-`instance` case), R13 (the
decoupling regression pin), and R22/R23 (a statement that actually *depends on* the fixture by
name, plus a mechanical compile check confirming the assembled module elaborates under a real
toolchain). A `variable` line between two forced declarations is pinned the same way, as its own
regression case.

**(b) Alternatives rejected.** A single undifferentiated regex that both recognizes `abbrev` as a
boundary AND treats it as name-contributing/forced in one step was rejected: it would make every
surviving `abbrev` a newly-required `**Goals**:` entry, breaking every existing plan that uses
one as a fixture rather than a goal (R13 pins exactly this). Requiring every `abbrev` fixture to
also carry a name was rejected for the same reason — an anonymous `instance` (R12) has no name
to require. Forcing a fixture's body to `sorry` unconditionally (no carve-out at all) was
rejected because `abbrev Foo := sorry` makes `Foo` unusable by any theorem whose statement
depends on it, defeating the fixture's entire purpose.

**(c) What the every-body-is-`sorry` invariant binds.** The invariant binds exactly the
`theorem`/`lemma`/`def`/named `instance` declarations — every one of those, with no exception,
has its body unconditionally overwritten to `:= sorry` regardless of what was originally written
there. It excludes exactly three kinds: an `abbrev`, an anonymous `instance`, and a `variable`
line, all of which keep their real, as-written content. The invariant's strength for the
declarations it DOES cover is unconditional; its scope is these four kinds only
(`theorem`/`lemma`/`def`/named `instance`), never all declarations in a Challenge module.

**(d) Why a challenge module still cannot smuggle in a proof.** `extract_r1()`'s body-forcing
(`find_top_level_assign` plus the unconditional `head + " := sorry\n"` rewrite) overwrites the
text after a forced declaration's top-level `:=` regardless of its content — including any
reference to a surviving fixture's own body — so no fixture can ever cause a forced
declaration's compiled body to be anything other than the literal token `sorry`. The only
residual channel is a fixture referenced inside a theorem's STATEMENT (never its body, which is
always overwritten), which could at most make the stated goal itself trivial or vacuous (e.g.
`P \/ True`) — but that is already possible today by writing a trivial goal directly, with or
without any fixture involved, so the fixture carve-out opens no NEW channel. The module is also
always regenerated fresh from the plan file's own committed `## Lean Challenge Statements` text
on every invocation — never from an implementer's submission — and every fixture's real body is
always printed verbatim in the assembled module, never hidden, so a reviewer always sees exactly
what a fixture claims. **Verdict: the hole is not real** (settled, no refusal implemented, no
`Prop`-typed-fixture fixture or assertion added).

**(e) Exit-code distinction.** No new exit code was introduced for the fixture-dependent case:
assembly failures here fall under the existing `71` (config error — identifier-set mismatch,
or an identifier resolvable by neither R1 nor R2); a correctly-assembled module exits `0` exactly
as every other `--dry-run` success does. The decision gate in (d) above found no new failure mode
needing its own code, so no exit-code change was needed and none was made — settled, not
deferred.

## Dotted Declaration Names

`LEAN_IDENT_PATTERN` accepts zero or more trailing dotted segments after the leading identifier
character (`Ok.adj`, `Foo.Bar.baz`), so a declaration named inside a namespace or as a dotted
extension of another declaration harvests, cross-validates, and records in full on both the
declaration side (`extract_r1()`/`extract_r2()`) and the Goals side (a backticked bullet's
leading identifier run), rather than truncating at the first `.` — the truncation that
previously made a dotted name harvest as its own bare prefix and could falsely collide with an
unrelated declaration of that same prefix. A genuine same-full-name collision (two declarations
both named, in full, `Ok.adj`) still exits `71` naming both files; this widening only stops the
truncated-prefix false positive, never a real one.

## Producing and Consuming Call Sites

**Producing call site**: the `lean-challenge-observe` post-task observer
(`scripts/lean-challenge-observe.sh`), registered in `manifest.json`'s `observers` block
(`task_type: lean4`, `timeout_seconds: 120`, no `topic` key) and invoked from
`orchestrate-cycle-postflight.sh`'s completion path. The observer discriminates purely on the
`resting_status` it receives: at `planned` — the one plan-cycle resting status the exit-`73`
status gate already admits — it invokes this script with no `--force`, so the status gate is
made *irrelevant* rather than weakened; the gate still runs and still refuses on its own terms,
it is simply never asked to refuse here because the status is always `planned` at this call
site.

**Consuming call site**: the SAME observer, at the implement-side resting statuses
(`implementing`, `partial`, `pr_ready`, `completed`), invokes this script's `--check` drift
verdict. This is the tool's first-ever `--check` call site; before it existed, `--check` had no
caller anywhere in this source tree.

**Why the observer seam, not a `postflight` lifecycle hook or a core call**: the observer
registration wins on every axis the alternatives were measured against — it is extension-local
(lean-specific behaviour stays in the lean extension), needs zero core edits, is advisory and
non-blocking *by written contract* (an observer can never change task status, never fail a
dispatch, never block; its return code is recorded as one `task_observer_run` event and
otherwise ignored), is bounded by a `timeout`, and discriminates on `resting_status` — the very
value the status gate itself evaluates, so the producing and consuming call sites can never
fight the gate. A `postflight` lifecycle hook was considered and rejected: it would have required
plumbing a `TASK_TYPE` value through `orchestrate-cycle-postflight.sh` that core's own extension
authoring guide directs authors not to add as a substitute fix, where the observer seam already
receives the correctly-resolved local `task_type` and a freshly-read `resting_status` with no
core edit at all.

**Re-plan ruling: REFUSE, inherited, not reimplemented.** Re-running this script against an
existing manifest — whether triggered by a second plan cycle, a `/revise`, or any other
re-entry — refuses with exit `73` and leaves the manifest untouched (byte-identical content and
mtime), exactly as the existing manifest-exists refusal already behaves; the observer adds no
new idempotence logic of its own. `--force` remains the only override. Its loud INCIDENT warning
is printed specifically when `--force` bypasses the STATUS gate (a task past `planned`) — the
observer's own producing call site never exercises that branch, since it only ever calls without
`--force` at `planned`. A `--force`-bypassed overwrite of an existing manifest while status is
*still* `planned` (the plain manifest-exists refusal, a different exit-`73` site from the status
gate) succeeds silently — no INCIDENT text, since nothing status-incident-shaped occurred — but
still leaves the *original* commit SHA's content forever retrievable via `git show`, per the
SHA-pin immutability mechanism above.

**`timeout_seconds: 120`, not the observer-seam default of `30`.** This script's snapshot path
commits into the *target Lean project's own* git history, an operation that can exceed a 30-second
default on a loaded host. A timeout degrades to the correct, already-documented failure mode —
a warning and no manifest — never a hard failure, so the wider budget only reduces how often that
degraded path is hit; it does not change what happens when it is.

**`project_root` limitation.** The observer passes `.` as `project_root` and relies entirely on
its own inherited working directory being the repo root that owns both `.claude/scripts/` and
`specs/` — the same single-repo assumption this script's own CWD convention above already
requires of every caller. A Lean project nested below the repo root, or living in a different
repository from the `specs/` tree that drives it, is not supported by this seam.

**Structural side effect, intentional.** Every qualifying lean4 plan cycle commits a Challenge
into the target project's own git history automatically, as a direct consequence of the observer
registration; outside this seam, the same commit requires deliberate human invocation of this
script. This is the intended immutability mechanism operating as designed — a Challenge the
agent can rewrite certifies nothing — not a defect to be mitigated.

**`/orchestrate`-only reach.** The observer's single invocation site is
`orchestrate-cycle-postflight.sh`'s completion path. A lean4 plan produced by `/revise` or any
other dispatch outside `/orchestrate`'s own cycle gets no snapshot from this seam. `/orchestrate`
is the only dispatch path that produces a lean4 plan today (the lean extension provides no
standalone plan skill), so this gap is latent rather than live.

## Snapshot-Prerequisite Rule for `--check` in a Plan's Verification

Pinning a Challenge block in a plan file and taking a Challenge snapshot are two different acts.
The pin is prose written into the plan file itself; the snapshot is this script's own run,
producing the `specs/{NNN}_{SLUG}/challenge/manifest.json` that `--check` reads. Only the second
act produces the manifest. A plan can therefore pin a block and still have no manifest for any
phase's `--check` criterion to compare against — pinning the block does not cause the snapshot to
happen.

**Branch one: the snapshot is a plan-phase obligation, never a step inside the plan it covers.**
If any phase's Verification names `--check`, the snapshot MUST already have been taken before the
task's status leaves `planned` — an obligation on whoever produces the plan (the planner, or plan
postflight), not a task the plan schedules for its own implementer to run. Under `/orchestrate`,
this obligation is already discharged automatically: the `lean-challenge-observe` producing call
site above runs this script with no `--force` at the `planned` resting status, so a plan author
using `/orchestrate` neither needs to nor should add any plan or implementation task to take the
snapshot. Outside that cycle — a `/revise`-produced plan, or any other dispatch path that is not
`/orchestrate`'s own cycle — no automatic snapshot occurs, and `--check` MUST NOT be named in that
plan's Verification unless some other explicit action took the snapshot before the task's status
left `planned`.

**A plan that schedules the snapshot as one of its own phase tasks is DEFECTIVE.** This script
admits only the pre-implementation statuses — `not_started`, `researching`, `researched`,
`planning`, `planned` — without `--force`, and refuses any other status with exit `73`. By the
time any phase of an implementation plan executes, the task's status has already advanced past
`planned` to an implementing-side status, so a plan step that tries to take the snapshot refuses
with exit `73` and is unreachable by construction — in every plan, in every phase, including the
first task of the first phase. A reader who meets this exit `73` refusal from a plan-scheduled
snapshot step should recognise it as this defect in the plan, not as a broken tool.

**Branch two, unchanged: no snapshot, no `--check` criterion.** If a plan's author has not
arranged for the snapshot to be taken before status leaves `planned` — whether via the
`/orchestrate` producing call site or by some other explicit action — the plan MUST NOT name
`--check` at all in any phase's Verification. A criterion naming a check that cannot run is not an
advisory check, it is dead prose.

**What an implementer does when `--check` cannot run, for either reason above.** `--force` MUST
NOT be used as the remedy: a Challenge produced after implementation has already started
certifies nothing about what the implementation agent actually saw, and a forced manifest would
commit misleading provenance into git history to satisfy an advisory check. Fall back instead to
a declaration-by-declaration diff of the implemented declarations against the plan's own pinned
`## Lean Challenge Statements` block — this fallback is a legitimate self-contained substitute
for `--check`, carrying the same advisory standing (see `## Gate Strength: Advisory Only` below).

## Manifest Schema

`specs/{NNN}_{SLUG}/challenge/manifest.json`, read verbatim by the Comparator compare step:

```json
{
  "schema_version": 1,
  "task_number": 154,
  "plan_path": "specs/154_.../plans/01_....md",
  "project_root": "/absolute/path/to/target/project",
  "challenge_module": "Challenge154",
  "challenge_path": "Challenge154.lean",
  "theorem_names": ["comm", "assoc"],
  "route": "plan-declared",
  "commit": "<40-char SHA>",
  "content_sha256": "<64-hex-char sha256 of the assembled module>",
  "created_at": "2026-09-07T00:00:00Z"
}
```

`route` is `"plan-declared"` (R1) or `"git-baseline"` (R2) — the manifest records which mechanism
actually produced the Challenge, not merely which was attempted.

`challenge_module` and `challenge_path` carry the task's own slot — `Challenge{task_number}` and
`Challenge{task_number}.lean` by default, or whatever `--challenge-module` named. **Read the path
from the manifest, never reconstruct it from a naming rule**: the manifest is the discovery
mechanism every reader but `lean-challenge-observe.sh` uses, a manifest written before the
per-task slot carries the older `"Challenge"` / `"Challenge.lean"` pair and keeps resolving, and
an explicit `--challenge-module` makes the name unguessable from the task number in any case. The
regression suite's own round-trip cases read `challenge_path` out of the manifest for exactly this
reason — asserting that the manifest is self-describing is the stronger test.

The `{commit, challenge_path, content_sha256}` triple this manifest records is also what lets the
landing verification forgive a diverged snapshot path on evidence rather than on a path name: it
re-retrieves `git show <commit>:<challenge_path>` and re-hashes it against `content_sha256` at
verification time, so an anchor that no longer retrieves, or bytes that no longer hash, forgive
nothing. See `context/standards/repo-level-declarations.md` for the sibling disposition that
covers a declared generator-owned path, which has no pin of its own.

## Exit-Code Vocabulary

Deliberately aligned with `lean-comparator-run.sh`'s own codes where the meanings correspond —
the two tools share an operator-facing vocabulary rather than inventing a second one:

| Code | Meaning | Mirrors |
|------|---------|---------|
| `0` | OK | Comparator's own `verified`/pass exit |
| `64` | Usage error | `lean-comparator-run.sh`'s own `64` usage error |
| `65` | Statement drift detected (`--check` mode only) | Comparator's `statement_mismatch` verdict |
| `71` | Config error — identifier-set mismatch between `## Lean Challenge Statements` and `**Goals**:`, an identifier resolvable by neither R1 nor R2, OR (in `--check` mode) no manifest found at the expected path, the pinned trust anchor at the manifest's recorded commit SHA is unreadable from the target project's git history, a named identifier absent from the current tree, or a pinned name that resolves to more than one declaration (ambiguous resolution, at either the `--check` site or the R2 fallback site — a hard failure in both cases, never a best-effort guess, and never weakened by the Identifier-Resolution Scope exclusion above, which narrows the candidate set and leaves this ambiguity check itself unmodified) | Comparator's `config_error` verdict |
| `72` | Zero-goal plan — intentional, no Challenge produced (marker-recognized, `**Goals**:` also empty) | (new to this tool; no Comparator analogue) |
| `73` | Snapshot refused — status-gate refusal (regeneration attempted past `planned`, or an existing manifest without `--force`) | (new to this tool; no Comparator analogue — Comparator has no notion of a status gate) |

## Gate Strength: Advisory Only

**This tool's `--check` verdict, like `lean-comparator-run.sh`'s own verdict, is ADVISORY ONLY.**
A drift finding (exit `65`) MUST NOT be interpreted by any caller as grounds to set
`verification_passed` false, downgrade a task's status to `partial`, or block completion.
Promotion to a hard gate is a separate, later decision to be taken on evidence from real runs —
the same operator decision already recorded, unchanged, for `lean-comparator-run.sh` in
`comparator-integration.md`. Nothing produced by this task wires the snapshot or any drift
verdict into a completion gate.

**Promotion ruling: DECLINED.** "Evidence from real runs" is this section's own promotion test,
and this seam's `lean-challenge-observe` call site is its first-ever real invocation — there is
no accumulated evidence yet to promote on. Declining now is not deferral by default; promoting
before that evidence accumulates would invert the order this section already sets. The verdict
stays advisory.

## Demonstrated Behaviour

Recorded here rather than asserted. The demonstration ran against a `git clone --no-hardlinks`
scratch copy of a real, operator-owned Lean project (Apache-2.0-licensed research library, ~700
tracked `.lean` files, `leanprover/lean4:v4.33.0-rc1`), targeting two real, already-proved
theorems (`embedFormula_neg`, `embedFormula_and`) from its conservative-extension metatheory —
never a synthetic fixture. The scratch clone was deleted afterward; the operator's live
repository was confirmed byte-for-byte unaffected (`git status --porcelain` and `git log -1`
identical before and after). See the task summary's Phase 8 section for the literal commands.

**Environment measured at demonstration time** (differs from the shared background's 2026-09-07
measurement): `landrun` and `comparator` ARE present (`~/.nix-profile/bin/`); `lean4export` and
`nanoda_bin` remain absent.

- **Comparator-acceptable Challenge**: `lean-challenge-snapshot.sh` produced
  `theorem_names: embedFormula_and,embedFormula_neg` and a Challenge module containing exactly
  those two declarations, bodies forced to `sorry` — the same shape as the vendored
  `tests/fixtures/comparator/simple_match/Challenge.lean` fixture (a small, standalone file with
  only the named declarations). The module was committed into the scratch clone
  (`git commit --allow-empty`-backed) and the resulting commit SHA was independently confirmed
  retrievable: `git show <SHA>:Challenge.lean` returned exactly the assembled bytes, and their
  `sha256sum` matched the manifest's recorded `content_sha256`. **SKIPPED, named explicitly**: the
  end-to-end sandboxed `comparator` run (build/export/kernel-replay) and the "resolvable as a
  `lean_lib` target" sub-check that depends on it — both require `lean4export`, absent on this
  host, and synthesizing the `lakefile.toml`/`Solution.lean` machinery `lean-comparator-run.sh`
  needs is explicitly the downstream compare-step task's concern (see Non-Goals), not this task's.
- **Statement drift, both directions**: the real, already-honest `embedFormula_neg` declaration
  was weakened in the scratch clone's working tree by adding a vacuous hypothesis
  (`(h : True)`); `--check` exited `65`, naming `embedFormula_neg` only — `embedFormula_and` was
  correctly NOT flagged. The original declaration was then restored verbatim; `--check` exited
  `0` (no drift).
- **Immutability**: the scratch task was advanced from `planned` to `implementing`; re-running
  the snapshot exited `73`, naming the task and its status, with the working tree unchanged
  (`git status --porcelain` showed only the deliberate `state.json` status edit). `--force`
  then succeeded, printing the incident warning naming the task and status, and producing a
  SECOND commit SHA — yet `git show <ORIGINAL-SHA>:Challenge.lean` still returned exactly the
  original bytes, and their `sha256sum` still matched the original manifest's `content_sha256`,
  confirming the bypass could not retroactively change what the original SHA points to.

## Alternatives Evaluated and Rejected

- **Amending the shared `**Goals**:` bullet block to carry statements inline**: rejected because
  `**Goals**:` bullets are prose consumed by every task type's plan-format contract, including
  non-lean ones. A change there is not additive and cannot be proven to leave non-lean plans
  untouched. A new, independently-gated section (mirroring the existing
  `## Planned Strategic Sorries` precedent, itself gated on `plan_metadata.skeleton`) leaves the
  shared bullet format completely unmodified.
- **R2 as the primary route with R1 as an enhancement**: rejected because R2 cannot serve the
  greenfield case under any framing — making it primary would mean most proof tasks (which start
  from nothing) simply have no Challenge, defeating the task's purpose.
- **Filesystem-permission-based immutability (e.g. `chmod`-ing the manifest read-only)**:
  rejected — trivially bypassed by anyone with write access to the filesystem, and provides no
  guarantee once the file has been copied or the permission changed. Git content-addressing is
  the mechanism `lean-comparator-run.sh` already trusts; reusing it costs nothing new and is
  strictly stronger.
- **A `--scope`/`--include` flag for identifier resolution**: rejected because this tool's sole
  automatic call site (`lean-challenge-observe`'s post-task observer) invokes with a fixed,
  minimal argument list, and a flag pushes the correctness decision out to every present and
  future call site — including that one and any manual invocation — instead of fixing the scope
  once, inside the tool, where every caller gets the correct behaviour for free.
- **Reading the task's own `state.json` `file_scope`**: rejected because `file_scope` is a
  descriptive field, never filesystem-validated, whose lifecycle is owned and revised
  independently of this tool. Coupling a hard-failure identifier-resolution decision to a field
  with no validation guarantee is not a sound foundation for that decision.
