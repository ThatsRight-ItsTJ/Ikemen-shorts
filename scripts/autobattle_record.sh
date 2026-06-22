#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

OUTPUT_DIR="$PROJECT_DIR/recordings"
STATUS_FILE="$PROJECT_DIR/save/autobattle_status.txt"

mkdir -p "$OUTPUT_DIR"

touch "$PROJECT_DIR/save/autobattle.on"

cd "$PROJECT_DIR"

./Ikemen_GO_Linux > /dev/null 2>&1 &
GAME_PID=$!

cleanup() {
    [ -n "${ffmpeg_pid:-}" ] && kill -INT "$ffmpeg_pid" 2>/dev/null || true
    [ -n "${GAME_PID:-}" ] && kill "$GAME_PID" 2>/dev/null || true
    rm -f "$PROJECT_DIR/save/autobattle.on"
}
trap cleanup EXIT INT TERM

# Wait for the window to appear, THEN resolve its id (search before sleep races).
WINDOW_ID=""
for _ in $(seq 1 60); do
    WINDOW_ID=$(xdotool search --name "Ikemen" 2>/dev/null | head -n 1)
    [ -n "$WINDOW_ID" ] && break
    sleep 0.5
done

if [ -z "$WINDOW_ID" ]; then
    echo "Error: Could not find Ikemen window"
    exit 1
fi

WINDOW_GEOMETRY=$(xdotool getwindowgeometry "$WINDOW_ID")
WINDOW_SIZE=$(echo "$WINDOW_GEOMETRY" | awk '{print $3}')

echo "Ikemen window size: $WINDOW_SIZE"

# Track how many status lines we've already processed so each match is handled
# exactly once (re-reading the whole file would re-record finished matches).
PROCESSED=0
CUR_OUTPUT=""

while kill -0 "$GAME_PID" 2>/dev/null; do
    sleep 0.2
    [ -f "$STATUS_FILE" ] || continue

    TOTAL=$(wc -l < "$STATUS_FILE" 2>/dev/null || echo 0)
    while [ "$PROCESSED" -lt "$TOTAL" ]; do
        PROCESSED=$((PROCESSED + 1))
        LINE=$(sed -n "${PROCESSED}p" "$STATUS_FILE")

        # START <clipid> <p1> vs <p2>
        if [ "${LINE%% *}" = "START" ]; then
            read -r _ clipid p1 _vs p2 <<<"$LINE"
            SAFE_P1=$(echo "$p1" | sed 's/[^[:alnum:]-]/_/g')
            SAFE_P2=$(echo "$p2" | sed 's/[^[:alnum:]-]/_/g')
            CUR_OUTPUT="$OUTPUT_DIR/${clipid}_${SAFE_P1}_vs_${SAFE_P2}.mp4"

            x=$(xdotool getwindowgeometry "$WINDOW_ID" | awk '{print $4}' | cut -d',' -f1)
            y=$(xdotool getwindowgeometry "$WINDOW_ID" | awk '{print $4}' | cut -d',' -f2)
            WIDTH=540
            HEIGHT=960

            echo "Starting recording: $CUR_OUTPUT"
            ffmpeg -f x11grab -framerate 60 -video_size ${WIDTH}x${HEIGHT} -i :0.0+${x},${y} \
                -vf scale=1080:1920 -c:v libx264 -preset veryfast -pix_fmt yuv420p \
                "$CUR_OUTPUT" > /dev/null 2>&1 &
            ffmpeg_pid=$!

        # END <clipid> winner=<name>
        elif [ "${LINE%% *}" = "END" ]; then
            clipid=$(echo "$LINE" | awk '{print $2}')
            winner="${LINE##*winner=}"
            if [ -n "${ffmpeg_pid:-}" ] && kill -0 "$ffmpeg_pid" 2>/dev/null; then
                echo "Stopping recording: $clipid (winner=$winner)"
                kill -INT "$ffmpeg_pid"
                wait "$ffmpeg_pid" 2>/dev/null || true
            fi
            ffmpeg_pid=""
            if [ -n "$CUR_OUTPUT" ] && [ -f "$CUR_OUTPUT" ]; then
                SAFE_WINNER=$(echo "$winner" | sed 's/[^[:alnum:]-]/_/g')
                mv "$CUR_OUTPUT" "$OUTPUT_DIR/${clipid}_${SAFE_WINNER}.mp4"
            fi
            CUR_OUTPUT=""
        fi
    done
done

echo "Game exited."
