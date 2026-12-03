#!/usr/bin/env bash
# Sets up speech-to-text (whisper.cpp, Vulkan GPU) and keyboard automation (ydotool).
# Safe to re-run: steps already completed are skipped.
# Note: the sudo lines need your password, so run this in a real terminal.
set -euo pipefail

# --- System packages ---
sudo apt update
sudo apt install -y build-essential cmake git ffmpeg \
    pipewire-audio-client-libraries wl-clipboard ydotool \
    libvulkan-dev glslc spirv-headers

# --- Input group so ydotool can inject keystrokes (applies at next login) ---
if ! id -nG "$USER" | tr ' ' '\n' | grep -qx input; then
    sudo usermod -aG input "$USER"
    echo ">> Added $USER to the 'input' group. Log out and back in (or reboot) for it to apply."
fi

# --- ydotool daemon ---
# Ubuntu 26.04+ ships only a *user* unit (ydotool.service); older setups have a
# system unit (ydotoold.service). Handle both.
if [ -f /usr/lib/systemd/system/ydotoold.service ]; then
    sudo systemctl enable --now ydotoold.service
elif [ -f /usr/lib/systemd/user/ydotool.service ]; then
    systemctl --user enable --now ydotool.service
else
    echo "!! No ydotool systemd unit found. Start 'ydotoold' manually if needed."
fi

# --- Clone whisper.cpp (pull if it already exists) ---
mkdir -p ~/.local/src
if [ -d ~/.local/src/whisper.cpp/.git ]; then
    git -C ~/.local/src/whisper.cpp pull --ff-only \
        || echo ">> Could not update whisper.cpp (offline?), building existing checkout."
else
    git clone https://github.com/ggml-org/whisper.cpp.git ~/.local/src/whisper.cpp
fi

# --- Build with Vulkan GPU support ---
cmake -B ~/.local/src/whisper.cpp/build -S ~/.local/src/whisper.cpp -DGGML_VULKAN=1
cmake --build ~/.local/src/whisper.cpp/build -j --config Release

# --- Install binary ---
mkdir -p ~/.local/bin ~/.local/share/whisper
cp ~/.local/src/whisper.cpp/build/bin/whisper-cli ~/.local/bin/

# --- Download the fast English model (skip if present) ---
MODEL=~/.local/share/whisper/ggml-base.en.bin
if [ ! -f "$MODEL" ]; then
    bash ~/.local/src/whisper.cpp/models/download-ggml-model.sh base.en ~/.local/share/whisper
fi

echo
echo ">> Install complete. Quick test:"
echo "   whisper-cli -m $MODEL -f ~/.local/src/whisper.cpp/samples/jfk.wav"
