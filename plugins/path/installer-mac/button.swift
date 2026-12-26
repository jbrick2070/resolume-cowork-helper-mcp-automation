// swift button.swift install.png install-mac.png: the install button of the Mac version, made from the one for Windows (brand/button.py).
import AppKit

let from = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1])))!
let wide = from.pixelsWide, high = from.pixelsHigh
let to = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: wide, pixelsHigh: high, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: to)
from.draw(in: NSRect(x: 0, y: 0, width: wide, height: high))
from.draw(in: NSRect(x: 280, y: 30, width: 840, height: 220), from: NSRect(x: 282, y: 100, width: 8, height: 8), operation: .copy, fraction: 1, respectFlipped: false, hints: nil)
func write(_ text: String, _ size: CGFloat, _ middle: CGFloat) {
	let font = NSFont(name: "AvenirNext-Bold", size: size)!
	let line = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: NSColor.black])
	line.draw(at: NSPoint(x: 302, y: CGFloat(high) - middle - font.capHeight / 2 + font.descender))
}
write("Install 3Dster", 100, 112)
write("Free, for Resolume on the Mac", 50, 208)
try! to.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
