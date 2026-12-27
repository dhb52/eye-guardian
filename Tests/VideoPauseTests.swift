import Foundation
import Testing

@testable import EyeGuardianKit

private func resolve(
    now: Date,
    videoPauseEnabled: Bool = true,
    usageMode: UsageMode = .smart,
    detectMouse: Bool = true,
    detectKeyboard: Bool = true,
    detectScreenChanges: Bool = false,
    locked: Bool = false,
    asleep: Bool = false,
    inBreak: Bool = false,
    screenCoverage: ScreenCoverage = .none,
    lastMouse: Date? = nil,
    lastKeyboard: Date? = nil,
    lastScreen: Date? = nil,
    lastActivityAt: Date? = nil
) -> UsageDecision {
    UsageResolver.resolve(
        now: now,
        videoPauseEnabled: videoPauseEnabled,
        usageMode: usageMode,
        detectMouse: detectMouse,
        detectKeyboard: detectKeyboard,
        detectScreenChanges: detectScreenChanges,
        locked: locked,
        asleep: asleep,
        inBreak: inBreak,
        screenCoverage: screenCoverage,
        lastMouse: lastMouse,
        lastKeyboard: lastKeyboard,
        lastScreen: lastScreen,
        lastActivityAt: lastActivityAt
    )
}

@Test func testVideoPauseNativeFullscreenIdleTriggersPause() {
    let now = makeDate(2026, 11, 3, 12, 0)
    let idle = resolve(
        now: now,
        screenCoverage: .nativeFullscreen,
        lastMouse: now.addingTimeInterval(-61),
        lastKeyboard: now.addingTimeInterval(-120),
        lastActivityAt: now.addingTimeInterval(-61)
    )
    check("native full-screen app with idle input pauses", idle.videoPaused)
    check("video pause is not counted as using",
          !idle.using && !idle.screenActive)
    check("video pause is not counted as resting", !idle.resting)
    check("video pause suppresses reminders", idle.remindersPaused)

    let recent = resolve(
        now: now,
        screenCoverage: .nativeFullscreen,
        lastMouse: now.addingTimeInterval(-59),
        lastActivityAt: now.addingTimeInterval(-59)
    )
    check("recent input prevents video pause", !recent.videoPaused)
    check("recent input keeps counting as using",
          recent.using && recent.screenActive && !recent.resting && !recent.remindersPaused)
}

@Test func testVideoPauseCoversScreenUsesWidenedScreenChangeWindow() {
    let now = makeDate(2026, 11, 3, 12, 0)
    let recentChange = resolve(
        now: now,
        detectScreenChanges: true,
        screenCoverage: .coversScreen,
        lastMouse: now.addingTimeInterval(-90),
        lastScreen: now.addingTimeInterval(-75),
        lastActivityAt: now.addingTimeInterval(-75)
    )
    check("coversScreen with screen change within 90s pauses", recentChange.videoPaused)
    check("covered-screen pause holds instead of resting",
          !recentChange.using && !recentChange.resting && !recentChange.screenActive)
    check("covered-screen pause suppresses reminders", recentChange.remindersPaused)

    let staleChange = resolve(
        now: now,
        detectScreenChanges: true,
        screenCoverage: .coversScreen,
        lastMouse: now.addingTimeInterval(-120),
        lastScreen: now.addingTimeInterval(-91),
        lastActivityAt: now.addingTimeInterval(-91)
    )
    check("coversScreen with stale screen change does not pause",
          !staleChange.videoPaused && !staleChange.remindersPaused)
    check("stale covered screen falls back to normal resting",
          !staleChange.using && !staleChange.screenActive && staleChange.resting)
}

@Test func testVideoPauseDisabledUsesNormalSmartDetection() {
    let now = makeDate(2026, 11, 3, 12, 0)

    let idle = resolve(
        now: now,
        videoPauseEnabled: false,
        screenCoverage: .nativeFullscreen,
        lastMouse: now.addingTimeInterval(-120),
        lastActivityAt: now.addingTimeInterval(-120)
    )
    check("disabled Video Pause ignores native fullscreen", !idle.videoPaused)
    check("disabled Video Pause rests when smart input is idle",
          !idle.using && !idle.screenActive && idle.resting && !idle.remindersPaused)

    let active = resolve(
        now: now,
        videoPauseEnabled: false,
        screenCoverage: .nativeFullscreen,
        lastKeyboard: now.addingTimeInterval(-5),
        lastActivityAt: now.addingTimeInterval(-5)
    )
    check("disabled Video Pause counts recent smart activity as using",
          active.using && active.screenActive && !active.resting && !active.videoPaused)

    let idleWithoutCoverage = resolve(
        now: now,
        videoPauseEnabled: true,
        lastMouse: now.addingTimeInterval(-120),
        lastActivityAt: now.addingTimeInterval(-120)
    )
    check("enabled Video Pause outside full screen rests normally when idle",
          !idleWithoutCoverage.videoPaused && !idleWithoutCoverage.using
          && idleWithoutCoverage.resting && !idleWithoutCoverage.remindersPaused)
}

@Test func testVideoPauseOverriddenByDumbLockSleepAndBreak() {
    let now = makeDate(2026, 11, 3, 12, 0)
    let idle = now.addingTimeInterval(-120)

    let dumb = resolve(
        now: now,
        usageMode: .dumb,
        screenCoverage: .nativeFullscreen,
        lastMouse: idle,
        lastActivityAt: idle
    )
    check("dumb mode overrides video pause",
          !dumb.videoPaused && dumb.using && dumb.screenActive && !dumb.resting
          && !dumb.remindersPaused)

    for (name, locked, asleep, inBreak) in [
        ("locked", true, false, false),
        ("asleep", false, true, false),
        ("in break", false, false, true),
    ] {
        let decision = resolve(
            now: now,
            locked: locked,
            asleep: asleep,
            inBreak: inBreak,
            screenCoverage: .nativeFullscreen,
            lastMouse: idle,
            lastActivityAt: idle
        )
        check("\(name) overrides video pause",
              !decision.videoPaused && !decision.using && decision.resting
              && !decision.screenActive && !decision.remindersPaused)
    }
}

@Test func testUsageStatePriority() {
    let now = makeDate(2026, 11, 3, 12, 0)
    let future = now.addingTimeInterval(30 * 60)
    let past = now.addingTimeInterval(-60)

    check("snooze wins over video pause, using, and resting",
          UsageStateResolver.resolve(now: now, snoozeUntil: future,
                                     videoPaused: true, using: true, resting: false)
          == .snoozed(until: future))
    check("expired snooze does not win over video pause",
          UsageStateResolver.resolve(now: now, snoozeUntil: past,
                                     videoPaused: true, using: true, resting: false)
          == .videoPaused)
    check("video pause wins over using and resting",
          UsageStateResolver.resolve(now: now, snoozeUntil: nil,
                                     videoPaused: true, using: true, resting: true)
          == .videoPaused)
    check("using wins over resting",
          UsageStateResolver.resolve(now: now, snoozeUntil: nil,
                                     videoPaused: false, using: true, resting: true)
          == .using)
    check("resting is the fallback state",
          UsageStateResolver.resolve(now: now, snoozeUntil: nil,
                                     videoPaused: false, using: false, resting: true)
          == .resting)
}

@Test func testVideoPauseIgnoredWhenAllDetectorsOff() {
    let now = makeDate(2026, 11, 3, 12, 0)
    let decision = resolve(
        now: now,
        videoPauseEnabled: true,
        usageMode: .smart,
        detectMouse: false,
        detectKeyboard: false,
        detectScreenChanges: false,
        screenCoverage: .nativeFullscreen,
        lastMouse: now.addingTimeInterval(-300),
        lastActivityAt: now.addingTimeInterval(-300)
    )
    check("all detectors off ignores native full-screen Video Pause",
          !decision.videoPaused && !decision.remindersPaused)
    check("all detectors off falls back to counted usage",
          decision.using && decision.screenActive && !decision.resting)
}

@Test func testVideoPauseFreezesFatigueAndSuppressesReminders() {
    let now = makeDate(2026, 11, 3, 12, 0)
    let decision = resolve(
        now: now,
        screenCoverage: .nativeFullscreen,
        lastMouse: now.addingTimeInterval(-120),
        lastActivityAt: now.addingTimeInterval(-120)
    )
    check("decision is paused", decision.videoPaused && decision.remindersPaused)

    var engine = FatigueEngine()
    engine.setFatigue(50)
    for _ in 0..<10 {
        engine.tick(deltaSeconds: 60,
                    screenActive: decision.screenActive,
                    resting: decision.resting,
                    paused: decision.videoPaused,
                    workMinutes: 40,
                    restMinutes: 5)
    }
    check("fatigue neither rises nor falls during video pause",
          abs(engine.fatigue - 50) < 0.0001)
}
