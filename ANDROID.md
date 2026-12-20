# Native Android builds

The Android preset exports a signed, debuggable ARM64 APK with Godot 4.7.2 stable and its matching Android debug export template. This build targets SDK 36 and supports Android 7.0 (API 24) or newer with OpenGL ES 3.0. Android may override landscape restrictions on large screens. Use this build for testing only.

## Local export on Linux

Install Java 21, Android SDK Platform-Tools, Android Build-Tools 36.0.0 and the Godot template. Set the Android SDK and Java paths in Godot Editor Settings. Put the SDK build-tools directory on PATH.

For a disposable local build, use the editor's own debug key. For an update to the original APK, load the original signing identity before exporting. The original build machine stores the key and password outside the checkout. Back up both to a private vault before retiring that workspace. A Git backup alone cannot restore them.

```bash
keydir="$HOME/.local/share/bank-manager/signing"
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$keydir/bank.p12"
export GODOT_ANDROID_KEYSTORE_DEBUG_USER=bank
export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD="$(cat "$keydir/password")"
godot --headless --import
godot --headless --path . -- --regression
mkdir -p build
godot --headless --export-debug Android "$PWD/build/BankManagerSimulator.apk"
bash .github/android/verify.sh build/BankManagerSimulator.apk --distribution
unset GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD
```

Omit the key environment variables and the verification flag `--distribution` for a disposable build. To update a connected test phone, run `adb install -r build/BankManagerSimulator.apk`. A signing mismatch prevents in-place updates. Uninstalling first removes the saved game.

## GitHub Actions

In the intended repository, configure these two encrypted Actions secrets using a trusted machine. With GitHub CLI authenticated inside the checkout, these commands pass the values directly without printing them.

```bash
keydir="$HOME/.local/share/bank-manager/signing"
base64 -w 0 "$keydir/bank.p12" | gh secret set ANDROID_KEYSTORE_BASE64
gh secret set ANDROID_KEYSTORE_PASSWORD < "$keydir/password"
```

Protect the main branch and release tags so that only trusted code runs with signing access. Use a new, increasing `version/code` in export_presets.cfg on every update. Change `version/name` and the Godot project version together. Preserve `com.bankmanagersimulator.game` and the signing identity. The verification script pins the original public certificate digest.

Push to main, open a pull request or run the workflow manually to produce a downloadable Actions artifact. Pull requests and builds missing the key use a temporary signing identity for isolated testing. Pushing a version tag such as `v0.1.0` publishes the APK to GitHub Releases only after signature validation with the original certificate. Without the required secrets, a tagged run retains its temporary artifact and fails before publication. The release job fetches the latest APK, compares its bytes and writes the repository-specific latest download URL to the run summary. Private repositories require access.

## Device validation

On a physical device, check touch movement while holding sprint and dragging to look, both camera modes near walls, door collisions, app backgrounding, restart and Continue. Profile frame times and memory on the target chipset. Signature, alignment, manifest and desktop regression checks cannot establish on-device performance.
