#!/usr/bin/env bash
# ~/.local/bin/voice-to-opencode.sh
set -euo pipefail

PID_FILE="/tmp/voice_dictation.pid"
WAV_FILE="/tmp/voice_dictation.wav"
MODEL="$HOME/.local/share/whisper/ggml-base.en.bin"

if [ -f "$PID_FILE" ]; then
    # Second press: stop recording, transcribe, copy to clipboard, and paste into terminal
    REC_PID=$(cat "$PID_FILE")
    rm -f "$PID_FILE"
    kill -INT "$REC_PID" 2>/dev/null || true
    wait "$REC_PID" 2>/dev/null || true

    notify-send -t 1500 "Voice Dictation" "Transcribing..."

    TEXT=$(whisper-cli -m "$MODEL" -f "$WAV_FILE" --no-timestamps -nt 2>/dev/null | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | tr '\n' ' ')
    rm -f "$WAV_FILE"

    if [ -n "$TEXT" ]; then
        printf "%s" "$TEXT" | wl-copy
        sleep 0.1
        # Simulate Ctrl+Shift+V (keycodes: 29=LeftCtrl, 42=LeftShift, 47=V)
        ydotool key 29:1 42:1 47:1 47:0 42:0 29:0
    else
        notify-send -t 1500 "Voice Dictation" "No speech detected."
    fi
else
    # First press: record 16kHz mono WAV via PipeWire
    rm -f "$WAV_FILE"
    pw-record --rate=16000 --channels=1 --format=s16 "$WAV_FILE" &
    echo $! > "$PID_FILE"
    notify-send -t 1500 "Voice Dictation" "Listening... (press hotkey again to paste)"
fi