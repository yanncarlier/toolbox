# Voice to OpenCode on Ubuntu 26

Speech-to-text on the GPU (whisper.cpp + Vulkan) with keyboard automation (ydotool) on Ubuntu.

## Install

```bash
bash install.sh
```

Run it in a normal terminal (it asks for your password once). If it says you were
added to the `input` group, log out and back in so ydotool can type.

## Transcribe an audio file

```bash
whisper-cli -m ~/.local/share/whisper/ggml-base.en.bin -f recording.wav
```

Quick sanity check:

```bash
whisper-cli -m ~/.local/share/whisper/ggml-base.en.bin -f ~/.local/src/whisper.cpp/samples/jfk.wav
```

## Dictate into OpenCode

Press a global hotkey once to start recording; press it again to transcribe
with `whisper.cpp` and paste the text into the focused terminal.

### 1. Install the toggle-to-dictate script

```bash
cp voice-to-opencode.sh ~/.local/bin/voice-to-opencode.sh
chmod +x ~/.local/bin/voice-to-opencode.sh
```

### 2. Bind a global shortcut in Ubuntu settings

Open **Settings → Keyboard → View and Customize Shortcuts → Custom
Shortcuts**, click **+** (Add Shortcut) and configure:

| Field    | Value                                                                                                         |
|----------|---------------------------------------------------------------------------------------------------------------|
| Name     | Voice Dictation                                                                                               |
| Command  | `/home/YOUR_USERNAME/.local/bin/voice-to-opencode.sh` (use the full path — GNOME shortcuts do not expand `~`)  |
| Shortcut | Something that does not collide with terminal or OpenCode bindings, e.g. `Super+Alt+V` or `Ctrl+Alt+Space`     |

### 3. Try it

Launch `opencode` in your terminal and focus the prompt box, then:

1. Press the shortcut once — recording starts (a "Listening..." notification appears).
2. Speak your prompt.
3. Press the shortcut again — the transcript is pasted into OpenCode, ready to review and send.

```text
$ ~/.local/bin/voice-to-opencode.sh
Hello, can you hear me? Can you hear me?
```

## Type text anywhere (ydotool)

```bash
ydotool type 'hello world'
```

It types into whatever window has focus. The daemon (`ydotool.service`) starts
automatically at login.

## Manage the ydotool service

It uses almost no resources when idle (~180 KB RAM, 0% CPU), so you normally
never need to touch it. But if you want to:

```bash
# Stop it (ydotool commands fail while stopped)
systemctl --user stop ydotool.service

# Start it again
systemctl --user start ydotool.service

# Stop AND remove from login autostart
systemctl --user disable --now ydotool.service

# Start now AND autostart at login
systemctl --user enable --now ydotool.service

# Check status
systemctl --user status ydotool.service
```

## Better accuracy (bigger models)

`base.en` is fast but basic. For more accurate English transcription:

```bash
bash ~/.local/src/whisper.cpp/models/download-ggml-model.sh small.en ~/.local/share/whisper
whisper-cli -m ~/.local/share/whisper/ggml-small.en.bin -f recording.wav
```

`base.en` → `small.en` → `medium.en`: slower but more accurate.

## Where things live

| What | Where |
|------|-------|
| Binary | `~/.local/bin/whisper-cli` |
| Models | `~/.local/share/whisper/` |
| Source code | `~/.local/src/whisper.cpp/` |
| Dictation script | `~/.local/bin/voice-to-opencode.sh` |
