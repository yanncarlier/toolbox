# Flutter Setup Scripts

Lean, no-Android-Studio setup for Flutter + Android SDK on Ubuntu.

## Scripts

| Script | For |
|---|---|
| `lean-flutter-Flutter3.50+on-Ubuntu26.04.sh` | Flutter 3.50.1 on Ubuntu 26.04 LTS |
| `lean-flutter-Flutter3.41+on-Ubuntu24.04.sh` | Flutter 3.41 on Ubuntu 24.04 |

## Usage

```bash
bash lean-flutter-Flutter3.50+on-Ubuntu26.04.sh
```

Options (3.50 script only):

```bash
--clean      # remove detected old Flutter installs without asking
--keep       # keep old installs, never prompt
--no-shell   # don't open a new shell at the end
```

The script ends by opening a new shell with the environment already loaded.

## After install

```bash
flutter doctor        # verify setup
flutter devices       # list devices
flutter create my_app
cd my_app && flutter run
```

## Common commands

```bash
adb kill-server && adb start-server   # run as your user, NOT with sudo
adb devices
flutter clean
flutter upgrade
```

## Notes

- Safe to re-run: every step skips if already done.
- Android SDK goes to `~/android-sdk`, Flutter to `~/development/flutter`.
- Path config is appended to `~/.bashrc` (duplicates are avoided).
- Removes Ubuntu's apt `adb` (conflicts with the SDK's); keeps `android-sdk-platform-tools-common` for device permissions.
- No Chrome: it's only needed for the web target (`flutter run -d chrome`). The web entry in `flutter doctor` stays unchecked — harmless for Android/Linux work.
