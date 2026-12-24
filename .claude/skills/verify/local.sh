#!/usr/bin/env bash
# Runs this site on this computer, for .claude/skills/verify.
#   local.sh start | get PATH | loopback | status | logs | stop
#
# Everything listens on 127.0.0.1 only. The app starts from an empty environment
# and every name found in a .env file is set to empty, so no real key is used.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
STATE="$ROOT/node_modules/.verify" # ignored by git, and not cleared by next dev
PORT="${PORT:-3175}" URL="http://localhost:${PORT:-3175}"

die() { echo "$*" >&2; exit 1; }
port_busy() { lsof -nP -iTCP:"$1" -sTCP:LISTEN >/dev/null 2>&1; }

app_env() { # prints NAME=value lines
  cat "$ROOT"/.env* 2>/dev/null | sed -nE 's/^[# ]*(export )?([A-Z][A-Z0-9_]+)=.*/\2=/p' | sort -u
  cat <<VARS
NEXT_TELEMETRY_DISABLED=1
NODE_OPTIONS=--dns-result-order=ipv4first
VARS
}

wait_for() {
  local end=$((SECONDS + 180))
  while [ "$SECONDS" -lt "$end" ]; do
    [ "$(curl -s -o /dev/null -m 60 -w '%{http_code}' "$1")" = 200 ] && return
    sleep 1
  done
  echo "No answer from $1" >&2; return 1
}

start() {
  [ -d "$ROOT/node_modules/next" ] || die "Install first: pnpm install --frozen-lockfile --ignore-scripts"
  [ -d "$STATE" ] && die "Already started, or a run was not stopped: $0 stop"
  port_busy "$PORT" && die "Port $PORT is in use. Choose another with PORT."
  mkdir -p "$STATE"; chmod 700 "$STATE"
  # EXIT, not ERR: a command that fails inside a function, and Ctrl-C, stop everything too.
  trap 'echo "Start failed, stopping." >&2; tail -n 15 "$STATE"/*.log 2>/dev/null >&2 || true; stop; exit 1' EXIT
  trap 'exit 1' INT TERM
  [ -e "$ROOT/AGENTS.md" ] || touch "$STATE/remove-agents-md" # next dev writes this file
  local vars=() line
  while IFS= read -r line; do vars+=("$line"); done < <(app_env)
  # Not -H 127.0.0.1: the language rewrite then redirects "/" to itself for ever.
  # With ipv4first, localhost is 127.0.0.1 and nothing else; loopback proves it.
  (cd "$ROOT" && exec env -i PATH="$PATH" HOME="$HOME" "${vars[@]}" \
    perl -e 'setpgrp(0,0); exec @ARGV or die' node_modules/.bin/next dev -H localhost -p "$PORT" >"$STATE/web.log" 2>&1 </dev/null) &
  echo $! >"$STATE/web.pid"
  wait_for "$URL/docs"
  trap - EXIT INT TERM
  echo "Ready: $URL"
}

# Status line on stderr, HTML on stdout.
get() { curl -sS -m 120 -w '%{stderr}%{http_code} %{redirect_url}\n' "$URL$1"; }

# Proves that nothing is reachable from the network.
loopback() {
  local ip bad=0
  lsof -nP -iTCP:"$PORT" -sTCP:LISTEN | awk 'NR>1{print $1, $9}' | sort -u
  lsof -nP -iTCP:"$PORT" -sTCP:LISTEN | awk 'NR>1 && $9 !~ /^127\.0\.0\.1:/{f=1} END{exit !f}' && bad=1
  ip="$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || true)"
  [ -n "$ip" ] || echo "No LAN address: only the listening addresses were checked"
  [ -n "$ip" ] && curl -s -o /dev/null -m 5 "http://$ip:$PORT/" && { echo "Port $PORT answers on the LAN address" >&2; bad=1; }
  [ "$bad" = 0 ] && echo "Only 127.0.0.1"
}

status() {
  [ -f "$STATE/web.pid" ] || { echo "not running"; return; }
  if kill -0 "$(cat "$STATE/web.pid")" 2>/dev/null; then echo "web running"; else echo "web STOPPED"; fi
}

stop() {
  local pid
  if [ -f "$STATE/web.pid" ]; then
    pid="$(cat "$STATE/web.pid")"
    kill -TERM -- "-$pid" 2>/dev/null || true
    for _ in $(seq 20); do kill -0 -- "-$pid" 2>/dev/null || break; sleep 0.5; done
    kill -KILL -- "-$pid" 2>/dev/null || true
  fi
  [ -f "$STATE/remove-agents-md" ] && rm -f "$ROOT/AGENTS.md"
  rm -rf "$STATE"
  port_busy "$PORT" && echo "Port $PORT is still in use" >&2
  echo "Stopped"
}

case "${1:-}" in
  start | get | loopback | status | stop) "$@" ;;
  logs) tail -n 40 "$STATE"/*.log ;;
  *) sed -n '2,4p' "$0"; exit 1 ;;
esac
