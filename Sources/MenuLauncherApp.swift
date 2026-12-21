import AppKit
import QuartzCore
import SwiftUI

@main
struct MenuLauncherMain {
    static func main() {
        let args = CommandLine.arguments
        if args.contains("--self-test") {
            let apps = AppScanner.scanAllApps()
            print("SELF_TEST_OK count=\(apps.count)")
            for app in apps.prefix(15) {
                print(" - \(app.name) [raw=\(app.rawName)] -> \(app.url.path)")
            }
            Foundation.exit(apps.isEmpty ? 1 : 0)
        }

        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)

        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}

final class GlassLauncherPanel: NSPanel {
    var onCancel: (() -> Void)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func cancelOperation(_ sender: Any?) {
        onCancel?()
    }
}

final class ShadowContainerView: NSView {
    var onBackgroundClick: (() -> Void)?

    override func mouseDown(with event: NSEvent) {
        onBackgroundClick?()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var statusItem: NSStatusItem!
    private var panel: GlassLauncherPanel!
    private weak var glassEffectView: NSView?
    private let viewModel = LauncherViewModel()
    private var globalMouseMonitor: Any?

    private let cardSize = NSSize(width: 600, height: 650)
    private let shadowMargin: CGFloat = 24
    private let cornerRadius: CGFloat = 22
    private var outerPanelSize: NSSize {
        NSSize(width: cardSize.width + shadowMargin * 2, height: cardSize.height + shadowMargin * 2)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        viewModel.onClosePopover = { [weak self] in
            self?.closePanel()
        }
        viewModel.onGlassTransparencyChanged = { [weak self] value in
            self?.applyGlassTransparency(value)
        }

        configureStatusItem()
        configurePanel()
        applyGlassTransparency(viewModel.glassTransparency)

        // Pre-warm app list so the very first click opens instantaneously
        viewModel.forceRefresh()
    }

    private func configureStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        guard let button = statusItem.button else { return }

        if let symbol = NSImage(systemSymbolName: "square.grid.2x2.fill", accessibilityDescription: "应用启动器") {
            symbol.isTemplate = true
            button.image = symbol
        } else {
            button.title = "⌘"
        }

        button.toolTip = viewModel.strings.statusItemTooltip
        button.target = self
        button.action = #selector(handleStatusBarClick(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    private func configurePanel() {
        let totalRect = NSRect(origin: .zero, size: outerPanelSize)
        let cardRect = NSRect(x: shadowMargin, y: shadowMargin, width: cardSize.width, height: cardSize.height)

        let panel = GlassLauncherPanel(
            contentRect: totalRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        // Disable WindowServer rectangular shadow/rim bezel so no 90-degree outline appears outside rounded glass
        panel.hasShadow = false
        panel.level = .statusBar
        panel.isMovableByWindowBackground = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        panel.delegate = self
        panel.onCancel = { [weak self] in
            self?.closePanel()
        }

        let container = ShadowContainerView(frame: totalRect)
        container.wantsLayer = true
        container.onBackgroundClick = { [weak self] in
            self?.closePanel()
        }

        // Pure rounded-rect outer drop shadow masked outside the card so transparent glass stays completely clean
        let shadowHost = CALayer()
        shadowHost.frame = totalRect

        let caster = CALayer()
        caster.frame = cardRect
        caster.shadowPath = CGPath(
            roundedRect: CGRect(origin: .zero, size: cardSize).insetBy(dx: 0.5, dy: 0.5),
            cornerWidth: cornerRadius,
            cornerHeight: cornerRadius,
            transform: nil
        )
        caster.shadowColor = NSColor.black.cgColor
        caster.shadowOpacity = 0.22
        caster.shadowRadius = 14
        caster.shadowOffset = CGSize(width: 0, height: -5)
        shadowHost.addSublayer(caster)

        let cutout = CAShapeLayer()
        let maskPath = CGMutablePath()
        maskPath.addRect(totalRect)
        maskPath.addPath(
            CGPath(
                roundedRect: cardRect,
                cornerWidth: cornerRadius,
                cornerHeight: cornerRadius,
                transform: nil
            )
        )
        cutout.path = maskPath
        cutout.fillRule = .evenOdd
        shadowHost.mask = cutout

        container.layer?.addSublayer(shadowHost)

        let hostingView = NSHostingView(rootView: LauncherView(viewModel: viewModel))
        hostingView.frame = NSRect(origin: .zero, size: cardSize)
        hostingView.autoresizingMask = [.width, .height]

        if #available(macOS 26.0, *) {
            let glassView = NSGlassEffectView(frame: cardRect)
            glassView.cornerRadius = cornerRadius
            glassView.style = .clear
            glassView.contentView = hostingView
            container.addSubview(glassView)
            self.glassEffectView = glassView
        } else {
            let visualEffect = NSVisualEffectView(frame: cardRect)
            visualEffect.blendingMode = .behindWindow
            visualEffect.material = .hudWindow
            visualEffect.state = .active
            visualEffect.wantsLayer = true
            visualEffect.layer?.cornerRadius = cornerRadius
            visualEffect.layer?.masksToBounds = true
            visualEffect.addSubview(hostingView)
            container.addSubview(visualEffect)
            self.glassEffectView = visualEffect
        }

        panel.contentView = container
        self.panel = panel
    }

    private func applyGlassTransparency(_ value: Double) {
        let t = max(0.0, min(1.0, value / 100.0))
        if #available(macOS 26.0, *), let glassView = glassEffectView as? NSGlassEffectView {
            if t >= 0.55 {
                glassView.style = .clear
                if t >= 0.96 {
                    glassView.tintColor = nil
                } else {
                    let alpha = ((0.96 - t) / 0.41) * 0.34
                    glassView.tintColor = NSColor.windowBackgroundColor.withAlphaComponent(alpha)
                }
            } else {
                glassView.style = .regular
                let alpha = ((0.55 - t) / 0.55) * 0.78
                glassView.tintColor = NSColor.windowBackgroundColor.withAlphaComponent(alpha)
            }
        } else if let visualEffect = glassEffectView as? NSVisualEffectView {
            visualEffect.alphaValue = max(0.35, 1.0 - t * 0.45)
        }
    }

    @objc private func handleStatusBarClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            togglePanel()
            return
        }

        if event.type == .rightMouseUp || event.modifierFlags.contains(.control) {
            closePanel()
            showContextMenu(from: sender)
        } else {
            togglePanel()
        }
    }

    private func togglePanel() {
        if panel.isVisible {
            closePanel()
        } else {
            openPanel()
        }
    }

    private func isMouseOverStatusButton() -> Bool {
        guard let button = statusItem.button,
              let buttonWindow = button.window else { return false }
        let rectInWindow = button.convert(button.bounds, to: nil)
        let screenRect = buttonWindow.convertToScreen(rectInWindow)
        return screenRect.insetBy(dx: -2, dy: -2).contains(NSEvent.mouseLocation)
    }

    private func openPanel(showSupport: Bool = false) {
        guard let button = statusItem.button,
              let buttonWindow = button.window else { return }

        let rectInWindow = button.convert(button.bounds, to: nil)
        let buttonScreenRect = buttonWindow.convertToScreen(rectInWindow)
        let screen = buttonWindow.screen ?? NSScreen.main ?? NSScreen.screens[0]
        let visibleFrame = screen.visibleFrame

        var cardX = buttonScreenRect.midX - cardSize.width / 2
        let minCardX = visibleFrame.minX + 8
        let maxCardX = visibleFrame.maxX - cardSize.width - 8
        cardX = min(maxCardX, max(minCardX, cardX))

        var cardY = buttonScreenRect.minY - cardSize.height - 6
        if cardY < visibleFrame.minY + 8 {
            cardY = visibleFrame.minY + 8
        }

        let panelOrigin = NSPoint(x: cardX - shadowMargin, y: cardY - shadowMargin)
        panel.setFrame(NSRect(origin: panelOrigin, size: outerPanelSize), display: true)
        viewModel.prepareForOpen(openSupport: showSupport)

        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)

        startGlobalMonitor()
    }

    private func closePanel() {
        if panel.isVisible {
            panel.orderOut(nil)
        }
        stopGlobalMonitor()
    }

    func windowDidResignKey(_ notification: Notification) {
        if !isMouseOverStatusButton() {
            closePanel()
        }
    }

    private func startGlobalMonitor() {
        stopGlobalMonitor()
        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                let cardScreenRect = self.panel.frame.insetBy(dx: self.shadowMargin, dy: self.shadowMargin)
                if !self.isMouseOverStatusButton() && !cardScreenRect.contains(NSEvent.mouseLocation) {
                    self.closePanel()
                }
            }
        }
    }

    private func stopGlobalMonitor() {
        if let monitor = globalMouseMonitor {
            NSEvent.removeMonitor(monitor)
            globalMouseMonitor = nil
        }
    }

    private func showContextMenu(from button: NSStatusBarButton) {
        let s = viewModel.strings
        let menu = NSMenu()

        let openItem = NSMenuItem(title: s.menuOpenPanel, action: #selector(menuOpenPanel), keyEquivalent: "")
        openItem.target = self
        menu.addItem(openItem)

        let refreshItem = NSMenuItem(title: s.menuRescan, action: #selector(menuRefreshApps), keyEquivalent: "r")
        refreshItem.target = self
        menu.addItem(refreshItem)

        let supportItem = NSMenuItem(title: s.menuSupport, action: #selector(menuOpenSupport), keyEquivalent: "")
        supportItem.target = self
        menu.addItem(supportItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: s.menuQuit, action: #selector(menuQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 4), in: button)
    }

    @objc private func menuOpenPanel() {
        openPanel(showSupport: false)
    }

    @objc private func menuOpenSupport() {
        openPanel(showSupport: true)
    }

    @objc private func menuRefreshApps() {
        viewModel.forceRefresh()
    }

    @objc private func menuQuit() {
        NSApp.terminate(nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        stopGlobalMonitor()
    }
}
