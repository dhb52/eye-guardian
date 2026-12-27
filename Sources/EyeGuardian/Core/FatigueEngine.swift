import Foundation

struct FatigueEngine: Equatable {
    private(set) var fatigue: Double = 0

    var percent: Int { Int(fatigue.rounded()) }

    mutating func tick(deltaSeconds: Double,
                       screenActive: Bool,
                       resting: Bool,
                       paused: Bool = false,
                       workMinutes: Int,
                       restMinutes: Int,
                       away: Bool = false) {
        guard deltaSeconds > 0, !away else { return }
        if resting {
            fatigue = max(0, fatigue - deltaSeconds * Self.recoveryPerSecond(restMinutes))
        } else if screenActive && !paused {
            let rate = 100.0 / (Double(clampValue(workMinutes, 5, 180)) * 60.0)
            fatigue = min(100, fatigue + deltaSeconds * rate)
        }
    }

    mutating func applyRest(minutes: Double, restMinutes: Int) {
        guard minutes > 0 else { return }
        fatigue = max(0, fatigue - minutes * Self.recoveryPerMinute(restMinutes))
    }

    mutating func applyAway(elapsedSeconds: TimeInterval, restMinutes: Int) {
        applyRest(minutes: max(0, elapsedSeconds) / 60.0, restMinutes: restMinutes)
    }

    mutating func reset() {
        fatigue = 0
    }

    mutating func setFatigue(_ value: Double) {
        fatigue = clampValue(value, 0, 100)
    }

    private static func recoveryPerMinute(_ restMinutes: Int) -> Double {
        100.0 / Double(clampValue(restMinutes, 1, 60))
    }

    private static func recoveryPerSecond(_ restMinutes: Int) -> Double {
        recoveryPerMinute(restMinutes) / 60.0
    }
}
