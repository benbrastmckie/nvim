#!/usr/bin/env bash
# solver-offload-census-lib.sh - Scopes the offload verify step's process census to the
# corroborating build's own process tree. The verify step runs a corroborating real build after
# the replay gate and the pin gate have passed and samples for solver processes for the whole of
# it; before this library existed, that sample was a bare `pgrep -x lean` / `pgrep -x cvc5`
# matching by process name across the WHOLE MACHINE, even though the enclosing loop already
# holds the build's own pid. Any Lean language server alive anywhere on the machine (for example
# under lean-lsp-mcp in another session) was therefore reported as a local re-solve, failing a
# run whose replay gate had already passed clean.
#
# MECHANISM (TAKEN): for each candidate pid `pgrep -x` returns, walk its `/proc/<pid>/stat` ppid
# chain until it reaches the declared root pid (a hit) or pid 1 / 0 (not a hit). The ppid is read
# as the field after the LAST ')' in the stat line -- `comm` (the second field, wrapped in one
# pair of parentheses by the kernel) may itself contain spaces or parentheses, so a fixed field
# offset from the front of the line is unsafe; scanning from the end past the last ')' is the
# only position that is always correct. A `/proc/<pid>` entry that vanishes at any point of the
# walk (TOCTOU: the candidate or an ancestor exits mid-walk) is treated as not-a-descendant --
# never an error, never a hit. The walk is bounded by a hop limit so a pathological chain (or a
# corrupted read that never reaches 1/0/root) cannot spin forever.
#
# BLIND SPOT, NAMED PER THIS TASK'S OWN REQUIREMENT: a genuine descendant that re-parents to
# init (its direct parent exits before it does) escapes this walk entirely -- once reparented it
# no longer chains back to the root pid at all, and the walk would wrongly treat it as foreign.
# The cheaper mechanism that CLOSES this blind spot is cgroup v2 (confirmed present on this
# machine: cgroup2fs with a `pids` controller): start the build in its own cgroup v2 scope and
# read that scope's `cgroup.procs` once per sample -- that file lists every process in the scope
# regardless of re-parenting, because cgroup membership is inherited independently of the ppid
# tree.
#
# DECISION: the ppid-chain walk above was taken, NOT the cgroup v2 scope, for three reasons --
# (1) it is this task's own literal FIX text; (2) it changes nothing about how the corroborating
# build is launched, whereas a cgroup v2 scope needs a `systemd-run --user --scope`-style wrapper
# around a `toolchain_lake_cached` invocation that already runs backgrounded inside an exclusive
# `flock` subshell, adding a second failure mode to the one arm whose verdict this task exists to
# make trustworthy; (3) the blind spot is narrow for this specific workload -- neither `lean` nor
# `cvc5` daemonizes away from a `lake build` invocation, so a re-parenting escape is not expected
# in practice even though the walk cannot detect it if it happened.
#
# Sourced only, never executed directly.

# _census_is_descendant_of <pid> <root_pid> -- internal. Walks /proc/<pid>/stat's ppid chain.
# Returns 0 if <pid> IS <root_pid> or chains up to it through one or more hops; returns 1 if the
# chain reaches pid 1 or 0 first, or if any /proc/<pid> entry vanishes mid-walk (never an error --
# treated as not-a-descendant). Bounded by a hop limit so a pathological or corrupted chain
# cannot spin forever.
_census_is_descendant_of() {
  local pid="$1" root_pid="$2"
  local hop=0
  local hop_limit=1024
  local stat_line rest ppid

  while [ "$hop" -lt "$hop_limit" ]; do
    hop=$((hop + 1))

    if [ -z "$pid" ]; then
      return 1
    fi
    if [ "$pid" = "$root_pid" ]; then
      return 0
    fi
    if [ "$pid" = "1" ] || [ "$pid" = "0" ]; then
      return 1
    fi

    if ! IFS= read -r stat_line < "/proc/${pid}/stat" 2>/dev/null; then
      # Vanished (or unreadable) mid-walk -- not-a-descendant, never an error.
      return 1
    fi

    # comm (field 2) is wrapped in exactly one pair of parentheses by the kernel and may itself
    # contain spaces or parentheses -- strip everything up to and including the LAST ')' in the
    # line, never a fixed field offset from the front.
    rest="${stat_line##*)}"
    ppid=""
    # First field (state) is intentionally discarded -- only ppid (second field) is needed.
    read -r _ ppid _ <<< "$rest"
    if [ -z "$ppid" ]; then
      return 1
    fi

    pid="$ppid"
  done

  return 1
}

# census_descendant_hits <root_pid> <name> [<name>...] -- the public entry point. For each
# <name>, finds candidates via `pgrep -x "$name"` (EXACT process-name match, unchanged matching
# mode -- `pgrep -f` is a NON-GOAL: a full-command-line match would hit the sampler's own command
# line and the build invocation itself). For each candidate, counts it as a hit only when
# `_census_is_descendant_of` confirms it chains up to <root_pid>. For each hit, emits one record
# to stdout:
#   <name> pid=<pid> ppid=<immediate_parent_pid> cmdline=<space-joined argv>
# so a hit is attributable (name, matched pid, its immediate parent, and its command line) from
# the emitted record alone. No output means no hit. Always returns 0 -- the caller reads the
# output, never the exit status.
census_descendant_hits() {
  local root_pid="$1"
  shift
  local name pid stat_line rest immediate_ppid cmdline

  for name in "$@"; do
    [ -n "$name" ] || continue

    while IFS= read -r pid; do
      [ -n "$pid" ] || continue

      if ! IFS= read -r stat_line < "/proc/${pid}/stat" 2>/dev/null; then
        # Vanished between pgrep and the read -- not a hit, never an error.
        continue
      fi
      rest="${stat_line##*)}"
      immediate_ppid=""
      # First field (state) is intentionally discarded -- only the second field (ppid) is needed.
      read -r _ immediate_ppid _ <<< "$rest"
      [ -n "$immediate_ppid" ] || continue

      if ! _census_is_descendant_of "$pid" "$root_pid"; then
        continue
      fi

      cmdline=""
      if [ -r "/proc/${pid}/cmdline" ]; then
        cmdline="$(tr '\0' ' ' < "/proc/${pid}/cmdline" 2>/dev/null)"
        cmdline="${cmdline% }"
      fi

      echo "${name} pid=${pid} ppid=${immediate_ppid} cmdline=${cmdline}"
    done < <(pgrep -x "$name" 2>/dev/null)
  done

  return 0
}
