#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

APP_DIR="$SCRIPT_DIR/build/MenuLauncher.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

echo "Generating AppIcon.icns..."
swift "$SCRIPT_DIR/scripts/generate_icon.swift" "$RESOURCES_DIR/AppIcon.icns"

echo "Compiling MenuLauncher..."
swiftc -O -parse-as-library -swift-version 5 \
  -target arm64-apple-macosx14.0 \
  -framework AppKit -framework SwiftUI -framework ServiceManagement \
  "$SCRIPT_DIR"/Sources/*.swift \
  -o "$MACOS_DIR/MenuLauncher"

strip -x "$MACOS_DIR/MenuLauncher"
cp "$SCRIPT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"
cp "$SCRIPT_DIR/Resources/wechat_sponsor.jpg" "$RESOURCES_DIR/wechat_sponsor.jpg"

echo "Signing MenuLauncher.app..."
codesign --force --sign - "$APP_DIR"
codesign --verify --verbose "$APP_DIR"

echo "Built: $APP_DIR"
du -sh "$APP_DIR"
