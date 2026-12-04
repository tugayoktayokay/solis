import Foundation
import XCTest
@testable import SolisCore

final class SolisCoreTests: XCTestCase {
    func testNeutralAtDaylight6500K() {
        let gain = ColorTemperature.rgbGain(kelvin: 6500)
        XCTAssertEqual(gain, .neutral)

        let tint = ColorTemperature.overlayTint(kelvin: 6500, dimming: 0.0)
        XCTAssertEqual(tint, .clear)
    }

    func testWarmTintHasLowBlueAndPositiveAlpha() {
        let gain = ColorTemperature.rgbGain(kelvin: 2700)
        XCTAssertEqual(gain.red, 1.0, accuracy: 0.001)
        XCTAssertLessThan(gain.blue, gain.green)
        XCTAssertLessThan(gain.green, gain.red)

        let tint = ColorTemperature.overlayTint(kelvin: 2700, dimming: 0.15)
        XCTAssertGreaterThan(tint.alpha, 0.25)
        XCTAssertLessThan(tint.alpha, 0.70)
        XCTAssertGreaterThan(tint.red, tint.blue)
    }

    func testSolarElevationIstanbulNoonVsMidnight() {
        let istanbul = Coordinates(latitude: 41.0082, longitude: 28.9784)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!

        // 09:30 UTC ~ 12:30 Istanbul solar noon in June
        let noon = cal.date(from: DateComponents(year: 2026, month: 6, day: 21, hour: 9, minute: 30))!
        let noonElev = SolarCalculator.solarElevation(date: noon, coordinates: istanbul)
        XCTAssertGreaterThan(noonElev, 65.0)

        // 21:30 UTC ~ 00:30 Istanbul midnight in June
        let midnight = cal.date(from: DateComponents(year: 2026, month: 6, day: 21, hour: 21, minute: 30))!
        let midnightElev = SolarCalculator.solarElevation(date: midnight, coordinates: istanbul)
        XCTAssertLessThan(midnightElev, -15.0)
    }

    func testScheduleAutoModeDayVsNight() {
        let istanbul = Coordinates(latitude: 41.0082, longitude: 28.9784)
        let settings = SolisSettings(
            mode: .auto,
            dayKelvin: 6500,
            nightKelvin: 2800,
            dayDimming: 0.0,
            nightDimming: 0.20,
            coordinates: istanbul
        )

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let noon = cal.date(from: DateComponents(year: 2026, month: 6, day: 21, hour: 9, minute: 30))!
        let midnight = cal.date(from: DateComponents(year: 2026, month: 6, day: 21, hour: 21, minute: 30))!

        let dayState = ScheduleEngine.evaluate(settings: settings, now: noon)
        XCTAssertEqual(dayState.phaseLabel, "Daytime")
        XCTAssertEqual(dayState.kelvin, 6500, accuracy: 0.1)
        XCTAssertEqual(dayState.dimming, 0.0, accuracy: 0.001)

        let nightState = ScheduleEngine.evaluate(settings: settings, now: midnight)
        XCTAssertEqual(nightState.phaseLabel, "Night")
        XCTAssertEqual(nightState.kelvin, 2800, accuracy: 0.1)
        XCTAssertEqual(nightState.dimming, 0.20, accuracy: 0.001)
    }

    func testPausedOverridesSchedule() {
        var settings = SolisSettings(mode: .manual, manualKelvin: 2200, manualDimming: 0.30)
        settings.pausedUntil = Date().addingTimeInterval(1800)
        let state = ScheduleEngine.evaluate(settings: settings)
        XCTAssertEqual(state.phaseLabel, "Paused")
        XCTAssertEqual(state.kelvin, 6500, accuracy: 0.1)
        XCTAssertEqual(state.dimming, 0.0, accuracy: 0.001)
    }

    func testSettingsStoreRoundTrip() {
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("solis-test-\(UUID().uuidString)")
            .appendingPathComponent("settings.json")
        let store = SettingsStore(fileURL: tmp)

        var original = SolisSettings(
            mode: .manual,
            backend: .overlay,
            nightKelvin: 2500,
            manualKelvin: 3000,
            manualDimming: 0.18,
            hideFromScreenshots: false,
            breakReminderEnabled: true
        )
        original.pausedUntil = nil
        store.save(original)

        let loaded = store.load()
        XCTAssertEqual(loaded, original)
        try? FileManager.default.removeItem(at: tmp.deletingLastPathComponent())
    }

    func testAppAwareColorTrueAutoPause() {
        let settings = SolisSettings(
            mode: .manual,
            manualKelvin: 2800,
            manualDimming: 0.20,
            appAwarePauseEnabled: true,
            excludedBundleIDs: ["com.figma.Desktop"]
        )

        let pausedState = ScheduleEngine.evaluate(
            settings: settings,
            frontmostBundleID: "com.figma.Desktop"
        )
        XCTAssertEqual(pausedState.phaseLabel, "Color-True App")
        XCTAssertEqual(pausedState.kelvin, 6500, accuracy: 0.1)
        XCTAssertEqual(pausedState.dimming, 0.0, accuracy: 0.001)

        let activeState = ScheduleEngine.evaluate(
            settings: settings,
            frontmostBundleID: "com.googlecode.iterm2"
        )
        XCTAssertEqual(activeState.phaseLabel, "Manual")
        XCTAssertEqual(activeState.kelvin, 2800, accuracy: 0.1)
    }

    func testLanguageSettingPersistence() {
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("settings.json")
        let store = SettingsStore(fileURL: tmp)
        let original = SolisSettings(language: .tr)
        store.save(original)
        XCTAssertEqual(store.load().language, .tr)
        try? FileManager.default.removeItem(at: tmp.deletingLastPathComponent())
    }
}
