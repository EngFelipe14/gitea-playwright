#!/usr/bin/env bash
# Control the local Gitea instance used for Playwright practice.
#
#   practice/server.sh start|stop|restart|reset|status|logs
#
# reset wipes the SQLite database and all repositories, giving a clean slate
# (the e2e suite assumes a fresh instance).
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PORT="${GITEA_PRACTICE_PORT:-3000}"
PID_FILE="$REPO_ROOT/data/gitea-server.pid"
LOG_FILE="$REPO_ROOT/data/gitea-server.log"

E2E_USER="e2e-admin"
E2E_PASSWORD="password"
E2E_EMAIL="e2e-admin@e2e.gitea.com"

export GITEA_WORK_DIR="$REPO_ROOT"
export GITEA_TEST_E2E=true

app_ini() { printf '%s/custom/conf/app.ini' "$REPO_ROOT"; }

install_config() {
  mkdir -p "$REPO_ROOT/custom/conf"
  cp "$REPO_ROOT/practice/app.ini" "$(app_ini)"
}

server_pid() {
  [ -f "$PID_FILE" ] || return 1
  local pid
  pid="$(cat "$PID_FILE")"
  kill -0 "$pid" 2>/dev/null || return 1
  printf '%s' "$pid"
}

wait_ready() {
  local i
  for i in $(seq 1 90); do
    if curl -sf --max-time 2 "http://localhost:$PORT/" >/dev/null 2>&1; then
      return 0
    fi
    sleep 1
  done
  return 1
}

ensure_admin() {
  if "$REPO_ROOT/gitea" admin user list --admin 2>/dev/null | grep -q "$E2E_USER"; then
    return 0
  fi
  "$REPO_ROOT/gitea" admin user create \
    --username "$E2E_USER" \
    --password "$E2E_PASSWORD" \
    --email "$E2E_EMAIL" \
    --must-change-password=false \
    --admin >/dev/null
}

do_start() {
  if server_pid >/dev/null; then
    echo "Gitea already running (pid $(server_pid))."
    return 0
  fi
  install_config
  mkdir -p "$REPO_ROOT/data"

  # The web server holds the database lock, so the schema and the admin user
  # must be prepared while nothing else is running.
  "$REPO_ROOT/gitea" migrate >/dev/null 2>&1 || true
  ensure_admin

  : >"$LOG_FILE"
  setsid --fork bash -c 'echo $$ >"$1"; exec ./gitea web' _ "$PID_FILE" \
    >>"$LOG_FILE" 2>&1 </dev/null
  if ! wait_ready; then
    echo "Gitea failed to become ready. Last log lines:" >&2
    tail -30 "$LOG_FILE" >&2
    exit 1
  fi
  echo "Gitea ready at http://localhost:$PORT (pid $(server_pid))."
  echo "Admin: $E2E_USER / $E2E_PASSWORD"
}

do_stop() {
  local pid
  if ! pid="$(server_pid)"; then
    echo "Gitea not running."
    rm -f "$PID_FILE"
    return 0
  fi
  kill "$pid" 2>/dev/null || true
  for _ in $(seq 1 15); do
    kill -0 "$pid" 2>/dev/null || break
    sleep 1
  done
  kill -9 "$pid" 2>/dev/null || true
  rm -f "$PID_FILE"
  echo "Gitea stopped."
}

do_status() {
  if pid="$(server_pid)"; then
    echo "Gitea running (pid $pid) at http://localhost:$PORT"
  else
    echo "Gitea not running."
    return 1
  fi
}

do_reset() {
  do_stop
  rm -rf "$REPO_ROOT/data/gitea.db" "$REPO_ROOT/data/gitea" "$REPO_ROOT/data/ssh"
  echo "Database and repositories wiped."
  do_start
}

case "${1:-start}" in
  start) do_start ;;
  stop) do_stop ;;
  restart)
    do_stop
    do_start
    ;;
  reset) do_reset ;;
  status) do_status ;;
  logs) tail -f "$LOG_FILE" ;;
  *)
    echo "usage: $0 {start|stop|restart|reset|status|logs}" >&2
    exit 2
    ;;
esac
