<div align="center">

# MenuLauncher

**不到 1MB 的纯原生 macOS 液态玻璃顶部状态栏启动器**<br>
*A sub-1MB native Liquid Glass menu bar app launcher for macOS*

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-blue?logo=apple)
![Liquid Glass](https://img.shields.io/badge/Liquid%20Glass-macOS%2026%2B%20Ready-38bdf8)
![Size < 1 MB](https://img.shields.io/badge/Size-%3C%201%20MB-22c55e)
![100% Swift](https://img.shields.io/badge/Swift-Pure%20Native-f97316?logo=swift)
![License MIT](https://img.shields.io/badge/License-MIT-slate)

[下载最新版本 Releases](https://github.com/MenuLauncher/menu/releases/latest) · [首次打开说明](#first-open) · [支持作者](#support) · [English](#english)

</div>

---

## ✨ 功能亮点

- **仅驻留顶部状态栏**：设置 `LSUIElement = true`，不占 Dock 栏，也不打扰 `Command + Tab` 切换器。
- **原生透明液态玻璃（Liquid Glass）**：在 macOS 26/27 上采用原生 `NSGlassEffectView` 无边框悬浮面板，无直角阴影边框；macOS 14/15 自动回退到磨砂玻璃材质。
- **120fps 丝滑动画**：后台预渲染高清图标 + `.scrollTransition` 波浪弹簧入场动效 + 局部悬停放大与按压回弹反馈。
- **三滑块实时自由定制**：并排独立调节 **图标大小（44–108）｜ 图标间隔（0–48）｜ 玻璃透明度（0–100%）**，自动记忆保存，可一键收起调节栏。
- **中文 / 拼音 / 英文即时搜索**：支持中文名、英文名、拼音全拼、拼音首字母和 Bundle ID 检索，按回车直接启动首个匹配项；支持「全部 / 常用 / 第三方 / 系统」分类与网格/列表双视图。
- **中英文自动切换**：默认跟随 macOS 系统语言，也可在「支持作者」页面手动切换 `自动 / 中文 / EN`。
- **全面自动扫描**：自动汇总 `/Applications`、`~/Applications`、`/System/Applications`（含 Utilities）、Safari 和访达，并按路径与 Bundle ID 去重。
- **一键开机自启**：面板底部可随时开关开机自启。

---

## 📦 下载与安装

前往 **[GitHub Releases](https://github.com/MenuLauncher/menu/releases/latest)** 下载：
- `MenuLauncher-v1.0.0.dmg`（推荐，内含 `Applications` 快捷入口与首次打开说明）
- `MenuLauncher-v1.0.0-macOS.zip`（解压后拖入「应用程序」文件夹即可）

<a id="first-open"></a>

## ⚠️ 首次打开说明

> 由于本项目目前为 **0 成本免费开源发布**，尚未购买 Apple 开发者认证（¥688/年），首次从浏览器下载并打开时，macOS Gatekeeper 可能会拦截并提示「无法验证开发者」。**只需操作一次，之后永久正常使用。**

1. 将 `MenuLauncher.app` 拖入 **`应用程序（Applications）`** 文件夹。
2. 尝试双击打开 `MenuLauncher`，如果弹出拦截提示，先点击「完成」或「取消」。
3. **方法 A（推荐，纯鼠标操作）**：
   打开 **系统设置 → 隐私与安全性** → 向下滑动找到 `MenuLauncher` → 点击 **「仍要打开」**。
4. **方法 B（终端一行命令）**：
   ```bash
   xattr -cr /Applications/MenuLauncher.app
   ```

---

<a id="support"></a>

## ☕️ 支持作者

> macOS 取消启动台后，我为自己写了这款不到 1MB 的原生液态玻璃启动器并免费开源。如果它每天能帮你省下几秒钟，欢迎请我喝杯咖啡 ☕️ —— **攒够 ¥688 我就去买 Apple 开发者认证。**

<p align="center">
  <img src="Resources/wechat_sponsor.jpg" width="240" alt="微信赞赏码" />
  <br />
  <sub>微信扫一扫 · 赞赏支持（软件内右上角状态栏右键 →「☕️ 支持作者...」也可随时查看）</sub>
</p>

如果你觉得好用，也欢迎点个免费的 **⭐️ Star**，帮助更多人发现它！

---

## 🛠️ 从源码构建

仅需 macOS 自带的 Xcode Command Line Tools，零第三方依赖：

```bash
git clone https://github.com/MenuLauncher/menu.git
cd menu
chmod +x build.sh package_release.sh

# 本地编译
./build.sh

# 打包发布用 Universal DMG + ZIP
./package_release.sh

# 应用扫描自检
./build/MenuLauncher.app/Contents/MacOS/MenuLauncher --self-test
```

---

<a id="english"></a>

## English Overview

**MenuLauncher** is a sub-1MB, zero-dependency, pure-Swift native menu bar app launcher for macOS 14+.

- **Menu Bar Only** (`LSUIElement = true`) — zero Dock clutter, opens instantly from the top status bar.
- **Native Liquid Glass** — uses `NSGlassEffectView` on macOS 26/27 (with `NSVisualEffectView` fallback on macOS 14/15) inside a clean borderless panel with a masked rounded drop shadow.
- **Silky Scroll & Hover Animations** — background pre-rasterized 2× Retina icons, wave-spring `.scrollTransition`, and tactile hover/press physics.
- **Live Layout Sliders** — customize **Icon Size (44–108)**, **Spacing (0–48)**, and **Glass Transparency (0–100%)** in real time.
- **Instant Search & Bilingual UI** — searches English, Chinese, Pinyin, initials, and bundle IDs; automatically switches between English and Chinese based on macOS system language.

### First-Time Launch (macOS Gatekeeper)

Because MenuLauncher is free, open-source, and currently ad-hoc signed (without a paid $99/yr Apple Developer certificate), macOS may block the first launch:

1. Drag `MenuLauncher.app` into `/Applications`.
2. Try opening it once (click **Done** / **Cancel** if blocked).
3. Either go to **System Settings → Privacy & Security → Open Anyway**, or run:
   ```bash
   xattr -cr /Applications/MenuLauncher.app
   ```

### Support the Author

> After macOS removed Launchpad, I built this sub-1MB native Liquid Glass launcher for myself and open-sourced it for free. If it saves you a few seconds every day, feel free to buy me a coffee ☕️ — once donations reach ¥688 ($99), I'll get an Apple Developer certificate.

You can scan the WeChat Appreciation QR code above (or right-click the menu bar icon → **☕️ Support Author...** inside the app). A free **⭐️ Star** on GitHub also helps a ton!

## 📄 License

[MIT License](LICENSE) © 2026 MenuLauncher
