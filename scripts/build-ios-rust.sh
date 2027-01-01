#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RUST_DIR="$ROOT/rust/close-reading"
LIB_DIR="$ROOT/ios/Native/lib"
REQUESTED="${1:-auto}"

if ! command -v cargo >/dev/null 2>&1; then
  echo "cargo is missing. Install Rust and add \$HOME/.cargo/bin to PATH." >&2
  exit 1
fi

if ! command -v xcrun >/dev/null 2>&1; then
  echo "xcrun is missing. iOS Rust libraries must be built on macOS with Xcode." >&2
  exit 1
fi

resolve_target() {
  local requested="$1"
  case "$requested" in
    auto)
      case "${PLATFORM_NAME:-iphoneos}" in
        iphonesimulator)
          printf '%s\n' "aarch64-apple-ios-sim"
          ;;
        *)
          printf '%s\n' "aarch64-apple-ios"
          ;;
      esac
      ;;
    device|iphoneos|aarch64-apple-ios)
      printf '%s\n' "aarch64-apple-ios"
      ;;
    simulator|iphonesimulator|aarch64-apple-ios-sim)
      printf '%s\n' "aarch64-apple-ios-sim"
      ;;
    *)
      echo "Usage: $0 [auto|device|simulator]" >&2
      exit 1
      ;;
  esac
}

sdk_for_target() {
  case "$1" in
    aarch64-apple-ios-sim) printf '%s\n' "iphonesimulator" ;;
    *) printf '%s\n' "iphoneos" ;;
  esac
}

build_one() {
  local target="$1"
  local sdk
  sdk="$(sdk_for_target "$target")"

  if ! rustup target list --installed | grep -qx "$target"; then
    echo "Rust target $target is missing. Install it with: rustup target add $target" >&2
    exit 1
  fi

  echo "Building libclose_reading.a for $target..."
  (
    cd "$RUST_DIR"
    export IPHONEOS_DEPLOYMENT_TARGET="${IPHONEOS_DEPLOYMENT_TARGET:-16.0}"
    export SDKROOT
    SDKROOT="$(xcrun --sdk "$sdk" --show-sdk-path)"
    cargo build --release --locked --features ios --lib --target "$target"
  )

  local static_lib="$RUST_DIR/target/$target/release/libclose_reading.a"
  if [ ! -f "$static_lib" ]; then
    echo "Rust static library was not produced: $static_lib" >&2
    exit 1
  fi

  mkdir -p "$LIB_DIR"
  cp "$static_lib" "$LIB_DIR/libclose_reading.a"
  echo "Copied $static_lib -> $LIB_DIR/libclose_reading.a"
}

TARGET="$(resolve_target "$REQUESTED")"
build_one "$TARGET"
