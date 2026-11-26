# Build for Android

## Status

The project has an Android export preset, portrait orientation, immersive
display, safe-area margins, ARMv7/ARM64 support, touch input, and launcher icons.
It uses Godot's GL Compatibility renderer and no native plugins.

**APK built:** a debug-signed APK is available at `build/circuit-scout.apk`,
also delivered separately as `../circuit-scout.apk`. The build uses Godot 4.5.1,
OpenJDK 17, Android Build Tools 35.0.0, and the matching prebuilt Godot templates.
Mobile texture imports are enabled in `project.godot`, as required by Godot's
Android export validation.

The APK supports Android 7.0+ on ARMv7/ARM64. Its v2/v3 signatures, ZIP integrity,
16 KB native-library alignment, ten bundled levels, and absence of requested
permissions have been verified.

**Not yet verified:** installation, Android lifecycle and safe-area behavior,
physical-device touch feel, AAB export, and store submission. No Android device
or emulator is connected. Desktop touch-event tests do not substitute for
device testing.

## Try it on your phone

1. Download the separately provided `circuit-scout.apk`.
2. Open it from your browser's Downloads list or the phone's Files app.
3. If prompted, allow **Install unknown apps** for that browser or Files app.
4. Tap **Install**, then **Open**.
5. You can turn off that app's installation permission afterward.

This is a locally signed test build, not a Play Store release.

## 1. Install the toolchain

Use the standard **Godot 4.5.1** editor and matching export templates. In Godot:
**Editor → Manage Export Templates → Download and Install**.

Install **OpenJDK 17** and the Android SDK through Android Studio.
Godot's [4.5 Android export documentation](https://docs.godotengine.org/en/4.5/tutorials/export/exporting_for_android.html)
specifies:

- Platform-Tools 35.0.0 or later
- Build-Tools 35.0.0
- SDK Platform 35
- Command-line Tools (latest)
- CMake 3.10.2.4988404
- NDK 28.1.13356709

The standard prebuilt APK path does not compile custom native code. Installing
the documented full toolchain also prepares the optional Gradle/AAB path.
Accept the SDK licenses locally in Android Studio or with `sdkmanager`.

In **Editor Settings → Export → Android**, set:

- **Java SDK Path** to the JDK 17 directory.
- **Android SDK Path** to the SDK root directory.

These are machine-local editor settings. They are intentionally not hardcoded
in the project.

## 2. Export a debug APK

1. Open `project.godot`.
2. Select **Project → Export → Android**.
3. Resolve any missing-toolchain warnings shown by Godot.
4. Ensure a valid debug keystore is configured in the Android editor settings.
   Use Godot's debug keystore setup if one does not already exist.
5. Create a `build` directory inside the project.
6. **Export Project**, with **Export With Debug** enabled, to
   `build/circuit-scout.apk`.

Command-line equivalent after configuring the editor:

```sh
mkdir -p build
godot --headless --path . --editor --import --quit
godot --headless --path . --export-debug Android build/circuit-scout.apk
adb install -r build/circuit-scout.apk
adb shell am start -n org.circuitscout.game/com.godot.game.GodotApp
```

Run these commands from the project directory. Keep a consistent signing key:
an APK signed with a different key cannot update an installed package.
Uninstalling usually deletes local game progress.

## 3. Release builds

- Choose your own package identifier before publishing. The starter identifier
  is `org.circuitscout.game`; ownership/availability has not been checked.
- Create and securely back up your own release signing key.
- Configure the release keystore, alias, and password in Godot's export UI.
  Never commit keys, passwords, or `export_credentials.cfg`.
- Increment the version code for each released update.
- For Google Play, install the Android build template
  (**Project → Install Android Build Template**), enable **Gradle Build** in
  the Android preset, and select **AAB** as the export format.
- Export without debug. Publishing is a separate, manual action.
- Check current Play target-SDK, signing, privacy, and other submission
  requirements. This project's tested engine version and Platform 35 setup
  are not a claim of current Play compliance.

## Device acceptance checklist

- Fresh install starts at sector 1; complete it and verify sector 2 unlocks.
- Relaunch and verify completed sectors, best scores, and settings persist.
- Swipe each direction; a short tap should not move the player.
- Hold and release every D-pad direction. Try overlapping touches.
- Background while holding a direction or sliding on ice. Resume without
  unintended movement; use Android Back to pause/resume.
- Recover from drowning, embers, and sentries with Undo.
- Fill water with a crate, undo, and verify both crate and water return.
- Pause halfway through a conveyor chain, then resume.
- Confirm every control clears display cutouts and the navigation area.
- Check small phones, tall phones, a tablet, and display/font scaling.
- Confirm music/sound output volume is comfortable and disabling sound works.
  (There is no background music, only short synthesized effects.)
- Verify reduced motion, door letter labels, and readability.
- Run all thirty-six sectors without script errors or crashes.
- Check frame pacing, heat, battery use, offline launch, and APK permissions.

## Privacy

The game stores a small JSON file in its app-local user-data directory. It
contains sector progression, best scores, and settings, not personal data.
It has no network code, analytics SDK, accounts, or ads. The Android preset
does not request Internet access and disables Android user-data backup.
