#!/usr/bin/env bash
# test-lint-dead-command-recommendations.sh - Fixture-driven regression test for
# scripts/lint/lint-dead-command-recommendations.sh.
#
# Proves the lint fires on a planted offender, that a recommendation naming a REAL command is
# never flagged, and that the valid-command SET is derived by filesystem enumeration rather than
# hardcoded -- a fixture commands/ directory introduces a brand-new valid command with no edit to
# the lint itself. All fixtures are synthetic, written to a scratch directory; this suite never
# depends on the live tree being clean (that is a separate, whole-tree assertion covered by
# Phase 7's gate 24) and never mutates the repository.
#
# Structural model: test-lint-task-lookup-adoption.sh (mktemp -d workdir, deploy-tree-first /
# source-store-fallback candidate resolution, common_test_pass/_fail/_info helpers).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.
# Note this is a test OF a lint: its exit code reports test success, not lint success (the suite
# is green even while the real corpus is still red -- it asserts lint behavior on synthetic
# fixtures, not corpus cleanliness).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"

REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"
LINT_SCRIPT="$(common_test_resolve_subject "lint-dead-command-recommendations.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lint/lint-dead-command-recommendations.sh" \
  "$SCRIPT_DIR/../lint/lint-dead-command-recommendations.sh")" || exit 2
common_test_declare_subject "$LINT_SCRIPT"

PASSED=0
FAILED=0
common_test_workdir_init

# =====================================================================
# Case 1 (acceptance criterion): a synthetic file naming a command with no definition file ->
# lint fails, names the exact file:line.
# =====================================================================
common_test_info "=== acceptance criterion: deliberately-violating fixture ==="

CASE1_FIXTURE="$WORKDIR/case1-offender.md"
cat > "$CASE1_FIXTURE" << 'EOF'
# Synthetic fixture

Some prose above.
Next: /totally-fake-cmd-434 {N}
More prose below.
EOF

if bash "$LINT_SCRIPT" "$CASE1_FIXTURE" >"$WORKDIR/case1-out.txt" 2>&1; then
  common_test_fail "lint exited 0 for a recommendation naming an undefined command (expected non-zero)"
else
  common_test_pass "lint exited non-zero for a recommendation naming an undefined command"
fi

if grep -q "case1-offender.md:4" "$WORKDIR/case1-out.txt" && grep -q "totally-fake-cmd-434" "$WORKDIR/case1-out.txt"; then
  common_test_pass "lint names the exact violating file:line and command"
else
  common_test_fail "lint output did not name the violating file:line/command:
$(cat "$WORKDIR/case1-out.txt")"
fi

# =====================================================================
# Case 2 (negative control): the same recommendation shape naming a REAL command (/orchestrate)
# is not flagged -- proves enumeration, not just the regex, drives the verdict.
# =====================================================================
common_test_info "=== control case: a real command is never flagged ==="

CASE2_FIXTURE="$WORKDIR/case2-real-command.md"
cat > "$CASE2_FIXTURE" << 'EOF'
# Synthetic fixture

Next: /orchestrate {N}
EOF

if bash "$LINT_SCRIPT" "$CASE2_FIXTURE" >"$WORKDIR/case2-out.txt" 2>&1; then
  common_test_pass "lint exits 0 for a recommendation naming a real, defined command"
else
  common_test_fail "lint rejected a recommendation naming a real command (/orchestrate):
$(cat "$WORKDIR/case2-out.txt")"
fi

if grep -q "VIOLATION" "$WORKDIR/case2-out.txt"; then
  common_test_fail "lint flagged a real command as a violation:
$(cat "$WORKDIR/case2-out.txt")"
else
  common_test_pass "lint reports no violation for a real command"
fi

# =====================================================================
# Case 3 (self-updating behavior): a fixture commands/ directory introduces a brand-new valid
# command; a recommendation naming it is then NOT flagged, proving the valid-command set is
# derived by enumeration rather than hardcoded in the lint.
# =====================================================================
common_test_info "=== self-updating behavior: a fixture command makes its own name valid ==="

SELFUPDATE_DIR="$WORKDIR/selfupdate"
mkdir -p "$SELFUPDATE_DIR/commands"
cat > "$SELFUPDATE_DIR/commands/newcmd-434.md" << 'EOF'
# /newcmd-434

A synthetic command definition used only to prove enumeration-driven validity.
EOF
cat > "$SELFUPDATE_DIR/usage.md" << 'EOF'
# Usage

Next: Run /newcmd-434 {N} to proceed.
EOF

if bash "$LINT_SCRIPT" "$SELFUPDATE_DIR" >"$WORKDIR/selfupdate-out.txt" 2>&1; then
  common_test_pass "lint exits 0 once the fixture command directory makes the name valid"
else
  common_test_fail "lint still flagged a command defined by a fixture commands/ directory:
$(cat "$WORKDIR/selfupdate-out.txt")"
fi

if grep -q "VIOLATION" "$WORKDIR/selfupdate-out.txt"; then
  common_test_fail "lint flagged /newcmd-434 despite its fixture definition file:
$(cat "$WORKDIR/selfupdate-out.txt")"
else
  common_test_pass "lint reports no violation once the fixture command is enumerated"
fi

# =====================================================================
# Case 4 (shape coverage): both the JSON-value form and the bare-prose form are caught.
# =====================================================================
common_test_info "=== shape coverage: JSON-value form and bare-prose form ==="

CASE4_JSON="$WORKDIR/case4-shape.json"
cat > "$CASE4_JSON" << 'EOF'
{
  "next_steps": "Run /another-fake-cmd-434 to proceed"
}
EOF
CASE4_PROSE="$WORKDIR/case4-shape-prose.md"
cat > "$CASE4_PROSE" << 'EOF'
Run /another-fake-cmd-434 first.
EOF

if bash "$LINT_SCRIPT" "$CASE4_JSON" >"$WORKDIR/case4-json-out.txt" 2>&1; then
  common_test_fail "lint exited 0 for the JSON-value recommendation shape (expected non-zero)"
else
  common_test_pass "lint fires on the JSON-value recommendation shape"
fi
if grep -q "another-fake-cmd-434" "$WORKDIR/case4-json-out.txt"; then
  common_test_pass "lint names the command inside the JSON-value shape"
else
  common_test_fail "lint did not name the command inside the JSON-value shape:
$(cat "$WORKDIR/case4-json-out.txt")"
fi

if bash "$LINT_SCRIPT" "$CASE4_PROSE" >"$WORKDIR/case4-prose-out.txt" 2>&1; then
  common_test_fail "lint exited 0 for the bare-prose recommendation shape (expected non-zero)"
else
  common_test_pass "lint fires on the bare-prose recommendation shape"
fi
if grep -q "another-fake-cmd-434" "$WORKDIR/case4-prose-out.txt"; then
  common_test_pass "lint names the command inside the bare-prose shape"
else
  common_test_fail "lint did not name the command inside the bare-prose shape:
$(cat "$WORKDIR/case4-prose-out.txt")"
fi

# =====================================================================
# Case 5 (README exclusion): a recommendation naming /README IS flagged, proving
# commands/README.md is excluded from the valid-command set even when freshly created.
# =====================================================================
common_test_info "=== README exclusion: commands/README.md never becomes a valid command ==="

README_DIR="$WORKDIR/readmecase"
mkdir -p "$README_DIR/commands"
cat > "$README_DIR/commands/README.md" << 'EOF'
# Commands directory index (not a command)
EOF
cat > "$README_DIR/usage.md" << 'EOF'
Run /README {N} to see the format.
EOF

if bash "$LINT_SCRIPT" "$README_DIR" >"$WORKDIR/readme-out.txt" 2>&1; then
  common_test_fail "lint exited 0 for a recommendation naming /README (expected non-zero: README.md is excluded)"
else
  common_test_pass "lint flags a recommendation naming /README"
fi
if grep -q "/README has no definition file" "$WORKDIR/readme-out.txt"; then
  common_test_pass "lint confirms commands/README.md is excluded from the valid-command set"
else
  common_test_fail "lint did not confirm README exclusion:
$(cat "$WORKDIR/readme-out.txt")"
fi

# =====================================================================
# Case 6 (false-pass trap, flag-level): a synthetic command file whose Purpose paragraph MENTIONS
# a flag only in a moved-away sentence (prose -- matches none of the three accepted-flag
# conventions) and whose Sub-Mode Dispatch list names a different, genuinely accepted flag. A
# naive implementation that greps the whole command file for the literal flag text would find
# `--retired` present and wrongly treat it as accepted; the positional-convention design must not.
# =====================================================================
common_test_info "=== false-pass trap: a command file mentioning a flag only as moved/removed ==="

CASE6_DIR="$WORKDIR/case6-falsepass"
mkdir -p "$CASE6_DIR/commands"
cat > "$CASE6_DIR/commands/fakecmd-434.md" << 'EOF'
# Command: /fakecmd-434

**Purpose**: Does fake things for this fixture only. `--retired` moved to `/othercmd-434`.

<argument_parsing>
  <step_1>
    **Sub-Mode Dispatch** (first match wins, 1 sub-modes total):
    1. `--live` -> Does the live thing.
  </step_1>
</argument_parsing>
EOF
cat > "$CASE6_DIR/usage.md" << 'EOF'
Next: /fakecmd-434 --retired to proceed.
Run /fakecmd-434 --live to proceed.
EOF

CASE6_OUT="$WORKDIR/case6-out.txt"
bash "$LINT_SCRIPT" --verbose "$CASE6_DIR" >"$CASE6_OUT" 2>&1
CASE6_RC=$?

if [[ "$CASE6_RC" -ne 0 ]]; then
  common_test_pass "lint exits non-zero: the moved-away flag mention does not create a false pass"
else
  common_test_fail "lint exited 0 despite the moved-away-flag fixture (expected the retired flag to be flagged):
$(cat "$CASE6_OUT")"
fi
if grep -qE 'fakecmd-434.*does not accept --retired|--retired.*does not accept' "$CASE6_OUT"; then
  common_test_pass "lint flags /fakecmd-434 --retired as a non-accepted flag"
else
  common_test_fail "lint did not flag /fakecmd-434 --retired as a non-accepted flag:
$(cat "$CASE6_OUT")"
fi
if grep -qE '\[VIOLATION\].*fakecmd-434 --live|fakecmd-434.*--live.*VIOLATION' "$CASE6_OUT"; then
  common_test_fail "lint wrongly flagged /fakecmd-434 --live, a genuinely accepted flag:
$(cat "$CASE6_OUT")"
else
  common_test_pass "lint does not flag /fakecmd-434 --live, which the Sub-Mode Dispatch list accepts"
fi

# =====================================================================
# Case 7 (run-time enumeration at the flag level): a second synthetic command whose Sub-Mode
# Dispatch list names a synthetic accepted flag changes the verdict with no edit to the lint --
# the flag-level analogue of Case 3's command-level self-updating-behavior proof.
# =====================================================================
common_test_info "=== run-time enumeration at the flag level ==="

CASE7_DIR="$WORKDIR/case7-runtime-flag"
mkdir -p "$CASE7_DIR/commands"
cat > "$CASE7_DIR/commands/newcmd2-434.md" << 'EOF'
# Command: /newcmd2-434

**Purpose**: A synthetic command used only to prove flag-level enumeration is derived, not
hardcoded.

<argument_parsing>
  <step_1>
    **Sub-Mode Dispatch** (first match wins, 1 sub-modes total):
    1. `--newflag-434` -> A synthetic accepted flag.
  </step_1>
</argument_parsing>
EOF
cat > "$CASE7_DIR/usage.md" << 'EOF'
Run /newcmd2-434 --newflag-434 to proceed.
Run /newcmd2-434 --notaflag-434 to proceed.
EOF

CASE7_OUT="$WORKDIR/case7-out.txt"
bash "$LINT_SCRIPT" --verbose "$CASE7_DIR" >"$CASE7_OUT" 2>&1
CASE7_RC=$?

if [[ "$CASE7_RC" -ne 0 ]]; then
  common_test_pass "lint exits non-zero: the synthetic unaccepted flag is still caught"
else
  common_test_fail "lint exited 0 despite /newcmd2-434 --notaflag-434 (expected a violation):
$(cat "$CASE7_OUT")"
fi
if grep -q "newcmd2-434 --newflag-434" "$CASE7_OUT" && ! grep -qE '\[VIOLATION\].*newflag-434' "$CASE7_OUT"; then
  common_test_pass "lint accepts the synthetic flag declared only by this fixture's commands/ file"
else
  common_test_fail "lint did not accept the fixture-declared synthetic flag --newflag-434:
$(cat "$CASE7_OUT")"
fi
if grep -qE '\[VIOLATION\].*notaflag-434' "$CASE7_OUT"; then
  common_test_pass "lint flags the synthetic flag the fixture command does not declare"
else
  common_test_fail "lint did not flag --notaflag-434, which no fixture file declares:
$(cat "$CASE7_OUT")"
fi

# =====================================================================
# Case 8 (Q2 -- duplicate basename, any-may-accept): a command name resolving to two fixture
# commands/*.md files, where only ONE of the two accepts the referenced flag. The occurrence must
# be exempt (any-may-accept), and the summary must emit exactly one structural finding for this
# basename -- not zero (silent ambiguity) and not one per occurrence (severity machinery the lint
# does not have).
# =====================================================================
common_test_info "=== Q2: duplicate basename is any-may-accept, with one structural finding ==="

CASE8_DIR="$WORKDIR/case8-dup"
mkdir -p "$CASE8_DIR/extA/commands" "$CASE8_DIR/extB/commands"
cat > "$CASE8_DIR/extA/commands/dupcmd-434.md" << 'EOF'
# Command: /dupcmd-434

<argument_parsing>
  <step_1>
    **Sub-Mode Dispatch** (first match wins, 1 sub-modes total):
    1. `--shared-434` -> Accepted by extA's copy only.
  </step_1>
</argument_parsing>
EOF
cat > "$CASE8_DIR/extB/commands/dupcmd-434.md" << 'EOF'
# Command: /dupcmd-434

<argument_parsing>
  <step_1>
    **Sub-Mode Dispatch** (first match wins, 1 sub-modes total):
    1. `--other-434` -> A different flag; does not accept --shared-434.
  </step_1>
</argument_parsing>
EOF
cat > "$CASE8_DIR/usage.md" << 'EOF'
Run /dupcmd-434 --shared-434 to proceed.
EOF

CASE8_OUT="$WORKDIR/case8-out.txt"
bash "$LINT_SCRIPT" "$CASE8_DIR" >"$CASE8_OUT" 2>&1
CASE8_RC=$?

if [[ "$CASE8_RC" -eq 0 ]]; then
  common_test_pass "lint exits 0: any-may-accept exempts the occurrence (extA's copy accepts it)"
else
  common_test_fail "lint rejected /dupcmd-434 --shared-434 despite extA's copy accepting it (any-may-accept):
$(cat "$CASE8_OUT")"
fi
CASE8_FINDING_COUNT="$(grep -c 'dupcmd-434 resolves to 2 commands' "$CASE8_OUT" || true)"
if [[ "$CASE8_FINDING_COUNT" -eq 1 ]]; then
  common_test_pass "lint emits exactly one structural finding for the ambiguous /dupcmd-434 basename"
else
  common_test_fail "lint emitted $CASE8_FINDING_COUNT structural findings for /dupcmd-434 (expected exactly 1):
$(cat "$CASE8_OUT")"
fi

# =====================================================================
# =====================================================================
# Case 9 (Phase 2 -- widened-shape false-positive classes): one fixture per measured
# false-positive class, each asserted EXEMPT (never flagged), alongside a genuinely fake command
# in the same file asserted FLAGGED -- proving the exclusions narrow the widened shape without
# swallowing a real violation.
# =====================================================================
common_test_info "=== widened shape: measured false-positive classes stay exempt ==="

CASE9_DIR="$WORKDIR/case9-fp-classes"
mkdir -p "$CASE9_DIR"
cat > "$CASE9_DIR/fp-classes.md" << 'EOF'
POST /fake-endpoint-434 returns JSON.
See `/specs/434_fake` for details.
Visit github.com/fakeorg434/fakerepo for source.
Use `/command` as a stand-in for any real command.
Try `/help` or `/ide` in Claude Code.
Check /tmp and /proc for runtime state.
There is no `/notarealcmd-434` command.
See `/definitely-fake-cmd-434` for details.
EOF

CASE9_OUT="$WORKDIR/case9-out.txt"
bash "$LINT_SCRIPT" --verbose "$CASE9_DIR" >"$CASE9_OUT" 2>&1
CASE9_RC=$?

for class_label_pattern in \
  "HTTP endpoint:fake-endpoint-434" \
  "repository path:specs" \
  "GitHub org segment:fakeorg434" \
  "generic placeholder:/command as a stand-in" \
  "Claude Code built-in (help):/help" \
  "Claude Code built-in (ide):/ide" \
  "filesystem path prefix (tmp):/tmp and /proc for runtime" \
  "filesystem path prefix (proc):/proc for runtime" \
  "absence assertion (there is no):notarealcmd-434"
do
  class_label="${class_label_pattern%%:*}"
  needle="${class_label_pattern#*:}"
  if grep -F "$needle" "$CASE9_OUT" | grep -q "VIOLATION"; then
    common_test_fail "false-positive class '$class_label' ($needle) was flagged as a VIOLATION:
$(grep -F "$needle" "$CASE9_OUT")"
  else
    common_test_pass "false-positive class '$class_label' ($needle) is not flagged"
  fi
done

if [[ "$CASE9_RC" -ne 0 ]] && grep -q "definitely-fake-cmd-434" "$CASE9_OUT"; then
  common_test_pass "a genuinely fake command in the same file is still flagged (exclusions do not overreach)"
else
  common_test_fail "the genuinely fake command /definitely-fake-cmd-434 was NOT flagged alongside the exempted false positives:
$(cat "$CASE9_OUT")"
fi

# =====================================================================
# Case 10 (Phase 2 -- .sh runtime-error-message shape and the negated-match-assertion sub-case of
# Q4 Rule 2): a non-"test-"-prefixed .sh fixture (so the TEST-HARNESS FILE EXCLUSION does not
# itself hide the content) pinning (a) a bare, non-backticked `/cmd --flag` reference inside a
# shell echo/comment -- the exact shape `/zotero --setup`'s real occurrences use -- and (b) the
# negated-grep-against-a-quoted-ERE-string shape the real corpus's absence-assertion tests use.
# =====================================================================
common_test_info "=== .sh shape: runtime-error message and negated-match-assertion ==="

CASE10_DIR="$WORKDIR/case10-sh-shapes"
mkdir -p "$CASE10_DIR"
cat > "$CASE10_DIR/assertions-434.sh" << 'EOF'
#!/usr/bin/env bash
echo "Run /definitely-fake-cmd2-434 --setup to initialize." >&2
output="no such line here"
if ! grep -qE "^  ?/notarealcmd2-434( |$)" <<< "$output"; then
  echo "absence confirmed"
fi
EOF

CASE10_OUT="$WORKDIR/case10-out.txt"
bash "$LINT_SCRIPT" --verbose "$CASE10_DIR" >"$CASE10_OUT" 2>&1
CASE10_RC=$?

if [[ "$CASE10_RC" -ne 0 ]] && grep -q "definitely-fake-cmd2-434" "$CASE10_OUT"; then
  common_test_pass "the .sh runtime-error-message shape (bare /cmd --flag in an echo string) is caught"
else
  common_test_fail "the .sh runtime-error-message shape was not caught:
$(cat "$CASE10_OUT")"
fi
if grep -q "notarealcmd2-434" "$CASE10_OUT"; then
  common_test_fail "the negated-match-assertion's quoted-ERE-embedded command was treated as a live reference (expected: never a candidate at all):
$(grep notarealcmd2-434 "$CASE10_OUT")"
else
  common_test_pass "the negated-match-assertion's quoted-ERE-embedded command is never even a candidate"
fi

# =====================================================================
# Case 11 (built-in exemption marker): a per-line builtin-cmd-ok marker exempts an otherwise
# undefined command from the Next:-or-Run shape (Layer 2a); the byte-identical line without the
# marker is still a VIOLATION naming the same command, proving the MARKER -- not the command
# name -- drives the verdict (mirrors the Case 1 / Case 2 positive-plus-control pattern).
# =====================================================================
common_test_info "=== built-in exemption marker: the marker, not the command name, drives the verdict ==="

CASE11_MARKED="$WORKDIR/case11-marked.md"
cat > "$CASE11_MARKED" << 'EOF'
Run /totally-fake-cmd-512 <!-- builtin-cmd-ok: synthetic built-in, no definition file by design -->
EOF

CASE11_MARKED_OUT="$WORKDIR/case11-marked-out.txt"
if bash "$LINT_SCRIPT" --verbose "$CASE11_MARKED" >"$CASE11_MARKED_OUT" 2>&1; then
  common_test_pass "a marked recommendation of an undefined command exits 0"
else
  common_test_fail "a marked recommendation of an undefined command did not exit 0:
$(cat "$CASE11_MARKED_OUT")"
fi
if grep -q "VIOLATION" "$CASE11_MARKED_OUT"; then
  common_test_fail "a marked recommendation of an undefined command was flagged as a violation:
$(cat "$CASE11_MARKED_OUT")"
else
  common_test_pass "a marked recommendation of an undefined command reports no violation"
fi
if grep -q "line carries builtin-cmd-ok marker" "$CASE11_MARKED_OUT"; then
  common_test_pass "verbose output reports the builtin-cmd-ok marker reason"
else
  common_test_fail "verbose output did not report the builtin-cmd-ok marker reason:
$(cat "$CASE11_MARKED_OUT")"
fi

CASE11_UNMARKED="$WORKDIR/case11-unmarked.md"
cat > "$CASE11_UNMARKED" << 'EOF'
Run /totally-fake-cmd-512
EOF

CASE11_UNMARKED_OUT="$WORKDIR/case11-unmarked-out.txt"
if bash "$LINT_SCRIPT" "$CASE11_UNMARKED" >"$CASE11_UNMARKED_OUT" 2>&1; then
  common_test_fail "the byte-identical line without the marker exited 0 (expected non-zero -- the marker, not the command name, must drive the verdict):
$(cat "$CASE11_UNMARKED_OUT")"
else
  common_test_pass "the byte-identical line without the marker exits non-zero"
fi
if grep -q "totally-fake-cmd-512" "$CASE11_UNMARKED_OUT"; then
  common_test_pass "the unmarked line names the command as a violation"
else
  common_test_fail "the unmarked line did not name the command as a violation:
$(cat "$CASE11_UNMARKED_OUT")"
fi

# Ordering assertion: a line carrying the marker but no Next:/Run (or widened) recommendation
# shape at all reports the ordinary shapeless reason, never the marker reason -- the marker check
# is reached only after a candidate command has already been extracted.
CASE11_SHAPELESS="$WORKDIR/case11-shapeless.md"
cat > "$CASE11_SHAPELESS" << 'EOF'
This line has no recommendation shape at all <!-- builtin-cmd-ok: irrelevant reason -->
EOF

CASE11_SHAPELESS_OUT="$WORKDIR/case11-shapeless-out.txt"
bash "$LINT_SCRIPT" --verbose "$CASE11_SHAPELESS" >"$CASE11_SHAPELESS_OUT" 2>&1
if grep -q "builtin-cmd-ok marker" "$CASE11_SHAPELESS_OUT"; then
  common_test_fail "a shapeless line carrying the marker was reported as marker-exempt instead of shapeless:
$(cat "$CASE11_SHAPELESS_OUT")"
else
  common_test_pass "a shapeless line carrying the marker is never even a candidate (marker check is never reached)"
fi

# =====================================================================
# Case 12 (Phase 3 structural fixes): one positive + one no-false-positive negative fixture per
# new exclusion mechanism added this phase.
# =====================================================================
common_test_info "=== Phase 3: Run placeholder, rate-denominator, Q4 case-insensitivity, colon-chain, self-scan ==="

# (a) GENERIC_PLACEHOLDER_WORDS[Run]: the "`Next:`/`Run`" cross-reference idiom (used by this
# corpus's own command-flag-declaration-conventions.md) must not be flagged as a /Run violation,
# but a genuine Next:/Run-shaped recommendation of a fake command on another line must still be.
CASE12A="$WORKDIR/case12a-run-placeholder.md"
cat > "$CASE12A" << 'EOF'
Not only a `Next:`/`Run` recommendation line, this one just cross-references the shape.
Next: /totally-fake-cmd-512
EOF
CASE12A_OUT="$WORKDIR/case12a-out.txt"
bash "$LINT_SCRIPT" --verbose "$CASE12A" >"$CASE12A_OUT" 2>&1
if grep -q "VIOLATION:Run" "$CASE12A_OUT"; then
  common_test_fail "the Next:/Run cross-reference idiom was flagged as a /Run violation:
$(cat "$CASE12A_OUT")"
else
  common_test_pass "the Next:/Run cross-reference idiom (GENERIC_PLACEHOLDER_WORDS[Run]) is not flagged"
fi
if grep -q "totally-fake-cmd-512" "$CASE12A_OUT"; then
  common_test_pass "a genuine Next:/Run-shaped recommendation on another line is still flagged"
else
  common_test_fail "a genuine Next:/Run-shaped recommendation was NOT flagged alongside the exempted idiom:
$(cat "$CASE12A_OUT")"
fi

# (b) RATE_DENOMINATOR_RE: a currency/count rate expression must not be flagged, but a genuinely
# fake command elsewhere in the same file must still be.
CASE12B="$WORKDIR/case12b-rate.md"
cat > "$CASE12B" << 'EOF'
Budget tier: $250K+ /year direct costs, full categorical breakdown.
See `/totally-fake-cmd-512` for details.
EOF
CASE12B_OUT="$WORKDIR/case12b-out.txt"
bash "$LINT_SCRIPT" --verbose "$CASE12B" >"$CASE12B_OUT" 2>&1
if grep -F "/year" "$CASE12B_OUT" | grep -q "VIOLATION"; then
  common_test_fail "the currency rate expression (\$250K+ /year) was flagged as a VIOLATION:
$(grep -F "/year" "$CASE12B_OUT")"
else
  common_test_pass "the currency rate expression (RATE_DENOMINATOR_RE) is not flagged"
fi
if grep -q "totally-fake-cmd-512" "$CASE12B_OUT"; then
  common_test_pass "a genuinely fake command in the same rate-expression file is still flagged"
else
  common_test_fail "the genuinely fake command was NOT flagged alongside the exempted rate expression:
$(cat "$CASE12B_OUT")"
fi

# (c) WIDENED_NEGATIVE_RE historical/superseded, case-insensitive: a sentence-initial
# "**Historical**:" or "**Superseded**:" marker must exempt its own line's command mention, but a
# genuinely fake command elsewhere in the same file must still be flagged.
CASE12C="$WORKDIR/case12c-historical.md"
cat > "$CASE12C" << 'EOF'
**Historical**: the `/retired-cmd-512` command named below has since been deleted.
**Superseded note**: `/another-retired-512` was the original design.
See `/totally-fake-cmd-512` for details.
EOF
CASE12C_OUT="$WORKDIR/case12c-out.txt"
bash "$LINT_SCRIPT" --verbose "$CASE12C" >"$CASE12C_OUT" 2>&1
if grep -F "retired-cmd-512" "$CASE12C_OUT" | grep -q "VIOLATION"; then
  common_test_fail "the sentence-initial **Historical**: line was flagged as a VIOLATION:
$(grep -F "retired-cmd-512" "$CASE12C_OUT")"
else
  common_test_pass "a sentence-initial **Historical**: marker exempts its own line (case-insensitive Q4 match)"
fi
if grep -F "another-retired-512" "$CASE12C_OUT" | grep -q "VIOLATION"; then
  common_test_fail "the sentence-initial **Superseded note**: line was flagged as a VIOLATION:
$(grep -F "another-retired-512" "$CASE12C_OUT")"
else
  common_test_pass "a sentence-initial **Superseded note**: marker exempts its own line (case-insensitive Q4 match)"
fi
if grep -q "totally-fake-cmd-512" "$CASE12C_OUT"; then
  common_test_pass "a genuinely fake command in the same historical-marker file is still flagged"
else
  common_test_fail "the genuinely fake command was NOT flagged alongside the exempted historical markers:
$(cat "$CASE12C_OUT")"
fi

# (d) Colon-chain consumption fix: EVERY item in a "label1:/label2:/label3:" chain must be
# exempted by the colon-delimited label-alternative idiom, not only the first -- and a command
# that merely starts with a colon-preceded slash but does NOT close on a trailing colon must
# still be flagged (the idiom requires BOTH boundaries).
CASE12D="$WORKDIR/case12d-colonchain.md"
cat > "$CASE12D" << 'EOF'
Each of goal:/tried:/failed: is omitted when its subfield is absent.
See label1:/totally-fake-cmd-512 is great for details.
EOF
CASE12D_OUT="$WORKDIR/case12d-out.txt"
bash "$LINT_SCRIPT" --verbose "$CASE12D" >"$CASE12D_OUT" 2>&1
if grep -E "VIOLATION:(tried|failed)$" "$CASE12D_OUT"; then
  common_test_fail "a non-first item in the goal:/tried:/failed: colon chain was flagged:
$(cat "$CASE12D_OUT")"
else
  common_test_pass "every item in a colon-delimited label chain is exempted, not only the first"
fi
if grep -q "totally-fake-cmd-512" "$CASE12D_OUT"; then
  common_test_pass "a colon-led span with no trailing colon (idiom not satisfied) is still flagged"
else
  common_test_fail "the genuinely fake command (no trailing colon) was NOT flagged:
$(cat "$CASE12D_OUT")"
fi

# (e) Self-scan exclusion: a copy of the lint's own file, kept at its own real basename, must
# report zero self-findings; the IDENTICAL content under a DIFFERENT basename must still be
# flagged -- proving the exclusion is basename-specific, not a blanket content allowlist.
CASE12E_DIR="$WORKDIR/case12e-selfscan"
mkdir -p "$CASE12E_DIR"
cp "$LINT_SCRIPT" "$CASE12E_DIR/lint-dead-command-recommendations.sh"
cp "$LINT_SCRIPT" "$CASE12E_DIR/not-excluded-copy.sh"
CASE12E_SELF_OUT="$WORKDIR/case12e-self-out.txt"
CASE12E_OTHER_OUT="$WORKDIR/case12e-other-out.txt"
bash "$LINT_SCRIPT" --quiet "$CASE12E_DIR/lint-dead-command-recommendations.sh" >"$CASE12E_SELF_OUT" 2>&1
CASE12E_SELF_RC=$?
bash "$LINT_SCRIPT" --quiet "$CASE12E_DIR/not-excluded-copy.sh" >"$CASE12E_OTHER_OUT" 2>&1
CASE12E_OTHER_RC=$?
if [[ "$CASE12E_SELF_RC" -eq 0 ]] && [[ ! -s "$CASE12E_SELF_OUT" ]]; then
  common_test_pass "a copy at the lint's own basename reports zero self-findings (self-scan exclusion)"
else
  common_test_fail "a copy at the lint's own basename was NOT fully self-scan-excluded (rc=$CASE12E_SELF_RC):
$(cat "$CASE12E_SELF_OUT")"
fi
if [[ "$CASE12E_OTHER_RC" -ne 0 ]] && [[ -s "$CASE12E_OTHER_OUT" ]]; then
  common_test_pass "the identical content under a DIFFERENT basename is still flagged (exclusion is basename-specific)"
else
  common_test_fail "the IDENTICAL content under a different basename was also fully exempt (exclusion is not basename-specific, rc=$CASE12E_OTHER_RC):
$(cat "$CASE12E_OTHER_OUT")"
fi

# =====================================================================
# External-source-store fixture: a synthetic root holding a .claude-extensions.json whose
# core.source_dir resolves to a real core extension source tree, and no local
# agent-system/extensions directory anywhere in the fixture tree. The lint script (plus its two
# sibling libraries) is COPIED into the fixture at the same relative depth
# (<root>/fakestore/scripts/lint/, libs at .../scripts/lib/) it occupies in the real tree, so
# common_repo_root's own fixed-depth candidate and the upward-walk fallback both land on <root>
# (which has no agent-system/extensions of its own) rather than on a path this fixture does not
# control. Exercises the DEFAULT_SCAN / valid-command-enumeration resolution path directly --
# every other case above passes an explicit path argument and never reaches it. The SOURCE-STORE
# copy is used deliberately here, regardless of what LINT_SCRIPT above resolved (it prefers
# deploy-tree-first): this fixture must exercise the logic as it is developed in the source
# store, never a possibly-stale deployed copy.
# =====================================================================
LINT_SCRIPT_STORE="$SCRIPT_DIR/../lint/lint-dead-command-recommendations.sh"
EXTSTORE_FIXTURE="$WORKDIR/extstore-lint"
mkdir -p "$EXTSTORE_FIXTURE/fakestore/scripts/lint" "$EXTSTORE_FIXTURE/fakestore/scripts/lib"
cp "$LINT_SCRIPT_STORE" "$EXTSTORE_FIXTURE/fakestore/scripts/lint/lint-dead-command-recommendations.sh"
cp "$SCRIPT_DIR/../lib/common.sh" "$SCRIPT_DIR/../lib/lint-corpus-scan-lib.sh" \
  "$EXTSTORE_FIXTURE/fakestore/scripts/lib/"
# The source dir is resolved the way the rest of the system resolves it, so this fixture builds
# in the repository that OWNS the store and in a consumer repository alike:
#   1. a local agent-system/extensions/core (true in the owning repository);
#   2. failing that, this tree's own .claude-extensions.json core.source_dir indirection.
# Two tempting one-liners are both wrong and are deliberately not used. A hardcoded
# "$REPO_ROOT/agent-system/extensions/core" holds only in the owning repository, so it made
# these assertions fail in every consumer repository the system deploys into, where the lint
# enumerated zero commands and exited 2. Deriving the path from SCRIPT_DIR is wrong for the
# mirror-image reason: in a DEPLOYED tree this test sits at .claude/scripts/tests, whose
# grandparent is .claude itself -- a flat deploy artifact, not an extension root.
# When neither step resolves, the fixture cannot be built at all and its three assertions are
# SKIPPED with a notice, never recorded as passes: an unbuildable fixture must not read green.
EXTSTORE_SOURCE_DIR=""
if [[ -d "$REPO_ROOT/agent-system/extensions/core" ]]; then
  EXTSTORE_SOURCE_DIR="$REPO_ROOT/agent-system/extensions/core"
elif [[ -f "$REPO_ROOT/.claude-extensions.json" ]]; then
  EXTSTORE_CANDIDATE="$(jq -r '.extensions.core.source_dir // empty' \
    "$REPO_ROOT/.claude-extensions.json" 2>/dev/null)"
  if [[ -n "$EXTSTORE_CANDIDATE" && -d "$EXTSTORE_CANDIDATE" ]]; then
    EXTSTORE_SOURCE_DIR="$EXTSTORE_CANDIDATE"
  fi
fi

if [[ -z "$EXTSTORE_SOURCE_DIR" ]]; then
  echo "[SKIP] external-source-store fixture: no core extension source store reachable from" \
       "$REPO_ROOT (no local agent-system/extensions/core, and no resolvable" \
       ".claude-extensions.json core.source_dir). Its three assertions are skipped, not passed."
else
cat > "$EXTSTORE_FIXTURE/.claude-extensions.json" <<EOF
{"extensions":{"core":{"source_dir":"$EXTSTORE_SOURCE_DIR"}}}
EOF

EXTSTORE_OUTPUT="$(bash "$EXTSTORE_FIXTURE/fakestore/scripts/lint/lint-dead-command-recommendations.sh" 2>&1)"
EXTSTORE_EXIT=$?
if [[ "$EXTSTORE_EXIT" -ne 2 ]]; then
  common_test_pass "lint does not exit 2 (environment error) against the external-source-store fixture"
else
  common_test_fail "lint exited 2 (environment error) against the external-source-store fixture (output: $EXTSTORE_OUTPUT)"
fi
if grep -qE "^Files checked: [1-9]" <<< "$EXTSTORE_OUTPUT"; then
  common_test_pass "lint reports a non-empty file enumeration against the external-source-store fixture"
else
  common_test_fail "lint did not report a non-empty file enumeration against the external-source-store fixture (output: $EXTSTORE_OUTPUT)"
fi
if ! grep -q "valid-command enumeration yielded an empty set" <<< "$EXTSTORE_OUTPUT"; then
  common_test_pass "lint's valid-command enumeration is non-empty against the external-source-store fixture"
else
  common_test_fail "lint reported an empty valid-command enumeration against the external-source-store fixture (output: $EXTSTORE_OUTPUT)"
fi
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: $PASSED passed, $FAILED failed"

if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi
exit 0
