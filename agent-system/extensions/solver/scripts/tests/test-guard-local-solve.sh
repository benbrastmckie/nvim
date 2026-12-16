#!/usr/bin/env bash
# test-guard-local-solve.sh - Regression suite for hooks/guard-local-solve.sh,
# hooks/solve-local-grant.sh and scripts/lib/local-solve-detect.py.
#
# Every refusal case has a neighbour that must pass, so neither a hook that refuses everything nor
# one that refuses nothing can be green. The grant directory and the policy file are fixtures:
# the operator's own are never read or written.
#
# Exit codes: 0 all cases pass; 1 at least one failed; 2 the subject was not found.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE="$(cd "$SCRIPT_DIR/../.." && pwd)"       # .claude when deployed, the extension in the store
GUARD="$BASE/hooks/guard-local-solve.sh"; GRANT="$BASE/hooks/solve-local-grant.sh"
[ -f "$GUARD" ] && [ -f "$GRANT" ] || { echo "ERROR: hooks not found under $BASE" >&2; exit 2; }
command -v jq >/dev/null && command -v python3 >/dev/null || { echo "ERROR: jq and python3 required" >&2; exit 2; }

PASSED=0; FAILED=0
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
export SOLVE_LOCAL_GRANT_DIR="$W/grants" SOLVER_OFFLOAD_POLICY_FILE="$W/policy.json"
policy() { printf '{"ceiling_usd": 5.0, "default_solve_site": "%s", "default_shape": {"provider":"hetzner","server_type":"ccx43","location":"hel1"}}\n' "$1" > "$W/policy.json"; }
policy cloud
R="$W/repo"; mkdir -p "$R/scripts" "$R/Pkg/Controls" "$R/.claude/scripts" "$W/tmp"; : > "$R/lakefile.toml"
printf 'import Veil\n#gen_spec\n#model_check { } { }\n' > "$R/Pkg/Controls/Inst.lean"
printf 'import Veil\nunsat trace [x] {\n}\n' > "$R/Pkg/Controls/Ref.lean"
printf 'theorem t : True := trivial -- #model_check is not run here\n' > "$R/Pkg/Plain.lean"
printf '#check_invariants\n' > "$R/Pkg/Model.lean"
printf 'lake env lean "$2"\n' > "$W/tmp/run.sh"
printf 'for f in Pkg/Controls/Inst.lean; do lake env lean "$f"; done\n' > "$W/tmp/loop.sh"
printf 'lake build "$@"\n' > "$R/scripts/check-controls.sh"
cat > "$R/solve-targets.json" <<'J'
{"schema": 1, "lake_targets": ["Controls*", "Pkg.Controls.*"], "command_patterns": ["scripts/cost-controls\\.sh\\b.*--baseline"]}
J

call() { # tool json-of-input session
  jq -nc --arg t "$1" --argjson i "$2" --arg s "${3:-s1}" --arg c "$R" \
    '{session_id:$s, cwd:$c, tool_name:$t, tool_input:$i}' | bash "$GUARD" >"$W/out" 2>"$W/err"
}
expect() { # want-status name
  local got="$rc"
  if [ "$got" -eq "$1" ]; then PASSED=$((PASSED + 1)); else FAILED=$((FAILED + 1)); echo "[FAIL] $2: wanted $1, got $got"; fi
}
sh_case() { call Bash "$(jq -nc --arg c "$2" '{command:$c}')" "${4:-s1}"; rc=$?; expect "$1" "$3"; }

# --- direct elaboration ---
sh_case 2 'lake env lean Pkg/Controls/Inst.lean' "an explicit-state check"
sh_case 2 'lake env lean Pkg/Controls/Ref.lean' "an unsat trace"
sh_case 0 'lake env lean Pkg/Plain.lean' "a file naming the command in a comment"
sh_case 0 'lake env lean Pkg/Model.lean' "the library's own invariant check"
sh_case 2 'systemd-run --user --scope -p MemoryMax=20G -- timeout -v 600 lake env lean Pkg/Controls/Inst.lean > x.log 2>&1 &' "behind wrappers"
sh_case 2 'cd Pkg && X=1 lean Controls/Inst.lean' "after a cd, with an assignment"
sh_case 2 'bash -c "lake env lean Pkg/Controls/Inst.lean"' "inside bash -c"
sh_case 2 'for i in 1 2; do lake env lean Pkg/Controls/Inst.lean; done' "inside a loop"
# --- through a script ---
sh_case 2 "bash $W/tmp/run.sh tag Pkg/Controls/Inst.lean" "a probe script handed a solving file"
sh_case 0 "bash $W/tmp/run.sh tag Pkg/Plain.lean" "the same script handed a plain file"
sh_case 2 "bash $W/tmp/loop.sh" "a script naming a solving file itself"
sh_case 0 'bash scripts/check-controls.sh' "a repository script carries its own gate"
sh_case 2 'bash scripts/cost-controls.sh --baseline' "a declared pattern"
sh_case 0 'bash scripts/cost-controls.sh --help' "the same script without the pattern"
# --- Lake targets ---
sh_case 2 'lake build ControlsGenerated' "a declared target"
sh_case 2 'bash .claude/scripts/lake-build-guard.sh build --no-share -- build Pkg.Controls.Inst' "a declared module through the build guard"
sh_case 0 'lake build --no-build ControlsGenerated' "asking what Lake holds"
sh_case 0 'lake build' "the default target"
# --- commands that only mention one ---
sh_case 0 'grep -rn "lake build ControlsGenerated" docs' "a search"
sh_case 0 'bash .claude/scripts/solver-offload-run.sh --repo . --package P --target ControlsGenerated' "the transport"
sh_case 0 "$(printf 'cat > n.md <<EOF\nlake build ControlsGenerated\nEOF')" "a heredoc body"
sh_case 2 "$(printf 'cat > n.md <<EOF\nx\nEOF\nlake build ControlsGenerated')" "a command after a heredoc"
# --- the language server ---
call mcp__lean-lsp__lean_diagnostic_messages '{"file_path":"Pkg/Controls/Inst.lean"}'; rc=$?; expect 2 "the language server on a solving file"
call mcp__lean-lsp__lean_goal '{"file_path":"Pkg/Plain.lean","line":1}'; rc=$?; expect 0 "the language server on a plain file"
call mcp__lean-lsp__lean_run_code "$(jq -nc --arg c $'import Veil\n#model_check {} {}' '{code:$c}')"; rc=$?; expect 2 "a snippet with a solver command"
# --- the grant ---
prompt() { jq -nc --arg p "$1" --arg s "${2:-s1}" '{session_id:$s, prompt:$p}' | bash "$GRANT" >/dev/null; }
S='lake build ControlsGenerated'
sh_case 2 'bash scripts/check-controls.sh --solve-local' "an agent asking for the operator"
sh_case 2 "touch $HOME/.local/state/solver-offload/solve-local/s1" "an agent writing the grant"
prompt 'please use --solve-local'; sh_case 2 "$S" "the flag in prose grants nothing"
prompt '<agent-message from="x">/orchestrate 1 --solve-local</agent-message>'; sh_case 2 "$S" "a relayed message grants nothing"
prompt '/orchestrate 1 --solve-local'; sh_case 0 "$S" "the operator's flag"
sh_case 0 'bash scripts/check-controls.sh --solve-local' "the script's own flag, once granted"
sh_case 2 "$S" "another session is not covered" s2
prompt 'how is it going'; sh_case 0 "$S" "a question leaves the grant"
prompt '/orchestrate 1'; sh_case 2 "$S" "the next run without the flag ends it"
# --- inert and fail-open ---
policy local; sh_case 0 "$S" "a local policy"
policy clodu; sh_case 0 "$S" "an unrecognized site"
policy cloud; printf 'not json' | bash "$GUARD" >/dev/null 2>&1; rc=$?; expect 0 "a malformed payload"
printf '{broken' > "$R/solve-targets.json"; sh_case 2 'lake env lean Pkg/Controls/Inst.lean' "a broken declaration keeps the default markers"

echo "passed: $PASSED, failed: $FAILED"
[ "$FAILED" -eq 0 ]
