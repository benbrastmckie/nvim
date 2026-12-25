#!/usr/bin/env bash
# hook-latency-probe.sh — rerunnable per-hook and per-cycle-stage latency probe for task 923.
#
# Sited under specs/923_.../records/ deliberately (not agent-system/extensions/core/scripts/):
# a scripts/ siting would drag manifest.json into this phase's touched set and couple the
# harness to the deploy cycle it measures (plan Decision D5). This script is a task record,
# not a deployed script, and MUST write only under this task's own records/ directory.
#
# Usage:
#   hook-latency-probe.sh --hook-dir DIR --iterations N --payload FILE \
#       [--out FILE] [--commit SHA] hook1.sh:EVENT [hook2.sh:EVENT ...]
#
#   hook-latency-probe.sh --cycle-stage NAME --cmd "shell command" [--out FILE] [--iterations N]
#
# Hook mode measures each named hook script N times against the given payload (piped on stdin,
# exactly as Claude Code's own hook runner delivers tool-call JSON), discards nothing, and emits
# one JSONL row per hook:
#   {hook, event, iterations, mean_ms, min_ms, max_ms, hook_dir, loadavg_1m, measured_at, commit}
#
# Cycle-stage mode measures one arbitrary shell command N times (default 1, since cycle stages
# are not cheap) and emits one JSONL row with the same shape, "hook" holding the stage name and
# "event" holding the literal string "cycle-stage".
#
# Rerunnable by construction: same inputs (hook list, hook-dir, iterations, payload) measured
# twice should agree within a stated tolerance; the caller (not this script) states that
# tolerance in the record that cites two runs.

set -euo pipefail

TASK_RECORDS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
  cat >&2 <<'EOF'
Usage:
  hook-latency-probe.sh --hook-dir DIR --iterations N --payload FILE [--out FILE] [--commit SHA] hook1.sh:EVENT [...]
  hook-latency-probe.sh --cycle-stage NAME --cmd "shell command" [--out FILE] [--iterations N]
EOF
  exit 2
}

hook_dir=""
iterations=20
payload=""
out_file=""
commit=""
cycle_stage_name=""
cycle_cmd=""
hook_specs=()

while [ $# -gt 0 ]; do
  case "$1" in
    --hook-dir) hook_dir="$2"; shift 2 ;;
    --iterations) iterations="$2"; shift 2 ;;
    --payload) payload="$2"; shift 2 ;;
    --out) out_file="$2"; shift 2 ;;
    --commit) commit="$2"; shift 2 ;;
    --cycle-stage) cycle_stage_name="$2"; shift 2 ;;
    --cmd) cycle_cmd="$2"; shift 2 ;;
    -h|--help) usage ;;
    *)
      hook_specs+=("$1"); shift ;;
  esac
done

# Output path MUST stay under this task's own records/ directory — never a bare relative path
# that could resolve elsewhere depending on cwd at call time. Resolve to an absolute path (the
# parent dir need not exist yet, only be resolvable) before the containment check.
if [ -z "$out_file" ]; then
  out_file="${TASK_RECORDS_DIR}/latency-baseline.jsonl"
fi
out_file="$(cd "$(dirname "$out_file")" 2>/dev/null && pwd)/$(basename "$out_file")" || {
  echo "ERROR: --out parent directory does not exist" >&2; exit 2;
}
case "$out_file" in
  "${TASK_RECORDS_DIR}"/*) : ;;
  *) echo "ERROR: --out must resolve under ${TASK_RECORDS_DIR}" >&2; exit 2 ;;
esac

if [ -z "$commit" ]; then
  commit="$(git rev-parse --short HEAD 2>/dev/null || echo unknown)"
fi

loadavg() {
  awk '{print $1}' /proc/loadavg 2>/dev/null || echo "null"
}

now_iso() {
  date -u +%Y-%m-%dT%H:%M:%SZ
}

mean_min_max() {
  # reads newline-separated millisecond floats on stdin, prints "mean min max"
  awk '
    { n++; sum+=$1; if (NR==1 || $1<min) min=$1; if (NR==1 || $1>max) max=$1 }
    END { if (n==0) { print "0 0 0" } else { printf "%.3f %.3f %.3f\n", sum/n, min, max } }
  '
}

run_hook_mode() {
  [ -n "$hook_dir" ] || { echo "ERROR: --hook-dir required in hook mode" >&2; exit 2; }
  [ -n "$payload" ] || { echo "ERROR: --payload required in hook mode" >&2; exit 2; }
  [ -f "$payload" ] || { echo "ERROR: payload file not found: $payload" >&2; exit 2; }
  [ "${#hook_specs[@]}" -gt 0 ] || { echo "ERROR: at least one hookfile:EVENT spec required" >&2; exit 2; }

  local la
  la="$(loadavg)"

  for spec in "${hook_specs[@]}"; do
    local hookfile="${spec%%:*}"
    local event="${spec#*:}"
    local hookpath="${hook_dir%/}/${hookfile}"
    if [ ! -f "$hookpath" ]; then
      echo "WARN: hook not found, skipping: $hookpath" >&2
      continue
    fi

    local times=""
    local i
    for ((i=0; i<iterations; i++)); do
      local t0 t1 dt
      t0=$(date +%s%N)
      bash "$hookpath" <"$payload" >/dev/null 2>/dev/null || true
      t1=$(date +%s%N)
      dt=$(awk -v a="$t0" -v b="$t1" 'BEGIN{printf "%.3f", (b-a)/1000000}')
      times="${times}${dt}"$'\n'
    done

    read -r mean min max <<<"$(printf '%s' "$times" | mean_min_max)"

    printf '{"hook":"%s","event":"%s","iterations":%d,"mean_ms":%s,"min_ms":%s,"max_ms":%s,"hook_dir":"%s","loadavg_1m":%s,"measured_at":"%s","commit":"%s"}\n' \
      "$hookfile" "$event" "$iterations" "$mean" "$min" "$max" "$hook_dir" "$la" "$(now_iso)" "$commit" \
      >>"$out_file"
    echo "measured $hookfile ($event): mean=${mean}ms min=${min}ms max=${max}ms" >&2
  done
}

run_cycle_mode() {
  [ -n "$cycle_cmd" ] || { echo "ERROR: --cmd required in cycle-stage mode" >&2; exit 2; }
  local la
  la="$(loadavg)"
  local times=""
  local i
  for ((i=0; i<iterations; i++)); do
    local t0 t1 dt
    t0=$(date +%s%N)
    bash -c "$cycle_cmd" >/dev/null 2>/dev/null || true
    t1=$(date +%s%N)
    dt=$(awk -v a="$t0" -v b="$t1" 'BEGIN{printf "%.3f", (b-a)/1000000}')
    times="${times}${dt}"$'\n'
  done
  read -r mean min max <<<"$(printf '%s' "$times" | mean_min_max)"
  printf '{"hook":"%s","event":"cycle-stage","iterations":%d,"mean_ms":%s,"min_ms":%s,"max_ms":%s,"hook_dir":"%s","loadavg_1m":%s,"measured_at":"%s","commit":"%s"}\n' \
    "$cycle_stage_name" "$iterations" "$mean" "$min" "$max" "${hook_dir:-n/a}" "$la" "$(now_iso)" "$commit" \
    >>"$out_file"
  echo "measured cycle-stage $cycle_stage_name: mean=${mean}ms min=${min}ms max=${max}ms" >&2
}

if [ -n "$cycle_stage_name" ]; then
  run_cycle_mode
else
  run_hook_mode
fi
