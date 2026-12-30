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
        let reveal = window(18, "WindowManager", left, alpha: 0)
        var focus = DesktopFocus()
        func dim(_ time: Double, _ windows: [NSDictionary]?, _ pid: pid_t? = 4, panel: CGRect = left) -> Bool {
            focus.update(windows: windows, displays: displays, panel: panel, activePID: pid, now: time)
        }
        // Normal use on the screen with the panel.
        precondition(!dim(0, [work]))
        precondition(dim(0.6, [work]))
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
        precondition(dim(61.6, [work, finder], 25))
        precondition(!dim(62, [work, finder, window(18, "Dock", left)], 25))
        precondition(!dim(70, [work, finder], 25))
        precondition(!dim(80, [work], 25))
        precondition(!dim(81, [work]))
        precondition(dim(81.6, [work]))
        precondition(dim(82, [window(0, "Example", document, alpha: 0)]))
        precondition(!dim(83, [window(0, "Example", document.offsetBy(dx: 6000, dy: 0))]))
        precondition(!dim(84, []))
        // A brief flash of another app's window must not cancel the revealed state.
        precondition(!dim(85, [work, reveal]))
        precondition(!dim(86, [finder], 25))
        precondition(!dim(86.1, [work]))
        precondition(!dim(90, [work]))
        // The panel must stay colorful if the active window is on another display.
        let remote = window(0, "Example", right.insetBy(dx: 120, dy: 80), id: 11)
        let remoteReveal = window(18, "WindowManager", right)
        precondition(!dim(92, [remote]))
        precondition(!dim(100, [remote, work]))
        precondition(!dim(101, [remote, work]))
        precondition(!dim(102, [work, remote]))
        precondition(dim(102.6, [work, remote]))
        precondition(dim(103, [remoteReveal, work]))
        precondition(!dim(104, [work], panel: right))
        precondition(!dim(105, [work], panel: right))
        // An edge spilling onto the panel screen should not count as a focused window.
        let edge = window(0, "Example", CGRect(x: -90, y: 120, width: 900, height: 600))
        precondition(!dim(106, [edge]))
        precondition(!dim(107, [edge]))
        precondition(!dim(108, [edge], panel: primary))
        precondition(dim(108.6, [edge], panel: primary))
        // Brief loss of focus while a menu or system overlay appears should not flicker.
        precondition(dim(109, [], nil, panel: primary))
        precondition(dim(109.3, [edge], panel: primary))
        precondition(dim(110, [remote], panel: primary))
        precondition(!dim(110.6, [remote], panel: primary))
        precondition(!dim(111, [edge], panel: primary))
        precondition(!dim(111.35, [remote], panel: primary))
        precondition(!dim(112, [remote], panel: primary))
        print("Desktop focus tests passed")
    }
}
