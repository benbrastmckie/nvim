#!/usr/bin/env bash
# install-solver-offload-sweep-timer.sh - Installs the solver extension's standing-sweep
# systemd user timer, modelled on agent-system/extensions/core/scripts/install-systemd-timer.sh.
# User-level only (systemctl --user, never sudo -- this environment denies it).
#
# Usage: install-solver-offload-sweep-timer.sh [--uninstall] [--status] [--help]
#
# Install (no flag) generates the .service unit from this extension's own tracked template
# (systemd/solver-offload-sweep.service, with its __SWEEP_SCRIPT_PATH__ placeholder resolved to
# this installation's absolute solver-offload-sweep.sh path), copies the .timer unit verbatim
# from the same directory, and reloads the user systemd daemon. It does NOT enable or start the
# timer -- that is a deliberate owner-taken step (printed as the next command to run), kept
# separate from installation itself: writing the unit files is reversible and inert; enabling
# the timer is the step that actually starts the standing sweep running.
#
# The destroying action itself is a SEPARATE switch entirely: sweep_destroy_enabled in the
# solver extension's offload-policy.json, an edit only the owner makes. Enabling this timer
# alone never destroys anything -- it only starts the sweep's own read/classify/notify/report
# pass running on a schedule, in report-only mode until that policy field is also flipped.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SYSTEMD_DIR="$(dirname "$SCRIPT_DIR")/systemd"
SWEEP_SCRIPT="${SCRIPT_DIR}/solver-offload-sweep.sh"

USER_SYSTEMD_DIR="${HOME}/.config/systemd/user"
SERVICE_NAME="solver-offload-sweep.service"
TIMER_NAME="solver-offload-sweep.timer"

usage() {
  cat <<EOF
Usage: $(basename "$0") [--uninstall] [--status] [--help]

Install (no flag):
  Generates ${USER_SYSTEMD_DIR}/${SERVICE_NAME} from this extension's own template, copies
  ${USER_SYSTEMD_DIR}/${TIMER_NAME} verbatim, and runs 'systemctl --user daemon-reload'. Does
  NOT enable or start the timer -- run the printed command yourself when ready.

--uninstall   Stop and disable the timer (if active), remove both unit files, daemon-reload.
              Idempotent: safe to run even if nothing was ever installed.
--status      Report whether the timer is installed/active. Exits 0 even when no user systemd
              session is available (reports that fact instead of failing).
--help        Show this message and exit 0.
EOF
}

MODE="install"
for arg in "$@"; do
  case "$arg" in
    --uninstall) MODE="uninstall" ;;
    --status) MODE="status" ;;
    --help|-h) usage; exit 0 ;;
    *) echo "Error: unknown option: $arg" >&2; usage >&2; exit 2 ;;
  esac
done

have_user_systemd() {
  command -v systemctl >/dev/null 2>&1 && systemctl --user status >/dev/null 2>&1
}

show_status() {
  echo "Solver Offload Sweep Timer Status"
  echo "=================================="
  echo ""
  if ! have_user_systemd; then
    echo "No active user systemd session is available on this machine (or systemctl is not"
    echo "installed) -- the timer cannot be reported on or installed here."
    return 0
  fi
  if systemctl --user is-active "$TIMER_NAME" >/dev/null 2>&1; then
    echo "Timer: ACTIVE"
    echo ""
    systemctl --user status "$TIMER_NAME" --no-pager 2>/dev/null || true
    echo ""
    echo "Next run:"
    systemctl --user list-timers "$TIMER_NAME" --no-pager 2>/dev/null || true
  elif [ -f "${USER_SYSTEMD_DIR}/${TIMER_NAME}" ]; then
    echo "Timer: INSTALLED but not enabled/started"
    echo "Run 'systemctl --user enable --now ${TIMER_NAME}' to start it."
  else
    echo "Timer: NOT INSTALLED"
    echo "Run '$(basename "$0")' to install it."
  fi
}

install_timer() {
  if ! have_user_systemd; then
    echo "Error: no active user systemd session is available (or systemctl is not installed)." >&2
    echo "Make sure you are running this from a real login session, not a container without one." >&2
    exit 1
  fi

  local template="${SYSTEMD_DIR}/${SERVICE_NAME}"
  local timer_src="${SYSTEMD_DIR}/${TIMER_NAME}"
  [ -f "$template" ] || { echo "Error: expected template at ${template}" >&2; exit 2; }
  [ -f "$timer_src" ] || { echo "Error: expected timer unit at ${timer_src}" >&2; exit 2; }

  mkdir -p "$USER_SYSTEMD_DIR"

  sed "s#__SWEEP_SCRIPT_PATH__#${SWEEP_SCRIPT}#" "$template" > "${USER_SYSTEMD_DIR}/${SERVICE_NAME}"
  cp "$timer_src" "${USER_SYSTEMD_DIR}/${TIMER_NAME}"

  systemctl --user daemon-reload

  echo "Installed ${SERVICE_NAME} and ${TIMER_NAME} into ${USER_SYSTEMD_DIR}."
  echo ""
  echo "The timer is NOT yet enabled or started. The destroying action is also still off by"
  echo "default (sweep_destroy_enabled in offload-policy.json) regardless of whether the timer"
  echo "runs -- enabling the timer alone only starts the sweep's report-only pass on a schedule."
  echo ""
  echo "To start the standing sweep running (report-only until the policy field is also"
  echo "flipped):"
  echo "  systemctl --user enable --now ${TIMER_NAME}"
  echo ""
  echo "Other commands:"
  echo "  Check status:    systemctl --user status ${TIMER_NAME}"
  echo "  View logs:       journalctl --user -u ${SERVICE_NAME}"
  echo "  Stop timer:      systemctl --user stop ${TIMER_NAME}"
  echo "  Disable timer:   systemctl --user disable ${TIMER_NAME}"
  echo "  Run one pass now: systemctl --user start ${SERVICE_NAME}"
}

uninstall_timer() {
  if have_user_systemd; then
    systemctl --user stop "$TIMER_NAME" 2>/dev/null || true
    systemctl --user disable "$TIMER_NAME" 2>/dev/null || true
  fi
  rm -f "${USER_SYSTEMD_DIR}/${SERVICE_NAME}" "${USER_SYSTEMD_DIR}/${TIMER_NAME}"
  if have_user_systemd; then
    systemctl --user daemon-reload 2>/dev/null || true
  fi
  echo "Uninstalled ${SERVICE_NAME} and ${TIMER_NAME} (idempotent -- a no-op if nothing was installed)."
}

case "$MODE" in
  status) show_status ;;
  uninstall) uninstall_timer ;;
  install) install_timer ;;
esac
