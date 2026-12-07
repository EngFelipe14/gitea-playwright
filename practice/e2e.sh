#!/usr/bin/env bash
# Wrapper around `npx playwright test` for the practice instance.
#
#   practice/e2e.sh                 # all tests
#   practice/e2e.sh tests/my-e2e/   # one directory
#   practice/e2e.sh --fresh         # wipe the instance first (clean slate)
#
# Plain `npx playwright test` works as well, this script only adds the reset
# and a friendly error when the server is down.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PORT="${GITEA_PRACTICE_PORT:-3000}"

if [ "${1:-}" = "--fresh" ]; then
  "$REPO_ROOT/practice/server.sh" reset
  shift
fi

if ! curl -sf --max-time 2 "http://localhost:$PORT/" >/dev/null 2>&1; then
  echo "Gitea is not running on http://localhost:$PORT. Start it with: practice/server.sh start" >&2
  exit 1
fi

cd "$REPO_ROOT"
exec npx playwright test "$@"
