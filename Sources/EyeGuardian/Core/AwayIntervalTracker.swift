import Foundation

enum AwayIntervalTransition: Equatable {
    case none
    case began
    case ended(elapsedSeconds: TimeInterval)
}

/// Tracks one continuous interval in which the system is locked or asleep.
/// Overlapping and back-to-back lock/sleep states merge into that interval and
/// report a single settlement when both states are false.
struct AwayIntervalTracker: Equatable {
    private(set) var startedAt: Date?

    var isAway: Bool { startedAt != nil }

    mutating func update(now: Date, locked: Bool, asleep: Bool) -> AwayIntervalTransition {
        if locked || asleep {
            guard startedAt == nil else { return .none }
            startedAt = now
            return .began
        }
        guard let start = startedAt else { return .none }
        startedAt = nil
        return .ended(elapsedSeconds: max(0, now.timeIntervalSince(start)))
    }
}
