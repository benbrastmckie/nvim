#!/usr/bin/env bash
# sync-manifest-scripts.sh - Derive each extension's `provides.scripts` array from its own
# tracked `scripts/` tree, AND each extension's `provides.hooks` array from its own tracked
# `hooks/` tree (the Claude-Code-native settings-hook file-copy array deployed to
# `.claude/hooks/` -- NOT the unrelated top-level `hooks` lifecycle-hook object that
# check-extension-docs.sh's Rule W governs), the same way `generate-context-line-counts.sh`
# derives `line_count` from `wc -l`: a `--check`/`--write` repair pair over SOURCE-STORE
# manifests only.
#
# WHY THIS EXISTS: a new `scripts/tests/test-*.sh` requires a hand-written entry in its
# extension's `manifest.json` `provides.scripts` array, and a new `hooks/*.sh` requires a
# hand-written entry in `provides.hooks`. `run-all.sh` discovers test suites by glob and needs no
# such entry, so authors reasonably (and wrongly) expect `provides.scripts`/`provides.hooks` to
# behave like `index-entries.json`'s wholesale-directory convention. Neither does: a missing
# `provides.scripts` entry produces no authoring-time signal at all beyond `check-extension-
# docs.sh`'s Rule Q (check_undeclared_scripts) on a disk-driven lint run, and a missing
# `provides.hooks` entry had (until this script covered it) no mechanical signal whatsoever --
# the gap was only ever found by hand-diffing the deployed `.claude/hooks/` directory against the
# expected file list. This script removes the authoring burden for both arrays: one command
# derives each from disk, the same category of fix `generate-context-line-counts.sh --write`
# already is for `line_count`.
#
# CURATION: re-derived at authoring time (not assumed) across all 9 extensions with a `scripts/`
# tree -- `comm -23`/`comm -13` over `git ls-files <ext>/scripts` vs. `jq '.provides.scripts[]?'`
# returns empty in BOTH directions for every one of them (core 225/225, literature 54/54, lean
# 36/36, books 7/7, memory 4/4, typst 4/4, nix 2/2, email 1/1, nvim 1/1). `provides.scripts` is
# NOT curated today, so deriving it is safe. The same re-derivation was repeated for every
# extension with a `hooks/` tree (books, core, email, git, lean, sapience, solver): each is
# already clean (`comm -23`/`comm -13` empty both ways), so extending this script's coverage to
# `provides.hooks` is likewise safe -- it has nothing to reconcile on its first run against the
# current source store. A "declared but absent on disk" entry found in the future is still only
# REPORTED, never auto-removed, for either array -- deleting a declaration is a deploy-affecting
# judgement call this script does not make for the operator (see Risk 1 in this task's plan).
#
# WHY THE SOURCE STORE, NEVER THE DEPLOYED MANIFEST: `.claude/extensions/*/manifest.json` is a
# disposable deploy artifact regenerated from `agent-system/extensions/*/manifest.json` on every
# redeploy (see `.claude/rules/source-store-deploy-boundary.md`). A fix written only to the
# deployed copy would be silently discarded on the next redeploy. This script therefore reads
# and (in --write mode) rewrites ONLY the source `agent-system/extensions/<ext>/manifest.json`
# files.
#
# Usage:
#   bash sync-manifest-scripts.sh [--check]   (default) report only, write nothing, exit nonzero
#                                              if any gap exists in either direction, for either
#                                              provides.scripts or provides.hooks
#   bash sync-manifest-scripts.sh --write     insert each missing (on-disk, not declared) entry
#                                              into that manifest's provides.scripts array and/or
#                                              provides.hooks array
#   bash sync-manifest-scripts.sh --write --only PATH[,PATH...]
#                                              narrowed write: insert ONLY the missing entries the
#                                              given repo-root-relative script-file or hook-file
#                                              paths resolve to, leaving every other extension's
#                                              missing entry reported but NOT inserted -- the same
#                                              disposition today's unnarrowed --check already gives
#                                              it. The `git ls-files` / jq diff itself is never
#                                              narrowed: `--check` and the per-extension missing/
#                                              absent counts always report the whole corpus (both
#                                              categories), in every invocation shape, so a
#                                              narrowed `--write` can never hide real drift
#                                              elsewhere from a caller who only ever runs `--check`.
#                                              A malformed --only (empty, unparseable, a path
#                                              matching no known on-disk script/hook file) is
#                                              refused with exit 2 and NO write performed, never
#                                              silently widened to the whole corpus. --only is only
#                                              valid together with --write.
#
# MATCHING: full relative path under scripts/ (or hooks/), not basename, `deprecated/*` excluded
# -- mirrors Rule Q (check_undeclared_scripts in check-extension-docs.sh) exactly for the scripts/
# category, so a file this script calls "missing" there is precisely a file Rule Q would fail()
# on, and a file this script calls "clean" is precisely a file Rule Q would not. The hooks/
# category has no analogous Rule in check-extension-docs.sh today (that is the gap this script
# closes); it is matched the identical way for consistency and because a future `hooks/
# deprecated/*` convention should not have to re-derive this rule from scratch. An extension with
# neither a `scripts/` nor a `hooks/` directory at all is skipped entirely for that category,
# matching Rule Q's own `[[ -d "$ext_path/scripts" ]] || return 0` guard.
#
# --write MECHANICS: a SURGICAL, line-oriented rewrite of the affected `provides.scripts` or
# `provides.hooks` array block only -- never a whole-document `jq` round-trip. Two of the 21
# extension manifests (`books`, `rust`) are not `jq --indent 2` canonical elsewhere in the file
# (an unrelated compact array on a different key); round-tripping the whole document through jq
# would reformat those unrelated arrays too, defeating "only the one affected array changed" diff
# review. Each missing entry is inserted at its locally alphabetical position among the EXISTING
# entries of its own array (first existing entry that sorts after it; end of array if none) --
# existing entries are reproduced verbatim, including their original ordering (which is not
# always itself alphabetical in this codebase: some extensions interleave a script with its own
# test rather than sorting strictly), so this script never resorts or otherwise touches a
# pre-existing line. The one exception: if a missing entry is appended after what was previously
# its array's last entry, that previously-last line's trailing comma is added (it is no longer
# last) -- this is the only case where an existing line's text changes at all. The two arrays
# (`provides.scripts`, `provides.hooks`) are rewritten independently and never interfere with one
# another, even within the same manifest.

set -euo pipefail

# This script runs from either tree with no environment override required: it opts
# deploy-root-guard.sh's self-correcting path in (DEPLOY_ROOT_GUARD_SELF_CORRECT=1), so a bare
# `bash sync-manifest-scripts.sh` invoked from the agent-system source store resolves its own
# true repo root instead of being refused. An explicit REPO_ROOT (and/or EXT_DIR) override
# remains supported and still short-circuits the guard entirely -- useful for fixtures that want
# a synthetic root rather than this process's real one (the same REPO_ROOT-bypass pattern
# generate-context-line-counts.sh and check-extension-docs.sh also use).
# shellcheck disable=SC2034 # read by deploy-root-guard.sh when sourced on the next line, not by this file itself
DEPLOY_ROOT_GUARD_SELF_CORRECT=1
[[ -n "${REPO_ROOT:-}" ]] || . "$(dirname "${BASH_SOURCE[0]}")/deploy-root-guard.sh" || exit 1
REPO_ROOT="${REPO_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"

# EXT_DIR resolution: an explicit EXT_DIR override still wins outright (same
# REPO_ROOT-bypass-compatible pattern as above). Absent that, resolve through
# lib/common.sh's common_test_ext_root, which tries REPO_ROOT's own local
# agent-system/extensions first and falls open to the .claude-extensions.json
# core.source_dir indirection when REPO_ROOT has no local source store of its own -- the
# condition that left this script's no-REPO_ROOT-override path unable to find its corpus in an
# external-source-store repository. DEPLOY_ROOT_GUARD_SELF_CORRECT widening REPO_ROOT (Phase 1)
# and this EXT_DIR widening are complementary, not duplicative: the former corrects REPO_ROOT
# itself when invoked from the source-store tree; this one corrects where EXT_DIR looks once
# REPO_ROOT is already correct but holds no local source store.
if [[ -z "${EXT_DIR:-}" ]]; then
  # shellcheck source=lib/common.sh
  . "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"
  EXT_DIR="$(common_test_ext_root "$REPO_ROOT")" || EXT_DIR="$REPO_ROOT/agent-system/extensions"
fi

if [[ ! -d "$EXT_DIR" ]]; then
  echo "ERROR: $EXT_DIR does not exist" >&2
  exit 1
fi

# EXT_GIT_ROOT: the git worktree that actually tracks $EXT_DIR's files, used for every
# `git ls-files`/relative-path computation below instead of assuming $EXT_DIR lives inside
# $REPO_ROOT's own tree. The two coincide in the common case (this repository is the source-store
# owner, or a fixture nests EXT_DIR under REPO_ROOT), but NOT when EXT_DIR was resolved through
# the .claude-extensions.json indirection above into a source store that lives in a different git
# worktree than $REPO_ROOT entirely -- using $REPO_ROOT there would hand `git ls-files` an
# absolute pathspec outside its own repository, which resolves no files and misreports every
# declared entry as absent. Falls back to $REPO_ROOT (today's exact prior behavior) when $EXT_DIR
# is not itself inside a git worktree.
EXT_GIT_ROOT="$(cd "$EXT_DIR" 2>/dev/null && git rev-parse --show-toplevel 2>/dev/null)"
EXT_GIT_ROOT="${EXT_GIT_ROOT:-$REPO_ROOT}"

USAGE="Usage: $(basename "$0") [--check|--write] [--only PATH[,PATH...]]"

MODE="check"
ONLY_RAW=""
HAVE_ONLY=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --write)
      MODE="write"
      shift
      ;;
    --check)
      MODE="check"
      shift
      ;;
    --only)
      HAVE_ONLY=1
      shift
      if [[ $# -eq 0 ]]; then
        echo "$USAGE" >&2
        echo "  --only requires a comma-separated PATH[,PATH...] value" >&2
        exit 2
      fi
      ONLY_RAW="$1"
      shift
      ;;
    *)
      echo "$USAGE" >&2
      exit 2
      ;;
  esac
done

if [[ "$HAVE_ONLY" -eq 1 && "$MODE" != "write" ]]; then
  echo "$USAGE" >&2
  echo "  --only is only valid together with --write (never with --check, including the" >&2
  echo "  default check mode)" >&2
  exit 2
fi

# CATEGORIES: the manifest key is identical to the tracked subdirectory name for both categories
# this script covers ("scripts" <-> scripts/, "hooks" <-> hooks/), so one string serves as both.
# NOUNS maps each category to the singular noun used in its own diagnostic messages, keyed by
# position (index 0 -> "scripts", index 1 -> "hooks").
CATEGORIES=(scripts hooks)
NOUNS=(script hook)

# NARROW_SET: the set of resolved absolute script-file/hook-file paths a narrowed --write may
# insert. Resolved against EXT_GIT_ROOT (which defaults to REPO_ROOT and only diverges from it in
# the external-source-store case described above), matching the base every other path computation
# in this script already uses. Spans BOTH categories: a --only path may name either a scripts/
# file or a hooks/ file.
declare -A NARROW_SET=()
if [[ "$HAVE_ONLY" -eq 1 ]]; then
  if [[ -z "$ONLY_RAW" ]]; then
    echo "$USAGE" >&2
    echo "  --only was given an empty value" >&2
    exit 2
  fi

  # Build the set of every known on-disk, git-tracked script/hook path (excluding deprecated/*)
  # across all extensions and both categories, so each --only path can be validated against it
  # before any write.
  declare -A KNOWN_ENTRY_PATHS=()
  for _ext_path in "$EXT_DIR"/*/; do
    _ext_path_norm="${_ext_path%/}"
    _ext_rel="${_ext_path_norm#"$EXT_GIT_ROOT"/}"
    for _cat in "${CATEGORIES[@]}"; do
      [[ -d "$_ext_path_norm/$_cat" ]] || continue
      while IFS= read -r _entry_file; do
        [[ -f "$EXT_GIT_ROOT/$_entry_file" ]] || continue
        _rel_path="${_entry_file#"$_ext_rel"/"$_cat"/}"
        case "$_rel_path" in
          deprecated/*) continue ;;
        esac
        KNOWN_ENTRY_PATHS["$EXT_GIT_ROOT/$_entry_file"]=1
      done < <(git -C "$EXT_GIT_ROOT" ls-files "$_ext_path_norm/$_cat")
    done
  done

  IFS=',' read -r -a _only_tokens <<< "$ONLY_RAW"
  if [[ ${#_only_tokens[@]} -eq 0 ]]; then
    echo "$USAGE" >&2
    echo "  --only value '$ONLY_RAW' contains no parseable path" >&2
    exit 2
  fi
  for _tok in "${_only_tokens[@]}"; do
    if [[ -z "$_tok" ]]; then
      echo "$USAGE" >&2
      echo "  --only value '$ONLY_RAW' contains an empty path" >&2
      exit 2
    fi
    _abs="$EXT_GIT_ROOT/$_tok"
    if [[ -z "${KNOWN_ENTRY_PATHS[$_abs]:-}" ]]; then
      echo "$USAGE" >&2
      echo "  --only path '$_tok' does not resolve to any known on-disk script/hook file in any extension" >&2
      exit 2
    fi
    NARROW_SET["$_abs"]=1
  done
fi

info() { echo "  $*"; }
fail() { echo "  FAIL: $*"; }

TOTAL_MISSING=0
TOTAL_ABSENT=0
TOTAL_WRITTEN=0

# _sync_rewrite_provides_array <manifest_path> <missing_entries_file> <key>
#
# Surgical rewrite of exactly one manifest's `provides.<key>` array (key is "scripts" or
# "hooks"): inserts every line from <missing_entries_file> (one bare path per line, no quotes)
# into the array at its locally alphabetical position, leaving every other line of the file
# byte-identical.
_sync_rewrite_provides_array() {
  local manifest="$1"
  local missing_file="$2"
  local key="$3"
  local tmp_out
  tmp_out="$(mktemp)"
  awk -v missing_file="$missing_file" -v key="$key" '
    BEGIN {
      keypat = "\"" key "\"[ \t]*:"
      nmiss = 0
      while ((getline line < missing_file) > 0) {
        if (line != "") { nmiss++; miss[nmiss] = line }
      }
      close(missing_file)
      # insertion-sort the missing entries ascending
      for (i = 2; i <= nmiss; i++) {
        keyval = miss[i]; j = i - 1
        while (j >= 1 && miss[j] > keyval) { miss[j+1] = miss[j]; j-- }
        miss[j+1] = keyval
      }
      found_key = 0
      in_scripts = 0
      nbody = 0
    }
    {
      if (!found_key && $0 ~ keypat) {
        found_key = 1
        if ($0 ~ /\[[ \t]*\]/) {
          # Inline empty array on one line, e.g. "scripts": [],  -- rewrite as a multi-line
          # array holding exactly the missing entries (sorted), nothing else existed before.
          indent = $0
          sub(/[^ \t].*$/, "", indent)
          bodyindent = indent "  "
          pre = $0; sub(/\[.*$/, "[", pre)
          post_suffix = $0; sub(/^.*\]/, "", post_suffix)
          post = indent "]" post_suffix
          print pre
          for (i = 1; i <= nmiss; i++) {
            sep = (i < nmiss) ? "," : ""
            print bodyindent "\"" miss[i] "\"" sep
          }
          print post
          next
        } else if ($0 ~ /\[[ \t]*$/) {
          print $0
          in_scripts = 1
          next
        } else if ($0 ~ /\[.*\]/) {
          # Inline NON-EMPTY array on one line, e.g. "hooks": ["a.sh"], -- discovered via
          # books/manifest.json, which declares provides.hooks exactly this way. Not merely a
          # hooks-specific shape: nothing in the matching logic above restricts it to the
          # "hooks" key, so the same branch also covers a future one-line non-empty
          # provides.scripts array. Extract the existing entries (plain path strings, no
          # embedded commas/brackets/quotes -- the only content this array ever holds), merge
          # the missing entries in at their locally alphabetical position (identical ordering
          # rule to the multi-line closing-bracket branch below), and re-emit as a multi-line
          # array. This is the only point where an existing entry line representation changes at
          # all for this branch -- unavoidable, since a one-line array has no per-entry lines to
          # begin with.
          indent = $0
          sub(/[^ \t].*$/, "", indent)
          bodyindent = indent "  "
          pre = $0; sub(/\[.*$/, "[", pre)
          post_suffix = $0; sub(/^.*\]/, "", post_suffix)
          post = indent "]" post_suffix
          inner = $0
          sub(/^[^\[]*\[/, "", inner)
          sub(/\][^\]]*$/, "", inner)
          nexisting = 0
          nparts = split(inner, parts, ",")
          for (i = 1; i <= nparts; i++) {
            v = parts[i]
            gsub(/^[ \t]*"/, "", v)
            gsub(/"[ \t]*$/, "", v)
            if (v == "") continue
            nexisting++
            existing_val[nexisting] = v
          }
          nfinal = 0
          mi = 1
          for (i = 1; i <= nexisting; i++) {
            while (mi <= nmiss && miss[mi] <= existing_val[i]) {
              nfinal++; final_val[nfinal] = miss[mi]; mi++
            }
            nfinal++; final_val[nfinal] = existing_val[i]
          }
          while (mi <= nmiss) {
            nfinal++; final_val[nfinal] = miss[mi]; mi++
          }
          print pre
          for (i = 1; i <= nfinal; i++) {
            sep = (i < nfinal) ? "," : ""
            print bodyindent "\"" final_val[i] "\"" sep
          }
          print post
          next
        }
      }
      if (in_scripts) {
        if ($0 ~ /^[ \t]*\][ \t]*,?[ \t]*$/) {
          # Closing-bracket line: flush the merged body. Existing entries are reproduced
          # verbatim and in their ORIGINAL order (never resorted); each missing entry is
          # inserted immediately before the first existing entry that sorts after it (always
          # followed by something, so it always gets a trailing comma). Any missing entries
          # that sort after every existing entry are appended at the very end, after the loop --
          # the ONLY case that touches an existing line text at all: the previously-last
          # existing entry gains a trailing comma, since it is no longer last.
          if (nbody == 0) {
            body_indent = $0
            sub(/[^ \t].*$/, "", body_indent)
            body_indent = body_indent "  "
          }
          mi = 1
          for (i = 1; i <= nbody; i++) {
            while (mi <= nmiss && miss[mi] <= body_val[i]) {
              print body_indent "\"" miss[mi] "\","
              mi++
            }
            if (i == nbody && mi <= nmiss) {
              line = body_line[i]
              if (line !~ /,[ \t]*$/) {
                sub(/[ \t]*$/, "", line)
                line = line ","
              }
              print line
            } else {
              print body_line[i]
            }
          }
          while (mi <= nmiss) {
            sep = (mi < nmiss) ? "," : ""
            print body_indent "\"" miss[mi] "\"" sep
            mi++
          }
          print $0
          in_scripts = 0
          next
        } else {
          line = $0
          if (nbody == 0) {
            body_indent = $0
            sub(/[^ \t].*$/, "", body_indent)
          }
          val = $0
          sub(/^[ \t]*"/, "", val)
          sub(/".*$/, "", val)
          nbody++
          body_val[nbody] = val
          body_line[nbody] = line
          next
        }
      }
      print $0
    }
  ' "$manifest" > "$tmp_out"
  mv "$tmp_out" "$manifest"
}

for ext_path in "$EXT_DIR"/*/; do
  ext_path_norm="${ext_path%/}"
  ext_name="$(basename "$ext_path_norm")"
  manifest="$ext_path_norm/manifest.json"
  [[ -f "$manifest" ]] || continue

  ext_rel="${ext_path_norm#"$EXT_GIT_ROOT"/}"

  cat_idx=0
  for key in "${CATEGORIES[@]}"; do
    noun="${NOUNS[$cat_idx]}"
    cat_idx=$((cat_idx + 1))

    [[ -d "$ext_path_norm/$key" ]] || continue

    disk_list="$(mktemp)"
    declared_list="$(mktemp)"
    missing_list="$(mktemp)"
    absent_list="$(mktemp)"

    while IFS= read -r entry_file; do
      [[ -f "$EXT_GIT_ROOT/$entry_file" ]] || continue
      rel_path="${entry_file#"$ext_rel"/"$key"/}"
      case "$rel_path" in
        deprecated/*) continue ;;
      esac
      printf '%s\n' "$rel_path"
    done < <(git -C "$EXT_GIT_ROOT" ls-files "$ext_path_norm/$key" | sort) > "$disk_list"

    jq -r --arg k "$key" '.provides[$k][]?' "$manifest" | sort > "$declared_list"

    comm -23 "$disk_list" "$declared_list" > "$missing_list"
    comm -13 "$disk_list" "$declared_list" > "$absent_list"

    ext_missing=$(grep -c . "$missing_list" || true)
    ext_absent=$(grep -c . "$absent_list" || true)

    if [[ "$ext_missing" -gt 0 ]]; then
      TOTAL_MISSING=$((TOTAL_MISSING + ext_missing))
      while IFS= read -r m; do
        fail "$ext_name: $noun file on disk NOT in provides.$key: $key/$m"
      done < "$missing_list"
    fi
    if [[ "$ext_absent" -gt 0 ]]; then
      TOTAL_ABSENT=$((TOTAL_ABSENT + ext_absent))
      while IFS= read -r a; do
        info "$ext_name: provides.$key declares '$key/$a' but no such file is tracked on disk (reported only -- never auto-removed; may be a deliberate curation entry)"
      done < "$absent_list"
    fi

    # Narrowing filters WHICH missing entries are inserted, never the missing/absent diff itself
    # (ext_missing/ext_absent above stay whole-corpus so --check and the per-extension summary
    # line keep telling the truth). An extension/category with no --only-named missing entry is
    # skipped entirely -- its manifest is never passed to _sync_rewrite_provides_array for that
    # key, so that array is never rewritten.
    insert_list="$missing_list"
    ext_insert="$ext_missing"
    if [[ "$HAVE_ONLY" -eq 1 ]]; then
      insert_list="$(mktemp)"
      ext_insert=0
      if [[ "$ext_missing" -gt 0 ]]; then
        while IFS= read -r m; do
          if [[ -n "${NARROW_SET["$EXT_GIT_ROOT/$ext_rel/$key/$m"]:-}" ]]; then
            printf '%s\n' "$m" >> "$insert_list"
            ext_insert=$((ext_insert + 1))
          fi
        done < "$missing_list"
      fi
    fi

    if [[ "$MODE" == "write" && "$ext_insert" -gt 0 ]]; then
      _sync_rewrite_provides_array "$manifest" "$insert_list" "$key"
      TOTAL_WRITTEN=$((TOTAL_WRITTEN + ext_insert))
      echo "$ext_name: wrote $ext_insert missing entry/entries into provides.$key"
    fi
    if [[ "$HAVE_ONLY" -eq 1 ]]; then
      rm -f "$insert_list"
    fi

    disk_count=$(wc -l < "$disk_list" | tr -d ' ')
    declared_count=$(wc -l < "$declared_list" | tr -d ' ')
    echo "$ext_name ($key): $disk_count on disk, $declared_count declared, $ext_missing missing, $ext_absent absent"

    rm -f "$disk_list" "$declared_list" "$missing_list" "$absent_list"
  done
done

echo ""
echo "=== Summary ($MODE mode) ==="
echo "Missing (on disk, not declared): $TOTAL_MISSING"
echo "Absent (declared, not on disk): $TOTAL_ABSENT"
if [[ "$MODE" == "write" ]]; then
  echo "Written: $TOTAL_WRITTEN"
fi

if [[ "$MODE" == "check" ]]; then
  if [[ $((TOTAL_MISSING + TOTAL_ABSENT)) -gt 0 ]]; then
    echo ""
    echo "CHECK FAILED: provides.scripts/provides.hooks gap(s) found (run with --write to add missing entries; absent entries are reported only, never auto-removed)"
    exit 1
  else
    echo ""
    echo "CHECK PASSED: provides.scripts and provides.hooks match their scripts/ and hooks/ trees exactly for every extension"
    exit 0
  fi
else
  exit 0
fi
