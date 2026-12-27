import Foundation

/// One tick's usage decision, derived from settings and raw detector input.
struct UsageDecision: Equatable {
    var using: Bool
    var resting: Bool
    var screenActive: Bool
    var remindersPaused: Bool
}

/// Pure extraction of the per-tick using/resting rules that used to live in
/// `AppModel.tick`, so the mode combinations stay testable.
enum UsageResolver {
    /// A maximized window only counts as watching when the user's hands have
    /// been off the input devices for a while and the screen keeps changing.
    static let inputIdleThreshold: TimeInterval = 60
    static let screenChangeWindow: TimeInterval = 30

    static func resolve(now: Date,
                        videoPauseEnabled: Bool,
                        usageMode: UsageMode,
                        detectMouse: Bool,
                        detectKeyboard: Bool,
                        detectScreenChanges: Bool,
                        locked: Bool,
                        asleep: Bool,
                        inBreak: Bool,
                        screenCoverage: ScreenCoverage,
                        lastMouse: Date?,
                        lastKeyboard: Date?,
                        lastScreen: Date?,
                        lastActivityAt: Date?) -> UsageDecision {
        let anyDetector = detectMouse || detectKeyboard || detectScreenChanges
        // Smart mode with every detector off falls back to dumb-mode semantics:
        // unlocked, awake time counts as usage instead of idling into rest.
        let smart = usageMode == .smart && !videoPauseEnabled && anyDetector

        let active: Bool
        if videoPauseEnabled || usageMode == .dumb || !anyDetector {
            active = true
        } else {
            let activityWindow: TimeInterval = 60
            let mouseActive = detectMouse &&
                (lastMouse.map { now.timeIntervalSince($0) <= activityWindow } ?? false)
            let keyboardActive = detectKeyboard &&
                (lastKeyboard.map { now.timeIntervalSince($0) <= activityWindow } ?? false)
            let screenChangeActive = detectScreenChanges &&
                (lastScreen.map { now.timeIntervalSince($0) <= activityWindow } ?? false)
            active = mouseActive || keyboardActive || screenChangeActive
        }
        // Lock, sleep, and Break Popup always take priority over usage.
        let using = active && !locked && !asleep && !inBreak

        let resting = inBreak || RestDetector.isResting(
            now: now,
            lastActivityAt: lastActivityAt,
            locked: locked,
            asleep: asleep,
            inBreak: false,
            smartMode: smart
        )

        // With Video Pause enabled, full-screen apps freeze the clock once the
        // user stops using input: neither work nor rest, and reminders stay
        // quiet. A maximized player window also needs a changing picture.
        // Locking or sleeping still counts as rest.
        let inputIdle: Bool = {
            let lastInput = [lastMouse, lastKeyboard].compactMap { $0 }.max()
            guard let lastInput else { return true }
            return now.timeIntervalSince(lastInput) >= inputIdleThreshold
        }()
        let videoPlaying: Bool = {
            guard let lastScreen else { return false }
            return now.timeIntervalSince(lastScreen) <= screenChangeWindow
        }()
        let watching = inputIdle
            && (screenCoverage == .nativeFullscreen
                || (screenCoverage == .coversScreen && videoPlaying))
        let holding = videoPauseEnabled && usageMode == .smart && watching
            && !locked && !asleep && !inBreak
        let screenActive = !inBreak && using && !locked && !asleep && !holding
        return UsageDecision(
            using: using,
            resting: resting,
            screenActive: screenActive,
            remindersPaused: holding
        )
    }
}
