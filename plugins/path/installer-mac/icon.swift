// swift icon.swift FOLDER.iconset: the orange 3D, in every size a Mac icon has.
import AppKit
let folder = CommandLine.arguments[1]
try! FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
for (points, scale) in [16, 32, 128, 256, 512].flatMap({ [($0, 1), ($0, 2)] }) {
	let n = points * scale, s = CGFloat(n) / 1024
	let bits = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
	NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bits)
	NSColor(srgbRed: 1, green: 152 / 255, blue: 38 / 255, alpha: 1).setFill()
	NSBezierPath(roundedRect: NSRect(x: 100 * s, y: 100 * s, width: 824 * s, height: 824 * s), xRadius: 185 * s, yRadius: 185 * s).fill()
	let text = NSAttributedString(string: "3D", attributes: [.font: NSFont(name: "Arial Black", size: 430 * s)!, .foregroundColor: NSColor.black, .kern: -10 * s])
	let size = text.size()
	text.draw(at: NSPoint(x: (1024 * s - size.width) / 2, y: (1024 * s - size.height) / 2))
	try! bits.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(folder)/icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"))
}
