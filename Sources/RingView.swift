import AppKit

@MainActor
final class RingView: NSView {
    override var mouseDownCanMoveWindow: Bool { true }

    private var remaining: Double?
    private var resetText = "—"
    private var status: String?
    private var dimmed = false

    func setDimmed(_ dimmed: Bool, animated: Bool) {
        guard self.dimmed != dimmed else { return }
        self.dimmed = dimmed
        if animated, let layer, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            let fade = CATransition()
            fade.type = .fade
            fade.duration = 0.18
            fade.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            layer.add(fade, forKey: "desktopFocus")
        }
        needsDisplay = true
    }
    private var percentage: String {
        remaining.map { "\(Int($0.rounded()))%" } ?? "—"
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pl_PL")
        formatter.timeZone = .autoupdatingCurrent
        formatter.dateFormat = "d MMM, HH:mm"
        return formatter
    }()

    func display(remaining: Double?, reset: Date?, status: String?) {
        let value = remaining.flatMap { $0.isFinite ? min(100, max(0, $0)) : nil }
        let date = reset.map { Self.dateFormatter.string(from: $0) } ?? "—"
        let message = status ?? (value == nil ? "Brak danych" : nil)
        guard value != self.remaining || date != resetText || message != self.status else { return }
        self.remaining = value
        resetText = date
        self.status = message
        needsDisplay = true

        setAccessibilityElement(true)
        setAccessibilityRole(.staticText)
        setAccessibilityLabel("Codex, limit tygodniowy")
        let quota = value == nil ? nil : "Pozostało \(percentage)"
        let renewal = reset == nil ? "Termin odnowienia nieznany" : "Odnowienie \(date)"
        setAccessibilityValue([message, quota, renewal].compactMap { $0 }.joined(separator: ". "))
        NSAccessibility.post(element: self, notification: .valueChanged)
    }

    private var ringColor: NSColor {
        guard let remaining, status == nil else { return NSColor(white: 0.55, alpha: 1) }
        if dimmed { return NSColor(white: 0.75, alpha: 1) }
        if remaining < 15 { return NSColor(srgbRed: 1, green: 0.27, blue: 0.23, alpha: 1) }
        if remaining < 30 { return NSColor(srgbRed: 1, green: 0.62, blue: 0.04, alpha: 1) }
        return NSColor(srgbRed: 0.19, green: 0.82, blue: 0.35, alpha: 1)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        let side = min(bounds.width, bounds.height)
        guard side > 0 else { return }
        context.saveGState()
        defer { context.restoreGState() }
        context.translateBy(x: bounds.midX - side / 2, y: bounds.midY - side / 2)
        context.scaleBy(x: side / 344, y: side / 344)

        let surface = NSBezierPath(roundedRect: NSRect(x: 0.5, y: 0.5, width: 343, height: 343),
                                   xRadius: 26, yRadius: 26)
        NSColor(white: dimmed ? 0 : 0.055, alpha: 1).setFill()
        surface.fill()
        NSColor(white: dimmed ? 0.09 : 0.19, alpha: 1).setStroke()
        surface.stroke()

        let primary = NSColor(white: dimmed ? 0.65 : 1, alpha: 1)
        let secondary = NSColor(white: dimmed ? 0.63 : 0.76, alpha: 1)
        let title = NSMutableAttributedString(attributedString: text("Codex", 22, .bold, primary))
        title.append(text(" · Limit tygodniowy", 22, .semibold, secondary))
        drawCentered(title, y: 310)

        let center = NSPoint(x: 172, y: 172)
        let radius: CGFloat = 93
        let track = NSBezierPath(ovalIn: NSRect(x: center.x - radius, y: center.y - radius,
                                                width: 2 * radius, height: 2 * radius))
        track.lineWidth = 12.5
        NSColor(white: dimmed ? 0.085 : 0.16, alpha: 1).setStroke()
        track.stroke()
        if let remaining, remaining > 0 {
            ringColor.setStroke()
            if remaining == 100 {
                track.stroke()
            } else {
                let arc = NSBezierPath()
                arc.appendArc(withCenter: center, radius: radius, startAngle: 90,
                              endAngle: 90 - 3.6 * remaining, clockwise: true)
                arc.lineWidth = track.lineWidth
                arc.lineCapStyle = .round
                arc.stroke()
            }
        }

        let showWarning = status != nil && remaining != nil
        drawCentered(text(percentage, 50, .bold, primary), y: showWarning ? 192 : 180, maxWidth: 154)
        if remaining != nil {
            drawCentered(text("pozostało", 20, .medium, secondary), y: showWarning ? 157 : 142)
        }
        if let status {
            drawCentered(text(status, 16, .medium, secondary), y: showWarning ? 133 : 146,
                         maxWidth: showWarning ? 128 : 146)
        }

        let footer = text("Odnowienie \(resetText)", 19, .medium, primary)
        let icon = NSImage(systemSymbolName: "arrow.clockwise", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(paletteColors: [secondary]))
        let gap: CGFloat = icon == nil ? 0 : 26
        let width = min(footer.size().width, 308 - gap)
        icon?.draw(in: NSRect(x: 172 - (width + gap) / 2, y: 30, width: 20, height: 20))
        drawCentered(footer, x: 172 + gap / 2, y: 40, maxWidth: width)
    }

    private func text(_ string: String, _ size: CGFloat, _ weight: NSFont.Weight,
                      _ color: NSColor) -> NSAttributedString {
        NSAttributedString(string: string, attributes: [
            .font: NSFont.systemFont(ofSize: size, weight: weight),
            .foregroundColor: color
        ])
    }

    private func drawCentered(_ label: NSAttributedString, x: CGFloat = 172,
                              y: CGFloat, maxWidth: CGFloat = 308) {
        guard label.length > 0, let context = NSGraphicsContext.current?.cgContext else { return }
        let size = label.size()
        let scale = min(1, maxWidth / size.width)
        context.saveGState()
        context.translateBy(x: x, y: y)
        context.scaleBy(x: scale, y: scale)
        label.draw(at: NSPoint(x: -size.width / 2, y: -size.height / 2))
        context.restoreGState()
    }
}
