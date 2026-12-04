import Foundation

/// RGB color multipliers in [0.0, 1.0].
public struct RGBGain: Equatable, Sendable {
    public let red: Double
    public let green: Double
    public let blue: Double

    public init(red: Double, green: Double, blue: Double) {
        self.red = min(max(red, 0.0), 1.0)
        self.green = min(max(green, 0.0), 1.0)
        self.blue = min(max(blue, 0.0), 1.0)
    }

    public static let neutral = RGBGain(red: 1.0, green: 1.0, blue: 1.0)
}

/// Overlay RGBA tint suitable for compositing over any display (including DisplayLink).
public struct OverlayTint: Equatable, Sendable {
    public let red: Double
    public let green: Double
    public let blue: Double
    public let alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double) {
        self.red = min(max(red, 0.0), 1.0)
        self.green = min(max(green, 0.0), 1.0)
        self.blue = min(max(blue, 0.0), 1.0)
        self.alpha = min(max(alpha, 0.0), 0.85)
    }

    public static let clear = OverlayTint(red: 0, green: 0, blue: 0, alpha: 0)
}

public enum ColorTemperature {
    public static let minKelvin: Double = 1800
    public static let maxKelvin: Double = 6500

    /// Converts color temperature in Kelvin [1800, 6500] into per-channel RGB gain
    /// using Tanner Helland's Planckian locus approximation, normalized to 6500K = (1, 1, 1).
    public static func rgbGain(kelvin: Double) -> RGBGain {
        let clamped = min(max(kelvin, minKelvin), maxKelvin)
        if clamped >= 6490 {
            return .neutral
        }

        let temp = clamped / 100.0
        let r: Double = 255.0

        let gRaw = 99.4708025861 * log(temp) - 161.1195681661
        let g = min(max(gRaw, 0.0), 255.0)

        let b: Double
        if temp <= 19.0 {
            b = 0.0
        } else {
            let bRaw = 138.5177312231 * log(temp - 10.0) - 305.0447927307
            b = min(max(bRaw, 0.0), 255.0)
        }

        return RGBGain(red: r / 255.0, green: g / 255.0, blue: b / 255.0)
    }

    /// Computes a warm amber + dimming overlay RGBA for displays where hardware gamma
    /// or Night Shift does not apply (such as DisplayLink or macOS 26 virtual pipes).
    ///
    /// - Parameters:
    ///   - kelvin: Desired color temperature (1800K..6500K).
    ///   - dimming: Extra software brightness reduction in [0.0, 0.65].
    public static func overlayTint(kelvin: Double, dimming: Double) -> OverlayTint {
        let clampedK = min(max(kelvin, minKelvin), maxKelvin)
        let clampedDim = min(max(dimming, 0.0), 0.65)

        // Warmth factor: 0.0 at 6500K -> 1.0 at 1800K (perceptually eased via mireds)
        let miredMin = 1_000_000.0 / maxKelvin
        let miredMax = 1_000_000.0 / minKelvin
        let miredCur = 1_000_000.0 / clampedK
        let warmth = min(max((miredCur - miredMin) / (miredMax - miredMin), 0.0), 1.0)

        if warmth < 0.005 && clampedDim < 0.005 {
            return .clear
        }

        // Amber filter color shifts deeper orange as warmth increases.
        let amberR = 1.0
        let amberG = 0.56 - (0.24 * warmth)
        let amberB = 0.08 * (1.0 - warmth)

        // Warm tint opacity caps at ~0.46 so text contrast remains crisp.
        let warmAlpha = warmth * 0.46

        // Combine warm amber layer with neutral black dimming layer using Porter-Duff source-over.
        let combinedAlpha = 1.0 - (1.0 - warmAlpha) * (1.0 - clampedDim)
        guard combinedAlpha > 0.001 else {
            return .clear
        }

        // Premultiplied blend: black dimming contributes 0 to RGB, warm layer contributes (amber * warmAlpha).
        let outR = (amberR * warmAlpha) / combinedAlpha
        let outG = (amberG * warmAlpha) / combinedAlpha
        let outB = (amberB * warmAlpha) / combinedAlpha

        return OverlayTint(red: outR, green: outG, blue: outB, alpha: combinedAlpha)
    }
}
