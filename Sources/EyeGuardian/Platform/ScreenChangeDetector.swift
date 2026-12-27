import AppKit
import CoreGraphics
import ScreenCaptureKit

/// Captures a low-dimensional RGB signature for every display and compares
/// each display independently. Timing and input-activity gating live in
/// `ScreenCapturePolicy`; this type only captures on request and keeps the
/// in-memory baseline. Full screenshots are never stored on disk.
@MainActor
final class ScreenChangeDetector {
    var onChange: (() -> Void)?

    private var lastSignatures: [DisplaySignature]?
    private var captureTask: Task<Void, Never>?
    private var generation = 0

    static var hasPermission: Bool {
        CGPreflightScreenCaptureAccess()
    }

    deinit {
        captureTask?.cancel()
        lastSignatures = nil
    }

    /// Capture every display now, compare when a baseline exists, and update
    /// the baseline. Ignored while a previous capture is still running.
    func requestCapture() {
        guard captureTask == nil else { return }
        let token = generation
        captureTask = Task { @MainActor [weak self] in
            guard let self else { return }
            let signatures = await Self.captureSignatures()
            guard self.generation == token else { return }
            self.captureTask = nil
            guard let signatures else { return }
            if let previous = self.lastSignatures,
               ScreenSignatureComparison.hasChanged(from: previous, to: signatures) {
                self.onChange?()
            }
            self.lastSignatures = signatures
        }
    }

    /// Clear the screen signature baseline without changing gating.
    func resetBaseline() {
        generation &+= 1
        captureTask?.cancel()
        captureTask = nil
        lastSignatures = nil
    }

    /// Stop capturing and release all cached signatures.
    func stop() {
        generation &+= 1
        captureTask?.cancel()
        captureTask = nil
        lastSignatures = nil
    }

    private static func makeSignature(displayID: CGDirectDisplayID,
                                      frame: CGRect,
                                      image: CGImage) -> DisplaySignature? {
        guard let rgb = rgbPixels(from: image) else { return nil }
        return DisplaySignature(displayID: displayID,
                                pixelWidth: CGDisplayPixelsWide(displayID),
                                pixelHeight: CGDisplayPixelsHigh(displayID),
                                frame: frame,
                                rgb: rgb)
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
                guard let signature = makeSignature(displayID: display.displayID,
                                                    frame: display.frame,
                                                    image: image) else {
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
                  let signature = makeSignature(displayID: displayID,
                                                frame: CGDisplayBounds(displayID),
                                                image: image) else {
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
