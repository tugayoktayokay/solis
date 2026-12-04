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

    func apply(tint: OverlayTint, hideFromScreenshots: Bool) {
        self.lastTint = tint
        self.hideFromScreenshots = hideFromScreenshots

        if tint.alpha < 0.002 {
            hideAll()
            return
        }

        let screens = NSScreen.screens
        var activeIDs = Set<CGDirectDisplayID>()

        for screen in screens {
            guard let id = displayID(for: screen) else { continue }
            activeIDs.insert(id)

            let win = windows[id] ?? createOverlayWindow(for: screen)
            windows[id] = win

            if win.frame != screen.frame {
                win.setFrame(screen.frame, display: false)
            }
            win.sharingType = hideFromScreenshots ? .none : .readOnly
            win.backgroundColor = NSColor(
                calibratedRed: tint.red,
                green: tint.green,
                blue: tint.blue,
                alpha: tint.alpha
            )
            if !win.isVisible {
                win.orderFrontRegardless()
            }
        }

        // Clean up windows for disconnected displays.
        for (id, win) in windows where !activeIDs.contains(id) {
            win.orderOut(nil)
            windows.removeValue(forKey: id)
        }
    }

    func handleScreenChange() {
        apply(tint: lastTint, hideFromScreenshots: hideFromScreenshots)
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

    private func createOverlayWindow(for screen: NSScreen) -> NSWindow {
        let win = NSWindow(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false,
            screen: screen
        )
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
        win.sharingType = hideFromScreenshots ? .none : .readOnly
        return win
    }

    private func displayID(for screen: NSScreen) -> CGDirectDisplayID? {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)
            .map { CGDirectDisplayID($0.uint32Value) }
    }
}
