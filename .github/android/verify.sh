#!/usr/bin/env bash
set -euo pipefail
apk="${1:?Pass the APK filename}"
signature=$(apksigner verify --print-certs "$apk")
printf '%s\n' "$signature"
if [[ ${2:-} == --distribution ]]; then
  # The public SHA-256 certificate fingerprint of the original build.
  grep -Fq 'certificate SHA-256 digest: 075b08a4042c843cdb565a729bac32b19b69f32438f9fe2709dce94440f8fe89' <<<"$signature"
fi
zipalign -c -P 16 4 "$apk"
badging=$(aapt2 dump badging "$apk")
grep -E "^(package:|minSdkVersion:|targetSdkVersion:|application-debuggable|native-code:)" <<<"$badging"
version=$(sed -n 's/^version\/name="\(.*\)"$/\1/p' export_presets.cfg)
code=$(sed -n 's/^version\/code=//p' export_presets.cfg)
grep -Fq "package: name='com.bankmanagersimulator.game' versionCode='$code' versionName='$version'" <<<"$badging"
grep -Fq "native-code: 'arm64-v8a'" <<<"$badging"
grep -Fq 'android.hardware.screen.landscape' <<<"$badging"
manifest=$(aapt2 dump xmltree --file AndroidManifest.xml "$apk")
grep -Fq 'android.intent.action.MAIN' <<<"$manifest"
grep -Fq 'android.intent.category.LAUNCHER' <<<"$manifest"
grep -Fq 'android:screenOrientation(0x0101001e)=0' <<<"$manifest"
if grep -Fq 'android.permission.INTERNET' <<<"$badging"; then
  echo "Unexpected Internet permission" >&2
  exit 1
fi
payload=$(unzip -Z1 "$apk")
grep -Fxq 'assets/project.binary' <<<"$payload"
grep -Fxq 'assets/main.tscn.remap' <<<"$payload"
grep -Eq '^assets/.godot/imported/manager\.glb-.*\.scn$' <<<"$payload"
grep -Fxq 'assets/characters/LICENSE.txt' <<<"$payload"
