import AppKit
import Foundation
import SolisCore

let args = CommandLine.arguments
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
    print(String(format: "  Sun Elev:   %.2f° (lat %.2f, lon %.2f)", state.solarElevation, settings.coordinates.latitude, settings.coordinates.longitude))
    print(String(format: "  Overlay:    rgba(%.2f, %.2f, %.2f, %.2f)", tint.red, tint.green, tint.blue, tint.alpha))
    exit(0)
}

if args.contains("--help") || args.contains("-h") {
    print("Solis — Ultra-lightweight macOS eye-care & DisplayLink-compatible blue-light filter")
    print("Usage:")
    print("  Solis            Launch menu bar app")
    print("  Solis --status   Print current solar elevation, target Kelvin, and overlay state")
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
