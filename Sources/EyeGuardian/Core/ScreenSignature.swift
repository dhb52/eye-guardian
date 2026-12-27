import CoreGraphics
import Foundation

/// One display's downsampled screen state: a 64×36 RGB signature plus the
/// display identity, frame, and latest pixel size used to detect topology changes.
struct DisplaySignature: Equatable, Sendable {
    static let width = 64
    static let height = 36
    static let bytesPerPixel = 3
    static let rgbCount = width * height * bytesPerPixel

    let displayID: UInt32
    let pixelWidth: Int
    let pixelHeight: Int
    let frame: CGRect
    let rgb: [UInt8]

    init?(displayID: UInt32, pixelWidth: Int, pixelHeight: Int, frame: CGRect, rgb: [UInt8]) {
        guard pixelWidth > 0, pixelHeight > 0, rgb.count == Self.rgbCount else { return nil }
        self.displayID = displayID
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
        self.frame = frame
        self.rgb = rgb
    }
}

/// Pure per-display signature comparison. Display count, identity, frame, or pixel
/// size changes are treated as an immediate screen change; otherwise each
/// display is compared independently on a fixed pixel grid.
enum ScreenSignatureComparison {
    // Fixed internal thresholds; intentionally not exposed as user settings.
    static let blockSide = 4
    static let blockMeanDifferenceThreshold = 12.0
    static let changedBlockFractionThreshold = 0.005

    static func hasChanged(from previous: [DisplaySignature],
                           to current: [DisplaySignature]) -> Bool {
        guard previous.count == current.count else { return true }
        guard previous.map(\.displayID).sorted() == current.map(\.displayID).sorted() else {
            return true
        }

        var previousByID: [UInt32: DisplaySignature] = [:]
        for signature in previous {
            previousByID[signature.displayID] = signature
        }

        for signature in current {
            guard let old = previousByID[signature.displayID] else { return true }
            if old.pixelWidth != signature.pixelWidth || old.pixelHeight != signature.pixelHeight {
                return true
            }
            if old.frame != signature.frame {
                return true
            }
            if contentChanged(old, signature) {
                return true
            }
        }
        return false
    }

    private static func contentChanged(_ previous: DisplaySignature,
                                       _ current: DisplaySignature) -> Bool {
        let blocksAcross = DisplaySignature.width / blockSide
        let blocksDown = DisplaySignature.height / blockSide
        let totalBlocks = blocksAcross * blocksDown
        var changedBlocks = 0

        for blockRow in 0..<blocksDown {
            for blockColumn in 0..<blocksAcross {
                var totalDifference = 0
                for dy in 0..<blockSide {
                    let row = blockRow * blockSide + dy
                    for dx in 0..<blockSide {
                        let column = blockColumn * blockSide + dx
                        let offset = (row * DisplaySignature.width + column) * DisplaySignature.bytesPerPixel
                        totalDifference += abs(Int(previous.rgb[offset]) - Int(current.rgb[offset]))
                        totalDifference += abs(Int(previous.rgb[offset + 1]) - Int(current.rgb[offset + 1]))
                        totalDifference += abs(Int(previous.rgb[offset + 2]) - Int(current.rgb[offset + 2]))
                    }
                }
                let pixelCount = blockSide * blockSide
                let meanDifference = Double(totalDifference) / Double(pixelCount * DisplaySignature.bytesPerPixel)
                if meanDifference > blockMeanDifferenceThreshold {
                    changedBlocks += 1
                }
            }
        }

        let changedFraction = Double(changedBlocks) / Double(totalBlocks)
        return changedFraction > changedBlockFractionThreshold
    }
}
