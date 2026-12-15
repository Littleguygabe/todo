// Draws the app icon into an .iconset folder: swift icon.swift <dir>
// A heavy serif B in white on black.
import Cocoa

let dir = CommandLine.arguments[1]
try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)

let ink = NSColor(srgbRed: 0.098, green: 0.098, blue: 0.098, alpha: 1), paper = NSColor.white

// the B as a path, so it can be centred on its ink rather than its line box
func letterB(height: CGFloat) -> NSBezierPath {
    let base = NSFont.systemFont(ofSize: 100, weight: .heavy)
    let font = NSFont(descriptor: base.fontDescriptor.withDesign(.serif)!, size: 100)!
    var glyph = CGGlyph(), ch: UniChar = 66  // "B"
    CTFontGetGlyphsForCharacters(font, &ch, &glyph, 1)
    let cg = CTFontCreatePathForGlyph(font, glyph, nil)!
    let box = cg.boundingBoxOfPath, s = height / box.height
    var t = CGAffineTransform(scaleX: s, y: s).translatedBy(x: -box.midX, y: -box.midY)
    let path = NSBezierPath(); path.append(NSBezierPath(cgPath: cg.copy(using: &t)!))
    return path
}
func at(_ p: NSBezierPath, _ x: CGFloat, _ y: CGFloat) -> NSBezierPath {
    let q = p.copy() as! NSBezierPath; q.transform(using: AffineTransform(translationByX: x, byY: y)); return q
}

func draw() {
    let body = NSRect(x: 100, y: 100, width: 824, height: 824), squircle = NSBezierPath(roundedRect: body, xRadius: 186, yRadius: 186)
    NSGraphicsContext.saveGraphicsState()
    let s = NSShadow(); s.shadowColor = NSColor.black.withAlphaComponent(0.3); s.shadowBlurRadius = 28; s.shadowOffset = NSSize(width: 0, height: -12); s.set()
    ink.setFill(); squircle.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGraphicsContext.saveGraphicsState()
    squircle.addClip()
    NSGradient(starting: NSColor(white: 0.2, alpha: 1), ending: NSColor(white: 0.06, alpha: 1))!.draw(in: body, angle: -90)

    paper.setFill(); at(letterB(height: 470), 516, 512).fill()
    let rim = NSBezierPath(roundedRect: body.insetBy(dx: 1.5, dy: 1.5), xRadius: 185, yRadius: 185)
    rim.lineWidth = 3; NSColor.white.withAlphaComponent(0.12).setStroke(); rim.stroke()
    NSGraphicsContext.restoreGraphicsState()
}

for (size, name) in [(16, "16x16"), (32, "16x16@2x"), (32, "32x32"), (64, "32x32@2x"), (128, "128x128"), (256, "128x128@2x"),
                     (256, "256x256"), (512, "256x256@2x"), (512, "512x512"), (1024, "512x512@2x")] {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current!.cgContext.scaleBy(x: CGFloat(size) / 1024, y: CGFloat(size) / 1024)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(dir)/icon_\(name).png"))
}
