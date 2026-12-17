import AppKit

for n in [16, 32, 128, 256, 512] {
  for scale in 1...2 {
    let size = CGFloat(n * scale)
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()
    let t = NSAffineTransform()
    t.scale(by: size / 1024)
    t.concat()
    let box = NSBezierPath(
      roundedRect: NSRect(x: 88, y: 88, width: 848, height: 848), xRadius: 194, yRadius: 194)
    NSGradient(
      starting: NSColor(red: 0.18, green: 0.12, blue: 0.54, alpha: 1),
      ending: NSColor(red: 0.49, green: 0.36, blue: 1, alpha: 1))!.draw(in: box, angle: 65)
    NSColor.white.setStroke()
    let pad = NSBezierPath(
      roundedRect: NSRect(x: 193, y: 274, width: 638, height: 476), xRadius: 72, yRadius: 72)
    pad.lineWidth = 37
    pad.stroke()
    for i in 0..<3 {
      NSColor.white.withAlphaComponent(1 - 0.19 * CGFloat(i)).setFill()
      NSBezierPath(
        roundedRect: NSRect(x: 339 + i * 128, y: i == 1 ? 442 : 397, width: 91, height: 188),
        xRadius: 45, yRadius: 45
      ).fill()
    }
    image.unlockFocus()
    let data = NSBitmapImageRep(data: image.tiffRepresentation!)!.representation(
      using: .png, properties: [:])!
    try data.write(
      to: URL(
        fileURLWithPath: ".build/TrackFlow.iconset/icon_\(n)x\(n)\(scale == 2 ? "@2x" : "").png"))
  }
}
