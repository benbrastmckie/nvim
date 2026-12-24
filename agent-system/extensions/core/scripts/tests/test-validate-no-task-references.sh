#!/usr/bin/env bash
# test-validate-no-task-references.sh - Fixture-driven regression suite for
# validate-no-task-references.sh's separator-aware task/phase citation regex AND its blocking
# PreToolUse behavior (exit code 2 on a match, exit 0 otherwise).
#
# Drives the hook as a real subprocess: copies it byte-for-byte into an isolated
# mktemp -d workdir (alongside a copy of the shared lib/task-reference-patterns.sh library at
# the same relative path the hook expects: <workdir>/hooks/validate-no-task-references.sh sources
# <workdir>/scripts/lib/task-reference-patterns.sh) and pipes a synthetic PreToolUse JSON payload
# ({"tool_input":{"file_path":...,"content":...}}) on stdin for every case, asserting on the
# hook's EXIT CODE (2 = blocked, 0 = allowed) rather than its stdout -- the hook no longer emits
# JSON on stdout at all post-flip; it writes a stderr message and exits 2 on a match, or exits 0
# silently. The hook itself is never instrumented or modified for testability -- it never learns
# it is under test.
#
# Follows the core shell-test convention in
# context/standards/shell-script-testing.md: pass()/fail()/info() helpers, PASSED/FAILED
# integer counters, mktemp -d workdir with a trap EXIT cleanup, exit 0 on all-pass and
# exit 1 on any-fail.
#
# NOTE on this file's own marker hygiene: the fixture blocks below deliberately embed literal
# marker tokens as TEST DATA (verifying the hook recognizes them in scanned content) as well as
# literal task-number digits as fixture input. The shared library's parser is depth-counting, so
# a self-contained marker pair can safely nest inside another one; this file nonetheless keeps
# each fixture's own pair self-contained (never relying on nesting) to keep the fixtures easy to
# read case-by-case. Any fixture line that must remain LITERALLY UNMARKED as far as the hook's
# own content-scan is concerned (to test the blocking path) is instead exempted at the FILE level
# via a trailing inline `# task-ref-ok` bash comment on a variable-assignment line, which the
# shared parser strips as a whole raw line without that comment ever becoming part of the shell
# string value the hook receives.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
HOOK_SRC="$SCRIPT_DIR/../../hooks/validate-no-task-references.sh"
LIB_SRC="$SCRIPT_DIR/../lib/task-reference-patterns.sh"

PASSED=0
FAILED=0


if [ ! -f "$HOOK_SRC" ]; then
  echo "ERROR: expected validate-no-task-references.sh at $HOOK_SRC" >&2
  exit 1
fi

if [ ! -f "$LIB_SRC" ]; then
  echo "ERROR: expected shared library task-reference-patterns.sh at $LIB_SRC" >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required to build synthetic PreToolUse payloads and is not on PATH" >&2
  exit 1
fi

common_test_workdir_init

# Mirror the hook's expected sibling layout: hooks/validate-no-task-references.sh sources
# ../scripts/lib/task-reference-patterns.sh relative to its OWN directory.
mkdir -p "$WORKDIR/hooks" "$WORKDIR/scripts/lib"
HOOK="$WORKDIR/hooks/validate-no-task-references.sh"
cp "$HOOK_SRC" "$HOOK"
chmod +x "$HOOK"
cp "$LIB_SRC" "$WORKDIR/scripts/lib/task-reference-patterns.sh"

# run_hook <file_path> <content>
# Builds a synthetic PreToolUse payload via jq (safe against quotes/parens in content) and
# pipes it to the copied hook. Echoes "EXITCODE|STDERR" so callers can assert on both.
run_hook() {
  local file_path="$1" content="$2" out exit_code
  out="$(jq -n --arg fp "$file_path" --arg c "$content" \
    '{tool_input: {file_path: $fp, content: $c}}' \
    | bash "$HOOK" 2>&1 1>/dev/null)"
  exit_code=$?
  printf '%s|%s' "$exit_code" "$out"
}

hook_exit_code() {
  local file_path="$1" content="$2"
  jq -n --arg fp "$file_path" --arg c "$content" \
    '{tool_input: {file_path: $fp, content: $c}}' \
    | bash "$HOOK" >/dev/null 2>&1
  echo $?
}

# assert_triggers <label> <file_path> <content>
# Expects exit 2 (blocked) and non-empty stderr.
assert_triggers() {
  local label="$1" file_path="$2" content="$3" result code stderr_out
  result="$(run_hook "$file_path" "$content")"
  code="${result%%|*}"
  stderr_out="${result#*|}"
  if [ "$code" -eq 2 ] && [ -n "$stderr_out" ]; then
    common_test_pass "$label: exits 2 with stderr message"
  else
    common_test_fail "$label: expected exit 2 + stderr, got exit=$code stderr='$stderr_out'"
  fi
}

# assert_silent <label> <file_path> <content>
# Expects exit 0 (allowed).
assert_silent() {
  local label="$1" file_path="$2" content="$3" code
  code="$(hook_exit_code "$file_path" "$content")"
  if [ "$code" -eq 0 ]; then
    common_test_pass "$label: exits 0 (allowed)"
  else
    common_test_fail "$label: expected exit 0, got exit=$code"
  fi
}

# task-ref-ok:begin test fixture for the reference-pattern detector itself
# =====================================================================
# Positive fixtures (must exit 2 / blocked)
# =====================================================================
assert_triggers "positive: task 788"            "lua/foo.lua" "See task 788 for context"
assert_triggers "positive: tasks 788-790"        "lua/foo.lua" "This spans tasks 788-790"
assert_triggers "positive: task-788"             "lua/foo.lua" "See task-788 for context"
assert_triggers "positive: task_788"             "lua/foo.lua" "See task_788 for context"
assert_triggers "positive: Task #788"            "lua/foo.lua" "Per Task #788 this changed"
assert_triggers "positive: task#788"             "lua/foo.lua" "Per task#788 this changed"
assert_triggers "positive: TASK 788 (uppercase)" "lua/foo.lua" "TASK 788 introduced this"
assert_triggers "positive: (task 788) parens"    "lua/foo.lua" "Behavior changed (task 788)"
assert_triggers "positive: task 926 phase 3"     "lua/foo.lua" "See task 926 phase 3 for the fix"
assert_triggers "positive: phase 3 of task 926"  "lua/foo.lua" "Introduced in phase 3 of task 926"

# =====================================================================
# Negative fixtures (must exit 0 / allowed)
# =====================================================================
assert_silent "negative: bare Phase 3 heading"     "lua/foo.lua" "### Phase 3: Something"
assert_silent "negative: ### Phase 12: name"       "lua/foo.lua" "### Phase 12: Registration"
assert_silent "negative: task list (no number)"    "lua/foo.lua" "See the task list for details"
assert_silent "negative: task force (no number)"   "lua/foo.lua" "Formed a task force to fix it"
assert_silent "negative: the tasks are (no number)" "lua/foo.lua" "the tasks are enumerated below"
assert_silent "negative: taskbar788 (no boundary)" "lua/foo.lua" "Uses the taskbar788 widget class"
assert_silent "negative: ordinary sentence"        "lua/foo.lua" "This function returns the sum of two numbers."

# =====================================================================
# Exemption fixtures: specs/** file_path always exits 0 even with positive content
# (Exemption Taxonomy category 1)
# =====================================================================
assert_silent "exemption: relative specs/ path"    "specs/926_foo/plans/01_plan.md" "See task 788 for context"
assert_silent "exemption: absolute-prefixed specs/ path" "/abs/prefix/specs/926_foo/plans/01_plan.md" "See task 788 for context"

# Memory-vault fixtures (taxonomy category 7, path-level): a memory's own frontmatter provenance
# field and the wholesale-regenerated index that mirrors it. Both carry a concrete number with no
# marker, which is the whole point of the zone being path-level rather than marker-bearing.
assert_silent "exemption: relative .memory/ memory file" ".memory/10-Memories/MEM-technique-latex-renumber.md" 'source: "Task 101: specs/101_foo/summaries/01_summary.md"'
assert_silent "exemption: absolute-prefixed .memory/ path" "/abs/prefix/.memory/memory-index.json" '"source": "Task 68: specs/068_bar/summaries/01_summary.md",'
assert_silent "exemption: .memory/ index, prose-shaped citation" ".memory/memory-index.json" "harvested from task 132"

# =====================================================================
# Degenerate-input fixtures: empty file_path / empty content both exit 0
# =====================================================================
degenerate_fixture_content="See task 788 for context"  # task-ref-ok inline test fixture, category 6
degenerate_code="$(hook_exit_code "" "$degenerate_fixture_content")"
if [ "$degenerate_code" -eq 0 ]; then
  common_test_pass "degenerate: empty file_path exits 0"
else
  common_test_fail "degenerate: empty file_path expected exit 0, got exit=$degenerate_code"
fi

degenerate_code="$(hook_exit_code "lua/foo.lua" "")"
if [ "$degenerate_code" -eq 0 ]; then
  common_test_pass "degenerate: empty content exits 0"
else
  common_test_fail "degenerate: empty content expected exit 0, got exit=$degenerate_code"
fi
# task-ref-ok:end

# =====================================================================
# Exemption fixtures: one per remaining Exemption Taxonomy category (context/standards/
# task-reference-exemptions.md's "## Exemption Taxonomy" section, the rule's companion). Kept OUTSIDE the
# block above -- each begin/end pair below is self-contained (never nested inside another),
# per this file's own header note on strip_exempt_regions' toggle semantics.
# =====================================================================

# Category 2: commit-message convention example, marked -> allowed.
assert_silent "category 2: marked commit-convention example" "lua/foo.lua" \
"<!-- task-ref-ok:begin canonical rendered commit-message example -->
task 259: create LaTeX documentation for Logos system
<!-- task-ref-ok:end -->"

# Category 2 / regression anchor: the git-workflow.md self-trip case. The exact line that
# defines the sanctioned task+phase commit convention must NOT be indistinguishable from a
# violation once marked, and MUST still be caught when the marker is absent. The unmarked
# variant's literal text is file-exempted via a trailing inline comment on its assignment line
# (see this file's header note) so it reaches the hook as truly unmarked content.
assert_silent "regression anchor: task+phase commit example, MARKED" "lua/foo.lua" \
"<!-- task-ref-ok:begin canonical rendered commit-message example -->
task 259 phase 2: implement modal semantics evaluator
<!-- task-ref-ok:end -->"
unmarked_phase_fixture="task 259 phase 2: implement modal semantics evaluator"  # task-ref-ok inline test fixture, category 6
assert_triggers "regression anchor: task+phase commit example, UNMARKED" "lua/foo.lua" \
"$unmarked_phase_fixture"

# Category 3: command-usage example, marked -> allowed; unmarked -> blocked.
assert_silent "category 3: marked command-usage example" "lua/foo.lua" \
"<!-- task-ref-ok:begin command-usage example -->
/spawn --task 142
<!-- task-ref-ok:end -->"
unmarked_command_usage_fixture="/spawn --task 142"  # task-ref-ok inline test fixture, category 6
assert_triggers "category 3: unmarked command-usage example" "lua/foo.lua" \
"$unmarked_command_usage_fixture"

# Category 4: quoted historical anti-pattern, marked -> allowed.
assert_silent "category 4: marked quoted historical anti-pattern" "lua/foo.lua" \
"<!-- task-ref-ok:begin quoted historical anti-pattern -->
## 13. Index Freshness (tasks 823-824)
<!-- task-ref-ok:end -->"

# Category 5: placeholder-bearing prose never matches TASK_PATTERN at all -- no marker needed,
# never blocked.
assert_silent "category 5: placeholder-bearing prose, no marker" "lua/foo.lua" \
"See task {N} and specs/{NNN}_{SLUG}/ for the artifact path convention."

# Category 6: test fixture for the reference-pattern detector itself, marked -> allowed. The
# inline marker form exempts only the single line it appears on, so the marker and the fixture
# literal must share one line.
assert_silent "category 6: marked test-fixture literal" "lua/foo.lua" \
"assert_triggers \"positive: task 788\" ... \"See task 788 for context\" <!-- task-ref-ok quoting the actual fixture strings, category 6 -->"

# Category 7: memory vault frontmatter provenance field, marked inline -> allowed.
assert_silent "category 7: marked memory frontmatter provenance" ".memory/10-Memories/MEM-example.md" \
"topic: \"task-595\"  # task-ref-ok inline, category 7"

# =====================================================================
# Shared-library-missing fixture: hook must fail OPEN (exit 0), never block every write in
# the repo just because its own dependency vanished.
# =====================================================================
NOLIBDIR="$(mktemp -d)"
mkdir -p "$NOLIBDIR/hooks"
cp "$HOOK_SRC" "$NOLIBDIR/hooks/validate-no-task-references.sh"
chmod +x "$NOLIBDIR/hooks/validate-no-task-references.sh"
nolib_fixture_content="See task 788 for context"  # task-ref-ok inline test fixture, category 6
nolib_out="$(jq -n --arg fp "lua/foo.lua" --arg c "$nolib_fixture_content" \
  '{tool_input: {file_path: $fp, content: $c}}' \
  | bash "$NOLIBDIR/hooks/validate-no-task-references.sh" 2>&1 1>/dev/null)"
nolib_code=$?
rm -rf "$NOLIBDIR"
if [ "$nolib_code" -eq 0 ] && [ -n "$nolib_out" ]; then
  common_test_pass "shared-library-missing: fails open (exit 0) with a warning"
else
  common_test_fail "shared-library-missing: expected exit 0 + warning, got exit=$nolib_code out='$nolib_out'"
fi

# ─── Edit-payload scanning: now PAYLOAD-ONLY, exactly like the Write path -- Phase 4 of task
#     918's plan removed the region-aware post-edit reconstruction (splice_edit/degrade_edit/
#     exempt_line_mask-over-merged-content) ENTIRELY, alongside dropping this hook's own
#     PreToolUse registration (see the hook's own header for the measurement that motivated
#     dropping the Write matcher too, not just narrowing it). Every case below that depended on
#     disk reconstruction (the dispatch's original Cases 1-6, both prior "degenerate" cases) is
#     RETIRED, replaced by the no-reconstruction assertions this phase's task list explicitly
#     calls for. ────────────────────────────────────────────────────────────────────────────────
# run_hook_edit <file_path> <disk_content> <old_string> <new_string>
# Writes disk_content to file_path (so a regression that reintroduced disk reconstruction WOULD
# be caught here), then pipes a synthetic Edit-shaped PreToolUse payload (old_string/new_string,
# no content key) to the hook, asserting on exit code only.
run_hook_edit() {
  local file_path="$1" disk_content="$2" old_string="$3" new_string="$4"
  local out exit_code
  mkdir -p "$(dirname "$file_path")"
  printf '%s' "$disk_content" > "$file_path"
  out="$(jq -n --arg fp "$file_path" --arg old "$old_string" --arg new "$new_string" \
    '{tool_input: {file_path: $fp, old_string: $old, new_string: $new}}' \
    | bash "$HOOK" 2>&1 1>/dev/null)"
  exit_code=$?
  printf '%s|%s' "$exit_code" "$out"
}

hook_edit_exit_code() {
  local result
  result="$(run_hook_edit "$@")"
  printf '%s' "${result%%|*}"
}

edit_tok="task-ref-ok"
EDIT_MARK_BEGIN="${edit_tok}:begin"
EDIT_MARK_END="${edit_tok}:end"

EDIT_WORKDIR="$WORKDIR/edit-fixtures"
mkdir -p "$EDIT_WORKDIR"

# =====================================================================
# No-reconstruction assertion 1: an Edit landing inside a file-wide marker pair that lives
# ENTIRELY ON DISK, outside the edited span -- before this phase, this exact fixture (the
# dispatch's own Case 1) exited 0 because the region-aware reconstruction resolved the edit as
# falling inside the on-disk pair. It must now exit 2: the on-disk markers are never consulted,
# only new_string itself.
# =====================================================================
noreconstruct1_file="$EDIT_WORKDIR/noreconstruct1.lua"
noreconstruct1_disk="$(printf -- '-- before\n-- %s reason\n-- middle\n-- %s\n-- after\n' "$EDIT_MARK_BEGIN" "$EDIT_MARK_END")"
noreconstruct1_new="-- middle, see task 701"  # task-ref-ok inline test fixture, category 6
noreconstruct1_code="$(hook_edit_exit_code "$noreconstruct1_file" "$noreconstruct1_disk" "-- middle" "$noreconstruct1_new")"
if [ "$noreconstruct1_code" -eq 2 ]; then
  common_test_pass "no-reconstruction: an Edit landing inside an on-disk-only marker pair is now scanned as unexempted (exit 2), proving the disk is never consulted"
else
  common_test_fail "no-reconstruction: expected exit 2 (no reconstruction), got exit=$noreconstruct1_code"
fi

# =====================================================================
# No-reconstruction assertion 2: the SAME new_string, scanned as a bare payload-only Write (no
# old_string, no disk fixture at all), produces the IDENTICAL verdict as the Edit shape above --
# proving the Edit path is now byte-for-byte the same payload-only scan as the Write path, with
# zero disk dependence either way.
# =====================================================================
noreconstruct2_write_code="$(hook_exit_code "/does/not/matter.lua" "$noreconstruct1_new")"
if [ "$noreconstruct2_write_code" -eq "$noreconstruct1_code" ]; then
  common_test_pass "no-reconstruction: an Edit payload and an equivalent Write payload (same text) now produce the identical verdict"
else
  common_test_fail "no-reconstruction: Edit (exit=$noreconstruct1_code) and Write (exit=$noreconstruct2_write_code) verdicts diverged -- Edit path is not purely payload-only"
fi

# =====================================================================
# No-reconstruction assertion 3: an Edit's new_string that is itself INLINE-marker-exempt still
# exits 0 -- the payload-only marker resolution (strip_exempt_regions over new_string alone)
# still works unchanged; only the CROSS-SPAN disk reconstruction was removed.
# =====================================================================
noreconstruct3_file="$EDIT_WORKDIR/noreconstruct3.lua"
noreconstruct3_new="-- task-ref-ok inline test fixture: task 710"
noreconstruct3_code="$(hook_edit_exit_code "$noreconstruct3_file" "-- unrelated disk content, no markers at all" "-- old" "$noreconstruct3_new")"
if [ "$noreconstruct3_code" -eq 0 ]; then
  common_test_pass "no-reconstruction: an Edit's own inline-marker-exempt new_string still exits 0 (payload-only marker resolution still works)"
else
  common_test_fail "no-reconstruction: expected exit 0 for an inline-marker-exempt new_string, got exit=$noreconstruct3_code"
fi

# =====================================================================
# No-reconstruction assertion 4 (retained from the prior "degenerate" coverage, repurposed): an
# Edit whose file_path points at a file carrying NO old_string match at all (or no file at all)
# still exits correctly on new_string's own content -- there is no more "degrade" branch to fall
# into, because payload-only scanning of new_string IS the only path now, unconditionally.
# =====================================================================
degen_edit_file="$EDIT_WORKDIR/degen-absent.lua"
degen_edit_disk="$(printf -- '-- %s reason\n-- unrelated inside\n-- %s\n' "$EDIT_MARK_BEGIN" "$EDIT_MARK_END")"
degen_edit_new="-- this text never appears on disk, task 708"  # task-ref-ok inline test fixture, category 6
degen_edit_code="$(hook_edit_exit_code "$degen_edit_file" "$degen_edit_disk" "-- this text does not appear on disk" "$degen_edit_new")"
if [ "$degen_edit_code" -eq 2 ]; then
  common_test_pass "Edit with old_string absent from disk: payload-only scan of new_string still exits 2 on the unmarked citation"
else
  common_test_fail "Edit with old_string absent from disk: expected exit 2, got exit=$degen_edit_code"
fi

unreadable_file="$EDIT_WORKDIR/unreadable.lua"
printf '%s' "content" > "$unreadable_file"
chmod 000 "$unreadable_file"
unreadable_new="content, task 709"  # task-ref-ok inline test fixture, category 6
unreadable_out="$(jq -n --arg fp "$unreadable_file" --arg old "content" --arg new "$unreadable_new" \
  '{tool_input: {file_path: $fp, old_string: $old, new_string: $new}}' \
  | bash "$HOOK" 2>&1 1>/dev/null)"
unreadable_code=$?
chmod 644 "$unreadable_file"
if [ "$unreadable_code" -eq 2 ]; then
  common_test_pass "Edit against an unreadable on-disk target: still exits 2 on new_string's own citation (no disk access is ever attempted, so the permission bit is irrelevant)"
else
  common_test_fail "Edit against an unreadable target: expected exit 2, got exit=$unreadable_code out='$unreadable_out'"
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
