#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

APP_NAME="MenuLauncher"
VERSION="${VERSION:-1.0.0}"
BUILD_DIR="$SCRIPT_DIR/build"
APP_DIR="$BUILD_DIR/${APP_NAME}.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
DIST_DIR="$SCRIPT_DIR/dist"
STAGE_DIR="/tmp/${APP_NAME}-dmg-stage"
TMP_BIN_ARM="/tmp/${APP_NAME}-arm64"
TMP_BIN_X64="/tmp/${APP_NAME}-x86_64"

rm -rf "$APP_DIR" "$DIST_DIR" "$STAGE_DIR" "$TMP_BIN_ARM" "$TMP_BIN_X64"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR" "$DIST_DIR" "$STAGE_DIR"

echo "1/5 Generating AppIcon.icns..."
swift "$SCRIPT_DIR/scripts/generate_icon.swift" "$RESOURCES_DIR/AppIcon.icns"

echo "2/5 Compiling ${APP_NAME}..."
swiftc -O -parse-as-library -swift-version 5 \
  -target arm64-apple-macosx14.0 \
  -framework AppKit -framework SwiftUI -framework ServiceManagement -framework QuartzCore \
  "$SCRIPT_DIR"/Sources/*.swift \
  -o "$TMP_BIN_ARM"

if swiftc -O -parse-as-library -swift-version 5 \
  -target x86_64-apple-macosx14.0 \
  -framework AppKit -framework SwiftUI -framework ServiceManagement -framework QuartzCore \
  "$SCRIPT_DIR"/Sources/*.swift \
  -o "$TMP_BIN_X64" 2>/dev/null; then
  echo "    Merging Universal binary (arm64 + x86_64)..."
  /usr/bin/lipo -create "$TMP_BIN_ARM" "$TMP_BIN_X64" -output "$MACOS_DIR/$APP_NAME"
else
  echo "    x86_64 build skipped; packaging arm64 binary..."
  cp "$TMP_BIN_ARM" "$MACOS_DIR/$APP_NAME"
fi
rm -f "$TMP_BIN_ARM" "$TMP_BIN_X64"

strip -x "$MACOS_DIR/$APP_NAME"
cp "$SCRIPT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"
cp "$SCRIPT_DIR/Resources/wechat_sponsor.jpg" "$RESOURCES_DIR/wechat_sponsor.jpg"

echo "3/5 Signing ${APP_NAME}.app (ad-hoc)..."
codesign --force --sign - "$APP_DIR"
codesign --verify --verbose "$APP_DIR"
echo "    Bundle size: $(du -sh "$APP_DIR" | awk '{print $1}')"

echo "4/5 Staging DMG contents with First Open Guide..."
cp -R "$APP_DIR" "$STAGE_DIR/${APP_NAME}.app"
ln -s /Applications "$STAGE_DIR/Applications"

cat > "$STAGE_DIR/首次打开说明 (First Open Guide).txt" <<'EOF'
MenuLauncher — 首次打开说明 / First-Time Launch Guide
=====================================================

由于目前尚未购买 Apple 开发者认证（¥688/年），首次从网络下载后打开时，
macOS 可能会提示「无法验证开发者」或「已损坏，无法打开」。
请放心，本项目完全免费且源代码在 GitHub 公开：
https://github.com/MenuLauncher/menu

-----------------------------------------------------
【中文安装步骤】
-----------------------------------------------------
1. 将 MenuLauncher.app 拖到旁边的「Applications（应用程序）」文件夹中。
2. 尝试双击打开 MenuLauncher（如果出现拦截提示，点击「完成」或「取消」）。

方法 A（推荐，纯鼠标操作）：
  打开「系统设置」→「隐私与安全性」→ 向下滑动找到被拦截的 MenuLauncher
  → 点击「仍要打开」，之后即可永久正常使用。

方法 B（终端一行命令）：
  打开「终端」App，粘贴并回车执行：
  xattr -cr /Applications/MenuLauncher.app

-----------------------------------------------------
【English Instructions】
-----------------------------------------------------
Because this free, open-source app is currently signed ad-hoc (without a
paid $99/yr Apple Developer certificate), macOS Gatekeeper may block the
first launch. Full source code is public at:
https://github.com/MenuLauncher/menu

1. Drag MenuLauncher.app into the "Applications" folder next to it.
2. Double-click MenuLauncher (if blocked, click "Done" or "Cancel").

Option A (GUI — Recommended):
  Open System Settings → Privacy & Security → scroll down to MenuLauncher
  → click "Open Anyway". You only need to do this once.

Option B (Terminal one-liner):
  xattr -cr /Applications/MenuLauncher.app

-----------------------------------------------------
☕️ 支持作者 / Support the Author
-----------------------------------------------------
macOS 取消启动台后，我为自己写了这款不到 1MB 的原生液态玻璃启动器并免费开源。
如果它每天能帮你省下几秒钟，欢迎请我喝杯咖啡 ☕️ —— 攒够 ¥688 我就去买
Apple 开发者认证！

（点击右上角状态栏图标 → 右键菜单 →「☕️ 支持作者...」即可查看微信赞赏码）
EOF

DMG_PATH="$DIST_DIR/${APP_NAME}-v${VERSION}.dmg"
ZIP_PATH="$DIST_DIR/${APP_NAME}-v${VERSION}-macOS.zip"

echo "5/5 Creating DMG and ZIP archives..."
/usr/bin/hdiutil create -volname "$APP_NAME" -srcfolder "$STAGE_DIR" -ov -format UDZO "$DMG_PATH"
/usr/bin/ditto -c -k --sequesterRsrc --keepParent "$APP_DIR" "$ZIP_PATH"
rm -rf "$STAGE_DIR"

echo ""
echo "Release artifacts ready:"
ls -lh "$DMG_PATH" "$ZIP_PATH"
echo ""
echo "SHA-256 Checksums:"
shasum -a 256 "$DMG_PATH" "$ZIP_PATH"
