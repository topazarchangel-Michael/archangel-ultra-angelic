#!/usr/bin/env bash
# Builds Archangel-Ultra-Angelic-v1.3.0.apk directly with Android SDK 35 tools (no Gradle overhead).
set -euo pipefail
cd "$(dirname "$0")"

SDK="${ANDROID_HOME:-/workspace/android-sdk-tools}"
if [ ! -d "$SDK/build-tools/35.0.0" ] && [ -d "/home/box/android-sdk/build-tools/35.0.0" ]; then
  SDK="/home/box/android-sdk"
fi
BT="$SDK/build-tools/35.0.0"
JAR="$SDK/platforms/android-35/android.jar"
OUTDIR="apk-work"
KEYSTORE="${KEYSTORE_PATH:-/workspace/android-keys/ultra-angelic-release.keystore}"
KEY_ALIAS="${KEY_ALIAS:-ultraangelic}"
# The release signing password must come from the environment; never hardcode it here.
#   export KEY_PASS='your-keystore-password'   then run ./build.sh
if [ -z "${KEY_PASS:-}" ]; then
  echo "ERROR: KEY_PASS is not set. Export the release keystore password first, e.g.:" >&2
  echo "  export KEY_PASS='<your release keystore password>' && ./build.sh" >&2
  exit 1
fi
OUT_APK="releases/Archangel-Ultra-Angelic-v1.3.0.apk"

rm -rf "$OUTDIR"
mkdir -p "$OUTDIR"/{compiled,gen,classes,dex} releases "$(dirname "$KEYSTORE")"

echo "[1/4] Compiling resources & manifest with aapt2..."
"$BT/aapt2" compile --dir res -o "$OUTDIR/compiled/res.zip"
"$BT/aapt2" link -I "$JAR" --manifest AndroidManifest.xml -A assets "$OUTDIR/compiled/res.zip" \
  --min-sdk-version 24 --target-sdk-version 35 --java "$OUTDIR/gen" -o "$OUTDIR/unsigned.apk" --auto-add-overlay

echo "[2/4] Compiling Java sources & dexing..."
javac -source 11 -target 11 -Xlint:-options -classpath "$JAR" -d "$OUTDIR/classes" \
  $(find src "$OUTDIR/gen" -name '*.java')
"$BT/d8" --release --min-api 24 --lib "$JAR" --output "$OUTDIR/dex" $(find "$OUTDIR/classes" -name '*.class')

python3 - <<'PY'
import zipfile
with zipfile.ZipFile("apk-work/unsigned.apk", "a") as z:
    z.write("apk-work/dex/classes.dex", "classes.dex")
PY

echo "[3/4] Generating signing keystore (if missing) & aligning APK..."
if [ ! -f "$KEYSTORE" ]; then
  keytool -genkeypair -keystore "$KEYSTORE" -alias "$KEY_ALIAS" -keyalg RSA -keysize 2048 \
    -validity 10000 -storepass "$KEY_PASS" -keypass "$KEY_PASS" \
    -dname "CN=Archangel Ultra Angelic, OU=TopazArchangel, O=Michael Manning, L=Orange, ST=NSW, C=AU"
fi

"$BT/zipalign" -f -p 4 "$OUTDIR/unsigned.apk" "$OUTDIR/aligned.apk"

echo "[4/4] Signing & verifying APK..."
"$BT/apksigner" sign --ks "$KEYSTORE" --ks-pass "pass:$KEY_PASS" --key-pass "pass:$KEY_PASS" \
  --ks-key-alias "$KEY_ALIAS" --out "$OUT_APK" "$OUTDIR/aligned.apk"

"$BT/apksigner" verify --verbose --print-certs "$OUT_APK"
ls -lh "$OUT_APK"
