#!/usr/bin/env bash
# solver-offload-notify-lib.sh - One fire-and-forget desktop-notification seam for the solver
# extension's cloud offload transport. The standing sweep (solver-offload-sweep.sh) is its one
# caller: a machine destroyed, a machine left up, and a fetch that failed are all announcements,
# never action prompts, so this deliberately stays the PLAIN fire-and-forget form -- never
# claude-refresh.sh's detached `systemd-run ... --wait -A` variant, which exists for a kill
# decision that needs a human's answer before it can proceed. Nothing here ever blocks its
# caller or needs one.
#
# Sourced only, never executed directly. Sets no shell options. Never calls exit. Internal names
# are prefixed with _offload_notify and unset before return, following the sibling-library
# discipline the other scripts/lib/*.sh files in this extension declare in their own headers.

# offload_notify <urgency> <title> <body> -- probes for notify-send (the have_notify_send pattern
# from agent-system/extensions/core/scripts/claude-refresh.sh); when absent, writes one
# explanatory line to stderr and returns 0. When present, calls notify-send with the given
# urgency/title/body and returns 0 REGARDLESS of notify-send's own exit status -- a desktop
# notification that silently fails to display (no session bus, a locked screen, a disabled
# notification daemon) must never fail or block the caller that announced it.
offload_notify() {
  local _offload_notify_urgency="$1" _offload_notify_title="$2" _offload_notify_body="$3"
  if ! command -v notify-send >/dev/null 2>&1; then
    echo "[NOTIFY] (notify-send unavailable, log-only) ${_offload_notify_title}: ${_offload_notify_body}" >&2
    unset _offload_notify_urgency _offload_notify_title _offload_notify_body
    return 0
  fi
  notify-send -a solver-offload -u "$_offload_notify_urgency" -t 10000 \
    "$_offload_notify_title" "$_offload_notify_body" >/dev/null 2>&1
  unset _offload_notify_urgency _offload_notify_title _offload_notify_body
  return 0
}
