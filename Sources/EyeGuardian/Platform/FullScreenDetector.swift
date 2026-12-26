import AppKit
import CoreGraphics

/// A window or display rect in CG global coordinates (top-left origin),
/// the coordinate space CGWindowList reports bounds in.
struct ScreenRect: Equatable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double

    func contains(_ px: Double, _ py: Double) -> Bool {
        px >= x && px <= x + width && py >= y && py <= y + height
    }

    func matches(_ other: ScreenRect, tolerance: Double = 2) -> Bool {
        abs(x - other.x) < tolerance && abs(y - other.y) < tolerance
            && abs(width - other.width) < tolerance && abs(height - other.height) < tolerance
    }
}

/// How the frontmost app's on-screen windows cover a display.
enum ScreenCoverage: Equatable {
    case none
    /// A window equals a whole display: a native full-screen space (or
    /// borderless kiosk). An explicit signal on its own.
    case nativeFullscreen
    /// The frontmost app's windows jointly cover the display, e.g. a
    /// maximized player or 爱奇艺's control strip + video pair.
    case coversScreen
}

/// Pure coverage rules for full-screen playback.
enum FullScreenMatcher {
    static let coverageThreshold = 0.9

    /// Native full screen: some window exactly matches a whole display rect.
    static func nativeFullscreen(windows: [ScreenRect], displays: [ScreenRect]) -> Bool {
        windows.contains { window in
            displays.contains { $0.matches(window) }
        }
    }

    /// Joint coverage: sampled grid cells of some display that fall inside any
    /// of the app's windows. Overlapping windows are not double counted.
    static func coversScreen(windows: [ScreenRect], displays: [ScreenRect]) -> Bool {
        let columns = 24, rows = 14
        return displays.contains { display in
            var covered = 0
            for column in 0..<columns {
                for row in 0..<rows {
                    let px = display.x + (Double(column) + 0.5) * display.width / Double(columns)
                    let py = display.y + (Double(row) + 0.5) * display.height / Double(rows)
                    if windows.contains(where: { $0.contains(px, py) }) {
                        covered += 1
                    }
                }
            }
            return Double(covered) >= coverageThreshold * Double(columns * rows)
        }
    }

    static func classify(windows: [ScreenRect], displays: [ScreenRect]) -> ScreenCoverage {
        if nativeFullscreen(windows: windows, displays: displays) {
            return .nativeFullscreen
        }
        if coversScreen(windows: windows, displays: displays) {
            return .coversScreen
        }
        return .none
    }

    static func displayRect(from frame: CGRect, primaryHeight: CGFloat) -> ScreenRect {
        ScreenRect(x: Double(frame.minX),
                   y: Double(primaryHeight - frame.maxY),
                   width: Double(frame.width),
                   height: Double(frame.height))
    }
}

/// Classifies how the frontmost app's on-screen windows cover the screen.
/// Window bounds need no extra permission; window titles (which do) are
/// never read.
@MainActor
enum FullScreenDetector {
    /// Windows at these layers belong to app UI; higher layers are system
    /// surfaces (Dock 20, menu bar 24, status items 25).
    private static let candidateMaxLayer = 3

    static func classifyFrontmost() -> ScreenCoverage {
        guard let front = NSWorkspace.shared.frontmostApplication else { return .none }
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return .none
        }
        var windows: [ScreenRect] = []
        for window in list {
            guard let owner = window[kCGWindowOwnerPID as String] as? Int,
                  owner == Int(front.processIdentifier),
                  let layer = window[kCGWindowLayer as String] as? Int,
                  layer >= 0, layer <= candidateMaxLayer,
                  let bounds = window[kCGWindowBounds as String] as? [String: NSNumber],
                  let width = bounds["Width"]?.doubleValue,
                  let height = bounds["Height"]?.doubleValue,
                  let x = bounds["X"]?.doubleValue,
                  let y = bounds["Y"]?.doubleValue else { continue }
            windows.append(ScreenRect(x: x, y: y, width: width, height: height))
        }
        guard !windows.isEmpty else { return .none }

        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        let displays = NSScreen.screens.map {
            FullScreenMatcher.displayRect(from: $0.frame, primaryHeight: primaryHeight)
        }
        return FullScreenMatcher.classify(windows: windows, displays: displays)
    }
}
