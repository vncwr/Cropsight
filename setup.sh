#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO_ROOT"
TARGET="${1:-}"

echo ""
echo "============================================================"
echo "  CropSight v2 - 1-Click Setup & Multi-Platform Launcher"
echo "============================================================"

ensure_tool_macos_brew() {
  if ! command -v brew >/dev/null 2>&1; then
    echo "[*] Homebrew not found. Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    eval "$(/opt/homebrew/bin/brew shellenv 2>/dev/null || /usr/local/bin/brew shellenv 2>/dev/null || true)"
  fi
}

ensure_git() {
  if command -v git >/dev/null 2>&1; then
    echo "[OK] Git found."
    return
  fi
  echo "[*] Installing Git..."
  if [[ "$OSTYPE" == "darwin"* ]]; then
    xcode-select --install 2>/dev/null || (ensure_tool_macos_brew && brew install git)
  elif command -v apt-get >/dev/null 2>&1; then
    sudo apt-get update && sudo apt-get install -y git curl unzip xz-utils zip libglu1-mesa
  elif command -v dnf >/dev/null 2>&1; then
    sudo dnf install -y git curl unzip xz zip mesa-libGLU
  fi
}

ensure_flutter() {
  if [ -d "$HOME/flutter/bin" ] && [[ ":$PATH:" != *":$HOME/flutter/bin:"* ]]; then
    export PATH="$HOME/flutter/bin:$PATH"
  fi
  if command -v flutter >/dev/null 2>&1; then
    echo "[OK] Flutter found: $(command -v flutter)"
    return
  fi

  echo "[*] Flutter SDK not found. Installing automatically..."
  if [[ "$OSTYPE" == "darwin"* ]]; then
    ensure_tool_macos_brew
    brew install --cask flutter
  elif command -v snap >/dev/null 2>&1; then
    sudo snap install flutter --classic
  else
    git clone https://github.com/flutter/flutter.git -b stable --depth 1 "$HOME/flutter"
    export PATH="$HOME/flutter/bin:$PATH"
    for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
      if [ -f "$rc" ] && ! grep -q 'flutter/bin' "$rc"; then
        echo 'export PATH="$HOME/flutter/bin:$PATH"' >> "$rc"
      fi
    done
  fi
  flutter --version
}

ensure_jdk17() {
  if command -v java >/dev/null 2>&1; then
    echo "[OK] Java found."
    return
  fi
  echo "[*] Installing JDK 17 (required for Android Gradle & sdkmanager)..."
  if [[ "$OSTYPE" == "darwin"* ]]; then
    ensure_tool_macos_brew
    brew install --cask temurin@17
  elif command -v apt-get >/dev/null 2>&1; then
    sudo apt-get update && sudo apt-get install -y openjdk-17-jdk curl unzip
  elif command -v dnf >/dev/null 2>&1; then
    sudo dnf install -y java-17-openjdk-devel curl unzip
  fi
}

find_android_sdk() {
  for cand in "${ANDROID_HOME:-}" "${ANDROID_SDK_ROOT:-}" "$HOME/Library/Android/sdk" "$HOME/Android/Sdk"; do
    if [ -n "$cand" ] && [ -d "$cand" ]; then
      echo "$cand"
      return 0
    fi
  done
  return 1
}

ensure_android_sdk() {
  local need_emu="${1:-0}"
  ensure_jdk17

  local sdk
  if ! sdk="$(find_android_sdk)"; then
    if [[ "$OSTYPE" == "darwin"* ]]; then
      sdk="$HOME/Library/Android/sdk"
    else
      sdk="$HOME/Android/Sdk"
    fi
    mkdir -p "$sdk"
  fi

  local sdkmgr="$sdk/cmdline-tools/latest/bin/sdkmanager"
  if [ ! -x "$sdkmgr" ]; then
    echo "[*] Android SDK Command-Line Tools not found. Downloading from Google..."
    local plat="linux"
    [[ "$OSTYPE" == "darwin"* ]] && plat="mac"
    local zip_name
    zip_name="$(curl -fsSL https://dl.google.com/android/repository/repository2-3.xml | grep -oE "commandlinetools-${plat}-[0-9]+_latest\.zip" | sort -u | tail -n 1 || true)"
    [ -z "$zip_name" ] && zip_name="commandlinetools-${plat}-9862592_latest.zip"
    local tmp_zip="/tmp/${zip_name}"
    local tmp_dir="/tmp/android_cmdline_extract"
    rm -rf "$tmp_dir" && mkdir -p "$tmp_dir"
    curl -fL "https://dl.google.com/android/repository/${zip_name}" -o "$tmp_zip"
    unzip -q "$tmp_zip" -d "$tmp_dir"
    rm -f "$tmp_zip"
    mkdir -p "$sdk/cmdline-tools"
    rm -rf "$sdk/cmdline-tools/latest"
    mv "$tmp_dir/cmdline-tools" "$sdk/cmdline-tools/latest"
    rm -rf "$tmp_dir"
  fi

  export ANDROID_HOME="$sdk"
  export ANDROID_SDK_ROOT="$sdk"
  export PATH="$sdk/platform-tools:$sdk/emulator:$sdk/cmdline-tools/latest/bin:$PATH"
  echo "sdk.dir=$sdk" > android/local.properties

  if [ ! -x "$sdk/platform-tools/adb" ] || [ ! -d "$sdk/platforms/android-35" ]; then
    echo "[*] Installing Android SDK platform-tools, Android 35 platform & build-tools..."
    yes | "$sdkmgr" --sdk_root="$sdk" --licenses >/dev/null 2>&1 || true
    "$sdkmgr" --sdk_root="$sdk" "platform-tools" "platforms;android-35" "build-tools;35.0.0"
  fi

  if [ "$need_emu" = "1" ]; then
    local abi="x86_64"
    [[ "$(uname -m)" == "arm64" || "$(uname -m)" == "aarch64" ]] && abi="arm64-v8a"
    local sys_img="system-images;android-34;google_apis;${abi}"
    if [ ! -x "$sdk/emulator/emulator" ]; then
      echo "[*] Installing Android Emulator & API 34 system image ($abi)..."
      yes | "$sdkmgr" --sdk_root="$sdk" --licenses >/dev/null 2>&1 || true
      "$sdkmgr" --sdk_root="$sdk" "emulator" "$sys_img"
    fi
    if [ -z "$("$sdk/emulator/emulator" -list-avds 2>/dev/null || true)" ]; then
      [ ! -d "$sdk/system-images/android-34/google_apis/${abi}" ] && "$sdkmgr" --sdk_root="$sdk" "$sys_img"
      echo "[*] Creating Android Virtual Device 'CropSight_Pixel'..."
      echo "no" | "$sdk/cmdline-tools/latest/bin/avdmanager" create avd -n "CropSight_Pixel" -k "$sys_img" --force
    fi
  fi

  flutter config --android-sdk "$sdk" >/dev/null 2>&1 || true
  echo "[OK] Android SDK ready: $sdk"
}

configure_existing_android() {
  local sdk
  if sdk="$(find_android_sdk)"; then
    echo "sdk.dir=$sdk" > android/local.properties
    echo "[OK] Android SDK configured: $sdk"
  else
    rm -f android/local.properties
    echo "[i] Android SDK not found yet (will auto-install if you choose Android / APK)."
  fi
}

load_dart_defines() {
  DART_DEFINES=()
  if [ -f ".env" ]; then
    while IFS='=' read -r k v; do
      k="${k// /}"
      [[ -z "$k" || "$k" == \#* ]] && continue
      v="${v%$'\r'}"
      if [ -n "$v" ] && [[ "$k" == "OPENWEATHER_API_KEY" || "$k" == "GROQ_API_KEY" ]]; then
        DART_DEFINES+=("--dart-define=$k=$v")
      fi
    done < .env
  fi
}

launch_web_release() {
  echo "[*] Building release Web bundle (with Edge-AI WASM)..."
  flutter build web --release "${DART_DEFINES[@]}"
  local url="http://127.0.0.1:8765/"
  echo "[*] Opening $url ..."
  if [[ "$OSTYPE" == "darwin"* ]]; then
    (sleep 1 && open "$url") &
  else
    (sleep 1 && xdg-open "$url" >/dev/null 2>&1) &
  fi
  dart run tool/serve_web.dart --port=8765
}

launch_android() {
  ensure_android_sdk 1
  if ! adb devices | grep -qE '[[:space:]]device$'; then
    local avd
    avd="$(emulator -list-avds | head -n 1 || true)"
    if [ -n "$avd" ]; then
      echo "[*] Booting Android Emulator ($avd)..."
      nohup emulator -avd "$avd" >/dev/null 2>&1 &
      adb wait-for-device
      while [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" != "1" ]; do
        sleep 2
      done
      echo "[OK] Emulator booted."
    fi
  fi
  flutter run "${DART_DEFINES[@]}"
}

launch_ios() {
  if [[ "$OSTYPE" != "darwin"* ]]; then
    echo "[ERROR] iOS builds require macOS with Xcode."
    exit 1
  fi
  if ! command -v pod >/dev/null 2>&1; then
    echo "[*] Installing CocoaPods..."
    ensure_tool_macos_brew
    brew install cocoapods
  fi
  open -a Simulator >/dev/null 2>&1 || true
  flutter run -d ios "${DART_DEFINES[@]}"
}

ensure_git
ensure_flutter
flutter config --enable-web >/dev/null 2>&1 || true
if [[ "$OSTYPE" == "darwin"* ]]; then
  flutter config --enable-macos-desktop >/dev/null 2>&1 || true
else
  flutter config --enable-linux-desktop >/dev/null 2>&1 || true
fi
configure_existing_android
chmod +x android/gradlew 2>/dev/null || true

echo "[*] Installing Flutter / Dart dependencies (flutter pub get)..."
flutter pub get
echo "[OK] All Flutter dependencies installed."

load_dart_defines

case "${TARGET,,}" in
  setup-only) exit 0 ;;
  web)        launch_web_release; exit 0 ;;
  web-dev)    flutter run -d chrome "${DART_DEFINES[@]}"; exit $? ;;
  android)    launch_android; exit $? ;;
  ios)        launch_ios; exit $? ;;
  desktop)    flutter run "${DART_DEFINES[@]}"; exit $? ;;
  build-web)  flutter build web --release "${DART_DEFINES[@]}"; exit $? ;;
  build-apk)  ensure_android_sdk 0; flutter build apk --release "${DART_DEFINES[@]}"; exit $? ;;
  build-ios)  flutter build ios --release --no-codesign "${DART_DEFINES[@]}"; exit $? ;;
  test)       flutter analyze && flutter test -r expanded; exit $? ;;
esac

echo ""
echo "Choose how to run or build CropSight v2 (missing SDKs/emulators auto-install):"
echo "  [1] Run on Web (Build & open in browser - fastest, zero heavy SDK)"
echo "  [2] Run on Web Dev Mode (flutter run -d chrome)"
echo "  [3] Run on Android (auto-installs JDK 17 + Android SDK + Emulator if needed)"
echo "  [4] Run on iOS Simulator / iPhone (macOS)"
echo "  [5] Run on Desktop (macOS / Linux)"
echo "  [6] Build Release Bundles (Web + Android APK)"
echo "  [7] Run Code Analyzer & Unit Tests"
echo "  [0] Exit (setup complete)"
echo ""
read -r -p "Select option [1-7, default=1]: " choice
choice="${choice:-1}"

case "$choice" in
  1) launch_web_release ;;
  2) flutter run -d chrome "${DART_DEFINES[@]}" ;;
  3) launch_android ;;
  4) launch_ios ;;
  5)
    if [[ "$OSTYPE" == "darwin"* ]]; then
      flutter run -d macos "${DART_DEFINES[@]}"
    else
      flutter run -d linux "${DART_DEFINES[@]}"
    fi
    ;;
  6)
    flutter build web --release "${DART_DEFINES[@]}"
    ensure_android_sdk 0
    flutter build apk --release "${DART_DEFINES[@]}"
    ;;
  7)
    flutter analyze && flutter test -r expanded
    ;;
  0) echo "Setup complete." ;;
  *) echo "Invalid option."; exit 1 ;;
esac
