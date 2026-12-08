#!/bin/bash
# Run a localhost dev server as a user LaunchAgent so it outlives the agent shell.
set -euo pipefail

PREFIX="com.persistent-localhost"
DOMAIN="gui/$(/usr/bin/id -u)"
AGENTS="${HOME}/Library/LaunchAgents"
LOGS="${HOME}/Library/Logs/persistent-localhost"
STATES="${HOME}/Library/Application Support/persistent-localhost"
PLISTS="${STATES}/plists"
SELF="$(cd "$(/usr/bin/dirname "$0")" && pwd)/$(/usr/bin/basename "$0")"

BREAKER_MAX=5
BREAKER_WINDOW=600
LOG_TRIM_THRESHOLD=2097152
LOG_KEEP_BYTES=1048576

usage() {
  cat <<'EOF'
Usage:
  persistent-localhost.sh start --name NAME --cmd "COMMAND" [--port N] [--dir DIR] [--env K=V]... [--watch] [--autostart]
  persistent-localhost.sh stop NAME [--keep-log]
  persistent-localhost.sh restart NAME
  persistent-localhost.sh status NAME
  persistent-localhost.sh logs NAME [LINES]
  persistent-localhost.sh list

--autostart writes the plist to ~/Library/LaunchAgents so it starts on login.
By default, plists are stored outside ~/Library/LaunchAgents and stay off after reboot.
--watch wraps COMMAND in `watchexec -r` (restart on file change). Never combine
with a framework that already reloads (flask --debug, vite, nodemon, uvicorn --reload).
EOF
}

die() { echo "ERROR=$*" >&2; exit 1; }
label() { echo "${PREFIX}.$1"; }
plist_autostart() { echo "${AGENTS}/$(label "$1").plist"; }
plist_session() { echo "${PLISTS}/$(label "$1").plist"; }
plist_for() {
  if [[ -f "$(plist_autostart "$1")" ]]; then echo "$(plist_autostart "$1")"
  elif [[ -f "$(plist_session "$1")" ]]; then echo "$(plist_session "$1")"
  else state_value "$1" PLIST; fi
}
logfile() { echo "${LOGS}/$1.log"; }
statefile() { echo "${STATES}/$1.state"; }
cmdfile() { echo "${STATES}/$1.cmd"; }
startsfile() { echo "${STATES}/$1.starts"; }
service() { echo "${DOMAIN}/$(label "$1")"; }
state_value() { /usr/bin/awk -F= -v k="$2" '$1==k{sub(/^[^=]*=/,"");print;exit}' "$(statefile "$1")" 2>/dev/null || true; }
service_pid() { /bin/launchctl print "$(service "$1")" 2>/dev/null | /usr/bin/awk '$1=="pid"&&$2=="="{print $3;exit}'; }
port_owner() { /usr/sbin/lsof -nP -iTCP:"$1" -sTCP:LISTEN -t 2>/dev/null | /usr/bin/head -1; }
pid_ppid() { /bin/ps -o ppid= -p "$1" 2>/dev/null | /usr/bin/tr -d ' '; }
pid_cwd() { /usr/sbin/lsof -a -p "$1" -d cwd -Fn 2>/dev/null | /usr/bin/awk '/^n/{print substr($0,2);exit}'; }
xml() { /usr/bin/sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' <<<"$1"; }

set_state_key() {
  local sf key val tmp
  sf="$(statefile "$1")"; key="$2"; val="$3"
  [[ -f "$sf" ]] || return 0
  tmp=$(/usr/bin/mktemp "${STATES}/.state.XXXXXX")
  /usr/bin/awk -F= -v k="$key" '$1!=k' "$sf" > "$tmp"
  [[ -n "$val" ]] && printf '%s=%s\n' "$key" "$val" >> "$tmp"
  /bin/mv -f "$tmp" "$sf"
}

trim_log_inplace() {
  local log="$1" max_bytes="$2" keep_bytes="$3" size tmp
  [[ -f "$log" ]] || return 0
  size=$(/usr/bin/stat -f%z "$log" 2>/dev/null || echo 0)
  if (( size > max_bytes )); then
    tmp=$(/usr/bin/mktemp "${TMPDIR:-/tmp}/pl-trim.XXXXXX")
    if /usr/bin/tail -c "$keep_bytes" "$log" > "$tmp" 2>/dev/null; then
      /bin/cat "$tmp" > "$log" 2>/dev/null || true
    fi
    /bin/rm -f "$tmp"
  fi
}

bootout() {
  /bin/launchctl print "$(service "$1")" >/dev/null 2>&1 && /bin/launchctl bootout "$(service "$1")" >/dev/null 2>&1 || true
}

# Same app on the port: our own label, or a stray process with the same working dir. Replace it.
# Different app: leave it alone and move to the next free port.
resolve_port() {
  local name="$1" port="$2" dir="$3" owner
  while owner=$(port_owner "$port"); [[ -n "$owner" ]]; do
    if [[ "$owner" == "$(service_pid "$name")" || "$(pid_ppid "$owner")" == "$(service_pid "$name")" || "$(pid_cwd "$owner")" == "$dir" ]]; then
      echo "NOTE=replacing old instance PID ${owner} on port ${port}" >&2
      bootout "$name"; kill "$owner" 2>/dev/null || true; /bin/sleep 1
    else
      echo "NOTE=port ${port} is used by another app (PID ${owner}), trying $((port + 1))" >&2
      port=$((port + 1))
    fi
  done
  echo "$port"
}

write_plist() {
  local name="$1" target="$2" dir="$3" port="$4"; shift 4
  local env_entries="" kv
  for kv in "$@"; do
    env_entries+="    <key>$(xml "${kv%%=*}")</key><string>$(xml "${kv#*=}")</string>
"
  done
  /bin/mkdir -p "$AGENTS" "$LOGS" "$STATES" "$PLISTS"
  cat >"$target" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$(label "$name")</string>
  <key>ProgramArguments</key><array><string>$(xml "$SELF")</string><string>_run</string><string>$(xml "$name")</string></array>
  <key>WorkingDirectory</key><string>$(xml "$dir")</string>
  <key>EnvironmentVariables</key><dict>
    <key>PATH</key><string>$(xml "$PATH")</string>
    <key>PORT</key><string>${port}</string>
${env_entries}  </dict>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
  <key>ThrottleInterval</key><integer>5</integer>
  <key>StandardOutPath</key><string>$(xml "$(logfile "$name")")</string>
  <key>StandardErrorPath</key><string>$(xml "$(logfile "$name")")</string>
</dict></plist>
EOF
}

# Internal launcher invoked by launchd. Enforces the crash-loop circuit breaker
# (exits 0 after BREAKER_MAX crashes in BREAKER_WINDOW seconds so launchd stops)
# and trims oversized logs in-place on relaunch before exec'ing the real command.
cmd_run() {
  local name="$1" cf sf now cutoff count=0 ts kept="" cmd
  cf="$(cmdfile "$name")"
  sf="$(startsfile "$name")"
  if [[ ! -f "$cf" ]]; then
    echo "[persistent-localhost] missing command file for ${name}; stopping." >&2
    exit 0
  fi

  trim_log_inplace "$(logfile "$name")" "$LOG_TRIM_THRESHOLD" "$LOG_KEEP_BYTES"

  now=$(/bin/date +%s)
  cutoff=$((now - BREAKER_WINDOW))
  if [[ -f "$sf" ]]; then
    while IFS= read -r ts; do
      if [[ "$ts" =~ ^[0-9]+$ ]] && (( ts >= cutoff )); then
        kept+="${ts}"$'\n'
        count=$((count + 1))
      fi
    done < "$sf"
  fi

  if (( count >= BREAKER_MAX )); then
    local reason
    reason="$(/bin/date '+%Y-%m-%d %H:%M:%S') (${count} crashes in ${BREAKER_WINDOW}s)"
    echo "[persistent-localhost] CIRCUIT BREAKER TRIPPED for ${name}: ${reason}. Stopping restarts." >&2
    set_state_key "$name" TRIPPED "$reason"
    exit 0
  fi

  printf '%s%s\n' "$kept" "$now" > "$sf"
  cmd=$(/bin/cat "$cf")
  exec /bin/bash -c "$cmd"
}

cmd_start() {
  local name="" cmd="" port="" dir="$PWD" watch=0 autostart=0 envs=() target other
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --name) name="$2"; shift 2 ;;
      --cmd) cmd="$2"; shift 2 ;;
      --port) port="$2"; shift 2 ;;
      --dir) dir="$(cd "$2" && pwd)"; shift 2 ;;
      --env) envs+=("$2"); shift 2 ;;
      --watch) watch=1; shift ;;
      --autostart) autostart=1; shift ;;
      *) die "unknown option $1" ;;
    esac
  done
  [[ "$name" =~ ^[A-Za-z0-9._-]+$ ]] || die "--name must be letters, digits, dot, dash, underscore"
  [[ -n "$cmd" ]] || die "--cmd is required"
  [[ -z "$port" || "$port" =~ ^[0-9]+$ ]] || die "--port must be a number"
  if (( watch )); then
    command -v watchexec >/dev/null || die "--watch needs watchexec: brew install watchexec"
    cmd="watchexec -r -w . -- ${cmd}"
  fi
  [[ -n "$port" ]] && port=$(resolve_port "$name" "$port" "$dir")
  bootout "$name"
  if (( autostart )); then
    target="$(plist_autostart "$name")"; other="$(plist_session "$name")"
  else
    target="$(plist_session "$name")"; other="$(plist_autostart "$name")"
  fi
  /bin/rm -f "$other" "$(startsfile "$name")"
  /bin/mkdir -p "$LOGS" "$STATES" "$PLISTS"
  : > "$(logfile "$name")"
  printf '%s' "$cmd" > "$(cmdfile "$name")"
  write_plist "$name" "$target" "$dir" "$port" "${envs[@]+"${envs[@]}"}"
  printf 'NAME=%s\nCMD=%s\nDIR=%s\nPORT=%s\nPLIST=%s\nLOG=%s\nAUTOSTART=%s\nSTARTED=%s\n' \
    "$name" "$cmd" "$dir" "$port" "$target" "$(logfile "$name")" \
    "$( (( autostart )) && echo true || echo false )" \
    "$(/bin/date '+%Y-%m-%d %H:%M:%S')" >"$(statefile "$name")"
  /bin/launchctl bootstrap "$DOMAIN" "$target" || die "launchctl bootstrap failed"
  wait_ready "$name" "$port"
  cmd_status "$name"
}

# Block until the port listens (or 60s), so callers never race the server.
wait_ready() {
  local name="$1" port="$2" i tripped
  for i in $(seq 1 60); do
    tripped=$(state_value "$name" TRIPPED)
    if [[ -n "$tripped" ]]; then
      echo "STATUS=tripped (${tripped}). Last log lines:" >&2
      /usr/bin/tail -n 20 "$(logfile "$name")" >&2 || true
      exit 1
    fi
    if [[ -n "$port" ]]; then [[ -n "$(port_owner "$port")" ]] && return
    else [[ -n "$(service_pid "$name")" ]] && (( i >= 3 )) && return; fi
    /bin/sleep 1
  done
  if [[ -n "$port" ]]; then
    echo "STATUS=failed (nothing listening on port ${port} after 60s). Last log lines:" >&2
    /usr/bin/tail -n 20 "$(logfile "$name")" >&2 || true
    exit 1
  fi
}

cmd_status() {
  local name="$1" pid port tripped
  [[ -f "$(statefile "$name")" ]] || die "no server named ${name}"
  pid=$(service_pid "$name"); port=$(state_value "$name" PORT); tripped=$(state_value "$name" TRIPPED)
  if [[ -n "$pid" ]]; then echo "STATUS=running"
  elif [[ -n "$tripped" ]]; then echo "STATUS=tripped"
  else echo "STATUS=stopped"; fi
  echo "PID=${pid:-none}"
  if [[ -n "$port" ]]; then
    [[ -n "$(port_owner "$port")" ]] && echo "URL=http://localhost:${port}" || echo "URL=http://localhost:${port} (not listening)"
  fi
  /bin/cat "$(statefile "$name")"
}

cmd_stop() {
  local name="$1" keep_log=0
  [[ "${2:-}" == "--keep-log" ]] && keep_log=1
  bootout "$name"
  /bin/rm -f "$(plist_autostart "$name")" "$(plist_session "$name")" "$(statefile "$name")" "$(cmdfile "$name")" "$(startsfile "$name")"
  if (( keep_log )); then
    trim_log_inplace "$(logfile "$name")" 262144 262144
  else
    /bin/rm -f "$(logfile "$name")"
  fi
  echo "STATUS=stopped"; echo "NAME=${name}"
}

cmd_restart() {
  local name="$1" pf
  pf="$(plist_for "$name")"
  [[ -n "$pf" && -f "$pf" ]] || die "no server named ${name}"
  /bin/rm -f "$(startsfile "$name")"
  set_state_key "$name" TRIPPED ""
  if /bin/launchctl print "$(service "$name")" >/dev/null 2>&1; then
    /bin/launchctl kickstart -kp "$(service "$name")" >/dev/null || die "kickstart failed"
  else
    /bin/launchctl bootstrap "$DOMAIN" "$pf" || die "launchctl bootstrap failed"
  fi
  /bin/sleep 1
  wait_ready "$name" "$(state_value "$name" PORT)"
  cmd_status "$name"
}

cmd_list() {
  local f name status tripped
  for f in "${STATES}"/*.state; do
    [[ -f "$f" ]] || { echo "no servers"; return; }
    name=$(/usr/bin/basename "$f" .state)
    tripped=$(state_value "$name" TRIPPED)
    if [[ -n "$(service_pid "$name")" ]]; then status="running"
    elif [[ -n "$tripped" ]]; then status="tripped"
    else status="stopped"; fi
    printf '%-24s %-8s port=%-6s %s\n' "$name" "$status" \
      "$(state_value "$name" PORT)" "$(state_value "$name" DIR)"
  done
}

case "${1:-}" in
  _run) cmd_run "${2:?NAME required}" ;;
  start) shift; cmd_start "$@" ;;
  stop) cmd_stop "${2:?NAME required}" "${3:-}" ;;
  restart) cmd_restart "${2:?NAME required}" ;;
  status) cmd_status "${2:?NAME required}" ;;
  logs) /usr/bin/tail -n "${3:-50}" "$(logfile "${2:?NAME required}")" ;;
  list) cmd_list ;;
  -h|--help|help) usage ;;
  *) usage >&2; exit 2 ;;
esac
