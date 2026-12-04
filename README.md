# Solis

**Ultra-lightweight, open-source macOS eye-care & blue-light filter — built natively in Swift for DisplayLink, multi-monitor 144Hz, and Apple Silicon.**

macOS Night Shift does not work on DisplayLink monitors, and gamma-table apps like f.lux break on DisplayLink virtual pipes and newer macOS releases. **Solis** solves this with a zero-dependency native Swift architecture that works identically across **every** connected display with ~0.0% idle CPU.

## Why Solis?

| Feature | Night Shift | f.lux | **Solis** |
|---|:---:|:---:|:---:|
| Works on **DisplayLink** monitors | ❌ | ❌ / unreliable | ✅ |
| Works on **144Hz / multi-monitor** | ✅ (native only) | ⚠️ | ✅ |
| Extra software **dimming** below min brightness | ❌ | ✅ | ✅ |
| Warmer than 2700K (down to **1800K**) | ❌ | ✅ | ✅ |
| **Hide tint from screenshots** & screen sharing | ❌ | ❌ | ✅ |
| **Zero external dependencies** (pure Swift) | — | Closed source | ✅ MIT |
| **No location permission required** (NOAA solar) | ⚠️ | ⚠️ | ✅ |
| Optional **20-20-20** eye-break reminder | ❌ | ❌ | ✅ |

## Features

- **Dual Rendering Engine:**
  - **Overlay (Default):** Hardware-composited, click-through (`ignoresMouseEvents`), all-Spaces `NSWindow` per display. Guaranteed to work on DisplayLink, built-in Retina, and high-refresh monitors without touching ColorSync profiles.
  - **Hardware Gamma:** Optional `CGSetDisplayTransferByTable` backend for native GPU monitors.
- **NOAA Solar Schedule:** Smoothstep transition from daytime (`+3°`) to civil twilight (`-6°`) using your system time zone — no GPS permission prompts, zero telemetry.
- **Screenshot-Safe:** Uses `NSWindow.SharingType.none` so screenshots and screen recordings stay color-accurate.
- **Quick Presets:** `Day (6500K)`, `Read (4200K)`, `Sunset (3200K)`, `Candle (2000K)`, plus `Pause 1h`.
- **CLI Status:** Run `Solis --status` to inspect solar elevation, active Kelvin, dimming, and RGBA overlay values.

## Build & Install

Requires macOS 13+ and Swift 6+ (Xcode Command Line Tools).

```bash
git clone https://github.com/tugayoktayokay/solis.git
cd solis
swift test
./scripts/build-app.sh --install
open /Applications/Solis.app
```

## CLI Usage

```bash
/Applications/Solis.app/Contents/MacOS/Solis --status
```

## Architecture

- `Sources/SolisCore` — Pure, unit-tested Swift library (`ColorTemperature`, `SolarCalculator`, `ScheduleEngine`, `SettingsStore`)
- `Sources/SolisApp` — Lightweight AppKit + SwiftUI menu bar app (`OverlayEngine`, `GammaEngine`, `DisplayController`, `PopoverView`)
- `Tests/SolisCoreTests` — XCTest suite covering Planckian color curve, NOAA solar elevation, scheduling, and persistence

## License

MIT — see [LICENSE](LICENSE).
