#!/bin/bash
# ==============================================================================
# Possaku Mobile Automation - CI Test Runner for Android Emulator
# ==============================================================================

set -e

# Ensure Maestro is in PATH
export PATH="/usr/local/bin:$HOME/.maestro/bin:$PATH"

echo "=========================================================="
echo " Starting Possaku Android Emulator CI Execution"
echo "=========================================================="

# Fail fast: tanpa kredensial, SEMUA flow akan gagal di langkah login
if [ ! -f "config/env.yaml" ] && { [ -z "$PHONE_NUMBER" ] || [ -z "$PIN" ]; }; then
  echo "❌ PHONE_NUMBER / PIN kosong."
  echo "   Tambahkan secret POSSAKU_PHONE_NUMBER dan POSSAKU_PIN di:"
  echo "   Settings -> Secrets and variables -> Actions -> New repository secret"
  exit 1
fi

# 0. Generate config/env.yaml from CI secrets and environment if not present
mkdir -p config
if [ ! -f "config/env.yaml" ]; then
  echo "Generating config/env.yaml from environment variables & secrets..."
  cat <<EOF > config/env.yaml
APP_ID: "${APP_ID:-com.cloudiex.possaku}"
PHONE_NUMBER: "${PHONE_NUMBER}"
PIN: "${PIN}"
INVALID_PHONE: "${INVALID_PHONE:-085672222335}"
INVALID_PIN: "${INVALID_PIN:-111222}"
INACTIVE_PHONE: "${INACTIVE_PHONE:-0856633633}"
EOF
  echo "config/env.yaml successfully created."
fi

# 1. Device check & online guarantee
echo "Connected Android devices on Linux runner:"
adb devices
./restore_internet.sh

# Dismiss lockscreen/keyguard on emulator
adb shell input keyevent 82 2>/dev/null || true
adb shell wm dismiss-keyguard 2>/dev/null || true

# Match local emulator display geometry (1080x1920, 420 dpi) and disable animations
echo "Enforcing emulator display (1080x1920 @ 420dpi) and disabling animations..."
adb shell wm size 1080x1920 2>/dev/null || true
adb shell wm density 420 2>/dev/null || true
adb shell settings put global window_animation_scale 0 2>/dev/null || true
adb shell settings put global transition_animation_scale 0 2>/dev/null || true
adb shell settings put global animator_duration_scale 0 2>/dev/null || true

# 2. Install APK if URL (including Google Drive) or local path is provided
if [ -n "$APK_URL" ]; then
  echo "Downloading and installing APK from URL: $APK_URL"
  ./download_apk.sh "$APK_URL" app.apk
elif [ -n "$APK_PATH" ] && [ -f "$APK_PATH" ]; then
  echo "Installing APK from path: $APK_PATH"
  adb install -r -d -g "$APK_PATH" || adb install -r "$APK_PATH"
fi

# Ensure runtime permissions are granted if app.apk was downloaded
if [ -f "app.apk" ]; then
  echo "Inspecting APK ABIs vs emulator ABI..."
  EMU_ABI=$(adb shell getprop ro.product.cpu.abi 2>/dev/null | tr -d '\r\n')
  echo "  Emulator ABI: ${EMU_ABI:-unknown}"
  if command -v unzip >/dev/null 2>&1; then
    APK_ABIS=$(unzip -l app.apk 2>/dev/null | awk '/lib\/[^\/]+\// {split($4,a,"/"); print a[2]}' | sort -u | tr '\n' ' ')
    echo "  APK ABIs:     ${APK_ABIS:-none (pure Java/Kotlin)}"
  fi
  echo "Ensuring app runtime permissions are granted..."
  adb install -r -d -g app.apk || adb install -r app.apk
fi

# 2b. Pre-flight check: verify app is installed and does not crash on launch
APP_PKG="${APP_ID:-com.cloudiex.possaku}"
echo "Verifying $APP_PKG is installed and launches cleanly..."
if ! adb shell pm path "$APP_PKG" >/dev/null 2>&1; then
  echo "❌ Package $APP_PKG is not installed on the emulator."
  exit 1
fi
adb logcat -c 2>/dev/null || true
adb shell monkey -p "$APP_PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || true
sleep 5
APP_PID=$(adb shell pidof "$APP_PKG" 2>/dev/null | tr -d '\r\n')
if [ -z "$APP_PID" ]; then
  echo "❌ $APP_PKG crashed or exited immediately after launch!"
  echo "--- Foreground window ---"
  adb shell dumpsys window 2>/dev/null | grep -E "mCurrentFocus|mFocusedApp" || true
  echo "--- Crash logcat ---"
  adb logcat -d -b crash 2>/dev/null || true
  echo "--- Filtered app logcat ---"
  adb logcat -d 2>/dev/null | grep -iE "$APP_PKG|AndroidRuntime|flutter|FATAL|SIGABRT|SIGSEGV" | tail -n 60 || true
  exit 1
fi
echo "✅ $APP_PKG is running (PID: $APP_PID)"

# 3. Resolve target flow (default to regression suite if empty)
TARGET="${TARGET_FLOW:-.maestro/regression_suite.yaml}"

echo "=========================================================="
echo " Executing Target: $TARGET"
echo "=========================================================="

./run_suite.sh "$TARGET"
