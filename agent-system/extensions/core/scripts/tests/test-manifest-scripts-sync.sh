#!/usr/bin/env bash
# test-manifest-scripts-sync.sh - Fixture-driven regression suite for sync-manifest-scripts.sh
# (--check/--write) AND for check-extension-docs.sh's Rule Q (check_undeclared_scripts), whose
# only prior coverage was indirect (the real repo's own extensions happening to be clean).
# This is Rule Q's first dedicated fixture.
#
# Structural model: test-index-entries-schema.sh (pass()/fail() counters, mktemp -d workdir with
# a trap EXIT cleanup, a synthetic EXT_DIR holding ONLY fixture extensions, REPO_ROOT/EXT_DIR
# always passed explicitly to the scripts under test rather than left to auto-detect). Unlike
# that suite, two scripts are under test here (sync-manifest-scripts.sh and, for its own first-
# ever fixture, check-extension-docs.sh's Rule Q), both resolved SOURCE-STORE-first for the same
# reason that suite documents: this suite validates logic as it is developed in the source
# store, and preferring a deployed copy would silently test stale logic.
#
# Exit codes: 0 -- all assertions PASS; 1 -- at least one assertion FAILED; 2 -- environment
# error (a script under test was not found at any candidate path, or jq is missing).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

SYNC_SCRIPT="$(common_test_resolve_subject "sync-manifest-scripts.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/sync-manifest-scripts.sh" \
  "$SCRIPT_DIR/../sync-manifest-scripts.sh")" || exit 2
common_test_declare_subject "$SYNC_SCRIPT"

DOCS_SCRIPT="$(common_test_resolve_subject "check-extension-docs.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/check-extension-docs.sh" \
  "$SCRIPT_DIR/../check-extension-docs.sh")" || exit 2
common_test_declare_subject "$DOCS_SCRIPT"

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required to build fixture JSON and is not on PATH" >&2
  exit 1
fi

PASSED=0
FAILED=0

common_test_workdir_init

FIXTURE_EXT_DIR="$WORKDIR/extensions"
FIXTURE_REPO="$WORKDIR/repo"
mkdir -p "$FIXTURE_REPO"

# A real git repo is required: both scripts under test resolve tracked files via
# `git ls-files`, and sync-manifest-scripts.sh's REPO_ROOT-bypass path needs a `.git` to exist
# somewhere sensible even though it is never walked for this suite's EXT_DIR-scoped calls.
( cd "$FIXTURE_REPO" && git init -q && git config user.email t@t.com && git config user.name t )

write_manifest() {
  # Usage: write_manifest <scripts_json_array_literal>
  cat > "$FIXTURE/manifest.json" <<EOF
{
  "name": "fixture",
  "version": "0.0.1",
  "provides": {
    "scripts": $1
  },
  "merge_targets": {
    "claudemd": {
      "source": "EXTENSION.md"
    }
  }
}
EOF
}

# EXT_DIR lives INSIDE $FIXTURE_REPO so `git ls-files` (run with -C "$REPO_ROOT", i.e.
# -C "$FIXTURE_REPO") returns REPO_ROOT-relative paths that both scripts under test can
# prefix-strip correctly against this fixture's own ext_rel.
FIXTURE_EXT_DIR="$FIXTURE_REPO/extensions"
FIXTURE="$FIXTURE_EXT_DIR/fixture"
mkdir -p "$FIXTURE/context" "$FIXTURE/scripts/tests" "$FIXTURE/scripts/deprecated"
printf '# fixture\n' > "$FIXTURE/README.md"
printf 'line\n' > "$FIXTURE/EXTENSION.md"
cat > "$FIXTURE/index-entries.json" <<'EOF'
{
  "entries": []
}
EOF
: > "$FIXTURE/scripts/state-write.sh"
: > "$FIXTURE/scripts/system-defect-record.sh"
: > "$FIXTURE/scripts/sync.sh"
: > "$FIXTURE/scripts/zzz-last.sh"
: > "$FIXTURE/scripts/deprecated/old.sh"

write_manifest '[
      "state-write.sh",
      "system-defect-record.sh"
    ]'

( cd "$FIXTURE_REPO" && git add extensions/fixture && git commit -q -m fixture )

# SECOND fixture extension, "fixture2" -- exists from the start of this suite so a
# cross-extension non-interference assertion is possible at all (the original fixture here had
# only one extension). Declared fully clean (both scripts present and declared) through every
# PRE-EXISTING test section above and below this point; Phase 5's own narrowing section (further
# down) deliberately reopens a gap in it only when it needs one, and restores it afterward.
FIXTURE2="$FIXTURE_EXT_DIR/fixture2"
mkdir -p "$FIXTURE2/scripts"
write_manifest2() {
  # Usage: write_manifest2 <scripts_json_array_literal>
  cat > "$FIXTURE2/manifest.json" <<EOF
{
  "name": "fixture2",
  "version": "0.0.1",
  "provides": {
    "scripts": $1
  }
}
EOF
}
: > "$FIXTURE2/scripts/already.sh"
: > "$FIXTURE2/scripts/another.sh"
write_manifest2 '[
      "already.sh",
      "another.sh"
    ]'
( cd "$FIXTURE_REPO" && git add extensions/fixture2 && git commit -q -m fixture2 )

run_sync() {
  SYNC_OUTPUT="$(REPO_ROOT="$FIXTURE_REPO" EXT_DIR="$FIXTURE_EXT_DIR" bash "$SYNC_SCRIPT" "$@" 2>&1)"
  SYNC_EXIT=$?
}

# ── --check: names both missing files, exits nonzero ───────────────────────────────────────────
run_sync --check
if [[ "$SYNC_EXIT" -ne 0 ]]; then
  common_test_pass "sync-manifest-scripts.sh --check exits nonzero on an unregistered-script fixture"
else
  common_test_fail "sync-manifest-scripts.sh --check exited 0 on an unregistered-script fixture"
fi
if grep -q "script file on disk NOT in provides.scripts: scripts/sync.sh" <<< "$SYNC_OUTPUT"; then
  common_test_pass "sync-manifest-scripts.sh --check names scripts/sync.sh"
else
  common_test_fail "sync-manifest-scripts.sh --check did not name scripts/sync.sh (output: $SYNC_OUTPUT)"
fi
if grep -q "script file on disk NOT in provides.scripts: scripts/zzz-last.sh" <<< "$SYNC_OUTPUT"; then
  common_test_pass "sync-manifest-scripts.sh --check names scripts/zzz-last.sh"
else
  common_test_fail "sync-manifest-scripts.sh --check did not name scripts/zzz-last.sh"
fi
if grep -q "deprecated/old.sh" <<< "$SYNC_OUTPUT"; then
  common_test_fail "sync-manifest-scripts.sh --check incorrectly flagged deprecated/old.sh"
else
  common_test_pass "sync-manifest-scripts.sh --check exempts deprecated/old.sh"
fi

# ── --check on a fully-declared fixture: exits 0 ────────────────────────────────────────────────
write_manifest '[
      "state-write.sh",
      "sync.sh",
      "system-defect-record.sh",
      "zzz-last.sh"
    ]'
run_sync --check
if [[ "$SYNC_EXIT" -eq 0 ]]; then
  common_test_pass "sync-manifest-scripts.sh --check exits 0 when every tracked script is declared"
else
  common_test_fail "sync-manifest-scripts.sh --check exited nonzero on a fully-declared fixture (output: $SYNC_OUTPUT)"
fi

# ── --write: adds exactly the missing entries, alphabetical position, full-file diff ───────────
write_manifest '[
      "state-write.sh",
      "system-defect-record.sh"
    ]'
run_sync --write
AFTER_WRITE="$(cat "$FIXTURE/manifest.json")"
if jq -e . <<< "$AFTER_WRITE" > /dev/null 2>&1; then
  common_test_pass "sync-manifest-scripts.sh --write leaves valid JSON"
else
  common_test_fail "sync-manifest-scripts.sh --write produced invalid JSON"
fi
EXPECTED_AFTER='{
  "name": "fixture",
  "version": "0.0.1",
  "provides": {
    "scripts": [
      "state-write.sh",
      "sync.sh",
      "system-defect-record.sh",
      "zzz-last.sh"
    ]
  },
  "merge_targets": {
    "claudemd": {
      "source": "EXTENSION.md"
    }
  }
}'
if [[ "$AFTER_WRITE" == "$EXPECTED_AFTER" ]]; then
  common_test_pass "sync-manifest-scripts.sh --write inserts exactly the two missing entries, alphabetically, and changes nothing else"
else
  common_test_fail "sync-manifest-scripts.sh --write produced unexpected content:
--- expected ---
$EXPECTED_AFTER
--- actual ---
$AFTER_WRITE"
fi
run_sync --check
if [[ "$SYNC_EXIT" -eq 0 ]]; then
  common_test_pass "sync-manifest-scripts.sh --check is clean immediately after --write (idempotent repair)"
else
  common_test_fail "sync-manifest-scripts.sh --check still reports a gap after --write"
fi

# ── --write on a non-jq-canonical manifest leaves unrelated formatting intact ───────────────────
cat > "$FIXTURE/manifest.json" <<'EOF'
{
  "name": "fixture",
  "version": "0.0.1",
  "provides": {
    "scripts": [
      "state-write.sh",
      "system-defect-record.sh"
    ],
    "hooks": ["a-compact-array.sh", "left-exactly-as-is.sh"]
  },
  "merge_targets": {
    "claudemd": {
      "source": "EXTENSION.md"
    }
  }
}
EOF
run_sync --write
if grep -q '"hooks": \["a-compact-array.sh", "left-exactly-as-is.sh"\]' "$FIXTURE/manifest.json"; then
  common_test_pass "sync-manifest-scripts.sh --write leaves an unrelated compact array (non-jq-canonical formatting) untouched"
else
  common_test_fail "sync-manifest-scripts.sh --write reformatted an unrelated array it should not have touched"
fi
if grep -q '"sync.sh"' "$FIXTURE/manifest.json" && grep -q '"zzz-last.sh"' "$FIXTURE/manifest.json"; then
  common_test_pass "sync-manifest-scripts.sh --write still repaired provides.scripts on the non-canonical manifest"
else
  common_test_fail "sync-manifest-scripts.sh --write did not repair provides.scripts on the non-canonical manifest"
fi

# ── declared-but-absent: reported, never auto-removed ───────────────────────────────────────────
write_manifest '[
      "ghost-entry.sh",
      "state-write.sh",
      "sync.sh",
      "system-defect-record.sh",
      "zzz-last.sh"
    ]'
run_sync --check
if grep -q "declares 'scripts/ghost-entry.sh' but no such file is tracked on disk" <<< "$SYNC_OUTPUT"; then
  common_test_pass "sync-manifest-scripts.sh --check reports a declared-but-absent entry"
else
  common_test_fail "sync-manifest-scripts.sh --check did not report the declared-but-absent entry (output: $SYNC_OUTPUT)"
fi
if [[ "$SYNC_EXIT" -ne 0 ]]; then
  common_test_pass "sync-manifest-scripts.sh --check exits nonzero on a declared-but-absent gap alone"
else
  common_test_fail "sync-manifest-scripts.sh --check exited 0 despite a declared-but-absent gap"
fi
run_sync --write
if grep -q '"ghost-entry.sh"' "$FIXTURE/manifest.json"; then
  common_test_pass "sync-manifest-scripts.sh --write never auto-removes a declared-but-absent entry"
else
  common_test_fail "sync-manifest-scripts.sh --write incorrectly removed a declared-but-absent entry"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# --only PATH[,PATH...] narrowing: restricts WHICH missing entries --write inserts, never the
# git-ls-files/jq diff itself. Reopen a two-missing-entry baseline in fixture/ (reusing its
# existing four-script disk layout) and a one-missing-entry gap in fixture2/.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
write_manifest '[
      "state-write.sh",
      "system-defect-record.sh"
    ]'
write_manifest2 '[
      "already.sh"
    ]'
FIXTURE2_BEFORE="$(cat "$FIXTURE2/manifest.json")"

# Narrowed --write naming only fixture/'s own zzz-last.sh -- sorts after every existing entry, so
# this also exercises the trailing-comma-on-append mechanics (the one case that touches an
# existing line's text at all).
run_sync --write --only "extensions/fixture/scripts/zzz-last.sh"
if [[ "$SYNC_EXIT" -eq 0 ]]; then
  common_test_pass "narrowed --write (fixture/zzz-last.sh only) exits 0"
else
  common_test_fail "narrowed --write (fixture/zzz-last.sh only) exited $SYNC_EXIT (output: $SYNC_OUTPUT)"
fi
if grep -q '"zzz-last.sh"' "$FIXTURE/manifest.json"; then
  common_test_pass "narrowed --write inserts the named missing entry (zzz-last.sh) into fixture/manifest.json"
else
  common_test_fail "narrowed --write did not insert zzz-last.sh into fixture/manifest.json (content: $(cat "$FIXTURE/manifest.json"))"
fi
if grep -q '"sync.sh"' "$FIXTURE/manifest.json"; then
  common_test_fail "narrowed --write incorrectly inserted an unnamed missing entry (sync.sh) into fixture/manifest.json"
else
  common_test_pass "narrowed --write left the unnamed same-extension missing entry (sync.sh) uninserted"
fi
if jq -e . "$FIXTURE/manifest.json" > /dev/null 2>&1; then
  common_test_pass "narrowed --write (fixture/zzz-last.sh only) leaves valid JSON in fixture/manifest.json"
else
  common_test_fail "narrowed --write (fixture/zzz-last.sh only) produced invalid JSON in fixture/manifest.json"
fi
FIXTURE2_AFTER="$(cat "$FIXTURE2/manifest.json")"
if [[ "$FIXTURE2_BEFORE" == "$FIXTURE2_AFTER" ]]; then
  common_test_pass "narrowed --write naming only fixture/'s own path leaves the second extension's concurrently-missing entry (another.sh) uninserted and fixture2/manifest.json byte-identical"
else
  common_test_fail "narrowed --write naming only fixture/'s own path modified fixture2/manifest.json:
--- before ---
$FIXTURE2_BEFORE
--- after ---
$FIXTURE2_AFTER"
fi
EXPECTED_NARROWED_FIXTURE='{
  "name": "fixture",
  "version": "0.0.1",
  "provides": {
    "scripts": [
      "state-write.sh",
      "system-defect-record.sh",
      "zzz-last.sh"
    ]
  },
  "merge_targets": {
    "claudemd": {
      "source": "EXTENSION.md"
    }
  }
}'
if [[ "$(cat "$FIXTURE/manifest.json")" == "$EXPECTED_NARROWED_FIXTURE" ]]; then
  common_test_pass "narrowed --write's surgical insertion mechanics are unchanged: zzz-last.sh appended at the end with a trailing comma added to the previously-last entry, nothing else touched"
else
  common_test_fail "narrowed --write produced unexpected content:
--- expected ---
$EXPECTED_NARROWED_FIXTURE
--- actual ---
$(cat "$FIXTURE/manifest.json")"
fi

# Unnarrowed --write still corrects every extension (the remaining gaps in both fixture/ and
# fixture2/).
run_sync --write
if grep -q '"sync.sh"' "$FIXTURE/manifest.json"; then
  common_test_pass "unnarrowed --write inserts the remaining missing entry (sync.sh) into fixture/manifest.json"
else
  common_test_fail "unnarrowed --write did not insert sync.sh into fixture/manifest.json"
fi
if grep -q '"another.sh"' "$FIXTURE2/manifest.json"; then
  common_test_pass "unnarrowed --write inserts fixture2's own missing entry (another.sh)"
else
  common_test_fail "unnarrowed --write did not insert another.sh into fixture2/manifest.json"
fi

# --check stays whole-corpus and unnarrowed, under both an absent and a (refused) present --only.
write_manifest '[
      "state-write.sh",
      "system-defect-record.sh"
    ]'
write_manifest2 '[
      "already.sh"
    ]'
run_sync --check
if grep -q "scripts/zzz-last.sh" <<< "$SYNC_OUTPUT" && grep -q "scripts/another.sh" <<< "$SYNC_OUTPUT"; then
  common_test_pass "--check (no --only) reports the whole corpus across both fixture extensions"
else
  common_test_fail "--check (no --only) did not report both extensions' missing entries (output: $SYNC_OUTPUT)"
fi
run_sync --check --only "extensions/fixture/scripts/zzz-last.sh"
if [[ "$SYNC_EXIT" -eq 2 ]]; then
  common_test_pass "--check --only is refused with exit 2 (narrowing is a --write-only concern)"
else
  common_test_fail "--check --only exited $SYNC_EXIT, expected 2 (output: $SYNC_OUTPUT)"
fi

# Malformed --only is refused with no write, on the same five conditions Phase 4 pinned for
# generate-context-line-counts.sh.
FIXTURE_BEFORE_MALFORMED="$(cat "$FIXTURE/manifest.json")"
run_sync --write --only ""
if [[ "$SYNC_EXIT" -eq 2 ]]; then
  common_test_pass "--write --only '' (empty value) refused with exit 2"
else
  common_test_fail "--write --only '' exited $SYNC_EXIT, expected 2 (output: $SYNC_OUTPUT)"
fi
run_sync --write --only
if [[ "$SYNC_EXIT" -eq 2 ]]; then
  common_test_pass "--write --only (missing value) refused with exit 2"
else
  common_test_fail "--write --only (no value) exited $SYNC_EXIT, expected 2 (output: $SYNC_OUTPUT)"
fi
run_sync --write --only "extensions/fixture/scripts/zzz-last.sh,,extensions/fixture2/scripts/another.sh"
if [[ "$SYNC_EXIT" -eq 2 ]]; then
  common_test_pass "--write --only with an embedded empty token refused with exit 2"
else
  common_test_fail "--write --only with an embedded empty token exited $SYNC_EXIT, expected 2 (output: $SYNC_OUTPUT)"
fi
run_sync --write --only "extensions/fixture/scripts/does-not-exist.sh"
if [[ "$SYNC_EXIT" -eq 2 ]]; then
  common_test_pass "--write --only with an unresolvable path refused with exit 2"
else
  common_test_fail "--write --only with an unresolvable path exited $SYNC_EXIT, expected 2 (output: $SYNC_OUTPUT)"
fi
run_sync --only "extensions/fixture/scripts/zzz-last.sh"
if [[ "$SYNC_EXIT" -eq 2 ]]; then
  common_test_pass "--only without --write refused with exit 2"
else
  common_test_fail "--only without --write exited $SYNC_EXIT, expected 2 (output: $SYNC_OUTPUT)"
fi
if [[ "$(cat "$FIXTURE/manifest.json")" == "$FIXTURE_BEFORE_MALFORMED" ]]; then
  common_test_pass "no malformed --only condition performed a write (fixture/manifest.json unchanged across all five)"
else
  common_test_fail "a malformed --only condition performed a write despite being refused:
--- before ---
$FIXTURE_BEFORE_MALFORMED
--- after ---
$(cat "$FIXTURE/manifest.json")"
fi

# Restore fixture2/ to a clean, fully-declared state so it carries no leftover gap into the
# Rule Q / source-store-resolution sections below, which were designed around a single-extension
# fixture and never exercise fixture2/ themselves.
write_manifest2 '[
      "already.sh",
      "another.sh"
    ]'

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# provides.hooks coverage: sync-manifest-scripts.sh's extension of the same scripts/ mechanism
# to the hooks/ category (the Claude-Code-native settings-hook file-copy array deployed to
# .claude/hooks/ -- NOT the unrelated top-level `hooks` lifecycle-hook object). Deliberately a
# wholly separate, isolated repo/EXT_DIR (mirroring the EXTSTORE_REPO pattern further below)
# rather than a third fixture sharing $FIXTURE_EXT_DIR: fixture/ and fixture2/ above are mutated
# in and out of gapped states throughout this file, so an assertion here that depends on the
# GLOBAL exit code being clean would be fragile against unrelated state earlier in this file.
# Isolation sidesteps that entirely.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
FIXTURE3_REPO="$WORKDIR/fixture3-repo"
mkdir -p "$FIXTURE3_REPO"
( cd "$FIXTURE3_REPO" && git init -q && git config user.email t@t.com && git config user.name t )
FIXTURE3_EXT_DIR="$FIXTURE3_REPO/extensions"
FIXTURE3="$FIXTURE3_EXT_DIR/fixture3"
mkdir -p "$FIXTURE3/scripts" "$FIXTURE3/hooks/deprecated"

write_manifest3() {
  # Usage: write_manifest3 <scripts_json_array_literal> <hooks_json_array_literal>
  cat > "$FIXTURE3/manifest.json" <<EOF
{
  "name": "fixture3",
  "version": "0.0.1",
  "provides": {
    "scripts": $1,
    "hooks": $2
  }
}
EOF
}

: > "$FIXTURE3/scripts/only-script.sh"
: > "$FIXTURE3/hooks/known-hook.sh"
: > "$FIXTURE3/hooks/new-hook.sh"
: > "$FIXTURE3/hooks/deprecated/old-hook.sh"
# "hooks" declared as a one-line, NON-EMPTY inline array -- the exact shape
# books/manifest.json uses in the real repo for provides.hooks, and the shape that exposed a
# gap in _sync_rewrite_provides_array's original (scripts-only) inline-array handling: only an
# EMPTY inline array (`"hooks": []`) or a multi-line array were handled: a one-line, non-empty
# array silently matched neither branch and --write was a silent no-op. This fixture pins that
# fix.
write_manifest3 '["only-script.sh"]' '["known-hook.sh"]'
( cd "$FIXTURE3_REPO" && git add extensions/fixture3 && git commit -q -m fixture3 )

run_sync3() {
  SYNC3_OUTPUT="$(REPO_ROOT="$FIXTURE3_REPO" EXT_DIR="$FIXTURE3_EXT_DIR" bash "$SYNC_SCRIPT" "$@" 2>&1)"
  SYNC3_EXIT=$?
}

# ── --check: flags the undeclared hook, exempts hooks/deprecated/*, leaves scripts/ alone ──────
run_sync3 --check
if [[ "$SYNC3_EXIT" -ne 0 ]]; then
  common_test_pass "sync-manifest-scripts.sh --check exits nonzero on an unregistered-hook fixture"
else
  common_test_fail "sync-manifest-scripts.sh --check exited 0 on an unregistered-hook fixture (output: $SYNC3_OUTPUT)"
fi
if grep -q "fixture3: hook file on disk NOT in provides.hooks: hooks/new-hook.sh" <<< "$SYNC3_OUTPUT"; then
  common_test_pass "sync-manifest-scripts.sh --check names hooks/new-hook.sh with the hook-specific noun"
else
  common_test_fail "sync-manifest-scripts.sh --check did not name hooks/new-hook.sh (output: $SYNC3_OUTPUT)"
fi
if grep -q "deprecated/old-hook.sh" <<< "$SYNC3_OUTPUT"; then
  common_test_fail "sync-manifest-scripts.sh --check incorrectly flagged hooks/deprecated/old-hook.sh"
else
  common_test_pass "sync-manifest-scripts.sh --check exempts hooks/deprecated/old-hook.sh"
fi
if grep -q "only-script.sh" <<< "$SYNC3_OUTPUT"; then
  common_test_fail "sync-manifest-scripts.sh --check incorrectly flagged the already-declared only-script.sh"
else
  common_test_pass "sync-manifest-scripts.sh --check leaves the fully-declared provides.scripts category alone while provides.hooks has a gap"
fi

# ── --write: repairs the one-line NON-EMPTY inline provides.hooks array, leaves provides.scripts
#    untouched, and produces valid JSON ──────────────────────────────────────────────────────────
run_sync3 --write
AFTER_WRITE3="$(cat "$FIXTURE3/manifest.json")"
if jq -e . <<< "$AFTER_WRITE3" > /dev/null 2>&1; then
  common_test_pass "sync-manifest-scripts.sh --write leaves valid JSON after repairing a one-line non-empty provides.hooks array"
else
  common_test_fail "sync-manifest-scripts.sh --write produced invalid JSON repairing a one-line non-empty provides.hooks array (output: $AFTER_WRITE3)"
fi
EXPECTED_AFTER3='{
  "name": "fixture3",
  "version": "0.0.1",
  "provides": {
    "scripts": ["only-script.sh"],
    "hooks": [
      "known-hook.sh",
      "new-hook.sh"
    ]
  }
}'
if [[ "$AFTER_WRITE3" == "$EXPECTED_AFTER3" ]]; then
  common_test_pass "sync-manifest-scripts.sh --write converts the one-line non-empty provides.hooks array to a sorted multi-line array holding both entries, and leaves the unrelated one-line provides.scripts array byte-identical"
else
  common_test_fail "sync-manifest-scripts.sh --write produced unexpected content:
--- expected ---
$EXPECTED_AFTER3
--- actual ---
$AFTER_WRITE3"
fi
run_sync3 --check
if [[ "$SYNC3_EXIT" -eq 0 ]]; then
  common_test_pass "sync-manifest-scripts.sh --check is clean immediately after repairing provides.hooks (idempotent repair)"
else
  common_test_fail "sync-manifest-scripts.sh --check still reports a gap after repairing provides.hooks (output: $SYNC3_OUTPUT)"
fi

# ── --only narrowing also resolves a hooks/ path, not only a scripts/ path ─────────────────────
write_manifest3 '["only-script.sh"]' '["known-hook.sh"]'
run_sync3 --write --only "extensions/fixture3/hooks/new-hook.sh"
if [[ "$SYNC3_EXIT" -eq 0 ]]; then
  common_test_pass "narrowed --write naming a hooks/ path exits 0"
else
  common_test_fail "narrowed --write naming a hooks/ path exited $SYNC3_EXIT (output: $SYNC3_OUTPUT)"
fi
if grep -q '"new-hook.sh"' "$FIXTURE3/manifest.json"; then
  common_test_pass "narrowed --write naming a hooks/ path inserts the named hook entry"
else
  common_test_fail "narrowed --write naming a hooks/ path did not insert new-hook.sh (content: $(cat "$FIXTURE3/manifest.json"))"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Rule Q (check-extension-docs.sh / check_undeclared_scripts) -- its own first fixture coverage.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
write_manifest '[
      "state-write.sh",
      "system-defect-record.sh"
    ]'
RULEQ_OUTPUT="$(cd "$FIXTURE_REPO" && REPO_ROOT="$FIXTURE_REPO" EXT_DIR="$FIXTURE_EXT_DIR" bash "$DOCS_SCRIPT" --quiet 2>&1)"
RULEQ_EXIT=$?
if grep -qF "  FAIL: script file on disk NOT in provides.scripts: scripts/sync.sh" <<< "$RULEQ_OUTPUT"; then
  common_test_pass "Rule Q (check-extension-docs.sh) emits the exact FAIL text for an unregistered script"
else
  common_test_fail "Rule Q did not emit the expected FAIL text (output: $RULEQ_OUTPUT)"
fi
if [[ "$RULEQ_EXIT" -ne 0 ]]; then
  common_test_pass "Rule Q exits nonzero on the unregistered-script fixture"
else
  common_test_fail "Rule Q exited 0 despite the unregistered-script fixture"
fi
if grep -qF "repair: bash agent-system/extensions/core/scripts/sync-manifest-scripts.sh --write" <<< "$RULEQ_OUTPUT"; then
  common_test_pass "Rule Q's repair-pointer line is present alongside its FAIL line"
else
  common_test_fail "Rule Q's repair-pointer line is missing from its output"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Source-store, no-override invocation contract: neither script refuses when invoked with a bare
# `bash <path>` from its source-store path and no REPO_ROOT/EXT_DIR override.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
REFUSAL_NEEDLE="must run from a deployed scripts/ tree"

NOOVERRIDE_SYNC_OUTPUT="$(env -u REPO_ROOT -u EXT_DIR bash "$SYNC_SCRIPT" --check 2>&1)"
NOOVERRIDE_SYNC_EXIT=$?
if [[ "$NOOVERRIDE_SYNC_EXIT" -eq 0 ]]; then
  common_test_pass "sync-manifest-scripts.sh --check exits 0 from the source store with no REPO_ROOT override"
else
  common_test_fail "sync-manifest-scripts.sh --check exited $NOOVERRIDE_SYNC_EXIT with no override (output: $NOOVERRIDE_SYNC_OUTPUT)"
fi
if ! grep -qF "$REFUSAL_NEEDLE" <<< "$NOOVERRIDE_SYNC_OUTPUT"; then
  common_test_pass "sync-manifest-scripts.sh emits no deploy-path refusal with no REPO_ROOT override"
else
  common_test_fail "sync-manifest-scripts.sh emitted the deploy-path refusal with no override (output: $NOOVERRIDE_SYNC_OUTPUT)"
fi

NOOVERRIDE_DOCS_OUTPUT="$(env -u REPO_ROOT -u EXT_DIR bash "$DOCS_SCRIPT" --quiet 2>&1)"
if ! grep -qF "$REFUSAL_NEEDLE" <<< "$NOOVERRIDE_DOCS_OUTPUT"; then
  common_test_pass "check-extension-docs.sh emits no deploy-path refusal with no REPO_ROOT override"
else
  common_test_fail "check-extension-docs.sh emitted the deploy-path refusal with no override (output: $NOOVERRIDE_DOCS_OUTPUT)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# External-source-store, no-EXT_DIR-override invocation contract: REPO_ROOT points at a synthetic
# repository that holds a resolving .claude-extensions.json and NO local agent-system/ directory
# at all. sync-manifest-scripts.sh's own EXT_DIR default must resolve through the
# .claude-extensions.json indirection (common_test_ext_root's second branch) rather than refusing
# with "<REPO_ROOT>/agent-system/extensions does not exist".
# ═══════════════════════════════════════════════════════════════════════════════════════════════
EXTSTORE_REPO="$WORKDIR/extstore-repo"
mkdir -p "$EXTSTORE_REPO"
( cd "$EXTSTORE_REPO" && git init -q && git config user.email t@t.com && git config user.name t )
cat > "$EXTSTORE_REPO/.claude-extensions.json" <<EOF
{"extensions":{"core":{"source_dir":"$REPO_ROOT/agent-system/extensions/core"}}}
EOF

EXTSTORE_SYNC_OUTPUT="$(cd "$EXTSTORE_REPO" && env -u EXT_DIR REPO_ROOT="$EXTSTORE_REPO" bash "$SYNC_SCRIPT" --check 2>&1)"
EXTSTORE_SYNC_EXIT=$?
if [[ "$EXTSTORE_SYNC_EXIT" -eq 0 ]]; then
  common_test_pass "sync-manifest-scripts.sh --check exits 0 against the external-source-store fixture with no EXT_DIR override"
else
  common_test_fail "sync-manifest-scripts.sh --check exited $EXTSTORE_SYNC_EXIT against the external-source-store fixture (output: $EXTSTORE_SYNC_OUTPUT)"
fi
if ! grep -qF "does not exist" <<< "$EXTSTORE_SYNC_OUTPUT"; then
  common_test_pass "sync-manifest-scripts.sh resolves EXT_DIR via .claude-extensions.json rather than refusing"
else
  common_test_fail "sync-manifest-scripts.sh still reported EXT_DIR missing against the external-source-store fixture (output: $EXTSTORE_SYNC_OUTPUT)"
fi

echo ""
echo "====================================="
echo "Results: $PASSED passed, $FAILED failed"
echo "====================================="

if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi
exit 0
