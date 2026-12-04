import CoreGraphics
import Foundation
import SolisCore

/// Optional hardware ColorSync gamma engine for native GPU displays.
@MainActor
final class GammaEngine {
    private var isApplied = false

    func apply(kelvin: Double, dimming: Double, disabledDisplayIDs: Set<CGDirectDisplayID>) {
        let gain = ColorTemperature.rgbGain(kelvin: kelvin)
        let brightness = max(1.0 - min(max(dimming, 0.0), 0.65), 0.35)

        if gain == .neutral && brightness >= 0.999 {
            restore()
            return
        }

        var count: UInt32 = 0
        CGGetActiveDisplayList(0, nil, &count)
        guard count > 0 else { return }

        var displays = [CGDirectDisplayID](repeating: 0, count: Int(count))
        CGGetActiveDisplayList(count, &displays, &count)

        let tableSize = 256
        var rTable = [CGGammaValue](repeating: 0, count: tableSize)
        var gTable = [CGGammaValue](repeating: 0, count: tableSize)
        var bTable = [CGGammaValue](repeating: 0, count: tableSize)
        var linearTable = [CGGammaValue](repeating: 0, count: tableSize)

        for i in 0..<tableSize {
            let linear = Float(i) / Float(tableSize - 1)
            linearTable[i] = linear
            rTable[i] = linear * Float(gain.red * brightness)
            gTable[i] = linear * Float(gain.green * brightness)
            bTable[i] = linear * Float(gain.blue * brightness)
        }

        for display in displays {
            if disabledDisplayIDs.contains(display) {
                CGSetDisplayTransferByTable(display, UInt32(tableSize), linearTable, linearTable, linearTable)
            } else {
                CGSetDisplayTransferByTable(display, UInt32(tableSize), rTable, gTable, bTable)
            }
        }
        isApplied = true
    }

    func restore() {
        guard isApplied else { return }
        CGDisplayRestoreColorSyncSettings()
        isApplied = false
    }
}
