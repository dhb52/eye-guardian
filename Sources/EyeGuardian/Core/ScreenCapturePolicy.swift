import Foundation

/// Pure adaptive screen-capture throttling policy driven by mouse and
/// keyboard idle time.
///
/// - No capture happens while input is active (idle below `inputIdleThreshold`),
///   and any baseline from an earlier idle round is discarded.
/// - Once input idle reaches `inputIdleThreshold`, the first capture happens
///   immediately, followed by captures at most once per `captureInterval`.
/// - Input activity (or gating off) starts a fresh round when idle resumes.
struct ScreenCapturePolicy: Equatable {
    static let inputIdleThreshold: TimeInterval = 60
    static let captureInterval: TimeInterval = 30

    enum Action: Equatable {
        /// Nothing to do this tick.
        case wait
        /// Capture now and discard the previous baseline first if needed.
        case capture(resetBaseline: Bool)
        /// Input became active; clear the baseline and stop capturing.
        case resetBaseline
        /// Capture is gated off; stop and release any cached signatures.
        case stop
    }

    private(set) var lastCaptureAt: Date?

    /// Snooze, Dumb Mode, the screen-change switch, and Screen Recording
    /// permission must all allow capture.
    static func isEnabled(settings: AppSettings,
                          snoozed: Bool,
                          hasPermission: Bool) -> Bool {
        settings.effectiveDetectScreenChanges && !snoozed && hasPermission
    }

    init(lastCaptureAt: Date? = nil) {
        self.lastCaptureAt = lastCaptureAt
    }

    mutating func reset() {
        lastCaptureAt = nil
    }

    static func isIdle(now: Date, lastInputAt: Date?) -> Bool {
        guard let lastInputAt else { return true }
        return now.timeIntervalSince(lastInputAt) >= inputIdleThreshold
    }

    mutating func evaluate(now: Date,
                           lastInputAt: Date?,
                           enabled: Bool) -> Action {
        guard enabled else {
            lastCaptureAt = nil
            return .stop
        }

        // Input after the latest capture invalidates the baseline even when no
        // tick observed the input period itself.
        var baselineInvalidated = false
        if let lastInputAt, let lastCaptureAt, lastInputAt >= lastCaptureAt {
            self.lastCaptureAt = nil
            baselineInvalidated = true
        }

        guard Self.isIdle(now: now, lastInputAt: lastInputAt) else {
            if lastCaptureAt != nil || baselineInvalidated {
                lastCaptureAt = nil
                return .resetBaseline
            }
            return .wait
        }

        if let lastCaptureAt {
            if now.timeIntervalSince(lastCaptureAt) >= Self.captureInterval {
                self.lastCaptureAt = now
                return .capture(resetBaseline: false)
            }
            return .wait
        }

        self.lastCaptureAt = now
        return .capture(resetBaseline: true)
    }
}
