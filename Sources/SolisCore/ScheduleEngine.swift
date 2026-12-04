import Foundation

public enum SolisMode: String, Codable, CaseIterable, Sendable {
    case auto = "Auto (Sun)"
    case manual = "Manual"
    case off = "Off"
}

public enum RenderBackend: String, Codable, CaseIterable, Sendable {
    /// Works on every monitor including DisplayLink, 144Hz, and macOS 26 virtual pipes.
    case overlay = "Overlay (All Displays / DisplayLink)"
    /// Hardware gamma table via CGSetDisplayTransferByTable (native GPU monitors).
    case gamma = "Hardware Gamma (Native GPU)"
}

public struct TargetDisplayState: Equatable, Sendable {
    public let kelvin: Double
    public let dimming: Double
    public let solarElevation: Double
    public let phaseLabel: String

    public init(kelvin: Double, dimming: Double, solarElevation: Double, phaseLabel: String) {
        self.kelvin = kelvin
        self.dimming = dimming
        self.solarElevation = solarElevation
        self.phaseLabel = phaseLabel
    }
}

public enum ScheduleEngine {
    /// Computes the active color temperature and dimming based on current settings, time, and active app.
    public static func evaluate(
        settings: SolisSettings,
        now: Date = Date(),
        frontmostBundleID: String? = nil
    ) -> TargetDisplayState {
        let elevation = SolarCalculator.solarElevation(date: now, coordinates: settings.coordinates)

        if let pauseUntil = settings.pausedUntil, pauseUntil > now {
            return TargetDisplayState(
                kelvin: ColorTemperature.maxKelvin,
                dimming: 0.0,
                solarElevation: elevation,
                phaseLabel: "Paused"
            )
        }

        if settings.appAwarePauseEnabled,
           let bundleID = frontmostBundleID,
           settings.excludedBundleIDs.contains(bundleID) {
            return TargetDisplayState(
                kelvin: ColorTemperature.maxKelvin,
                dimming: 0.0,
                solarElevation: elevation,
                phaseLabel: "Color-True App"
            )
        }

        switch settings.mode {
        case .off:
            return TargetDisplayState(
                kelvin: ColorTemperature.maxKelvin,
                dimming: 0.0,
                solarElevation: elevation,
                phaseLabel: "Off"
            )

        case .manual:
            return TargetDisplayState(
                kelvin: settings.manualKelvin,
                dimming: settings.manualDimming,
                solarElevation: elevation,
                phaseLabel: "Manual"
            )

        case .auto:
            // Transition smoothly between +3 deg (daytime) and -6 deg (civil twilight end).
            let dayThreshold = 3.0
            let nightThreshold = -6.0

            let nightFactor: Double
            let phase: String
            if elevation >= dayThreshold {
                nightFactor = 0.0
                phase = "Daytime"
            } else if elevation <= nightThreshold {
                nightFactor = 1.0
                phase = "Night"
            } else {
                let linear = (dayThreshold - elevation) / (dayThreshold - nightThreshold)
                // Smoothstep easing for natural eye adaptation.
                nightFactor = linear * linear * (3.0 - 2.0 * linear)
                phase = "Transition"
            }

            let kelvin = settings.dayKelvin + (settings.nightKelvin - settings.dayKelvin) * nightFactor
            let dimming = settings.dayDimming + (settings.nightDimming - settings.dayDimming) * nightFactor

            return TargetDisplayState(
                kelvin: kelvin,
                dimming: dimming,
                solarElevation: elevation,
                phaseLabel: phase
            )
        }
    }
}
