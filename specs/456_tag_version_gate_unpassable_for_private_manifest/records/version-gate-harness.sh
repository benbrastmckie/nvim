#!/usr/bin/env bash
# version-gate-harness.sh
#
# Rerunnable harness exercising agent-system/extensions/core/skills/skill-tag/SKILL.md's
# Step 3.5 (version-consistency gate) and Step 3.6 (changelog extraction) bash, copied
# verbatim from the source store, against synthetic fixtures created fresh under
# `mktemp -d` on every run. No committed fixture tree. Never invokes /tag (user-only).
#
# One declared adaptation from "verbatim": SKILL.md derives `repo_root` via
# `git rev-parse --show-toplevel` because the real skill always runs inside a git
# checkout. This harness's fixtures are plain directories, not git repos, so `repo_root`
# is passed into run_version_gate() as a parameter instead. No other line of the copied
# extractor/gate logic is altered by this adaptation.
#
# Usage: version-gate-harness.sh [NEW_VERSION_BARE]
#   NEW_VERSION_BARE defaults to 9.9.9 -- a literal used only inside this harness, never a
#   hardcoded real tag from any repository.
#
# ---------------------------------------------------------------------------------------
# PRE-CHANGE BASELINE (recorded at Phase 1, before any SKILL.md edit, starting commit
# 1a9f91653edf7e4165b92d507fab2ceff546b139):
#
#   (a) package.json {"version":"0.1.0","private":true}      -> declares 0.1.0, FAILS gate (DEFECT)
#   (b) published package.json, version mismatch               -> declares, FAILS gate (correct, must stay)
#   (c) Cargo.toml version=0.1.0, publish=false                -> declares 0.1.0, FAILS gate (DEFECT)
#   (d) Cargo.toml version=0.1.0, publish=["my-registry"]      -> declares 0.1.0, FAILS gate on mismatch (correct, must stay)
#   (e) pyproject.toml dynamic = ["version"], no version= key  -> empty, informational path (correct, must stay)
#   (f) Cargo.toml version.workspace = true                    -> empty, informational path (correct, must stay)
#   (g) no manifest at all                                      -> empty, informational path (correct, must stay)
#
#   Changelog pair (Step 3.6, CURRENT awk program -- captured here as the byte-equality
#   reference Phase 4's new grep+sed extraction must reproduce):
#   (chg-mid)  two-entry CHANGELOG (target heading followed by another heading)
#              -> "Entry one.\nEntry two."
#   (chg-last) single-entry CHANGELOG (target heading is last, no trailing heading)
#              -> "Last entry one.\nLast entry two."
#
# Phase 2 flips (a) and (c) to: excluded, disclosed, gate passes with no override.
# Phase 3 adds cases (h)/(i)/(j) for the .tagversionignore opt-out.
# Phase 4 adds the new $0-free extraction and diffs it against the captured reference above.
# ---------------------------------------------------------------------------------------

set -u

NEW_VERSION_BARE="${1:-9.9.9}"

PASS=0
FAIL=0
FAILED_CASES=""

note_result() {
  local case_name="$1" ok="$2" detail="$3"
  if [ "$ok" = true ]; then
    PASS=$((PASS + 1))
    echo "[PASS] $case_name: $detail"
  else
    FAIL=$((FAIL + 1))
    FAILED_CASES="${FAILED_CASES}${case_name}; "
    echo "[FAIL] $case_name: $detail"
  fi
}

# ---------------------------------------------------------------------------------------
# Step 3.5 logic, copied verbatim from skill-tag/SKILL.md (repo_root is a parameter here;
# see the declared adaptation above).
# ---------------------------------------------------------------------------------------
run_version_gate() {
  local repo_root="$1"
  local new_version_bare="$2"
  local skip_version_check="$3"

  (
  local new_version="v${new_version_bare}"

  manifest_files=$(find "$repo_root" -maxdepth 3 \
    -not -path '*/node_modules/*' \
    -not -path '*/.git/*' \
    -not -path '*/dist/*' \
    -not -path '*/build/*' \
    -not -path '*/target/*' \
    -not -path '*/__pycache__/*' \
    -not -path '*/.venv/*' \
    -not -path '*/venv/*' \
    \( -name pyproject.toml -o -name setup.cfg -o -name setup.py -o -name package.json -o -name Cargo.toml \) \
    2>/dev/null | sort)

  extract_declared_version() {
    local file="$1"
    local base
    base=$(basename "$file")
    case "$base" in
      pyproject.toml)
        sed -n '/^\[project\]/,/^\[/p' "$file" \
          | grep -m1 '^version[[:space:]]*=' \
          | sed -E 's/^version[[:space:]]*=[[:space:]]*"([^"]*)".*/\1/'
        ;;
      setup.cfg)
        sed -n '/^\[metadata\]/,/^\[/p' "$file" \
          | grep -m1 '^version[[:space:]]*=' \
          | sed -E 's/^version[[:space:]]*=[[:space:]]*([^ ]*).*/\1/'
        ;;
      setup.py)
        grep -m1 -E "version[[:space:]]*=[[:space:]]*['\"]" "$file" \
          | sed -E "s/.*version[[:space:]]*=[[:space:]]*['\"]([^'\"]*)['\"].*/\1/"
        ;;
      package.json)
        jq -r '.version // empty' "$file"
        ;;
      Cargo.toml)
        sed -n '/^\[package\]/,/^\[/p' "$file" \
          | grep -m1 '^version[[:space:]]*=' \
          | sed -E 's/^version[[:space:]]*=[[:space:]]*"([^"]*)".*/\1/'
        ;;
    esac
  }

  declared_pairs=""
  while IFS= read -r manifest; do
    [ -z "$manifest" ] && continue
    declared_version=$(extract_declared_version "$manifest")
    if [ -n "$declared_version" ]; then
      declared_pairs="${declared_pairs}${manifest}:${declared_version}"$'\n'
    fi
  done <<< "$manifest_files"
  declared_pairs="${declared_pairs%$'\n'}"

  if [ -z "$declared_pairs" ]; then
    echo "No declared package version found (checked pyproject.toml, setup.cfg, setup.py,"
    echo "package.json, Cargo.toml near repo root). Skipping version-consistency check."
  else
    mismatch_found=false
    while IFS=: read -r manifest declared_version; do
      [ -z "$manifest" ] && continue
      declared_bare="${declared_version#v}"
      if [ "$declared_bare" != "$new_version_bare" ]; then
        mismatch_found=true
      fi
    done <<< "$declared_pairs"

    if [ "$mismatch_found" = true ]; then
      echo "Error: Declared package version does not match computed tag ($new_version)."
      echo ""
      echo "Declared in:"
      while IFS=: read -r manifest declared_version; do
        [ -z "$manifest" ] && continue
        echo "  $manifest (version = \"$declared_version\")"
      done <<< "$declared_pairs"
      echo ""
      if [ "$skip_version_check" = true ]; then
        echo "WARNING: --skip-version-check is set. Proceeding despite the mismatch above."
        echo "Computed tag: $new_version. The declared version(s) listed above diverge from it."
      else
        echo "Resolution: Update the mismatched manifest(s) to $new_version_bare, commit, then re-run /tag."
        echo "Or pass --skip-version-check to proceed anyway (not recommended)."
        exit 1
      fi
    else
      echo "Version consistency: OK -- declared version(s) match computed tag ($new_version)."
      while IFS=: read -r manifest declared_version; do
        [ -z "$manifest" ] && continue
        echo "  $manifest (version = \"$declared_version\")"
      done <<< "$declared_pairs"
    fi
  fi
  )
}

# ---------------------------------------------------------------------------------------
# Step 3.6 logic, copied verbatim from skill-tag/SKILL.md's CURRENT (bare-$0) awk program.
# Kept here only as the pre-change reference generator; Phase 4 adds the replacement.
# ---------------------------------------------------------------------------------------
run_changelog_extraction_awk() {
  local changelog_file="$1"
  local ver="$2"
  awk -v ver="$ver" '
    $0 ~ "^## \\[" ver "\\]" { found=1; next }
    found && /^## / { exit }
    found { print }
  ' "$changelog_file"
}

# ---------------------------------------------------------------------------------------
# Manifest-case runner: covers (a)-(g).
# ---------------------------------------------------------------------------------------
run_manifest_case() {
  local case_id="$1" manifest_name="$2" manifest_content="$3" expect_exit="$4" expect_substr="$5" forbid_substr="$6"
  local tmp
  tmp=$(mktemp -d)
  if [ -n "$manifest_name" ]; then
    printf '%s' "$manifest_content" > "$tmp/$manifest_name"
  fi
  local output
  output=$(run_version_gate "$tmp" "$NEW_VERSION_BARE" "false")
  local ec=$?
  rm -rf "$tmp"

  local ok=true
  local detail=""
  if [ "$ec" != "$expect_exit" ]; then
    ok=false
    detail="expected exit $expect_exit, got $ec"
  fi
  if [ -n "$expect_substr" ] && ! printf '%s' "$output" | grep -qF "$expect_substr"; then
    ok=false
    detail="${detail}; missing expected substring '$expect_substr'"
  fi
  if [ -n "$forbid_substr" ] && printf '%s' "$output" | grep -qF "$forbid_substr"; then
    ok=false
    detail="${detail}; found forbidden substring '$forbid_substr'"
  fi
  note_result "$case_id" "$ok" "${detail:-exit=$ec as expected${expect_substr:+, saw '$expect_substr'}}"
}

# ---------------------------------------------------------------------------------------
# Changelog-case runner: covers (chg-mid)/(chg-last) against the CURRENT awk program.
# ---------------------------------------------------------------------------------------
run_changelog_awk_case() {
  local case_id="$1" content="$2" expected="$3"
  local tmp
  tmp=$(mktemp -d)
  printf '%s' "$content" > "$tmp/CHANGELOG.md"
  local output
  output=$(run_changelog_extraction_awk "$tmp/CHANGELOG.md" "$NEW_VERSION_BARE")
  rm -rf "$tmp"
  if [ "$output" = "$expected" ]; then
    note_result "$case_id" true "awk extraction matches recorded baseline"
  else
    note_result "$case_id" false "awk extraction differs from recorded baseline (got: $(printf '%s' "$output" | head -c 200))"
  fi
}

echo "=== version-gate-harness.sh (NEW_VERSION_BARE=$NEW_VERSION_BARE) ==="
echo ""

# --- Case (a): package.json private:true, version mismatch -> DEFECT: currently FAILS ---
run_manifest_case "a" "package.json" \
  '{"name":"pkg-a","version":"0.1.0","private":true}' \
  1 "Error: Declared package version does not match computed tag" ""

# --- Case (b): ordinary published package.json, version mismatch -> correct: FAILS ---
run_manifest_case "b" "package.json" \
  '{"name":"pkg-b","version":"1.2.3"}' \
  1 "Error: Declared package version does not match computed tag" ""

# --- Case (c): Cargo.toml publish=false, version mismatch -> DEFECT: currently FAILS ---
run_manifest_case "c" "Cargo.toml" \
  '[package]
name = "pkg-c"
version = "0.1.0"
publish = false
' \
  1 "Error: Declared package version does not match computed tag" ""

# --- Case (d): Cargo.toml publish=["my-registry"], version mismatch -> correct: FAILS ---
run_manifest_case "d" "Cargo.toml" \
  '[package]
name = "pkg-d"
version = "0.1.0"
publish = ["my-registry"]
' \
  1 "Error: Declared package version does not match computed tag" ""

# --- Case (e): pyproject.toml dynamic = ["version"], no version= key -> correct: informational ---
run_manifest_case "e" "pyproject.toml" \
  '[project]
name = "pkg-e"
dynamic = ["version"]
' \
  0 "No declared package version found" ""

# --- Case (f): Cargo.toml version.workspace = true -> correct: informational ---
run_manifest_case "f" "Cargo.toml" \
  '[package]
name = "pkg-f"
version.workspace = true
' \
  0 "No declared package version found" ""

# --- Case (g): no manifest at all -> correct: informational ---
run_manifest_case "g" "" "" 0 "No declared package version found" ""

echo ""

# --- Changelog case (chg-mid): target heading followed by another heading ---
CHANGELOG_MID="# Changelog

## [$NEW_VERSION_BARE]
Entry one.
Entry two.

## [9.9.8]
Older entry."
run_changelog_awk_case "chg-mid" "$CHANGELOG_MID" "Entry one.
Entry two."

# --- Changelog case (chg-last): target heading is last, no trailing heading ---
CHANGELOG_LAST="# Changelog

## [$NEW_VERSION_BARE]
Last entry one.
Last entry two."
run_changelog_awk_case "chg-last" "$CHANGELOG_LAST" "Last entry one.
Last entry two."

echo ""
echo "=== Summary: $PASS passed, $FAIL failed ==="
if [ "$FAIL" -gt 0 ]; then
  echo "Failed cases: $FAILED_CASES"
  exit 1
fi
exit 0
