import AppKit
import Foundation
import SolisCore

let args = CommandLine.arguments

func argValue(_ flag: String) -> String? {
    guard let idx = args.firstIndex(of: flag), idx + 1 < args.count else { return nil }
    return args[idx + 1]
}

if args.contains("--help") || args.contains("-h") {
    print("Solis — Ultra-lightweight macOS eye-care & DisplayLink-compatible blue-light filter")
    print("Usage:")
    print("  Solis                                   Launch menu bar app")
    print("  Solis --status                          Print solar elevation, target Kelvin, and overlay state")
    print("  Solis --mode auto|manual|off            Switch mode (updates running app live)")
    print("  Solis --preset true|code|sunset|candle  Apply profile (updates running app live)")
    print("  Solis --kelvin 3400 --dim 12            Set manual Kelvin and dimming % live")
    exit(0)
}

if args.contains("--status") {
    let settings = SettingsStore().load()
    let state = ScheduleEngine.evaluate(settings: settings)
    let tint = ColorTemperature.overlayTint(kelvin: state.kelvin, dimming: state.dimming)
    print("Solis Status")
    print("  Mode:       \(settings.mode.rawValue)")
    print("  Engine:     \(settings.backend.rawValue)")
    print("  Phase:      \(state.phaseLabel)")
    print("  Kelvin:     \(Int(state.kelvin))K")
    print("  Dimming:    \(Int(state.dimming * 100))%")
    print("  App-Aware:  \(settings.appAwarePauseEnabled ? "On (\(settings.excludedBundleIDs.count) apps)" : "Off")")
    print(String(format: "  Sun Elev:   %.2f° (lat %.2f, lon %.2f)", state.solarElevation, settings.coordinates.latitude, settings.coordinates.longitude))
    print(String(format: "  Overlay:    rgba(%.2f, %.2f, %.2f, %.2f)", tint.red, tint.green, tint.blue, tint.alpha))
    exit(0)
}

// Live CLI control without launching a second GUI instance.
let hasControlFlag = args.contains("--mode") || args.contains("--preset") || args.contains("--kelvin") || args.contains("--dim")
if hasControlFlag {
    let store = SettingsStore()
    var settings = store.load()
    settings.pausedUntil = nil

    if let preset = argValue("--preset")?.lowercased() {
        settings.mode = .manual
        switch preset {
        case "true", "day":
            settings.manualKelvin = 6500; settings.manualDimming = 0.0
        case "code":
            settings.manualKelvin = 4600; settings.manualDimming = 0.04
        case "sunset":
            settings.manualKelvin = 3200; settings.manualDimming = 0.12
        case "candle":
            settings.manualKelvin = 1900; settings.manualDimming = 0.25
        default:
            fputs("Unknown preset '\(preset)'. Use: true | code | sunset | candle\n", stderr)
            exit(1)
        }
    }

    if let mode = argValue("--mode")?.lowercased() {
        switch mode {
        case "auto": settings.mode = .auto
        case "manual": settings.mode = .manual
        case "off": settings.mode = .off
        default:
            fputs("Unknown mode '\(mode)'. Use: auto | manual | off\n", stderr)
            exit(1)
        }
    }

    if let kStr = argValue("--kelvin"), let k = Double(kStr) {
        settings.mode = .manual
        settings.manualKelvin = min(max(k, ColorTemperature.minKelvin), ColorTemperature.maxKelvin)
    }

    if let dStr = argValue("--dim"), let d = Double(dStr) {
        settings.mode = .manual
        settings.manualDimming = min(max(d / 100.0, 0.0), 0.65)
    }

    store.save(settings)
    DistributedNotificationCenter.default().postNotificationName(
        DisplayController.reloadNotificationName,
        object: nil,
        userInfo: nil,
        deliverImmediately: true
    )
    print("Updated Solis: mode=\(settings.mode.rawValue), manual=\(Int(settings.manualKelvin))K, dim=\(Int(settings.manualDimming * 100))%")
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
