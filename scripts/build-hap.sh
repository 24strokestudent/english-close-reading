#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MODE="${1:-debug}"
HARMONY_DIR="$ROOT/harmony"
RUST_DIR="$ROOT/rust/close-reading"
ABI="arm64-v8a"
RUST_TARGET="aarch64-unknown-linux-ohos"

if [ "$MODE" != "debug" ] && [ "$MODE" != "release" ]; then
  echo "Usage: $0 [debug|release]" >&2
  exit 1
fi

find_native_sdk() {
  local candidates=(
    "${OHOS_NATIVE_HOME:-}"
    "${OHOS_SDK_HOME:-}/native"
    "${DEVECO_SDK_HOME:-}/default/openharmony/native"
    "${DEVECO_SDK_HOME:-}/native"
    "${OHOS_BASE_SDK_HOME:-}/native"
    "$HOME/ohos-sdk-unpacked/native/native"
  )
  local candidate
  for candidate in "${candidates[@]}"; do
    if [ -n "$candidate" ] && [ -x "$candidate/llvm/bin/aarch64-unknown-linux-ohos-clang" ]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

find_hvigor() {
  if [ -n "${HVIGORW:-}" ] && [ -x "$HVIGORW" ]; then
    printf '%s\n' "$HVIGORW"
    return 0
  fi
  if command -v hvigorw >/dev/null 2>&1; then
    command -v hvigorw
    return 0
  fi
  local candidates=(
    "${COMMANDLINE_TOOL_DIR:-}/bin/hvigorw"
    "$HOME/ohos-clt/hvigor/bin/hvigorw"
    "$HOME/command-line-tools/bin/hvigorw"
  )
  local candidate
  for candidate in "${candidates[@]}"; do
    if [ -n "$candidate" ] && [ -f "$candidate" ]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

NATIVE_SDK="$(find_native_sdk || true)"
if [ -z "$NATIVE_SDK" ]; then
  echo "OpenHarmony native SDK is missing. Set OHOS_NATIVE_HOME to the directory that contains llvm/ and sysroot/." >&2
  exit 1
fi

CLANG="$NATIVE_SDK/llvm/bin/aarch64-unknown-linux-ohos-clang"
CLANGXX="$NATIVE_SDK/llvm/bin/aarch64-unknown-linux-ohos-clang++"
AR="$NATIVE_SDK/llvm/bin/llvm-ar"
SYSROOT="$NATIVE_SDK/sysroot"

if ! rustup target list --installed | grep -qx "$RUST_TARGET"; then
  echo "Rust target $RUST_TARGET is missing. Install it with: rustup target add $RUST_TARGET" >&2
  exit 1
fi

echo "Building Rust static library for $RUST_TARGET..."
(
  cd "$RUST_DIR"
  export CARGO_TARGET_AARCH64_UNKNOWN_LINUX_OHOS_LINKER="$CLANG"
  export CC_aarch64_unknown_linux_ohos="$CLANG"
  export CXX_aarch64_unknown_linux_ohos="$CLANGXX"
  export AR_aarch64_unknown_linux_ohos="$AR"
  export CFLAGS_aarch64_unknown_linux_ohos="--sysroot=$SYSROOT"
  export CXXFLAGS_aarch64_unknown_linux_ohos="--sysroot=$SYSROOT"
  cargo build --release --locked --features ohos --lib --target "$RUST_TARGET"
)

STATIC_LIB="$RUST_DIR/target/$RUST_TARGET/release/libclose_reading.a"
if [ ! -f "$STATIC_LIB" ]; then
  echo "Rust static library was not produced: $STATIC_LIB" >&2
  exit 1
fi

mkdir -p "$HARMONY_DIR/entry/src/main/libs/$ABI"
cp "$STATIC_LIB" "$HARMONY_DIR/entry/src/main/libs/$ABI/libclose_reading.a"

HVIGOR_BIN="$(find_hvigor || true)"
if [ -z "$HVIGOR_BIN" ]; then
  echo "hvigorw is missing. Install HarmonyOS or OpenHarmony command line tools." >&2
  exit 1
fi

if [ -z "${DEVECO_SDK_HOME:-}" ] && [ -z "${OHOS_BASE_SDK_HOME:-}" ]; then
  echo "Set DEVECO_SDK_HOME to a HarmonyOS SDK, or OHOS_BASE_SDK_HOME to an OpenHarmony SDK." >&2
  exit 1
fi

if command -v ohpm >/dev/null 2>&1; then
  OHPM_BIN="$(command -v ohpm)"
elif [ -x "${COMMANDLINE_TOOL_DIR:-}/bin/ohpm" ]; then
  OHPM_BIN="${COMMANDLINE_TOOL_DIR}/bin/ohpm"
elif [ -x "$HOME/ohos-clt/ohpm/bin/ohpm" ]; then
  OHPM_BIN="$HOME/ohos-clt/ohpm/bin/ohpm"
else
  OHPM_BIN=""
fi

echo "Building $MODE HAP..."
(
  cd "$HARMONY_DIR"
  if [ -n "$OHPM_BIN" ]; then
    "$OHPM_BIN" install --all || "$OHPM_BIN" install
  fi
  if [ "$MODE" = "release" ]; then
    bash "$HVIGOR_BIN" assembleHap --mode module -p product=default -p buildMode=release --no-daemon
  else
    bash "$HVIGOR_BIN" assembleHap --mode module -p product=default -p buildMode=debug --no-daemon
  fi
)

HAP="$(find "$HARMONY_DIR/entry/build" -name '*.hap' | head -n 1 || true)"
if [ -z "$HAP" ]; then
  echo "HAP was not produced." >&2
  exit 1
fi

echo "HAP: $HAP"
ls -lh "$HAP"
if [[ "$HAP" == *unsigned* ]]; then
  echo "This HAP is unsigned. HarmonyOS devices will not install it until a local signing config is provided. Do not commit certificates or profiles."
fi
