#!/usr/bin/env bash
# lean-challenge-snapshot.sh -- establishes the trusted Challenge module that Comparator
# integration requires (constraint C1: "no Challenge exists today").
#
# Given a task number and a target Lean project root, this script:
#   (a) resolves the task's plan file the same way lean-implementation-agent.md already does
#       (specs/{padded}_{slug}/plans/*.md, sort -V | tail -1),
#   (b) extracts the intended theorem STATEMENTS (route R1: the plan's own
#       `## Lean Challenge Statements` section) or, only as a loudly-degraded fallback for plans
#       authored before this feature existed, extracts them from the target project's git tree at
#       the plan's approval commit (route R2),
#   (c) cross-validates the declared identifier set against the plan's `**Goals**:` identifier
#       list, failing loudly on any disagreement,
#   (d) writes the assembled Challenge module, commits it into the TARGET PROJECT'S OWN git
#       history (the immutability mechanism `lean-comparator-run.sh --commit REF` already trusts),
#       and records a manifest pinning the resulting commit SHA plus an independent content hash,
#   (e) offers a Comparator-independent `--check` drift mode that compares the pinned Challenge
#       against the project's current working tree, so statement fidelity is enforceable today
#       with no Comparator binaries present.
#
# Full design record (R1-vs-R2 decision, storage/immutability mechanism, manifest schema,
# exit-code vocabulary, advisory-only gate decision, demonstrated behaviour):
#   agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md
#
# GATE STRENGTH: this script's `--check` verdict is ADVISORY ONLY, exactly like
# lean-comparator-run.sh's own verdict. A drift finding (exit 65) MUST NOT be interpreted by any
# caller as grounds to set verification_passed false, downgrade a task's status, or block
# completion -- that promotion is a separate, later, not-yet-made decision. This script IS
# invoked -- by the `lean-challenge-observe` post-task observer, both to produce a snapshot
# (resting_status planned) and to run --check (the implement-side resting statuses) -- but is
# still wired into no completion gate: an observer's own return code is recorded as one
# task_observer_run event and otherwise ignored, never read by any status or verification logic.
#
# Usage:
#   lean-challenge-snapshot.sh <task_number> <project_root> [--commit REF]
#     [--challenge-module NAME] [--force] [--dry-run [--compile]] [--json]
#   lean-challenge-snapshot.sh --check <task_number> <project_root> [--json]
#
# Required (both modes):
#   task_number    The task's plain integer task number (used to resolve its plan file and
#                  specs/{padded}_{slug}/ directory; also the source of the status-gate check).
#   project_root   Path to the target Lean project (a git repo) where the Challenge module is (or
#                  will be) committed.
#
# Snapshot-mode optional flags:
#   --commit REF          Commit/ref the R2 fallback resolves declarations against, and the ref
#                          the assembled module is written on top of. Default: HEAD of
#                          project_root at invocation time.
#   --challenge-module NAME
#                          The Lean module name (and, with a .lean suffix, the file name) the
#                          assembled Challenge is written as. Default: Challenge<task_number>,
#                          one slot per task, so no task's snapshot can overwrite another's.
#                          The default is computed after the task number is validated, not at
#                          variable-initialisation time; an explicit NAME always wins.
#   --force                Bypass the status-gate refusal (task status past `planned`) and the
#                          existing-manifest-overwrite refusal. Always prints a loud,
#                          incident-shaped warning when used past `planned` -- never a silent
#                          success. See the design record's "What Stops Regeneration" section.
#   --dry-run              Print the assembled module and the resolved theorem_names to stdout;
#                          perform NO filesystem or git side effects. Exits 0 on success.
#   --compile              Accepted ONLY together with --dry-run. After assembling the module,
#                          additionally COMPILES it -- in a scratch location that cannot write
#                          into project_root -- using project_root's own Lean toolchain and Lake
#                          environment, converting a silent declaration-boundary swallow (or any
#                          future variant of it) into a loud compile failure instead of relying on
#                          this script's own keyword enumeration. A compile FAILURE is FATAL (exit
#                          74, never advisory -- an assembled module that does not compile is not
#                          a usable Challenge). When no Lean toolchain or Lake project is
#                          detectable at project_root, the step announces a SKIP and leaves the
#                          exit status exactly as --dry-run alone would have left it -- an absent
#                          toolchain is not evidence of a broken module.
#   --json                  Emit the verdict record as one JSON object instead of key: value lines.
#
# Check-mode:
#   --check                Read-only statement-drift check against an existing manifest. Compares
#                          each named theorem's pinned (git-committed) signature against the
#                          same-named declaration in project_root's CURRENT working tree.
#                          Never writes, commits, or mutates anything, including the manifest.
#                          Identifier resolution, both here and at the R2 git-tree fallback below,
#                          excludes any `.lean` file under a numbered task directory (live
#                          `specs/{NNN}_{slug}/...` or archived `specs/archive/{NNN}_{slug}/...`)
#                          -- see LEAN_TASK_DIR_PATH_RE's own header comment. A numbered task
#                          directory may legitimately hold a research prototype re-declaring a
#                          pinned name; such a file is never a resolution candidate at either
#                          site. This narrows WHERE identifier resolution looks, never WHETHER a
#                          genuine ambiguity among LIBRARY declarations fails -- see exit 71 below.
#
# Exit codes (see the design record's "Exit-Code Vocabulary" section for the full table and the
# intentional alignment with lean-comparator-run.sh's own codes):
#   0   OK (snapshot succeeded, or --check found no drift, or --compile was skipped for lack of a
#       detectable toolchain/Lake project)
#   64  Usage error
#   65  Statement drift detected (--check mode only)
#   71  Config error -- identifier-set mismatch between `## Lean Challenge Statements` and
#       `**Goals**:`, or an identifier resolvable by neither R1 nor R2, or (in --check mode) a
#       named identifier absent from the current working tree, or a pinned name that resolves to
#       more than one declaration (ambiguous resolution, at either the --check site or the R2
#       fallback site -- a hard failure in both cases, never a best-effort guess, and never
#       weakened by the task-directory exclusion above, which narrows the candidate set and
#       leaves this ambiguity check itself unmodified)
#   72  Zero-goal plan -- the `## Lean Challenge Statements` section carries the
#       `<!-- lean-challenge-statements:none -->` marker and `**Goals**:` names no identifiers;
#       intentional, no Challenge/module/manifest/commit produced (no Comparator analogue).
#   73  Snapshot refused -- status-gate refusal (regeneration attempted past `planned`), or an
#       existing manifest without --force
#   74  --compile ran and the assembled module FAILED to compile. FATAL, never advisory -- unlike
#       --check's exit 65, this is not a downstream caller's promotion decision to make.
#
set -uo pipefail

# Repo root: three levels up from agent-system/extensions/lean/scripts/ when run from the source
# store, OR the project root when run from a deployed .claude/scripts/ copy (this script IS
# listed in manifest.json's provides.scripts and IS deployed executable into consumer trees --
# see manifest.json -- and is invoked directly by task number against a repo checkout, so it
# resolves specs/ relative to the CURRENT WORKING DIRECTORY, exactly like
# lean-comparator-run.sh's own plan-resolution convention. Callers MUST invoke this script from
# the repo root that owns the specs/{padded}_{slug}/ directory.

usage() {
  echo "Usage: lean-challenge-snapshot.sh <task_number> <project_root> [--commit REF] [--challenge-module NAME] [--force] [--dry-run [--compile]] [--json]" >&2
  echo "       lean-challenge-snapshot.sh --check <task_number> <project_root> [--json]" >&2
  exit 64
}

CHECK_MODE=false
DRY_RUN=false
FORCE=false
JSON_OUT=false
COMPILE=false
COMMIT_REF=""
# Deliberately EMPTY, not "Challenge": the default is PER-TASK and so cannot be computed before
# TASK_NUMBER is parsed and validated below, where `CHALLENGE_MODULE="Challenge${TASK_NUMBER}"`
# fills it in. One shared repo-root Challenge.lean meant every later task's snapshot
# wholesale-replaced the previous task's committed lines on the same path, which both made the
# landing verification refuse a task whose work was complete and broke the Comparator preflight's
# tip-hash check for every task but the newest snapshot-taker. An explicit --challenge-module
# still wins, since it is only ever set by the argument loop above this line.
CHALLENGE_MODULE=""
TASK_NUMBER=""
PROJECT_ROOT=""

POSITIONAL=()
# shellcheck disable=SC2034  # --commit's COMMIT_REF is accepted and documented in usage() as
# "the ref the R2 fallback resolves declarations against", but the snapshot-writing path below
# always pins COMMIT_SHA to `git rev-parse HEAD` and never consults COMMIT_REF -- a pre-existing
# gap, not introduced here. Kept (not deleted) to preserve the documented CLI flag's interface;
# wiring it up is a separate, functional fix outside this task's shellcheck-only scope.
while [ $# -gt 0 ]; do
  case "$1" in
    --check) CHECK_MODE=true; shift ;;
    --dry-run) DRY_RUN=true; shift ;;
    --force) FORCE=true; shift ;;
    --json) JSON_OUT=true; shift ;;
    --compile) COMPILE=true; shift ;;
    --commit)
      [ $# -ge 2 ] || usage
      COMMIT_REF="$2"; shift 2 ;;
    --challenge-module)
      [ $# -ge 2 ] || usage
      CHALLENGE_MODULE="$2"; shift 2 ;;
    -h|--help) usage ;;
    --*) echo "ERROR: unknown flag: $1" >&2; usage ;;
    *) POSITIONAL+=("$1"); shift ;;
  esac
done

if [ "${#POSITIONAL[@]}" -ne 2 ]; then
  echo "ERROR: expected exactly two positional arguments (task_number, project_root), got ${#POSITIONAL[@]}" >&2
  usage
fi
TASK_NUMBER="${POSITIONAL[0]}"
PROJECT_ROOT="${POSITIONAL[1]}"

if ! [[ "$TASK_NUMBER" =~ ^[0-9]+$ ]]; then
  echo "ERROR: task_number must be a positive integer, got: $TASK_NUMBER" >&2
  usage
fi

# The per-task slot. Flat and single-component on purpose: `Challenge936` is one Lean identifier,
# so `CHALLENGE_REL_PATH="${CHALLENGE_MODULE}.lean"`, the --compile scratch path,
# lean-comparator-run.sh's `lakefile_declares_lib` grep and its synthesised
# `[[lean_lib]] name = "$CHALLENGE_MODULE"` block all keep working with no module-to-path
# translation; a dotted `Challenge.Task936` would need one at every such site. It is also
# deterministic from the task number alone, which is what the one reader that passes no
# --challenge-module (lean-challenge-observe.sh) needs in order to find the slot at all.
[ -n "$CHALLENGE_MODULE" ] || CHALLENGE_MODULE="Challenge${TASK_NUMBER}"
if [ ! -d "$PROJECT_ROOT" ]; then
  echo "ERROR: project_root does not exist or is not a directory: $PROJECT_ROOT" >&2
  usage
fi
if $CHECK_MODE && { $DRY_RUN || $FORCE || $COMPILE; }; then
  echo "ERROR: --check is read-only and cannot be combined with --dry-run, --force, or --compile" >&2
  usage
fi
if $COMPILE && ! $DRY_RUN; then
  echo "ERROR: --compile is accepted only together with --dry-run" >&2
  usage
fi

PADDED_NUM=$(printf '%03d' "$TASK_NUMBER")

# ---------------------------------------------------------------------------
# Plan resolution -- reused verbatim from lean-implementation-agent.md's own convention.
# ---------------------------------------------------------------------------
PLAN_FILE=$(ls "specs/${PADDED_NUM}_"*/plans/*.md 2>/dev/null | sort -V | tail -1)
if [ -z "$PLAN_FILE" ]; then
  echo "ERROR: no plan file found for task $TASK_NUMBER (expected specs/${PADDED_NUM}_*/plans/*.md)" >&2
  exit 71
fi
TASK_DIR=$(dirname "$(dirname "$PLAN_FILE")")

# Path of the plan file EXPRESSED RELATIVE TO PROJECT_ROOT -- required by the R2 fallback, which
# resolves "the plan's approval commit" via `git -C "$PROJECT_ROOT" log -- <path>`. This assumes
# the plan and the target project's .lean sources share ONE git repository (the normal case for a
# lean/lean4 task: its own specs/{padded}_{slug}/ tree lives inside the Lean project it is a task
# for). When the plan is not tracked inside PROJECT_ROOT's own repository at all, R2 cannot find
# an approval commit and fails loudly (see extract_r2 below) rather than silently guessing.
PLAN_FILE_ABS=$(cd "$(dirname "$PLAN_FILE")" && pwd)/$(basename "$PLAN_FILE")
PROJECT_ROOT_ABS=$(cd "$PROJECT_ROOT" && pwd)
PLAN_FILE_REL=$(python3 -c "import os,sys; print(os.path.relpath(sys.argv[1], sys.argv[2]))" "$PLAN_FILE_ABS" "$PROJECT_ROOT_ABS")

MANIFEST_PATH="$TASK_DIR/challenge/manifest.json"
STATE_JSON="specs/state.json"

# ---------------------------------------------------------------------------
# --check: Comparator-independent statement-drift mode -- the task's stated INDEPENDENT VALUE.
# Compares each theorem_names identifier's PINNED signature (retrieved from the manifest's
# recorded commit -- never re-extracted from the current plan) against the same-named
# declaration in PROJECT_ROOT's CURRENT ON-DISK working tree (never git HEAD -- an uncommitted
# weakening must be caught too). Read-only: never writes, commits, or mutates anything, including
# the manifest.
#
# ADVISORY ONLY -- see the file header. A drift finding here MUST NOT be used to fail a task.
#
# Exit: 0 no drift; 65 drift (per-identifier diff on stderr); 71 config error (no manifest, a
# named identifier absent from the current tree, or ambiguous resolution).
# ---------------------------------------------------------------------------
# ---------------------------------------------------------------------------
# Shared, Unicode-aware Lean identifier pattern -- the ONE definition every declaration-boundary
# and identifier-harvest site below reads, so the Goals identifier set and the declared
# identifier set can never again disagree about how to spell a name.
#
# Accepts: a leading character that is a word character (Unicode category L/M/N/_) and not a
# digit, followed by any number of word characters or apostrophes. This matches `foo`, `foo_bar`,
# `foo'`, and non-ASCII Lean names such as `foo₁` or `αβ` IN FULL -- the previous ASCII-only class
# matched only the `foo` prefix of `foo₁`, which is the truncation that let a non-ASCII name
# collide with an unrelated declaration. It also accepts a leading subscript digit (Unicode
# category No, which `\d` does not cover); this over-acceptance is harmless, since no real Lean
# name has that shape and over-accepting it can never drop a real identifier.
#
# Also accepts zero or more trailing dotted segments, each itself a leading non-digit word
# character followed by any number of word characters or apostrophes (`Ok.adj`, `Foo.Bar.baz`) --
# the previous dot-free class matched only the bare `Ok` prefix of a dotted declaration name,
# which both harvested the wrong (ambiguous, non-unique) name on the declaration side and, on a
# backticked Goals bullet, terminated the leading identifier run one segment early. A bare
# trailing `.` is never consumed, since each dotted segment requires its own leading non-digit
# word character; this is what keeps a sentence-ending period off the end of a Goals bullet's
# identifier from ever being swallowed.
#
# Defined once as an exported shell variable, not a sibling Python module: every consuming site
# below is a separately quoted `<<'PYEOF'` heredoc, so no shell expansion reaches inside any of
# them and a literal string cannot be interpolated directly. Each heredoc instead reads this
# variable via `os.environ`, which needs no new deploy-manifest-registered file and leaves every
# heredoc's own argv contract unchanged.
# ---------------------------------------------------------------------------
export LEAN_IDENT_PATTERN="[^\W\d][\w']*(?:\.[^\W\d][\w']*)*"

# ---------------------------------------------------------------------------
# Shared declaration-boundary keyword alternation, exported the same way as LEAN_IDENT_PATTERN
# and read the same way (`os.environ`, inside each quoted heredoc).
#
# THREE SEPARATE ROLES, deliberately decoupled rather than conflated into one regex:
#
#   - BOUNDARY role (this alternation, LEAN_DECL_BOUNDARY_KW): recognizes every keyword that
#     starts a declaration -- theorem, lemma, def, instance, abbrev, AND variable -- with an
#     OPTIONAL identifier, since an anonymous `instance` or a multi-binder `variable` line has
#     none the boundary match itself needs. This is what decides where one declaration's text
#     ends and the next one's begins, so no `abbrev`, anonymous `instance`, or `variable` line
#     sitting between two theorems can ever be swallowed into a neighboring chunk -- a `variable`
#     line is recognized as its own boundary precisely so the PRECEDING forced declaration's
#     chunk stops before it, rather than extending through it and truncating it away at that
#     declaration's own top-level `:=` (the body-forcing role below).
#   - NAME-HARVEST role (LEAN_DECL_NAME_KW, narrower): only a boundary match whose keyword is
#     theorem/lemma/def/instance AND which carries a name contributes that name to the
#     cross-validated declared-identifier set. An `abbrev` or `variable` contributes no name; an
#     anonymous `instance` has none to contribute. This is UNCHANGED in breadth from before this
#     file recognized `abbrev`, an anonymous `instance`, or `variable` as boundaries at all, which
#     is what keeps a plan that passed before this widening still passing today.
#   - BODY-FORCING role: the SAME predicate as name-harvest (keyword in LEAN_DECL_NAME_KW and a
#     name present) decides which declaration's body is forced to `:= sorry`. A newly-recognized
#     `abbrev`, anonymous `instance`, or `variable` keeps its real content verbatim -- forcing a
#     `variable (f : Nat -> Nat)` line to `:= sorry` would destroy the binder every later forced
#     declaration in the same module needs in scope, exactly as `abbrev Bar := sorry` would break
#     every downstream theorem referencing `Bar`.
#
# Widening LEAN_DECL_BOUNDARY_KW alone, with name-harvest and body-forcing still keyed off
# LEAN_DECL_NAME_KW, is what stops a wider boundary match from also widening what counts as a
# required Goal or what gets its body destroyed.
# ---------------------------------------------------------------------------
export LEAN_DECL_BOUNDARY_KW="theorem|lemma|def|instance|abbrev|variable"
export LEAN_DECL_NAME_KW="theorem|lemma|def|instance"

# ---------------------------------------------------------------------------
# Shared identifier-resolution scope exclusion, exported the same way as
# LEAN_IDENT_PATTERN/LEAN_DECL_BOUNDARY_KW/LEAN_DECL_NAME_KW above (`os.environ`, inside each
# separately quoted `<<'PYEOF'` heredoc below -- no shell expansion reaches inside a quoted
# heredoc, so a literal cannot be interpolated directly).
#
# Matches a path, relative to the project root, that falls under a numbered task directory
# (live `specs/{NNN}_{slug}/...` or archived `specs/archive/{NNN}_{slug}/...`). A Python-compatible
# regex (non-capturing group), since both consuming sites below are Python, not bash.
#
# A numbered task directory holds task-management artifacts, which may legitimately include a
# research prototype re-declaring a pinned name -- such a file is never library source for
# identifier-resolution purposes at either site below, and is excluded from both candidate lists
# before any ambiguity logic runs.
#
# The `[0-9]{3}_` requirement immediately after the optional `archive/` segment is what keeps a
# non-numbered sibling -- `specs/evidence/` (a real, documented convention for committing
# genuine proof-relevant Lean content deliberately outside the resolved library roots, which
# MUST stay a resolution candidate) and a bare `specs/state.json` -- outside this exclusion. It
# also stops an optional-group-plus-separator ambiguity: a `specs/archive/state.json`-shaped
# path cannot satisfy the required `[0-9]{3}_` that follows the optional `archive/` segment, so
# it is never mistaken for a numbered task directory.
# ---------------------------------------------------------------------------
export LEAN_TASK_DIR_PATH_RE="^specs/(?:archive/)?[0-9]{3}_[^/]+/"

normalize_lean_header() {
  # Strips block comments (/- ... -/) and line comments (-- ...), then collapses all whitespace
  # (including newlines) to single spaces and trims. Documented limitation (stated, not papered
  # over): this does NOT perform alpha-renaming / binder-name normalisation -- a cosmetically
  # renamed bound variable is NOT absorbed and is reported as drift, per the phase's own
  # "anything it cannot decide is reported as drift, never silently passed" contract.
  python3 -c "
import re, sys
text = sys.stdin.read()
text = re.sub(r'/-.*?-/', ' ', text, flags=re.DOTALL)
text = re.sub(r'--[^\n]*', ' ', text)
text = re.sub(r'\s+', ' ', text).strip()
sys.stdout.write(text)
"
}

do_check() {
  local manifest_path="$1"
  echo "# lean-challenge-snapshot.sh --check verdict is ADVISORY ONLY -- see the file header." >&2
  echo "# It MUST NOT be used to set verification_passed false or block completion." >&2

  if [ ! -f "$manifest_path" ]; then
    echo "ERROR: no manifest found at $manifest_path -- run the snapshot (without --check) first." >&2
    exit 71
  fi

  local manifest_json commit challenge_path names_csv
  manifest_json=$(cat "$manifest_path")
  commit=$(python3 -c "import json,sys; print(json.load(sys.stdin)['commit'])" <<<"$manifest_json")
  challenge_path=$(python3 -c "import json,sys; print(json.load(sys.stdin)['challenge_path'])" <<<"$manifest_json")
  names_csv=$(python3 -c "import json,sys; print(','.join(json.load(sys.stdin)['theorem_names']))" <<<"$manifest_json")

  local pinned_module_file
  pinned_module_file=$(mktemp)
  if ! git -C "$PROJECT_ROOT" show "${commit}:${challenge_path}" > "$pinned_module_file" 2>/dev/null; then
    echo "ERROR: could not retrieve the pinned Challenge at commit ${commit}:${challenge_path}" >&2
    echo "       from $PROJECT_ROOT -- the trust anchor itself is unreadable." >&2
    rm -f "$pinned_module_file"
    exit 71
  fi

  # EVERY challenge slot any task has recorded, not only this task's own. Per-task slots are
  # co-resident at the project root, so a sibling task's slot is an identifier-resolution
  # candidate for THIS task's pinned names and would trip the "resolves to more than one
  # declaration" refusal below -- measured, not hypothetical: bare names recur across several
  # tasks' theorem_names in a real repository. The exclusion is driven by the same source the
  # slots themselves are -- the manifests -- rather than by a root-level `Challenge[0-9]+\.lean`
  # name pattern, which would re-hardcode the naming scheme in a second place and silently stop
  # working the moment an explicit --challenge-module is used.
  #
  # A manifest recorded for a DIFFERENT project_root contributes a path that simply does not
  # exist under this one, so no filter on `project_root` is needed: an absent path excludes
  # nothing. The task's own challenge_path is seeded first so the exclusion is never weaker than
  # it was before this widening, whatever the glob finds.
  local slots_file manifest_file
  slots_file=$(mktemp)
  printf '%s\n' "$challenge_path" > "$slots_file"
  for manifest_file in specs/*/challenge/manifest.json specs/archive/*/challenge/manifest.json; do
    [ -f "$manifest_file" ] || continue
    python3 -I -c 'import json, sys
try:
    with open(sys.argv[1], encoding="utf-8") as f:
        value = json.load(f).get("challenge_path")
    if isinstance(value, str) and value:
        print(value)
except Exception:
    pass' "$manifest_file" >> "$slots_file" 2>/dev/null || true
  done

  python3 - "$PROJECT_ROOT" "$challenge_path" "$names_csv" "$pinned_module_file" "$slots_file" <<'PYEOF'
import os
import re
import sys

project_root, challenge_path, names_csv, pinned_module_file, slots_file = sys.argv[1:6]
names = [n for n in names_csv.split(",") if n]
with open(pinned_module_file, encoding="utf-8") as f:
    pinned_module = f.read()

IDENT = os.environ["LEAN_IDENT_PATTERN"]
BOUNDARY_KW = os.environ["LEAN_DECL_BOUNDARY_KW"]
# BOUNDARY role only here, widened to agree with extract_r1()/extract_r2() about what counts
# as a declaration. The identifier is OPTIONAL to admit an anonymous `instance`. The modifier
# group is now CAPTURING (group 1, name is group 2) so headers_by_name() can exclude `private`
# candidates below: a pinned name can never legitimately resolve to a declaration that is not
# visible outside its own file, so admitting a private declaration as a match candidate is
# always a false collision, never the real target (observed: a private helper named
# `leadsTo?` in a different module was admitted as a second candidate for the pinned name
# `leadsTo`, producing a false "resolves to more than one declaration" error).
DECL_HEADER_RE = re.compile(
    r"(?m)^\s*(?:@\[[^\]]*\]\s*\n?\s*)?"
    r"((?:(?:private|protected|noncomputable|public|meta)\s+)*)"
    r"(?:" + BOUNDARY_KW + r")(?:\s+(" + IDENT + r"))?"
)


def find_sig_end(s):
    # End of a declaration's TYPE SIGNATURE -- what a header comparison must capture, never the
    # proof body. A signature ends at the first top-level ':=' (ordinary def/theorem body) OR at
    # the first line-initial '|' at depth 0 (an equation-compiler pattern-match arm, which never
    # follows a ':='). Checking only for ':=' left an equation-compiler-style declaration (no
    # top-level ':=' anywhere, e.g. `def foo : A -> B | .x => ... | .y => ...`) with
    # assign_pos == -1, so the caller fell back to the WHOLE chunk -- including every line up to
    # the next matched declaration boundary, which can run past the declaration's own body into
    # trailing `end`/`namespace`/`open` lines (observed: exactly this, on `minusSubstContext`,
    # reported as "statement drift" against a comparison string that was not a signature at all).
    depth = 0
    i = 0
    n = len(s)
    while i < n:
        if i == 0 or s[i - 1] == "\n":
            j = i
            while j < n and s[j] in " \t":
                j += 1
            if depth == 0 and j < n and s[j] == "|":
                return i
        c = s[i]
        if c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
        elif depth == 0 and s[i : i + 2] == ":=":
            return i
        i += 1
    return -1


def headers_by_name(text):
    matches = list(DECL_HEADER_RE.finditer(text))
    out = {}
    for idx, m in enumerate(matches):
        modifiers, name = m.group(1), m.group(2)
        if name is None or "private" in modifiers.split():
            continue
        start = m.start()
        end = matches[idx + 1].start() if idx + 1 < len(matches) else len(text)
        chunk = text[start:end]
        assign_pos = find_sig_end(chunk)
        header = chunk[:assign_pos] if assign_pos != -1 else chunk
        out.setdefault(name, []).append(header)
    return out

pinned_headers = headers_by_name(pinned_module)

import subprocess
import os

def find_lean_files(root):
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d not in (".git", ".lake", "lake-packages")]
        for fn in filenames:
            if fn.endswith(".lean"):
                yield os.path.join(dirpath, fn)

TASK_DIR_RE = re.compile(os.environ["LEAN_TASK_DIR_PATH_RE"])

current_headers = {}  # name -> list of (path, header)
# Every recorded challenge slot, this task's own first: see the shell-side comment that builds
# slots_file for why a sibling task's slot must be excluded too, and why the exclusion is driven
# by the manifests rather than by a name pattern.
excluded_abs = {os.path.normpath(os.path.join(project_root, challenge_path))}
try:
    with open(slots_file, encoding="utf-8") as f:
        for slot in f:
            slot = slot.strip()
            if slot:
                excluded_abs.add(os.path.normpath(os.path.join(project_root, slot)))
except OSError:
    pass  # the seeded own-path exclusion above still holds -- never weaker than before
for path in find_lean_files(project_root):
    if os.path.normpath(path) in excluded_abs:
        continue  # exclude every recorded Challenge artifact from the comparison target
    rel = os.path.relpath(path, project_root).replace(os.sep, "/")
    if TASK_DIR_RE.match(rel):
        continue  # exclude .lean files under a numbered task directory -- see LEAN_TASK_DIR_PATH_RE
    try:
        with open(path, encoding="utf-8") as f:
            content = f.read()
    except OSError:
        continue
    for name, headers in headers_by_name(content).items():
        if name not in names:
            continue
        for h in headers:
            current_headers.setdefault(name, []).append((path, h))

missing = [n for n in names if n not in current_headers]
ambiguous = {n: locs for n, locs in current_headers.items() if len(locs) > 1}

if missing:
    sys.stderr.write("ERROR: the following identifier(s) are absent from the current working tree ")
    sys.stderr.write(
        f"(searched under {project_root}, excluding the pinned Challenge itself and any "
        ".lean file under a numbered task directory):\n"
    )
    for n in missing:
        sys.stderr.write(f"  {n}\n")
    sys.exit(71)

if ambiguous:
    for n, locs in ambiguous.items():
        files = ", ".join(loc[0] for loc in locs)
        sys.stderr.write(f"ERROR: '{n}' resolves to more than one declaration in the current tree: {files}\n")
    sys.exit(71)

def norm(s):
    s = re.sub(r"/-.*?-/", " ", s, flags=re.DOTALL)
    s = re.sub(r"--[^\n]*", " ", s)
    return re.sub(r"\s+", " ", s).strip()

drifted = []
for n in names:
    pinned_h = norm(pinned_headers.get(n, [""])[0])
    current_h = norm(current_headers[n][0][1])
    if pinned_h != current_h:
        drifted.append((n, pinned_h, current_h))

if drifted:
    sys.stderr.write("STATEMENT DRIFT DETECTED (advisory only -- see file header):\n")
    for n, pinned_h, current_h in drifted:
        sys.stderr.write(f"  {n}:\n")
        sys.stderr.write(f"    recorded: {pinned_h}\n")
        sys.stderr.write(f"    current:  {current_h}\n")
    sys.exit(65)

sys.stdout.write("no drift: every named statement matches its pinned Challenge signature\n")
sys.exit(0)
PYEOF
  local check_status=$?
  rm -f "$pinned_module_file" "$slots_file"
  return $check_status
}

if $CHECK_MODE; then
  do_check "$MANIFEST_PATH"
  exit $?
fi

# ---------------------------------------------------------------------------
# ACCEPTED GOALS SURFACE -- read this before writing a plan's `**Goals**:` block for this tool.
#
#   RANGE: the Goals range starts at a line matching the column-0 `**Goals**` form OR the
#   `- **Goals**` list-item form (plan-format.md's own canonical template uses the list-item
#   form), with the colon AND any parenthetical before it both optional -- `**Goals**:`,
#   `**Goals**`, and `**Goals** (parenthetical):` (single-line or with the colon on a later
#   line) all establish the range identically. It ends at the next `**`-labeled line (e.g.
#   `**Non-Goals**:` in either form); `**Non-Goals**` itself can never start the range, because
#   the character immediately after `**` is `N`, not `G`.
#
#   PREAMBLE: any line before the range's FIRST bulleted (`- ...`) line is a preamble and is
#   never scanned for identifiers, however many backticks it contains. This is exactly the
#   shape plan-format.md documents: a `**Goals**:` label optionally followed by introductory
#   prose, then the actual `- \`name\`` bullets.
#
#   PER-BULLET LEADING IDENTIFIER RUN: each bulleted line contributes identifiers ONLY from its
#   own LEADING IDENTIFIER RUN -- the maximal run of backtick-delimited identifiers beginning at
#   the bullet's first non-whitespace content after its `- ` marker, with individual identifiers
#   separated only by whitespace, `,`, `/`, or the word `and`. The run ends at the first content
#   that is not such a token (a prose word, `--`, an em-dash, `:`, etc.), and everything from
#   there to the end of the line is descriptive prose, ignored by construction -- never scanned,
#   regardless of what it backticks. A bullet whose first content is not a backticked identifier
#   contributes nothing. Examples that conform: `` - `comm` -- commutativity of addition. ``,
#   `` - `a`, `b` and `c` -- the three lemmas this phase proves. ``. An example that does NOT
#   conform (contributes nothing): a bullet leading with a backticked file path, since a file
#   path is not identifier-class text.
#
#   KEYWORD DENYLIST: `LEAN_KEYWORDS` below still subtracts Lean's reserved keywords from
#   whatever the leading-run rule harvests, as a second, now largely redundant guard (the
#   leading-run rule already keeps a keyword mention OUT of the harvest whenever it sits in
#   trailing position) kept in place rather than removed.
#
#   NO SILENT FALLBACK: a Goals block with no conforming bullet harvests zero identifiers and
#   takes the "no identifiers found under **Goals**:" hard exit below -- a loud, actionable
#   failure naming the documented shape, never a silent omission.
# ---------------------------------------------------------------------------
extract_goal_names() {
  python3 - "$PLAN_FILE" <<'PYEOF'
import os
import re
import sys

plan_path = sys.argv[1]
text = open(plan_path, encoding="utf-8").read()
lines = text.split("\n")

IDENT = os.environ["LEAN_IDENT_PATTERN"]
# SHARED FRAGILITY: lean-plan-compliance-check.sh's own Goals-block `sed` range reader applies
# the same colon-optional widening independently (not shared code -- Python regex here, POSIX
# `sed` there). The two readers must not drift apart on which Goals-header shapes they accept;
# see the comment at that script's own `sed` call for its half of this cross-reference.
START_RE = re.compile(r'^-?\s?\*\*Goals\*\*')
END_RE = re.compile(r'^-?\s?\*\*[^G]')
BULLET_RE = re.compile(r'^\s*-\s*')
TOKEN_RE = re.compile(r"`(" + IDENT + r")`")
# LEADING-IDENTIFIER-RUN: the maximal prefix of a bullet's own content (after its `- ` marker)
# made up of backtick-delimited identifiers separated only by whitespace, `,`, `/`, or the word
# `and`. See the accepted-surface documentation above extract_goal_names() for the full rule.
LEADING_RUN_RE = re.compile(r"^(?:`" + IDENT + r"`|[\s,/]|and\b)+")

# SHARED FRAGILITY: lean-plan-compliance-check.sh carries its own, independently maintained
# bash-side LEAN_KEYWORDS list mirroring this one (not shared code across the two
# languages/implementations). A keyword added or removed here should be considered for that
# list too; see the comment at that script's own LEAN_KEYWORDS for its half of this
# cross-reference.
LEAN_KEYWORDS = {
    "theorem", "lemma", "def", "abbrev", "instance", "structure", "class", "inductive", "axiom",
    "sorry", "by", "let", "fun", "do", "match", "with", "where", "have", "show", "suffices",
    "calc", "exact", "from", "if", "then", "else", "end", "open", "import", "namespace",
    "section", "universe", "variable", "variables", "mutual", "noncomputable", "private",
    "protected", "partial", "unsafe", "deriving", "extends", "attribute", "local", "scoped",
    "macro", "syntax", "notation",
}

start_idx = None
for i, line in enumerate(lines):
    if START_RE.match(line):
        start_idx = i
        break

names = []
if start_idx is not None:
    end_idx = len(lines)
    for i in range(start_idx + 1, len(lines)):
        if END_RE.match(lines[i]):
            end_idx = i + 1  # inclusive, matching the original sed range's own inclusive end
            break
    block = lines[start_idx:end_idx]

    # Only a BULLETED line's own LEADING IDENTIFIER RUN contributes names (see the accepted-
    # surface documentation above this function). A non-bulleted line -- preamble prose before
    # the first bullet, prose between bullets, or a wrapped continuation line -- never matches
    # BULLET_RE and so is never scanned at all: the single per-line bullet check below is the
    # entire gate, covering the preamble case too without a dedicated flag for it.
    for line in block:
        bullet_m = BULLET_RE.match(line)
        if not bullet_m:
            continue
        run_m = LEADING_RUN_RE.match(line[bullet_m.end():])
        if not run_m:
            continue  # bullet's first content is not a backticked identifier -> contributes nothing
        names.extend(TOKEN_RE.findall(run_m.group(0)))

names = sorted(set(n for n in names if n not in LEAN_KEYWORDS))
sys.stdout.write("\n".join(names) + ("\n" if names else ""))
PYEOF
}

# ---------------------------------------------------------------------------
# R1: plan-declared statements -- extract every ```lean fenced block under
# `## Lean Challenge Statements`, concatenate in document order, and recognize every
# theorem/lemma/def/instance/abbrev declaration as its own chunk (so none of them can be
# swallowed into a neighbor's body). Only a theorem/lemma/def/named-instance chunk is forced to
# `:= sorry` and contributes its name to the cross-validated declared-identifier set; an abbrev
# or an anonymous instance keeps its real body verbatim and contributes no name, exactly as
# today -- see LEAN_DECL_BOUNDARY_KW/LEAN_DECL_NAME_KW's header comment for the full three-role
# separation this preserves.
#
# Exit status of extract_r1 (via the embedded python3 helper):
#   0  section found, at least one lean block present -> names/module written to the two temp
#      files passed as argv
#   1  section absent entirely -> caller falls back to R2 (Phase 3)
#   2  section present but contains zero ```lean fenced blocks -> hard error (malformed R1
#      section is never silently treated as "R1 absent")
#   3  section present, zero ```lean fenced blocks, and the zero-goal marker
#      (`<!-- lean-challenge-statements:none -->`) found in the section text -> caller treats
#      this as a deliberate no-op (ROUTE="zero-goal"), never a config error
# ---------------------------------------------------------------------------
extract_r1() {
  local plan_file="$1" names_out="$2" module_out="$3"
  python3 - "$plan_file" "$names_out" "$module_out" <<'PYEOF'
import os
import re
import sys

plan_path, names_out, module_out = sys.argv[1], sys.argv[2], sys.argv[3]
text = open(plan_path, encoding="utf-8").read()

m = re.search(r'^## Lean Challenge Statements\s*$', text, re.MULTILINE)
if not m:
    sys.exit(1)

rest = text[m.end():]
m2 = re.search(r'^## ', rest, re.MULTILINE)
section = rest[: m2.start()] if m2 else rest

blocks = re.findall(r'```lean\n(.*?)```', section, re.DOTALL)
if not blocks:
    if 'lean-challenge-statements:none' in section:
        sys.exit(3)
    sys.stderr.write(
        "ERROR: '## Lean Challenge Statements' section is present but contains no ```lean "
        "fenced blocks -- a malformed R1 section is never treated as R1-absent.\n"
    )
    sys.exit(2)

module_body = "\n".join(b.rstrip("\n") for b in blocks) + "\n"


def find_top_level_assign(s):
    depth = 0
    i = 0
    n = len(s)
    while i < n:
        c = s[i]
        if c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
        elif depth == 0 and s[i : i + 2] == ":=":
            return i
        i += 1
    return -1


IDENT = os.environ["LEAN_IDENT_PATTERN"]
BOUNDARY_KW = os.environ["LEAN_DECL_BOUNDARY_KW"]
NAME_KW = set(os.environ["LEAN_DECL_NAME_KW"].split("|"))
# BOUNDARY role (widened): recognizes theorem/lemma/def/instance/abbrev, with an OPTIONAL name,
# so no abbrev or anonymous instance sitting between two theorems can fall inside either one's
# chunk. The keyword is captured (group 1) so the name-harvest/body-forcing predicate below can
# read it back; the name is optional (group 2), since an anonymous instance has none.
DECL_RE = re.compile(
    r"(?m)^\s*(?:@\[[^\]]*\]\s*\n?\s*)?"
    r"(?:(?:private|protected|noncomputable|public|meta)\s+)*"
    r"(" + BOUNDARY_KW + r")(?:\s+(" + IDENT + r"))?"
)

matches = list(DECL_RE.finditer(module_body))


def is_forced(m):
    # NAME-HARVEST and BODY-FORCING roles (unchanged in breadth): only a match whose keyword is
    # theorem/lemma/def/instance AND which carries a name is a "real" declaration that
    # contributes a name and gets its body forced. An abbrev contributes no name and keeps its
    # body verbatim (a forced `abbrev Bar := sorry` would break every downstream reference to
    # `Bar`); an anonymous instance has no name to contribute and is left verbatim likewise.
    return m.group(1) in NAME_KW and m.group(2) is not None


declared_names = [mm.group(2) for mm in matches if is_forced(mm)]

# Force only the "real" declarations' bodies to `sorry`; an abbrev or anonymous instance keeps
# its chunk verbatim.
if matches:
    pieces = [module_body[: matches[0].start()]]
    for idx, mm in enumerate(matches):
        start = mm.start()
        end = matches[idx + 1].start() if idx + 1 < len(matches) else len(module_body)
        chunk = module_body[start:end]
        if not is_forced(mm):
            pieces.append(chunk)
            continue
        assign_pos = find_top_level_assign(chunk)
        if assign_pos == -1:
            pieces.append(chunk)
        else:
            head = chunk[:assign_pos].rstrip()
            trailing_newline = "\n" if chunk.endswith("\n") else ""
            pieces.append(head + " := sorry\n" + trailing_newline)
    module_body = "".join(pieces)

with open(module_out, "w", encoding="utf-8") as f:
    f.write(module_body)
with open(names_out, "w", encoding="utf-8") as f:
    # sorted() is Python's code-point order, already matching extract_goal_names()'s own
    # sorted() call below -- no change needed here.
    f.write("\n".join(sorted(set(declared_names))) + ("\n" if declared_names else ""))
sys.exit(0)
PYEOF
}

# ---------------------------------------------------------------------------
# Cross-validation: the R1/R2-declared identifier set MUST equal the **Goals**: identifier set.
# Hard 71 failure naming the specific offending identifiers on disagreement -- never a silent
# union, intersection, or warning.
# ---------------------------------------------------------------------------
cross_validate_identifiers() {
  local goals_file="$1" declared_file="$2"
  local only_in_goals only_in_declared
  # comm checks sortedness of, and merges, its two inputs under its OWN active collation, so both
  # files must already share one collation before reaching here. Pinning LC_ALL=C here as well
  # (in addition to the sort -u pin in extract_goal_names()) is defense-in-depth: unpinning either
  # site alone brings back false mismatches (or a silently missed real one) whenever a caller's
  # ambient locale differs from code-point order. Do not unpin this without re-verifying the
  # mixed-case suite case stays green.
  only_in_goals=$(LC_ALL=C comm -23 "$goals_file" "$declared_file")
  only_in_declared=$(LC_ALL=C comm -13 "$goals_file" "$declared_file")
  if [ -n "$only_in_goals" ] || [ -n "$only_in_declared" ]; then
    echo "ERROR: identifier-set mismatch between **Goals**: and the Challenge declarations." >&2
    if [ -n "$only_in_goals" ]; then
      echo "  named in **Goals**: but not declared: $(echo "$only_in_goals" | tr '\n' ' ')" >&2
    fi
    if [ -n "$only_in_declared" ]; then
      echo "  declared but not named in **Goals**:  $(echo "$only_in_declared" | tr '\n' ' ')" >&2
    fi
    exit 71
  fi
}

# ---------------------------------------------------------------------------
# R2: git-baseline extraction -- the loudly-degraded LEGACY FALLBACK, used only when the plan
# carries no `## Lean Challenge Statements` section at all. Every identifier named under
# **Goals**: must already exist as a real declaration in PROJECT_ROOT's git tree at the plan's
# approval commit; any that does not is a hard 71 failure naming that identifier -- R2 never
# emits a partial Challenge silently omitting an unresolvable name.
#
# extract_r2 <plan_file> <goals_file> <names_out> <module_out>
# ---------------------------------------------------------------------------
extract_r2() {
  local plan_file="$1" goals_file="$2" names_out="$3" module_out="$4"

  echo "================================================================================" >&2
  echo "DEGRADED FALLBACK (R2 -- git-baseline extraction)" >&2
  echo "  Plan file: $plan_file" >&2
  echo "  Reason:    this plan predates the '## Lean Challenge Statements' section (R1) and" >&2
  echo "             carries no such section. Falling back to extracting statements already" >&2
  echo "             present in $PROJECT_ROOT's git tree at the plan's approval commit." >&2
  echo "  R1 (plan-declared statements) is the PRIMARY route and should be used for any new" >&2
  echo "  lean/lean4 plan -- see challenge-snapshot.md for why R2 cannot serve a greenfield" >&2
  echo "  theorem (nothing to extract when no declaration exists yet)." >&2
  echo "================================================================================" >&2

  local approval_commit
  approval_commit=$(git -C "$PROJECT_ROOT" log -1 --format=%H -- "$PLAN_FILE_REL" 2>/dev/null || true)
  if [ -z "$approval_commit" ]; then
    echo "ERROR: R2 fallback could not resolve an approval commit for '$PLAN_FILE_REL' inside" >&2
    echo "       $PROJECT_ROOT's git history. R2 requires the plan and the target project's" >&2
    echo "       .lean sources to share one repository -- see challenge-snapshot.md." >&2
    exit 71
  fi
  echo "  Approval commit: $approval_commit" >&2

  python3 - "$PROJECT_ROOT" "$approval_commit" "$goals_file" "$names_out" "$module_out" <<'PYEOF'
import os
import re
import subprocess
import sys

project_root, commit, goals_file, names_out, module_out = sys.argv[1:6]

with open(goals_file, encoding="utf-8") as f:
    names = [line.strip() for line in f if line.strip()]

def git(*args):
    return subprocess.run(
        ["git", "-C", project_root, *args],
        capture_output=True, text=True, check=False,
    )

tree = git("ls-tree", "-r", "--name-only", commit)
if tree.returncode != 0:
    sys.stderr.write(f"ERROR: R2 fallback could not list the tree at commit {commit}: {tree.stderr}\n")
    sys.exit(71)
TASK_DIR_RE = re.compile(os.environ["LEAN_TASK_DIR_PATH_RE"])
lean_files = [
    p for p in tree.stdout.splitlines()
    if p.endswith(".lean") and not TASK_DIR_RE.match(p)
]
# `git ls-tree -r --name-only` already yields repo-relative paths, so LEAN_TASK_DIR_PATH_RE
# applies directly here with no path computation -- unlike the --check site above, which must
# first compute a project-root-relative path. See LEAN_TASK_DIR_PATH_RE's own header comment for
# what this excludes and why (a numbered task directory, live or archived, never library source
# for identifier-resolution purposes).

IDENT = os.environ["LEAN_IDENT_PATTERN"]
BOUNDARY_KW = os.environ["LEAN_DECL_BOUNDARY_KW"]
NAME_KW = set(os.environ["LEAN_DECL_NAME_KW"].split("|"))
# BOUNDARY role (widened): recognizes theorem/lemma/def/instance/abbrev, with an OPTIONAL name,
# so an abbrev or anonymous instance sitting between two wanted declarations in the git tree
# never gets folded into a neighboring chunk. NAME-HARVEST/BODY-FORCING role (unchanged in
# breadth, applied below via `m.group(1) in NAME_KW`): only a theorem/lemma/def/named-instance
# match can resolve a wanted Goals name -- an abbrev or anonymous instance is never treated as
# the declaration satisfying a wanted name, even if it happens to share that name.
DECL_HEADER_RE = re.compile(
    r"(?m)^\s*(?:@\[[^\]]*\]\s*\n?\s*)?"
    r"(?:(?:private|protected|noncomputable|public|meta)\s+)*"
    r"(" + BOUNDARY_KW + r")(?:\s+(" + IDENT + r"))?"
)

def find_top_level_assign_or_by(s):
    depth = 0
    i = 0
    n = len(s)
    while i < n:
        c = s[i]
        if c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
        elif depth == 0 and s[i : i + 2] == ":=":
            return i
        i += 1
    return -1

# name -> list of (file, declaration_text, import_lines)
found = {}
file_cache = {}
for path in lean_files:
    show = git("show", f"{commit}:{path}")
    if show.returncode != 0:
        continue
    content = show.stdout
    file_cache[path] = content
    matches = list(DECL_HEADER_RE.finditer(content))
    for idx, m in enumerate(matches):
        if m.group(1) not in NAME_KW:
            continue
        decl_name = m.group(2)
        if decl_name is None or decl_name not in names:
            continue
        start = m.start()
        end = matches[idx + 1].start() if idx + 1 < len(matches) else len(content)
        chunk = content[start:end]
        assign_pos = find_top_level_assign_or_by(chunk)
        header = chunk[:assign_pos].rstrip() if assign_pos != -1 else chunk.rstrip()
        decl_text = header + " := sorry\n"
        imports = [l for l in content.splitlines() if l.startswith("import ")]
        found.setdefault(decl_name, []).append((path, decl_text, imports))

missing = [n for n in names if n not in found]
ambiguous = {n: locs for n, locs in found.items() if len(locs) > 1}

if ambiguous:
    for n, locs in ambiguous.items():
        files = ", ".join(loc[0] for loc in locs)
        sys.stderr.write(
            f"ERROR: R2 fallback found more than one declaration named '{n}' at commit "
            f"{commit[:12]}: {files}. Extraction ambiguity is a hard error, never a "
            "best-effort guess.\n"
        )
    sys.exit(71)

if missing:
    sys.stderr.write(
        "ERROR: R2 fallback could not resolve the following identifier(s) as declarations in "
        f"{project_root}'s tree at commit {commit[:12]} (resolvable by neither R1 nor R2):\n"
    )
    for n in missing:
        sys.stderr.write(f"  {n}\n")
    sys.stderr.write("No Challenge content is emitted -- an incomplete Challenge is never produced.\n")
    sys.exit(71)

all_imports = []
seen_imports = set()
decl_texts = []
for n in names:
    path, decl_text, imports = found[n][0]
    for imp in imports:
        if imp not in seen_imports:
            seen_imports.add(imp)
            all_imports.append(imp)
    decl_texts.append(decl_text)

module_body = ""
if all_imports:
    module_body += "\n".join(all_imports) + "\n\n"
module_body += "\n".join(decl_texts)

with open(module_out, "w", encoding="utf-8") as f:
    f.write(module_body)
with open(names_out, "w", encoding="utf-8") as f:
    # sorted() is Python's code-point order, already matching extract_goal_names()'s own
    # sorted() call below -- no change needed here. Conditional trailing newline matches
    # extract_r1()'s own form, so an empty name set produces a true 0-byte file here too,
    # rather than a 1-byte "\n".
    f.write("\n".join(sorted(names)) + ("\n" if names else ""))
sys.exit(0)
PYEOF
  local r2_status=$?
  if [ "$r2_status" -ne 0 ]; then
    exit "$r2_status"
  fi
}

# ---------------------------------------------------------------------------
# --compile (opt-in, --dry-run only): converts a silent declaration-boundary swallow -- or any
# future variant of it this script's own keyword enumeration does not anticipate -- into a loud
# compile failure, by actually compiling the assembled module rather than only pattern-matching
# its text.
#
# DETECTION: a toolchain/Lake project is "detectable" only when BOTH hold: `lean` and `lake` are
# on PATH, AND project_root carries a Lake project file (`lakefile.toml` or `lakefile.lean`).
# Neither condition alone is sufficient -- a bare `lean`/`lake` on PATH with no Lake project at
# project_root cannot resolve the assembled module's imports, and a Lake project with no
# toolchain on PATH cannot be invoked at all.
#
# COMPILATION: the assembled module is written to a SCRATCH location (a fresh `mktemp -d`
# directory, never under project_root) so this step can never write into the target project.
# `lake env lean <scratch_file>` is invoked with the working directory set to project_root, so
# the project's own Lake environment (built dependencies, LEAN_PATH) resolves the module's
# imports even though the file itself lives outside project_root.
#
# RETURN: 0 if compilation succeeded OR was skipped (the caller's exit status is unaffected
# either way); non-zero (always 1, regardless of the real compiler's own exit code) if
# compilation was attempted and failed, which the caller turns into the FATAL exit 74 -- never
# advisory, unlike --check's exit 65.
#
# run_compile_check <module_file>
# ---------------------------------------------------------------------------
run_compile_check() {
  local module_file="$1"

  if ! command -v lean >/dev/null 2>&1 || ! command -v lake >/dev/null 2>&1; then
    echo "# compile: skipped -- no Lean toolchain ('lean'/'lake') found on PATH" >&2
    return 0
  fi
  if [ ! -f "$PROJECT_ROOT/lakefile.toml" ] && [ ! -f "$PROJECT_ROOT/lakefile.lean" ]; then
    echo "# compile: skipped -- $PROJECT_ROOT is not a Lake project (no lakefile.toml/lakefile.lean)" >&2
    return 0
  fi

  local scratch_dir scratch_file compile_output compile_rc
  scratch_dir=$(mktemp -d)
  scratch_file="$scratch_dir/${CHALLENGE_MODULE}.lean"
  cp "$module_file" "$scratch_file"

  compile_output=$(cd "$PROJECT_ROOT" && lake env lean "$scratch_file" 2>&1)
  compile_rc=$?
  rm -rf "$scratch_dir"

  if [ "$compile_rc" -ne 0 ]; then
    echo "# compile: FAILED -- the assembled module does not compile against $PROJECT_ROOT's" >&2
    echo "#          own Lean toolchain and Lake environment:" >&2
    echo "$compile_output" >&2
    return 1
  fi

  echo "# compile: OK -- the assembled module compiles against $PROJECT_ROOT's own toolchain" >&2
  return 0
}

# ---------------------------------------------------------------------------
# Main resolution: R1 first, R2 fallback only when the R1 section is entirely absent.
# ---------------------------------------------------------------------------
GOALS_FILE=$(mktemp)
NAMES_FILE=$(mktemp)
MODULE_FILE=$(mktemp)
cleanup_tmp() { rm -f "$GOALS_FILE" "$NAMES_FILE" "$MODULE_FILE"; }
trap cleanup_tmp EXIT

extract_goal_names > "$GOALS_FILE"

ROUTE=""
extract_r1 "$PLAN_FILE" "$NAMES_FILE" "$MODULE_FILE"
r1_status=$?
if [ "$r1_status" -eq 0 ]; then
  ROUTE="plan-declared"
elif [ "$r1_status" -eq 2 ]; then
  exit 71
elif [ "$r1_status" -eq 3 ]; then
  ROUTE="zero-goal"
else
  # R1 section entirely absent -> R2 fallback (Phase 3).
  extract_r2 "$PLAN_FILE" "$GOALS_FILE" "$NAMES_FILE" "$MODULE_FILE"
  ROUTE="git-baseline"
fi

# This guard fires unconditionally on EVERY route above, strictly before
# cross_validate_identifiers below -- an empty $GOALS_FILE can never reach cross-validation and
# vacuously pass. Do not re-litigate the "vacuous pass" theory without re-measuring every route
# against both --check and snapshot mode first.
#
# ROUTE="zero-goal" (the `<!-- lean-challenge-statements:none -->` marker was recognized) gets
# its own two-way branch: an empty $GOALS_FILE here is the deliberate, intentional no-op this
# marker exists to express (exit 72, informational, no Challenge/module/manifest/commit); a
# NON-empty $GOALS_FILE is a genuine self-inconsistency (the plan claims zero goals via the
# marker while `**Goals**:` names identifiers) and stays a hard 71 naming the offending
# identifiers. Every other route keeps today's exact unconditional message and exit 71,
# byte-for-byte unchanged.
if [ "$ROUTE" = "zero-goal" ]; then
  if [ ! -s "$GOALS_FILE" ]; then
    echo "# zero-goal: '## Lean Challenge Statements' carries the <!-- lean-challenge-statements:none --> marker and '**Goals**:' names no identifiers in $PLAN_FILE -- no Challenge, module, manifest, or commit produced." >&2
    exit 72
  else
    offending=$(tr '\n' ',' < "$GOALS_FILE" | sed 's/,$//')
    echo "ERROR: '## Lean Challenge Statements' carries the <!-- lean-challenge-statements:none --> marker but '**Goals**:' names identifiers ($offending) in $PLAN_FILE -- a zero-goal plan must leave '**Goals**:' empty too." >&2
    exit 71
  fi
elif [ ! -s "$GOALS_FILE" ]; then
  echo "ERROR: no identifiers found under **Goals**: in $PLAN_FILE -- nothing to snapshot." >&2
  exit 71
fi

cross_validate_identifiers "$GOALS_FILE" "$NAMES_FILE"

THEOREM_NAMES=$(tr '\n' ',' < "$NAMES_FILE" | sed 's/,$//')

if $DRY_RUN; then
  echo "# route: $ROUTE"
  echo "# theorem_names: $THEOREM_NAMES"
  echo "---"
  cat "$MODULE_FILE"
  if $COMPILE; then
    if ! run_compile_check "$MODULE_FILE"; then
      exit 74
    fi
  fi
  exit 0
fi

# ---------------------------------------------------------------------------
# Status gate -- the process-level guard against regeneration after implementation has started.
# Only {not_started, researching, researched, planning, planned} are allowed without --force; any
# later status (implementing, pr_ready, completed, blocked, partial, abandoned, expanded) is
# refused with exit 73, since a Challenge must predate implementation to certify anything.
# ---------------------------------------------------------------------------
read_task_status() {
  python3 - "$STATE_JSON" "$TASK_NUMBER" <<'PYEOF'
import json
import sys

state_path, task_number = sys.argv[1], int(sys.argv[2])
try:
    with open(state_path, encoding="utf-8") as f:
        data = json.load(f)
except (OSError, json.JSONDecodeError) as e:
    sys.stderr.write(f"ERROR: could not read/parse {state_path}: {e}\n")
    sys.exit(2)

for entry in data.get("active_projects", []):
    if entry.get("project_number") == task_number:
        print(entry.get("status", ""))
        sys.exit(0)
sys.exit(1)
PYEOF
}

PRE_IMPLEMENTATION_STATUSES="not_started researching researched planning planned"

TASK_STATUS=""
if [ -f "$STATE_JSON" ]; then
  set +e
  TASK_STATUS=$(read_task_status)
  status_lookup_rc=$?
  set -e 2>/dev/null || true
  set -uo pipefail
  if [ "$status_lookup_rc" -eq 2 ]; then
    echo "ERROR: could not read $STATE_JSON" >&2
    exit 71
  fi
fi

is_pre_implementation() {
  local s="$1"
  for allowed in $PRE_IMPLEMENTATION_STATUSES; do
    [ "$s" = "$allowed" ] && return 0
  done
  return 1
}

if [ -n "$TASK_STATUS" ] && ! is_pre_implementation "$TASK_STATUS"; then
  if ! $FORCE; then
    echo "ERROR: snapshot refused -- task $TASK_NUMBER's status is '$TASK_STATUS' (past 'planned')." >&2
    echo "       A Challenge must predate implementation to certify anything; re-run with --force" >&2
    echo "       only if you understand the consequences (see below)." >&2
    exit 73
  fi
  echo "================================================================================" >&2
  echo "INCIDENT: --force bypassing the status gate for task $TASK_NUMBER" >&2
  echo "  Current status: $TASK_STATUS (past 'planned')" >&2
  echo "  Any previously recorded manifest SHA at $MANIFEST_PATH is now STALE for any caller" >&2
  echo "  still holding it -- a Challenge produced after implementation has started certifies" >&2
  echo "  nothing about what the implementation agent actually saw." >&2
  echo "================================================================================" >&2
fi

if [ -f "$MANIFEST_PATH" ] && ! $FORCE; then
  echo "ERROR: snapshot refused -- manifest already exists at $MANIFEST_PATH. Use --force to" >&2
  echo "       overwrite (this does NOT change what any already-recorded commit SHA points to)." >&2
  exit 73
fi

# ---------------------------------------------------------------------------
# Write the assembled module, commit it into PROJECT_ROOT's own git history, and record the
# manifest. This is the immutability mechanism itself: `git show <SHA>:<path>` retrieves exactly
# these bytes forever, regardless of what happens to the working tree or HEAD afterward.
# ---------------------------------------------------------------------------
CHALLENGE_REL_PATH="${CHALLENGE_MODULE}.lean"
CHALLENGE_ABS_PATH="$PROJECT_ROOT_ABS/$CHALLENGE_REL_PATH"

CONTENT_SHA256=$(sha256sum "$MODULE_FILE" | awk '{print $1}')

cp "$MODULE_FILE" "$CHALLENGE_ABS_PATH"
git -C "$PROJECT_ROOT" add "$CHALLENGE_REL_PATH"
# --allow-empty: a regeneration whose content happens to be byte-identical to what is already
# committed (e.g. a --force re-run against an unchanged plan) must still produce a genuinely NEW
# commit -- every snapshot run is its own regeneration event and gets its own SHA in the
# manifest, never silently reusing a prior commit just because `git add` staged nothing.
git -C "$PROJECT_ROOT" commit -q --allow-empty -m "task ${TASK_NUMBER}: snapshot lean challenge statements"
COMMIT_SHA=$(git -C "$PROJECT_ROOT" rev-parse HEAD)

CREATED_AT=$(date -u +%Y-%m-%dT%H:%M:%SZ)

mkdir -p "$(dirname "$MANIFEST_PATH")"
python3 - "$MANIFEST_PATH" <<PYEOF
import json

manifest = {
    "schema_version": 1,
    "task_number": ${TASK_NUMBER},
    "plan_path": "${PLAN_FILE}",
    "project_root": "${PROJECT_ROOT_ABS}",
    "challenge_module": "${CHALLENGE_MODULE}",
    "challenge_path": "${CHALLENGE_REL_PATH}",
    "theorem_names": "${THEOREM_NAMES}".split(",") if "${THEOREM_NAMES}" else [],
    "route": "${ROUTE}",
    "commit": "${COMMIT_SHA}",
    "content_sha256": "${CONTENT_SHA256}",
    "created_at": "${CREATED_AT}",
}
with open("$MANIFEST_PATH", "w", encoding="utf-8") as f:
    json.dump(manifest, f, indent=2)
    f.write("\n")
PYEOF

if $JSON_OUT; then
  python3 -c "
import json
print(json.dumps({
    'route': '$ROUTE',
    'theorem_names': '$THEOREM_NAMES'.split(',') if '$THEOREM_NAMES' else [],
    'commit': '$COMMIT_SHA',
    'content_sha256': '$CONTENT_SHA256',
    'manifest_path': '$MANIFEST_PATH',
    'challenge_path': '$CHALLENGE_REL_PATH',
}))
"
else
  echo "route: $ROUTE"
  echo "theorem_names: $THEOREM_NAMES"
  echo "commit: $COMMIT_SHA"
  echo "content_sha256: $CONTENT_SHA256"
  echo "manifest_path: $MANIFEST_PATH"
  echo "challenge_path: $CHALLENGE_REL_PATH"
fi

exit 0
