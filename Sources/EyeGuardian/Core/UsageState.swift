import Foundation

/// What the app should present as the user's current state.
/// Priority: Snooze > Video Pause > Using > Resting.
enum UsagePresentationState: Equatable {
    case snoozed(until: Date)
    case videoPaused
    case using
    case resting

    var textKey: String {
        switch self {
        case .snoozed: return "PausedUntil"
        case .videoPaused: return "StateVideoPaused"
        case .using: return "StateUsing"
        case .resting: return "StateResting"
        }
    }
}

enum UsageStateResolver {
    static func resolve(now: Date,
                        snoozeUntil: Date?,
                        videoPaused: Bool,
                        using: Bool,
                        resting: Bool) -> UsagePresentationState {
        if let until = snoozeUntil, until > now { return .snoozed(until: until) }
        if videoPaused { return .videoPaused }
        if using { return .using }
        return .resting
    }
}
