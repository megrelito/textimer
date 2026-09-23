#!/usr/bin/env bash
# Reads a timeframe file and runs through it, playing a sound then counting
# down each entry.
#
# Line format (one entry per line, blank lines and lines starting with # are
# ignored):
#
#   SECONDS[-SOUND][xREPEAT]
#   SECONDS[-SOUND],SECONDS[-SOUND]xREPEAT     (alternating pair)
#
#   SECONDS  how long to count down, in seconds
#   SOUND    sound number to play at the start of the entry (looks for
#            SOUND.mp3 in SOUND_DIR); default 1
#   REPEAT   how many times to repeat this entry (or, for the pair form,
#            how many times to repeat the whole A,B pair); default 1
#
# Examples:
#   2          -> 2s, sound 1.mp3, once
#   30-2       -> 30s, sound 2.mp3, once
#   2x60       -> 2s, sound 1.mp3, repeated 60 times
#   2-2x60     -> 2s, sound 2.mp3, repeated 60 times
#   2,5x30     -> 2s then 5s (both sound 1.mp3), alternating, 30 times each
#   2-2,5-3x30 -> 2s(sound 2) then 5s(sound 3), alternating, 30 times each
#
# Each file is its own timer. Run one by name with --NAME (looks for a file
# called NAME next to this script), e.g.:
#
#   ./timer.sh --kegel      # runs ./kegel
#
# A plain path also works: ./timer.sh ./kegel
#
# Usage: ./timer.sh [--NAME | file]   (default: --kegel)

set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
SOUND_DIR="${SOUND_DIR:-$SCRIPT_DIR}"
PLAYER="${PLAYER:-mpv}"

ARG="${1:-}"
if [[ -z "$ARG" ]]; then
    FILE="$SCRIPT_DIR/kegel"
elif [[ "$ARG" == --* ]]; then
    FILE="$SCRIPT_DIR/${ARG#--}"
else
    FILE="$ARG"
fi

SINGLE_RE='^([0-9]+)(-([0-9]+))?(x([0-9]+))?[[:space:]]*$'
PAIR_RE='^([0-9]+)(-([0-9]+))?,([0-9]+)(-([0-9]+))?x([0-9]+)[[:space:]]*$'

play_sound() {
    local num="$1"
    local sound_file="$SOUND_DIR/${num}.mp3"
    if [[ ! -f "$sound_file" ]]; then
        echo "warning: sound file not found: $sound_file" >&2
        return
    fi
    case "$PLAYER" in
        mpv)    mpv --no-video --really-quiet "$sound_file" >/dev/null 2>&1 & ;;
        ffplay) ffplay -nodisp -autoexit -loglevel quiet "$sound_file" >/dev/null 2>&1 & ;;
        *)      echo "warning: unknown PLAYER '$PLAYER'" >&2 ;;
    esac
    disown 2>/dev/null || true
}

countdown() {
    local seconds="$1" label="$2"
    local remaining="$seconds"
    while (( remaining > 0 )); do
        printf '\r%s  %3ds remaining ' "$label" "$remaining"
        sleep 1
        (( remaining-- ))
    done
    printf '\r%s  done             \n' "$label"
}

run_entry() {
    local secs="$1" sound="$2" label="$3"
    play_sound "$sound"
    countdown "$secs" "$label"
}

if [[ ! -f "$FILE" ]]; then
    echo "error: file not found: $FILE" >&2
    exit 1
fi

# When launched detached (e.g. by timer-toggle.sh), TEXTIMER_PIDFILE points at
# the pidfile tracking this run. We own its cleanup since we're the only
# process that reliably knows when we're actually done.
PIDFILE="${TEXTIMER_PIDFILE:-}"
notify() {
    command -v notify-send >/dev/null 2>&1 && notify-send "Timer" "$1"
}
cleanup_pidfile() {
    [[ -n "$PIDFILE" ]] && [[ "$(cat "$PIDFILE" 2>/dev/null)" == "$$" ]] && rm -f "$PIDFILE"
}
trap cleanup_pidfile EXIT
trap 'echo; echo "interrupted"; pkill -P $$ 2>/dev/null; exit 130' INT TERM

lineno=0
while IFS= read -r line || [[ -n "$line" ]]; do
    lineno=$((lineno + 1))
    line="${line%%$'\r'}"                # strip trailing CR if present
    line="$(echo -n "$line" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"

    [[ -z "$line" ]] && continue
    [[ "$line" == \#* ]] && continue

    if [[ "$line" =~ $PAIR_RE ]]; then
        secs_a="${BASH_REMATCH[1]}"
        sound_a="${BASH_REMATCH[3]:-1}"
        secs_b="${BASH_REMATCH[4]}"
        sound_b="${BASH_REMATCH[6]:-1}"
        repeat="${BASH_REMATCH[7]}"

        for (( i = 1; i <= repeat; i++ )); do
            run_entry "$secs_a" "$sound_a" "[line $lineno | ${i}/${repeat} a] ${secs_a}s (sound ${sound_a})"
            run_entry "$secs_b" "$sound_b" "[line $lineno | ${i}/${repeat} b] ${secs_b}s (sound ${sound_b})"
        done
        continue
    fi

    if [[ ! "$line" =~ $SINGLE_RE ]]; then
        echo "warning: skipping malformed line $lineno: '$line'" >&2
        continue
    fi

    secs="${BASH_REMATCH[1]}"
    sound="${BASH_REMATCH[3]:-1}"
    repeat="${BASH_REMATCH[5]:-1}"

    for (( i = 1; i <= repeat; i++ )); do
        if (( repeat > 1 )); then
            label="[line $lineno | ${i}/${repeat}] ${secs}s (sound ${sound})"
        else
            label="[line $lineno] ${secs}s (sound ${sound})"
        fi
        run_entry "$secs" "$sound" "$label"
    done
done < "$FILE"

echo "all sets complete"
[[ -n "$PIDFILE" ]] && notify "finished"
