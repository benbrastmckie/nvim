#!/usr/bin/env bash
# git-commit-scoped.sh — the single sanctioned implementation of the scoped-commit contract.
#
# Every commit site in the dispatch pipeline previously staged narrowly (targeted `git add`) but
# then committed with a BARE `git commit`, which commits the ENTIRE shared index rather than just
# the paths staged — so a concurrently-dispatched agent's staged-but-uncommitted work got swept
# into whichever agent committed next. This script closes that defect for every caller, and
# additionally serializes the git add + git commit pair through the specs/.commit-lock/ mutex (see
# scripts/task-lock.sh's commit-acquire/commit-release verbs and
# context/patterns/task-lock.md's Scope-Mutex CLI section) so path-scoping alone does not simply
# convert misattribution into an `index.lock` commit-failure race under true concurrency.
#
# Usage:
#   git-commit-scoped.sh --message <msg> --session <session_id> \
#       [--honest-index-rows <task_number>] [--task <task_number>] -- <pathspec>...
#
# --task <task_number>: opt-in (empty-value-skips-flag, like --honest-index-rows). When given,
# consults the cycle-scoped contended-path manifest (orchestrate-cycle-plan.sh's
# build_contended_manifest, specs/.contention-manifest/*.json) for each POSITIVE pathspec entry.
# A path NOT listed in any manifest proceeds exactly as before -- this is the common case and is
# byte-identical to a caller that omits --task entirely. A listed path is claimed via
# task-lock.sh's claim-acquire/claim-release (a first-claim lease per declared manifest path,
# specs/.contention-claims/<path>) BEFORE any git add is attempted: unclaimed -> claim, stage,
# commit, release; claimed by this same task -> proceed (re-entrant); claimed by another live
# task -> REFUSE before any git add, with nothing staged, naming the path, the holding task, and
# the release condition (the holder's own commit or its claim's staleness timeout) -- direct the
# caller to defer that path and re-sequence, never to widen the pathspec or force it. FAILS OPEN
# unconditionally: --task absent, a missing/unreadable/malformed manifest, or any error inside
# this check proceeds with today's behavior (plus a stderr notice for the error case) -- a
# concurrency guard must never be the reason an agent cannot commit at all. See the working-tree/
# build isolation posture decision record's Option 3(ii) for the full rationale.
#
# <msg> is the commit body WITHOUT the trailing "Session: ..." line — this script appends
# "\n\nSession: <session_id>\n" itself, so every call site gets an identical session-line
# convention without repeating it.
#
# <pathspec>... is one or more git pathspecs, exactly as would be passed to `git add`/`git commit
# --`. At least one POSITIVE (non-`:(exclude)...`) entry is required — see the V3 safety gate
# below. When any positive entry looks like a task directory (`specs/{NNN}_{slug}/`), the
# canonical ephemeral-runtime-file CANDIDATE set from context/standards/git-staging-scope.md is
# considered for that directory, so callers no longer need to spell out (or risk forgetting)
# `ephemeral_excludes` by hand. Each candidate is injected as an explicit `:(exclude)...` pathspec
# entry only when `git check-ignore` reports it is NOT already covered by `.gitignore` — see the
# injection loop below for why an unconditional injection is unsafe.
#
# --honest-index-rows <task_number>: when given, runs the same staged-vs-HEAD
# `specs/state.json` comparison `orchestrator-postflight.sh`'s Stage 9b previously ran inline,
# appending "Also carries current index rows for tasks: N, M" to the commit message when the
# staged state.json also carries OTHER tasks' current rows. Entirely failure-tolerant: any error
# (missing HEAD ref on a first commit, unparseable JSON, no staged state.json) omits the addendum
# and falls through to the plain message — this must never break a commit.
#
# Exit codes:
#   0 - commit created
#   1 - "nothing to commit" (identical to a bare `git commit`'s own exit code — V4); non-blocking,
#       matches every call site's existing `|| echo "Note: Nothing to commit..."` fallback. Also
#       emitted by the V14 pre-V3 decision below (every surviving positive pathspec was an
#       already-landed deletion, case 4) and reached via the ordinary post-commit path whenever an
#       already-landed deletion coincides with a no-diff survivor — see V14 below for why this is
#       the correct code rather than V6's 4. Reserved exclusively for this benign, routine no-op
#       shape — a genuine commit refusal or failure (even after the bounded index.lock retry)
#       takes exit code 10 instead, never this code; see 10 below.
#   2 - usage error, the V3 degenerate-pathspec refusal (exclude-only list; refused before any
#       git add/commit), or git add left one or more staged paths genuinely unstaged (verified
#       against the index, not inferred from git add's exit code — see V7)
#   3 - contended-path refusal (V5, --task only): a positive pathspec entry is listed as
#       contended in the cycle manifest AND currently claimed by ANOTHER live task. Refused
#       before any git add; nothing staged. Never emitted when --task is omitted.
#   4 - the V6 refusal below: one or more positive pathspecs were dropped — as genuinely
#       unmatched (V2 case 3), as out-of-repository (V9), OR as outside the dispatching task's
#       declared file_scope (V10) — AND the commit attempt produced no commit (exit code 1,
#       "nothing to commit"). `dropped_pathspecs` carries all three drop reasons undifferentiated
#       for this gate's purposes; V9 and V10 drops are additionally recorded in their own
#       `out_of_repo_dropped`/`containment_dropped` arrays so the exit-6/exit-7 decisions below
#       can tell them apart when a commit DID succeed. Non-blocking under every current caller's
#       `cmd || echo "WARN: ... (non-blocking)"` idiom (bash's `A || B` yields B's exit status
#       regardless of A's own code), so this is observability, not an enforcement change — see V6
#       below. An already-landed deletion (V2 case 4 / V14 below) is deliberately NEVER mirrored
#       into `dropped_pathspecs`, so it can never, by itself or alongside a no-diff survivor,
#       trigger this code — see V14 below for the incident this avoids.
#   5 - the V8 refusal below (new in this change): a commit WAS created (commit_exit was 0) but
#       one or more named positive pathspecs did not land in HEAD as intended. Dedicated and
#       never folded into commit_exit, because the defining feature of this defect is that
#       commit_exit is 0 — see V8 below.
#   6 - the V9 decision below: a commit WAS created (commit_exit was 0) and one or more positive
#       pathspecs were dropped as out-of-repository. Observability, not a refusal — the valid
#       paths already committed successfully; see V9 below. Takes precedence over 7 below: an
#       invocation tripping both V9 and V10 reports 6, never 7.
#   7 - the V10 decision below: a commit WAS created (commit_exit was 0) and one or more positive
#       pathspecs were dropped as outside the dispatching task's own declared file_scope.
#       Observability, not a refusal — the valid paths already committed successfully; see V10
#       below. Never emitted when --task is omitted, nor when V9 also fired for the same
#       invocation (6 keeps precedence by placement). The all-dropped shape stays exit 2 (V3,
#       above) and the survivors-but-no-commit shape stays exit 4 (V6, above) — reaching 7
#       requires commit_exit to already be 0.
#   8 - the V13 all-ignored decision below: every surviving positive pathspec was dropped as
#       gitignored (a repository whose specs/ tree is wholly or partly gitignored, consulted via
#       scripts/lib/specs-ignore-lib.sh), AND no OTHER drop reason contributed, AND no positive
#       entry survives in filtered_pathspecs. Observability, not a staging failure — this is the
#       repository's OWN configuration, not a defect — and deliberately distinct from both V3's
#       exit 2 (a genuine degenerate-pathspec refusal) and V6's exit 4 (a drop whose cause is
#       ambiguous): a V13 drop's cause is definitively known and definitively benign. Evaluated
#       BEFORE the V3 post-filter gate above, since the all-ignored shape would otherwise reach
#       V3 first and be misreported as that same failure-flavoured refusal. No git add or git
#       commit is attempted. A no-`--task` invocation also appends one `specs/events.jsonl`
#       deviation line via v13_record_skip_event; a `--task`-bearing invocation deliberately does
#       not (its caller owns the task-local record).
#   9 - the V13 partial-ignore decision below: a commit WAS created (commit_exit was 0) and one
#       or more positive pathspecs were dropped as gitignored. Observability, not a refusal — the
#       valid paths already committed successfully. Placed AFTER the V10 decision above, giving
#       the precedence chain 6 (V9) > 7 (V10) > 9 (V13) by the same precedence-by-placement
#       convention V9 and V10 already use relative to each other. Requires commit_exit to already
#       be 0; the all-ignored shape (nothing survives to commit) stays exit 8 above instead. A
#       no-`--task` invocation also appends one `specs/events.jsonl` deviation line via
#       v13_record_skip_event; a `--task`-bearing invocation deliberately does not (its caller
#       owns the task-local record).
#   10 - genuine commit failure: the commit attempt was refused or failed (a pre-commit hook
#        refusing the attempt is the most likely cause) and no commit was created — the ERROR:
#        branch at the bottom of this script, distinct from exit 1's benign nothing-to-commit
#        shape. BLOCKING: a caller must treat this as a real failure, never dismiss it as the
#        routine no-op exit 1 represents.
#   11 - the V15 refusal below: a staged added line (within this invocation's own declared
#        pathspec set) carries an unexempted task-number citation or a BLOCKING record-
#        versioning violation, per check-staged-citations.sh, OR that scanner itself could not
#        run cleanly (its own exit 2). Refused BEFORE any commit attempt — distinct from every
#        other code above, which all concern pathspec staging outcomes rather than content.
#   12 - the V16 refusal below: the fully-constructed commit MESSAGE (not the staged diff V15
#        scans) violates a BLOCKING rule of context/contracts/scribe-prose.md section 1 (subject
#        shape, subject length, the Session: trailer's format-if-present, or an attribution
#        trailer's format-if-present), per scripts/lib/scribe-prose-patterns.sh, OR that
#        library itself could not be sourced. Refused BEFORE any commit attempt, exactly like
#        V15 above but scanning the message text instead of the diff content.
#
# Safety gates (empirically discovered; see specs/908_.../reports/02_commit-site-inventory.md):
#   V2 - an unmatched path in the commit pathspec aborts the WHOLE commit in bare git. This
#        script instead classifies each positive pathspec into FIVE outcomes (a fourth, V9, and
#        a fifth, V14's case 4, were added after the original three below — see each entry's own
#        note for why it must be evaluated BEFORE outcome (1), or in V14's case before (3)): (1)
#        matched --
#        present on disk or already tracked, added and committed as before; (2) an
#        already-staged deletion -- absent from both the working tree and the index but present
#        in HEAD (a `git rm`, or the delete half of a `git mv`), which is committed via
#        `git commit --` but deliberately withheld from `git add` (a single all-or-nothing call
#        that would otherwise exit 128 and abort staging for every other path in the same
#        pathspec set); (3) genuinely unmatched -- neither on disk, tracked, nor in HEAD, and no
#        commit anywhere in this branch's own history ever touched it either -- DROPPED with a
#        loud warning exactly as before, never passed through to git add/git commit; or (4) an
#        already-landed deletion (V14) -- also absent from disk, the index, and HEAD, but with
#        at least one commit in this branch's own history that did touch it, meaning its removal
#        is already fully committed rather than never having existed -- dropped with a quiet NOTE
#        and excluded from both git add/git commit, same as (3), but never counted as an
#        ambiguous drop by V6. A staged deletion whose path is NOT named in the caller's pathspec
#        list at all (out-of-scope) is left out of the commit silently, uniformly with every other
#        out-of-scope change type -- see context/standards/git-staging-scope.md's
#        "under-stage, never over-stage" fail-safe direction; no refuse logic is added for this
#        case.
#   V3 - an exclude-only pathspec list commits EVERYTHING except the excluded paths — wider than
#        a bare commit, not narrower. This script refuses outright (no git add, no commit) if the
#        pathspec list contains zero positive entries, both before and after V2 filtering (since
#        filtering itself can produce a degenerate list).
#   V5 - explicit-path staging alone does not protect against CONCURRENT same-file dispatch: two
#        tasks can each stage only their own paths, correctly and narrowly, and still bleed into
#        each other's commit when both touch the SAME file in the SAME shared working tree (see
#        the working-tree/build isolation posture decision record's mode-1b finding). --task
#        opts a caller into the fix: a per-path first-claim lease consulted against the
#        cycle-scoped contention manifest before any git add is attempted.
#   V6 - a PARTIAL pathspec drop (some, not all, positive entries hit V2 case 3) is indistinguishable
#        from the ordinary, benign "nothing changed" no-op once the survivors themselves carry no
#        diff: both shapes land on `git commit`'s own exit 1 ("nothing to commit"), and the one
#        difference -- a WARN line on stderr -- is not inspected by any current caller. (V3 above
#        already refuses the OTHER half of this gap, where EVERY positive pathspec drops; V6
#        covers what V3 does not.) This script refuses to report that ambiguous outcome as plain
#        "nothing to commit": when at least one pathspec was dropped as genuinely unmatched AND
#        the commit attempt produced no commit, it exits `4` with a loud ERROR naming every
#        dropped path, instead of falling through to the generic NOTE. The predicate deliberately
#        does NOT try to distinguish "nothing to commit" from "git commit genuinely failed" by
#        parsing commit output -- both sub-cases are already nonzero and already swallowed
#        identically by every current caller, so splitting them buys nothing and adds a
#        dependency on git's own wording. See context/standards/git-staging-scope.md for the
#        recorded caller-escalation residual: no caller branches on this exit code today.
#   V7 - `git add`'s own exit code is unreliable in BOTH directions for a positive pathspec naming
#        a path that is TRACKED but whose path matches a `.gitignore` rule via a parent-directory
#        pattern: git prints "The following paths are ignored by one of your .gitignore files"
#        and exits 1 while CORRECTLY STAGING the file — a false negative, not a failure. `git
#        check-ignore -q` cannot detect this case either: it is index-aware and reports "not
#        ignored" for exactly these tracked paths, directly contradicting `git add`. This script
#        therefore trusts neither signal; it captures `git add`'s output and exit code without
#        branching on them, then verifies ACTUAL INDEX STATE per positive pathspec: present in
#        `git ls-files` and no residual `git diff` against the working tree. A path that fails
#        either check is genuinely unstaged (e.g. the sibling out-of-repo-pathspec hard failure,
#        which stages nothing and must keep refusing) and aborts the commit exactly as before; a
#        path that passes both checks is accepted even if `git add` exited nonzero, with a stderr
#        NOTE naming the tolerated case so it is never silent.
#        SECOND ACCEPTED SHAPE -- the fully-staged deletion: the index-presence half of that
#        verification is NOT universal, because a positive pathspec whose every tracked file
#        `git add` just staged as DELETED is correctly absent from `git ls-files` afterwards. The
#        source half of a directory move has exactly this shape (an archival pass that `mv`s a
#        task directory and names both the old and the new path in one call), and the index it
#        produces is already exactly right -- `git status` shows the rename staged -- so refusing
#        it rejected a correct commit. Such a pathspec is therefore accepted, under a predicate
#        narrow enough that no genuine failure slips through: absent from the working tree, HEAD
#        resolvable, and `git diff --cached HEAD -- <path>` exiting EXACTLY 1 (a staged change
#        exists). Exit 0 (nothing staged there -- a genuine drop) and any code above 1 (git
#        errors, notably the 128 of an out-of-repo pathspec) both keep refusing. This acceptance
#        can only ever convert a false refusal into a commit: it is unreachable whenever the
#        index still holds an entry for the pathspec, which is the only state in which a real
#        add failure leaves a path behind. Residual blind spot, deliberate and
#        unchanged from pre-existing behavior: a single newly-created, ignore-matched file swept
#        up IMPLICITLY inside a directory pathspec that also covers other already-tracked files is
#        not independently verified by this per-positive-pathspec loop (the directory entry itself
#        is what is checked) — the same "an ignored path swept up implicitly is silently skipped"
#        behavior already documented in context/standards/git-staging-scope.md, not a gap
#        introduced here.
#   V8 - a named, matched, non-ignored positive pathspec (V2 case 1 -- present on disk or already
#        tracked, correctly staged by V7's own standards) can still be ABSENT, or present with the
#        WRONG content, in the commit that `git commit -- <pathspec>` actually produces, while the
#        script exits 0 and prints nothing. Such a path is structurally indistinguishable from an
#        ordinary successful case-1 commit at every gate above -- V2 already classified it as
#        matched, V7 already confirmed it was correctly staged into the INDEX -- so none of V2-V7
#        can catch this: the drop happens strictly between a correct `git add` and the commit's own
#        tree build, where no earlier gate looks (see the git-semantics note below for why this gap
#        exists at all). This script now takes a PRE-COMMIT INTENT SNAPSHOT of every surviving
#        positive pathspec (a `git hash-object` of its working-tree content, or an explicit
#        "absent" sentinel for a staged deletion) before `git add` runs, and a POST-COMMIT
#        INTEGRITY GATE after the commit attempt that resolves each snapshotted path from the
#        resulting `HEAD` and compares. A mismatch is classified as either "absent from HEAD" (the
#        path vanished entirely) or "present with different content" (something landed, but not
#        what was staged) so a reader can tell the two apart. On any mismatch this script prints one
#        marked ERROR naming every mismatching path with its classification, then: if `commit_exit`
#        was `0` (a commit WAS created -- the defining shape of this class of defect), it exits the
#        new dedicated code `5`, never folded into `commit_exit` itself; if `commit_exit` was
#        already nonzero (`1` or V6's `4`), the ERROR is printed as additive observability but the
#        PRE-EXISTING exit code is preserved unchanged, since that path is already nonzero and
#        already covered by existing contract and suite cases. The gate is fail-safe in the
#        direction that cannot block work: any internal error (no HEAD yet on a first commit, a git
#        plumbing failure) emits a stderr WARN and disables V8 for that invocation rather than
#        aborting it. A correct absence (a V2 case-2 staged deletion, or the vacated source half of
#        a V7 fully-staged-deletion rename) compares as a MATCH, never a mismatch -- see
#        context/standards/git-staging-scope.md's residual notes and this script's own test
#        suite's X2-X8 cases for the false-positive dimensions this was checked against.
#        Mechanism this gate is confirmed to catch, and scope correction: this gate was motivated
#        by an incident (commit fc9f786e in a consumer repository) that was ORIGINALLY believed to
#        be exactly this shape -- a named, matched path silently dropped by this script. Re-checked
#        against the actual tool-call transcript that produced fc9f786e: the dropped path
#        (`zigzag.typ`) was NEVER NAMED in that commit's own pathspec argument list at all, even
#        though it had genuinely been regenerated on disk and was recorded as touched in the
#        caller's own progress file moments earlier. The real incident was therefore a CALLER-SIDE
#        omission from the pathspec list BEFORE this script was ever invoked -- upstream of
#        anything this script can see or verify -- not a drop of a path this script WAS given. V8
#        structurally cannot catch that class: it verifies only pathspecs it was actually handed.
#        What V8 IS confirmed to catch, by direct, deterministic reproduction (not the
#        now-corrected fc9f786e reading): a named, matched, correctly-`git add`-staged path whose
#        committed content still diverges from what was staged, because `git commit --
#        <pathspec>` re-reads the working tree fresh at commit time (see the git-semantics note
#        below). The gate remains valuable on its own mechanism-agnostic terms regardless of this
#        correction; it simply does not retroactively explain the specific incident that first
#        prompted it.
#   V9 - an absolute pathspec pointing into a DIFFERENT repository exists on disk, so V2 case 1's
#        bare `[ -e "$p" ]` test matches it with no containment check and admits it to the single
#        all-or-nothing `git add` call, which then fails FATALLY for every path in that call —
#        not just the offending one (verified empirically: `git add valid1 valid2 /outside/file`
#        exits 128 and stages NEITHER valid1 NOR valid2). This script now classifies a positive
#        pathspec as out-of-repository BEFORE case 1 can claim it, by resolving ONLY the
#        pathspec's PARENT directory (`realpath -m --relative-to=<resolved PROJECT_ROOT> --
#        "$(dirname -- "$p")"`, out-of-repository when the result is empty, exactly `..`, or
#        begins `../`) — deliberately NEVER the final component. Verified empirically against 13
#        pathspec shapes: an in-repo leaf symlink whose TARGET lies outside the repository is a
#        LEGAL `git add` argument (staged as a symlink blob, exit 0); resolving the final
#        component would misclassify it as out-of-repository and drop a path git itself accepts —
#        a false-positive regression a leaf-resolving predicate (e.g. plain `realpath -m` on the
#        whole pathspec) would introduce. A path THROUGH an in-repo symlinked directory whose
#        target lies outside the repository, by contrast, IS fatal to `git add` itself (`fatal:
#        pathspec '...' is beyond a symbolic link`) and correctly resolves out-of-repository under
#        the parent-only rule, since the symlinked directory is itself part of the parent path.
#        A V9-classified path is dropped with a WARN textually distinct from case 3's, and added
#        to NEITHER `add_pathspecs` NOR `filtered_pathspecs` — this is what keeps it out of the
#        `git add` call. See exit codes 4 and 6 above for the resulting observable outcomes.
#   V10 - `--task <N>` only (layered onto the SAME flag V5 and V9's own ledger already consume --
#        the archived specification this closes names "layer onto --task" and "a separate opt-in
#        flag" as the two candidate shapes; this script adopts the former so every caller that
#        already supplies --task for V5 gains this check with ZERO call-site edits). V9 above
#        catches a pathspec resolving OUTSIDE THE REPOSITORY; V10 catches a narrower case V9 says
#        nothing about: a pathspec INSIDE the repository but outside the DISPATCHING TASK's own
#        declared `file_scope` (specs/state.json's `.active_projects[].file_scope`). The
#        effective scope compared against is wider than the bare declared array: it also admits
#        the task's own resolved directory (via lib/task-lookup-lib.sh's `task_lookup_dir`), the
#        two fixed literals `specs/TODO.md` and `specs/state.json`, and every declared
#        derived-output prefix (`lib/derived-artifact-probe-lib.sh`'s
#        `derived_probe_output_prefixes`) -- the SAME widening `orchestrate-cycle-postflight.sh`'s
#        own WORK (h) Containment filter already applies one layer above this script, so a
#        declared derived-output path that survives THAT filter is never silently re-dropped
#        here. Evaluated BEFORE case 1, same placement rule as V9 immediately above, reusing V9's
#        already-computed `p_dir_rel` (never a fresh whole-path `realpath`, which would resolve a
#        leaf symlink to its target and could misclassify scope membership -- V9's own
#        leaf-symlink-safety rationale applies identically here). An uncontained path is dropped
#        with a WARN textually distinct from both case 3's and V9's, added to NEITHER
#        `add_pathspecs` NOR `filtered_pathspecs`, and recorded in a dedicated
#        `containment_dropped` ledger (mirroring V9's own `out_of_repo_dropped` pattern) plus one
#        non-fatal `issue-record.sh --class "scope excursion"` call. Posture is drop-and-warn,
#        never refuse, and FAILS OPEN unconditionally on: `--task` omitted; no `specs/state.json`
#        entry for that task number; a missing, empty, `null`, or malformed (non-array or
#        non-string-member) `file_scope`; or any internal error resolving the task directory or
#        the derived-output prefixes -- in every such case `containment_scope_arr` is left EMPTY,
#        which disables this entire check by construction, the same single-disable-switch shape
#        V5's own fail-open posture already uses. See exit code 7 above for the resulting
#        observable outcome on a commit that nonetheless succeeds.
#   V11 - a positive pathspec whose every HEAD-tracked file has been removed from the index (e.g.
#        `git rm -r --cached <dir>`) while remaining PRESENT on disk -- the cached-untracking
#        shape, the OPPOSITE premise of case 2 above and of V7's fully-staged-deletion carve-out
#        below (both of which require content GONE from the working tree). Classified by
#        `is_cached_untracking_shape()`, evaluated after V9/V10 and before case 1, via five
#        enumerate-and-verify conjuncts (never a cheap existence test, which would wrongly match a
#        partially-untracked directory): HEAD exists; `git ls-tree -r --name-only HEAD -- "$p"`
#        is non-empty; every file it lists fails `git ls-files --error-unmatch`; `git ls-files --
#        "$p"` is itself empty; and `git diff --cached --name-status HEAD -- "$p"` is non-empty
#        with every status column exactly `D`. A matching pathspec is routed into
#        `filtered_pathspecs` and the dedicated `cached_untracking_pathspecs` ledger only, NEVER
#        `add_pathspecs` (which would let `git add` silently RE-TRACK the still-present content,
#        reverting the untracking) and NEVER `dropped_pathspecs` (this is not a drop). See
#        context/standards/git-staging-scope.md's "Cached-Untracking Staging" section for the
#        sanctioned recipe this classification enables.
#   V12 - once V11 classifies a pathspec, it still cannot be committed via any pathspec-scoped
#        `git commit -- <pathspec>` form -- that form has `--only` semantics and re-reads the
#        working tree fresh for each named path at commit time, so a path staged as deleted but
#        still present on disk always yields "nothing to commit" with HEAD unmoved (verified
#        across a directory pathspec, an explicit HEAD-tracked file list, and an explicit `--only`
#        invocation alike; pathspec granularity is irrelevant). This script therefore commits a
#        cached-untracking pathspec via a BARE `git commit` (the whole staged index) instead --
#        exactly the hazard this script exists to prevent for every OTHER caller -- but ONLY after
#        an index-equivalence guard proves the staged index is EXACTLY the declared scope:
#        `git diff --cached --name-only HEAD` (the whole staged index) must equal the same diff
#        restricted to `filtered_pathspecs`. Equal commits via the bare form; unequal refuses with
#        exit 2, naming the foreign staged paths, rather than ever committing wider than what the
#        caller asked for. V11 also corrects the V8 pre-commit intent snapshot below: every file
#        HEAD tracks under a `cached_untracking_pathspecs` entry is recorded as `absent`
#        (resolved via `git ls-tree`, never a string prefix match) regardless of its on-disk
#        presence, since that is its correct intended post-commit state -- the ordinary
#        `[ -e "$v8_f" ]` branch would otherwise misclassify it and produce a V8 false positive
#        once the untracking commit lands correctly. A distinct stderr NOTE, textually
#        disjoint from the fully-staged-deletion NOTE above, names the count and the paths and
#        states explicitly that this is NOT the source half of a directory move.
#
#   V13 - a positive pathspec names an UNTRACKED path that is also gitignored (consulted via
#        scripts/lib/specs-ignore-lib.sh's `path_is_gitignored`, never a re-implemented
#        `git check-ignore` call) -- live-reproduced defect: today, case 1's bare `[ -e "$p" ]`
#        test admits such a path with no ignore-awareness, `git add` silently skips it, and the
#        V7 post-add verification loop further below then refuses the WHOLE invocation with exit
#        2's "genuinely unstaged" ERROR — indistinguishable from a real staging failure, and in a
#        mixed pathspec, withholding every OTHER trackable sibling path's legitimate commit along
#        with it. This script now classifies such a pathspec as its own drop reason BEFORE case 1
#        can claim it, exactly as V9/V10/V11 already do for their own cases. Evaluated AFTER
#        V9, V10, and V11 (so a path that is also out-of-repository, out-of-file_scope, or part of
#        a cached-untracking shape keeps its existing, already-tested classification) and BEFORE
#        case 1's existence test (so a doomed path never reaches the single all-or-nothing `git
#        add` call). `path_is_gitignored` is INDEX-AWARE: a path that is already TRACKED reports
#        "not ignored" (rc 1) even when it also matches a `.gitignore` rule, under both a
#        parent-directory rule and a direct file-level rule — this is exactly the property that
#        makes a separate tracked/untracked test unnecessary here, and it is why V13 structurally
#        cannot misclassify the pre-existing tracked-but-ignore-matching advisory shape V7 already
#        tolerates (see context/standards/git-staging-scope.md's "Positive-Pathspec
#        Ignore-Advisory Hazard" section — that section's existing prohibition on `git check-ignore
#        -q` scopes to a DIFFERENT question, the tracked-but-ignore-matching advisory shape, not
#        this one). A V13-classified path is dropped with a `NOTE:` (deliberately never an
#        `ERROR:` — this is not a failure) textually distinct from case 3's, V9's, and V10's own
#        messages, added to NEITHER `add_pathspecs` NOR `filtered_pathspecs`, and recorded in a
#        dedicated `ignored_dropped` ledger that is deliberately NEVER mirrored into
#        `dropped_pathspecs` — a V13 drop's cause is definitively known and definitively benign,
#        unlike the ambiguous-cause shapes `dropped_pathspecs` exists to flag for V6's exit 4. When
#        the predicate is unavailable (a failed `source` of the library), V13 is a no-op and every
#        pathspec falls straight through to case 1 unchanged — today's behavior exactly. See exit
#        codes 8 and 9 above for the resulting observable outcomes.
#   V14 - a positive pathspec that is absent from disk, the index, AND the current HEAD tip (so
#        case 1 and case 2 above both miss it) was, until this finding, classified only by case
#        3's bare three-way test and dropped as "genuinely unmatched" — indistinguishable, by
#        that test alone, from a typo or a path that never existed. But a path a prior phase
#        removed, with that removal already fully committed into this branch's own history, has
#        exactly the same disk/index/HEAD-tip signature: absent everywhere, yet not a mistake at
#        all. Live-reproduced defect (entry iss_1796602389099_jorpIl): `modified_files` named
#        such an already-removed-and-committed path alongside other paths that had also already
#        landed with no further diff, so the per-cycle commit found nothing to stage; case 3's
#        classification could not tell "already landed" apart from "never existed", dropped the
#        path into `dropped_pathspecs`, and the pre-existing V6 gate then refused the resulting
#        benign "nothing to commit" as exit 4's ambiguous-drop ERROR — a demotion with nothing
#        actually wrong. This script now distinguishes the two with `git log -1 -- "$p"`: a path
#        with at least one commit anywhere in this branch's own history is an already-landed
#        deletion (case 4), never a genuine case-3 drop. Evaluated AFTER case 2 and BEFORE case
#        3 (so a never-existed path, which has no history either, still falls through to case 3
#        unchanged). A case-4 path is dropped with a `NOTE:` (never a `WARN:`/`ERROR:` — this is
#        not a failure), added to NEITHER `add_pathspecs` NOR `filtered_pathspecs` (there is
#        nothing anywhere left to add or commit for it), and recorded in a dedicated
#        `already_landed_dropped` ledger that is deliberately NEVER mirrored into
#        `dropped_pathspecs` — mirroring V13's own `ignored_dropped` placement and for the
#        identical reason: this drop's cause is definitively known and definitively benign,
#        unlike the ambiguous-cause shapes `dropped_pathspecs` exists to flag for V6's exit 4.
#        The sole-pathspec analogue (every surviving positive pathspec is case 4, nothing else to
#        commit at all) is caught by a dedicated pre-V3 exit-code decision, mirroring V13's own
#        pre-V3 placement, and reports exit 1 rather than V3's exit 2 — see the exit-code table
#        above.
#
# Git semantics discovered empirically while diagnosing V8 (undocumented elsewhere in this
# script, and load-bearing for why V8 exists at all): `git commit -- <pathspec>` RE-READS the
# current working-tree content fresh for each named path AT COMMIT TIME -- it does not simply
# commit whatever `git add` most recently staged. Staging a file, then having its working-tree
# content revert or change again (by any mechanism -- a hook, a concurrent writer, anything)
# before the `git commit --` call actually runs, commits whatever is on disk at THAT moment, not
# the staged snapshot. This means the V7 index verification above (and `git add`'s own success)
# proves only that staging COULD succeed at the moment it ran -- never what the subsequent `git
# commit` actually snapshots for a case-1 path. V8's pre-commit intent snapshot exists
# specifically to close this gap, independent of whatever mechanism causes the working tree to
# diverge from what was staged.
#
# A second, independent mechanism produces the same working-tree-wins outcome even before the
# `git commit --` re-read above ever runs: this script's own `git add "${add_pathspecs[@]}"` call
# (below, immediately before the commit) is unconditional and re-stages the FULL current
# working-tree content of every positive pathspec. A caller that pre-staged only a strict subset
# of a named path's changes (for example via `git apply --cached`) has that partial stage
# overwritten by this script's own `git add` before the commit-time re-read described above even
# has a chance to matter. The two mechanisms are independent and compound: routing a partial
# stage through this script loses it at the `git add` step; a bare `git commit -- <pathspec>`
# loses it at the commit step.
#
# The script's contract, stated plainly: for every named positive path, a caller gets the working
# tree as it stands at commit time. Sub-file partial staging is UNSUPPORTED by this script, not
# merely unreliable, and no change to this script's posture can make it work, because git's own
# add-and-commit granularity is the file, not a sub-file range.
#
# Gate-authority map (which authority each gate below consults, and why they differ on the same
# input): V7 consults the INDEX, for path PRESENCE only, immediately after this script's own
# `git add` has already run — at which moment the index and the working tree are equal by
# construction for every case-1 path, so V7 can never observe a narrower index state that existed
# before this script ran. V8 consults the WORKING TREE, via a `git hash-object` of each
# surviving positive pathspec taken BEFORE `git add` runs, compared against what actually landed
# in `HEAD` after the commit. Neither gate reads the index for its CONTENT (only V7's presence
# check touches the index at all), so neither gate can detect a prior index-versus-working-tree
# divergence a caller staged before invoking this script — a pre-existing narrower index compares
# as a correct MATCH against V8's working-tree snapshot, because the working tree is V8's own
# declared authority, not the index. That is V8 working exactly to its documented contract, not a
# missed detection: nothing in this script's gate set is designed to see that shape, and nothing
# in it is intended to be.
#
# Ruling: no pre-`git add` staged-vs-working-tree divergence check is added to this script, and
# no new gate is introduced for it — this ruling consumes no exit code of its own. (Exit code 10
# is reserved elsewhere in this script, for a genuine commit failure; see the Exit codes list
# above.) A divergence check sited inside this script could not have fired against the hand-run `git
# commit -- <pathspec>` incident that first raised the question, since that incident never
# invoked this script at all; and no caller in this source store pre-stages a sub-file partial
# range before invoking this script — the two in-tree `git add` call sites each stage the full
# working-tree content of their own named paths immediately before their own commit, and no
# `git apply --cached` call site exists anywhere in this source store. A divergence check would
# therefore have no in-pipeline caller whose intent it could correctly represent; what it would
# actually observe is a concurrent sibling's unrelated index state, misattributed as this
# caller's own narrowing intent. Sub-file partial staging is treated as structurally unsupported
# and documented as such, here and in context/standards/git-staging-scope.md's Concurrency
# Qualifier section, rather than guarded against in code.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1

usage() {
  echo "Usage: $0 --message <msg> --session <session_id> [--honest-index-rows <task_number>] -- <pathspec>..." >&2
  exit 2
}

message=""
session_id=""
honest_task_number=""
contention_task_number=""
pathspecs=()

while [ "$#" -gt 0 ]; do
  case "$1" in
    --message)
      [ "$#" -ge 2 ] || usage
      message="$2"
      shift 2
      ;;
    --session)
      [ "$#" -ge 2 ] || usage
      session_id="$2"
      shift 2
      ;;
    --honest-index-rows)
      [ "$#" -ge 2 ] || usage
      honest_task_number="$2"
      shift 2
      ;;
    --task)
      [ "$#" -ge 2 ] || usage
      contention_task_number="$2"
      shift 2
      ;;
    --)
      shift
      pathspecs=("$@")
      break
      ;;
    *)
      usage
      ;;
  esac
done

[ -n "$message" ] || usage
[ -n "$session_id" ] || usage
[ "${#pathspecs[@]}" -gt 0 ] || usage

cd "$PROJECT_ROOT" || exit 2

# --- has_positive_pathspec: true if the given array has at least one non-exclude entry ---
has_positive_pathspec() {
  local p
  for p in "$@"; do
    case "$p" in
      :\(exclude\)*) ;;
      *) return 0 ;;
    esac
  done
  return 1
}

# --- V3 safety gate (pre-filter): refuse a degenerate, exclude-only caller-supplied list ---
if ! has_positive_pathspec "${pathspecs[@]}"; then
  echo "ERROR: git-commit-scoped.sh refuses to commit — the pathspec list contains zero positive (non-exclude) entries. An exclude-only pathspec list commits EVERYTHING except the excluded paths, which is WIDER than a bare commit, not narrower (Verified Finding V3). No git add or git commit was attempted." >&2
  exit 2
fi

# --- Inject the canonical ephemeral-runtime-file exclusion set for any task-directory entry ---
# Mirrors context/standards/git-staging-scope.md's ephemeral_excludes CANDIDATE array exactly
# (same four names, same order); injection is conditional, not unconditional. Applied here
# (rather than left to each caller) so every call site is protected uniformly, closing the
# staleness gap where the exclusion set had drifted out of sync at nine of eleven commit sites.
#
# Why conditional: naming an already-gitignored path in an explicit `:(exclude)...` pathspec
# entry makes `git add` treat it as an EXPLICITLY-NAMED ignored path and refuse the WHOLE add
# ("The following paths are ignored by one of your .gitignore files") whenever that path
# currently exists on disk — e.g. a held task lock's `.lock/` directory. An ignored path swept up
# IMPLICITLY by a bare directory pathspec (no exclude entry naming it) is, by contrast, silently
# skipped by `git add` with no error. So for a candidate `.gitignore` already covers, the exclude
# entry was pure downside — it added an abort hazard while contributing nothing `.gitignore`
# wasn't already doing. Each candidate is therefore injected only when `git check-ignore -q`
# reports it is NOT already covered (non-zero exit); a repo that has not applied the ephemeral
# `.gitignore` block still gets the injected entries verbatim, same as before this change.
#
# Fall-through direction is deliberately safe: ONLY exit code 0 (definitively ignored) skips
# injection. Exit 1 (not ignored) and exit 128 (error, e.g. malformed pathspec) both fall through
# to injecting the entry, matching pre-conditional behavior. Do NOT "simplify" this into
# `if ! git check-ignore ...; then continue` — that would invert the safe direction and skip
# injection on error instead of on confirmed coverage.
expanded_pathspecs=()
for p in "${pathspecs[@]}"; do
  expanded_pathspecs+=("$p")
  case "$p" in
    specs/[0-9][0-9][0-9]_*/)
      task_dir="${p%/}"
      candidate_excludes=(
        "${task_dir}/.orchestrator-loop-guard"
        "${task_dir}/.orchestrator-churn-state.json"
        "${task_dir}/.drift-inspection.json"
        "${task_dir}/.lock/"
        "${task_dir}/.dispatch/"
      )
      for eph in "${candidate_excludes[@]}"; do
        if git check-ignore -q -- "$eph"; then
          : # already covered by .gitignore -- injecting would only add an abort hazard, skip
        else
          expanded_pathspecs+=(":(exclude)${eph}")
        fi
      done
      ;;
  esac
done
pathspecs=("${expanded_pathspecs[@]}")

# --- V5 contended-path refusal (--task opt-in only; see the header's V5 note) ---
# Runs BEFORE V2/V3 and before any git add — a refusal here must leave nothing staged. Iterates
# the caller's own POSITIVE pathspec entries (exactly as given; exclude entries are never
# checked, same scope as every gate above) against every manifest file under
# specs/.contention-manifest/*.json. Unconditionally fail-open: --task omitted, the manifest
# directory absent or empty, or any error while reading a manifest file falls through to today's
# behavior (no claim, no refusal) — this check must never be the reason a commit cannot happen.
contended_claims_acquired=()

release_contended_claims() {
  local p
  for p in "${contended_claims_acquired[@]:-}"; do
    [ -n "$p" ] || continue
    bash "$SCRIPT_DIR/task-lock.sh" claim-release "$p" "$contention_task_number" >&2 || true
  done
}

if [ -n "$contention_task_number" ]; then
  contention_manifest_dir="$PROJECT_ROOT/specs/.contention-manifest"
  if [ -d "$contention_manifest_dir" ]; then
    for p in "${pathspecs[@]}"; do
      case "$p" in
        :\(exclude\)*) continue ;;
      esac

      contended_here="false"
      manifest_file=""
      for manifest_file in "$contention_manifest_dir"/*.json; do
        [ -e "$manifest_file" ] || continue
        jq_rc=0
        jq -e --arg p "$p" '.contended // [] | any(.path == $p)' "$manifest_file" >/dev/null 2>/dev/null || jq_rc=$?
        if [ "$jq_rc" -eq 0 ]; then
          contended_here="true"
          break
        elif [ "$jq_rc" -gt 1 ]; then
          echo "WARN: git-commit-scoped.sh could not parse contention manifest '$manifest_file' (malformed/unreadable) — skipping it for this check (fail-open)." >&2
        fi
      done

      [ "$contended_here" = "true" ] || continue

      claim_out=""
      claim_rc=0
      claim_out=$(bash "$SCRIPT_DIR/task-lock.sh" claim-acquire "$p" "$contention_task_number" "$session_id") || claim_rc=$?
      if [ "$claim_rc" -eq 0 ]; then
        claim_status=$(echo "$claim_out" | jq -r '.status // ""' 2>/dev/null) || claim_status=""
        if [ "$claim_status" = "claimed" ]; then
          contended_claims_acquired+=("$p")
        fi
        # "already_self" (re-entrant): proceed without adding to the release list — this
        # invocation did not freshly acquire it, so it must not release someone else's hold.
      else
        holder_task=$(echo "$claim_out" | jq -r '.holder_task // "unknown"' 2>/dev/null) || holder_task="unknown"
        echo "ERROR: git-commit-scoped.sh refuses to commit — path '$p' is contended this cycle and currently claimed by task #${holder_task} (Verified Finding V5, mode-1b: explicit-path staging alone does not protect against concurrent same-file dispatch). Nothing was staged. Defer this path and re-sequence after task #${holder_task}'s own commit lands (or the claim's staleness timeout elapses) — never widen the pathspec or force it." >&2
        release_contended_claims
        exit 3
      fi
    done
  fi
fi

# root_resolved (V9 and V10): PROJECT_ROOT canonicalized through the SAME realpath call used for
# each pathspec's parent in the V2 loop below -- comparing a raw root against a resolved path
# would false-positive on any root containing a symlink component. `-m` never fails (it does not
# require the path to exist), so the `|| echo "$PROJECT_ROOT"` fallback is defensive only. Moved
# up here (out of the V2 loop's immediate vicinity) because the V10 effective-scope resolution
# block below also needs it, before the V2 loop runs.
root_resolved="$(realpath -m -- "$PROJECT_ROOT" 2>/dev/null || echo "$PROJECT_ROOT")"

# --- V10 effective-scope resolution (--task opt-in only; layered onto the SAME --task flag V5
# above already consumes -- see the header's V10 note for why a separate opt-in flag was
# rejected). Resolves the Containment predicate's effective scope BEFORE the V2 classification
# loop below, so that loop's own in-repo arm can test each candidate pathspec against it inline.
#
# containment_scope_arr is left EMPTY -- the single disable switch every downstream V10 check
# consults, never a second flag -- on any of: --task omitted; no specs/state.json; the task's
# entry not found in it; a missing, empty, null, or malformed (non-array, non-string-member)
# file_scope; or any internal error resolving the task directory or the derived-output prefixes.
# This is the fail-open posture the archived specification requires, mirrored from V5's own
# header language ("FAILS OPEN unconditionally... a concurrency guard must never be the reason
# an agent cannot commit at all") and from git-commit-phase.sh's own Containment Self-Check.
containment_scope_arr=()
if [ -n "$contention_task_number" ] && [ -f "specs/state.json" ]; then
  task_entry_json=""
  # shellcheck disable=SC1091
  if source "${SCRIPT_DIR}/lib/task-lookup-lib.sh" 2>/dev/null; then
    task_entry_json="$(task_lookup_entry "$contention_task_number" "specs/state.json" 2>/dev/null)" || task_entry_json=""
  fi

  if [ -n "$task_entry_json" ]; then
    file_scope_json="$(echo "$task_entry_json" | jq -c '.file_scope // empty' 2>/dev/null)" || file_scope_json=""
    if [ -n "$file_scope_json" ] && [ "$file_scope_json" != "null" ] && [ "$file_scope_json" != "[]" ] \
       && echo "$file_scope_json" | jq -e 'type == "array" and (all(.[]; type == "string"))' >/dev/null 2>&1; then
      while IFS= read -r s; do
        [ -n "$s" ] && containment_scope_arr+=("$s")
      done < <(echo "$file_scope_json" | jq -r '.[]' 2>/dev/null)

      # Deployed-tree strip (ported from git-commit-phase.sh's own Containment Self-Check, Site
      # 2): drop every entry equal to `.claude`/`.claude/` or prefixed `.claude/` from the raw
      # containment_scope_arr BEFORE the non-emptiness guard immediately below -- a deployed-tree
      # path is never a legitimate file_scope member (rules/source-store-deploy-boundary.md).
      # Strip first, then test for emptiness: this ordering is why the strip is placed outside
      # (above) the guard rather than inside it -- a scope that strips to empty must fail open
      # (disable this V10 check entirely) exactly like a missing/empty file_scope does today,
      # rather than surviving into the own-task-directory / engine-written-state / derived-output
      # widening splices below.
      v10_scope_stripped=()
      for v10_scope_entry in "${containment_scope_arr[@]}"; do
        case "$v10_scope_entry" in
          .claude|.claude/|.claude/*)
            echo "WARN: git-commit-scoped.sh: stripped deployed-tree file_scope entry '${v10_scope_entry}': never a legitimate file_scope member (see rules/source-store-deploy-boundary.md); declare a whole-deployed-tree claim with the \`__WHOLE_TREE__\` sentinel instead" >&2
            ;;
          *)
            v10_scope_stripped+=("$v10_scope_entry")
            ;;
        esac
      done
      containment_scope_arr=("${v10_scope_stripped[@]}")

      if [ "${#containment_scope_arr[@]}" -gt 0 ]; then
        # Widen with the task's own resolved directory. The plan path itself needs no separate
        # carve-out: it lives under the task's own directory, which this implicit member already
        # admits.
        task_project_name="$(echo "$task_entry_json" | jq -r '.project_name // empty' 2>/dev/null)" || task_project_name=""
        if [ -n "$task_project_name" ]; then
          task_dir_entry="$(task_lookup_dir "$contention_task_number" "$task_project_name" "$root_resolved" 2>/dev/null)" || task_dir_entry=""
          [ -n "$task_dir_entry" ] && containment_scope_arr+=("$task_dir_entry")
        fi

        # Widen with the engine-written-state path set -- the shared source every Containment
        # site consults (scripts/lib/engine-written-state-paths-lib.sh), not a hand-copied
        # literal pair. Decision 2's fallback: a failed source or an empty/unparseable result
        # falls back to the hardcoded two-literal pair, so a library-resolution failure
        # reproduces today's admitted scope exactly and never narrows it.
        engine_written_paths_json=""
        # shellcheck disable=SC1091
        if source "${SCRIPT_DIR}/lib/engine-written-state-paths-lib.sh" 2>/dev/null; then
          engine_written_paths_json="$(engine_written_state_paths 2>/dev/null)" || engine_written_paths_json=""
        fi
        if [ -n "$engine_written_paths_json" ] \
           && echo "$engine_written_paths_json" | jq -e 'type == "array" and (all(.[]; type == "string"))' >/dev/null 2>&1; then
          while IFS= read -r ewp; do
            [ -n "$ewp" ] && containment_scope_arr+=("$ewp")
          done < <(echo "$engine_written_paths_json" | jq -r '.[]?' 2>/dev/null)
        else
          containment_scope_arr+=("specs/TODO.md" "specs/state.json")
        fi

        # Widen further with every declared derived-output prefix -- the SAME widening
        # postflight's own WORK (h) already applies before this check ever runs (see
        # lib/derived-artifact-probe-lib.sh). A declared derived-output path that survives
        # postflight's own filter must not be silently re-dropped here. Sourced defensively; a
        # failure to source it, or to resolve prefixes, leaves this widening step a no-op.
        # shellcheck disable=SC1091
        if source "${SCRIPT_DIR}/lib/derived-artifact-probe-lib.sh" 2>/dev/null; then
          derived_prefixes_json="$(derived_probe_output_prefixes "$root_resolved" 2>/dev/null)" || derived_prefixes_json=""
          if [ -n "$derived_prefixes_json" ]; then
            while IFS= read -r dp; do
              [ -n "$dp" ] && containment_scope_arr+=("$dp")
            done < <(echo "$derived_prefixes_json" | jq -r '.[]?' 2>/dev/null)
          fi
        fi

        # Extension-manifest widening (mirrors git-commit-phase.sh's own Containment Self-Check
        # splice of the same name, Site 2 -- see git-staging-scope.md's "Three Containment sites,
        # not one"): widens containment_scope_arr, for THIS check only, with a touched
        # extension's own manifest.json whenever this commit's own positive pathspecs also name
        # a path under that same extension's scripts/ tree (deprecated/ excluded). This mirror is
        # load-bearing, not cosmetic: Site 2's identical splice admits the manifest path into its
        # own kept_files_touched/stage_paths and hands it to THIS script as a positive pathspec;
        # without this widening here too, THIS script's own V10 guard would still drop it,
        # turning Site 2's silent, recoverable drop-and-warn into a loud post-commit
        # completeness-check failure at Site 2 -- a regression, not a fix. Pure string match over
        # `pathspecs` (not yet classified into filtered/add/dropped below) -- no filesystem, git,
        # or jq call -- so fail-open here is structural, exactly like the three widenings above.
        # A `:(exclude)`-magic pathspec entry is skipped (never a manifest.json candidate). The
        # extension prefix is taken verbatim from the matching entry, never a hardcoded
        # "agent-system/" literal, so a source store rooted elsewhere is handled identically.
        for v10_ext_entry in "${pathspecs[@]}"; do
          case "$v10_ext_entry" in
            :\(exclude\)*) continue ;;
          esac
          case "$v10_ext_entry" in
            */extensions/*/scripts/deprecated/* | extensions/*/scripts/deprecated/*)
              ;;
            */extensions/*/scripts/* | extensions/*/scripts/*)
              v10_ext_prefix="${v10_ext_entry%%/scripts/*}"
              v10_ext_manifest="${v10_ext_prefix}/manifest.json"
              case " ${containment_scope_arr[*]} " in
                *" ${v10_ext_manifest} "*) ;;
                *) containment_scope_arr+=("$v10_ext_manifest") ;;
              esac
              ;;
          esac
        done
      fi
    fi
  fi
fi

# Shared Containment predicate library (scripts/lib/containment-predicate-lib.sh) -- sourced
# once here, guarded exactly like this file's own engine-written-state-paths-lib.sh and
# derived-artifact-probe-lib.sh sourcing above (`if source ... 2>/dev/null; then ...; fi`): a
# sourcing failure sets _cpl_lib_sourced=false and is_contained_v10 below falls back to its own
# pre-delegation inline predicate rather than narrowing V10's admitted scope or refusing.
_cpl_lib_sourced=false
# shellcheck disable=SC1091
if source "${SCRIPT_DIR}/lib/containment-predicate-lib.sh" 2>/dev/null; then
  _cpl_lib_sourced=true
fi

# is_contained_v10 <normalized-path> -- true if <normalized-path> is contained by
# containment_scope_arr. Delegates to the SAME shared predicate
# scripts/lib/containment-predicate-lib.sh exports (containment_predicate_is_contained), which
# git-commit-phase.sh's own Containment Self-Check is behaviorally equivalent to on every
# realistic input -- see that library's own header for the exact rule (full trailing-slash
# reduction of both sides, then exact match, literal "/**"-suffix deep-glob prefix, child-of-
# entry, and ancestor-of-entry). Keeps this function's own name and single-argument signature
# unchanged so no V10 call site is touched by this delegation.
#
# Fail-open fallback: if the shared library failed to source (_cpl_lib_sourced=false, set just
# above), this function runs the EXACT inline predicate V10 used before this delegation existed
# -- never more restrictive and never fatal on a sourcing failure, mirroring Decision 2's
# precedent (the same posture this file's own engine-written-state-paths-lib.sh call site
# already uses: a source/resolution failure reproduces today's admitted scope, never narrows
# it).
is_contained_v10() {
  local path="${1%/}" entry entry_norm entry_base
  if [ "$_cpl_lib_sourced" = "true" ]; then
    containment_predicate_is_contained "$path" containment_scope_arr
    return $?
  fi
  for entry in "${containment_scope_arr[@]}"; do
    entry_norm="${entry%/}"
    [ "$path" = "$entry_norm" ] && return 0
    # Entry ends in a literal "/**": the quoted case patterns below can never match it (quoting
    # disables glob interpretation of the entry's OWN asterisks), so strip the literal suffix
    # and test prefix containment against the stripped base directly. Deep-glob prefix
    # containment only -- the base itself, its direct children, and every deeper descendant.
    entry_base="${entry_norm%/\*\*}"
    if [ "$entry_base" != "$entry_norm" ]; then
      case "$path" in
        "$entry_base"|"$entry_base"/*) return 0 ;;
      esac
    fi
    case "$path" in
      "$entry_norm"/*) return 0 ;;
    esac
    case "$entry_norm" in
      "$path"/*) return 0 ;;
    esac
  done
  return 1
}

# --- V11: cached-untracking shape classifier (evaluated inside the V2 loop below, AFTER V9/V10,
# BEFORE case 1's existence test) ---
# is_cached_untracking_shape <path> -- true only for the full `git rm -r --cached <path>`
# untracking shape: every file HEAD tracks under <path> has been removed from the index, while
# every one of them remains PRESENT on disk. This is the OPPOSITE premise of the V7
# fully-staged-deletion carve-out further below in the git-add verification loop (content gone
# from the working tree) -- here content is still present, which is exactly why this shape needs
# its OWN classification rather than widening that carve-out's predicate (see this script's
# header for the full ruling). A cheap existence test would wrongly match a PARTIALLY-untracked
# directory, so every one of the following conjuncts is required (enumerate-and-verify, never a
# shortcut):
#   1. HEAD must exist -- an untracking commit is meaningless as a repository's first commit.
#   2. `git ls-tree -r --name-only HEAD -- "$p"` must be non-empty -- HEAD actually tracks at
#      least one file under "$p"; otherwise there is nothing to untrack and this predicate must
#      not match (an ordinary new, never-tracked path falls through here).
#   3. EVERY file that ls-tree lists must fail `git ls-files --error-unmatch` -- not one survivor
#      remains registered in the index. A single tracked survivor (a partially-untracked
#      directory: one file restored to the index, or left modified) fails this conjunct and the
#      predicate correctly refuses, falling through to case 1/2/3 below.
#   4. `git ls-files -- "$p"` itself must also be empty -- defensive, catches a tracked sibling
#      under the same pathspec that the HEAD-only ls-tree enumeration in conjunct 2 would not see.
#   5. `git diff --cached --name-status HEAD -- "$p"` must be non-empty, and every line's status
#      column must be exactly "D" -- every staged change under this pathspec is a pure deletion,
#      never a modification, add, rename, copy, or type-change mixed in.
# Written `set -e`-safe: every subshell capture below is guarded by an `if`/`||` so a nonzero exit
# (a routine, expected outcome for several of these calls) never aborts the script under
# `set -euo pipefail`, matching this script's existing capture idiom.
is_cached_untracking_shape() {
  local p="$1" head_tracked tracked_f ls_files_out diff_out status_col rest

  git rev-parse --verify -q HEAD >/dev/null 2>&1 || return 1

  head_tracked="$(git ls-tree -r --name-only HEAD -- "$p" 2>/dev/null)" || head_tracked=""
  [ -n "$head_tracked" ] || return 1

  while IFS= read -r tracked_f; do
    [ -n "$tracked_f" ] || continue
    if git ls-files --error-unmatch -- "$tracked_f" >/dev/null 2>&1; then
      return 1
    fi
  done <<< "$head_tracked"

  ls_files_out="$(git ls-files -- "$p" 2>/dev/null)" || ls_files_out=""
  [ -z "$ls_files_out" ] || return 1

  diff_out="$(git diff --cached --name-status HEAD -- "$p" 2>/dev/null)" || diff_out=""
  [ -n "$diff_out" ] || return 1

  while IFS=$'\t' read -r status_col rest; do
    [ -n "$status_col" ] || continue
    case "$status_col" in
      D) ;;
      *) return 1 ;;
    esac
  done <<< "$diff_out"

  return 0
}

# --- V2 safety gate: classify each positive pathspec into one of THREE outcomes, not two ---
# Exclude pathspecs pass through unvalidated into BOTH arrays below (git itself never resolves
# them against the working tree the way it does a positive entry, and validating them would
# require reimplementing git's own pathspec-exclusion matching).
#
# filtered_pathspecs is the set handed to `git commit --` (must include every already-staged
# deletion, or the deletion silently never reaches the commit). add_pathspecs is the set handed
# to `git add` (must EXCLUDE an already-staged deletion — see case 2 below). The two sets are
# identical except for case 2, which is exactly why they must be two separate arrays rather than
# one shared `pathspecs` array as before.
filtered_pathspecs=()
add_pathspecs=()
# dropped_pathspecs (V6): every pathspec dropped by case 3 below, OR by V10 below -- never case 1
# or case 2 -- so the V6 gate after the commit attempt can tell a genuine drop apart from a
# routine no-op.
dropped_pathspecs=()
# out_of_repo_dropped (V9): every pathspec dropped by the repository-containment guard below.
# Recorded SEPARATELY from dropped_pathspecs even though every V9 drop is also appended there
# (so the pre-existing V6 gate still refuses the all-dropped-and-nothing-committed shape as exit
# 4) -- this second array is what lets the exit-6 decision distinguish "a commit survived despite
# an out-of-repository drop" from "a commit survived despite a genuinely-unmatched drop" (V2 case
# 3), which must NOT exit 6.
out_of_repo_dropped=()
# containment_dropped (V10): every pathspec dropped by the file_scope-Containment guard below.
# Recorded separately from dropped_pathspecs (which also receives every V10 drop, for the same
# reason out_of_repo_dropped is kept alongside dropped_pathspecs above) so the V10 exit-code
# decision far below can tell "a commit survived despite a Containment drop" apart from the V2
# and V9 drop classes, which must NOT emit V10's own exit code.
containment_dropped=()
# cached_untracking_pathspecs (V11): every pathspec classified as the cached-untracking shape by
# is_cached_untracking_shape above -- index deletions with content still present on disk (e.g.
# `git rm -r --cached <dir>`). Routed to filtered_pathspecs only, NEVER add_pathspecs or
# dropped_pathspecs: this is not a drop (V6 must not see it as one), and it must never reach
# `git add`, which would silently RE-TRACK the content and revert the untracking. Consulted by
# the guarded commit path and the V8 intent-snapshot correction further below.
cached_untracking_pathspecs=()
# ignored_dropped (V13): every pathspec dropped because it is an untracked, gitignored path.
# Recorded in its OWN ledger ONLY -- deliberately NEVER mirrored into dropped_pathspecs, unlike
# out_of_repo_dropped and containment_dropped above. V9 and V10 mirror into dropped_pathspecs
# because V6's exit 4 exists for drops whose CAUSE is ambiguous ("indistinguishable from the
# ordinary, benign no-op"); a V13 drop's cause is definitively known and definitively benign, so
# admitting it to that ledger would re-impose exactly the failure-flavoured framing V13 exists to
# remove. See exit codes 8 and 9 above for the dedicated non-failure outcomes this ledger feeds.
ignored_dropped=()
# already_landed_dropped (V14): every pathspec dropped as an ALREADY-LANDED DELETION -- case 3's
# on-disk/tracked/HEAD-tip test cannot distinguish "never existed" from "existed, was removed,
# and that removal is already committed in HEAD's own history", so this ledger exists to tell
# the two apart. Recorded in its OWN ledger ONLY -- deliberately NEVER mirrored into
# dropped_pathspecs, the same placement V13's ignored_dropped above already uses and for the
# same reason: V6's exit 4 exists for drops whose CAUSE is ambiguous, and an already-landed
# deletion's cause is definitively known and definitively benign.
already_landed_dropped=()
# v13_record_skip_event: best-effort durable record of a V13 skip for a caller that supplies no
# --task (contention_task_number empty) -- exactly the callers that have no task-local
# issue-record.sh context (e.g. the roadmap-regeneration commit). A --task-bearing caller
# deliberately does NOT get an event line here: its own caller owns the task-local record (see
# orchestrate-cycle-postflight.sh's 8|9) arm). Category is ALWAYS "deviation", never "blocker":
# events-append.sh promotes only a blocker line to the cross-repo central log, and a benign
# repository-configuration fact must never reach it. Unconditionally best-effort: redirects
# stdout, swallows the exit code, and guards on the script existing, so an absent
# events-append.sh, a deploy-root-guard.sh refusal, or any nonzero exit leaves this script's own
# exit code and stdout contract (exits 0-9, the commit summary on stdout) byte-identical.
v13_record_skip_event() {
  local exit_code="$1"
  [ -n "$contention_task_number" ] && return 0
  [ -f "${SCRIPT_DIR}/events-append.sh" ] || return 0
  local detail
  detail=$(jq -c -n --arg code "$exit_code" --arg paths "${ignored_dropped[*]}" \
    '{exit_code: ($code | tonumber), dropped_paths: $paths}' 2>/dev/null) || detail='{}'
  bash "${SCRIPT_DIR}/events-append.sh" \
    --event-type ignored_pathspec_skip --category deviation \
    --session "$session_id" \
    --message "git-commit-scoped.sh exited ${exit_code}: this repository's own specs tree is $( [ "$exit_code" -eq 8 ] && echo "wholly" || echo "partly" ) gitignored (Verified Finding V13); not a staging failure." \
    --detail-json "$detail" \
    >/dev/null 2>&1 || true
}
# Guarded source of the shared predicate library (same guarded pattern as
# engine-written-state-paths-lib.sh's own call site above): resolved ONCE here, before the V2
# loop, rather than per pathspec. specs_ignore_lib_available records whether the predicate is
# usable; a failed source leaves it empty, and the V13 gate below falls straight through to case
# 1 unchanged whenever it is empty -- today's behavior exactly (fail-open, D6/D7).
specs_ignore_lib_available=""
# shellcheck disable=SC1091
if source "${SCRIPT_DIR}/lib/specs-ignore-lib.sh" 2>/dev/null; then
  specs_ignore_lib_available="1"
fi
# Batched scope-excursion record library (see scripts/lib/scope-excursion-record-lib.sh): one
# non-fatal issue-record.sh call per drop event, carrying every dropped path through
# --tags-json, rather than one call per dropped path. Guarded source, same fail-soft posture as
# specs-ignore-lib.sh immediately above -- V10 below guards on `declare -F
# scope_excursion_record_emit` before calling it.
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/scope-excursion-record-lib.sh" 2>/dev/null || true
# scope_excursion_first_seen/last_seen: measured first-drop/last-drop timestamps for V10's own
# collapsed record, mirroring git-commit-phase.sh's own accumulator (Phase 2 of the plan this
# was built against). Declared here, before the V2 loop, since containment_dropped itself
# already survives the loop and is read again below for the exit-7 decision.
scope_excursion_first_seen=""
scope_excursion_last_seen=""
for p in "${pathspecs[@]}"; do
  case "$p" in
    :\(exclude\)*)
      filtered_pathspecs+=("$p")
      add_pathspecs+=("$p")
      ;;
    __WHOLE_TREE__)
      # The reserved whole-tree claim sentinel (file-scope-overlap.sh's
      # `whole_tree_claim_sentinel`), not a path. It is a legitimate, system-defined `file_scope`
      # member that declares a whole-tree claim for batch admission to serialize on; it names no
      # file and must never be handed to `git add`. Evaluated HERE, ahead of the `*)` arm, so it
      # cannot fall through to case 3's "a typo, or a path that never existed" WARN -- which also
      # appended it to dropped_pathspecs, feeding both V6's ambiguous-drop exit 4 and the V10
      # collapsed scope-excursion issue record with a spurious entry. Added to NEITHER
      # add_pathspecs NOR filtered_pathspecs (there is no path to stage), and recorded in NO drop
      # ledger: this is not a drop and not a staging failure, so it is a NOTE, never a WARN.
      echo "NOTE: git-commit-scoped.sh skipping the reserved '__WHOLE_TREE__' whole-tree claim sentinel (a file_scope claim marker, not a path); this is not a staging failure." >&2
      ;;
    *)
      # V9 — repository-containment guard, evaluated BEFORE case 1 so an out-of-repository path
      # can never reach it: `[ -e "$p" ]` is a bare existence test with no containment check, so
      # an absolute path into a DIFFERENT repository (which exists on disk) would otherwise match
      # case 1 and poison the single all-or-nothing `git add` call below, aborting staging for
      # every OTHER path in the same call (verified empirically: `git add valid1 valid2
      # /outside/file` exits 128 and stages NEITHER valid1 NOR valid2).
      #
      # The predicate resolves only the pathspec's PARENT directory, deliberately NEVER its final
      # component. Verified empirically against 13 pathspec shapes: an in-repo leaf symlink whose
      # TARGET lies outside the repository is a LEGAL `git add` argument (staged as a symlink
      # blob, exit 0) -- a leaf-resolving predicate (`realpath -m` on the whole pathspec) would
      # misclassify this as out-of-repository and drop a path git itself accepts, a false-positive
      # regression against current behavior. A path THROUGH an in-repo symlinked directory whose
      # target lies outside the repository, by contrast, is fatal to `git add` itself (`fatal:
      # pathspec '...' is beyond a symbolic link`) and correctly resolves out-of-repo under the
      # parent-only rule, since the symlinked directory component IS part of the parent path.
      # `dirname` is applied to the ORIGINAL (unresolved) pathspec string, so this never resolves
      # the final component even when the parent itself contains symlinks.
      p_dir_rel="$(realpath -m --relative-to="$root_resolved" -- "$(dirname -- "$p")" 2>/dev/null)" || p_dir_rel=""
      case "$p_dir_rel" in
        ""|".."|"../"*)
          # Out-of-repository: the resolved parent is empty (realpath failure), exactly `..`
          # (the repository root's own parent), or begins `../` (anywhere further up or sideways,
          # including a sibling directory that merely shares the root as a literal string prefix
          # -- `realpath -m --relative-to` is tested to get that case right where a naive string
          # comparison would not). Drop with a WARN textually distinct from case 3's below, so a
          # reader of stderr can tell "never existed" from "exists, but in the wrong repository".
          # Recorded in BOTH dropped_pathspecs (V6 still sees this as a drop) and
          # out_of_repo_dropped (the new exit-6 decision's own ledger). Added to NEITHER
          # add_pathspecs NOR filtered_pathspecs -- this is what keeps it out of the single
          # all-or-nothing `git add` call below.
          echo "WARN: git-commit-scoped.sh dropping out-of-repository pathspec '${p}' (resolves outside ${root_resolved}); this path will NOT be part of the commit." >&2
          dropped_pathspecs+=("$p")
          out_of_repo_dropped+=("$p")
          ;;
        *)
      # V10 — file_scope-Containment guard (--task opt-in only; see the header's V10 note and the
      # effective-scope resolution block above). Evaluated BEFORE case 1, same placement rule as
      # V9 immediately above it, so a dropped path never reaches `git add`. Disabled entirely
      # (falls straight through to case 1/2/3 below unchanged) whenever containment_scope_arr is
      # empty -- the fail-open posture: --task omitted, no state.json entry, or a missing/empty/
      # malformed file_scope all leave the array empty by construction.
      #
      # Reuses p_dir_rel (just computed above by V9) rather than a fresh whole-path `realpath`,
      # which would resolve a leaf symlink to its target and could misclassify scope membership --
      # the same leaf-symlink-safety rationale V9's own header documents. Joining p_dir_rel with
      # the pathspec's own basename, rather than realpath-ing the whole original string, is also
      # what makes a trailing-slash directory pathspec (e.g. `specs/394_x/`) normalize to the same
      # form as its file_scope counterpart (`specs/394_x`, no trailing slash): both `dirname` and
      # `basename` already strip a trailing slash before resolving.
      if [ "${#containment_scope_arr[@]}" -gt 0 ]; then
        p_basename="$(basename -- "$p")"
        case "$p_dir_rel" in
          ".") p_norm_rel="$p_basename" ;;
          *) p_norm_rel="${p_dir_rel}/${p_basename}" ;;
        esac
        if ! is_contained_v10 "$p_norm_rel"; then
          # Uncontained: drop with a WARN textually distinct from both case 3's and V9's. Added to
          # NEITHER add_pathspecs NOR filtered_pathspecs -- this is what keeps it out of the `git
          # add` call. Recorded in BOTH dropped_pathspecs (V6 still sees this as a drop) and
          # containment_dropped (the new exit-7 decision's own ledger). The collapsed
          # issue-record.sh call fires once, after this loop closes (see
          # scope_excursion_record_emit below), rather than once per dropped pathspec here.
          echo "WARN: git-commit-scoped.sh dropping out-of-scope pathspec '${p}' (resolves to '${p_norm_rel}', not contained in task #${contention_task_number}'s declared file_scope); this path will NOT be part of the commit." >&2
          dropped_pathspecs+=("$p")
          containment_dropped+=("$p")
          _ser_now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
          [ -z "$scope_excursion_first_seen" ] && scope_excursion_first_seen="$_ser_now"
          scope_excursion_last_seen="$_ser_now"
          unset _ser_now
          continue
        fi
      fi

      # V11 — cached-untracking classification, evaluated AFTER V9/V10 and BEFORE case 1's
      # existence test, so case 1 cannot claim a content-present directory first. Premise is the
      # OPPOSITE of case 2 below and of the V7 fully-staged-deletion carve-out further down in the
      # git-add verification loop: those two both require content GONE from the working tree;
      # this one requires content STILL PRESENT on disk, with every tracked file already removed
      # from the index. Routed to filtered_pathspecs only, never add_pathspecs -- git add on a
      # path that exists on disk but is already correctly staged as deleted would silently
      # RE-TRACK it, which is the non-gitignored "silent revert" symptom this case exists to stop.
      # Never appended to dropped_pathspecs: this is not a drop, and V6 must not treat it as one.
      if is_cached_untracking_shape "$p"; then
        filtered_pathspecs+=("$p")
        cached_untracking_pathspecs+=("$p")
        continue
      fi

      # V13 — gitignored-path guard, evaluated AFTER V9/V10/V11 and BEFORE case 1's existence
      # test (D5), so an untracked, gitignored path never reaches the single all-or-nothing
      # `git add` call below. Consults the shared predicate library (never a re-implemented
      # `git check-ignore` call) resolved once above this loop; a no-op whenever the library
      # failed to source (specs_ignore_lib_available empty), falling straight through to case 1
      # unchanged -- today's behavior exactly (D6/D7). path_is_gitignored is index-aware, so a
      # TRACKED-but-ignore-matching path reports "not ignored" here and is never misclassified
      # (the pre-existing V7 tolerated-advisory shape is untouched).
      if [ -n "$specs_ignore_lib_available" ] && path_is_gitignored "$root_resolved" "$p"; then
        # Dropped as gitignored: NOTE, never ERROR -- this is not a failure. Added to NEITHER
        # add_pathspecs NOR filtered_pathspecs, and recorded ONLY in ignored_dropped (never
        # dropped_pathspecs -- see that ledger's own declaration comment for why).
        echo "NOTE: git-commit-scoped.sh dropping gitignored pathspec '${p}' (untracked and matched by this repository's own .gitignore, Verified Finding V13); this path will NOT be part of the commit, and this is the repository's own configuration, not a staging failure." >&2
        ignored_dropped+=("$p")
        continue
      fi

      if [ -e "$p" ] || git ls-files --error-unmatch -- "$p" >/dev/null 2>&1; then
        # Case 1 — matched: present on disk, or already tracked. Unchanged behavior: goes to
        # both the add set and the commit set.
        filtered_pathspecs+=("$p")
        add_pathspecs+=("$p")
      elif git rev-parse --verify -q HEAD >/dev/null 2>&1 && git cat-file -e "HEAD:$p" 2>/dev/null; then
        # Case 2 — already-staged deletion: absent from BOTH the working tree and the index (so
        # case 1 above did not match), but present in HEAD, meaning a `git rm` or the delete half
        # of a `git mv` already removed it from the index. It is fully reflected in the index
        # already, so it belongs in the commit's pathspec set (filtered_pathspecs) but must be
        # kept OUT of add_pathspecs: `git add` on a path absent from both disk and index exits
        # 128, and because `git add "${add_pathspecs[@]}"` below is a single all-or-nothing
        # invocation, that one bad entry would abort staging for every other path in the same
        # call — silently converting today's "deletion dropped" bug into a louder "whole commit
        # aborted" bug for any mixed add+delete path set. Do NOT "fix" this by adding the path to
        # add_pathspecs; that reintroduces the exact failure this branch exists to avoid.
        filtered_pathspecs+=("$p")
      elif [ -n "$(git log -1 --format=%H -- "$p" 2>/dev/null)" ]; then
        # Case 4 — already-landed deletion (Verified Finding V14): absent from disk, the index,
        # AND the current HEAD tip (so neither case 1 nor case 2 above matched), but `git log`
        # over THIS branch's own history shows at least one commit that touched this path --
        # meaning it was tracked at some ancestor of HEAD and its removal is already fully
        # committed, not merely staged. This is the shape a prior phase's own file-removal
        # commit leaves behind: structurally indistinguishable from "never existed" by the bare
        # disk/index/HEAD-tip tests case 3 below relies on, but git's own history tells the two
        # apart. Dropped with a NOTE, never a WARN/ERROR -- this is not a failure. Added to
        # NEITHER add_pathspecs NOR filtered_pathspecs (there is nothing left anywhere to add or
        # commit for it), and recorded ONLY in already_landed_dropped, never dropped_pathspecs --
        # V6's exit 4 below must not see this as an ambiguous drop.
        echo "NOTE: git-commit-scoped.sh dropping pathspec '${p}' (absent from disk, the index, and HEAD, but git log shows its removal is already committed in this branch's own history, Verified Finding V14); this path will NOT be part of the commit, and this is not a staging failure." >&2
        already_landed_dropped+=("$p")
      else
        # Case 3 — genuinely unmatched: neither on disk, nor tracked, nor in HEAD, AND no commit
        # anywhere in this branch's history ever touched it either (ruled out by case 4 just
        # above) -- a typo, or a path that never existed. Drop with the existing WARN message,
        # unchanged behavior. Also recorded in dropped_pathspecs (V6) -- this is the ONLY branch
        # that appends to it; case 1, case 2, and case 4 above must never touch it.
        echo "WARN: git-commit-scoped.sh dropping unmatched pathspec '${p}' (no such file/directory on disk and not tracked by git); this path will NOT be part of the commit." >&2
        dropped_pathspecs+=("$p")
      fi
          ;;
      esac
      ;;
  esac
done

# V10 collapsed scope-excursion record: one post-loop issue-record.sh call for the whole drop
# event, guarded on a non-empty containment_dropped, firing BEFORE the V13/V3 exit-code
# decisions below so the record is written whether the commit that follows succeeds, fails, or
# is never attempted at all (mirrors git-commit-phase.sh's own post-loop, pre-commit placement).
if [ "${#containment_dropped[@]}" -gt 0 ] && declare -F scope_excursion_record_emit >/dev/null 2>&1; then
  scope_excursion_record_emit "$SCRIPT_DIR" "$contention_task_number" \
    "git-commit-scoped.sh dropped ${#containment_dropped[@]} pathspec(s) from a commit: not contained in task #${contention_task_number}'s declared file_scope. See tags.dropped_paths for the full list." \
    "$scope_excursion_first_seen" "$scope_excursion_last_seen" \
    -- "${containment_dropped[@]}"
fi

# --- V13 exit-code decision (all-ignored shape): every surviving positive pathspec was dropped
# as gitignored, AND no OTHER drop reason contributed, AND filtered_pathspecs carries no positive
# entry. Evaluated BEFORE the V3 post-filter gate immediately below (D2): in this shape,
# filtered_pathspecs ends with zero positive entries exactly as a V3 refusal would see it, so V13
# must decide FIRST or the all-ignored shape would be misreported under V3's own
# failure-flavoured wording before this check ever runs. No git add or git commit is attempted. ---
if [ "${#ignored_dropped[@]}" -gt 0 ] && [ "${#dropped_pathspecs[@]}" -eq 0 ] \
   && ! has_positive_pathspec "${filtered_pathspecs[@]}"; then
  echo "NOTE: git-commit-scoped.sh is not committing -- every positive pathspec was gitignored (Verified Finding V13); this repository's own specs tree is wholly or partly gitignored, which is this repository's own configuration, not a staging failure. Path(s): ${ignored_dropped[*]}" >&2
  v13_record_skip_event 8
  exit 8
fi

# --- V14 exit-code decision (all-already-landed shape): every surviving positive pathspec was
# dropped as an already-landed deletion (case 4 above), AND no OTHER drop reason contributed
# (dropped_pathspecs and ignored_dropped both empty), AND filtered_pathspecs carries no positive
# entry. Mirrors V13's own pre-V3 placement immediately above, for the identical reason:
# filtered_pathspecs ends with zero positive entries exactly as a V3 refusal would see it, so
# this must decide FIRST or the all-already-landed shape (the sole-pathspec analogue of the
# incident finding V14 fixes, entry iss_1796602389099_jorpIl) would be misreported under V3's
# own failure-flavoured wording before this check ever runs. No git add or git commit is
# attempted. Exits 1, not a new dedicated code: semantically identical to "nothing to commit" --
# there is nothing left anywhere to commit, and every existing caller already treats exit 1 as
# benign and non-demoting (see context/standards/git-staging-scope.md's exit-code table). ---
if [ "${#already_landed_dropped[@]}" -gt 0 ] && [ "${#dropped_pathspecs[@]}" -eq 0 ] \
   && [ "${#ignored_dropped[@]}" -eq 0 ] \
   && ! has_positive_pathspec "${filtered_pathspecs[@]}"; then
  echo "NOTE: git-commit-scoped.sh is not committing -- every positive pathspec's removal is already committed in this branch's own history (Verified Finding V14); nothing remains to commit. Path(s): ${already_landed_dropped[*]}" >&2
  exit 1
fi

# --- V3 safety gate (post-filter): filtering itself can produce a degenerate list ---
# Evaluated against filtered_pathspecs (the commit set), not add_pathspecs: a deletion-only
# commit legitimately has zero entries in add_pathspecs (nothing to add) while still having one
# positive entry in filtered_pathspecs (the deletion itself), and that is a valid, non-degenerate
# commit, not a V3 refusal case.
if ! has_positive_pathspec "${filtered_pathspecs[@]}"; then
  echo "ERROR: git-commit-scoped.sh refuses to commit — after dropping unmatched paths, zero positive pathspec entries remain (would degenerate into an exclude-only commit, Verified Finding V3). No git add or git commit was attempted." >&2
  exit 2
fi

pathspecs=("${filtered_pathspecs[@]}")

# --- specs/.commit-lock/ mutex: fail-open with a loud warning, mirroring update-task-status.sh's
# acquire_state_mutex pattern for specs/.scope-lock exactly (a distinct mutex, distinct
# reentrancy flag — see task-lock.sh's top-of-file comment for why the two must never share a
# flag). Released via an EXIT trap so no code path below can leak the mutex. ---
COMMIT_MUTEX_TOKEN=""
COMMIT_MUTEX_OWNED_HERE="false"

release_commit_mutex_guarded() {
  if [ "$COMMIT_MUTEX_OWNED_HERE" = "true" ]; then
    bash "$SCRIPT_DIR/task-lock.sh" commit-release "$COMMIT_MUTEX_TOKEN" >&2 || true
    COMMIT_MUTEX_OWNED_HERE="false"
    unset COMMIT_MUTEX_HELD
  fi
  # V5 contended-path claims (see the block above this section): release on EVERY exit path
  # (success, git-commit failure, or an early refusal that already released inline) — a single
  # trap-driven cleanup point, same shape as the commit mutex directly above. Idempotent: a path
  # already released by the inline exit-3 refusal call finds no claim directory and is a no-op.
  release_contended_claims
}
trap release_commit_mutex_guarded EXIT

if [ -n "${COMMIT_MUTEX_HELD:-}" ]; then
  echo "Note: an outer holder already owns the specs/.commit-lock mutex (COMMIT_MUTEX_HELD=1 inherited); running as guest, no nested acquire." >&2
else
  commit_token=""
  if commit_token=$(bash "$SCRIPT_DIR/task-lock.sh" commit-acquire "$session_id"); then
    COMMIT_MUTEX_TOKEN="$commit_token"
    COMMIT_MUTEX_OWNED_HERE="true"
    export COMMIT_MUTEX_HELD=1
  else
    echo "WARNING: failed to acquire specs/.commit-lock mutex (session=${session_id}); proceeding unserialized (non-blocking, fail-open). Worst case for the shared-overlapping-path shape is UNDETERMINED, not confirmed safe: an earlier research pass's own forced-fail-open two-writer harness reported a drop in a minority of trials (3/20, 1/10), but that result was NOT independently reproduced by this change and is not relied upon here -- do not cite it as settled. Independent of that open question, the V8 post-commit integrity gate below detects a named path that lands wrong in HEAD regardless of cause." >&2
  fi
fi

# --- V8 pre-commit intent snapshot (run BEFORE git add, immediately after filtered_pathspecs is
# final) -- records what each surviving positive pathspec is INTENDED to carry, so the post-
# commit V8 gate far below can verify what actually landed in HEAD rather than trusting git add's
# own exit code or the V7 index verification above (which only proves staging COULD succeed at
# the moment it runs -- see the header's note: `git commit -- <pathspec>` re-reads the WORKING
# TREE fresh for each named path at COMMIT time, not whatever git add most recently staged).
#
# Enumerates the intended file set using git's OWN pathspec resolver (never reimplemented) over
# the full filtered_pathspecs array -- positive and `:(exclude)` entries together, exactly as
# `git commit --` below will see them, so exclusion magic (including the ephemeral-runtime-file
# injection above) is honored identically rather than re-derived. The union of three listings,
# each restricted to that array and run BEFORE git add touches the index:
#   - `git ls-files`              -- tracked paths still in the (pre-add) index, including a
#                                    path about to be staged as a deletion (V2 case 2) or whose
#                                    tracked files are about to be staged as deleted (V7's
#                                    fully-staged-deletion acceptance, the vacated half of a
#                                    directory move).
#   - `git diff --name-only HEAD` -- paths that differ from HEAD right now, including the same
#                                    about-to-be-deleted paths above (confirmed empirically to
#                                    agree with `git ls-files` for this shape, not relied upon to
#                                    be exhaustive alone).
#   - `git ls-files --others --exclude-standard` -- untracked, non-ignored paths about to be
#                                    newly added (e.g. the destination half of a directory move,
#                                    confirmed empirically to appear here and NOT in the two
#                                    listings above, since it has no HEAD/index entry yet).
# For each enumerated file, records either a `git hash-object` of its working-tree content, or an
# explicit "absent" sentinel when the file does not exist on disk -- the correct intended
# post-state for a staged deletion. Confirmed by direct probe against this suite's own U6
# (directory pathspec with ephemeral paths present) and W1/W3/W4 (directory-move rename, pure
# deletion, and the mixed-failure refusal) repo shapes: the enumerated set matches the file list
# the resulting commit actually carries in every case, including both halves of a rename.
#
# Fail-safe: any error here (no HEAD yet on a first commit, a git plumbing failure) emits a
# stderr WARN and disables V8 entirely for this invocation rather than aborting -- the integrity
# check must never become the reason a commit cannot be reported at all, mirroring the
# --honest-index-rows block's existing failure tolerance.
declare -A v8_intent
# v8_cached_untracking_members (V11/V12 correction): every file HEAD tracks under a
# cached_untracking_pathspecs entry, keyed for O(1) membership testing below -- consulted by the
# v8_intent assembly loop so a cached-untracking member is recorded as "absent" (its correct
# intended post-commit state) regardless of its on-disk presence, instead of the ordinary
# `[ -e "$v8_f" ]` branch's `git hash-object` of working-tree content, which would otherwise
# misclassify this shape and produce a V8 false positive once the untracking commit lands
# correctly. Always declared (mirrors v8_intent immediately above), populated below only when
# cached_untracking_pathspecs is non-empty -- an empty/absent population leaves every lookup a
# safe `:-` default miss, never an unbound-variable error under `set -u`.
declare -A v8_cached_untracking_members
v8_enabled="true"

if ! git rev-parse --verify -q HEAD >/dev/null 2>&1; then
  echo "WARN: git-commit-scoped.sh is skipping the V8 post-commit integrity gate -- no HEAD yet (this looks like a repository's first commit), and the check requires a pre-existing HEAD to compare the intent snapshot against (fail-safe, non-blocking)." >&2
  v8_enabled="false"
fi

if [ "$v8_enabled" = "true" ]; then
  v8_enum_files=""
  if v8_enum_files=$(
    {
      git ls-files -- "${filtered_pathspecs[@]}"
      git diff --name-only HEAD -- "${filtered_pathspecs[@]}"
      git ls-files --others --exclude-standard -- "${filtered_pathspecs[@]}"
    } 2>/dev/null | sort -u
  ); then
    :
  else
    echo "WARN: git-commit-scoped.sh could not enumerate the intended file set for the V8 post-commit integrity gate (a git plumbing call failed); skipping V8 for this commit (fail-safe, non-blocking)." >&2
    v8_enabled="false"
  fi
fi

if [ "$v8_enabled" = "true" ] && [ "${#cached_untracking_pathspecs[@]}" -gt 0 ]; then
  v8_cu_list=""
  v8_cu_list="$(git ls-tree -r --name-only HEAD -- "${cached_untracking_pathspecs[@]}" 2>/dev/null)" || v8_cu_list=""
  while IFS= read -r v8_cu_f; do
    [ -n "$v8_cu_f" ] && v8_cached_untracking_members["$v8_cu_f"]=1
  done <<< "$v8_cu_list"
fi

if [ "$v8_enabled" = "true" ] && [ -n "${v8_enum_files:-}" ]; then
  while IFS= read -r v8_f; do
    [ -n "$v8_f" ] || continue
    if [ -n "${v8_cached_untracking_members[$v8_f]:-}" ]; then
      # Cached-untracking member (Verified Finding V11/V12): the correct INTENDED post-commit
      # state is "absent from HEAD" regardless of on-disk presence -- this file is being
      # untracked while remaining present on disk, the OPPOSITE premise of an ordinary case-1
      # path. Membership decided via git's own ls-tree resolver, never a string prefix match.
      v8_intent["$v8_f"]="absent"
    elif [ -e "$v8_f" ]; then
      if v8_hash=$(git hash-object -- "$v8_f" 2>/dev/null); then
        v8_intent["$v8_f"]="$v8_hash"
      else
        echo "WARN: git-commit-scoped.sh could not hash working-tree file '$v8_f' for the V8 gate; excluding it from this commit's integrity check (fail-safe, non-blocking)." >&2
      fi
    else
      v8_intent["$v8_f"]="absent"
    fi
  done <<< "$v8_enum_files"
fi

# --- git add (guarded; a genuine failure here aborts before any commit is attempted) ---
# Uses add_pathspecs (the case-2-excluded set from the V2 gate above), never the full pathspecs
# array used for the commit below. Skipped entirely when add_pathspecs carries no positive
# entries — a deletion-only commit, where every positive pathspec landed in the already-staged-
# deletion case above and there is nothing left to add; invoking `git add` with an empty or
# exclude-only list is unnecessary and, for the exclude-only shape, exactly the V3 hazard this
# script guards against elsewhere.
#
# V7: `git add`'s exit code is trusted in NEITHER direction (see the header's V7 note). The add's
# output and exit code are captured without branching on them, then every positive pathspec is
# verified against actual index state. Only a genuinely-failed path aborts the commit.
if has_positive_pathspec "${add_pathspecs[@]}"; then
  add_positive_pathspecs=()
  add_exclude_pathspecs=()
  for p in "${add_pathspecs[@]}"; do
    case "$p" in
      :\(exclude\)*) add_exclude_pathspecs+=("$p") ;;
      *) add_positive_pathspecs+=("$p") ;;
    esac
  done

  # `-e`-exempt capture idiom (mirrors the git commit capture further below): a nonzero exit here
  # is a routine, documented possibility (the V7 advisory false negative), not necessarily an
  # error, so it must not abort the script before the per-path verification below can run.
  if add_output=$(git add "${add_pathspecs[@]}" 2>&1); then
    add_exit=0
  else
    add_exit=$?
  fi

  genuinely_failed_adds=()
  staged_deletion_adds=()
  for p in "${add_positive_pathspecs[@]}"; do
    if ! git ls-files --error-unmatch -- "$p" >/dev/null 2>&1; then
      # Absence from the index is the CORRECT post-add state for a pathspec whose every tracked
      # file `git add` just staged as deleted -- the source half of a directory move (the common
      # shape: an archival pass that `mv`s a task directory and names both old and new paths in
      # one call). Treating that as a failure refuses a commit whose index is already exactly
      # right, which is why this branch exists: verify the fully-staged-deletion shape before
      # falling through to the refusal.
      #
      # The exit code of `git diff --cached HEAD` is read EXACTLY, never as a boolean: 1 means
      # "a staged change exists for this pathspec" (for a path absent from both index and disk
      # that can only be the deletion), 0 means "nothing staged here" (never tracked -- a
      # genuine drop), and anything above 1 (notably 128) is a git error such as an out-of-repo
      # pathspec. Only 1 is accepted, so the out-of-repo hard failure keeps refusing exactly as
      # before; a `! git diff ...` boolean test would wrongly accept the 128 case.
      staged_deletion_rc=0
      git diff --cached --quiet HEAD -- "$p" >/dev/null 2>&1 || staged_deletion_rc=$?
      if [ ! -e "$p" ] \
         && [ "$staged_deletion_rc" -eq 1 ] \
         && git rev-parse --verify -q HEAD >/dev/null 2>&1; then
        staged_deletion_adds+=("$p")
        continue
      fi
      genuinely_failed_adds+=("${p} (not present in the index at all)")
      continue
    fi
    diff_check_args=("$p")
    if [ "${#add_exclude_pathspecs[@]}" -gt 0 ]; then
      diff_check_args+=("${add_exclude_pathspecs[@]}")
    fi
    if ! git diff --quiet -- "${diff_check_args[@]}"; then
      genuinely_failed_adds+=("${p} (working tree still differs from the index — not fully staged)")
    fi
  done

  if [ "${#genuinely_failed_adds[@]}" -gt 0 ]; then
    echo "$add_output" >&2
    echo "ERROR: git-commit-scoped.sh refuses to commit — git add left one or more staged paths genuinely unstaged, verified against actual index state rather than inferred from git add's exit code (Verified Finding V7). Failing path(s): ${genuinely_failed_adds[*]}" >&2
    exit 2
  fi

  if [ "${#staged_deletion_adds[@]}" -gt 0 ]; then
    echo "NOTE: git-commit-scoped.sh accepted ${#staged_deletion_adds[@]} positive pathspec(s) as fully-staged deletions — absent from the index because git add staged every tracked file under them as deleted, which is the correct post-add state for the source half of a directory move, not an unstaged path (Verified Finding V7). Path(s): ${staged_deletion_adds[*]}" >&2
  fi

  if [ "$add_exit" -ne 0 ]; then
    echo "$add_output" >&2
    echo "NOTE: git-commit-scoped.sh tolerated git add's nonzero exit code (${add_exit}) because every positive pathspec verified present and fully staged against the index (Verified Finding V7). Known case: the gitignore advisory for a tracked path whose path matches a .gitignore rule — git prints \"ignored by one of your .gitignore files\" and exits 1 while correctly staging the file." >&2
  fi
fi

# --- Optional honest-index-rows addendum (moved verbatim from
# orchestrator-postflight.sh's former Stage 9b inline scan) ---
final_message="$message"
if [ -n "$honest_task_number" ]; then
  also_carries=$(python3 -c "
import json, subprocess, sys

def load_ref(ref):
    try:
        out = subprocess.run(['git', 'show', ref], capture_output=True, text=True, check=True).stdout
        return json.loads(out)
    except Exception:
        return None

head = load_ref('HEAD:specs/state.json')
staged = load_ref(':specs/state.json')
if head is None or staged is None:
    sys.exit(0)

head_map = {p.get('project_number'): p for p in head.get('active_projects', []) if 'project_number' in p}
staged_map = {p.get('project_number'): p for p in staged.get('active_projects', []) if 'project_number' in p}

changed = sorted(
    num for num, entry in staged_map.items()
    if num != ${honest_task_number} and head_map.get(num) != entry
)
print(', '.join(str(n) for n in changed))
" 2>/dev/null) || also_carries=""

  if [ -n "$also_carries" ]; then
    final_message="${message}

Also carries current index rows for tasks: ${also_carries}"
  fi
fi

full_message="${final_message}

Session: ${session_id}
"

# --- V12: index-equivalence guard for the cached-untracking shape (only when
# cached_untracking_pathspecs is non-empty; a no-op array check otherwise) ---
# `git commit -- <pathspec>` cannot express this shape at all: it has `--only` semantics and
# re-reads the working tree fresh for each named path AT COMMIT TIME, so a path staged as deleted
# but still present on disk yields "nothing to commit" with HEAD unmoved -- verified empirically
# across a directory pathspec, an explicit HEAD-tracked file list, and an explicit `--only`
# invocation alike; pathspec granularity is irrelevant, the hazard is in `--only` semantics
# itself. The only form that CAN commit it is a BARE `git commit` (the whole staged index) --
# exactly the hazard this script exists to prevent for every OTHER caller (see this script's own
# top-of-file rationale). This guard proves the staged index is EXACTLY the declared scope before
# taking that bare-commit path, so it can only ever commit what the caller actually asked for,
# never anything wider: `git diff --cached --name-only HEAD` (the WHOLE staged index) must equal
# `git diff --cached --name-only HEAD -- "${filtered_pathspecs[@]}"` (the SAME diff restricted to
# the declared pathspec set, via git's own resolver -- honors `:(exclude)` entries exactly as
# `git commit --` would have). Any discrepancy means foreign staged content outside the declared
# scope slipped in (e.g. a concurrent writer sharing this working tree) -- refuse with `exit 2`,
# naming the offending paths, textually distinct from both the V3 and V7 refusals, rather than
# ever widen the commit to cover them.
cached_untracking_bare_commit="false"
if [ "${#cached_untracking_pathspecs[@]}" -gt 0 ]; then
  v12_whole_index=""
  v12_scoped_index=""
  v12_whole_index="$(git diff --cached --name-only HEAD 2>/dev/null | sort -u)" || v12_whole_index=""
  v12_scoped_index="$(git diff --cached --name-only HEAD -- "${filtered_pathspecs[@]}" 2>/dev/null | sort -u)" || v12_scoped_index=""
  if [ "$v12_whole_index" = "$v12_scoped_index" ]; then
    cached_untracking_bare_commit="true"
    echo "NOTE: git-commit-scoped.sh is committing ${#cached_untracking_pathspecs[@]} pathspec(s) as a cached-untracking shape (Verified Finding V11) — every file HEAD tracks under them is staged as a pure deletion (e.g. \`git rm -r --cached\`) while remaining present on disk. This is NOT the source half of a directory move (the separate fully-staged-deletion carve-out elsewhere in this script): that shape requires content GONE from the working tree; this one requires it PRESENT. Committed via a bare 'git commit' proven index-equivalent to the declared pathspec set (Verified Finding V12). Path(s): ${cached_untracking_pathspecs[*]}" >&2
  else
    v12_foreign="$(comm -23 <(printf '%s\n' "$v12_whole_index") <(printf '%s\n' "$v12_scoped_index") 2>/dev/null)" || v12_foreign=""
    echo "ERROR: git-commit-scoped.sh refuses to commit — this invocation includes a cached-untracking pathspec (Verified Finding V11), which can only be committed via a bare 'git commit' covering the WHOLE staged index (Verified Finding V12), but the staged index also carries content OUTSIDE the declared pathspec set, which a bare commit would widen into -- rather than commit wider, this refuses. Foreign staged path(s): ${v12_foreign}" >&2
    exit 2
  fi
fi

# --- V15: commit-time citation / BLOCKING record-versioning content gate ---------------------
# Unlike V2-V14 above (which classify PATHSPECS into staging outcomes), V15 scans the CONTENT of
# what is about to be committed: every added line across the staged diff restricted to this
# invocation's own declared pathspec set (filtered_pathspecs/pathspecs -- the same scope `git
# commit --` below is about to commit, never the whole staged index), for an unexempted
# task-number citation (rules/no-task-references-in-deliverables.md) or a BLOCKING
# record-versioning violation (rules/no-record-versioning-in-deliverables.md). This REPLACES the
# per-edit PreToolUse:Edit write-time guard for both rules (see hooks/validate-no-task-
# references.sh and hooks/validate-no-record-versioning.sh), which reconstructed the whole
# post-edit file on every Edit -- O(file size) per edit, not O(diff size) per commit. Delegates
# to the standalone scripts/check-staged-citations.sh (never reimplements its pattern/exemption
# logic); runs BEFORE the commit attempt, scoped to filtered_pathspecs, so nothing can land that
# this gate would have refused. Fails LOUD on the scanner's own environment error (its exit 2),
# since a commit gate that cannot determine cleanliness must never proceed as if it had.
if [ "${#filtered_pathspecs[@]}" -gt 0 ]; then
  v15_citation_output=""
  v15_citation_rc=0
  v15_citation_output="$(bash "${SCRIPT_DIR}/check-staged-citations.sh" "${filtered_pathspecs[@]}" 2>&1)" || v15_citation_rc=$?
  if [ "$v15_citation_rc" -eq 1 ]; then
    echo "ERROR: git-commit-scoped.sh refuses to commit — a staged added line carries an unexempted task-number citation or a BLOCKING record-versioning violation (V15). Details:" >&2
    echo "$v15_citation_output" >&2
    exit 11
  elif [ "$v15_citation_rc" -ne 0 ]; then
    echo "ERROR: git-commit-scoped.sh refuses to commit — the commit-time citation gate (check-staged-citations.sh) could not run cleanly (exit $v15_citation_rc), and this gate fails loud rather than silently skipping the scan. Details:" >&2
    echo "$v15_citation_output" >&2
    exit 11
  fi
fi

# --- V16: commit-MESSAGE-content gate (context/contracts/scribe-prose.md section 1) -----------
# Unlike V15 above (which scans the staged DIFF's content), V16 scans the fully-constructed
# commit MESSAGE itself ($full_message, already carrying the mandatory Session: trailer appended
# above) for the BLOCKING rules scripts/lib/scribe-prose-patterns.sh implements: subject shape,
# subject length, the Session: trailer's format-if-present, and an attribution trailer's
# format-if-present. Runs BEFORE the commit attempt, exactly like V15, so nothing can land that
# this gate would have refused. Fails LOUD if the shared library cannot be sourced, the same
# polarity V15 takes on its own scanner's environment error — a commit gate that cannot
# determine conformance must never proceed as if it had.
v16_prose_lib="${SCRIPT_DIR}/lib/scribe-prose-patterns.sh"
if [ ! -f "$v16_prose_lib" ]; then
  echo "ERROR: git-commit-scoped.sh refuses to commit — the commit-message content gate's shared library (scripts/lib/scribe-prose-patterns.sh) is missing, and this gate fails loud rather than silently skipping the scan." >&2
  exit 12
fi
# shellcheck source=/dev/null
if ! source "$v16_prose_lib"; then
  echo "ERROR: git-commit-scoped.sh refuses to commit — the commit-message content gate's shared library (scripts/lib/scribe-prose-patterns.sh) failed to source, and this gate fails loud rather than silently skipping the scan." >&2
  exit 12
fi
v16_prose_output=""
v16_prose_rc=0
v16_prose_output="$(scribe_validate_message "$full_message" 2>&1)" || v16_prose_rc=$?
if [ "$v16_prose_rc" -ne 0 ]; then
  echo "ERROR: git-commit-scoped.sh refuses to commit — the commit message violates a BLOCKING rule of context/contracts/scribe-prose.md section 1 (V16). Details:" >&2
  echo "$v16_prose_output" >&2
  exit 12
fi

# --- git commit, with one bounded retry (short randomized backoff) specifically for an
# index.lock failure — the residual race that remains when the mutex fails open above. ---
# `if VAR=$(cmd); then ... else status=$?; fi` rather than a bare `VAR=$(cmd)` followed by
# `status=$?`: git commit's exit code 1 ("nothing to commit") is a DOCUMENTED, routine outcome
# (see this script's own header), not an error -- under `set -e` a bare failing assignment would
# abort the script on this line, before commit_exit could ever be captured, the index.lock retry
# could run, or this script's own documented exit-code contract could be honored. Wrapping the
# assignment in the `if` test is `-e`-exempt and preserves the captured status exactly, mirroring
# the same fix applied to state-write.sh and task-lock.sh's cmd_acquire_retry.
#
# run_scoped_commit: selects the bare `git commit` form (V12 above, the cached-untracking shape)
# or the ordinary pathspec-scoped form -- a single choice point so both the first attempt and the
# index.lock retry below stay in sync without duplicating the branch.
run_scoped_commit() {
  if [ "$cached_untracking_bare_commit" = "true" ]; then
    git commit -m "$full_message" 2>&1
  else
    git commit -m "$full_message" -- "${pathspecs[@]}" 2>&1
  fi
}

if commit_output=$(run_scoped_commit); then
  commit_exit=0
else
  commit_exit=$?
fi

if [ "$commit_exit" -ne 0 ] && echo "$commit_output" | grep -qi 'index\.lock'; then
  echo "$commit_output" >&2
  echo "NOTE: git commit hit index.lock contention; retrying once after a short backoff." >&2
  sleep "0.$(( (RANDOM % 5) + 1 ))"
  if commit_output=$(run_scoped_commit); then
    commit_exit=0
  else
    commit_exit=$?
  fi
fi

echo "$commit_output"

# --- commit_benign_noop classification: a nonzero commit_exit is a benign, routine no-op ONLY
# when commit_output matches one of git's own three fixed "nothing to commit" literals -- never
# any repository-specific hook text, so this stays hook-agnostic across every deploy. Every other
# nonzero commit_exit (most commonly a pre-commit hook refusing the attempt) is NOT benign and
# must not be characterized as such below. ---
commit_benign_noop=false
if [ "$commit_exit" -ne 0 ] && echo "$commit_output" | grep -qiE 'nothing to commit|nothing added to commit|no changes added to commit'; then
  commit_benign_noop=true
fi

# --- V8 post-commit integrity gate: verify every V8-snapshotted path actually landed in HEAD as
# intended. Runs unconditionally here (regardless of commit_exit, and BEFORE the V6 gate below so
# V8's own diagnostic is never suppressed by V6's exit 4 — the two gates are independent and
# additive, not mutually exclusive) and is a pure comparison: it never itself calls `exit`. The
# actual exit-code decision (new dedicated `5`, or preserving whatever commit_exit/V6 would have
# produced on their own) is made once, at the bottom of this script, after V6 has also run. ---
v8_mismatches=()
if [ "$v8_enabled" = "true" ] && [ "${#v8_intent[@]}" -gt 0 ]; then
  for v8_f in "${!v8_intent[@]}"; do
    v8_intended="${v8_intent[$v8_f]}"
    if v8_post_hash=$(git rev-parse --verify -q "HEAD:${v8_f}" 2>/dev/null); then
      v8_post_state="$v8_post_hash"
    else
      v8_post_state="absent"
    fi
    if [ "$v8_intended" = "absent" ]; then
      # Correct absence (a staged deletion, or the vacated half of a directory move) must compare
      # as a MATCH, exactly as V2/V7 already special-case it elsewhere in this script — never a
      # V8 mismatch. Only the inverse (intended absent, but somehow present in HEAD) is flagged.
      if [ "$v8_post_state" != "absent" ]; then
        v8_mismatches+=("${v8_f}:::present in HEAD (intended absent)")
      fi
    elif [ "$v8_post_state" = "absent" ]; then
      v8_mismatches+=("${v8_f}:::absent from HEAD")
    elif [ "$v8_post_state" != "$v8_intended" ]; then
      v8_mismatches+=("${v8_f}:::present with different content")
    fi
  done
fi

if [ "${#v8_mismatches[@]}" -gt 0 ] && { [ "$commit_exit" -eq 0 ] || [ "$commit_benign_noop" = "true" ]; }; then
  echo "ERROR: git-commit-scoped.sh detected a PARTIAL commit — one or more named positive pathspecs did not land in HEAD as intended (Verified Finding V8). This is the silent-staging-drop defect: the V7 index verification above proves only that staging COULD succeed, never what 'git commit -- <pathspec>' actually snapshotted, because git re-reads the working tree fresh for each named path at commit time rather than committing whatever git add last staged. Mismatching path(s):" >&2
  for v8_m in "${v8_mismatches[@]}"; do
    echo "  - ${v8_m%%:::*} (${v8_m#*:::})" >&2
  done
fi

# --- V6 safety gate: refuse to report an ambiguous "nothing to commit" when a pathspec was
# genuinely dropped. Fires ONLY when a drop occurred AND the commit attempt produced no commit --
# an all-resolve caller (dropped_pathspecs empty) always falls through to the unchanged NOTE/exit
# below, which is the dispatch's HARD CONSTRAINT. The array expansion is guarded behind the
# ${#dropped_pathspecs[@]} test so `set -u` never sees an unguarded empty-array expansion. ---
if [ "$commit_exit" -ne 0 ] && [ "${#dropped_pathspecs[@]}" -gt 0 ]; then
  echo "ERROR: git-commit-scoped.sh refuses to report success as plain \"nothing to commit\" -- one or more pathspecs were dropped as unmatched AND the commit attempt produced no commit (Verified Finding V6). Dropped path(s): ${dropped_pathspecs[*]}" >&2
  exit 4
fi

if [ "$commit_exit" -ne 0 ]; then
  if [ "$commit_benign_noop" = "true" ]; then
    echo "NOTE: Nothing to commit or git commit failed (non-blocking)" >&2
  else
    echo "ERROR: git-commit-scoped.sh's commit attempt was refused or failed (exit ${commit_exit}) -- this is BLOCKING; no commit was created, so this is not a case of a created commit silently dropping a staged path. A pre-commit hook refusing the attempt is the most likely cause. The captured cause and any remedy it names are reproduced below -- resolve it and retry; this outcome must be treated as blocking, never dismissed:" >&2
    echo "$commit_output" >&2
  fi
fi

# --- V8 exit-code decision: only a commit that WAS created (commit_exit 0) and still dropped a
# named path gets the new dedicated code 5 -- never folded into commit_exit, because the defining
# feature of this defect is that commit_exit is already 0. A nonzero commit_exit path (1, or V6's
# 4 above) already printed its own diagnostic and its own exit code; V8's ERROR above is additive
# observability for that path, not a code change, per the plan's explicit asymmetry. ---
if [ "${#v8_mismatches[@]}" -gt 0 ] && [ "$commit_exit" -eq 0 ]; then
  exit 5
fi

# --- V9 exit-code decision: a commit that WAS created (commit_exit 0) and still dropped one or
# more pathspecs as out-of-repository gets the new dedicated code 6 -- observability, not a
# refusal, since the valid paths already committed successfully. Placed AFTER the V8 branch above
# so V8's integrity failure keeps precedence (V8 and V9 cannot both fire for the same invocation:
# V8 requires commit_exit 0 and exits before this check runs). A nonzero commit_exit path (1, or
# V6's 4 above) already printed its own diagnostic and exit code; the out-of-repository WARN each
# dropped path already received above is additive observability for that path, not a code
# change. ---
if [ "${#out_of_repo_dropped[@]}" -gt 0 ] && [ "$commit_exit" -eq 0 ]; then
  exit 6
fi

# --- V10 exit-code decision: a commit that WAS created (commit_exit 0) and still dropped one or
# more pathspecs as outside the dispatching task's declared file_scope gets the new dedicated
# code 7 -- observability, not a refusal, since the valid paths already committed successfully.
# Placed AFTER the V9 branch above, so an invocation that trips BOTH V9 and V10 reports 6, not 7
# -- V9 keeps precedence by placement, exactly as V8 keeps precedence over V9 above. The
# all-dropped shape (every positive pathspec dropped by V10, nothing left to commit) never
# reaches this far: V3's post-filter refusal (exit 2, above the V2 loop's own call site) already
# fires first, since filtered_pathspecs itself is empty by then. The survivors-but-no-commit
# shape (some pathspecs dropped by V10, but the surviving ones carry no diff) stays V6's exit 4,
# via the same dropped_pathspecs wiring V10 also feeds -- this branch is reached only when
# commit_exit is 0, which that shape by definition is not. A nonzero commit_exit path (1, or V6's
# 4 above) already printed its own diagnostic and exit code; the out-of-scope WARN each dropped
# path already received above is additive observability for that path, not a code change. ---
if [ "${#containment_dropped[@]}" -gt 0 ] && [ "$commit_exit" -eq 0 ]; then
  exit 7
fi

# --- V13 exit-code decision (partial-ignore shape): a commit that WAS created (commit_exit 0)
# and still dropped one or more pathspecs as gitignored gets the new dedicated code 9 --
# observability, not a refusal, since the valid trackable sibling paths already committed
# successfully. Placed AFTER the V10 branch above (D3), giving the precedence chain 6 (V9) > 7
# (V10) > 9 (V13) by the same precedence-by-placement convention V9 and V10 already use relative
# to each other. The all-ignored shape (nothing survives to commit) never reaches this far: the
# V13 exit-8 gate above the V2 loop's own call site already fires first for that shape. ---
if [ "${#ignored_dropped[@]}" -gt 0 ] && [ "$commit_exit" -eq 0 ]; then
  echo "NOTE: git-commit-scoped.sh committed, but one or more pathspecs were dropped as gitignored (Verified Finding V13); this repository's own specs tree is partly gitignored, which is this repository's own configuration, not a staging failure. Path(s): ${ignored_dropped[*]}" >&2
  v13_record_skip_event 9
  exit 9
fi

# --- Final exit-code decision: a benign nothing-to-commit no-op always exits 1 (regardless of
# git's own raw exit status for that case), and a genuine commit refusal/failure -- the ERROR:
# branch printed just above -- exits 10, the one code git-commit-scoped.sh's own header
# documents as reserved for exactly this (never the conflated, ambiguous commit_exit passthrough
# this replaces). A commit that WAS created (commit_exit 0) falls through unchanged; every
# dedicated V6/V8/V9/V10/V13 code above already exited before reaching this point. ---
if [ "$commit_exit" -eq 0 ]; then
  exit 0
elif [ "$commit_benign_noop" = "true" ]; then
  exit 1
else
  exit 10
fi
