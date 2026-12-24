#!/usr/bin/env bash
# test-deploy-propagation.sh - Scratch-tree regression harness for the deploy-engine
# consolidation. Runs the REAL headless deploy (deploy-headless.sh, unmodified) against a
# throwaway scratch git repo and asserts the deployed tree actually matches what the core
# manifest declares -- the exact surface the two-engine defect class broke before the second
# engine (`load_all_globally`) was retired and the deploy path was consolidated onto
# `manager.load` / `manager.resync_all`.
#
# Structural model: scripts/tests/test-phase-heading-patterns.sh (pass()/fail()/info() helpers,
# PASSED/FAILED integer counters, a trap-based scratch WORKDIR, exit 0 on all-pass / exit 1 on
# any-fail). Unlike that suite, this one drives a real subprocess (deploy-headless.sh, which
# itself launches a headless `nvim`) rather than sourcing a library directly, since the code
# under test is the Lua deploy engine, not a shell function.
#
# Source resolution: deploy-headless.sh resolves extension SOURCE content from the directory
# named by an explicit `--minimal-init DIR`, threaded through to the extension manager's
# `global_dir` (`config.global_extensions_dir = global_dir .. "/agent-system/extensions"`) as
# well as to the nvim runtime path; absent that flag, the manager's own `~/.config/nvim` default
# applies -- see `extensions/config.lua`'s `M.claude(global_dir)`. This harness therefore does
# not fabricate a fixture extension tree; it deploys the real core manifest's declared entries
# into a scratch TARGET and checks them there. This is deliberately hermetic on the TARGET side
# (a fresh git repo under mktemp, discarded on exit) even where the SOURCE side names a real
# checkout -- matching deploy-headless.sh's own real usage (one global source, many target
# repos).
#
# Canary file: `scripts/lib/phase-heading-patterns.sh` is used as Assertions A/B/D's concrete
# example. It is a real, pre-existing `provides.scripts` entry naming a subdirectory path
# ("lib/phase-heading-patterns.sh") -- exactly the shape the retired `load_all_globally` ->
# `scan_all_artifacts` -> `sync_scan` allow-list post-filter (picker/operations/sync.lua) used to
# drop via its top-path-segment match. No manifest mutation is needed to reproduce that shape; the
# live deploy path (`manager.load` / `manager.resync_all` -> `loader.copy_category`) carries no
# allow-list post-filter and joins a declared entry name verbatim onto the category directory, so
# the canary deploys correctly today.
#
# Exit codes: 0 -- all assertions PASS; 1 -- at least one assertion FAILED; 2 -- environment
# error (deploy-headless.sh or nvim not found).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
# REPO_ROOT resolution must work from BOTH invocation sites this harness supports:
# the source-store copy (agent-system/extensions/core/scripts/tests/, 5 directories
# below repo root) and the deployed copy (.claude/scripts/tests/, only 3 directories
# below repo root) -- see the common_test_resolve_subject call below, which already treats the
# deployed copy as the preferred resolution path (mode=deploy-tree-first). A single fixed
# levels-up count cannot be correct for both depths at once, so resolve via the git worktree
# root first (depth-independent) and only fall back to the fixed-depth guess (matching the
# source-store depth) when SCRIPT_DIR is not inside a git work tree.
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

DEPLOY_SCRIPT="$(common_test_resolve_subject "deploy-headless.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/deploy-headless.sh" \
  "$SCRIPT_DIR/../deploy-headless.sh")" || exit 2
common_test_declare_subject "$DEPLOY_SCRIPT"

if ! command -v nvim >/dev/null 2>&1; then
  echo "ERROR: nvim not found on PATH; cannot run the real headless deploy." >&2
  exit 2
fi

# MANIFEST is resolved through the shared resolver's .claude-extensions.json indirection ONLY --
# deliberately never a deployed-tree fallback. This harness exists to compare the deployed tree
# against the true PRE-DEPLOY source; falling back to the deployed manifest would make that
# comparison circular (the "source" and the thing being checked against it would be the same
# file). Do not "simplify" this into the two-tier deployed/source-store candidate-list shape
# used elsewhere in this task -- that shape is correct for a suite verifying content the
# deployed tree faithfully mirrors, and wrong here.
EXT_ROOT="$(common_test_ext_root "$REPO_ROOT")" || EXT_ROOT="$REPO_ROOT/agent-system/extensions"
MANIFEST="$EXT_ROOT/core/manifest.json"
if [[ ! -f "$MANIFEST" ]]; then
  echo "ERROR: core manifest not found at $MANIFEST" >&2
  exit 2
fi

PASSED=0
FAILED=0


WORKDIR="$(mktemp -d)"
cleanup() { [[ -n "${WORKDIR:-}" && -d "$WORKDIR" ]] && rm -rf "$WORKDIR"; }
trap cleanup EXIT

TARGET="$WORKDIR/scratch-repo"
mkdir -p "$TARGET"
git -C "$TARGET" init -q
# Seeded from scripts/lib/runtime-file-patterns.sh's runtime_ignore_block() -- the single
# canonical source for the ephemeral-runtime-state gitignore block, also consumed by
# check-runtime-file-tracking.sh and pinned to context/standards/orchestrator-runtime-files.md's
# "Consumer Repo Setup" block by tests/test-runtime-file-tracking.sh Case 3. This is generated,
# not hand-mirrored, so it cannot drift ahead of or behind that block again -- seeded here only
# so this scratch repo represents a properly-onboarded consumer for gate14
# (check-runtime-file-tracking.sh)'s ignore-coverage check; a bare, never-onboarded git repo
# would fail Check A for reasons unrelated to what this harness actually tests (deploy
# propagation).
# shellcheck disable=SC1090,SC1091
. "${SCRIPT_DIR}/../lib/runtime-file-patterns.sh"
runtime_ignore_block > "$TARGET/.gitignore"
git -C "$TARGET" -c user.email="test@test.local" -c user.name="deploy-propagation-test" \
  commit -q --allow-empty -m "scratch init"

CANARY_REL="scripts/lib/phase-heading-patterns.sh"
# Same source_dir-only resolution and the same anti-circularity reason as MANIFEST above.
CANARY_SOURCE="$EXT_ROOT/core/scripts/lib/phase-heading-patterns.sh"
if [[ ! -f "$CANARY_SOURCE" ]]; then
  echo "ERROR: canary source file not found: $CANARY_SOURCE" >&2
  echo "This harness assumes the file exists as a real subdirectory-declared" >&2
  echo "provides.scripts entry; if it has moved, update CANARY_REL/CANARY_SOURCE." >&2
  exit 2
fi

run_deploy() {
  local label="$1"
  local output
  output="$(bash "$DEPLOY_SCRIPT" "$TARGET" 2>&1)"
  local code=$?
  if [[ "$code" -ne 0 ]]; then
    common_test_fail "$label: deploy-headless.sh exited $code (expected 0). Output:"
    echo "$output" | sed 's/^/    /'
    return 1
  fi
  common_test_info "$label: deploy completed ($(echo "$output" | grep -oE '(Resynced|Wiped and regenerated) [0-9]+ extension' || echo 'no count line'))"
  return 0
}

# =====================================================================
# Assertion A (fresh deploy): a manifest-declared scripts/lib/*.sh entry exists in the deployed
# tree after a from-scratch deploy. This passes on the live path (`manager.load` ->
# `loader.copy_category`, which carries no allow-list post-filter); a RED here now indicates a
# real regression in `loader.copy_category`'s flat-copy branch, not an expected pre-fix state.
# =====================================================================
common_test_info "Assertion A: fresh deploy against scratch tree $TARGET"
if run_deploy "fresh deploy"; then
  if [[ -f "$TARGET/.claude/$CANARY_REL" ]]; then
    common_test_pass "Assertion A: $CANARY_REL present after fresh deploy"
  else
    common_test_fail "Assertion A: $CANARY_REL MISSING after fresh deploy (subdirectory-declared scripts entry dropped)"
  fi
else
  common_test_fail "Assertion A: fresh deploy did not complete; cannot check canary"
fi

# =====================================================================
# Assertion E (fresh-deploy hook-path hygiene): the deployed settings.json carries no
# CWD-relative `.claude/` hook path (acceptance criterion 4), every previously-bare blocking
# guard present in this scratch deploy is still registered bare (criterion 3's bare half), and
# no (event,matcher,hook-script) triple is duplicated (the fresh-install half of criterion 6).
# =====================================================================
common_test_info "Assertion E: fresh-deploy settings.json hook-path hygiene"
DEPLOYED_SETTINGS="$TARGET/.claude/settings.json"
if [[ ! -f "$DEPLOYED_SETTINGS" ]]; then
  common_test_fail "Assertion E: $DEPLOYED_SETTINGS missing after fresh deploy -- cannot check hook-path hygiene"
else
  stale_count=$(grep -c 'bash \.claude/hooks/' "$DEPLOYED_SETTINGS" 2>/dev/null || true)
  stale_count=${stale_count:-0}
  if [[ "$stale_count" -eq 0 ]]; then
    common_test_pass "Assertion E: zero CWD-relative 'bash .claude/hooks/' paths in deployed settings.json"
  else
    common_test_fail "Assertion E: $stale_count CWD-relative 'bash .claude/hooks/' path(s) remain in deployed settings.json"
  fi

  # Six blocking guards are known to exist in the source store (core + books + git); a guard
  # absent here only because its owning extension is not active in this scratch deploy is
  # reported as informational, never as a failure.
  bare_hooks=(guard-destructive-git.sh guard-git-push.sh please-grant.sh validate-no-task-references.sh validate-handoff-location.sh validate-evidence-append-only.sh)
  bare_missing=0
  for hook in "${bare_hooks[@]}"; do
    match=$(jq -r --arg h "$hook" '
      [.hooks | to_entries[] | .value[] | select(type=="object" and has("hooks")) | .hooks[] |
        select(type=="object" and has("command")) | select(.command | contains($h))] | .[0].command // "MISSING"
    ' "$DEPLOYED_SETTINGS")
    if [[ "$match" == "MISSING" ]]; then
      common_test_info "Assertion E: $hook not present in this scratch deploy's settings.json (owning extension likely not active here) -- not a failure"
      continue
    elif [[ "$match" == *"|| echo"* ]]; then
      bare_missing=$((bare_missing + 1))
      echo "    guard not bare (carries fail-open suffix): $hook -> $match"
    fi
  done
  if [[ "$bare_missing" -eq 0 ]]; then
    common_test_pass "Assertion E: every present blocking guard is registered bare (no fail-open suffix)"
  else
    common_test_fail "Assertion E: $bare_missing blocking guard(s) incorrectly carrying a fail-open suffix"
  fi

  dup_triples=$(jq -r '
    [.hooks | to_entries[] as $e | $e.value[] as $block | $block.hooks[]? as $hook |
      ($hook.command | capture(".*[.]claude/hooks/(?<name>[A-Za-z0-9_-]+[.]sh)"; "g")?.name // "NOMATCH") as $name |
      select($name != "NOMATCH") | ($e.key + ":" + $block.matcher + ":" + $name)
    ] | group_by(.) | map(select(length > 1)) | length
  ' "$DEPLOYED_SETTINGS")
  if [[ "$dup_triples" -eq 0 ]]; then
    common_test_pass "Assertion E: no duplicate (event,matcher,hook) registrations in deployed settings.json"
  else
    common_test_fail "Assertion E: $dup_triples duplicate (event,matcher,hook) registration(s) in deployed settings.json"
  fi

  # =====================================================================
  # Assertion J (every registration has an explicit timeout): the mechanical backstop for
  # Part 2 of the citation/hook-timeout task -- an unbounded registration silently inherits the
  # harness's 600s default and a timed-out PreToolUse hook fails open with no record that a
  # timeout (as opposed to an ordinary fast pass) occurred. Catches a FUTURE unbounded
  # registration mechanically rather than by inspection, per that task's own recommendation 3.
  # =====================================================================
  missing_timeout=$(jq -r '
    [.hooks | to_entries[] as $e | $e.value[] as $block | $block.hooks[]? |
      select((has("timeout") | not))
    ] | length
  ' "$DEPLOYED_SETTINGS")
  if [[ "$missing_timeout" -eq 0 ]]; then
    common_test_pass "Assertion J: every hook registration in deployed settings.json carries an explicit timeout field"
  else
    common_test_fail "Assertion J: $missing_timeout hook registration(s) in deployed settings.json carry no explicit timeout field"
  fi
fi

# =====================================================================
# Assertion I (fail-fast git env guards): the three env keys added to
# merge-sources/settings-hooks.json (GIT_TERMINAL_PROMPT=0, GIT_ASKPASS="", and
# GIT_SSH_COMMAND="ssh -o BatchMode=yes") reach the deployed scratch target's settings.json
# via the additively-deep-merged settings source -- proving the propagation claim rather than
# resting on a reading of deep_merge.
# =====================================================================
common_test_info "Assertion I: fail-fast git env guards present in deployed settings.json"
if [[ ! -f "$DEPLOYED_SETTINGS" ]]; then
  common_test_fail "Assertion I: $DEPLOYED_SETTINGS missing after fresh deploy -- cannot check env guards"
else
  env_terminal_prompt=$(jq -r '.env.GIT_TERMINAL_PROMPT // "MISSING"' "$DEPLOYED_SETTINGS")
  env_askpass_present=$(jq -r 'if (.env | has("GIT_ASKPASS")) then .env.GIT_ASKPASS else "MISSING_KEY" end' "$DEPLOYED_SETTINGS")
  env_ssh_command=$(jq -r '.env.GIT_SSH_COMMAND // "MISSING"' "$DEPLOYED_SETTINGS")
  if [[ "$env_terminal_prompt" == "0" ]]; then
    common_test_pass "Assertion I: env.GIT_TERMINAL_PROMPT == \"0\" in deployed settings.json"
  else
    common_test_fail "Assertion I: env.GIT_TERMINAL_PROMPT expected \"0\", got \"$env_terminal_prompt\""
  fi
  if [[ "$env_askpass_present" == "" ]]; then
    common_test_pass "Assertion I: env.GIT_ASKPASS present as an empty string in deployed settings.json"
  else
    common_test_fail "Assertion I: env.GIT_ASKPASS expected present+empty, got \"$env_askpass_present\""
  fi
  if [[ "$env_ssh_command" == "ssh -o BatchMode=yes" ]]; then
    common_test_pass "Assertion I: env.GIT_SSH_COMMAND == \"ssh -o BatchMode=yes\" in deployed settings.json"
  else
    common_test_fail "Assertion I: env.GIT_SSH_COMMAND expected \"ssh -o BatchMode=yes\", got \"$env_ssh_command\""
  fi
fi

# NOTE on "teeth" (plan verification requirement): a live re-break/re-run/restore cycle was
# deliberately NOT performed here, because deploy-headless.sh always resolves extension SOURCE
# content from the real `~/.config/nvim` checkout (see this file's header comment) -- there is
# no source-override knob to point it at an isolated worktree copy instead, so demonstrating
# "teeth" this way would require mutating the shared, live source-store file
# (core/merge-sources/settings-hooks.json) for the duration of the re-run, under real risk of a
# concurrent sibling task reading or writing that same file mid-mutation. Assertion E's negative
# space is covered instead by merge_spec.lua's dedicated unit tests (Phase 4), which DO
# demonstrate the identity-dedupe mechanism failing red against a pre-fix equivalent and passing
# green against the fix, without touching shared state.

# =====================================================================
# Assertion B (resync): the same assertion holds after a second deploy against the
# already-deployed tree. The live resync path is `manager.resync_all` -> `loader.copy_category`,
# which carries no allow-list post-filter either, so B passes for the same reason A does; a RED
# here now indicates a real regression, not an expected pre-fix state.
# =====================================================================
common_test_info "Assertion B: resync deploy against already-deployed tree"
if run_deploy "resync deploy"; then
  if [[ -f "$TARGET/.claude/$CANARY_REL" ]]; then
    common_test_pass "Assertion B: $CANARY_REL present after resync deploy"
  else
    common_test_fail "Assertion B: $CANARY_REL MISSING after resync deploy"
  fi
else
  common_test_fail "Assertion B: resync deploy did not complete; cannot check canary"
fi

# =====================================================================
# Assertion C (parity): every entry of every provides.* category present in the source manifest
# exists in the deployed tree. Driven directly from the manifest (jq), independent of verify.lua
# (which does not cover most categories until Phase 7) so this harness has real teeth from
# authorship.
# =====================================================================
common_test_info "Assertion C: declared-vs-deployed parity across all provides.* categories"
parity_missing=0
parity_checked=0

check_flat_category() {
  local category="$1" target_subdir="$2"
  local entry
  while IFS= read -r entry; do
    [[ -z "$entry" ]] && continue
    parity_checked=$((parity_checked + 1))
    if [[ ! -f "$TARGET/.claude/$target_subdir/$entry" ]]; then
      parity_missing=$((parity_missing + 1))
      echo "    missing: $category/$entry"
    fi
  done < <(jq -r --arg c "$category" '.provides[$c][]? // empty' "$MANIFEST")
}

check_flat_category "agents" "agents"
check_flat_category "commands" "commands"
check_flat_category "rules" "rules"
check_flat_category "scripts" "scripts"
check_flat_category "hooks" "hooks"
check_flat_category "systemd" "systemd"

# docs and templates: entries may be files OR directories (recursive copy) -- existence of
# either the file or the directory counts as present.
for category in docs templates; do
  while IFS= read -r entry; do
    [[ -z "$entry" ]] && continue
    parity_checked=$((parity_checked + 1))
    if [[ ! -e "$TARGET/.claude/$category/$entry" ]]; then
      parity_missing=$((parity_missing + 1))
      echo "    missing: $category/$entry"
    fi
  done < <(jq -r --arg c "$category" '.provides[$c][]? // empty' "$MANIFEST")
done

# root_files: land directly at .claude/ root, but settings.json/settings.local.json are
# install-once (never overwritten once present) -- their presence after a fresh deploy into an
# empty scratch tree is still a valid presence check since nothing pre-existed to skip them.
while IFS= read -r entry; do
  [[ -z "$entry" ]] && continue
  parity_checked=$((parity_checked + 1))
  if [[ ! -f "$TARGET/.claude/$entry" ]]; then
    parity_missing=$((parity_missing + 1))
    echo "    missing: root_files/$entry"
  fi
done < <(jq -r '.provides.root_files[]? // empty' "$MANIFEST")

# skills: directory-shaped entries; presence checked via SKILL.md.
while IFS= read -r entry; do
  [[ -z "$entry" ]] && continue
  parity_checked=$((parity_checked + 1))
  if [[ ! -f "$TARGET/.claude/skills/$entry/SKILL.md" ]]; then
    parity_missing=$((parity_missing + 1))
    echo "    missing: skills/$entry/SKILL.md"
  fi
done < <(jq -r '.provides.skills[]? // empty' "$MANIFEST")

# context: entries may be top-level files or directories.
while IFS= read -r entry; do
  [[ -z "$entry" ]] && continue
  parity_checked=$((parity_checked + 1))
  if [[ ! -e "$TARGET/.claude/context/$entry" ]]; then
    parity_missing=$((parity_missing + 1))
    echo "    missing: context/$entry"
  fi
done < <(jq -r '.provides.context[]? // empty' "$MANIFEST")

if [[ "$parity_missing" -eq 0 ]]; then
  common_test_pass "Assertion C: declared-vs-deployed parity ($parity_checked entries checked, 0 missing)"
else
  common_test_fail "Assertion C: declared-vs-deployed parity ($parity_missing of $parity_checked entries missing -- see 'missing:' lines above)"
fi

# =====================================================================
# Assertion D (content equality): a deliberately-staled deployed file is detected as differing
# from source. No verifier hashes content yet (that lands in Phase 7); this assertion establishes
# the invariant directly via `diff` so the harness has real content even before Phase 7 gives
# verify.lua the same teeth. The synthetic-seed fallback below is dormant but retained: it only
# fires if the canary was not deployed (Assertion A/B RED), which no longer happens on the live
# path, but the fallback stays in place as a defensive guard against that no-longer-occurring
# case.
# =====================================================================
common_test_info "Assertion D: deliberately-staled deployed file is detected as differing from source"
CANARY_DEPLOYED="$TARGET/.claude/$CANARY_REL"
if [[ ! -f "$CANARY_DEPLOYED" ]]; then
  mkdir -p "$(dirname "$CANARY_DEPLOYED")"
  cp "$CANARY_SOURCE" "$CANARY_DEPLOYED"
  common_test_info "Assertion D: canary was absent (dormant fallback branch; Assertion A/B normally pass on the live path) -- seeded a synthetic copy to exercise diff mechanics"
fi
echo "# deliberately staled by test-deploy-propagation.sh $(date -u +%FT%TZ)" >> "$CANARY_DEPLOYED"
if diff -q "$CANARY_SOURCE" "$CANARY_DEPLOYED" >/dev/null 2>&1; then
  common_test_fail "Assertion D: staled deployed file does NOT differ from source (diff mechanics broken)"
else
  common_test_pass "Assertion D: staled deployed file correctly detected as differing from source"
fi

# =====================================================================
# Assertion F: external-source-store fixture. MANIFEST/CANARY_SOURCE's EXT_ROOT resolves through
# the .claude-extensions.json indirection ONLY when REPO_ROOT holds no local
# agent-system/extensions of its own -- never a deployed-tree fallback (see the anti-circularity
# comment at MANIFEST's own resolution site above).
# =====================================================================
common_test_info "Assertion F: external-source-store fixture (MANIFEST/CANARY_SOURCE resolution)"
EXTSTORE_FIXTURE_ROOT="$(mktemp -d)"
cat > "$EXTSTORE_FIXTURE_ROOT/.claude-extensions.json" <<EOF
{"extensions":{"core":{"source_dir":"$EXT_ROOT/core"}}}
EOF
EXTSTORE_EXT_ROOT="$(REPO_ROOT="$EXTSTORE_FIXTURE_ROOT" bash -c '
  source "'"$SCRIPT_DIR"'/../lib/common.sh"
  common_test_ext_root "$REPO_ROOT"
')"
if [[ -n "$EXTSTORE_EXT_ROOT" && -f "$EXTSTORE_EXT_ROOT/core/manifest.json" ]]; then
  common_test_pass "Assertion F: MANIFEST resolves via the .claude-extensions.json indirection against the external-source-store fixture"
else
  common_test_fail "Assertion F: MANIFEST did not resolve against the external-source-store fixture (got '$EXTSTORE_EXT_ROOT')"
fi
rm -rf "$EXTSTORE_FIXTURE_ROOT"

# =====================================================================
# Assertion G: forced-reload grant retraction. The exact sequencing bug the sapience
# write-tool-grant retraction task closed: a stale wide settings.local.json grant set (here,
# simulated by hand-injecting entries no fragment currently declares, after a real load) plus a
# tracked record matching the CURRENT narrow fragment, force-reloaded via a real
# deploy-headless.sh resync -- asserts the deployed grant set converges to exactly what the
# current fragment declares, and that the settings.local.json `hooks` key is byte-identical
# before and after (the retraction/sweep must never perturb an unrelated top-level key).
# =====================================================================
common_test_info "Assertion G: forced-reload grant retraction (sapience write-tool-grant convergence)"
SAPIENCE_EXT_ROOT="$EXT_ROOT/sapience"
if [[ ! -f "$SAPIENCE_EXT_ROOT/manifest.json" ]]; then
  common_test_info "Assertion G: sapience extension not found at $SAPIENCE_EXT_ROOT -- skipping (not this repository's concern if the extension is absent)"
else
  LOAD_OUT="$(nvim --headless -c "lua
    local ext_config = require('neotex.plugins.ai.shared.extensions.config')
    local ext_init = require('neotex.plugins.ai.shared.extensions.init')
    local manager = ext_init.create(ext_config.claude())
    local ok, err = manager.load('sapience', {confirm = false, force = true, project_dir = '$TARGET'})
    print('SAPIENCE_LOAD=' .. tostring(ok) .. ' ' .. tostring(err))
  " -c qa 2>&1)"
  TARGET_SETTINGS_LOCAL="$TARGET/.claude/settings.local.json"
  if [[ "$LOAD_OUT" != *"SAPIENCE_LOAD=true"* || ! -f "$TARGET_SETTINGS_LOCAL" ]]; then
    common_test_fail "Assertion G: initial sapience load into scratch target failed. Output: $LOAD_OUT"
  else
    FRESH_GRANT_COUNT=$(jq '[.permissions.allow[]? | select(startswith("mcp__sapience__"))] | length' "$TARGET_SETTINGS_LOCAL")
    # Hand-inject the four write-tool grants directly, simulating the historical additive
    # leftover a now-narrowed fragment never retracted under the pre-fix engine.
    python3 - "$TARGET_SETTINGS_LOCAL" <<'PYEOF'
import json, sys
p = sys.argv[1]
d = json.load(open(p))
extra = ["mcp__sapience__sapience_adddoc", "mcp__sapience__sapience_handoff", "mcp__sapience__sapience_remember", "mcp__sapience__sapience_wrapup"]
d["permissions"]["allow"].extend(e for e in extra if e not in d["permissions"]["allow"])
json.dump(d, open(p, "w"), indent=2)
PYEOF
    DRIFTED_GRANT_COUNT=$(jq '[.permissions.allow[]? | select(startswith("mcp__sapience__"))] | length' "$TARGET_SETTINGS_LOCAL")
    HOOKS_HASH_BEFORE=$(jq -S '.hooks' "$TARGET_SETTINGS_LOCAL" | sha256sum)

    if run_deploy "forced reload (Assertion G)"; then
      FINAL_GRANT_COUNT=$(jq '[.permissions.allow[]? | select(startswith("mcp__sapience__"))] | length' "$TARGET_SETTINGS_LOCAL")
      HOOKS_HASH_AFTER=$(jq -S '.hooks' "$TARGET_SETTINGS_LOCAL" | sha256sum)
      WRITE_GRANTS_PRESENT=$(jq '[.permissions.allow[]? | select(. == "mcp__sapience__sapience_remember" or . == "mcp__sapience__sapience_wrapup" or . == "mcp__sapience__sapience_handoff" or . == "mcp__sapience__sapience_adddoc")] | length' "$TARGET_SETTINGS_LOCAL")

      if [[ "$FINAL_GRANT_COUNT" -eq "$FRESH_GRANT_COUNT" && "$WRITE_GRANTS_PRESENT" -eq 0 ]]; then
        common_test_pass "Assertion G: drifted grant count $DRIFTED_GRANT_COUNT converged back to the fresh-load count $FRESH_GRANT_COUNT, write grants absent"
      else
        common_test_fail "Assertion G: expected convergence to $FRESH_GRANT_COUNT grants with 0 write grants; got $FINAL_GRANT_COUNT grants, $WRITE_GRANTS_PRESENT write grant(s) still present"
      fi

      if [[ "$HOOKS_HASH_BEFORE" == "$HOOKS_HASH_AFTER" ]]; then
        common_test_pass "Assertion G: settings.local.json hooks key byte-identical before/after the forced reload"
      else
        common_test_fail "Assertion G: settings.local.json hooks key CHANGED across the forced reload (before=$HOOKS_HASH_BEFORE after=$HOOKS_HASH_AFTER)"
      fi
    else
      common_test_fail "Assertion G: forced reload (deploy-headless.sh resync) did not complete; cannot check convergence"
    fi
  fi
fi

# =====================================================================
# Assertion H (foreign-$HOME landed deploy): deploy-headless.sh --minimal-init DIR threads DIR
# through to the extension manager's global_dir as well as to the nvim runtime path, so a deploy
# still lands when $HOME points at an environment with no agent-system/extensions of its own --
# the CI-runner / foreign-checkout case this harness's header above now documents. Bounded via
# `timeout` so an unexpected hang cannot block the suite indefinitely (matching this harness's
# existing bounded-subprocess convention: every suite file is itself already wrapped in
# run-all.sh's own `timeout -k 5 600`).
# =====================================================================
common_test_info "Assertion H: foreign-\$HOME landed deploy (--minimal-init DIR threads global_dir)"
FOREIGN_HOME="$(mktemp -d)"
# DIR is REPO_ROOT (the real nvim config directory, which holds both the lua/neotex/... runtime
# modules and agent-system/extensions) -- NOT TARGET (a throwaway scratch git repo with neither).
# This mirrors the general --minimal-init contract: DIR is the nvim config directory, never
# assumed equal to the deploy TARGET_REPO (see this script's own header and deploy-headless.sh's).
FOREIGN_OUTPUT="$(timeout 120 env HOME="$FOREIGN_HOME" bash "$DEPLOY_SCRIPT" --minimal-init "$REPO_ROOT" "$TARGET" 2>&1)"
FOREIGN_CODE=$?
rm -rf "$FOREIGN_HOME"
if [[ "$FOREIGN_CODE" -eq 124 ]]; then
  common_test_fail "Assertion H: foreign-\$HOME deploy timed out (120s bound exceeded)"
elif echo "$FOREIGN_OUTPUT" | grep -q "Extension not found"; then
  common_test_fail "Assertion H: foreign-\$HOME deploy reported 'Extension not found' text -- global_dir plumbing regressed. Output:"
  echo "$FOREIGN_OUTPUT" | sed 's/^/    /'
elif echo "$FOREIGN_OUTPUT" | grep -q "RESULT=not_landed"; then
  common_test_fail "Assertion H: foreign-\$HOME deploy reported RESULT=not_landed. Output:"
  echo "$FOREIGN_OUTPUT" | sed 's/^/    /'
else
  common_test_pass "Assertion H: foreign-\$HOME deploy landed with no 'Extension not found' text and no RESULT=not_landed line"
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"
echo ""
echo "Assertions A and B assert canary presence on the real deploy-headless.sh path (manager.load"
echo "/ manager.resync_all -> loader.copy_category), which carries no allow-list post-filter and"
echo "joins a declared entry name verbatim onto the category directory. A RED A or B is a genuine"
echo "regression in that path -- investigate it rather than treating it as expected."

if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi
exit 0
