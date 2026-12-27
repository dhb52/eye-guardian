import AppKit
import CoreGraphics
import ScreenCaptureKit

/// Captures a low-dimensional RGB signature for every display and compares
/// each display independently. Signatures stay in memory only; full
/// screenshots are never stored on disk.
@MainActor
final class ScreenChangeDetector {
    var onChange: (() -> Void)?

    private var timer: Timer?
    private var lastSignatures: [DisplaySignature]?
    private var busy = false

    static var hasPermission: Bool {
        CGPreflightScreenCaptureAccess()
    }

    deinit {
        timer?.invalidate()
        lastSignatures = nil
    }

    func start(interval: TimeInterval = 10) {
        guard timer == nil else { return }
        guard Self.hasPermission else { return }
        lastSignatures = nil
        let timer = Timer(timeInterval: interval, target: self,
                          selector: #selector(captureTick), userInfo: nil, repeats: true)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        captureTick()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        lastSignatures = nil
        busy = false
    }

    @objc private func captureTick() {
        guard !busy else { return }
        busy = true
        Task { @MainActor in
            defer { self.busy = false }
            guard let signatures = await Self.captureSignatures() else { return }
            if let previous = self.lastSignatures,
               ScreenSignatureComparison.hasChanged(from: previous, to: signatures) {
                self.onChange?()
            }
            self.lastSignatures = signatures
        }
    }

    private static func captureSignatures() async -> [DisplaySignature]? {
        if #available(macOS 14.0, *) {
            return await screenKitSignatures()
        }
        return legacySignatures()
    }

    @available(macOS 14.0, *)
    private static func screenKitSignatures() async -> [DisplaySignature]? {
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false,
                                                                               onScreenWindowsOnly: true)
            guard !content.displays.isEmpty else { return nil }
            var signatures: [DisplaySignature] = []
            signatures.reserveCapacity(content.displays.count)
            for display in content.displays {
                let filter = SCContentFilter(display: display, excludingWindows: [])
                let configuration = SCStreamConfiguration()
                configuration.width = DisplaySignature.width
                configuration.height = DisplaySignature.height
                configuration.scalesToFit = true
                configuration.showsCursor = false
                let image = try await SCScreenshotManager.captureImage(contentFilter: filter,
                                                                       configuration: configuration)
                guard let rgb = rgbPixels(from: image),
                      let signature = DisplaySignature(displayID: display.displayID,
                                                       pixelWidth: CGDisplayPixelsWide(display.displayID),
                                                       pixelHeight: CGDisplayPixelsHigh(display.displayID),
                                                       rgb: rgb) else {
                    return nil
                }
                signatures.append(signature)
            }
            return signatures
        } catch {
            return nil
        }
    }

    private static func legacySignatures() -> [DisplaySignature]? {
        var count: UInt32 = 0
        guard CGGetActiveDisplayList(0, nil, &count) == .success, count > 0 else { return nil }
        var displayIDs = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetActiveDisplayList(count, &displayIDs, &count) == .success else { return nil }
        guard count > 0 else { return nil }

        var signatures: [DisplaySignature] = []
        signatures.reserveCapacity(Int(count))
        for displayID in displayIDs.prefix(Int(count)) {
            guard let image = CGDisplayCreateImage(displayID),
                  let rgb = rgbPixels(from: image),
                  let signature = DisplaySignature(displayID: displayID,
                                                   pixelWidth: CGDisplayPixelsWide(displayID),
                                                   pixelHeight: CGDisplayPixelsHigh(displayID),
                                                   rgb: rgb) else {
                return nil
            }
            signatures.append(signature)
        }
        return signatures
    }

    private static func rgbPixels(from image: CGImage) -> [UInt8]? {
        let width = DisplaySignature.width
        let height = DisplaySignature.height
        let bytesPerRow = width * 4
        var pixels = [UInt8](repeating: 0, count: bytesPerRow * height)

        let drew: Bool = pixels.withUnsafeMutableBytes { (buffer: UnsafeMutableRawBufferPointer) -> Bool in
            guard let context = CGContext(data: buffer.baseAddress,
                                          width: width,
                                          height: height,
                                          bitsPerComponent: 8,
                                          bytesPerRow: bytesPerRow,
                                          space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
                return false
            }
            context.interpolationQuality = .low
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drew else { return nil }

        let pixelCount = width * height
        var result = [UInt8](repeating: 0, count: pixelCount * DisplaySignature.bytesPerPixel)
        for index in 0..<pixelCount {
            let source = index * 4
            let target = index * DisplaySignature.bytesPerPixel
            result[target] = pixels[source]
            result[target + 1] = pixels[source + 1]
            result[target + 2] = pixels[source + 2]
        }
        return result
    }
}
