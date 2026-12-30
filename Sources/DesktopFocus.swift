import AppKit

enum DesktopFocus {
    // macOS has no NSWorkspace notification for Show Desktop. During the reveal,
    // WindowManager (or Dock on earlier releases) covers the display at layer 18.
    // The marker can be transparent, and the foreground app need not change.
    static func shouldDim(windows: [NSDictionary]?, display: CGRect, finderIsActive: Bool,
                          finderPID: pid_t?) -> Bool {
        guard let windows else { return !finderIsActive }
        var hasAppWindow = false
        for window in windows {
            guard let layer = window[kCGWindowLayer] as? Int, layer == 0 || layer == 18,
                  let bounds = window[kCGWindowBounds] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: bounds) else { continue }
            let overlap = rect.intersection(display)
            if layer == 18 {
                guard overlap.width >= display.width * 0.95,
                      overlap.height >= display.height * 0.95,
                      let owner = window[kCGWindowOwnerName] as? String else { continue }
                if owner == "WindowManager" || owner == "Dock" { return false }
            } else if overlap.width >= 64, overlap.height >= 64,
                      (window[kCGWindowAlpha] as? Double ?? 1) > 0 {
                // A Finder document window is different from the bare desktop.
                if !finderIsActive || (finderPID != nil && window[kCGWindowOwnerPID] as? pid_t == finderPID) {
                    hasAppWindow = true
                }
            }
        }
        return hasAppWindow
    }

    @MainActor static func shouldDim(on screen: NSScreen?) -> Bool {
        let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first
        let id = (screen?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
        let display = CGDisplayBounds(id ?? CGMainDisplayID())
        let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [NSDictionary]
        return shouldDim(windows: windows, display: display, finderIsActive: finder?.isActive == true,
                         finderPID: finder?.processIdentifier)
    }
}
