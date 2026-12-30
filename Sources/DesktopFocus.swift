import AppKit

/// The spotlight can be on the desktop even when another monitor still has windows.
struct DesktopFocus {
    private var heldWindow: CGWindowID?
    private var candidate: CGWindowID?
    private var candidateSince: TimeInterval = 0
    private var dimmed = false

    @MainActor mutating func shouldDim() -> Bool {
        let focused = NSWorkspace.shared.frontmostApplication
        let displays = NSScreen.screens.map { screen in
            let id = (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
            return CGDisplayBounds(id ?? CGMainDisplayID())
        }
        let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [NSDictionary]
        return update(windows: windows, displays: displays,
                      activePID: focused?.activationPolicy == .regular ? focused?.processIdentifier : nil,
                      now: ProcessInfo.processInfo.systemUptime)
    }

    mutating func update(windows: [NSDictionary]?, displays: [CGRect], activePID: pid_t?,
                         now: TimeInterval) -> Bool {
        guard let windows, !displays.isEmpty else { return dimmed }
        var revealed = false
        var frontWindow: CGWindowID?
        for window in windows {
            guard let layer = window[kCGWindowLayer] as? Int else { continue }
            if layer == 18 {
                // A wallpaper click creates a temporary system overlay on macOS 27.
                // Its disappearance alone does not mean the user returned to work.
                guard let owner = window[kCGWindowOwnerName] as? String,
                      owner == "WindowManager" || owner == "Dock",
                      let frame = Self.bounds(window) else { continue }
                if displays.contains(where: { screen in
                    let overlap = frame.intersection(screen)
                    return overlap.width >= screen.width * 0.95 && overlap.height >= screen.height * 0.95
                }) { revealed = true }
            } else if layer == 0, frontWindow == nil, let activePID,
                      window[kCGWindowOwnerPID] as? pid_t == activePID,
                      (window[kCGWindowAlpha] as? Double ?? 1) > 0,
                      let frame = Self.bounds(window),
                      displays.contains(where: { screen in
                          let overlap = frame.intersection(screen)
                          return overlap.width >= 64 && overlap.height >= 64
                      }) {
                frontWindow = window[kCGWindowNumber] as? CGWindowID
            }
        }

        if revealed {
            heldWindow = frontWindow
            candidate = nil
            dimmed = false
        } else if activePID == nil {
            // Accessory panels and brief app switches do not establish focus.
            candidate = nil
        } else if frontWindow == nil || frontWindow == heldWindow {
            candidate = nil
            dimmed = false
            if frontWindow == nil { heldWindow = nil }
        } else if !dimmed {
            // Ignore momentary windows during a transition between displays or Spaces.
            if candidate != frontWindow {
                candidate = frontWindow
                candidateSince = now
            } else if now - candidateSince >= 0.2 {
                dimmed = true
                heldWindow = nil
            }
        }
        return dimmed
    }

    private static func bounds(_ window: NSDictionary) -> CGRect? {
        guard let rect = window[kCGWindowBounds] as? NSDictionary else { return nil }
        return CGRect(dictionaryRepresentation: rect)
    }
}
