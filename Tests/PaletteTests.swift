import AppKit

@main
@MainActor
struct PaletteTests {
    private struct Palette {
        var green = 0
        var red = 0
        var maxChannelDifference = 0
        var visible = 0
    }

    private static func render(_ view: RingView) -> Palette {
        let side = Int(view.bounds.width)
        // Explicit RGBA byte order keeps pixel inspection independent of the CPU.
        let format = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        let canvas = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8,
                               bytesPerRow: 4 * side, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                               bitmapInfo: format)!
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = NSGraphicsContext(cgContext: canvas, flipped: false)
        canvas.clear(view.bounds)
        view.draw(view.bounds)
        canvas.flush()

        let bytes = canvas.data!.assumingMemoryBound(to: UInt8.self)
        var result = Palette()
        for i in stride(from: 0, to: side * side * 4, by: 4) {
            let r = Int(bytes[i]), g = Int(bytes[i + 1]), b = Int(bytes[i + 2])
            let difference = max(r, g, b) - min(r, g, b)
            result.maxChannelDifference = max(result.maxChannelDifference, difference)
            if g > max(r, b) + 60 { result.green += 1 }
            if r > max(g, b) + 120 { result.red += 1 }
            if max(r, g, b) > 80 { result.visible += 1 }
        }
        precondition(result.visible > 500, "Empty image cannot count as a grayscale widget")
        return result
    }

    static func main() {
        let view = RingView(frame: NSRect(x: 0, y: 0, width: 344, height: 344))
        let reset = Date(timeIntervalSinceReferenceDate: 820_000_000)
        view.display(remaining: 76, reset: reset, status: nil)
        view.setDimmed(false, animated: false)
        let full = render(view)
        precondition(full.green > 3_000 && full.red == 0, "Expected a green arc at 76%")

        view.setDimmed(true, animated: false)
        precondition(render(view).maxChannelDifference <= 3, "Dimmed widget still has color")
        view.display(remaining: 10, reset: reset, status: nil)
        precondition(render(view).maxChannelDifference <= 3, "Refresh restored color while dimmed")

        view.setDimmed(false, animated: false)
        let low = render(view)
        precondition(low.red > 350 && low.green == 0, "Expected a red arc after restoring at 10%")

        view.display(remaining: 10, reset: reset, status: "Dane nieaktualne")
        precondition(render(view).maxChannelDifference <= 3, "Stale reading still has color")
        view.setDimmed(true, animated: false)
        view.setDimmed(false, animated: false)
        precondition(render(view).maxChannelDifference <= 3, "Restoring colored a stale reading")
        print("Palette tests passed")
    }
}
