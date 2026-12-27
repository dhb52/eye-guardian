import Foundation
import Testing

@testable import EyeGuardianKit

private let signatureWidth = DisplaySignature.width
private let signatureHeight = DisplaySignature.height

private func rgbColor(_ red: UInt8, _ green: UInt8, _ blue: UInt8) -> [UInt8] {
    [red, green, blue]
}

private func uniformRGB(_ color: [UInt8]) -> [UInt8] {
    var result = [UInt8](repeating: 0, count: DisplaySignature.rgbCount)
    for index in 0..<(signatureWidth * signatureHeight) {
        result[index * 3] = color[0]
        result[index * 3 + 1] = color[1]
        result[index * 3 + 2] = color[2]
    }
    return result
}

private func shifted(_ source: [UInt8], by delta: Int) -> [UInt8] {
    source.map { UInt8(clamping: Int($0) + delta) }
}

private func paint(in source: inout [UInt8], x: Int, y: Int, width: Int, height: Int, color: [UInt8]) {
    for row in y..<(y + height) {
        for column in x..<(x + width) {
            let offset = (row * signatureWidth + column) * 3
            source[offset] = color[0]
            source[offset + 1] = color[1]
            source[offset + 2] = color[2]
        }
    }
}

private let defaultFrame = CGRect(x: 0, y: 0, width: 1920, height: 1080)

private func makeSignature(displayID: UInt32 = 1,
                           pixelWidth: Int = 1920,
                           pixelHeight: Int = 1080,
                           frame: CGRect = defaultFrame,
                           rgb: [UInt8]? = nil) -> DisplaySignature {
    DisplaySignature(displayID: displayID,
                     pixelWidth: pixelWidth,
                     pixelHeight: pixelHeight,
                     frame: frame,
                     rgb: rgb ?? uniformRGB(rgbColor(100, 100, 100)))!
}

@Test func testScreenSignatureShape() {
    check("signature is 64x36",
          signatureWidth == 64 && signatureHeight == 36)
    check("signature stores 3 color bytes per pixel",
          DisplaySignature.rgbCount == 64 * 36 * 3)
    check("signature rejects a mismatched byte count",
          DisplaySignature(displayID: 1, pixelWidth: 1920, pixelHeight: 1080,
                           frame: defaultFrame, rgb: [0, 0, 0]) == nil)
}

@Test func testStaticScreenDoesNotTriggerChange() {
    let baseline = makeSignature(displayID: 1)
    let sameFrame = makeSignature(displayID: 1)

    check("identical frames are unchanged",
          !ScreenSignatureComparison.hasChanged(from: [baseline], to: [sameFrame]))
}

@Test func testLocalRegionChangeTriggersChange() {
    let baseline = makeSignature(displayID: 1)
    var pixels = uniformRGB(rgbColor(100, 100, 100))
    paint(in: &pixels, x: 20, y: 10, width: 8, height: 8, color: rgbColor(240, 240, 240))
    let changed = makeSignature(displayID: 1, rgb: pixels)

    check("a small local region change triggers",
          ScreenSignatureComparison.hasChanged(from: [baseline], to: [changed]))
}

@Test func testColorOnlyChangeTriggersChange() {
    let redFrame = makeSignature(displayID: 1, rgb: uniformRGB(rgbColor(200, 0, 0)))
    let greenFrame = makeSignature(displayID: 1, rgb: uniformRGB(rgbColor(0, 100, 0)))

    check("familiar grayscale brightness is close",
          abs((299 * 200) / 1000 - (587 * 100) / 1000) <= 5)
    check("a color-only change triggers even at similar brightness",
          ScreenSignatureComparison.hasChanged(from: [redFrame], to: [greenFrame]))
}

@Test func testDisplayCountChangeTriggersChange() {
    let first = makeSignature(displayID: 1)
    let second = makeSignature(displayID: 2)

    check("adding a display triggers",
          ScreenSignatureComparison.hasChanged(from: [first], to: [first, second]))
    check("removing a display triggers",
          ScreenSignatureComparison.hasChanged(from: [first, second], to: [first]))
}

@Test func testDisplayIdentityChangeTriggersChange() {
    let previous = makeSignature(displayID: 1)
    let current = makeSignature(displayID: 2)

    check("replacing a display with a different identity triggers",
          ScreenSignatureComparison.hasChanged(from: [previous], to: [current]))
}

@Test func testDisplaySizeChangeTriggersChange() {
    let previous = makeSignature(displayID: 1, pixelWidth: 1920, pixelHeight: 1080)
    let widthChanged = makeSignature(displayID: 1, pixelWidth: 2560, pixelHeight: 1080)
    let heightChanged = makeSignature(displayID: 1, pixelWidth: 1920, pixelHeight: 1440)

    check("changing display width triggers",
          ScreenSignatureComparison.hasChanged(from: [previous], to: [widthChanged]))
    check("changing display height triggers",
          ScreenSignatureComparison.hasChanged(from: [previous], to: [heightChanged]))
}

@Test func testDisplayArrangementChangeTriggersChange() {
    let previous = makeSignature(displayID: 1, frame: defaultFrame)
    let moved = makeSignature(displayID: 1, frame: CGRect(x: 1920, y: 0, width: 1920, height: 1080))
    let resized = makeSignature(displayID: 1, frame: CGRect(x: 0, y: 0, width: 2560, height: 1440))

    check("moving a display triggers",
          ScreenSignatureComparison.hasChanged(from: [previous], to: [moved]))
    check("changing a display frame bounds triggers",
          ScreenSignatureComparison.hasChanged(from: [previous], to: [resized]))
    check("unchanged arrangement stays quiet",
          !ScreenSignatureComparison.hasChanged(from: [previous],
                                                to: [makeSignature(displayID: 1)]))
}

@Test func testSecondaryDisplayChangeIsDetectedIndependently() {
    let primary = makeSignature(displayID: 1, pixelWidth: 2560, pixelHeight: 1440)
    let secondary = makeSignature(displayID: 2, pixelWidth: 1920, pixelHeight: 1080)

    var secondaryPixels = uniformRGB(rgbColor(100, 100, 100))
    paint(in: &secondaryPixels, x: 4, y: 4, width: 8, height: 8, color: rgbColor(250, 250, 250))
    let changedSecondary = makeSignature(displayID: 2, pixelWidth: 1920, pixelHeight: 1080,
                                         rgb: secondaryPixels)

    check("unchanged displays stay quiet",
          !ScreenSignatureComparison.hasChanged(from: [primary, secondary],
                                                to: [primary, secondary]))
    check("a change on the secondary display triggers with the primary unchanged",
          ScreenSignatureComparison.hasChanged(from: [primary, secondary],
                                               to: [primary, changedSecondary]))
}

@Test func testSignatureChangeThresholds() {
    let baseline = makeSignature(displayID: 1)

    let subtleGlobal = makeSignature(displayID: 1, rgb: shifted(uniformRGB(rgbColor(100, 100, 100)), by: 4))
    check("global differences below the block threshold do not trigger",
          !ScreenSignatureComparison.hasChanged(from: [baseline], to: [subtleGlobal]))

    var faintBlock = uniformRGB(rgbColor(100, 100, 100))
    paint(in: &faintBlock, x: 0, y: 0, width: 4, height: 4, color: rgbColor(110, 110, 110))
    check("a faint local change below the block threshold does not trigger",
          !ScreenSignatureComparison.hasChanged(from: [baseline],
                                                to: [makeSignature(displayID: 1, rgb: faintBlock)]))

    var strongBlock = uniformRGB(rgbColor(100, 100, 100))
    paint(in: &strongBlock, x: 0, y: 0, width: 4, height: 4, color: rgbColor(130, 130, 130))
    check("a strong local change above the block threshold triggers",
          ScreenSignatureComparison.hasChanged(from: [baseline],
                                               to: [makeSignature(displayID: 1, rgb: strongBlock)]))
}
