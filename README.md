<p align="center">
  <img src="assets/hero-banner.png" alt="Solis — macOS Eye Care & Blue-Light Filter" width="100%" />
</p>

<p align="center">
  <a href="https://github.com/tugayoktayokay/solis/releases/latest">
    <img src="https://img.shields.io/github/v/release/tugayoktayokay/solis?style=for-the-badge&color=ff9234&label=Download" alt="Download Latest Release" />
  </a>
  <img src="https://img.shields.io/badge/macOS-13%2B-1c1c1e?style=for-the-badge&logo=apple" alt="macOS 13+" />
  <img src="https://img.shields.io/badge/Swift-Native-f05138?style=for-the-badge&logo=swift&logoColor=white" alt="Native Swift" />
  <img src="https://img.shields.io/badge/License-MIT-34c759?style=for-the-badge" alt="MIT License" />
</p>

# Solis

**Solis** is an ultra-lightweight, open-source macOS eye-care and blue-light filter built natively in Swift — designed to work reliably on **every** display, including **DisplayLink docks**, external monitors, and **Apple Silicon** Macs.

## Download & Install

1. Download **`Solis-1.2.0-macOS-arm64.dmg`** (or `.zip`) from [**GitHub Releases**](https://github.com/tugayoktayokay/solis/releases/latest).
2. Open the `.dmg` and drag **Solis.app** into **Applications**.
3. Because this free open-source build is ad-hoc signed (not Apple notarized), macOS Gatekeeper will warn on first launch. Clear quarantine once:
   ```bash
   xattr -dr com.apple.quarantine /Applications/Solis.app
   ```
   Or go to **System Settings → Privacy & Security → Open Anyway**.

## Why Solis?

macOS Night Shift does not work on **DisplayLink** virtual displays, and most open-source alternatives rely solely on `CGSetDisplayTransferByTable` gamma LUTs. **Solis** solves this with a GPU-accelerated, click-through overlay engine alongside an optional hardware gamma backend — with **0.0% idle CPU** and a lazy popover architecture that frees UI memory when closed.

| Feature | macOS Night Shift | f.lux | **Solis** |
|---|:---:|:---:|:---:|
| Works on **DisplayLink** displays | ❌ | ❌ / Unreliable | ✅ |
| Hide warm tint from screenshots (`sharingType = .none`) | ❌ | ❌ | ✅ |
| Per-display independent toggle | ❌ | ❌ | ✅ |
| App-aware auto-pause (Figma, Photoshop, Photos…) | ❌ | ⚠️ | ✅ |
| Extra dimming + candle mode down to `1800K` | ❌ (`2700K` min) | ✅ | ✅ |
| Zero-permission NOAA solar schedule (timezone-based) | ⚠️ | ⚠️ | ✅ |
| Optional 20-20-20 eye-break reminder | ❌ | ❌ | ✅ |
| Turkish / English / System language | ✅ | ❌ | ✅ |
| Open-source (MIT) & zero external dependencies | ❌ | ❌ | ✅ |

## Highlights

- **Lazy Low-RAM Architecture:** SwiftUI popover is created on click and released immediately on close. Idle CPU stays at **0.0%**.
- **Per-Display Control:** Keep warm eye protection on your reading/coding display while leaving your design monitor in true color.
- **App-Aware Auto-Pause:** Automatically pauses tint in color-critical apps (Figma, Photoshop, Lightroom, Photos, DaVinci Resolve) and resumes when you switch back.
- **Quick Controls:** Right-click the menu bar icon to instantly pause/resume without opening the popover.
- **Profiles:** One-click presets for **True (`6500K`)**, **Code (`4600K`)**, **Sunset (`3200K`)**, and **Candle (`1900K`)**.

## CLI Control

```bash
/Applications/Solis.app/Contents/MacOS/Solis --status
/Applications/Solis.app/Contents/MacOS/Solis --preset code
/Applications/Solis.app/Contents/MacOS/Solis --kelvin 3200 --dim 12
/Applications/Solis.app/Contents/MacOS/Solis --mode auto
/Applications/Solis.app/Contents/MacOS/Solis --mode off
```

## Build from Source

Requires macOS 13+ and Swift 5.9+ (Xcode Command Line Tools).

```bash
git clone https://github.com/tugayoktayokay/solis.git
cd solis
swift test
./scripts/build-app.sh --install --release
```

## License

MIT License — see [LICENSE](LICENSE).
