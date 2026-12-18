// Draws the Tomonso Dark Mode icons (a crescent moon) as PNG files.
// Usage: swift scripts/generate-icons.swift <extension/src directory>
import AppKit

let NAVY = NSColor(srgbRed: 0.106, green: 0.122, blue: 0.247, alpha: 1)       // #1B1F3F
let INDIGO = NSColor(srgbRed: 0.294, green: 0.333, blue: 0.788, alpha: 1)     // #4B55C9
let MOON_YELLOW = NSColor(srgbRed: 0.961, green: 0.843, blue: 0.431, alpha: 1) // #F5D76E
let PALE = NSColor(srgbRed: 0.933, green: 0.945, blue: 1.0, alpha: 1)          // #EEF1FF

enum Background {
    case roundedSquare   // app and store icons
    case circle          // toolbar icons
}

struct IconStyle {
    let background: Background
    let backgroundColor: NSColor
    let moonColor: NSColor
}

/// Fills the crescent: a disc with an offset disc cut out of it.
/// - Parameters:
///   - context: drawing context
///   - size: icon edge length in pixels
///   - color: moon color
func drawCrescent(in context: CGContext, size: CGFloat, color: NSColor) {
    let radius = size * 0.30
    let center = CGPoint(x: size * 0.48, y: size * 0.5)
    let cutCenter = CGPoint(x: center.x + radius * 0.55, y: center.y + radius * 0.35)
    let cutRadius = radius * 0.85

    context.saveGState()
    context.addRect(CGRect(x: 0, y: 0, width: size, height: size))
    context.addEllipse(in: CGRect(x: cutCenter.x - cutRadius, y: cutCenter.y - cutRadius,
                                  width: cutRadius * 2, height: cutRadius * 2))
    context.clip(using: .evenOdd)
    context.setFillColor(color.cgColor)
    context.fillEllipse(in: CGRect(x: center.x - radius, y: center.y - radius,
                                   width: radius * 2, height: radius * 2))
    context.restoreGState()
}

/// Renders one icon into a PNG-encodable bitmap.
/// - Parameters:
///   - size: icon edge length in pixels
///   - style: background shape and colors
/// - Returns: the bitmap
func renderIcon(size: Int, style: IconStyle) -> NSBitmapImageRep {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                                  bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                  colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let graphics = NSGraphicsContext(bitmapImageRep: bitmap)!
    let context = graphics.cgContext
    let edge = CGFloat(size)
    let bounds = CGRect(x: 0, y: 0, width: edge, height: edge)

    context.setFillColor(style.backgroundColor.cgColor)
    switch style.background {
    case .roundedSquare:
        let corner = edge * 0.22
        context.addPath(CGPath(roundedRect: bounds, cornerWidth: corner, cornerHeight: corner, transform: nil))
        context.fillPath()
    case .circle:
        context.fillEllipse(in: bounds.insetBy(dx: edge * 0.02, dy: edge * 0.02))
    }
    drawCrescent(in: context, size: edge, color: style.moonColor)
    graphics.flushGraphics()
    return bitmap
}

/// Writes one icon to disk.
/// - Parameters:
///   - path: output file path
///   - size: icon edge length in pixels
///   - style: background shape and colors
func writeIcon(to path: String, size: Int, style: IconStyle) throws {
    let data = renderIcon(size: size, style: style).representation(using: .png, properties: [:])!
    try data.write(to: URL(fileURLWithPath: path))
}

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write("Usage: swift generate-icons.swift <extension/src directory>\n".data(using: .utf8)!)
    exit(1)
}
let sourceDirectory = CommandLine.arguments[1]

let appStyle = IconStyle(background: .roundedSquare, backgroundColor: NAVY, moonColor: MOON_YELLOW)
let toolbarDarkStyle = IconStyle(background: .circle, backgroundColor: NAVY, moonColor: MOON_YELLOW)
let toolbarLightStyle = IconStyle(background: .circle, backgroundColor: PALE, moonColor: INDIGO)

let outputs: [(String, Int, IconStyle)] = [
    ("icons/dr_16.png", 16, appStyle),
    ("icons/dr_48.png", 48, appStyle),
    ("icons/dr_128.png", 128, appStyle),
    ("icons/dr_512.png", 512, appStyle),
    ("icons/dr_active_19.png", 19, toolbarDarkStyle),
    ("icons/dr_active_38.png", 38, toolbarDarkStyle),
    ("icons/dr_active_light_19.png", 19, toolbarLightStyle),
    ("icons/dr_active_light_38.png", 38, toolbarLightStyle),
    ("ui/assets/images/app-icon-256x256.png", 256, appStyle),
]
for (relativePath, size, style) in outputs {
    try writeIcon(to: "\(sourceDirectory)/\(relativePath)", size: size, style: style)
    print("wrote \(relativePath)")
}
