import AppKit
import SwiftUI

struct LauncherView: View {
    @ObservedObject var viewModel: LauncherViewModel
    @FocusState private var isSearchFocused: Bool

    private var s: Strings {
        viewModel.strings
    }

    private var currentIconSize: CGFloat {
        CGFloat(viewModel.iconSize)
    }

    private var currentIconSpacing: CGFloat {
        CGFloat(viewModel.iconSpacing)
    }

    private var gridCellWidth: CGFloat {
        max(68, currentIconSize + 16)
    }

    private var gridColumnCount: Int {
        let availableWidth: CGFloat = 576
        return max(1, Int((availableWidth + currentIconSpacing) / (gridCellWidth + currentIconSpacing)))
    }

    private var gridColumns: [GridItem] {
        Array(
            repeating: GridItem(.fixed(gridCellWidth), spacing: currentIconSpacing),
            count: gridColumnCount
        )
    }

    private var glassHairline: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.10))
            .frame(height: 0.5)
    }

    var body: some View {
        VStack(spacing: 0) {
            if viewModel.showSupportView {
                SupportAuthorView(viewModel: viewModel)
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
            } else {
                searchHeader
                categoryBar
                glassHairline
                contentArea
                if viewModel.showLayoutControls {
                    glassHairline
                    layoutControlBar
                }
            }
            glassHairline
            footerBar
        }
        .frame(width: 600, height: 650)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .onAppear {
            if !viewModel.showSupportView {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    isSearchFocused = true
                }
            }
        }
    }

    // MARK: - Search Header

    private var searchHeader: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                    .font(.system(size: 13, weight: .medium))

                TextField(s.searchPlaceholder, text: $viewModel.searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .focused($isSearchFocused)
                    .onSubmit {
                        if let first = viewModel.filteredApps.first {
                            viewModel.launch(first)
                        }
                    }

                if !viewModel.searchText.isEmpty {
                    Button {
                        viewModel.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                            .font(.system(size: 13))
                    }
                    .buttonStyle(.plain)
                    .help(s.clearSearch)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.primary.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
            )

            viewModeToggle

            Button {
                withAnimation(.spring(response: 0.24, dampingFraction: 0.84)) {
                    viewModel.showLayoutControls.toggle()
                }
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 12.5, weight: .medium))
                    .frame(width: 30, height: 30)
                    .foregroundColor(viewModel.showLayoutControls ? .accentColor : .secondary)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(viewModel.showLayoutControls ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.06))
                    )
            }
            .buttonStyle(.plain)
            .help(s.layoutToggleTooltip)
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    private var viewModeToggle: some View {
        HStack(spacing: 2) {
            Button {
                viewModel.viewMode = .grid
            } label: {
                Image(systemName: "square.grid.2x2")
                    .font(.system(size: 12.5, weight: .medium))
                    .frame(width: 26, height: 26)
                    .foregroundColor(viewModel.viewMode == .grid ? .accentColor : .secondary)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(viewModel.viewMode == .grid ? Color.accentColor.opacity(0.14) : Color.clear)
                    )
            }
            .buttonStyle(.plain)
            .help(s.gridViewTooltip)

            Button {
                viewModel.viewMode = .list
            } label: {
                Image(systemName: "list.bullet")
                    .font(.system(size: 12.5, weight: .medium))
                    .frame(width: 26, height: 26)
                    .foregroundColor(viewModel.viewMode == .list ? .accentColor : .secondary)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(viewModel.viewMode == .list ? Color.accentColor.opacity(0.14) : Color.clear)
                    )
            }
            .buttonStyle(.plain)
            .help(s.listViewTooltip)
        }
        .padding(2)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.primary.opacity(0.06))
        )
    }

    // MARK: - Category Bar

    private var categoryBar: some View {
        HStack(spacing: 6) {
            ForEach(LauncherViewModel.Category.allCases) { category in
                let isSelected = viewModel.selectedCategory == category
                let count = viewModel.count(for: category)
                Button {
                    viewModel.selectedCategory = category
                } label: {
                    Text("\(s.categoryTitle(category)) (\(count))")
                        .font(.system(size: 11.5, weight: isSelected ? .semibold : .regular))
                        .foregroundColor(isSelected ? .white : .primary.opacity(0.82))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(isSelected ? Color.accentColor : Color.primary.opacity(0.07))
                        )
                }
                .buttonStyle(.plain)
            }

            Spacer()

            Button {
                viewModel.forceRefresh()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)
                    .frame(width: 24, height: 24)
                    .background(
                        Circle()
                            .fill(Color.primary.opacity(0.05))
                    )
            }
            .buttonStyle(.plain)
            .help(s.rescanTooltip)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 9)
        .animation(.spring(response: 0.24, dampingFraction: 0.82), value: viewModel.selectedCategory)
    }

    // MARK: - Content Area

    @ViewBuilder
    private var contentArea: some View {
        let items = viewModel.filteredApps
        if viewModel.isLoading {
            VStack(spacing: 10) {
                ProgressView()
                    .controlSize(.regular)
                Text(s.scanningApps)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if items.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: viewModel.selectedCategory == .frequent && viewModel.searchText.isEmpty ? "clock" : "magnifyingglass")
                    .font(.system(size: 28))
                    .foregroundColor(.secondary.opacity(0.6))
                Text(emptyMessage)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView(.vertical, showsIndicators: true) {
                if viewModel.viewMode == .grid {
                    LazyVGrid(columns: gridColumns, spacing: currentIconSpacing) {
                        ForEach(Array(items.enumerated()), id: \.element.id) { index, app in
                            AppGridCell(
                                app: app,
                                strings: s,
                                iconSize: currentIconSize,
                                columnIndex: index % gridColumnCount,
                                isRunning: viewModel.isRunning(app),
                                onLaunch: { viewModel.launch(app) },
                                onReveal: { viewModel.revealInFinder(app) }
                            )
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(12)
                } else {
                    LazyVStack(spacing: round(currentIconSpacing * 0.4)) {
                        ForEach(items) { app in
                            AppListRow(
                                app: app,
                                strings: s,
                                iconSize: currentIconSize,
                                isRunning: viewModel.isRunning(app),
                                onLaunch: { viewModel.launch(app) },
                                onReveal: { viewModel.revealInFinder(app) }
                            )
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .focusEffectDisabled()
            .opacity(viewModel.isPanelVisible ? 1.0 : 0.35)
            .scaleEffect(viewModel.isPanelVisible ? 1.0 : 0.97)
        }
    }

    private var emptyMessage: String {
        if !viewModel.searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            return s.noMatchingApps(query: viewModel.searchText)
        }
        if viewModel.selectedCategory == .frequent {
            return s.noFrequentApps
        }
        return s.noAppsFound
    }

    // MARK: - Layout Control Bar

    private var layoutControlBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 4) {
                Text(s.sizeLabel)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)

                Button {
                    viewModel.adjustIconSize(by: -8)
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundColor(.secondary)
                        .frame(width: 14, height: 14)
                }
                .buttonStyle(.plain)
                .help(s.smallerIconsTooltip)

                Slider(
                    value: $viewModel.iconSize,
                    in: LauncherViewModel.minIconSize...LauncherViewModel.maxIconSize
                )
                .controlSize(.small)
                .frame(width: 74)
                .help(s.sizeSliderTooltip)

                Button {
                    viewModel.adjustIconSize(by: 8)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundColor(.secondary)
                        .frame(width: 14, height: 14)
                }
                .buttonStyle(.plain)
                .help(s.largerIconsTooltip)

                Button {
                    viewModel.resetIconSize()
                } label: {
                    Text("\(Int(viewModel.iconSize))")
                        .font(.system(size: 10, design: .rounded).monospacedDigit())
                        .foregroundColor(.secondary)
                        .frame(minWidth: 24)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1.5)
                        .background(
                            Capsule()
                                .fill(Color.primary.opacity(0.07))
                        )
                }
                .buttonStyle(.plain)
                .help(s.sizeResetTooltip)
            }

            Rectangle()
                .fill(Color.primary.opacity(0.12))
                .frame(width: 0.5, height: 14)

            HStack(spacing: 4) {
                Text(s.gapLabel)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)

                Button {
                    viewModel.adjustIconSpacing(by: -4)
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundColor(.secondary)
                        .frame(width: 14, height: 14)
                }
                .buttonStyle(.plain)
                .help(s.smallerGapTooltip)

                Slider(
                    value: $viewModel.iconSpacing,
                    in: LauncherViewModel.minIconSpacing...LauncherViewModel.maxIconSpacing
                )
                .controlSize(.small)
                .frame(width: 74)
                .help(s.gapSliderTooltip)

                Button {
                    viewModel.adjustIconSpacing(by: 4)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundColor(.secondary)
                        .frame(width: 14, height: 14)
                }
                .buttonStyle(.plain)
                .help(s.largerGapTooltip)

                Button {
                    viewModel.resetIconSpacing()
                } label: {
                    Text("\(Int(viewModel.iconSpacing))")
                        .font(.system(size: 10, design: .rounded).monospacedDigit())
                        .foregroundColor(.secondary)
                        .frame(minWidth: 22)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1.5)
                        .background(
                            Capsule()
                                .fill(Color.primary.opacity(0.07))
                        )
                }
                .buttonStyle(.plain)
                .help(s.gapResetTooltip)
            }

            Rectangle()
                .fill(Color.primary.opacity(0.12))
                .frame(width: 0.5, height: 14)

            HStack(spacing: 4) {
                Text(s.glassLabel)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)

                Button {
                    viewModel.adjustGlassTransparency(by: -10)
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundColor(.secondary)
                        .frame(width: 14, height: 14)
                }
                .buttonStyle(.plain)
                .help(s.moreFrostedTooltip)

                Slider(
                    value: $viewModel.glassTransparency,
                    in: LauncherViewModel.minGlassTransparency...LauncherViewModel.maxGlassTransparency
                )
                .controlSize(.small)
                .frame(width: 74)
                .help(s.glassSliderTooltip)

                Button {
                    viewModel.adjustGlassTransparency(by: 10)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundColor(.secondary)
                        .frame(width: 14, height: 14)
                }
                .buttonStyle(.plain)
                .help(s.moreTransparentTooltip)

                Button {
                    viewModel.resetGlassTransparency()
                } label: {
                    Text("\(Int(viewModel.glassTransparency))%")
                        .font(.system(size: 10, design: .rounded).monospacedDigit())
                        .foregroundColor(.secondary)
                        .frame(minWidth: 32)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1.5)
                        .background(
                            Capsule()
                                .fill(Color.primary.opacity(0.07))
                        )
                }
                .buttonStyle(.plain)
                .help(s.glassResetTooltip)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
    }

    // MARK: - Footer Bar

    private var footerBar: some View {
        HStack(spacing: 10) {
            let total = viewModel.apps.count
            let shown = viewModel.filteredApps.count

            if let banner = viewModel.statusBanner {
                Text(banner)
                    .font(.system(size: 11.5))
                    .foregroundColor(.accentColor)
                    .lineLimit(1)
            } else if shown == total && viewModel.selectedCategory == .all && viewModel.searchText.isEmpty {
                Text(s.totalApps(total))
                    .font(.system(size: 11.5))
                    .foregroundColor(.secondary)
            } else {
                Text(s.filteredApps(shown: shown, total: total))
                    .font(.system(size: 11.5))
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button {
                withAnimation(.spring(response: 0.26, dampingFraction: 0.84)) {
                    viewModel.showSupportView.toggle()
                }
            } label: {
                Text(s.supportButton)
                    .font(.system(size: 11.5))
                    .foregroundColor(viewModel.showSupportView ? .accentColor : .secondary)
            }
            .buttonStyle(.plain)
            .help(s.supportTooltip)

            Text("·")
                .foregroundColor(.secondary.opacity(0.5))

            Button {
                viewModel.toggleLaunchAtLogin()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: viewModel.launchAtLoginEnabled ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 11))
                        .foregroundColor(viewModel.launchAtLoginEnabled ? .accentColor : .secondary)
                    Text(s.launchAtLogin)
                        .font(.system(size: 11.5))
                        .foregroundColor(.secondary)
                }
            }
            .buttonStyle(.plain)

            Text("·")
                .foregroundColor(.secondary.opacity(0.5))

            Button {
                NSApp.terminate(nil)
            } label: {
                Text(s.quit)
                    .font(.system(size: 11.5))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            .help(s.quitTooltip)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }
}

// MARK: - Support & About View

private struct SupportAuthorView: View {
    @ObservedObject var viewModel: LauncherViewModel

    private var s: Strings { viewModel.strings }

    var body: some View {
        VStack(spacing: 18) {
            // Header with App Icon + Language Toggle
            HStack(spacing: 12) {
                if let icon = NSApp.applicationIconImage {
                    Image(nsImage: icon)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 44, height: 44)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("MenuLauncher")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.primary)
                        Text("v1.0.0")
                            .font(.system(size: 10.5, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1.5)
                            .background(
                                Capsule()
                                    .fill(Color.primary.opacity(0.08))
                            )
                    }
                    Text(s.appSubtitle)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }

                Spacer()

                HStack(spacing: 2) {
                    ForEach(AppLanguage.allCases) { option in
                        let selected = viewModel.language == option
                        Button {
                            withAnimation(.easeInOut(duration: 0.16)) {
                                viewModel.language = option
                            }
                        } label: {
                            Text(s.languageOptionTitle(option))
                                .font(.system(size: 10.5, weight: selected ? .semibold : .regular))
                                .foregroundColor(selected ? .white : .secondary)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3.5)
                                .background(
                                    Capsule()
                                        .fill(selected ? Color.accentColor : Color.clear)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(2)
                .background(
                    Capsule()
                        .fill(Color.primary.opacity(0.07))
                )
            }
            .padding(.horizontal, 26)
            .padding(.top, 24)

            Spacer(minLength: 4)

            // Author's message
            Text(s.supportMessage)
                .font(.system(size: 13))
                .foregroundColor(.primary.opacity(0.9))
                .multilineTextAlignment(.center)
                .lineSpacing(4.5)
                .padding(.horizontal, 42)
                .fixedSize(horizontal: false, vertical: true)

            // WeChat Appreciation QR Card
            VStack(spacing: 10) {
                if let qr = viewModel.sponsorQRImage {
                    Image(nsImage: qr)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 224, height: 224)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color.white)
                                .shadow(color: Color.black.opacity(0.14), radius: 12, x: 0, y: 4)
                        )
                }

                Text(s.qrCaption)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)
            }

            Spacer(minLength: 4)

            // Actions
            HStack(spacing: 12) {
                Button {
                    viewModel.openGitHubRepo()
                } label: {
                    Text(s.starOnGitHub)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundColor(.primary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(Color.primary.opacity(0.09))
                        )
                }
                .buttonStyle(LauncherPressButtonStyle())

                Button {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.84)) {
                        viewModel.showSupportView = false
                    }
                } label: {
                    Text(s.backToApps)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(Color.accentColor)
                        )
                }
                .buttonStyle(LauncherPressButtonStyle())
            }
            .padding(.bottom, 26)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Tactile Press Style

private struct LauncherPressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.93 : 1.0)
            .opacity(configuration.isPressed ? 0.86 : 1.0)
            .animation(.spring(response: 0.18, dampingFraction: 0.75), value: configuration.isPressed)
    }
}

// MARK: - Grid Cell

private struct AppGridCell: View {
    let app: AppItem
    let strings: Strings
    let iconSize: CGFloat
    let columnIndex: Int
    let isRunning: Bool
    let onLaunch: () -> Void
    let onReveal: () -> Void

    private var _isHovered = State(initialValue: false)
    private var isHovered: Bool {
        get { _isHovered.wrappedValue }
        nonmutating set { _isHovered.wrappedValue = newValue }
    }

    var body: some View {
        Button(action: onLaunch) {
            VStack(spacing: 5) {
                ZStack(alignment: .bottom) {
                    Image(nsImage: app.icon)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: iconSize, height: iconSize)
                        .scaleEffect(isHovered ? 1.08 : 1.0)
                        .offset(y: isHovered ? -2.5 : 0)
                        .shadow(
                            color: Color.black.opacity(isHovered ? 0.18 : 0.0),
                            radius: isHovered ? 7 : 0,
                            x: 0,
                            y: isHovered ? 3 : 0
                        )
                }
                .frame(width: iconSize + 6, height: iconSize + 6)

                Text(app.name)
                    .font(.system(size: max(11.0, min(13.5, iconSize * 0.17))))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity)
                    .frame(height: iconSize >= 84 ? 35 : 31, alignment: .top)

                Circle()
                    .fill(isRunning ? Color.accentColor : Color.clear)
                    .frame(width: 4, height: 4)
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(Color.white.opacity(isHovered ? 0.14 : 0.0))
                    .background(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(Color.primary.opacity(isHovered ? 0.06 : 0.0))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(Color.white.opacity(isHovered ? 0.28 : 0.0), lineWidth: 0.6)
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            .animation(.spring(response: 0.24, dampingFraction: 0.78), value: isHovered)
        }
        .buttonStyle(LauncherPressButtonStyle())
        .onHover { hovering in
            isHovered = hovering
        }
        .scrollTransition(
            .animated(
                .spring(response: 0.36, dampingFraction: 0.82, blendDuration: 0.14)
                .delay(Double(columnIndex) * 0.018)
            )
            .threshold(.visible(0.18))
        ) { content, phase in
            content
                .opacity(phase.isIdentity ? 1.0 : 0.08)
                .scaleEffect(phase.isIdentity ? 1.0 : 0.82)
                .offset(y: phase.isIdentity ? 0 : (phase.value > 0 ? 14 : -14))
        }
        .help("\(app.name)\n\(app.url.path)")
        .contextMenu {
            Button(strings.openApp(app.name)) { onLaunch() }
            Button(strings.showInFinder) { onReveal() }
        }
    }
}

// MARK: - List Row

private struct AppListRow: View {
    let app: AppItem
    let strings: Strings
    let iconSize: CGFloat
    let isRunning: Bool
    let onLaunch: () -> Void
    let onReveal: () -> Void

    private var _isHovered = State(initialValue: false)
    private var isHovered: Bool {
        get { _isHovered.wrappedValue }
        nonmutating set { _isHovered.wrappedValue = newValue }
    }

    var body: some View {
        let rowIconSize = max(24, round(iconSize * 0.52))
        Button(action: onLaunch) {
            HStack(spacing: 10) {
                Image(nsImage: app.icon)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: rowIconSize, height: rowIconSize)

                VStack(alignment: .leading, spacing: 1) {
                    Text(app.name)
                        .font(.system(size: 13))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                    Text(app.url.path)
                        .font(.system(size: 10.5))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer()

                if isRunning {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.accentColor)
                            .frame(width: 6, height: 6)
                        Text(strings.runningBadge)
                            .font(.system(size: 10.5))
                            .foregroundColor(.accentColor)
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(
                        Capsule()
                            .fill(Color.accentColor.opacity(0.12))
                    )
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.primary.opacity(isHovered ? 0.08 : 0.0))
            )
            .contentShape(RoundedRectangle(cornerRadius: 8))
            .animation(.spring(response: 0.22, dampingFraction: 0.80), value: isHovered)
        }
        .buttonStyle(LauncherPressButtonStyle())
        .onHover { hovering in
            isHovered = hovering
        }
        .scrollTransition(
            .animated(.spring(response: 0.30, dampingFraction: 0.84, blendDuration: 0.12))
            .threshold(.visible(0.15))
        ) { content, phase in
            content
                .opacity(phase.isIdentity ? 1.0 : 0.08)
                .scaleEffect(phase.isIdentity ? 1.0 : 0.96)
                .offset(y: phase.isIdentity ? 0 : (phase.value > 0 ? 10 : -10))
        }
        .help("\(app.name)\n\(app.url.path)")
        .contextMenu {
            Button(strings.openApp(app.name)) { onLaunch() }
            Button(strings.showInFinder) { onReveal() }
        }
    }
}
