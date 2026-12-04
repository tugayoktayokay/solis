import AppKit
import Combine
import Foundation
import SolisCore
import UserNotifications

@MainActor
final class DisplayController: ObservableObject {
    @Published var settings: SolisSettings {
        didSet {
            store.save(settings)
            refreshNow()
        }
    }
    @Published private(set) var activeState: TargetDisplayState
    @Published private(set) var connectedDisplayCount: Int = NSScreen.screens.count
    @Published private(set) var isPreviewingNight: Bool = false

    private let store: SettingsStore
    private let overlayEngine = OverlayEngine()
    private let gammaEngine = GammaEngine()
    private var tickTimer: Timer?
    private var breakTimer: Timer?
    private var previewResetTimer: Timer?
    private var screenObserver: NSObjectProtocol?
    private var wakeObserver: NSObjectProtocol?

    init(store: SettingsStore = SettingsStore()) {
        self.store = store
        let loaded = store.load()
        self.settings = loaded
        self.activeState = ScheduleEngine.evaluate(settings: loaded)

        setupObservers()
        startTimers()
        refreshNow()
    }

    func refreshNow() {
        let now = Date()
        if let pauseUntil = settings.pausedUntil, pauseUntil <= now {
            settings.pausedUntil = nil
            return
        }

        let evaluated = ScheduleEngine.evaluate(settings: settings, now: now)
        let target: TargetDisplayState
        if isPreviewingNight && settings.mode == .auto {
            target = TargetDisplayState(
                kelvin: settings.nightKelvin,
                dimming: settings.nightDimming,
                solarElevation: evaluated.solarElevation,
                phaseLabel: "Preview"
            )
        } else {
            target = evaluated
        }
        activeState = target
        connectedDisplayCount = NSScreen.screens.count

        switch settings.backend {
        case .overlay:
            gammaEngine.restore()
            let tint = ColorTemperature.overlayTint(kelvin: target.kelvin, dimming: target.dimming)
            overlayEngine.apply(tint: tint, hideFromScreenshots: settings.hideFromScreenshots)
        case .gamma:
            overlayEngine.hideAll()
            gammaEngine.apply(kelvin: target.kelvin, dimming: target.dimming)
        }
    }

    func previewNightSettings(holdSeconds: TimeInterval = 3.0) {
        isPreviewingNight = true
        refreshNow()
        previewResetTimer?.invalidate()
        previewResetTimer = Timer.scheduledTimer(withTimeInterval: holdSeconds, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.isPreviewingNight = false
                self?.refreshNow()
            }
        }
    }

    func applyPreset(kelvin: Double, dimming: Double) {
        isPreviewingNight = false
        previewResetTimer?.invalidate()
        settings.pausedUntil = nil
        settings.mode = .manual
        settings.manualKelvin = kelvin
        settings.manualDimming = dimming
    }

    func pauseForOneHour() {
        settings.pausedUntil = Date().addingTimeInterval(3600)
    }

    func resumeNow() {
        settings.pausedUntil = nil
        if settings.mode == .off {
            settings.mode = .auto
        }
    }

    func shutdown() {
        tickTimer?.invalidate()
        breakTimer?.invalidate()
        previewResetTimer?.invalidate()
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
        }
        if let wakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver)
        }
        overlayEngine.teardown()
        gammaEngine.restore()
    }

    private func setupObservers() {
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.overlayEngine.handleScreenChange()
                self?.refreshNow()
            }
        }

        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshNow()
            }
        }
    }

    private func startTimers() {
        // Re-evaluate solar curve every 60s -> ~0.0% idle CPU.
        tickTimer = Timer.scheduledTimer(withTimeInterval: 60.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refreshNow()
            }
        }
        tickTimer?.tolerance = 10.0

        // Optional 20-20-20 eye-rest reminder (checked every 20 minutes).
        breakTimer = Timer.scheduledTimer(withTimeInterval: 1200.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.settings.breakReminderEnabled else { return }
                self.sendBreakNotification()
            }
        }
        breakTimer?.tolerance = 30.0
    }

    private func sendBreakNotification() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = "Solis — 20-20-20 Eye Break"
            content.body = "Look at something 20 feet (6m) away for 20 seconds to relax your eyes."
            let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
            UNUserNotificationCenter.current().add(req)
        }
    }
}
