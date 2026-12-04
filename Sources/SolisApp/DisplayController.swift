import AppKit
import Combine
import Foundation
import ServiceManagement
import SolisCore
import UserNotifications

struct ConnectedDisplayInfo: Identifiable, Equatable {
    let id: UInt32
    let name: String
    let isMain: Bool
}

@MainActor
final class DisplayController: ObservableObject {
    static let reloadNotificationName = Notification.Name("com.tugayoktayokay.solis.reload")

    @Published var settings: SolisSettings {
        didSet {
            if !suppressSave {
                store.save(settings)
            }
            refreshNow()
        }
    }
    @Published private(set) var activeState: TargetDisplayState
    @Published private(set) var connectedDisplays: [ConnectedDisplayInfo] = []
    @Published private(set) var frontmostAppName: String?
    @Published private(set) var frontmostBundleID: String?
    @Published private(set) var isPreviewing: Bool = false
    @Published var launchAtLogin: Bool = false
    @Published var launchAtLoginRequiresApproval: Bool = false
    @Published var launchAtLoginError: String?

    private let store: SettingsStore
    private let overlayEngine = OverlayEngine()
    private let gammaEngine = GammaEngine()
    private var tickTimer: Timer?
    private var breakTimer: Timer?
    private var previewResetTimer: Timer?
    private var previewKelvin: Double?
    private var previewDimming: Double?
    private var suppressSave = false

    private var screenObserver: NSObjectProtocol?
    private var wakeObserver: NSObjectProtocol?
    private var appActivateObserver: NSObjectProtocol?
    private var distributedObserver: NSObjectProtocol?

    init(store: SettingsStore = SettingsStore()) {
        self.store = store
        let loaded = store.load()
        self.settings = loaded
        self.activeState = ScheduleEngine.evaluate(settings: loaded)
        self.launchAtLogin = Self.readLaunchAtLogin()

        updateFrontmostApp()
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

        refreshConnectedDisplays()

        let evaluated = ScheduleEngine.evaluate(
            settings: settings,
            now: now,
            frontmostBundleID: frontmostBundleID
        )
        let target: TargetDisplayState
        if isPreviewing, let pK = previewKelvin, let pD = previewDimming {
            target = TargetDisplayState(
                kelvin: pK,
                dimming: pD,
                solarElevation: evaluated.solarElevation,
                phaseLabel: "Preview"
            )
        } else {
            target = evaluated
        }
        activeState = target

        let disabledSet = Set(settings.disabledDisplayIDs.map { CGDirectDisplayID($0) })

        switch settings.backend {
        case .overlay:
            gammaEngine.restore()
            let tint = ColorTemperature.overlayTint(kelvin: target.kelvin, dimming: target.dimming)
            overlayEngine.apply(
                tint: tint,
                hideFromScreenshots: settings.hideFromScreenshots,
                disabledDisplayIDs: disabledSet
            )
        case .gamma:
            overlayEngine.hideAll()
            gammaEngine.apply(
                kelvin: target.kelvin,
                dimming: target.dimming,
                disabledDisplayIDs: disabledSet
            )
        }
    }

    func preview(kelvin: Double, dimming: Double, holdSeconds: TimeInterval = 3.0) {
        isPreviewing = true
        previewKelvin = kelvin
        previewDimming = dimming
        refreshNow()
        previewResetTimer?.invalidate()
        previewResetTimer = Timer.scheduledTimer(withTimeInterval: holdSeconds, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.isPreviewing = false
                self?.previewKelvin = nil
                self?.previewDimming = nil
                self?.refreshNow()
            }
        }
    }

    func applyPreset(kelvin: Double, dimming: Double) {
        isPreviewing = false
        previewResetTimer?.invalidate()
        settings.pausedUntil = nil
        settings.mode = .manual
        settings.manualKelvin = kelvin
        settings.manualDimming = dimming
    }

    func toggleQuickPause() {
        if let until = settings.pausedUntil, until > Date() {
            settings.pausedUntil = nil
        } else {
            settings.pausedUntil = Date().addingTimeInterval(3600)
        }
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

    func toggleDisplay(_ displayID: UInt32) {
        if let idx = settings.disabledDisplayIDs.firstIndex(of: displayID) {
            settings.disabledDisplayIDs.remove(at: idx)
        } else {
            settings.disabledDisplayIDs.append(displayID)
        }
    }

    func isDisplayEnabled(_ displayID: UInt32) -> Bool {
        !settings.disabledDisplayIDs.contains(displayID)
    }

    func toggleFrontmostAppExclusion() {
        guard let bundleID = frontmostBundleID,
              bundleID != Bundle.main.bundleIdentifier else { return }
        if let idx = settings.excludedBundleIDs.firstIndex(of: bundleID) {
            settings.excludedBundleIDs.remove(at: idx)
        } else {
            settings.excludedBundleIDs.append(bundleID)
        }
    }

    var isFrontmostAppExcluded: Bool {
        guard let bundleID = frontmostBundleID else { return false }
        return settings.excludedBundleIDs.contains(bundleID)
    }

    func refreshLaunchAtLoginState() {
        launchAtLogin = Self.readLaunchAtLogin()
        if #available(macOS 13.0, *) {
            launchAtLoginRequiresApproval = (SMAppService.mainApp.status == .requiresApproval)
        }
        if launchAtLogin {
            launchAtLoginError = nil
            launchAtLoginRequiresApproval = false
        }
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        launchAtLoginError = nil
        launchAtLoginRequiresApproval = false
        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    try SMAppService.mainApp.register()
                    if SMAppService.mainApp.status == .requiresApproval {
                        launchAtLoginRequiresApproval = true
                        launchAtLoginError = L10n(language: settings.language).launchAtLoginApprovalNeeded
                    }
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                let inApps = Bundle.main.bundleURL.path.hasPrefix("/Applications/")
                launchAtLoginError = inApps
                    ? error.localizedDescription
                    : L10n(language: settings.language).launchAtLoginMoveError
            }
        }
        launchAtLogin = Self.readLaunchAtLogin()
    }

    func openLoginItemsSettings() {
        if #available(macOS 13.0, *) {
            SMAppService.openSystemSettingsLoginItems()
        }
    }

    private static func readLaunchAtLogin() -> Bool {
        if #available(macOS 13.0, *) {
            return SMAppService.mainApp.status == .enabled
        }
        return false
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
        if let appActivateObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(appActivateObserver)
        }
        if let distributedObserver {
            DistributedNotificationCenter.default().removeObserver(distributedObserver)
        }
        overlayEngine.teardown()
        gammaEngine.restore()
    }

    private func refreshConnectedDisplays() {
        let screens = NSScreen.screens
        var result: [ConnectedDisplayInfo] = []
        for (idx, screen) in screens.enumerated() {
            guard let id = OverlayEngine.displayID(for: screen) else { continue }
            let rawName = screen.localizedName.isEmpty ? "Display \(idx + 1)" : screen.localizedName
            result.append(ConnectedDisplayInfo(
                id: UInt32(id),
                name: "\(idx + 1): \(rawName)",
                isMain: screen == NSScreen.main
            ))
        }
        if result != connectedDisplays {
            connectedDisplays = result
        }
    }

    private func updateFrontmostApp() {
        let app = NSWorkspace.shared.frontmostApplication
        let bundleID = app?.bundleIdentifier
        // Ignore Solis itself when user clicks the menu bar icon.
        if bundleID == Bundle.main.bundleIdentifier {
            return
        }
        frontmostBundleID = bundleID
        frontmostAppName = app?.localizedName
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

        // Event-driven app awareness: 0.0% idle CPU.
        appActivateObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                let oldBundle = self.frontmostBundleID
                self.updateFrontmostApp()
                if oldBundle != self.frontmostBundleID && self.settings.appAwarePauseEnabled {
                    self.refreshNow()
                }
            }
        }

        // Instant CLI -> running app sync.
        distributedObserver = DistributedNotificationCenter.default().addObserver(
            forName: Self.reloadNotificationName,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.suppressSave = true
                self.settings = self.store.load()
                self.suppressSave = false
            }
        }
    }

    private func startTimers() {
        // Re-evaluate solar curve every 60s with generous tolerance for App Nap -> ~0.0% idle CPU.
        tickTimer = Timer.scheduledTimer(withTimeInterval: 60.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refreshNow()
            }
        }
        tickTimer?.tolerance = 15.0

        // Optional 20-20-20 eye-rest reminder.
        breakTimer = Timer.scheduledTimer(withTimeInterval: 1200.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.settings.breakReminderEnabled else { return }
                self.sendBreakNotification()
            }
        }
        breakTimer?.tolerance = 30.0
    }

    private func sendBreakNotification() {
        let l10n = L10n(language: settings.language)
        let title = l10n.breakTitle
        let body = l10n.breakBody
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
            UNUserNotificationCenter.current().add(req)
        }
    }
}
