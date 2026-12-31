#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MODE="${1:-debug}"
ANDROID_HOME="${ANDROID_HOME:-$HOME/android-sdk}"
ANDROID_SDK_ROOT="$ANDROID_HOME"
export ANDROID_HOME ANDROID_SDK_ROOT
export ANDROID_NDK_HOME="${ANDROID_NDK_HOME:-$ANDROID_HOME/ndk/26.1.10909125}"

if [ "$MODE" != "debug" ] && [ "$MODE" != "release" ]; then
  echo "Usage: $0 [debug|release]" >&2
  exit 1
fi

if ! command -v cargo-ndk >/dev/null 2>&1; then
  echo "cargo-ndk is missing. Install it with: cargo install cargo-ndk --locked" >&2
  exit 1
fi

echo "Building Rust native libraries..."
(
  cd "$ROOT/rust/close-reading"
  cargo ndk \
    -t arm64-v8a \
    -t armeabi-v7a \
    -t x86_64 \
    -o "$ROOT/android/app/src/main/jniLibs" \
    build --release --features android
)

if [ ! -f "$ROOT/android/local.properties" ]; then
  printf 'sdk.dir=%s\n' "$ANDROID_HOME" > "$ROOT/android/local.properties"
fi

echo "Building $MODE APK..."
(
  cd "$ROOT/android"
  if [ "$MODE" = "release" ]; then
    ./gradlew assembleRelease --no-daemon
  else
    ./gradlew assembleDebug --no-daemon
  fi
)

if [ "$MODE" = "release" ]; then
  if [ -f "$ROOT/android/app/build/outputs/apk/release/app-release.apk" ]; then
    APK="$ROOT/android/app/build/outputs/apk/release/app-release.apk"
  else
    APK="$ROOT/android/app/build/outputs/apk/release/app-release-unsigned.apk"
  fi
else
  APK="$ROOT/android/app/build/outputs/apk/debug/app-debug.apk"
fi

echo "APK: $APK"
ls -lh "$APK"
