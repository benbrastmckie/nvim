#!/usr/bin/env bash
# test-task-landing-verify.sh - Regression suite for scripts/task-landing-verify.sh: the landing
# predicate (V1 branch, V2 attribution, V3 path set, V4 blob equality, V5 nothing left behind),
# the landing proof, idempotence, and the inconclusive cases.
#
# Follows context/standards/shell-script-testing.md and this directory's house convention:
# common_test_pass/_fail from lib/common.sh, PASSED/FAILED counters, a mktemp -d workdir removed
# on EXIT. Every fixture is a scratch git repository under the workdir carrying its own copy of
# the script and the libraries it sources; none is built with a command that discards
# working-tree changes.
#
# MUTATION SEAMS. Each negative fixture is run twice: against the shipped script, which must
# refuse with the check's own exit code, and against a WEAKENED copy in which that one check is
# disabled, which must fail to refuse. The weakened copy is made here, by `sed` on the fixture's
# copy; the shipped script carries no seam. A seam whose `sed` no longer changes the script
# fails loudly, so a refactor cannot leave a negative fixture silently proving nothing.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED (or a required file or tool is
# missing, reported loudly rather than silently skipped).

# The `test && pass || fail` idiom is this directory's convention (the pass helper never fails),
# and the sed/jq programs below are single-quoted on purpose.
# shellcheck disable=SC2015,SC2016

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh disable=SC1091
source "$SCRIPT_DIR/../lib/common.sh"
SRC_SCRIPTS_DIR="$SCRIPT_DIR/.."
SUBJECT="$SRC_SCRIPTS_DIR/task-landing-verify.sh"

PASSED=0
FAILED=0

for required in "$SUBJECT" "$SRC_SCRIPTS_DIR/task-lock.sh" "$SRC_SCRIPTS_DIR/deploy-root-guard.sh" \
                "$SRC_SCRIPTS_DIR/lib/batch-admission-lib.sh"; do
  if [ ! -f "$required" ]; then
    echo "ERROR: test-task-landing-verify.sh cannot run -- missing required file: $required" >&2
    exit 1
  fi
done
for tool in git jq python3 sha256sum; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "ERROR: test-task-landing-verify.sh cannot run -- missing required tool: $tool" >&2
    exit 1
  fi
done

common_test_workdir_init

BRANCH="trunk"
SESSION="sess_fixture_landing"
OUT="$WORKDIR/out.txt"
RC=0

# Fixed identity: every fixture commit is made "now", after the fixture tasks' created time.
export GIT_AUTHOR_NAME=fixture GIT_AUTHOR_EMAIL=fixture@example.invalid
export GIT_COMMITTER_NAME=fixture GIT_COMMITTER_EMAIL=fixture@example.invalid
CREATED="2020-01-01T00:00:00Z"

# task-ref-ok:begin category 6-adjacent: every numbered commit subject from here to the matching
# end marker is synthetic fixture data. The script under test attributes commits by the literal
# subject convention, so the fixtures must carry concrete digits; none names a real task.

# mkrepo [with_record: true|false] -- a scratch repository on $BRANCH with fixture tasks 1, 2
# and 3 in specs/state.json, a plan for the first, and (by default) one batch record listing the
# first two. Echoes the repository root.
mkrepo() {
  local with_record="${1:-true}" d
  d="$(mktemp -d -p "$WORKDIR")"
  git -C "$d" init -q -b "$BRANCH"
  mkdir -p "$d/.claude/scripts/lib" "$d/src" "$d/specs/001_alpha/plans"
  cp -r "$SRC_SCRIPTS_DIR/lib/." "$d/.claude/scripts/lib/"
  cp "$SRC_SCRIPTS_DIR/task-lock.sh" "$SRC_SCRIPTS_DIR/deploy-root-guard.sh" "$SUBJECT" \
    "$d/.claude/scripts/"
  printf '.claude/\n' > "$d/.gitignore"
  echo base > "$d/src/a.txt"
  echo base > "$d/src/b.txt"
  echo base > "$d/src/shared.txt"
  jq -n --arg c "$CREATED" '{next_project_number: 4, active_projects: [
      {project_number: 1, project_name: "alpha", status: "implementing", created: $c},
      {project_number: 2, project_name: "beta", status: "implementing", created: $c},
      {project_number: 3, project_name: "gamma", status: "implementing", created: $c}]}' \
    > "$d/specs/state.json"
  cat > "$d/specs/001_alpha/plans/01_alpha.md" <<'PLAN'
# Implementation Plan: alpha

### Phase 1: Build the thing [COMPLETED]

### Phase 2: Polish the thing [COMPLETED WITH EXCLUSIONS]

### Phase 3: Never reached [NOT STARTED]
PLAN
  git -C "$d" add -- .gitignore src/a.txt src/b.txt src/shared.txt specs/state.json \
    specs/001_alpha/plans/01_alpha.md
  git -C "$d" commit -q -m "init"
  if [ "$with_record" = "true" ]; then
    mkdir -p "$d/specs/.orchestration/batch"
    jq -n --arg s "$SESSION" --arg b "$BRANCH" \
      '{schema: 1, session_id: $s, task_numbers: [1, 2], admitted_at: "2026-01-01T00:00:00Z",
        integration_branch: $b, integration_branch_declared: false, landing_proofs: []}' \
      > "$d/specs/.orchestration/batch/${SESSION}.json"
  fi
  echo "$d"
}

# commit <root> <subject> <path...> -- stage the named paths and commit them.
commit() {
  local d="$1" subject="$2"
  shift 2
  git -C "$d" add -- "$@"
  git -C "$d" commit -q -m "$subject"
}

# seed <root> -- two tasks interleaved on one branch, each commit also carrying a state file,
# and one commit belonging to no task.
seed() {
  local d="$1"
  echo 1a > "$d/src/a.txt"; echo s1 >> "$d/specs/state.marker"
  commit "$d" "task 1 phase 1: a" src/a.txt specs/state.marker
  echo 2b > "$d/src/b.txt"; echo s2 >> "$d/specs/state.marker"
  commit "$d" "task 2 phase 1: b" src/b.txt specs/state.marker
  echo 1a2 > "$d/src/a.txt"; echo s3 >> "$d/specs/state.marker"
  commit "$d" "task 1 phase 2: a again" src/a.txt specs/state.marker
  echo r > "$d/specs/ROADMAP.md"
  commit "$d" "roadmap: maintenance pass" specs/ROADMAP.md
}

# mkrepo_ignored <mechanism: gitignore|exclude> -- builds on mkrepo: a scratch repo carrying
# mkrepo's own tasks 1, 2, 3 with task 3 never touched by any commit (seed() never commits
# under it either), and the whole specs/ tree ignored via the named mechanism. A dedicated batch
# record lists task 3 alone, so the exemption's proof can be recorded and inspected. Mixed
# posture (specs/state.json and the plan file committed by mkrepo's own init commit, despite the
# tree-level ignore) is deliberate -- it is the same mixed posture specs-ignore-lib.sh's own
# header documents and exercises `--no-index` to answer correctly regardless of it. Echoes the
# repository root.
mkrepo_ignored() {
  local mechanism="$1" d
  d="$(mkrepo false)"
  case "$mechanism" in
    gitignore) printf '/specs/\n' >> "$d/.gitignore" ;;
    exclude)
      mkdir -p "$d/.git/info"
      printf '/specs/\n' >> "$d/.git/info/exclude"
      ;;
    *) echo "ERROR: unknown mkrepo_ignored mechanism $mechanism" >&2; exit 1 ;;
  esac
  mkdir -p "$d/specs/.orchestration/batch"
  jq -n --arg s "$SESSION" --arg b "$BRANCH" \
    '{schema: 1, session_id: $s, task_numbers: [3], admitted_at: "2026-01-01T00:00:00Z",
      integration_branch: $b, integration_branch_declared: false, landing_proofs: []}' \
    > "$d/specs/.orchestration/batch/${SESSION}.json"
  echo "$d"
}

record_of() { echo "$1/specs/.orchestration/batch/${SESSION}.json"; }

# verify <root> <task> [args...] -- run the fixture's copy; output in $OUT, status in $RC.
verify() {
  local d="$1" task="$2"
  shift 2
  bash "$d/.claude/scripts/task-landing-verify.sh" "$task" --session "$SESSION" "$@" >"$OUT" 2>&1
  RC=$?
}

# weaken <root> <seam> -- replace the fixture's copy with one in which <seam>'s check is
# disabled. Fails the suite when the seam's edit no longer changes the script.
weaken() {
  local d="$1" seam="$2" f="$1/.claude/scripts/task-landing-verify.sh" expr
  case "$seam" in
    V1) expr='s|^current_branch="\$\(git symbolic-ref .*$|current_branch="${integration_branch:-$(git symbolic-ref -q --short HEAD)}"|' ;;
    V2) expr='s|^subject_re="\^task \$\{task_number\}\(:. phase \)"$|subject_re="^task [0-9]+(:\| phase )"|' ;;
    V2-bound) expr='s|^  \[ "\$ct" -ge "\$created_epoch" \] 2>/dev/null && own\+=\("\$sha"\)$|  own+=("$sha")|' ;;
    V2-exempt) expr='s|^          \*\) all_specs="false"; break ;;$|          *) : ;;|' ;;
    V4) expr='s|^    refuse 12 |    : |' ;;
    V5) expr='s|^    refuse 13 |    : |' ;;
    *) echo "ERROR: unknown seam $seam" >&2; exit 1 ;;
  esac
  sed -i -E "$expr" "$f"
  if cmp -s "$f" "$SUBJECT"; then
    common_test_fail "mutation seam $seam still edits the script" "  the seam's sed matched nothing"
    return 1
  fi
  common_test_pass "mutation seam $seam still edits the script"
}
restore() { cp "$SUBJECT" "$1/.claude/scripts/task-landing-verify.sh"; }

expect_rc() {
  local label="$1" want="$2"
  if [ "$RC" = "$want" ]; then
    common_test_pass "$label"
  else
    common_test_fail "$label" "  want exit $want, got $RC: $(tr '\n' ' ' < "$OUT")"
  fi
}
expect_out() {
  local label="$1" needle="$2"
  if grep -qF -- "$needle" "$OUT"; then
    common_test_pass "$label"
  else
    common_test_fail "$label" "  output lacks '${needle}': $(tr '\n' ' ' < "$OUT")"
  fi
}
snapshot() { # <root> -- every ref, HEAD, and the batch record's bytes
  git -C "$1" for-each-ref
  git -C "$1" symbolic-ref -q HEAD || git -C "$1" rev-parse HEAD
  [ -f "$(record_of "$1")" ] && cksum < "$(record_of "$1")"
  return 0
}
proofs() { jq -r '.landing_proofs | length' "$(record_of "$1")"; }

# =====================================================================
echo ""
echo "--- positive: two interleaved tasks, one branch ---"
d="$(mkrepo)"; seed "$d"
verify "$d" 1
expect_rc "the first task passes on an interleaved branch" 0
expect_out "pass line names the verification" "LANDING-VERIFIED task 1"
if ! grep -q 'WARNING' "$OUT" && [ ! -e "$d/specs/.commit-lock" ]; then
  common_test_pass "the commit mutex is taken without a warning and released"
else
  common_test_fail "the commit mutex is taken without a warning and released" "  $(tr '\n' ' ' < "$OUT") $(ls -a "$d/specs")"
fi
COMMIT_MUTEX_HELD=1 bash "$d/.claude/scripts/task-landing-verify.sh" 1 --session "$SESSION" --check >"$OUT" 2>&1; RC=$?
expect_rc "a caller already holding the commit mutex runs as a guest" 0
verify "$d" 2
expect_rc "the second task passes on the same branch" 0
[ "$(proofs "$d")" = "2" ] \
  && common_test_pass "one proof per task is recorded" \
  || common_test_fail "one proof per task is recorded" "  got $(proofs "$d")"
[ "$(git -C "$d" symbolic-ref --short HEAD)" = "$BRANCH" ] \
  && common_test_pass "HEAD names the same branch after both landings" \
  || common_test_fail "HEAD names the same branch after both landings"
p1="$(jq -c '.landing_proofs[] | select(.task_number == 1)' "$(record_of "$d")")"
[ "$(jq -r '.paths | join(",")' <<<"$p1")" = "src/a.txt" ] \
  && common_test_pass "the path set excludes the state territory" \
  || common_test_fail "the path set excludes the state territory" "  got $(jq -c '.paths' <<<"$p1")"
[ "$(jq -r '.commits | length' <<<"$p1")" = "2" ] \
  && [ "$(jq -r '.end_commit' <<<"$p1")" = "$(git -C "$d" log --format=%H --grep='^task 1 phase 2' -1)" ] \
  && common_test_pass "the proof lists the task's commits and its end commit" \
  || common_test_fail "the proof lists the task's commits and its end commit" "  $p1"
[ "$(jq -c '.phases' <<<"$p1")" = '[{"phase":"1","name":"Build the thing"},{"phase":"2","name":"Polish the thing"}]' ] \
  && common_test_pass "the proof carries the plan's completed phases only" \
  || common_test_fail "the proof carries the plan's completed phases only" "  got $(jq -c '.phases' <<<"$p1")"
if [ "$(jq -r '[.session_id, .integration_branch, .tip_at_verification] | join(" ")' <<<"$p1")" \
     = "$SESSION $BRANCH $(git -C "$d" rev-parse HEAD)" ] \
   && [ "$(jq -r 'has("landed_at") and has("shared_paths") and has("source_store_commits")' <<<"$p1")" = "true" ]; then
  common_test_pass "the proof carries session, branch, tip and the remaining fields"
else
  common_test_fail "the proof carries session, branch, tip and the remaining fields" "  $p1"
fi

echo ""
echo "--- idempotence ---"
before="$(snapshot "$d")"
verify "$d" 1
expect_rc "a re-run after a recorded proof passes" 0
expect_out "the re-run says it is a no-op" "no-op"
[ "$(snapshot "$d")" = "$before" ] \
  && common_test_pass "the re-run appends nothing" \
  || common_test_fail "the re-run appends nothing"
echo finished >> "$d/specs/state.marker"
commit "$d" "task 1: complete implementation" specs/state.marker
verify "$d" 1
expect_rc "a re-run after a later state-only attributed commit passes" 0
[ "$(proofs "$d")" = "2" ] \
  && common_test_pass "the state-only commit does not become the end commit" \
  || common_test_fail "the state-only commit does not become the end commit" "  proofs=$(proofs "$d")"
echo 3a > "$d/src/a.txt"
commit "$d" "task 3 phase 1: a dependent task edits the same file" src/a.txt
verify "$d" 1
expect_rc "a dependent task editing the same file later does not fail the landed task" 0
verify "$d" 1 --print-body
expect_rc "--print-body exits 0" 0
expect_out "--print-body lists the phases" "- Phase 1: Build the thing"
expect_out "--print-body lists the attributed commits" "- $(git -C "$d" log --format=%H --grep='^task 1 phase 1' -1)"
expect_out "--print-body names the end commit" "End commit: $(git -C "$d" log --format=%H --grep='^task 1 phase 2' -1)"
verify "$d" 3 --print-body
[ "$RC" = "0" ] && [ ! -s "$OUT" ] \
  && common_test_pass "--print-body prints nothing for a task with no proof" \
  || common_test_fail "--print-body prints nothing for a task with no proof"

# =====================================================================
echo ""
echo "--- negative V5: work edited and never committed ---"
d="$(mkrepo)"; seed "$d"
echo 2b-more > "$d/src/b.txt"
weaken "$d" V5
verify "$d" 2 --check
expect_rc "OBSERVED-FAILING: with V5 disabled the uncommitted edit is not refused" 0
restore "$d"
before="$(snapshot "$d")"
verify "$d" 2
expect_rc "an edited, never-committed path refuses with the V5 exit code" 13
expect_out "the refusal names the path" "src/b.txt"
expect_out "the refusal names a remedy" "Remedy:"
[ "$(snapshot "$d")" = "$before" ] \
  && common_test_pass "the V5 refusal leaves every ref and the batch record byte-identical" \
  || common_test_fail "the V5 refusal leaves every ref and the batch record byte-identical"
verify "$d" 1
expect_rc "the sibling whose paths are clean still lands" 0

echo ""
echo "--- negative V5: a reported new file never committed ---"
d="$(mkrepo)"; seed "$d"
echo new > "$d/src/new.txt"
jq -n --arg abs "$d/src/a.txt" \
  '{modified_files: ["src/new.txt", $abs, "specs/state.json", "/outside/repo.txt", "../escape.txt"],
    source_store_commits: [{repository: "second-repo", commit: "abc123"}]}' > "$d/meta.json"
verify "$d" 2 --check
expect_rc "an untracked file the dispatch did not report is not this task's concern" 0
weaken "$d" V5
verify "$d" 2 --check --modified-files-from "$d/meta.json"
expect_rc "OBSERVED-FAILING: with V5 disabled the reported, uncommitted file is not refused" 0
restore "$d"
verify "$d" 2 --modified-files-from "$d/meta.json"
expect_rc "a reported file no commit carries refuses with the V5 exit code" 13
expect_out "the refusal names the reported file" "src/new.txt"
[ "$(proofs "$d")" = "0" ] \
  && common_test_pass "a refusal writes no proof" \
  || common_test_fail "a refusal writes no proof"
commit "$d" "task 2 phase 2: the new file" src/new.txt
verify "$d" 2 --modified-files-from "$d/meta.json"
expect_rc "committing the reported file under the task's subject clears the refusal" 0
[ "$(jq -c '.landing_proofs[0].source_store_commits' "$(record_of "$d")")" = '[{"repository":"second-repo","commit":"abc123"}]' ] \
  && common_test_pass "reported second-repository commits are copied into the proof" \
  || common_test_fail "reported second-repository commits are copied into the proof"
verify "$d" 2 --print-body
expect_out "--print-body lists second-repository commits" "- second-repo abc123"

# =====================================================================
echo ""
echo "--- negative V4: a foreign commit over a task's path after its end commit ---"
d="$(mkrepo)"; seed "$d"
echo clobber > "$d/src/a.txt"
commit "$d" "core: hand edit" src/a.txt
foreign="$(git -C "$d" rev-parse --short HEAD)"
weaken "$d" V4
verify "$d" 1 --check
expect_rc "OBSERVED-FAILING: with V4 disabled the overwritten path is not refused" 0
restore "$d"
before="$(snapshot "$d")"
verify "$d" 1
expect_rc "a path changed after the end commit refuses with the V4 exit code" 12
expect_out "the refusal names the path" "src/a.txt"
expect_out "the refusal names the offending commit" "$foreign core: hand edit"
[ "$(snapshot "$d")" = "$before" ] \
  && common_test_pass "the V4 refusal leaves every ref and the batch record byte-identical" \
  || common_test_fail "the V4 refusal leaves every ref and the batch record byte-identical"
verify "$d" 2
expect_rc "the sibling whose paths are untouched still lands" 0
[ "$(jq -r '[.landing_proofs[].task_number] | join(",")' "$(record_of "$d")")" = "2" ] \
  && common_test_pass "only the sibling has a proof" \
  || common_test_fail "only the sibling has a proof"

# =====================================================================
echo ""
echo "--- positive V4: a foreign commit appends to a task's path after its end commit ---"
d="$(mkrepo)"; seed "$d"
echo appended >> "$d/src/a.txt"
commit "$d" "core: append a line" src/a.txt
foreign="$(git -C "$d" rev-parse --short HEAD)"
weaken "$d" V4
verify "$d" 1 --check
expect_rc "OBSERVED-FAILING: with V4 disabled the appended path is not refused" 0
restore "$d"
verify "$d" 1
expect_rc "a path whose own added content survives verbatim at the tip passes by exemption" 0
expect_out "the pass line names the exemption, not plain blob equality" "LANDING-EXEMPT"
expect_out "the exemption names the path" "src/a.txt"
expect_out "the exemption names the offending (non-conflicting) commit" "$foreign core: append a line"
p1="$(jq -c '.landing_proofs[] | select(.task_number == 1)' "$(record_of "$d")")"
[ "$(jq -r '.v4.disposition' <<<"$p1")" = "exemption" ] \
  && common_test_pass "the proof records the V4 exemption disposition" \
  || common_test_fail "the proof records the V4 exemption disposition" "  got $(jq -c '.v4' <<<"$p1")"
[ -n "$(jq -r '.v4.reason' <<<"$p1")" ] \
  && common_test_pass "the proof's v4 object carries a non-empty reason" \
  || common_test_fail "the proof's v4 object carries a non-empty reason"
verify "$d" 2
expect_rc "the sibling whose paths are untouched still lands via plain blob equality" 0
p2="$(jq -c '.landing_proofs[] | select(.task_number == 2)' "$(record_of "$d")")"
[ "$(jq -r '.v4.disposition' <<<"$p2")" = "blob_equality" ] \
  && common_test_pass "an undiverged task's proof still records plain blob_equality" \
  || common_test_fail "an undiverged task's proof still records plain blob_equality" "  got $(jq -c '.v4' <<<"$p2")"

# =====================================================================
# V4 pinned anchor: a path the task pinned by {commit, path, content_sha256} in its own specs/
# tree, wholesale-replaced by a later commit. The tip copy is gone; the pinned commit still
# retrieves the exact bytes and still hashes to the recorded digest, so the task's work is
# represented on the branch and V4 forgives the divergence -- and does NOT forgive it when the
# recorded digest no longer verifies.

# mkpinned <mode: verifying|wrong_hash> -- a scratch repository in which fixture task 1 commits
# src/pinned.txt, records a manifest pinning it under its own specs/001_alpha/ tree (a separate,
# state-territory-only commit, exactly as a real snapshot writer does: the artifact is committed
# first, so its SHA exists before the manifest naming it can be written), and a later foreign
# commit replaces the artifact wholesale. `wrong_hash` records a digest that does not match the
# pinned bytes. Echoes the repository root.
mkpinned() {
  local mode="$1" d pin_sha pin_hash
  d="$(mkrepo)"
  printf 'theorem one : True\ntheorem two : True\n' > "$d/src/pinned.txt"
  commit "$d" "task 1 phase 1: snapshot the pinned artifact" src/pinned.txt
  pin_sha="$(git -C "$d" rev-parse HEAD)"
  pin_hash="$(sha256sum "$d/src/pinned.txt" | awk '{print $1}')"
  [ "$mode" = "wrong_hash" ] && pin_hash="0000000000000000000000000000000000000000000000000000000000000000"
  mkdir -p "$d/specs/001_alpha/challenge"
  jq -n --arg c "$pin_sha" --arg p "src/pinned.txt" --arg h "$pin_hash" \
    '{schema_version: 1, task_number: 1, challenge_module: "Pinned", challenge_path: $p,
      commit: $c, content_sha256: $h, theorem_names: ["one", "two"]}' \
    > "$d/specs/001_alpha/challenge/manifest.json"
  commit "$d" "task 1 phase 1: record the pin manifest" specs/001_alpha/challenge/manifest.json
  printf 'wholly different content\n' > "$d/src/pinned.txt"
  commit "$d" "core: a later writer replaces the artifact wholesale" src/pinned.txt
  echo "$d"
}

echo ""
echo "--- positive V4: a wholesale-replaced path whose recorded pin still verifies ---"
d="$(mkpinned verifying)"
foreign="$(git -C "$d" rev-parse --short HEAD)"
verify "$d" 1
expect_rc "a wholesale-replaced path whose pin still verifies passes" 0
expect_out "the pass names the exemption rather than a plain pass" "LANDING-EXEMPT"
expect_out "the pass names the path" "src/pinned.txt"
expect_out "the pass names the offending commit" "$foreign core: a later writer replaces"
p1="$(jq -c '.landing_proofs[] | select(.task_number == 1)' "$(record_of "$d")")"
[ "$(jq -r '.v4.disposition' <<<"$p1")" = "pinned_anchor" ] \
  && common_test_pass "the proof records the pinned_anchor disposition" \
  || common_test_fail "the proof records the pinned_anchor disposition" "  got $(jq -c '.v4' <<<"$p1")"
[ "$(jq -r '.v4.path_dispositions["src/pinned.txt"]' <<<"$p1")" = "pinned_anchor" ] \
  && common_test_pass "the proof names the disposition the diverged path itself took" \
  || common_test_fail "the proof names the disposition the diverged path itself took" "  got $(jq -c '.v4.path_dispositions' <<<"$p1")"

echo ""
echo "--- negative V4: the same replacement with a pin whose recorded digest is wrong ---"
d="$(mkpinned wrong_hash)"
weaken "$d" V4
verify "$d" 1 --check
expect_rc "OBSERVED-FAILING: with V4 disabled the unverifiable pin is not refused" 0
restore "$d"
before="$(snapshot "$d")"
verify "$d" 1
expect_rc "a pin whose recorded digest no longer verifies still refuses with the V4 exit code" 12
expect_out "the refusal names the path no disposition covers" "no V4 disposition covers: src/pinned.txt"
[ "$(snapshot "$d")" = "$before" ] \
  && common_test_pass "the unverifiable-pin refusal leaves every ref and the batch record byte-identical" \
  || common_test_fail "the unverifiable-pin refusal leaves every ref and the batch record byte-identical"

# =====================================================================
# V4 generated path: a declared, generator-owned JSON artifact that a later commit legitimately
# regenerates. The artifact is ONE line longer than this machine's per-argv limit, which is what
# made the line-survival exemption mechanically unevaluable before the repair below.

# mkgen <mode: survived|dropped> -- a scratch repository in which fixture task 1 commits a
# single-line JSON certificate, which a later foreign commit regenerates: `survived` moves
# exactly one leaf VALUE (the certificate's own self-digest) and drops no leaf pointer;
# `dropped` additionally removes one leaf pointer. No declaration is written here -- each case
# below writes or withholds it. Echoes the repository root.
mkgen() {
  local mode="$1" d
  d="$(mkrepo)"
  mkdir -p "$d/gen"
  python3 -I -c 'import json, sys
entries = {"k%05d" % i: {"status": "certified", "digest": "d%05d" % i} for i in range(4000)}
sys.stdout.write(json.dumps({"identity": "sha256:aaaa", "entries": entries},
                            separators=(",", ":")) + "\n")' > "$d/gen/book.cert.json"
  commit "$d" "task 1 phase 1: certify the library" gen/book.cert.json
  python3 -I -c 'import json, sys
path, mode = sys.argv[1], sys.argv[2]
with open(path, encoding="utf-8") as f:
    obj = json.load(f)
obj["identity"] = "sha256:bbbb"
if mode == "dropped":
    del obj["entries"]["k00007"]
with open(path, "w", encoding="utf-8") as f:
    f.write(json.dumps(obj, separators=(",", ":")) + "\n")' "$d/gen/book.cert.json" "$mode"
  commit "$d" "core: library-wide recertification" gen/book.cert.json
  echo "$d"
}

# declare_generator_owned <root> <glob> -- the repository's own generator_owned_paths
# declaration, at the project root outside .claude/** (where the loader round-trips it).
declare_generator_owned() {
  jq -n --arg g "$2" '{version: "1.0.0", extensions: {}, generator_owned_paths: [$g]}' \
    > "$1/.claude-extensions.json"
}

echo ""
echo "--- positive V4: a declared generated artifact whose leaf pointers all survive ---"
d="$(mkgen survived)"
cert_bytes="$(wc -c < "$d/gen/book.cert.json")"
cert_lines="$(wc -l < "$d/gen/book.cert.json")"
[ "$cert_lines" = "1" ] \
  && common_test_pass "the certificate fixture is a single line" \
  || common_test_fail "the certificate fixture is a single line" "  got $cert_lines lines"
# THRESHOLD CONFIRMED, NOT INHERITED: the limit is measured here, against this fixture's own
# line, rather than hard-coded. A machine whose per-argv limit exceeds the fixture would make
# the long-line half of this case prove nothing, so it is asserted rather than assumed.
cert_line="$(cat "$d/gen/book.cert.json")"
if grep -qxF -- "$cert_line" <<<"$cert_line" 2>/dev/null; then
  common_test_fail "the certificate's single line exceeds this machine's per-argv limit" \
    "  ${cert_bytes} bytes still fit in one argv element; the fixture no longer exercises the repair"
else
  common_test_pass "the certificate's single line exceeds this machine's per-argv limit (${cert_bytes} bytes)"
fi
unset cert_line
declare_generator_owned "$d" 'gen/*.cert.json'
verify "$d" 1
expect_rc "a declared generated artifact whose leaf pointers survive passes" 0
expect_out "the pass names the exemption rather than a plain pass" "LANDING-EXEMPT"
expect_out "the pass names the regenerating commit" "core: library-wide recertification"
p1="$(jq -c '.landing_proofs[] | select(.task_number == 1)' "$(record_of "$d")")"
[ "$(jq -r '.v4.disposition' <<<"$p1")" = "generated_path" ] \
  && common_test_pass "the proof records the generated_path disposition" \
  || common_test_fail "the proof records the generated_path disposition" "  got $(jq -c '.v4' <<<"$p1")"
[ "$(jq -r '.v4.path_dispositions["gen/book.cert.json"]' <<<"$p1")" = "generated_path" ] \
  && common_test_pass "the proof names the generated path's own disposition" \
  || common_test_fail "the proof names the generated path's own disposition" "  got $(jq -c '.v4.path_dispositions' <<<"$p1")"

echo ""
echo "--- negative V4: the same regeneration with no declaration ---"
d="$(mkgen survived)"
weaken "$d" V4
verify "$d" 1 --check
expect_rc "OBSERVED-FAILING: with V4 disabled the undeclared regeneration is not refused" 0
restore "$d"
verify "$d" 1
expect_rc "a regenerated path the repository never declared still refuses with the V4 exit code" 12
expect_out "the refusal names the undeclared path" "no V4 disposition covers: gen/book.cert.json"
[ ! -f "$d/.claude-extensions.json" ] \
  && common_test_pass "the case really ran with no declaration present" \
  || common_test_fail "the case really ran with no declaration present"

echo ""
echo "--- negative V4: a declared regeneration that drops one leaf pointer ---"
d="$(mkgen dropped)"
declare_generator_owned "$d" 'gen/*.cert.json'
weaken "$d" V4
verify "$d" 1 --check
expect_rc "OBSERVED-FAILING: with V4 disabled the dropped leaf pointer is not refused" 0
restore "$d"
verify "$d" 1
expect_rc "a declared regeneration that drops a leaf pointer still refuses with the V4 exit code" 12
expect_out "the refusal names the path whose structure did not survive" "no V4 disposition covers: gen/book.cert.json"

echo ""
echo "--- positive V4: a line longer than the per-argv limit that survives verbatim ---"
# The argv repair's own regression guard, independent of either new disposition: the task's added
# line is longer than one argv element, and it IS still present at the tip, so the line-survival
# exemption must apply. Before the repair, the containment test died with "Argument list too
# long" and its nonzero status was read as "not intact", refusing a path that had lost nothing.
d="$(mkrepo)"
python3 -I -c 'import sys; sys.stdout.write("x" * 200000 + "\n")' > "$d/src/long.txt"
commit "$d" "task 1 phase 1: a single line longer than one argv element" src/long.txt
printf 'appended by another writer\n' >> "$d/src/long.txt"
commit "$d" "core: append a line below the long one" src/long.txt
verify "$d" 1
expect_rc "a long line still present at the tip passes by the line-survival exemption" 0
p1="$(jq -c '.landing_proofs[] | select(.task_number == 1)' "$(record_of "$d")")"
[ "$(jq -r '.v4.disposition' <<<"$p1")" = "exemption" ] \
  && common_test_pass "the long-line pass is the plain line-survival exemption, not a new disposition" \
  || common_test_fail "the long-line pass is the plain line-survival exemption, not a new disposition" "  got $(jq -c '.v4' <<<"$p1")"
if grep -qF 'Argument list too long' "$OUT"; then
  common_test_fail "no containment check passes blob content as an argv element" "  $(tr '\n' ' ' < "$OUT")"
else
  common_test_pass "no containment check passes blob content as an argv element"
fi
d2="$(mkrepo)"
python3 -I -c 'import sys; sys.stdout.write("x" * 200000 + "\n")' > "$d2/src/long.txt"
commit "$d2" "task 1 phase 1: a single line longer than one argv element" src/long.txt
python3 -I -c 'import sys; sys.stdout.write("y" * 200000 + "\n")' > "$d2/src/long.txt"
commit "$d2" "core: replace the long line wholesale" src/long.txt
verify "$d2" 1
expect_rc "a long line REPLACED at the tip still refuses -- the repair forgives nothing" 12
unset d2

# =====================================================================
echo ""
echo "--- negative V1: commits stranded on a detached HEAD ---"
d="$(mkrepo)"
echo 1a > "$d/src/a.txt"; commit "$d" "task 1 phase 1: a" src/a.txt
git -C "$d" checkout -q --detach
echo 1a2 > "$d/src/a.txt"; commit "$d" "task 1 phase 2: stranded" src/a.txt
weaken "$d" V1
verify "$d" 1 --check
expect_rc "OBSERVED-FAILING: with V1 disabled the stranded commit is not refused" 0
restore "$d"
before="$(snapshot "$d")"
verify "$d" 1
expect_rc "a detached HEAD refuses with the V1 exit code" 10
expect_out "the refusal says HEAD is detached" "HEAD is detached"
[ "$(snapshot "$d")" = "$before" ] \
  && common_test_pass "the V1 refusal leaves every ref and the batch record byte-identical" \
  || common_test_fail "the V1 refusal leaves every ref and the batch record byte-identical"
git -C "$d" switch -q -c elsewhere
verify "$d" 1
expect_rc "a branch other than the integration branch refuses with the V1 exit code" 10
expect_out "the refusal names both branches" "HEAD is on 'elsewhere', not the integration branch '$BRANCH'"

# =====================================================================
echo ""
echo "--- negative V2: no commit attributable to the task ---"
d="$(mkrepo)"; seed "$d"
weaken "$d" V2
verify "$d" 3 --check
expect_rc "OBSERVED-FAILING: with attribution disabled another task's commits pass for the third" 0
restore "$d"
verify "$d" 3
expect_rc "a task with no attributed commit refuses with the V2 exit code" 11
expect_out "the refusal names the subject convention" "task 3:"
git -C "$d" commit -q --allow-empty -m "unrelated: mentions the convention

task 3: this body line is not a subject"
verify "$d" 3 --check
expect_rc "a matching body line is not an attributed subject" 11
git -C "$d" commit -q --allow-empty -m "task 30 phase 1: a longer task number"
verify "$d" 3 --check
expect_rc "a longer number sharing the prefix is not attributed" 11

echo ""
echo "--- V2 time bound: a reused task number ---"
d="$(mkrepo)"
echo old > "$d/src/b.txt"
git -C "$d" add -- src/b.txt
GIT_AUTHOR_DATE="2019-06-01T00:00:00Z" GIT_COMMITTER_DATE="2019-06-01T00:00:00Z" \
  git -C "$d" commit -q -m "task 1 phase 1: an earlier holder of this number"
weaken "$d" V2-bound
verify "$d" 1 --check
expect_rc "OBSERVED-FAILING: with the time bound disabled the earlier holder's commit is attributed" 0
restore "$d"
verify "$d" 1 --check
expect_rc "a commit older than the task's created time is not attributed" 11
echo 1a > "$d/src/a.txt"; commit "$d" "task 1 phase 1: a" src/a.txt
verify "$d" 1
expect_rc "the task's own commit is attributed" 0
[ "$(jq -r '.landing_proofs[0] | "\(.commits | length) \(.paths | join(","))"' "$(record_of "$d")")" = "1 src/a.txt" ] \
  && common_test_pass "the earlier holder's commit and path stay out of the proof" \
  || common_test_fail "the earlier holder's commit and path stay out of the proof" "  $(jq -c '.landing_proofs[0]' "$(record_of "$d")")"

# =====================================================================
echo ""
echo "--- positive V2 exemption: specs/ wholly ignored via .gitignore ---"
d="$(mkrepo_ignored gitignore)"
jq -n '{modified_files: ["specs/003_gamma/summaries/01_x-summary.md", "specs/003_gamma/.return-meta.json"]}' \
  > "$d/meta.json"
verify "$d" 3 --modified-files-from "$d/meta.json"
expect_rc "a task whose whole deliverable lies under a wholly-ignored specs/ (.gitignore) passes by exemption" 0
expect_out "the pass line names the V2 exemption" "LANDING-EXEMPT task 3 [V2 attribution]"
p3="$(jq -c '.landing_proofs[] | select(.task_number == 3)' "$(record_of "$d")")"
[ "$(jq -r '.v2.disposition' <<<"$p3")" = "exemption" ] \
  && common_test_pass "the proof records the V2 exemption disposition" \
  || common_test_fail "the proof records the V2 exemption disposition" "  got $(jq -c '.v2' <<<"$p3")"
[ -n "$(jq -r '.v2.reason' <<<"$p3")" ] \
  && common_test_pass "the proof's v2 object carries a non-empty reason" \
  || common_test_fail "the proof's v2 object carries a non-empty reason"
[ "$(jq -c '.commits' <<<"$p3")" = '[]' ] && [ "$(jq -r '.end_commit' <<<"$p3")" = "" ] \
  && common_test_pass "the exempt proof has no commits and an empty end commit" \
  || common_test_fail "the exempt proof has no commits and an empty end commit" "  $p3"
[ "$(jq -c '.paths' <<<"$p3")" = '[]' ] \
  && common_test_pass "the exempt proof's path set is empty" \
  || common_test_fail "the exempt proof's path set is empty" "  $p3"

echo ""
echo "--- positive V2 exemption: specs/ wholly ignored via .git/info/exclude ---"
d="$(mkrepo_ignored exclude)"
jq -n '{modified_files: ["specs/003_gamma/summaries/01_x-summary.md"]}' > "$d/meta.json"
verify "$d" 3 --modified-files-from "$d/meta.json"
expect_rc "a task whose whole deliverable lies under a wholly-ignored specs/ (.git/info/exclude) passes by exemption" 0
expect_out "the pass line names the V2 exemption (exclude mechanism)" "LANDING-EXEMPT task 3 [V2 attribution]"
p3="$(jq -c '.landing_proofs[] | select(.task_number == 3)' "$(record_of "$d")")"
[ "$(jq -r '.v2.disposition' <<<"$p3")" = "exemption" ] \
  && common_test_pass "the proof records the V2 exemption disposition (exclude mechanism)" \
  || common_test_fail "the proof records the V2 exemption disposition (exclude mechanism)" "  got $(jq -c '.v2' <<<"$p3")"

echo ""
echo "--- V2-exempt mutation seam: the specs-only condition must actually gate the exemption ---"
d="$(mkrepo_ignored gitignore)"
jq -n '{modified_files: ["specs/003_gamma/summaries/01_x-summary.md", "src/outside.txt"]}' > "$d/meta.json"
weaken "$d" V2-exempt
verify "$d" 3 --check --modified-files-from "$d/meta.json"
expect_rc "OBSERVED-FAILING: with the specs-only condition disabled, a report naming a path outside specs/ is wrongly exempted" 0
restore "$d"
before="$(snapshot "$d")"
verify "$d" 3 --check --modified-files-from "$d/meta.json"
expect_rc "the shipped script still refuses when a reported path lies outside specs/ -- refusal case: specs ignored, one reported path outside it" 11
[ "$(snapshot "$d")" = "$before" ] \
  && common_test_pass "the refusal leaves every ref and the batch record byte-identical" \
  || common_test_fail "the refusal leaves every ref and the batch record byte-identical"

echo ""
echo "--- refusal case: specs/ tracked (no ignore posture), specs-only metadata -- no exemption applies ---"
d="$(mkrepo)"
jq -n '{modified_files: ["specs/003_gamma/summaries/01_x-summary.md"]}' > "$d/meta.json"
verify "$d" 3 --check --modified-files-from "$d/meta.json"
expect_rc "a tracked specs/ tree with specs-only metadata still refuses with the V2 exit code" 11
expect_out "the refusal is the ordinary V2 refusal, not an exemption" "LANDING-REFUSED task 3 [V2 attribution]"

echo ""
echo "--- refusal case: specs/ ignored, missing or unparseable metadata ---"
d="$(mkrepo_ignored gitignore)"
verify "$d" 3 --check
expect_rc "specs/ ignored but no metadata file given at all still refuses" 11
printf 'not json' > "$d/bad.json"
verify "$d" 3 --check --modified-files-from "$d/bad.json"
expect_rc "specs/ ignored but unparseable metadata still refuses" 11
jq -n '{modified_files: "not-an-array"}' > "$d/wrongtype.json"
verify "$d" 3 --check --modified-files-from "$d/wrongtype.json"
expect_rc "specs/ ignored but a non-array modified_files still refuses" 11

echo ""
echo "--- refusal case: specs/ ignored, an empty reported list ---"
jq -n '{modified_files: []}' > "$d/empty.json"
verify "$d" 3 --check --modified-files-from "$d/empty.json"
expect_rc "specs/ ignored but an empty reported list still refuses" 11

echo ""
echo "--- exempt task: idempotence and --print-body ---"
d="$(mkrepo_ignored gitignore)"
jq -n '{modified_files: ["specs/003_gamma/summaries/01_x-summary.md"]}' > "$d/meta.json"
verify "$d" 3 --modified-files-from "$d/meta.json"
expect_rc "the exempt task lands" 0
before="$(snapshot "$d")"
verify "$d" 3 --modified-files-from "$d/meta.json"
expect_rc "a re-run of the exempt task passes" 0
expect_out "the re-run says it is a no-op" "no-op"
[ "$(snapshot "$d")" = "$before" ] \
  && common_test_pass "the re-run of the exempt task appends nothing" \
  || common_test_fail "the re-run of the exempt task appends nothing"
verify "$d" 3 --print-body
expect_rc "--print-body exits 0 for the exempt task" 0
expect_out "--print-body names no attributed commit" "- none (no attributed commit; V2 attribution exemption)"
expect_out "--print-body names the exempt end commit" "End commit: none (V2 attribution exemption)"

# =====================================================================
echo ""
echo "--- shared paths, state-only tasks, no batch record, --check ---"
d="$(mkrepo)"
echo 1s > "$d/src/shared.txt"; commit "$d" "task 1 phase 1: shared" src/shared.txt
echo 2s >> "$d/src/shared.txt"; commit "$d" "task 2 phase 1: shared too" src/shared.txt
echo 1a > "$d/src/a.txt"; commit "$d" "task 1 phase 2: a" src/a.txt
verify "$d" 1
expect_rc "a task sharing a file with an interleaved sibling passes" 0
[ "$(jq -c '.landing_proofs[0].shared_paths' "$(record_of "$d")")" = '["src/shared.txt"]' ] \
  && common_test_pass "the co-written file is recorded in shared_paths" \
  || common_test_fail "the co-written file is recorded in shared_paths" "  $(jq -c '.landing_proofs[0].shared_paths' "$(record_of "$d")")"

d="$(mkrepo)"
echo note > "$d/specs/notes.md"; commit "$d" "task 1 phase 1: a record under the state territory" specs/notes.md
verify "$d" 1
expect_rc "a task whose commits touch only the state territory passes" 0
[ "$(jq -c '.landing_proofs[0].paths' "$(record_of "$d")")" = '[]' ] \
  && common_test_pass "its path set is empty" \
  || common_test_fail "its path set is empty"
echo more >> "$d/specs/notes.md"; commit "$d" "task 1: complete implementation" specs/notes.md
verify "$d" 1
[ "$RC" = "0" ] && [ "$(proofs "$d")" = "1" ] \
  && common_test_pass "its re-run after a later state-only commit is a no-op" \
  || common_test_fail "its re-run after a later state-only commit is a no-op" "  rc=$RC proofs=$(proofs "$d")"

d="$(mkrepo false)"; seed "$d"
verify "$d" 1
expect_rc "with no batch record the predicate still passes landed work" 0
expect_out "the pass says no proof was recorded" "no batch record lists this task"
[ ! -e "$d/specs/.orchestration" ] \
  && common_test_pass "no record is created" \
  || common_test_fail "no record is created"
echo 1a-more > "$d/src/a.txt"
verify "$d" 1
expect_rc "with no batch record the predicate still refuses unlanded work" 13

d="$(mkrepo)"; seed "$d"
before="$(snapshot "$d"; find "$d/specs" | LC_ALL=C sort)"
verify "$d" 1 --check
expect_rc "--check passes landed work" 0
[ "$(snapshot "$d"; find "$d/specs" | LC_ALL=C sort)" = "$before" ] \
  && common_test_pass "--check writes no proof and takes no mutex" \
  || common_test_fail "--check writes no proof and takes no mutex"

# =====================================================================
echo ""
echo "--- inconclusive cases and usage ---"
d="$(mkrepo)"; seed "$d"
verify "$d" 99
expect_rc "a task in neither state file passes through" 0
expect_out "the pass-through is named" "LANDING-INCONCLUSIVE task 99"
jq '.active_projects += [{project_number: 4, project_name: "delta", status: "implementing"}]' \
  "$d/specs/state.json" > "$d/specs/state.json.new" && mv "$d/specs/state.json.new" "$d/specs/state.json"
verify "$d" 4
expect_rc "a task with no created timestamp passes through" 0
expect_out "that pass-through names the missing bound" "no readable created timestamp"
jq -n --arg b "$BRANCH" '{schema: 1, session_id: "sess_other", task_numbers: [4],
    admitted_at: "2026-01-01T00:00:00Z", integration_branch: $b, landing_proofs: []}' \
  > "$d/specs/.orchestration/batch/sess_other.json"
echo old > "$d/src/shared.txt"
git -C "$d" add -- src/shared.txt
GIT_AUTHOR_DATE="2019-06-01T00:00:00Z" GIT_COMMITTER_DATE="2019-06-01T00:00:00Z" \
  git -C "$d" commit -q -m "task 4 phase 1: an earlier holder of this number"
verify "$d" 4 --check
expect_rc "with no created timestamp, the oldest admission bounds attribution" 11
echo 4b > "$d/src/b.txt"; commit "$d" "task 4 phase 1: b" src/b.txt
verify "$d" 4
expect_rc "a commit made after the admission is attributed" 0
[ "$(jq -r '.landing_proofs[0].paths | join(",")' "$d/specs/.orchestration/batch/sess_other.json")" = "src/b.txt" ] \
  && common_test_pass "the proof is appended to the record that lists the task, without the earlier holder's path" \
  || common_test_fail "the proof is appended to the record that lists the task, without the earlier holder's path"
mkdir -p "$d/specs/archive"
jq -n --arg c "$CREATED" '{completed_projects: [{project_number: 1, project_name: "alpha", status: "completed", created: $c}], archived_projects: []}' \
  > "$d/specs/archive/state.json"
jq '.active_projects |= map(select(.project_number == 1 | not))' "$d/specs/state.json" \
  > "$d/specs/state.json.new" && mv "$d/specs/state.json.new" "$d/specs/state.json"
verify "$d" 1 --check
expect_rc "an archived task is found through the archive state file" 0
expect_out "the archived task is verified, not passed through" "LANDING-VERIFIED task 1"

plain="$(mktemp -d -p "$WORKDIR")"
mkdir -p "$plain/.claude/scripts"
cp -r "$d/.claude/scripts/." "$plain/.claude/scripts/"
bash "$plain/.claude/scripts/task-landing-verify.sh" 1 --session "$SESSION" >"$OUT" 2>&1; RC=$?
expect_rc "a project root that is not a git work tree passes through" 0
expect_out "that pass-through names the reason" "not a git work tree"

verify "$d" notanumber
expect_rc "a non-numeric task number is a usage error" 2
bash "$d/.claude/scripts/task-landing-verify.sh" 1 >"$OUT" 2>&1; RC=$?
expect_rc "a missing --session is a usage error" 2
# task-ref-ok:end

# =====================================================================
echo ""
echo "Results: $PASSED passed, $FAILED failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
