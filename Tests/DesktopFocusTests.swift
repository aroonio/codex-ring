import AppKit

@main
struct DesktopFocusTests {
    static func main() {
        let display = CGRect(x: -1600, y: 120, width: 1600, height: 900)
        let appFrame = display.insetBy(dx: 160, dy: 90)
        func window(_ layer: Int, _ owner: String, _ rect: CGRect, pid: pid_t = 4,
                    alpha: Double = 1) -> NSDictionary {
            [kCGWindowLayer: layer, kCGWindowOwnerName: owner, kCGWindowOwnerPID: pid,
             kCGWindowBounds: rect.dictionaryRepresentation, kCGWindowAlpha: alpha] as NSDictionary
        }
        func dim(_ windows: [NSDictionary]?, finderActive: Bool = false) -> Bool {
            DesktopFocus.shouldDim(windows: windows, display: display, finderIsActive: finderActive,
                                   finderPID: 25)
        }

        let work = window(0, "Example", appFrame)
        let finder = window(0, "Finder", appFrame, pid: 25)
        let reveal = window(18, "WindowManager", display, alpha: 0)
        precondition(dim([work]))
        precondition(!dim([work, reveal]))
        precondition(!dim([window(18, "Dock", display), work]))
        precondition(dim([work, window(18, "Dock", appFrame)]))
        precondition(dim([work, window(18, "WindowManager", display.offsetBy(dx: 1600, dy: 0))]))
        precondition(dim([work, window(19, "WindowManager", display)]))
        precondition(dim([work, window(18, "Example", display)]))
        precondition(!dim([work], finderActive: true))
        precondition(dim([finder, work], finderActive: true))
        precondition(!dim([finder, reveal], finderActive: true))
        precondition(!dim([]))
        precondition(!dim([window(0, "Example", appFrame, alpha: 0)]))
        precondition(!dim([window(0, "Example", appFrame.offsetBy(dx: 1600, dy: 0))]))
        precondition(dim(nil) && !dim(nil, finderActive: true))
        print("Desktop focus tests passed")
    }
}
