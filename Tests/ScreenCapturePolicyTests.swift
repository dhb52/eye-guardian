import Foundation
import Testing

@testable import EyeGuardianKit

private let epoch = Date(timeIntervalSince1970: 1_700_000_000)

private func at(_ seconds: TimeInterval) -> Date {
    epoch.addingTimeInterval(seconds)
}

@Test func testActiveInputNeverCaptures() {
    var policy = ScreenCapturePolicy()
    let inputAt = at(10)

    for elapsed in stride(from: 0.0, to: 60.0, by: 5.0) {
        let action = policy.evaluate(now: at(10 + elapsed), lastInputAt: inputAt, enabled: true)
        check("input active at +\(elapsed)s does not capture", action == .wait)
        check("input active at +\(elapsed)s keeps no baseline", policy.lastCaptureAt == nil)
    }

    check("one tick before 60s idle still waits",
          policy.evaluate(now: at(69.999), lastInputAt: inputAt, enabled: true) == .wait)
    check("exactly 60s idle captures immediately",
          policy.evaluate(now: at(70), lastInputAt: inputAt, enabled: true)
              == .capture(resetBaseline: true))
}

@Test func testFirstCaptureAtThresholdThenThrottledCadence() {
    var policy = ScreenCapturePolicy()
    let inputAt = at(0)

    check("first idle-threshold capture is immediate",
          policy.evaluate(now: at(60), lastInputAt: inputAt, enabled: true)
              == .capture(resetBaseline: true))
    check("no capture one second after baseline",
          policy.evaluate(now: at(61), lastInputAt: inputAt, enabled: true) == .wait)
    check("no fixed 10s capture",
          policy.evaluate(now: at(70), lastInputAt: inputAt, enabled: true) == .wait)
    check("one tick before 30s still waits",
          policy.evaluate(now: at(89.999), lastInputAt: inputAt, enabled: true) == .wait)
    check("exactly 30s after baseline compares again",
          policy.evaluate(now: at(90), lastInputAt: inputAt, enabled: true)
              == .capture(resetBaseline: false))
    check("throttle repeats around every 30s",
          policy.evaluate(now: at(120), lastInputAt: inputAt, enabled: true)
              == .capture(resetBaseline: false))
    check("throttle remains 30s on the next round",
          policy.evaluate(now: at(150), lastInputAt: inputAt, enabled: true)
              == .capture(resetBaseline: false))
}

@Test func testActiveInputResetsBaselineAndStartsFreshIdleRound() {
    var policy = ScreenCapturePolicy()
    let firstInput = at(0)

    _ = policy.evaluate(now: at(60), lastInputAt: firstInput, enabled: true)
    _ = policy.evaluate(now: at(90), lastInputAt: firstInput, enabled: true)

    let secondInput = at(100)
    check("input during an idle round clears the baseline",
          policy.evaluate(now: at(100), lastInputAt: secondInput, enabled: true) == .resetBaseline)
    check("cleared baseline has no last capture", policy.lastCaptureAt == nil)
    check("while input is active again the policy waits",
          policy.evaluate(now: at(101), lastInputAt: secondInput, enabled: true) == .wait)
    check("before the new idle threshold nothing captures",
          policy.evaluate(now: at(159.999), lastInputAt: secondInput, enabled: true) == .wait)
    check("fresh idle period captures immediately at 60s",
          policy.evaluate(now: at(160), lastInputAt: secondInput, enabled: true)
              == .capture(resetBaseline: true))
}

@Test func testInputWithoutIntermediateTickStillStartsFreshBaseline() {
    var policy = ScreenCapturePolicy()
    _ = policy.evaluate(now: at(60), lastInputAt: at(0), enabled: true)

    // Input arrives at t=70, but the next tick is not until the new idle
    // threshold is reached at t=130. The stale baseline must not be compared.
    check("new idle round with unseen input starts a fresh baseline",
          policy.evaluate(now: at(130), lastInputAt: at(70), enabled: true)
              == .capture(resetBaseline: true))
}

@Test func testDisabledPolicyStopsAndClearsBaseline() {
    var policy = ScreenCapturePolicy()
    let inputAt = at(0)
    _ = policy.evaluate(now: at(60), lastInputAt: inputAt, enabled: true)

    check("disabled policy stops capture",
          policy.evaluate(now: at(65), lastInputAt: inputAt, enabled: false) == .stop)
    check("disabled policy clears the baseline", policy.lastCaptureAt == nil)
    check("re-enabled idle policy starts a fresh baseline",
          policy.evaluate(now: at(66), lastInputAt: inputAt, enabled: true)
              == .capture(resetBaseline: true))
}

@Test func testScreenCaptureGatingCoversAllStopConditions() {
    var settings = AppSettings()
    settings.detectScreenChanges = true

    check("smart mode with toggle and permission is enabled",
          ScreenCapturePolicy.isEnabled(settings: settings, snoozed: false, hasPermission: true))
    check("snooze disables screen capture",
          !ScreenCapturePolicy.isEnabled(settings: settings, snoozed: true, hasPermission: true))
    check("missing screen recording permission disables capture",
          !ScreenCapturePolicy.isEnabled(settings: settings, snoozed: false, hasPermission: false))

    settings.detectScreenChanges = false
    check("detection switch off disables capture",
          !ScreenCapturePolicy.isEnabled(settings: settings, snoozed: false, hasPermission: true))

    settings.detectScreenChanges = true
    settings.usageMode = .dumb
    check("dumb mode disables capture",
          !ScreenCapturePolicy.isEnabled(settings: settings, snoozed: false, hasPermission: true))
}

@Test func testNoObservedInputCountsAsIdle() {
    var policy = ScreenCapturePolicy()
    check("no input events means idle and ready for immediate baseline",
          policy.evaluate(now: epoch, lastInputAt: nil, enabled: true)
              == .capture(resetBaseline: true))
    check("subsequent comparison follows the same 30s cadence",
          policy.evaluate(now: at(30), lastInputAt: nil, enabled: true)
              == .capture(resetBaseline: false))
}
