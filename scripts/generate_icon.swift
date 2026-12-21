import AppKit
import Foundation

struct IconEntry {
    let osType: String
    let pixels: Int
}

// Standard modern macOS ICNS PNG-backed icon types (deduplicated to keep bundle under 1 MB)
let entries: [IconEntry] = [
    IconEntry(osType: "icp4", pixels: 16),
    IconEntry(osType: "icp5", pixels: 32),
    IconEntry(osType: "ic12", pixels: 64),
    IconEntry(osType: "ic07", pixels: 128),
    IconEntry(osType: "ic08", pixels: 256),
    IconEntry(osType: "ic09", pixels: 512),
]

func renderIconPNG(pixels: Int) -> Data {
    let size = CGFloat(pixels)
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels,
        pixelsHigh: pixels,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else {
        fatalError("Failed to create NSBitmapImageRep for size \(pixels)")
    }

    guard let context = NSGraphicsContext(bitmapImageRep: rep) else {
        fatalError("Failed to create NSGraphicsContext for size \(pixels)")
    }

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context

    let cg = context.cgContext
    cg.clear(CGRect(x: 0, y: 0, width: size, height: size))

    // Rounded macOS squircle background
    let inset = size * 0.08
    let bgRect = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
    let cornerRadius = bgRect.width * 0.225
    let bgPath = NSBezierPath(roundedRect: bgRect, xRadius: cornerRadius, yRadius: cornerRadius)

    cg.saveGState()
    if pixels >= 64 {
        let shadow = NSShadow()
        shadow.shadowOffset = NSSize(width: 0, height: -size * 0.015)
        shadow.shadowBlurRadius = size * 0.04
        shadow.shadowColor = NSColor(calibratedWhite: 0, alpha: 0.22)
        shadow.set()
        NSColor(calibratedRed: 0.16, green: 0.42, blue: 0.94, alpha: 1.0).setFill()
        bgPath.fill()
    }
    cg.restoreGState()

    cg.saveGState()
    bgPath.addClip()

    let gradient = NSGradient(colors: [
        NSColor(calibratedRed: 0.22, green: 0.62, blue: 0.99, alpha: 1.0),
        NSColor(calibratedRed: 0.22, green: 0.36, blue: 0.94, alpha: 1.0),
        NSColor(calibratedRed: 0.31, green: 0.22, blue: 0.86, alpha: 1.0),
    ])!
    gradient.draw(in: bgRect, angle: -90)

    // Subtle inner highlight
    let innerHighlight = NSGradient(colors: [
        NSColor(calibratedWhite: 1.0, alpha: 0.26),
        NSColor(calibratedWhite: 1.0, alpha: 0.0),
    ])!
    innerHighlight.draw(
        in: CGRect(x: bgRect.minX, y: bgRect.midY, width: bgRect.width, height: bgRect.height * 0.5),
        angle: -90
    )
    cg.restoreGState()

    // Subtle stroke around squircle
    let strokePath = NSBezierPath(
        roundedRect: bgRect.insetBy(dx: size * 0.004, dy: size * 0.004),
        xRadius: cornerRadius,
        yRadius: cornerRadius
    )
    strokePath.lineWidth = max(0.5, size * 0.01)
    NSColor(calibratedWhite: 1.0, alpha: 0.28).setStroke()
    strokePath.stroke()

    // Clean white 3x3 rounded grid motif
    let gridMargin = bgRect.width * 0.20
    let gridRect = bgRect.insetBy(dx: gridMargin, dy: gridMargin)
    let gap = gridRect.width * 0.105
    let tileSize = (gridRect.width - gap * 2) / 3.0
    let tileRadius = tileSize * 0.28

    let alphas: [[CGFloat]] = [
        [0.98, 0.92, 0.86],
        [0.94, 1.00, 0.92],
        [0.86, 0.94, 0.98],
    ]

    for row in 0..<3 {
        for col in 0..<3 {
            let x = gridRect.minX + CGFloat(col) * (tileSize + gap)
            let y = gridRect.minY + CGFloat(row) * (tileSize + gap)
            let tileRect = CGRect(x: x, y: y, width: tileSize, height: tileSize)
            let tilePath = NSBezierPath(roundedRect: tileRect, xRadius: tileRadius, yRadius: tileRadius)

            if pixels >= 64 {
                cg.saveGState()
                let tileShadow = NSShadow()
                tileShadow.shadowOffset = NSSize(width: 0, height: -size * 0.006)
                tileShadow.shadowBlurRadius = size * 0.016
                tileShadow.shadowColor = NSColor(calibratedRed: 0.06, green: 0.10, blue: 0.35, alpha: 0.28)
                tileShadow.set()
                NSColor(calibratedWhite: 1.0, alpha: alphas[row][col]).setFill()
                tilePath.fill()
                cg.restoreGState()
            } else {
                NSColor(calibratedWhite: 1.0, alpha: alphas[row][col]).setFill()
                tilePath.fill()
            }
        }
    }

    NSGraphicsContext.restoreGraphicsState()

    guard let pngData = rep.representation(using: .png, properties: [:]) else {
        fatalError("Failed to encode PNG for size \(pixels)")
    }
    return pngData
}

func appendUInt32BE(_ value: UInt32, to data: inout Data) {
    var be = value.bigEndian
    withUnsafeBytes(of: &be) { data.append(contentsOf: $0) }
}

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: swift generate_icon.swift <output_icns_path>\n", stderr)
    exit(1)
}

let outputPath = CommandLine.arguments[1]
let outputURL = URL(fileURLWithPath: outputPath)

var cache: [Int: Data] = [:]
var body = Data()

for entry in entries {
    let png = cache[entry.pixels] ?? {
        let rendered = renderIconPNG(pixels: entry.pixels)
        cache[entry.pixels] = rendered
        return rendered
    }()
    body.append(contentsOf: entry.osType.utf8)
    appendUInt32BE(UInt32(8 + png.count), to: &body)
    body.append(png)
}

var icns = Data()
icns.append(contentsOf: "icns".utf8)
appendUInt32BE(UInt32(8 + body.count), to: &icns)
icns.append(body)

try FileManager.default.createDirectory(
    at: outputURL.deletingLastPathComponent(),
    withIntermediateDirectories: true
)
try icns.write(to: outputURL)
print("Generated AppIcon.icns (\(icns.count) bytes) at \(outputPath)")
