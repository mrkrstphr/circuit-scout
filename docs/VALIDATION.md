# Validation record

Tested with Godot **4.5.1 stable**, standard Linux x86_64 editor, using the
Compatibility renderer. Rendered checks ran in Xvfb with Mesa llvmpipe and
dummy audio.

Final command:

```sh
python3 tools/check.py --godot /absolute/path/to/Godot_v4.5.1-stable_linux.x86_64 --ui
```

Results:

```text
Godot project import: passed
Sector 01–30: SOLVED
RULES: 4110 checks, 0 failures
NATIVE UI: 636 checks, 0 failures
All requested checks passed.
```

The campaign solver found routes for all thirty sectors. Rendered integration
tests replayed them through the main game's movement handler and observed
all thirty victory sheets. Legacy ten-sector saves migrate to the matching
sectors of the expanded campaign.

Browser build: in headless Chrome at Pixel 7 size, sector 1 was completed
with touch input on the D-pad; the save reached IndexedDB and the home screen
showed 01 / 30 restored after a page reload.

Other tested behavior includes touch swipes, touch D-pad taps, held/released
directions, keyboard input after clicking buttons, pause, hints, restart
confirmation, reduced motion, paused/resumed timed ice slides, undo, crate
bridging, death recovery, progression, settings persistence, and fresh game
instance save loading.

Rendered window sizes checked: 360×640, 412×915, 480×900, 768×1024.
The tests confirm the window actually changes size, gameplay controls fit,
the board has room, and D-pad targets render at least 48×48 pixels.
Screenshots in this directory come from those native Godot runs.

## Android APK follow-up

Installed OpenJDK 17, Android Build Tools 35.0.0, platform tools, and matching
Godot Android export templates. Enabled mobile texture imports, resolving the
initial Android export configuration failure.

```text
Godot --export-debug Android: exit 0
apksigner verify: Verifies; v2=true; v3=true
zipalign -c -P 16 4: exit 0
aapt dump badging: org.circuitscout.game, version 0.1.0, min SDK 24, target SDK 35
aapt dump permissions: no requested permissions
Native architectures: arm64-v8a, armeabi-v7a
APK ZIP integrity: passed
Campaign: all 10 levels included
Development tests/tools/docs: excluded from APK
Rules rerun after export-setting change: 181 checks, 0 failures
APK size: 53.9 MiB
SHA-256: 6550f0ffec760cd39e653a436b2c9c4fd1b9745e5d3b7ad608db11ed328cc60c
```

The APK uses a local Android debug signing certificate. No release key or
private signing material is included in the delivered artifacts.

Xvfb still cannot change V-Sync mode, a virtual-display limitation. The export
process also reports no ADB daemon/device connection on exit; this does not
invalidate the successfully signed and independently verified APK.

**Not performed:** Android AAB export, Android emulator/device execution,
physical screen-density and safe-area checks, hardware audio verification,
Android performance/battery measurements, release signing, or store submission.
The export setup and device acceptance checklist are in `ANDROID.md`.
