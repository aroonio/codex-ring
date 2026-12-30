import AppKit

/// Estimate focus for the movable panel. WidgetKit manages the native widget's appearance.
struct DesktopFocus {
    private var previousDisplay: CGRect?
    private var heldWindow: CGWindowID?
    private var candidate: Bool?
    private var candidateSince: TimeInterval = 0
    private var dimmed = false

    @MainActor mutating func shouldDim(on screen: NSScreen?) -> Bool {
        guard let screen else { return dimmed }
        func bounds(_ screen: NSScreen) -> CGRect {
            let id = (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
            return CGDisplayBounds(id ?? CGMainDisplayID())
        }
        let focused = NSWorkspace.shared.frontmostApplication
        let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [NSDictionary]
        return update(windows: windows, displays: NSScreen.screens.map(bounds), panel: bounds(screen),
                      activePID: focused?.activationPolicy == .regular ? focused?.processIdentifier : nil,
                      now: ProcessInfo.processInfo.systemUptime)
    }

    mutating func update(windows: [NSDictionary]?, displays: [CGRect], panel: CGRect,
                         activePID: pid_t?, now: TimeInterval) -> Bool {
        guard let windows, displays.contains(panel) else { return dimmed }
        if previousDisplay != panel {
            self = DesktopFocus()
            previousDisplay = panel
        }
        var revealed = false
        var localWindow: CGWindowID?
        var foundFront = false
        for window in windows {
            guard let layer = window[kCGWindowLayer] as? Int else { continue }
            if layer == 18 {
                // A wallpaper click creates a temporary system overlay on macOS 27.
                guard let owner = window[kCGWindowOwnerName] as? String,
                      owner == "WindowManager" || owner == "Dock",
                      let frame = Self.bounds(window) else { continue }
                let overlap = frame.intersection(panel)
                if overlap.width >= panel.width * 0.95 && overlap.height >= panel.height * 0.95 {
                    revealed = true
                }
            } else if layer == 0, !foundFront, let activePID,
                      window[kCGWindowOwnerPID] as? pid_t == activePID,
                      (window[kCGWindowAlpha] as? Double ?? 1) > 0,
                      let frame = Self.bounds(window),
                      let display = Self.mainDisplay(for: frame, among: displays) {
                // Select the front window before testing which screen it is on. A second
                // window of the same app may be behind it on the panel's display.
                foundFront = true
                if display == panel { localWindow = window[kCGWindowNumber] as? CGWindowID }
            }
        }

        if revealed {
            heldWindow = localWindow
            candidate = nil
            dimmed = false
            return false
        }

        // Debounce in BOTH directions. Transient overlays, switching apps and
        // momentary gaps between windows must not flash the opposite palette.
        let target = localWindow != nil && localWindow != heldWindow
        if target == dimmed {
            candidate = nil
        } else if candidate != target {
            candidate = target
            candidateSince = now
        } else if now - candidateSince >= 0.5 {
            dimmed = target
            candidate = nil
            heldWindow = nil
        }
        if localWindow == nil && activePID != nil { heldWindow = nil }
        return dimmed
    }

    private static func mainDisplay(for frame: CGRect, among displays: [CGRect]) -> CGRect? {
        var largest: CGFloat = 0
        var result: CGRect?
        for screen in displays {
            let overlap = frame.intersection(screen)
            guard overlap.width >= 64, overlap.height >= 64 else { continue }
            let area = overlap.width * overlap.height
            if area > largest {
                largest = area
                result = screen
            }
        }
        return result
    }

    private static func bounds(_ window: NSDictionary) -> CGRect? {
        guard let rect = window[kCGWindowBounds] as? NSDictionary else { return nil }
        return CGRect(dictionaryRepresentation: rect)
    }
}
