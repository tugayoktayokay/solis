import AppKit
import CoreGraphics
import SolisCore

/// Hardware-composited, click-through warm/dimming overlay window per connected display.
/// Works reliably on DisplayLink, 144Hz monitors, built-in Liquid Retina, and macOS 26+.
@MainActor
final class OverlayEngine {
    private var windows: [CGDirectDisplayID: NSWindow] = [:]
    private var lastTint: OverlayTint = .clear
    private var hideFromScreenshots: Bool = true
    private var disabledDisplayIDs: Set<CGDirectDisplayID> = []

    func apply(
        tint: OverlayTint,
        hideFromScreenshots: Bool,
        disabledDisplayIDs: Set<CGDirectDisplayID>
    ) {
        self.lastTint = tint
        self.hideFromScreenshots = hideFromScreenshots
        self.disabledDisplayIDs = disabledDisplayIDs

        if tint.alpha < 0.002 {
            hideAll()
            return
        }

        let screens = NSScreen.screens
        var activeIDs = Set<CGDirectDisplayID>()

        let cgColor = NSColor(
            srgbRed: tint.red,
            green: tint.green,
            blue: tint.blue,
            alpha: tint.alpha
        ).cgColor

        for screen in screens {
            guard let id = Self.displayID(for: screen) else { continue }
            activeIDs.insert(id)

            if disabledDisplayIDs.contains(id) {
                windows[id]?.orderOut(nil)
                continue
            }

            let win = windows[id] ?? createOverlayWindow(frame: screen.frame)
            windows[id] = win

            if win.frame != screen.frame {
                win.setFrame(screen.frame, display: true)
            }
            win.sharingType = hideFromScreenshots ? .none : .readOnly

            if let contentView = win.contentView {
                contentView.wantsLayer = true
                contentView.layer?.backgroundColor = cgColor
            }
            win.backgroundColor = .clear
            win.alphaValue = 1.0
            win.orderFrontRegardless()
            win.displayIfNeeded()
        }

        for (id, win) in windows where !activeIDs.contains(id) {
            win.orderOut(nil)
            windows.removeValue(forKey: id)
        }
    }

    func handleScreenChange() {
        apply(
            tint: lastTint,
            hideFromScreenshots: hideFromScreenshots,
            disabledDisplayIDs: disabledDisplayIDs
        )
    }

    func hideAll() {
        for (_, win) in windows {
            win.orderOut(nil)
        }
    }

    func teardown() {
        for (_, win) in windows {
            win.orderOut(nil)
            win.close()
        }
        windows.removeAll()
    }

    private func createOverlayWindow(frame: NSRect) -> NSWindow {
        // Pass screen: nil so AppKit does not double-offset secondary display origins.
        let win = NSWindow(
            contentRect: frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false,
            screen: nil
        )
        win.setFrame(frame, display: false)
        win.isOpaque = false
        win.hasShadow = false
        win.ignoresMouseEvents = true
        win.isReleasedWhenClosed = false
        win.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.screenSaverWindow)))
        win.collectionBehavior = [
            .canJoinAllSpaces,
            .stationary,
            .ignoresCycle,
            .fullScreenAuxiliary
        ]
        win.backgroundColor = .clear
        let view = NSView(frame: NSRect(origin: .zero, size: frame.size))
        view.autoresizingMask = [.width, .height]
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.clear.cgColor
        win.contentView = view
        win.sharingType = hideFromScreenshots ? .none : .readOnly
        return win
    }

    static func displayID(for screen: NSScreen) -> CGDirectDisplayID? {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)
            .map { CGDirectDisplayID($0.uint32Value) }
    }
}
