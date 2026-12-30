import AppKit

@MainActor
private final class RingController: NSObject, NSApplicationDelegate {
    private let preferences = UserDefaults.standard
    private let view = RingView(frame: .zero)
    private let sizes = [280, 344, 440]
    private var panel: NSPanel!
    private var timer: Timer?
    private var focusTimer: Timer?
    private var desktop = DesktopFocus()
    private var autoDim: Bool { !preferences.bool(forKey: "alwaysInColor") }
    private var readingInProgress = false
    private var size: Int {
        let saved = preferences.integer(forKey: "ringSize")
        return sizes.contains(saved) ? saved : 344
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let frame = initialFrame()
        panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: false)
        panel.title = "Codex Ring"
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        view.wantsLayer = true
        panel.contentView = view
        view.menu = menu()
        view.setDimmed(autoDim && desktop.shouldDim(on: panel.screen), animated: false)
        refresh()
        panel.orderFrontRegardless()

        let workspace = NSWorkspace.shared.notificationCenter
        for event in [NSWorkspace.didActivateApplicationNotification,
                      NSWorkspace.activeSpaceDidChangeNotification, NSWorkspace.didWakeNotification] {
            workspace.addObserver(self, selector: #selector(updateFocus), name: event, object: nil)
        }
        for event in [NSWindow.didChangeOcclusionStateNotification, NSWindow.didChangeScreenNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(updateFocus), name: event, object: panel)
        }
        // A gesture or wallpaper click can reveal the desktop without activating Finder.
        let focusTimer = Timer(timeInterval: 0.3, target: self, selector: #selector(updateFocus),
                               userInfo: nil, repeats: true)
        focusTimer.tolerance = 0.05
        RunLoop.main.add(focusTimer, forMode: .common)
        self.focusTimer = focusTimer

        NotificationCenter.default.addObserver(self, selector: #selector(savePosition),
                name: NSWindow.didMoveNotification, object: panel)
        NotificationCenter.default.addObserver(self, selector: #selector(adjustPosition),
                name: NSApplication.didChangeScreenParametersNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(refresh),
                name: NSWorkspace.didWakeNotification, object: nil)
        let timer = Timer(timeInterval: 30, target: self, selector: #selector(refresh),
                          userInfo: nil, repeats: true)
        timer.tolerance = 1
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    @objc private func updateFocus() {
        guard autoDim else { return }
        view.setDimmed(desktop.shouldDim(on: panel.screen), animated: true)
    }

    @objc private func toggleDimming(_ sender: NSMenuItem) {
        preferences.set(autoDim, forKey: "alwaysInColor")
        sender.state = autoDim ? .on : .off
        desktop = DesktopFocus()
        view.setDimmed(false, animated: true)
    }

    private func initialFrame() -> NSRect {
        let side = CGFloat(size)
        if let position = preferences.string(forKey: "position") {
            let frame = NSRect(origin: NSPointFromString(position), size: NSSize(width: side, height: side))
            if NSScreen.screens.contains(where: { $0.visibleFrame.contains(frame) }) { return frame }
        }
        let visible = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1280, height: 720)
        // Leave the two leftmost widget columns available on wide desktops.
        return NSRect(x: min(visible.minX + 736, visible.maxX - side - 16),
                      y: visible.maxY - 16 - side, width: side, height: side)
    }

    @objc private func savePosition() {
        preferences.set(NSStringFromPoint(panel.frame.origin), forKey: "position")
    }

    @objc private func adjustPosition() {
        panel.setFrame(initialFrame(), display: true)
    }

    private func menu() -> NSMenu {
        let menu = NSMenu()
        func add(_ title: String, _ action: Selector) -> NSMenuItem {
            let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
            item.target = self
            return item
        }
        _ = add("Odczytaj ponownie", #selector(refresh))
        _ = add("Otwórz Codex Usage Bar", #selector(openSource))
        menu.addItem(.separator())
        let dimming = add("Automatyczne przygaszanie", #selector(toggleDimming(_:)))
        dimming.state = autoDim ? .on : .off
        menu.addItem(.separator())
        for value in sizes {
            let item = add("\(value) × \(value) pkt", #selector(resize(_:)))
            item.tag = value
            item.state = size == value ? .on : .off
        }
        menu.addItem(.separator())
        _ = add("Zakończ Codex Ring", #selector(quit))
        return menu
    }

    @objc private func resize(_ sender: NSMenuItem) {
        let side = CGFloat(sender.tag)
        let visible = panel.screen?.visibleFrame ?? panel.frame
        var frame = NSRect(x: panel.frame.minX, y: panel.frame.maxY - side, width: side, height: side)
        frame.origin.x = max(visible.minX, min(visible.maxX - side, frame.minX))
        frame.origin.y = max(visible.minY, min(visible.maxY - side, frame.minY))
        preferences.set(sender.tag, forKey: "ringSize")
        panel.setFrame(frame, display: true)
        savePosition()
        view.menu = menu()
    }

    @objc private func refresh() {
        guard !readingInProgress else { return }
        guard !NSRunningApplication.runningApplications(withBundleIdentifier: "io.cmmuu.codex-usage-bar").isEmpty else {
            show(Reading(remaining: nil, reset: nil, status: "Otwórz Usage Bar"))
            return
        }
        readingInProgress = true
        Bridge.load { [weak self] reading in
            self?.readingInProgress = false
            self?.show(reading)
        }
    }

    private func show(_ reading: Reading) {
        view.display(remaining: reading.remaining, reset: reading.reset, status: reading.status)
        view.toolTip = reading.status == nil
            ? "Przeciągnij, aby przenieść. Kliknij prawym przyciskiem, aby zmienić rozmiar."
            : "Sprawdź, czy w Codex Usage Bar wybrano Codex. Kliknij prawym przyciskiem, aby otworzyć aplikację."
    }

    @objc private func openSource() {
        guard let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "io.cmmuu.codex-usage-bar")
        else { NSSound.beep(); return }
        NSWorkspace.shared.openApplication(at: app, configuration: .init())
    }

    @objc private func quit() { NSApplication.shared.terminate(nil) }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        adjustPosition()
        refresh()
        panel.orderFrontRegardless()
        return true
    }
}

@main
struct CodexRing {
    @MainActor static func main() {
        if CommandLine.arguments.contains("--check") {
            Bridge.load { reading in
                report(reading)
            }
            dispatchMain()
        }
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let delegate = RingController()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    private static func report(_ reading: Reading) {
        if let value = reading.remaining, let reset = reading.reset {
            print("Pozostało \(Int(value.rounded()))% · \(reset.formatted(date: .abbreviated, time: .shortened))")
        }
        if let status = reading.status {
            print(status)
            exit(1)
        }
        exit(0)
    }
}
