import Foundation

public enum AppLanguage: String, Codable, CaseIterable, Sendable {
    case system = "system"
    case tr = "tr"
    case en = "en"
}

public struct SolisSettings: Codable, Equatable, Sendable {
    public var mode: SolisMode
    public var backend: RenderBackend
    public var language: AppLanguage
    public var dayKelvin: Double
    public var nightKelvin: Double
    public var dayDimming: Double
    public var nightDimming: Double
    public var manualKelvin: Double
    public var manualDimming: Double
    public var coordinates: Coordinates
    public var hideFromScreenshots: Bool
    public var breakReminderEnabled: Bool
    public var appAwarePauseEnabled: Bool
    public var excludedBundleIDs: [String]
    public var disabledDisplayIDs: [UInt32]
    public var pausedUntil: Date?

    public static let defaultColorCriticalApps: [String] = [
        "com.figma.Desktop",
        "com.adobe.Photoshop",
        "com.adobe.LightroomClassicCC7",
        "com.apple.Photos",
        "com.blackmagic-design.DaVinciResolve"
    ]

    public init(
        mode: SolisMode = .auto,
        backend: RenderBackend = .overlay,
        language: AppLanguage = .system,
        dayKelvin: Double = 6500,
        nightKelvin: Double = 3200,
        dayDimming: Double = 0.0,
        nightDimming: Double = 0.12,
        manualKelvin: Double = 4600,
        manualDimming: Double = 0.05,
        coordinates: Coordinates = .fromCurrentTimeZone(),
        hideFromScreenshots: Bool = true,
        breakReminderEnabled: Bool = false,
        appAwarePauseEnabled: Bool = true,
        excludedBundleIDs: [String] = SolisSettings.defaultColorCriticalApps,
        disabledDisplayIDs: [UInt32] = [],
        pausedUntil: Date? = nil
    ) {
        self.mode = mode
        self.backend = backend
        self.language = language
        self.dayKelvin = dayKelvin
        self.nightKelvin = nightKelvin
        self.dayDimming = dayDimming
        self.nightDimming = nightDimming
        self.manualKelvin = manualKelvin
        self.manualDimming = manualDimming
        self.coordinates = coordinates
        self.hideFromScreenshots = hideFromScreenshots
        self.breakReminderEnabled = breakReminderEnabled
        self.appAwarePauseEnabled = appAwarePauseEnabled
        self.excludedBundleIDs = excludedBundleIDs
        self.disabledDisplayIDs = disabledDisplayIDs
        self.pausedUntil = pausedUntil
    }

    // Backward-compatible decoding so older settings.json files migrate cleanly.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = SolisSettings()
        self.mode = try c.decodeIfPresent(SolisMode.self, forKey: .mode) ?? d.mode
        self.backend = try c.decodeIfPresent(RenderBackend.self, forKey: .backend) ?? d.backend
        self.language = try c.decodeIfPresent(AppLanguage.self, forKey: .language) ?? d.language
        self.dayKelvin = try c.decodeIfPresent(Double.self, forKey: .dayKelvin) ?? d.dayKelvin
        self.nightKelvin = try c.decodeIfPresent(Double.self, forKey: .nightKelvin) ?? d.nightKelvin
        self.dayDimming = try c.decodeIfPresent(Double.self, forKey: .dayDimming) ?? d.dayDimming
        self.nightDimming = try c.decodeIfPresent(Double.self, forKey: .nightDimming) ?? d.nightDimming
        self.manualKelvin = try c.decodeIfPresent(Double.self, forKey: .manualKelvin) ?? d.manualKelvin
        self.manualDimming = try c.decodeIfPresent(Double.self, forKey: .manualDimming) ?? d.manualDimming
        self.coordinates = try c.decodeIfPresent(Coordinates.self, forKey: .coordinates) ?? d.coordinates
        self.hideFromScreenshots = try c.decodeIfPresent(Bool.self, forKey: .hideFromScreenshots) ?? d.hideFromScreenshots
        self.breakReminderEnabled = try c.decodeIfPresent(Bool.self, forKey: .breakReminderEnabled) ?? d.breakReminderEnabled
        self.appAwarePauseEnabled = try c.decodeIfPresent(Bool.self, forKey: .appAwarePauseEnabled) ?? d.appAwarePauseEnabled
        self.excludedBundleIDs = try c.decodeIfPresent([String].self, forKey: .excludedBundleIDs) ?? d.excludedBundleIDs
        self.disabledDisplayIDs = try c.decodeIfPresent([UInt32].self, forKey: .disabledDisplayIDs) ?? d.disabledDisplayIDs
        self.pausedUntil = try c.decodeIfPresent(Date.self, forKey: .pausedUntil)
    }
}

public final class SettingsStore: @unchecked Sendable {
    public let fileURL: URL

    public init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            self.fileURL = base.appendingPathComponent("Solis", isDirectory: true)
                .appendingPathComponent("settings.json")
        }
    }

    public func load() -> SolisSettings {
        guard let data = try? Data(contentsOf: fileURL) else {
            return SolisSettings()
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode(SolisSettings.self, from: data)) ?? SolisSettings()
    }

    public func save(_ settings: SolisSettings) {
        let dir = fileURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(settings) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
