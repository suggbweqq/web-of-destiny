# Build & Install Instructions — Web of Destiny (Godot 4.8 Stable)

## Current Environment Status
APK export could **not** be executed directly in this Termux Android environment because the following required tools are not installed:
- **Godot 4.8 Stable** editor/headless binary (`godot` / `godot4`)
- **Godot 4.8 Stable Export Templates** (`4.8.stable`)
- **Java JDK 17+** (`java`, `javac`, `keytool`)
- **Android SDK** (`ANDROID_HOME`, build-tools, platform API 35)

## How to Export the Installable Android APK

### Option A — Godot 4.8 Android Editor (No PC Required)
1. Install **Godot Engine 4.8 Stable (Standard / GDScript)** from https://godotengine.org/download/archive/ (or Google Play).
2. Copy the `web_of_destiny/` folder into your device storage and open `project.godot`.
3. Install the matching **4.8.stable Export Templates** via **Editor → Manage Export Templates**.
4. Configure Android SDK/JDK paths and a debug keystore under **Editor → Editor Settings → Export → Android**.
5. Open **Project → Export → Android** (preconfigured in `export_presets.cfg` for `arm64-v8a`, min SDK 24, target SDK 35, package `com.webofdestiny.game`).
6. Tap **Export Project...** and save `web_of_destiny.apk`, then install it on your Android device.

### Option B — CLI Headless Export (When Godot 4.8 + JDK + Android SDK are installed)
```bash
godot --headless --path . --export-debug "Android" build/web_of_destiny.apk
```
To install via ADB:
```bash
adb install -r build/web_of_destiny.apk
```

## Controls Reference
- **Touch (Android)**: Left joystick to move (push past 90% to sprint), drag empty screen to orbit camera, right cluster for `SWING` (hold), `JUMP` (tap / boost-release mid-swing), `ZIP`, `HIT` (3-hit & aerial combo), `DODGE` (counter window), `PULSE` (35% focus web snare shockwave), `DIVE` (hold mid-air to build dive-to-swing momentum).
- **Keyboard (Testing)**: `WASD` move, `Shift` sprint, `Space` jump, `E` hold swing, `Q` web zip, `J` attack, `K` dodge, `L` special, `C` hold dive, `F3` toggle 3D web physics debug vectors, `Esc` pause.
