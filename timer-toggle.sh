#!/usr/bin/env bash
# Toggle a named timer on/off, detached from any terminal. Meant to be bound
# to a hotkey: first press starts it in the background (audio cues only, no
# window); pressing the same combo again stops it immediately.
#
# Usage: ./timer-toggle.sh --NAME   (e.g. --kegel; runs ./NAME via timer.sh)

set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
ARG="${1:---kegel}"
NAME="${ARG#--}"
RUN_DIR="${XDG_RUNTIME_DIR:-/tmp}"
PIDFILE="$RUN_DIR/textimer-${NAME}.pid"

notify() {
    command -v notify-send >/dev/null 2>&1 && notify-send "Timer" "$1"
}

# Already running? Stop it (kills the whole process group: timer.sh + mpv).
if [[ -f "$PIDFILE" ]]; then
    OLD_PID="$(cat "$PIDFILE" 2>/dev/null)"
    if [[ -n "$OLD_PID" ]] && kill -0 "$OLD_PID" 2>/dev/null; then
        kill -TERM -- "-$OLD_PID" 2>/dev/null
        rm -f "$PIDFILE"
        notify "Stopped ${NAME}"
        exit 0
    fi
    rm -f "$PIDFILE"   # stale pidfile from a crashed/finished run
fi

TEXTIMER_PIDFILE="$PIDFILE" setsid "$SCRIPT_DIR/timer.sh" "--${NAME}" </dev/null >/dev/null 2>&1 &
PID=$!
echo "$PID" > "$PIDFILE"
notify "Started ${NAME}"
disown
