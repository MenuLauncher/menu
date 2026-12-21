import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case auto
    case zh
    case en

    var id: String { rawValue }
}

enum L10n {
    static func isChinese(for preference: AppLanguage) -> Bool {
        switch preference {
        case .zh:
            return true
        case .en:
            return false
        case .auto:
            let preferred = Locale.preferredLanguages.first?.lowercased() ?? "en"
            return preferred.hasPrefix("zh")
        }
    }
}

struct Strings {
    let isChinese: Bool

    // Search & Header
    var searchPlaceholder: String {
        isChinese ? "搜索应用（支持中文 / 英文 / 拼音首字母）..." : "Search apps..."
    }
    var clearSearch: String {
        isChinese ? "清空搜索" : "Clear search"
    }
    var gridViewTooltip: String {
        isChinese ? "网格视图" : "Grid View"
    }
    var listViewTooltip: String {
        isChinese ? "列表视图" : "List View"
    }
    var layoutToggleTooltip: String {
        isChinese ? "显示/隐藏大小、间隔与透明度调节" : "Show/Hide Size, Gap & Glass Controls"
    }
    var rescanTooltip: String {
        isChinese ? "重新扫描应用" : "Rescan Apps"
    }

    // Categories
    func categoryTitle(_ category: LauncherViewModel.Category) -> String {
        switch category {
        case .all:
            return isChinese ? "全部" : "All"
        case .frequent:
            return isChinese ? "常用" : "Frequent"
        case .thirdParty:
            return isChinese ? "第三方" : "Apps"
        case .system:
            return isChinese ? "系统" : "System"
        }
    }

    // Content states
    var scanningApps: String {
        isChinese ? "正在扫描电脑中的应用..." : "Scanning applications..."
    }
    func noMatchingApps(query: String) -> String {
        isChinese ? "未找到匹配「\(query)」的应用" : "No apps matching \"\(query)\""
    }
    var noFrequentApps: String {
        isChinese ? "暂无常用或运行中的应用" : "No frequent or running apps yet"
    }
    var noAppsFound: String {
        isChinese ? "未找到应用" : "No applications found"
    }

    // Context menu & badges
    func openApp(_ name: String) -> String {
        isChinese ? "打开 \(name)" : "Open \(name)"
    }
    var showInFinder: String {
        isChinese ? "在访达中显示" : "Show in Finder"
    }
    var runningBadge: String {
        isChinese ? "运行中" : "Running"
    }

    // Sliders
    var sizeLabel: String { isChinese ? "大小" : "Size" }
    var smallerIconsTooltip: String { isChinese ? "缩小图标" : "Smaller Icons" }
    var largerIconsTooltip: String { isChinese ? "放大图标" : "Larger Icons" }
    var sizeSliderTooltip: String { isChinese ? "拖动调节图标大小" : "Drag to adjust icon size" }
    var sizeResetTooltip: String { isChinese ? "当前图标大小（点击恢复默认 72）" : "Icon size (click to reset to 72)" }

    var gapLabel: String { isChinese ? "间隔" : "Gap" }
    var smallerGapTooltip: String { isChinese ? "减小图标间隔" : "Smaller Gap" }
    var largerGapTooltip: String { isChinese ? "增大图标间隔" : "Larger Gap" }
    var gapSliderTooltip: String { isChinese ? "拖动调节图标间隔" : "Drag to adjust icon spacing" }
    var gapResetTooltip: String { isChinese ? "当前图标间隔（点击恢复默认 16）" : "Icon spacing (click to reset to 16)" }

    var glassLabel: String { isChinese ? "透明" : "Glass" }
    var moreFrostedTooltip: String { isChinese ? "降低透明度（更磨砂）" : "More Frosted" }
    var moreTransparentTooltip: String { isChinese ? "提高透明度（更通透）" : "More Transparent" }
    var glassSliderTooltip: String { isChinese ? "拖动调节玻璃透明度" : "Drag to adjust glass transparency" }
    var glassResetTooltip: String { isChinese ? "当前玻璃透明度（点击恢复默认 92%）" : "Glass transparency (click to reset to 92%)" }

    // Footer
    func totalApps(_ count: Int) -> String {
        isChinese ? "共 \(count) 个应用" : "\(count) Apps"
    }
    func filteredApps(shown: Int, total: Int) -> String {
        isChinese ? "显示 \(shown) / \(total) 个应用" : "Showing \(shown) of \(total)"
    }
    var supportButton: String {
        isChinese ? "☕️ 支持作者" : "☕️ Support"
    }
    var supportTooltip: String {
        isChinese ? "关于 MenuLauncher 与支持作者" : "About MenuLauncher & Support Author"
    }
    var launchAtLogin: String {
        isChinese ? "开机自启" : "Launch at Login"
    }
    var quit: String {
        isChinese ? "退出" : "Quit"
    }
    var quitTooltip: String {
        isChinese ? "退出 MenuLauncher" : "Quit MenuLauncher"
    }

    // Status banners
    var launchAtLoginEnabled: String {
        isChinese ? "已开启开机自启" : "Launch at Login enabled"
    }
    var launchAtLoginDisabled: String {
        isChinese ? "已取消开机自启" : "Launch at Login disabled"
    }
    var moveToApplicationsHint: String {
        isChinese ? "请先将 MenuLauncher 移至「应用程序」文件夹再设置自启" : "Move MenuLauncher.app to /Applications first"
    }
    func failedToOpen(_ name: String) -> String {
        isChinese ? "无法打开「\(name)」" : "Failed to open \"\(name)\""
    }

    // Status bar item & context menu
    var statusItemTooltip: String {
        isChinese ? "MenuLauncher（左键打开，右键菜单）" : "MenuLauncher (Left-click to open, Right-click for menu)"
    }
    var menuOpenPanel: String {
        isChinese ? "打开应用面板" : "Open MenuLauncher"
    }
    var menuRescan: String {
        isChinese ? "重新扫描应用" : "Rescan Applications"
    }
    var menuSupport: String {
        isChinese ? "☕️ 支持作者..." : "☕️ Support Author..."
    }
    var menuQuit: String {
        isChinese ? "退出 MenuLauncher" : "Quit MenuLauncher"
    }

    // Support / About view
    var appSubtitle: String {
        isChinese ? "纯原生液态玻璃状态栏启动器" : "Native Liquid Glass Menu Bar Launcher"
    }
    var supportMessage: String {
        if isChinese {
            return "macOS 取消启动台后，我为自己写了这款不到 1MB 的原生液态玻璃启动器并免费开源。如果它每天能帮你省下几秒钟，欢迎请我喝杯咖啡 ☕️ —— 攒够 ¥688 我就去买 Apple 开发者认证。"
        } else {
            return "After macOS removed Launchpad, I built this sub-1MB native Liquid Glass launcher for myself and open-sourced it for free. If it saves you a few seconds every day, feel free to buy me a coffee ☕️ — once donations reach ¥688 ($99), I'll get an Apple Developer certificate."
        }
    }
    var qrCaption: String {
        isChinese ? "微信扫一扫 · 赞赏支持" : "Scan with WeChat to Support"
    }
    var starOnGitHub: String {
        isChinese ? "⭐️ GitHub 点个 Star" : "⭐️ Star on GitHub"
    }
    var backToApps: String {
        isChinese ? "返回应用列表" : "Back to Apps"
    }

    func languageOptionTitle(_ option: AppLanguage) -> String {
        switch option {
        case .auto:
            return isChinese ? "自动" : "Auto"
        case .zh:
            return "中文"
        case .en:
            return "EN"
        }
    }
}
