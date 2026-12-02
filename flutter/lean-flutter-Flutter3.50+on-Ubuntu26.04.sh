#!/bin/bash
# setup_lean_flutter.sh - Optimized for Flutter 3.50.1 (latest stable) on Ubuntu 26.04 LTS (Resolute Raccoon)
# No Android Studio required. High-performance SRE/Platform setup.
# Installs: base deps + OpenJDK 21, Android SDK (cmdline-tools), Flutter SDK 3.50.1 stable.
# Also dedupes adb (removes apt's copy). Chrome is intentionally NOT installed
# (only needed for the web target).
# Safe to re-run on top of an existing installation (idempotent).
#
# Usage: bash ${0##*/} [options]
#   --clean      Remove detected old Flutter installations without asking
#   --keep       Keep old installations; never prompt
#   --no-shell   Do not open a new shell at the end (print 'source ~/.bashrc' instead)
#   -h, --help   Show this help

set -e

CLEAN_OLD=false
KEEP_OLD=false
NO_SHELL=false
usage() {
    cat <<EOF
Usage: bash ${0##*/} [options]
  --clean      Remove detected old Flutter installations without asking
  --keep       Keep old installations; never prompt
  --no-shell   Do not open a new shell at the end (print 'source ~/.bashrc' instead)
  -h, --help   Show this help
EOF
}
for arg in "$@"; do
    case "$arg" in
        --clean)    CLEAN_OLD=true ;;
        --keep)     KEEP_OLD=true ;;
        --no-shell) NO_SHELL=true ;;
        -h|--help)  usage; exit 0 ;;
        *) echo "Unknown option: $arg"; usage; exit 1 ;;
    esac
done

# ---------- Pinned versions (stable channel, Nov 2026) ----------
FLUTTER_VERSION="3.50.1"
FLUTTER_ARCHIVE="flutter_linux_${FLUTTER_VERSION}-stable.tar.xz"
FLUTTER_URL="https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/${FLUTTER_ARCHIVE}"
FLUTTER_SHA256="4ad17fc8462fbcef2ba19ff4a78c0a16b7147fde1add8578e267ea62cdb92678"
FLUTTER_DIR="$HOME/development/flutter"

SDK_DIR="$HOME/android-sdk"
CMDLINE_TOOLS_URL="https://dl.google.com/android/repository/commandlinetools-linux-15859902_latest.zip"
JAVA_PKG="openjdk-21-jdk"  # Ubuntu 26.04 defaults to OpenJDK 25; 21 supports both Gradle 8.x and 9.x projects

echo "### 0. Installing base packages (only what is missing)..."
MISSING=()
for pkg in curl unzip xz-utils git; do
    dpkg -s "$pkg" >/dev/null 2>&1 || MISSING+=("$pkg")
done
if ! command -v java >/dev/null 2>&1; then
    MISSING+=("$JAVA_PKG")
fi
if [ ${#MISSING[@]} -gt 0 ]; then
    sudo apt-get update -y
    sudo apt-get install -y "${MISSING[@]}"
else
    echo "All base packages already present. Skipping apt."
fi

echo "### 1. Ensuring Clean Directory Structure..."
mkdir -p "$SDK_DIR/cmdline-tools"

# Only download if 'latest' doesn't exist to save bandwidth
if [ ! -d "$SDK_DIR/cmdline-tools/latest" ]; then
    echo "### 2. Downloading Android Command Line Tools..."
    cd "$SDK_DIR/temp_download" 2>/dev/null || mkdir -p "$SDK_DIR/temp_download" && cd "$SDK_DIR/temp_download"
    curl -L --retry 3 -o tools.zip "$CMDLINE_TOOLS_URL"
    unzip -q tools.zip
    mv cmdline-tools "$SDK_DIR/cmdline-tools/latest"
    cd "$SDK_DIR"
    rm -rf "$SDK_DIR/temp_download"
else
    echo "### 2. Command Line Tools already present. Skipping download."
fi

echo "### 3. Installing Required Platforms and Build Tools (API 36 & 28.0.3)..."
# Explicitly installing exactly what Flutter 3.50 templates request:
# compileSdk/targetSdk 36, and the tool-enforced minimum build-tools 28.0.3.
# (NDK 28.2 is NOT preinstalled to stay lean; Gradle fetches it automatically
#  if a plugin requires it, since licenses get accepted below.)
"$SDK_DIR/cmdline-tools/latest/bin/sdkmanager" --sdk_root="$SDK_DIR" \
    "platform-tools" \
    "platforms;android-36" \
    "build-tools;36.0.0" \
    "build-tools;28.0.3"

echo "### 4. Resolving adb conflict (no Chrome needed - Android/Linux targets only)..."
# Ubuntu's apt 'adb' conflicts with the SDK's newer one (flutter doctor warning)
if dpkg -s adb >/dev/null 2>&1; then
    echo "Removing apt 'adb' (the SDK's own adb stays active)..."
    sudo apt-get remove -y adb
fi
# Keep udev rules so physical devices are detected without root
dpkg -s android-sdk-platform-tools-common >/dev/null 2>&1 || sudo apt-get install -y android-sdk-platform-tools-common
# Note: Chrome is NOT installed. It is only needed for the Flutter web target
# (flutter run -d chrome); the web entry in `flutter doctor` stays unchecked,
# which is harmless for Android/Linux development.

echo "### 5. Installing Flutter SDK $FLUTTER_VERSION (stable)..."
ORIG_PATH="$PATH"  # keep the shell's original PATH for the shadowing check in step 5
if [ ! -x "$FLUTTER_DIR/bin/flutter" ]; then
    TMP_DIR="$(mktemp -d)"
    curl -L --retry 3 -o "$TMP_DIR/$FLUTTER_ARCHIVE" "$FLUTTER_URL"
    # Integrity check against the official release manifest
    echo "$FLUTTER_SHA256  $TMP_DIR/$FLUTTER_ARCHIVE" | sha256sum -c -
    mkdir -p "$(dirname "$FLUTTER_DIR")"
    tar -xJf "$TMP_DIR/$FLUTTER_ARCHIVE" -C "$(dirname "$FLUTTER_DIR")"
    rm -rf "$TMP_DIR"
else
    echo "Flutter $FLUTTER_VERSION already present at $FLUTTER_DIR. Skipping download."
fi
export PATH="$FLUTTER_DIR/bin:$PATH"

echo "### 6. Configuring Shell Environment..."
# Check if ANDROID_HOME is already in .bashrc to avoid duplicates
if ! grep -q "ANDROID_HOME" "$HOME/.bashrc"; then
    {
        echo ""
        echo "# Android SDK paths for Lean Flutter $FLUTTER_VERSION"
        echo "export ANDROID_HOME=$SDK_DIR"
        echo "export PATH=\$PATH:\$ANDROID_HOME/cmdline-tools/latest/bin:\$ANDROID_HOME/platform-tools"
    } >> "$HOME/.bashrc"
    echo "Android SDK environment variables added to .bashrc."
fi
# Add Flutter to PATH if not already there
if ! grep -qF "$FLUTTER_DIR/bin" "$HOME/.bashrc"; then
    {
        echo "# Flutter SDK $FLUTTER_VERSION"
        echo "export PATH=\$PATH:$FLUTTER_DIR/bin"
    } >> "$HOME/.bashrc"
    echo "Flutter PATH added to .bashrc."
fi

# --- Detect older Flutter installations that would shadow the new one ---
OLD_FLUTTER=""
IFS=':' read -ra PATH_DIRS <<< "$ORIG_PATH"
for d in "${PATH_DIRS[@]}"; do
    [ -x "$d/flutter" ] && [ "$d" != "$FLUTTER_DIR/bin" ] && OLD_FLUTTER="$d/flutter" && break
done
STALE_BASHRC="$(grep -n 'flutter/bin' "$HOME/.bashrc" 2>/dev/null | grep -Fv "$FLUTTER_DIR" || true)"
if [ -n "$OLD_FLUTTER" ] || [ -n "$STALE_BASHRC" ]; then
    echo "WARNING: an older Flutter installation was detected:"
    [ -n "$OLD_FLUTTER" ] && echo "  - on PATH: $OLD_FLUTTER  ($("$OLD_FLUTTER" --version 2>/dev/null | head -n 1 || echo 'version unknown'))"
    [ -n "$STALE_BASHRC" ] && echo "  - in .bashrc:" && echo "$STALE_BASHRC" | sed 's/^/      /'

    # Decide whether to remove it
    DO_CLEAN=false
    if [ "$CLEAN_OLD" = true ]; then
        DO_CLEAN=true
    elif [ "$KEEP_OLD" = false ] && [ -t 0 ]; then
        read -r -p "Remove the old Flutter installation above? [y/N] " answer || answer=""
        case "$answer" in y|Y|yes|YES) DO_CLEAN=true ;; esac
    elif [ "$KEEP_OLD" = false ]; then
        echo "Non-interactive session: keeping old install (re-run with --clean to remove)."
    fi

    if [ "$DO_CLEAN" = true ]; then
        # Comment out stale .bashrc PATH lines (kept as comments for easy rollback)
        count=0
        while IFS=: read -r lineno linebody; do
            [ -n "$lineno" ] || continue
            if ! printf '%s' "$linebody" | grep -Fq "$FLUTTER_DIR"; then
                sed -i "${lineno}s|^|# disabled by lean-flutter $(date +%F): |" "$HOME/.bashrc"
                count=$((count + 1))
            fi
        done < <(grep -n 'flutter/bin' "$HOME/.bashrc" 2>/dev/null || true)
        [ "$count" -gt 0 ] && echo "  Commented out $count old PATH line(s) in .bashrc."

        if [ -n "$OLD_FLUTTER" ]; then
            old_real="$(readlink -f "$OLD_FLUTTER")"
            old_root="$(dirname "$(dirname "$old_real")")"
            if [ "$old_real" = "$FLUTTER_DIR/bin/flutter" ]; then
                echo "  PATH entry points at the new install; nothing to delete."
            elif [ "$old_root" = "/snap/flutter/current" ] || [ "$OLD_FLUTTER" = "/snap/bin/flutter" ]; then
                echo "  Removing Flutter snap..."
                sudo snap remove flutter || echo "  Could not remove snap 'flutter'; remove it manually."
            elif [[ "$old_root" == /usr/share/* || "$old_root" == /usr/lib/* ]]; then
                echo "  $old_root looks package-managed (apt). Not deleting; remove via package manager."
            else
                if [ -d "$old_root/bin" ]; then
                    echo "  Deleting $old_root ..."
                    if [ -w "$old_root" ]; then rm -rf "$old_root"; else sudo rm -rf "$old_root"; fi
                else
                    echo "  $old_root does not look like a Flutter SDK directory; skipping deletion."
                fi
                # Remove leftover wrapper/symlink if it lived elsewhere
                if [ -e "$OLD_FLUTTER" ] || [ -L "$OLD_FLUTTER" ]; then
                    if [ -w "$(dirname "$OLD_FLUTTER")" ]; then rm -f "$OLD_FLUTTER"; else sudo rm -f "$OLD_FLUTTER"; fi
                fi
            fi
        fi
        echo "Old installation removed. The new Flutter $FLUTTER_VERSION is the only one left."
    else
        echo "  After 'source ~/.bashrc' the OLD one may still take precedence."
        echo "  Verify later with 'which flutter', or re-run this script with --clean."
    fi
fi

echo "### 7. Cleaning Flutter Config & Accepting Licenses..."
# Clear the old Android Studio path and point to the new SDK
flutter config --android-studio-dir=""
flutter config --android-sdk "$SDK_DIR"

echo "Please accept the licenses below:"
yes | flutter doctor --android-licenses

echo "### 8. Reloading Shell Environment..."
# Make the new env active for the rest of this script
export ANDROID_HOME="$SDK_DIR"
export PATH="$FLUTTER_DIR/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"
echo "Active flutter: $(command -v flutter)  [$("$FLUTTER_DIR/bin/flutter" --version 2>/dev/null | head -n 1 || echo 'bootstraps on first run')]"

if [ "$NO_SHELL" = false ] && [ -t 0 ]; then
    # A child script cannot source into its parent shell, so open a fresh
    # interactive shell that picks up the updated .bashrc automatically.
    echo "Opening a new shell with the updated environment (exit to return)..."
    exec bash
else
    echo "Run: source ~/.bashrc"
fi

echo "--------------------------------------------------------"
echo "Setup Complete! (Flutter $FLUTTER_VERSION + Android SDK on Ubuntu 26.04)"
echo "Verify with: flutter doctor"
echo "--------------------------------------------------------"
