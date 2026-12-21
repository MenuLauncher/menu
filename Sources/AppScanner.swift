import AppKit
import Foundation

struct AppItem: Identifiable, Equatable {
    let id: String
    let name: String
    let rawName: String
    let url: URL
    let resolvedPath: String
    let bundleIdentifier: String?
    let isSystemApp: Bool
    let searchTokens: String
    let icon: NSImage

    static func == (lhs: AppItem, rhs: AppItem) -> Bool {
        lhs.id == rhs.id && lhs.resolvedPath == rhs.resolvedPath
    }
}

enum AppScanner {
    static let selfBundleIDs: Set<String> = [
        "io.github.MenuLauncher.MenuLauncher",
        "com.local.MenuLauncher",
    ]

    static var watchedDirectories: [String] {
        let homeApps = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Applications")
            .path
        return [
            "/Applications",
            homeApps,
            "/System/Applications",
            "/System/Applications/Utilities",
            "/System/Cryptexes/App/System/Applications",
        ]
    }

    static func directoryTimestamps() -> [String: Date] {
        let fm = FileManager.default
        var result: [String: Date] = [:]
        for path in watchedDirectories {
            if let attrs = try? fm.attributesOfItem(atPath: path),
               let date = attrs[.modificationDate] as? Date {
                result[path] = date
            }
        }
        return result
    }

    static func scanAllApps() -> [AppItem] {
        let fm = FileManager.default
        let homeApps = fm.homeDirectoryForCurrentUser
            .appendingPathComponent("Applications")
            .path

        let scanRoots: [(path: String, maxDepth: Int)] = [
            ("/Applications", 3),
            (homeApps, 3),
            ("/System/Applications", 3),
            ("/System/Cryptexes/App/System/Applications", 2),
        ]

        let selfResolvedPath = Bundle.main.bundleURL
            .resolvingSymlinksInPath()
            .standardizedFileURL
            .path

        var seenPaths = Set<String>()
        var seenBundleIDs = Set<String>()
        var items: [AppItem] = []

        func registerBundle(at url: URL) {
            let resolvedURL = url.resolvingSymlinksInPath().standardizedFileURL
            let resolvedPath = resolvedURL.path

            guard fm.fileExists(atPath: resolvedPath) else { return }
            if seenPaths.contains(resolvedPath) { return }
            if resolvedPath == selfResolvedPath { return }

            let bundle = Bundle(url: url)
            let bundleID = bundle?.bundleIdentifier

            if let bundleID = bundleID, selfBundleIDs.contains(bundleID) { return }
            if let bundleID = bundleID, !bundleID.isEmpty, seenBundleIDs.contains(bundleID) {
                return
            }

            let rawName = url.deletingPathExtension().lastPathComponent
            let name = resolveLocalizedName(for: url, fallback: rawName)
            let isSystemApp = resolvedPath.hasPrefix("/System/")
            let searchTokens = buildSearchTokens(name: name, rawName: rawName, bundleID: bundleID)

            let icon = prerenderedIcon(for: url.path)

            let itemID: String
            if let bundleID = bundleID, !bundleID.isEmpty {
                itemID = bundleID
                seenBundleIDs.insert(bundleID)
            } else {
                itemID = resolvedPath
            }
            seenPaths.insert(resolvedPath)

            items.append(
                AppItem(
                    id: itemID,
                    name: name,
                    rawName: rawName,
                    url: url,
                    resolvedPath: resolvedPath,
                    bundleIdentifier: bundleID,
                    isSystemApp: isSystemApp,
                    searchTokens: searchTokens,
                    icon: icon
                )
            )
        }

        for root in scanRoots {
            let rootURL = URL(fileURLWithPath: root.path, isDirectory: true)
            guard fm.fileExists(atPath: root.path) else { continue }

            guard let enumerator = fm.enumerator(
                at: rootURL,
                includingPropertiesForKeys: [.isDirectoryKey, .localizedNameKey],
                options: [.skipsHiddenFiles, .skipsPackageDescendants]
            ) else {
                continue
            }

            for case let itemURL as URL in enumerator {
                if enumerator.level > root.maxDepth {
                    enumerator.skipDescendants()
                    continue
                }
                if itemURL.pathExtension.lowercased() == "app" {
                    registerBundle(at: itemURL)
                    enumerator.skipDescendants()
                }
            }
        }

        // Explicitly include Finder (avoid scanning all of CoreServices)
        let finderURL = URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app", isDirectory: true)
        if fm.fileExists(atPath: finderURL.path) {
            registerBundle(at: finderURL)
        }

        items.sort {
            let cmp = $0.name.localizedStandardCompare($1.name)
            if cmp == .orderedSame {
                return $0.rawName.localizedStandardCompare($1.rawName) == .orderedAscending
            }
            return cmp == .orderedAscending
        }

        return items
    }

    private static func prerenderedIcon(for path: String) -> NSImage {
        let source = NSWorkspace.shared.icon(forFile: path)
        let pixels = 256
        var proposed = NSRect(x: 0, y: 0, width: pixels, height: pixels)
        guard let srcCG = source.cgImage(forProposedRect: &proposed, context: nil, hints: nil),
              let cgCtx = CGContext(
                  data: nil,
                  width: pixels,
                  height: pixels,
                  bitsPerComponent: 8,
                  bytesPerRow: 0,
                  space: CGColorSpaceCreateDeviceRGB(),
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else {
            source.size = NSSize(width: 128, height: 128)
            return source
        }

        cgCtx.interpolationQuality = .high
        cgCtx.draw(srcCG, in: CGRect(x: 0, y: 0, width: pixels, height: pixels))
        guard let outCG = cgCtx.makeImage() else {
            source.size = NSSize(width: 128, height: 128)
            return source
        }
        return NSImage(cgImage: outCG, size: NSSize(width: 128, height: 128))
    }

    private static func resolveLocalizedName(for url: URL, fallback: String) -> String {
        let candidate: String
        if let localized = try? url.resourceValues(forKeys: [.localizedNameKey]).localizedName,
           !localized.isEmpty {
            candidate = localized
        } else {
            let display = FileManager.default.displayName(atPath: url.path)
            candidate = display.isEmpty ? fallback : display
        }

        return stripAppExtension(candidate)
    }

    private static func stripAppExtension(_ name: String) -> String {
        if name.lowercased().hasSuffix(".app") && name.count > 4 {
            return String(name.dropLast(4))
        }
        return name
    }

    private static func buildSearchTokens(name: String, rawName: String, bundleID: String?) -> String {
        var parts: [String] = [
            name.lowercased(),
            rawName.lowercased(),
        ]
        if let bundleID = bundleID, !bundleID.isEmpty {
            parts.append(bundleID.lowercased())
        }

        for source in [name, rawName] {
            let (full, initials) = pinyinForms(for: source)
            if !full.isEmpty { parts.append(full) }
            if !initials.isEmpty { parts.append(initials) }
        }

        return parts.joined(separator: " ")
    }

    private static func pinyinForms(for text: String) -> (full: String, initials: String) {
        let mutable = NSMutableString(string: text) as CFMutableString
        guard CFStringTransform(mutable, nil, kCFStringTransformToLatin, false) else {
            return ("", "")
        }
        CFStringTransform(mutable, nil, kCFStringTransformStripCombiningMarks, false)

        let latin = (mutable as String).lowercased()
        let words = latin
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }

        guard !words.isEmpty else { return ("", "") }

        let full = words.joined()
        let initials = words.compactMap { $0.first.map(String.init) }.joined()
        return (full, initials)
    }
}
