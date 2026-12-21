import AppKit
import Foundation
import ServiceManagement
import SwiftUI

@MainActor
final class LauncherViewModel: ObservableObject {
    enum ViewMode: String {
        case grid
        case list
    }

    enum Category: String, CaseIterable, Identifiable {
        case all
        case frequent
        case thirdParty
        case system

        var id: String { rawValue }
    }

    static let minIconSize: Double = 44
    static let maxIconSize: Double = 108
    static let defaultIconSize: Double = 72

    static let minIconSpacing: Double = 0
    static let maxIconSpacing: Double = 48
    static let defaultIconSpacing: Double = 16

    static let minGlassTransparency: Double = 0
    static let maxGlassTransparency: Double = 100
    static let defaultGlassTransparency: Double = 92

    private enum DefaultsKey {
        static let viewMode = "viewMode"
        static let launchCounts = "launchCounts"
        static let iconSize = "iconSize"
        static let iconSpacing = "iconSpacing"
        static let showLayoutControls = "showLayoutControls"
        static let glassTransparency = "glassTransparency"
        static let appLanguage = "appLanguage"
    }

    @Published var apps: [AppItem] = [] {
        didSet { recomputeDerivedState() }
    }
    @Published var searchText: String = "" {
        didSet { recomputeDerivedState() }
    }
    @Published var viewMode: ViewMode {
        didSet {
            UserDefaults.standard.set(viewMode.rawValue, forKey: DefaultsKey.viewMode)
        }
    }
    @Published var selectedCategory: Category = .all {
        didSet { recomputeDerivedState() }
    }
    @Published var isLoading: Bool = false
    @Published var runningBundleIDs: Set<String> = []
    @Published var runningPaths: Set<String> = []
    @Published var launchCounts: [String: Int] {
        didSet {
            UserDefaults.standard.set(launchCounts, forKey: DefaultsKey.launchCounts)
            recomputeDerivedState()
        }
    }
    @Published var iconSize: Double {
        didSet {
            UserDefaults.standard.set(iconSize, forKey: DefaultsKey.iconSize)
        }
    }
    @Published var iconSpacing: Double {
        didSet {
            UserDefaults.standard.set(iconSpacing, forKey: DefaultsKey.iconSpacing)
        }
    }
    @Published var showLayoutControls: Bool {
        didSet {
            UserDefaults.standard.set(showLayoutControls, forKey: DefaultsKey.showLayoutControls)
        }
    }
    @Published var glassTransparency: Double {
        didSet {
            UserDefaults.standard.set(glassTransparency, forKey: DefaultsKey.glassTransparency)
            onGlassTransparencyChanged?(glassTransparency)
        }
    }
    @Published var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: DefaultsKey.appLanguage)
        }
    }
    @Published var showSupportView: Bool = false
    @Published var launchAtLoginEnabled: Bool = false
    @Published var statusBanner: String? = nil
    @Published var isPanelVisible: Bool = true
    @Published private(set) var filteredApps: [AppItem] = []
    @Published private(set) var categoryCounts: [Category: Int] = [:]

    var onClosePopover: (() -> Void)?
    var onGlassTransparencyChanged: ((Double) -> Void)?

    var isChinese: Bool {
        L10n.isChinese(for: language)
    }

    var strings: Strings {
        Strings(isChinese: isChinese)
    }

    lazy var sponsorQRImage: NSImage? = {
        guard let url = Bundle.main.url(forResource: "wechat_sponsor", withExtension: "jpg") else {
            return nil
        }
        return NSImage(contentsOf: url)
    }()

    private var lastDirectoryTimestamps: [String: Date] = [:]
    private var bannerClearWorkItem: DispatchWorkItem?
    private var isScanning: Bool = false

    init() {
        let savedMode = UserDefaults.standard.string(forKey: DefaultsKey.viewMode)
        self.viewMode = ViewMode(rawValue: savedMode ?? "") ?? .grid
        self.launchCounts = (UserDefaults.standard.dictionary(forKey: DefaultsKey.launchCounts) as? [String: Int]) ?? [:]
        let savedSize = UserDefaults.standard.double(forKey: DefaultsKey.iconSize)
        if savedSize >= Self.minIconSize && savedSize <= Self.maxIconSize {
            self.iconSize = savedSize
        } else {
            self.iconSize = Self.defaultIconSize
        }
        if let savedSpacing = UserDefaults.standard.object(forKey: DefaultsKey.iconSpacing) as? Double {
            self.iconSpacing = min(Self.maxIconSpacing, max(Self.minIconSpacing, savedSpacing))
        } else {
            self.iconSpacing = Self.defaultIconSpacing
        }
        if let savedShowControls = UserDefaults.standard.object(forKey: DefaultsKey.showLayoutControls) as? Bool {
            self.showLayoutControls = savedShowControls
        } else {
            self.showLayoutControls = true
        }
        if let savedGlass = UserDefaults.standard.object(forKey: DefaultsKey.glassTransparency) as? Double {
            self.glassTransparency = min(Self.maxGlassTransparency, max(Self.minGlassTransparency, savedGlass))
        } else {
            self.glassTransparency = Self.defaultGlassTransparency
        }
        let savedLanguage = UserDefaults.standard.string(forKey: DefaultsKey.appLanguage)
        self.language = AppLanguage(rawValue: savedLanguage ?? "") ?? .auto
        syncLaunchAtLoginState()
        updateRunningApps()
        recomputeDerivedState()
    }

    private func recomputeDerivedState() {
        let frequentApps = apps
            .filter { (launchCounts[$0.id] ?? 0) > 0 || isRunning($0) }
            .sorted { lhs, rhs in
                let lc = launchCounts[lhs.id] ?? 0
                let rc = launchCounts[rhs.id] ?? 0
                if lc != rc { return lc > rc }
                let lr = isRunning(lhs)
                let rr = isRunning(rhs)
                if lr != rr { return lr && !rr }
                return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
            }
        let thirdPartyApps = apps.filter { !$0.isSystemApp }
        let systemApps = apps.filter { $0.isSystemApp }

        categoryCounts = [
            .all: apps.count,
            .frequent: frequentApps.count,
            .thirdParty: thirdPartyApps.count,
            .system: systemApps.count,
        ]

        let base: [AppItem]
        switch selectedCategory {
        case .all:
            base = apps
        case .frequent:
            base = frequentApps
        case .thirdParty:
            base = thirdPartyApps
        case .system:
            base = systemApps
        }

        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            filteredApps = base
        } else {
            let keywords = trimmed
                .lowercased()
                .split(whereSeparator: { $0.isWhitespace })
                .map(String.init)

            filteredApps = base.filter { app in
                keywords.allSatisfy { app.searchTokens.contains($0) }
            }
        }
    }

    func adjustIconSize(by delta: Double) {
        let clamped = min(Self.maxIconSize, max(Self.minIconSize, iconSize + delta))
        withAnimation(.spring(response: 0.22, dampingFraction: 0.82)) {
            iconSize = clamped
        }
    }

    func resetIconSize() {
        withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
            iconSize = Self.defaultIconSize
        }
    }

    func adjustIconSpacing(by delta: Double) {
        let clamped = min(Self.maxIconSpacing, max(Self.minIconSpacing, iconSpacing + delta))
        withAnimation(.spring(response: 0.22, dampingFraction: 0.82)) {
            iconSpacing = clamped
        }
    }

    func resetIconSpacing() {
        withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
            iconSpacing = Self.defaultIconSpacing
        }
    }

    func adjustGlassTransparency(by delta: Double) {
        let clamped = min(Self.maxGlassTransparency, max(Self.minGlassTransparency, glassTransparency + delta))
        glassTransparency = clamped
    }

    func resetGlassTransparency() {
        glassTransparency = Self.defaultGlassTransparency
    }

    func count(for category: Category) -> Int {
        categoryCounts[category] ?? 0
    }

    func isRunning(_ app: AppItem) -> Bool {
        if let bundleID = app.bundleIdentifier, runningBundleIDs.contains(bundleID) {
            return true
        }
        return runningPaths.contains(app.resolvedPath)
    }

    func updateRunningApps() {
        var ids = Set<String>()
        var paths = Set<String>()
        for running in NSWorkspace.shared.runningApplications {
            if let bid = running.bundleIdentifier {
                ids.insert(bid)
            }
            if let bundleURL = running.bundleURL {
                paths.insert(bundleURL.resolvingSymlinksInPath().standardizedFileURL.path)
            }
        }
        let changed = (ids != runningBundleIDs || paths != runningPaths)
        runningBundleIDs = ids
        runningPaths = paths
        if changed {
            recomputeDerivedState()
        }
    }

    func prepareForOpen(openSupport: Bool = false) {
        if !searchText.isEmpty { searchText = "" }
        if selectedCategory != .all { selectedCategory = .all }
        showSupportView = openSupport
        isPanelVisible = false
        refreshIfNeeded()
        DispatchQueue.main.async { [weak self] in
            withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                self?.isPanelVisible = true
            }
        }
    }

    func openGitHubRepo() {
        onClosePopover?()
        if let url = URL(string: "https://github.com/MenuLauncher/menu") {
            NSWorkspace.shared.open(url)
        }
    }

    func refreshIfNeeded() {
        updateRunningApps()
        syncLaunchAtLoginState()

        let currentTimestamps = AppScanner.directoryTimestamps()
        if apps.isEmpty || currentTimestamps != lastDirectoryTimestamps {
            forceRefresh()
        }
    }

    func forceRefresh() {
        guard !isScanning else { return }
        isScanning = true
        isLoading = apps.isEmpty
        updateRunningApps()

        let timestamps = AppScanner.directoryTimestamps()
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let scanned = AppScanner.scanAllApps()
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.apps = scanned
                self.lastDirectoryTimestamps = timestamps
                self.isLoading = false
                self.isScanning = false
            }
        }
    }

    func launch(_ app: AppItem) {
        launchCounts[app.id, default: 0] += 1
        onClosePopover?()

        let config = NSWorkspace.OpenConfiguration()
        config.activates = true

        NSWorkspace.shared.openApplication(at: app.url, configuration: config) { [weak self] _, error in
            if error != nil {
                DispatchQueue.main.async {
                    let opened = NSWorkspace.shared.open(app.url)
                    if !opened {
                        self?.showTransientBanner(self?.strings.failedToOpen(app.name) ?? "Failed to open \(app.name)")
                    }
                }
            }
        }
    }

    func revealInFinder(_ app: AppItem) {
        onClosePopover?()
        NSWorkspace.shared.activateFileViewerSelecting([app.url])
    }

    private var launchAgentURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/io.github.MenuLauncher.MenuLauncher.plist")
    }

    private func resolveLoginExecutablePath() -> String? {
        let fm = FileManager.default
        let installedExec = "/Applications/MenuLauncher.app/Contents/MacOS/MenuLauncher"
        let currentBundlePath = Bundle.main.bundleURL.resolvingSymlinksInPath().standardizedFileURL.path

        if currentBundlePath.hasPrefix("/Volumes/") {
            return fm.isExecutableFile(atPath: installedExec) ? installedExec : nil
        }
        if fm.isExecutableFile(atPath: installedExec) {
            return installedExec
        }
        return Bundle.main.executableURL?.resolvingSymlinksInPath().path
    }

    private func writeLaunchAgentPlist(executablePath: String) throws {
        let fm = FileManager.default
        let agentsDir = launchAgentURL.deletingLastPathComponent()
        if !fm.fileExists(atPath: agentsDir.path) {
            try fm.createDirectory(at: agentsDir, withIntermediateDirectories: true)
        }

        let plist: [String: Any] = [
            "Label": "io.github.MenuLauncher.MenuLauncher",
            "ProgramArguments": [executablePath],
            "RunAtLoad": true,
            "ProcessType": "Interactive",
        ]
        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        try data.write(to: launchAgentURL, options: .atomic)
    }

    func syncLaunchAtLoginState() {
        let fm = FileManager.default
        if fm.fileExists(atPath: launchAgentURL.path) {
            launchAtLoginEnabled = true
            // Auto-heal executable path if app was moved to /Applications
            if let targetExec = resolveLoginExecutablePath(),
               let existing = NSDictionary(contentsOf: launchAgentURL),
               let args = existing["ProgramArguments"] as? [String],
               args.first != targetExec {
                try? writeLaunchAgentPlist(executablePath: targetExec)
            }
        } else if #available(macOS 13.0, *), SMAppService.mainApp.status == .enabled {
            launchAtLoginEnabled = true
        } else {
            launchAtLoginEnabled = false
        }
    }

    func toggleLaunchAtLogin() {
        let fm = FileManager.default
        if launchAtLoginEnabled {
            try? fm.removeItem(at: launchAgentURL)
            if #available(macOS 13.0, *), SMAppService.mainApp.status == .enabled {
                try? SMAppService.mainApp.unregister()
            }
            launchAtLoginEnabled = false
            showTransientBanner(strings.launchAtLoginDisabled)
        } else {
            guard let execPath = resolveLoginExecutablePath() else {
                showTransientBanner(strings.moveToApplicationsHint)
                return
            }
            do {
                try writeLaunchAgentPlist(executablePath: execPath)
                launchAtLoginEnabled = true
                showTransientBanner(strings.launchAtLoginEnabled)
            } catch {
                showTransientBanner(error.localizedDescription)
            }
        }
    }

    private func showTransientBanner(_ message: String) {
        bannerClearWorkItem?.cancel()
        statusBanner = message
        let work = DispatchWorkItem { [weak self] in
            if self?.statusBanner == message {
                self?.statusBanner = nil
            }
        }
        bannerClearWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0, execute: work)
    }
}
