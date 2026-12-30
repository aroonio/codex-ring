import AppKit

@main
struct DesktopFocusTests {
    static func main() {
        let primary = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let left = CGRect(x: -1600, y: 120, width: 1600, height: 900)
        let right = CGRect(x: 1440, y: 0, width: 1920, height: 1080)
        let displays = [primary, left, right]
        let document = left.insetBy(dx: 160, dy: 90)
        func window(_ layer: Int, _ owner: String, _ rect: CGRect, pid: pid_t = 4,
                    id: CGWindowID = 5, alpha: Double = 1) -> NSDictionary {
            [kCGWindowLayer: layer, kCGWindowOwnerName: owner, kCGWindowOwnerPID: pid,
             kCGWindowNumber: id, kCGWindowBounds: rect.dictionaryRepresentation,
             kCGWindowAlpha: alpha] as NSDictionary
        }
        let work = window(0, "Example", document)
        let finder = window(0, "Finder", document, pid: 25, id: 8)
        let reveal = window(18, "WindowManager", primary, alpha: 0)
        var focus = DesktopFocus()
        func dim(_ time: Double, _ windows: [NSDictionary]?, _ pid: pid_t? = 4) -> Bool {
            focus.update(windows: windows, displays: displays, activePID: pid, now: time)
        }
        // The app window and the desktop panel need not be on the same display.
        precondition(!dim(0, [work]))
        precondition(dim(0.3, [work]))
        precondition(dim(1, [work, window(18, "Dock", document)]))
        precondition(dim(2, [work, window(18, "WindowManager", left.offsetBy(dx: -1600, dy: 0))]))
        precondition(dim(3, [work, window(19, "WindowManager", left)]))
        precondition(dim(4, [work, window(18, "Example", left)]))
        precondition(dim(5, nil))
        precondition(!dim(6, [work, reveal]))
        // The overlay can disappear within seconds while the desktop stays in focus.
        precondition(!dim(9, [work]))
        precondition(!dim(10, [work], nil))
        precondition(!dim(60, [work]))
        precondition(!dim(61, [work, finder], 25))
        precondition(dim(61.3, [work, finder], 25))
        precondition(!dim(62, [work, finder, window(18, "Dock", right)], 25))
        precondition(!dim(70, [work, finder], 25))
        precondition(!dim(80, [work], 25))
        precondition(!dim(81, [work]))
        precondition(dim(81.3, [work]))
        precondition(!dim(82, [window(0, "Example", document, alpha: 0)]))
        precondition(!dim(83, [window(0, "Example", document.offsetBy(dx: 6000, dy: 0))]))
        precondition(!dim(84, []))
        // A brief flash of another app's window must not cancel the revealed state.
        precondition(!dim(85, [work, reveal]))
        precondition(!dim(86, [finder], 25))
        precondition(!dim(86.1, [work]))
        precondition(!dim(90, [work]))
        print("Desktop focus tests passed")
    }
}
