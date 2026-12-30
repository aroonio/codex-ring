import AppKit

/// Run from the repository root. This renderer only uses a synthetic reading.
@main
@MainActor
enum Artwork {
    enum Failure: Error { case bitmap, iconutil(Int32) }

    static func main() {
        do {
            try generate()
        } catch {
            FileHandle.standardError.write(Data("Artwork: \(error)\n".utf8))
            exit(EXIT_FAILURE)
        }
    }

    private static func generate() throws {
        let files = FileManager.default
        let root = URL(fileURLWithPath: files.currentDirectoryPath)
        let scratch = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let iconset = scratch.appendingPathComponent("Ring.iconset")
        try files.createDirectory(at: iconset, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: scratch) }

        let preview = try png(points: 344, pixels: 688) {
            let frame = NSRect(x: 0, y: 0, width: 344, height: 344)
            let view = RingView(frame: frame)
            let calendar = Calendar(identifier: .gregorian)
            let reset = calendar.date(from: DateComponents(year: 2027, month: 5, day: 18,
                                                           hour: 14, minute: 30))
            view.display(remaining: 76, reset: reset, status: nil)
            view.draw(frame)
        }

        for size in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let suffix = scale == 1 ? "" : "@2x"
                let name = "icon_\(size)x\(size)\(suffix).png"
                let image = try png(points: 1024, pixels: size * scale) {
                    drawIcon(compact: size <= 32)
                }
                try image.write(to: iconset.appendingPathComponent(name))
            }
        }
        let output = scratch.appendingPathComponent("Ring.icns")
        let converter = Process()
        converter.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
        converter.arguments = ["--convert", "icns", "--output", output.path, iconset.path]
        try converter.run()
        converter.waitUntilExit()
        guard converter.terminationStatus == 0 else {
            throw Failure.iconutil(converter.terminationStatus)
        }
        for folder in ["Resources", "docs"] {
            try files.createDirectory(at: root.appendingPathComponent(folder),
                                      withIntermediateDirectories: true)
        }
        try Data(contentsOf: output).write(to: root.appendingPathComponent("Resources/Ring.icns"),
                                           options: .atomic)
        try preview.write(to: root.appendingPathComponent("docs/preview.png"), options: .atomic)
    }

    private static func png(points: CGFloat, pixels: Int, draw: () -> Void) throws -> Data {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let canvas = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8,
                                     bytesPerRow: 0, space: space,
                                     bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { throw Failure.bitmap }
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = NSGraphicsContext(cgContext: canvas, flipped: false)
        let scale = CGFloat(pixels) / points
        canvas.scaleBy(x: scale, y: scale)
        canvas.clear(CGRect(x: 0, y: 0, width: points, height: points))
        draw()
        guard let image = canvas.makeImage(),
              let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
        else { throw Failure.bitmap }
        return data
    }

    private static func drawIcon(compact: Bool) {
        let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824),
                                xRadius: 188, yRadius: 188)
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowOffset = NSSize(width: 0, height: -12)
        shadow.shadowBlurRadius = 24
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
        shadow.set()
        NSColor.black.setFill()
        tile.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGradient(starting: NSColor(white: 0.18, alpha: 1), ending: NSColor(white: 0.05, alpha: 1))?
            .draw(in: tile, angle: -90)
        NSColor.white.withAlphaComponent(0.16).setStroke()
        tile.lineWidth = 4
        tile.stroke()

        let track = NSBezierPath(ovalIn: NSRect(x: 224, y: 224, width: 576, height: 576))
        track.lineWidth = compact ? 84 : 72
        NSColor(white: 0.27, alpha: 1).setStroke()
        track.stroke()
        let quota = NSBezierPath()
        quota.appendArc(withCenter: NSPoint(x: 512, y: 512), radius: 288,
                        startAngle: 90, endAngle: -180, clockwise: true)
        quota.lineWidth = track.lineWidth
        quota.lineCapStyle = .round
        NSColor(srgbRed: 0.19, green: 0.82, blue: 0.35, alpha: 1).setStroke()
        quota.stroke()

        let prompt = NSBezierPath()
        prompt.lineWidth = compact ? 62 : 50
        prompt.lineJoinStyle = .round
        prompt.lineCapStyle = .round
        prompt.move(to: NSPoint(x: 380, y: 602))
        prompt.line(to: NSPoint(x: 475, y: 512))
        prompt.line(to: NSPoint(x: 380, y: 422))
        prompt.move(to: NSPoint(x: 526, y: 422))
        prompt.line(to: NSPoint(x: 646, y: 422))
        NSColor.white.setStroke()
        prompt.stroke()
    }
}
