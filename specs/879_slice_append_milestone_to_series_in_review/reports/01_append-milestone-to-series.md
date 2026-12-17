# Research Report: Task #879

**Task**: 879 - slice: append a milestone to a series while an earlier slice is in review
**Started**: 2026-12-17T20:40:00Z
**Completed**: 2026-12-17T21:05:00Z
**Effort**: medium (one command file, one script, one test suite; the plumbing already exists)
**Dependencies**: None
**Sources/Inputs**:
- `agent-system/extensions/git/commands/slice.md` (1422 lines, read in full across STEP 1-7)
- `agent-system/extensions/git/scripts/slice-series.sh` (1659 lines, read in full)
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` (2979 lines, structure + D9 section)
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` (maturity predicate family)
- A live git sandbox built for this research (`/tmp/claude-1000/s/023295389258/scratchpad/append-probe/repo`) in which every behavioural claim below was executed, not inferred
**Artifacts**:
- `specs/879_slice_append_milestone_to_series_in_review/reports/01_append-milestone-to-series.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The plumbing already works. No `slice-series.sh` change is needed for the happy path.**
  Executed in a live sandbox: a candidate equal to the durable document plus one slice passes
  `check` cleanly (exit 0, `assigned=2 unassigned=0 in_two_slices=0`), and
  `build --only <new-id>` builds the new slice on the locked slice's own commit
  (`base_commit=<locked commit> base_slice=<locked id>`) while leaving the locked slice's
  recorded fields byte-identical. The entire effort is therefore in `commands/slice.md` plus
  new suite cases, not in the script's git plumbing.
- **One dispatch premise is refuted by machine check.** The continue step's stated trigger
  (`next` reporting a milestone with no matching slice) does not exist and cannot be reached:
  STEP 6 never invokes `next` at all, and `ss_cmd_next` cannot report `declared=no` for a
  successor while the earlier slice is `open`. The append trigger must be a NEW
  undeclared-ready-milestone computation. See Findings > Refuted premise.
- **The candidate must be built by adding one slice to the durable document, and that is a hard
  rule, not a style preference.** `ss_check_locked_slice_paths` compares only `paths` and
  `old_path_claims`; it does **not** compare `state`, `commit`, `ref`, or `request_url`. A
  candidate that keeps a locked slice's paths but resets its `state` to `proposed` and drops its
  `request_url` passes `check` with exit 0 (executed). Writing a fresh milestone-derived draft
  over the durable path would silently erase the open request's tracking.
- **Path subtraction is mandatory and already enforced.** A new slice also claiming a locked
  slice's path refuses `24 path_in_two_slices` (executed). The subtraction in the task
  description is what makes the candidate admissible at all.
- **Full overlap is the one genuinely new hole.** A new slice whose territory is wholly claimed
  by a locked slice subtracts to zero paths; `check` then reports `files=0 lines=0` and passes,
  and `build --only` produces an **empty commit** whose tree is byte-identical to its parent's
  (executed). Nothing refuses this today. This is where a new named refusal belongs.
- **Drift is already reported and already not rebuilt**, provided the append path uses
  `build --only`. A locked `open` slice whose own paths drifted on the advanced work ref reports
  `own_path_drift=yes rebuild_due=yes`, and `build --only <new-id>` left it untouched (executed).
- Baseline suite: **164 passed, 0 failed** (`timeout 540`, foreground). The deployed `.claude/`
  copies of all three `git`-extension subjects are byte-identical to the source store, so the
  suite's `deploy-tree-first` subject resolution reads current code.

## Context & Scope

The task asks for an APPEND path so a milestone completing while an earlier one is in review can
be stacked on it, reached from two places, under one approval, without rebuilding or redeclaring
any locked slice. Research covered: the two refusal sites named in the description, the exact
admission behaviour of `ss_check_locked_slice_paths`, what `build --only` does and does not
touch, how `own_path_drift` is computed, how `next` selects, how the milestone-maturity predicate
family treats an already-cut milestone, and which files form the edit surface.

Every behavioural claim in Findings was executed against a purpose-built sandbox repository
(two milestones on a work branch, a target branch, a durable series document with one `open`
slice carrying a `request_url`), not read off the source and asserted.

## Findings

### Codebase Patterns

**The two refusal sites, as they actually stand.**

- `commands/slice.md:948-971` — STEP 5 item 1, Decision D8. Before any write it checks whether
  `specs/.orchestration/slices/<series_id>.json` exists; if so it prints the path, runs `status`,
  names every `pushed`/`open` slice with its `request_url`, states that `abandon` refuses with
  exit `33` while a request is open, and stops. This is a pure read-then-stop in the command
  file; no script code is involved, so the append arm here is a command-file branch, not a script
  change.
- `commands/slice.md:1050-1248` — STEP 6, the continue step. It runs `status`, then asks only
  what is due across seven bullets (open-selection, reviewer pool, body gate, merged marking,
  rebuild due, greenness, CI reconciliation, retarget, stale target). **It has no bullet for "a
  newly complete milestone with no declared slice", and it never calls `next`.**

**`ss_check_locked_slice_paths` (slice-series.sh:612-663) admits append — confirmed.** It reads
the durable document at `specs/.orchestration/slices/<series_id>.json` (derived from the
candidate's own `series_id`, never its input path), collects the ids whose state is
`pushed`/`open`/`merged`, and for each still-declared id compares `paths` and `old_path_claims`
as sorted arrays. A candidate declaring every locked id unchanged and one id more passes with no
special case. Executed:

```
$ slice-series.sh check candidate.json     # durable doc (m1 open) + new slice m2
OK
diff_total=2
assigned=2 unassigned=0 in_two_slices=0 not_landing=0
SLICE m1 files=1 lines=1 ... over=no reason=-
SLICE m2 files=1 lines=1 ... over=no reason=-
exit=0
```

**`build --only` already delivers requirements 3 and 4.** Executed against the same sandbox after
marking `m1` `open` with a `request_url`:

```
$ slice-series.sh build --only m2 specs/.orchestration/slices/s1.json
SLICE m2 built commit=3d878fa... ref=refs/heads/slice/s1/m2 base_commit=1593e1d... base_slice=m1
exit=0
m1 byte-identical before/after: YES
parent-of-m2 == m1.commit: YES
```

`ss_cmd_build`'s `--only` arm (slice-series.sh:1110-1113) skips every other slice by one early
`continue` placed before parent resolution, the overlay, the compare-and-swap, the per-slice jq
update, and `ss_write_pr_body_if_absent` — so a locked slice is untouched including its body
file. The stacking in requirement 4 comes free from `ss_resolve_unmerged_base`
(slice-series.sh:1004-1059) via the existing `depends_on` edge; no new base resolution is needed.

**A plain `build` (no `--only`) would violate requirement 3.** `ss_cmd_build` rebuilds every
non-`merged` slice each invocation ("re-derive, never rebase"), so an `open` slice is rebuilt by
a bare `build`. The append arm must therefore use `build --only <new-id>` specifically. The
existing suite already proves a bare rebuild of an `open` slice is legal and path-preserving
("D9 does not block the shipped base-move rebuild"), so this is a choice the append arm must
make explicitly, not something the script will enforce for it.

**`own_path_drift` is already correct for append.** `ss_cmd_status` (slice-series.sh:1357-1361)
sets `own_path_drift=yes` when a non-merged slice with a local commit fails
`ss_slice_content_matches_work_ref` — a content comparison of the slice's own declared paths
between its built commit and the **live** work ref. Executed after a third commit touched a path
`m1` claims:

```
STATUS m1 state=open ... merged=no rebuild_due=yes own_path_drift=yes base_slice=- base_state=resolved
STATUS m2 state=built ... merged=no rebuild_due=no own_path_drift=no base_slice=m1 base_state=resolved
```

and a subsequent `build --only m3` left both `m1` and `m2` untouched.

**The work ref already tracks the live tip; requirement 3's commit advance is bookkeeping.**
`ss_resolve_work_ref_commit` (slice-series.sh:341-352) resolves `work_ref.name` LIVE first and
falls back to `work_ref.commit` only when the name does not resolve. `work_ref.commit` is written
by nothing in `slice-series.sh`, and `commands/slice.md` never mentions it. So every figure the
append path reads — the diff, the drift verdict, the overlay — is already against the advanced
tip with no action at all. Advancing the recorded `work_ref.commit` improves the accuracy of the
name-unresolvable fallback and makes the document self-describing; it changes no behaviour while
the branch exists. State this plainly in the implementation rather than implying the advance is
what makes append see the new content.

**The milestone-maturity predicate family does not distinguish "ready and already cut".**
`repo-level-declarations.md:491` records predicate 1 ("ready to cut") as "Dispatched AND every
declared member done AND no declared member `partial`/`blocked`. `closed` is deliberately never
required." Nothing marks a milestone `closed` when its slice opens or merges
(`progress.status` is written only through `/roadmap`'s own path; `milestone_maturity_candidate`
and `roadmap_entries_lib` only read it). Consequence: in the append scenario
`milestone_maturity_candidate` still returns the EARLIER, already-open milestone as the
candidate, and `milestone_maturity_evaluate` still returns `ready` for it. STEP 1 would print
`milestone   <earlier-id> is ready to cut` — naming the wrong milestone. The append arm needs a
predicate the family does not currently contain: **ready AND not declared in the in-flight
series document**. It is a filter over the existing predicate 1, applied per candidate rather
than to the first candidate only, and it belongs in `commands/slice.md` beside the existing
`milestone_maturity_evaluate` calls, not as a fourth library predicate — adding one to
`milestone-maturity-lib.sh` would need its own row in that standard's comparison table and its
own forbidden-substitution entry, which is more surface than a one-line set difference deserves.

### Refuted premise (machine-checked)

The description states the continue path "does not help: when `next` answers `declared=no` for
the new milestone it stops and says a fresh STEP 4 draft is needed". Two independent reasons this
is not the state of the code:

1. **STEP 6 never runs `next`.** `grep -n 'slice-series.sh next' commands/slice.md` returns
   exactly one line, 973, inside STEP 5 item 2. The `declared=no` branch quoted in the
   description is STEP 5's, reachable only on a fresh approval, never on a continue invocation.
2. **`ss_cmd_next` cannot report the successor while the earlier slice is open.** Executed, three
   variants over the same document:

   | Document / milestone-layer state | `next` output |
   |---|---|
   | `m1` `open` in doc, `m1` and `m2` both non-closed | `NEXT m1 declared=yes state=open` |
   | `m1` `merged` in doc, both non-closed | `NEXT m2 declared=no state=-` |
   | `m1` `open` in doc, `m1` **closed** in the milestone layer | `NEXT m1 declared=yes state=open` |

   The milestone walk (slice-series.sh:1420-1437) returns at the FIRST non-closed milestone that
   is not `merged` in the document, which in the append scenario is the open slice itself. Closing
   the earlier milestone does not help either: the document's slice ids then match no open
   milestone id, `any_milestone_match` goes `no`, and the series-order fallback
   (slice-series.sh:1443-1457) reports the first non-merged slice in array order — the same open
   slice.

**Consequence for the build.** Requirement 1's continue-step entry point cannot be an
"offer append in place of the refusal" edit to an existing `declared=no` branch, because there is
no such branch on that path and `next` will never produce that answer under the append
precondition. It must be a new STEP 6 bullet computing the undeclared-ready-milestone set
directly. Two viable shapes, in order of preference:

- **(preferred) Compute it in `commands/slice.md`.** STEP 6 already has the durable document in
  hand and STEP 1 already sources `milestone-maturity-lib.sh`. The bullet enumerates
  `roadmap_milestones` in array order, skips `closed`, keeps those `milestone_maturity_evaluate`
  returns `ready` for, and subtracts every id the durable document already declares. No script
  change, no new subcommand, no new exit code — and it leaves `next`'s contract and its single
  existing caller untouched.
- **(alternative) A seventh `slice-series.sh` subcommand.** The script's header declares
  "SUBCOMMANDS (exactly six; any other argument, including none, is a named refusal)", so a
  seventh is a documented, testable addition rather than a smuggled one. It buys a reusable
  read-only report at the cost of a new surface, a new header block, a new usage line, and
  touching the un-head-ed `milestone_maturity_candidate` twin's rationale (Decision D7 forbids
  sourcing that library from the script). Not recommended unless a second consumer appears.

Changing `ss_cmd_next` itself is the one option to avoid: it answers a different question (the
single next slice to build) for an existing caller whose `declared=yes`/`declared=no`/silent
three-way branch is asserted by the suite.

### The locked-state reset hazard (new, not in the description)

`ss_check_locked_slice_paths` compares `paths` and `old_path_claims` only. Executed: a candidate
that keeps a locked `open` slice's `paths` identical but rewrites it to
`{id,title,paths,depends_on,over_bar_reason,state:"proposed"}` — dropping `commit`, `ref`,
`base_commit`, `base_slice`, and `request_url` — passes `check` with exit 0.

Were such a document written to the durable path, the consequences compound: `abandon` would no
longer refuse with exit `33` (its refusal keys on a recorded `request_url` or a resolvable remote
ref), STEP 6's eligible-to-open set would recompute from scratch, and the CI tracker's record
would go `stale`. This is the mechanical reason requirement 2's "the candidate is the durable
document plus one slice" must be implemented as a jq add over the durable document's own bytes,
never as a milestone-derived redraft that happens to agree on paths. A milestone-derived draft
in the append scenario produces exactly the resetting shape, because STEP 4's drafter emits
`state: "proposed"` for every slice it declares.

Whether to additionally extend refusal `29` to cover a locked slice's `state`/`request_url`/
`ref`/`commit` is a judgement call for planning. Arguments: it closes the hole for every caller
rather than for the append arm alone, and it is a natural reading of Decision D9's own stated
purpose ("an outstanding review is what this decision protects"). Against: it widens an exit code
the DONE WHEN clause requires to "keep its meaning for every existing caller", and the existing
suite asserts `29` on path/old_path_claims grounds specifically. A separate named code is the
safer shape if this is taken on.

### Disclosing a path both milestones claim (requirement 2)

The subtraction makes the shared path stay with the earlier slice. Its later content therefore
reaches review through the earlier slice's own rebuild — `own_path_drift=yes` on that slice,
remedied by STEP 6's existing rebuild-due bullet running `build --only <locked-id>` and printing
`/please push ... --force-with-lease` — and not through the new slice at all. The reviewer of the
new request will not see it.

The disclosure has a natural, already-existing home: STEP 4's proposal table is printed above the
approve question, and every one of its six fixed lines is always printed with zeros shown as
zeros. Add one append-only line in the same shape, listing each shared path with the locked slice
that keeps it, plus one sentence stating that its later content reaches review through that
slice's rebuild. The figures are mechanically derivable from data the arm already has (the new
milestone's derived territory, intersected with each locked slice's declared `paths`, via the
same `_ss_path_matches_glob` semantics) — no new script call is needed. Print it before approval,
which is what the DONE WHEN clause asks for.

There is a second-order consequence worth naming to the operator in the same block: if the shared
path drifted, the locked slice is `rebuild_due=yes` and pushing the rebuild requires
`--force-with-lease` on a branch that is already under review. That is the operator's call, and
STEP 6 already prints that line; the append arm's contribution is making the connection visible
before approval rather than after.

### Full overlap: the one hole needing a refusal

A new milestone whose derived territory is wholly claimed by locked slices subtracts to an empty
`paths` array. Executed:

- `check` passes, printing `SLICE m3 files=0 lines=0 bar_files=30 bar_lines=1500 over=no reason=-`.
  `glob_empty` (25) cannot fire, because an empty `paths` array contributes no glob entry to the
  zero-hit scan.
- `build --only m3` succeeds and writes a commit whose tree is byte-identical to its parent's —
  verified by comparing `rev-parse <commit>^{tree}` with `rev-parse <commit>^^{tree}`.

So the append arm would happily open a pull request with no changes. The right disposition is a
pre-approval stop in the command file naming the locked slice(s) that claim every path, with the
remedy stated (the new milestone's content reaches review through those slices' rebuilds; there
is nothing to append). A script-level refusal for an empty-`paths` slice is tempting but would
change `check`'s behaviour for every existing caller and risks catching a legitimately empty
declaration elsewhere; a command-file stop is the proportionate placement. If planning prefers a
mechanical guard, make it a new exit code rather than widening `25`.

### A further case the description does not cover

If the series' last unmerged slice is itself still `proposed` (never built — reachable if a prior
append was approved but the build failed, or if a slice was drafted and left), the new slice's
`depends_on` names a slice with no `commit`, and `ss_resolve_unmerged_base` returns `waiting`.
`build --only` then prints `SLICE <new> waiting unmerged_depends_on=<id>` and continues without
building — exit 0, no refusal, no ref. The append arm should either pick the last unmerged slice
that HAS a commit, or disclose the `waiting` outcome rather than letting an exit-0 run read as a
successful append.

### Generated/Derived Companion Surfaces

- **The deployed `.claude/**` mirror** is the one generated surface the anticipated edits force
  stale. Owner: `scripts/deploy-headless.sh`; gate: `verify-deploy.sh` (named in the task's DONE
  WHEN). Every file is wholly regenerated from the source store; no hand-authored sub-region
  survives. Bounded-wait idiom required: `timeout 540 bash .claude/scripts/deploy-headless.sh`
  with the Bash tool `timeout` parameter raised to 600000. Verified at research time that the
  deployed copies of `commands/slice.md`, `scripts/slice-series.sh`, and
  `scripts/tests/test-slice-series.sh` are byte-identical to the source store, so the suite's
  `deploy-tree-first` subject resolution currently reads current code; the ambient
  deploy-freshness notice names `core` as stale, not `git`.
- **`extensions/git/index-entries.json`** is hand-authored, and its `/slice`-related entries cover
  only `contracts/slice-greenness-check.md` and `contracts/slice-ci-tracker.md`. If the append
  work adds a contract file, that file needs its own hand-authored entry; editing `slice.md` or
  `slice-series.sh` alone forces no index change.
- **`.claude-extensions.json` declares no `coupled_generated_surfaces` array**, so the advisory
  trigger-glob consult is a no-op in this repository.
- No other generated companion surface was identified: `specs/ROADMAP.md` is generated from
  `roadmap_milestones` but nothing here writes those entries, and `specs/TODO.md` is generated
  from `state.json` by the ordinary lifecycle.

### External Resources

None consulted. Every question this task raises is answerable from this repository's own code,
and the sandbox probe answered the behavioural ones directly, which is strictly better evidence
than any external source could supply. No web search was run.

## Recommendations

1. **Build the append candidate as a jq add over the durable document's own bytes.** Read
   `specs/.orchestration/slices/<series_id>.json`, append one slice object, write the result to a
   throwaway candidate path, `check` it. Never write a milestone-derived draft over the durable
   path — it passes `check` while silently resetting the locked slice's `state` and dropping its
   `request_url` (executed above).
2. **Derive the new slice's `paths` by subtraction, from
   `milestone_maturity_member_file_scope "$state_file" "$archive_file" "<new milestone id>" <target> ${work_ref}`
   less every path any `pushed`/`open` slice claims**, matched with the same trailing-slash and
   shell-glob semantics `_ss_path_matches_glob` uses, so a directory-shaped locked entry
   subtracts everything beneath it. Without the subtraction the candidate refuses `24` (executed);
   with a mismatched glob semantics it would subtract too little and refuse `24` anyway, or
   subtract too much and leave a path unassigned (`23`).
3. **Reach the continue-step entry point through a new STEP 6 bullet, not through `next`.**
   Enumerate `roadmap_milestones` in array order, skip `closed`, keep the ids
   `milestone_maturity_evaluate` returns `ready` for, subtract every id the durable document
   declares; offer append for the first remaining id. Leave `ss_cmd_next` and its single existing
   caller untouched.
   *Mechanical-rule disclosure*: this recommendation changes which milestone the command treats
   as the cut subject, and its soundness depends on how this repository's live
   `roadmap_milestones` array responds. Run against the live `specs/state.json` at research time:
   `milestone_maturity_candidate` returns the first non-`closed` entry regardless of whether a
   slice already exists for it, and nothing in `specs/.orchestration/slices/` was present in this
   tree to subtract against (no series is currently in flight), so the subtraction is a no-op on
   today's corpus and the proposed rule reduces to today's behaviour here. The rule's effect is
   therefore unobservable in this repository's present state and will first bite on the next
   in-flight series — an argument for covering it with suite fixtures rather than relying on a
   live run to reveal a regression.
4. **Reach the STEP 5 entry point by replacing the D8 read-then-stop's terminal STOP with a
   branch**: when the existing durable document's locked slices are each still declared with
   byte-identical `paths` and `old_path_claims` in the fresh draft, and the draft adds exactly one
   id, offer append; otherwise print today's refusal unchanged. Keep the existing printed
   diagnosis (the path, `status`, each locked slice's id/state/`request_url`, the exit-`33`
   consequence) on both branches — on the append branch it is the "locked slices as context" that
   requirement 5 asks the approval prompt to show.
5. **Build with `build --only <new-id>`, never a bare `build`.** This is what makes requirement 3
   true; a bare `build` would re-derive every non-`merged` slice including the open one.
6. **Reuse STEP 4's existing proposal table and its single `AskUserQuestion`.** Render the locked
   slices as ordinary rows (they are in the candidate document, so `check` prints their figures
   already), mark the new slice as the only change, add the shared-path disclosure line, and keep
   the four-option array as-is. Do not add a second question anywhere in the arm — STEP 4 already
   states that prohibition for its own fifth option.
7. **Stop before approval on full overlap**, naming the locked slice(s) that claim every path.
   `check` passes and `build --only` writes an empty commit otherwise (executed).
8. **Advance `work_ref.commit` to the tip the new slice is cut from** as part of the candidate
   construction, and say in the implementation that this is fallback accuracy and
   self-description, not what makes append see the new content — `work_ref.name` already resolves
   live and `work_ref.commit` is consulted only when it does not.
9. **Suite cases** in `scripts/tests/test-slice-series.sh`, following the existing D9 section's
   `install_durable_doc` convention: (a) append happy path — `check` passes, `build --only`
   stacks on the locked commit, locked fields byte-identical; (b) a draft changing a locked
   slice's paths still refuses `29`; (c) a draft dropping a locked `open` id still refuses `29`;
   (d) drift — locked slice reports `own_path_drift=yes` and `build --only <new>` leaves it
   untouched; (e) overlap refuses `24`; (f) full overlap, pinning whatever disposition item 7
   chooses; plus static checks over the new `slice.md` arms in the same `grep -n "$CMD"` style the
   file already uses throughout. Cases (a)-(e) are each already executed in the research sandbox,
   so they are transcriptions of observed behaviour rather than guesses.
10. **Redeploy and gate**: `timeout 540 bash .claude/scripts/deploy-headless.sh` then
    `verify-deploy.sh`, with the Bash tool `timeout` parameter at 600000.

## Decisions

- **The sandbox probe is the evidence of record for every behavioural claim here.** The dispatch's
  own Recorded Starting Position warns that no premise was independently re-verified; rather than
  reason from the source text, each load-bearing claim was executed. This is why the refuted
  premise and the locked-state-reset hazard surfaced at all.
- **`commands/slice.md` carries the append arm; `slice-series.sh` is unchanged for the happy
  path.** The script already does everything requirements 2-4 ask for. Recommending a script
  change where none is needed would widen the blast radius against a DONE WHEN clause that
  demands exits 29 and 33 keep their meanings.
- **`ss_cmd_next` is left alone.** It answers a different question for an existing caller whose
  three-way branch the suite asserts.
- **The new predicate (ready AND undeclared) lives in the command file, not in
  `milestone-maturity-lib.sh`.** A fourth library predicate would need a row in
  `repo-level-declarations.md`'s comparison table and its own forbidden-substitution entry; a
  one-line set difference at the call site does not earn that.
- **The empty-slice disposition is left to planning**, with a command-file stop recommended and
  the script-refusal alternative costed. The tradeoff is genuinely a judgement about blast radius,
  not a fact research can settle.

## Risks & Mitigations

- **Risk**: an implementation writes the milestone-derived draft over the durable path, passing
  `check` while erasing the open request's `state`/`request_url`. This is the single most damaging
  mistake available here and `check` will not catch it.
  **Mitigation**: construct the candidate by jq-adding to the durable document; assert in the
  suite that the locked slice's full record (not just `paths`) is byte-identical after the arm.
- **Risk**: the append arm calls bare `build`, rebuilding the open slice and moving its ref out
  from under its reviewer.
  **Mitigation**: `--only` in the command text; a suite case asserting the locked slice's
  `commit` and `ref` are unchanged after the append build.
- **Risk**: glob-semantics mismatch in the subtraction (a locked `dir/` entry not subtracting
  paths beneath it), producing a `24` refusal that reads as a data-quality problem.
  **Mitigation**: mirror `_ss_path_matches_glob`'s trailing-slash normalization exactly; cover a
  directory-shaped locked entry in the overlap suite case.
- **Risk**: the new predicate silently regresses to today's behaviour and nobody notices, because
  this repository has no in-flight series to exercise it (measured; see Recommendation 3).
  **Mitigation**: fixture-based suite coverage, not a live run.
- **Risk**: STEP 6 is already long and bullet-dense; another bullet may be missed at read time.
  **Mitigation**: place the append bullet first among "what is due" — it is the only one that can
  add a slice, and the operator's stated direction makes it the expected next action when a
  milestone completes.

## Context Extension Recommendations

- **Topic**: the `slice-series.sh` series-document model and its refusal taxonomy.
  **Gap**: `index-entries.json` indexes contracts for `slice-greenness` and `slice-ci-tracker`
  but none for `slice-series.sh` itself, even though its 230-line header carries the schema,
  the six-subcommand contract, and the full exit-code table that `commands/slice.md` depends on
  throughout. A reader must open a 1659-line script to learn what exit `29` protects.
  **Recommendation**: a `context/contracts/slice-series.md` in the `git` extension, with its own
  `index-entries.json` entry, summarizing the schema, the six subcommands, the exit-code table,
  and Decision D9's scope — specifically including what D9 does NOT compare, which this research
  found is load-bearing and is recorded nowhere outside the function's own body.
- **Topic**: the "ready and already cut" distinction in the milestone-maturity predicate family.
  **Gap**: `repo-level-declarations.md`'s comparison table states that predicate 1 deliberately
  never requires `closed`, but does not say what follows — that an already-cut, in-review
  milestone keeps resolving as the ready candidate, so any consumer wanting "ready and not yet
  cut" must subtract the in-flight series' declared ids itself.
  **Recommendation**: add that consequence to `## The Maturity Predicate`'s own section as a named
  caveat, once the append arm establishes the first consumer that needs it.

## Appendix

**Sandbox probe** (`/tmp/claude-1000/s/023295389258/scratchpad/append-probe/repo`): a git repo on
branch `basework` with sibling `featwork`, carrying `m1/a.txt` (milestone one), then `m2/b.txt`
(milestone two), then a third commit touching `m1/a.txt` (the drift fixture). Scripts installed in
deployed shape (`.claude/scripts/`) from the source store. Probes run, in order: first build;
mark `m1` `open` + `request_url`, install as durable; append candidate `check`;
`build --only m2`; overlap `check`; empty-paths `check` and `build --only m3`; `status` under
drift; locked-state-reset `check`; three `next` variants.

**Commands of record**
```
slice-series.sh build doc.json
slice-series.sh check candidate.json                     # append: exit 0
slice-series.sh build --only m2 specs/.orchestration/slices/s1.json
slice-series.sh check ov.json                            # overlap: exit 24 path_in_two_slices
slice-series.sh check empty.json                         # empty paths: exit 0, files=0 lines=0
slice-series.sh build --only m3 ...                      # empty commit, tree == parent tree
slice-series.sh status specs/.orchestration/slices/s1.json
slice-series.sh check reset.json                         # locked-state reset: exit 0 (hole)
slice-series.sh next one.json | merged.json               # three variants, table above
timeout 540 bash agent-system/extensions/git/scripts/tests/test-slice-series.sh
                                                         # 164 passed, 0 failed
```

**References**
- `agent-system/extensions/git/commands/slice.md` — STEP 1 (admission, candidate), STEP 2
  (in-flight detection, target), STEP 4 (plan lookup, drafter, proposal table,
  `AskUserQuestion`), STEP 5 item 1 (D8), item 2 (`next` branch), STEP 6 (continue step), STEP 7
  (forge calls)
- `agent-system/extensions/git/scripts/slice-series.sh` — header schema and exit table (lines
  1-245), `_ss_path_matches_glob` (384), `ss_check_assignment_and_globs` (412),
  `ss_check_locked_slice_paths` (612), `ss_slice_diff_entries` (817), `ss_overlay_slice_tree`
  (850), `ss_resolve_unmerged_base` (1004), `ss_cmd_build` (1078), `ss_cmd_status` (1258),
  `ss_cmd_next` (1388)
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` —
  `milestone_maturity_candidate` (228), `milestone_maturity_evaluate` (237),
  `milestone_maturity_member_file_scope` (378)
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — "The Milestone
  Maturity Predicate Family" (477)
