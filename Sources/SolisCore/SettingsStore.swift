import Foundation

public struct SolisSettings: Codable, Equatable, Sendable {
    public var mode: SolisMode
    public var backend: RenderBackend
    public var dayKelvin: Double
    public var nightKelvin: Double
    public var dayDimming: Double
    public var nightDimming: Double
    public var manualKelvin: Double
    public var manualDimming: Double
    public var coordinates: Coordinates
    public var hideFromScreenshots: Bool
    public var breakReminderEnabled: Bool
    public var pausedUntil: Date?

    public init(
        mode: SolisMode = .auto,
        backend: RenderBackend = .overlay,
        dayKelvin: Double = 6500,
        nightKelvin: Double = 3200,
        dayDimming: Double = 0.0,
        nightDimming: Double = 0.12,
        manualKelvin: Double = 3400,
        manualDimming: Double = 0.10,
        coordinates: Coordinates = .fromCurrentTimeZone(),
        hideFromScreenshots: Bool = true,
        breakReminderEnabled: Bool = false,
        pausedUntil: Date? = nil
    ) {
        self.mode = mode
        self.backend = backend
        self.dayKelvin = dayKelvin
        self.nightKelvin = nightKelvin
        self.dayDimming = dayDimming
        self.nightDimming = nightDimming
        self.manualKelvin = manualKelvin
        self.manualDimming = manualDimming
        self.coordinates = coordinates
        self.hideFromScreenshots = hideFromScreenshots
        self.breakReminderEnabled = breakReminderEnabled
        self.pausedUntil = pausedUntil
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
