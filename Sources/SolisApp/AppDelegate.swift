import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private var statusItem: NSStatusItem?
    private let popover = NSPopover()
    private let controller = DisplayController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            button.image = NSImage(systemSymbolName: "sun.horizon.fill", accessibilityDescription: "Solis")
            button.action = #selector(handleStatusBarClick(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.target = self
            button.toolTip = "Solis — Left-click: controls • Right-click: pause/resume"
        }
        statusItem = item

        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        // Lazy SwiftUI hosting: contentViewController stays nil until opened to keep idle RAM minimal.
    }

    func applicationWillTerminate(_ notification: Notification) {
        controller.shutdown()
    }

    func popoverDidClose(_ notification: Notification) {
        // Release SwiftUI hosting tree when closed so idle memory stays low.
        popover.contentViewController = nil
    }

    @objc private func handleStatusBarClick(_ sender: Any?) {
        guard let event = NSApp.currentEvent else {
            togglePopover(sender)
            return
        }
        if event.type == .rightMouseUp || event.modifierFlags.contains(.option) {
            controller.toggleQuickPause()
            updateStatusIcon()
        } else {
            togglePopover(sender)
        }
    }

    private func updateStatusIcon() {
        let paused = controller.settings.pausedUntil.map { $0 > Date() } ?? false
        let off = controller.settings.mode == .off || paused
        let symbol = off ? "sun.horizon" : "sun.horizon.fill"
        statusItem?.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Solis")
    }

    private func togglePopover(_ sender: Any?) {
        guard let button = statusItem?.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            controller.refreshLaunchAtLoginState()
            controller.refreshNow()
            let hostingController = NSHostingController(
                rootView: PopoverView(controller: controller) { [weak self] in
                    self?.controller.shutdown()
                    NSApp.terminate(nil)
                }
            )
            hostingController.sizingOptions = .preferredContentSize
            popover.contentViewController = hostingController
            hostingController.view.layoutSubtreeIfNeeded()
            let fitting = hostingController.view.fittingSize
            let maxH = min(max(fitting.height, 400), 580)
            popover.contentSize = NSSize(width: 356, height: maxH)

            NSApp.activate(ignoringOtherApps: true)
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}
