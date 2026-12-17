#!/usr/bin/env bash
# solver-offload-memwatch-lib.sh - The remote memory/swap sample-stream contract: the snippet
# that WRITES the stream (memwatch_sampler_snippet) and the verdict that READS it
# (memwatch_thrash_verdict), kept in one file because they are two halves of one format --
# a caller must never derive a bespoke sampler or a bespoke verdict against the same stream.
#
# This file follows the sibling-library discipline already stated in
# solver-offload-remote-lib.sh's header: sourced only, never executed directly; sets no shell
# options of its own; never calls `exit` (functions below `return` a status instead).
#
# STREAM FORMAT: five whitespace-separated columns per line, in this fixed order:
#   1. epoch              (seconds, integer)
#   2. MemAvailable_KB    (from /proc/meminfo, integer)
#   3. SwapFree_KB        (from /proc/meminfo, integer)
#   4. memory.current     (bytes, from the batch's own cgroup; "-" when no cgroup path is given)
#   5. memory.swap.current (bytes, from the batch's own cgroup; "-" when no cgroup path is given)
# Columns 1-3 are written FIRST, in that exact order, so that the two historical fixture logs
# (tests/fixtures/offload/mem-ph8-clean.log, tests/fixtures/offload/mem-ph9-thrash.log -- both
# plain three-column `epoch MemAvailable_KB SwapFree_KB` at a 10-second cadence, copied verbatim
# from the two incident runs) are interchangeable input to memwatch_thrash_verdict with any live
# five-column stream a running sampler produces: the verdict below reads only columns 1-3 and
# never requires columns 4-5 to be present.
#
# THRASHING THRESHOLD DERIVATION. Defaults: avail_kb_threshold=1048576 (1 GiB), swapfree_kb_threshold
# =20971520 (20 GiB), sustain_s=900. Recomputed directly from the two copied fixtures by this
# library's own memwatch_thrash_verdict (never read by eye, never carried from the plan's prose
# estimate, per this phase's own Scope Hypothesis obligation):
#   - mem-ph8-clean.log (589 samples, the seven-target run with no failure): the longest
#     unbroken run of samples simultaneously satisfying MemAvailable<1GiB AND SwapFree<20GiB is
#     50 seconds.
#   - mem-ph9-thrash.log (5395 samples, the run holding the six-hour concurrent-checker batch):
#     the longest such unbroken run is 7704 seconds.
#   900s therefore sits ~18x above the clean run's worst sustained AND-run and ~8.6x below the
#   thrashing run's worst sustained AND-run -- comfortable margins on both sides, stated as
#   margins and not as a tuned fit. (The task description's own prose estimate of "150s/90s" and
#   "4210s/7630s" was for the two conditions read SEPARATELY rather than combined by AND, and/or
#   for a sub-window of the thrashing run rather than its whole file; the combined-AND, whole-file
#   figures above are what this library's test suite actually asserts and what the defaults above
#   are derived from.)
#
# THE CPU-LOW CLAUSE IS NOT VALIDATED HERE. The task description's thrashing test names three
# conditions: "memory exhausted, swap in heavy use and CPU low for a stated time". This library
# decides on the first two only. Neither historical log carries a CPU time series: the thrashing
# run (mem-ph9-thrash.log) holds exactly one hand-read `/proc/loadavg` sample
# (`3.17 3.20 3.18`, recorded near the end of the run) and the clean run holds none at all.
# memwatch_sampler_snippet below still emits cgroup-derived memory columns for future
# corroboration of a CPU series, but memwatch_thrash_verdict decides on sustained memory-and-swap
# exhaustion alone; this header states that plainly rather than implying a three-clause test was
# checked.

# memwatch_sampler_snippet <out_path> <cadence_s> [cgroup_path] -- echoes the shell text for a
# backgrounded sampler loop that appends one five-column line (see STREAM FORMAT above) to
# <out_path> every <cadence_s> seconds, forever (the caller kills it by PID -- the snippet also
# writes its own background PID to "<out_path>.pid" so the caller can stop it without a
# command-line match). With no <cgroup_path> given, columns 4-5 are the literal string "-";
# with one given, columns 4-5 are read from "<cgroup_path>/memory.current" and
# "<cgroup_path>/memory.swap.current" each tick, falling back to "-" for that tick if either
# file is unreadable (a cgroup can disappear between ticks on a stop race).
memwatch_sampler_snippet() {
  local out_path="$1" cadence_s="$2" cgroup_path="${3:-}"
  local mem4_expr mem5_expr
  if [ -n "$cgroup_path" ]; then
    mem4_expr="\$(cat '${cgroup_path}/memory.current' 2>/dev/null || echo -)"
    mem5_expr="\$(cat '${cgroup_path}/memory.swap.current' 2>/dev/null || echo -)"
  else
    mem4_expr="-"
    mem5_expr="-"
  fi
  printf '( while true; do echo "$(date +%%s) $(awk '"'"'/^MemAvailable:/{print $2}'"'"' /proc/meminfo) $(awk '"'"'/^SwapFree:/{print $2}'"'"' /proc/meminfo) %s %s" >> %s; sleep %s; done & echo $! > %s.pid ) ' \
    "$mem4_expr" "$mem5_expr" "$out_path" "$cadence_s" "$out_path"
}

# memwatch_thrash_verdict <sample_file> [avail_kb_threshold] [swapfree_kb_threshold] [sustain_s]
# -- reads columns 1-3 of <sample_file> (any further columns are ignored, so a five-column live
# stream and a three-column historical fixture are both valid input) and computes the longest
# unbroken run of consecutive lines simultaneously satisfying
# `MemAvailable_KB < avail_kb_threshold` AND `SwapFree_KB < swapfree_kb_threshold`, where the
# run's duration is its last sample's epoch minus its first sample's epoch. Defaults:
# avail_kb_threshold=1048576, swapfree_kb_threshold=20971520, sustain_s=900 (see header for the
# derivation). Prints one line, `THRASHING ...` or `NOT-THRASHING ...`, naming the computed
# longest-run duration and the thresholds used, then returns:
#   0 - thrashing (longest run >= sustain_s)
#   1 - not thrashing (longest run < sustain_s, including a well-formed file with no run at all)
#   2 - malformed or empty <sample_file> (missing, unreadable, or zero data lines) -- reported as
#       "not thrashing" on stdout (never a crash), distinguished from status 1 only by this
#       return code, since a caller that only checks "did it fire" should treat 1 and 2 alike.
memwatch_thrash_verdict() {
  local sample_file="$1"
  local avail_threshold="${2:-1048576}"
  local swap_threshold="${3:-20971520}"
  local sustain_s="${4:-900}"
  if [ -z "$sample_file" ] || [ ! -f "$sample_file" ] || [ ! -s "$sample_file" ]; then
    echo "NOT-THRASHING longest_run_s=0 threshold_s=${sustain_s} reason=sample_file_missing_or_empty (${sample_file})"
    return 2
  fi
  local result
  result="$(awk -v avail="$avail_threshold" -v swap="$swap_threshold" '
    BEGIN { best = 0; run_start = ""; last = ""; lines = 0 }
    {
      if (NF < 3) next
      if ($1 !~ /^[0-9]+$/ || $2 !~ /^-?[0-9]+$/ || $3 !~ /^-?[0-9]+$/) next
      lines++
      cond = ($2 + 0 < avail && $3 + 0 < swap) ? 1 : 0
      if (cond) {
        if (run_start == "") run_start = $1
        last = $1
      } else {
        if (run_start != "") {
          dur = last - run_start
          if (dur > best) best = dur
        }
        run_start = ""
      }
    }
    END {
      if (run_start != "") {
        dur = last - run_start
        if (dur > best) best = dur
      }
      print best, lines
    }
  ' "$sample_file")"
  local best lines
  best="$(awk '{print $1}' <<<"$result")"
  lines="$(awk '{print $2}' <<<"$result")"
  if [ -z "$lines" ] || [ "$lines" -eq 0 ]; then
    echo "NOT-THRASHING longest_run_s=0 threshold_s=${sustain_s} reason=sample_file_has_no_valid_data_lines (${sample_file})"
    return 2
  fi
  if [ "$best" -ge "$sustain_s" ]; then
    echo "THRASHING longest_run_s=${best} threshold_s=${sustain_s} avail_threshold_kb=${avail_threshold} swap_threshold_kb=${swap_threshold}"
    return 0
  fi
  echo "NOT-THRASHING longest_run_s=${best} threshold_s=${sustain_s} avail_threshold_kb=${avail_threshold} swap_threshold_kb=${swap_threshold}"
  return 1
}

# memwatch_measure_batch <unit_or_empty> <sample_file> <out_file> -- writes a normalized
# key=value measurement file for one batch, called on the REMOTE (this is why this library is
# copied to and sourced on the remote, alongside the existing guard-library copy -- `systemctl`
# and /proc/meminfo are both remote-only inputs). Two measurement sources, attributed explicitly
# so a reader never mistakes one for the other:
#
#   cgroup-peak (<unit_or_empty> given AND both its MemoryPeak and MemorySwapPeak properties
#   read back non-empty, not the literal "[not set]", and not "infinity"): a kernel-maintained
#   high-water mark for the unit's own cgroup AS A WHOLE, already in bytes -- the most accurate
#   figure available, but attributable only to the batch's cgroup, never to a single process or
#   module inside it.
#
#   sampler-min (<unit_or_empty> empty -- the fallback containment path never created a unit --
#   or the cgroup properties could not be read): derived from <sample_file>'s own minimum
#   MemAvailable_KB/SwapFree_KB (columns 2-3) against this machine's current MemTotal/SwapTotal,
#   converted to bytes. This is a SAMPLED maximum at whatever cadence <sample_file> was written
#   at (10s in this extension's own callers) and can miss a shorter spike; it is also
#   machine-wide, not cgroup-scoped, so pressure from OUTSIDE this batch is attributed to it on
#   this path -- a strictly worse attribution than cgroup-peak's, which is why cgroup-peak is
#   always preferred when it is actually readable.
#
# Writes exactly four lines to <out_file>: source=, peak_mem_bytes=, peak_swap_bytes=, result=
# (the unit's own systemd Result when read; empty otherwise). Never exits, always returns 0 --
# a best-effort measurement, matching this library's own sibling-discipline header.
memwatch_measure_batch() {
  local unit="$1" sample_file="$2" out_file="$3"
  local peak_mem="" peak_swap="" result="" source="sampler-min"
  if [ -n "$unit" ]; then
    peak_mem="$(systemctl show "$unit" --property=MemoryPeak --value 2>/dev/null)"
    peak_swap="$(systemctl show "$unit" --property=MemorySwapPeak --value 2>/dev/null)"
    result="$(systemctl show "$unit" --property=Result --value 2>/dev/null)"
    case "$peak_mem" in ''|'[not set]'|infinity) peak_mem="" ;; esac
    case "$peak_swap" in ''|'[not set]'|infinity) peak_swap="" ;; esac
  fi
  if [ -n "$peak_mem" ] && [ -n "$peak_swap" ]; then
    source="cgroup-peak"
  else
    local mem_total_kb swap_total_kb min_avail_kb min_swap_kb
    mem_total_kb="$(awk '/^MemTotal:/{print $2}' /proc/meminfo 2>/dev/null)"
    swap_total_kb="$(awk '/^SwapTotal:/{print $2}' /proc/meminfo 2>/dev/null)"
    min_avail_kb="$(awk '{if (NF>=2 && ($2+0==$2)) { if (!seen || $2<m) { m=$2; seen=1 } } } END { print (seen ? m : 0) }' "$sample_file" 2>/dev/null)"
    min_swap_kb="$(awk '{if (NF>=3 && ($3+0==$3)) { if (!seen || $3<m) { m=$3; seen=1 } } } END { print (seen ? m : 0) }' "$sample_file" 2>/dev/null)"
    mem_total_kb="${mem_total_kb:-0}"; swap_total_kb="${swap_total_kb:-0}"
    min_avail_kb="${min_avail_kb:-0}"; min_swap_kb="${min_swap_kb:-0}"
    peak_mem=$(( (mem_total_kb - min_avail_kb) * 1024 ))
    peak_swap=$(( (swap_total_kb - min_swap_kb) * 1024 ))
    [ "$peak_mem" -lt 0 ] && peak_mem=0
    [ "$peak_swap" -lt 0 ] && peak_swap=0
    source="sampler-min"
  fi
  {
    echo "source=${source}"
    echo "peak_mem_bytes=${peak_mem}"
    echo "peak_swap_bytes=${peak_swap}"
    echo "result=${result}"
  } > "$out_file" 2>/dev/null
  return 0
}
