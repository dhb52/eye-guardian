import Foundation
import Testing

@testable import EyeGuardianKit

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    return calendar
}()

private func makeDate(_ year: Int, _ month: Int, _ day: Int,
                      _ hour: Int, _ minute: Int, _ second: Int = 0) -> Date {
    var components = DateComponents()
    components.year = year
    components.month = month
    components.day = day
    components.hour = hour
    components.minute = minute
    components.second = second
    components.timeZone = utc.timeZone
    return utc.date(from: components)!
}

private func isEnded(_ transition: AwayIntervalTransition, elapsed expected: TimeInterval) -> Bool {
    guard case .ended(let elapsed) = transition else { return false }
    return abs(elapsed - expected) < 0.001
}

@Test func testShortAwayFreezesFatigueThenSettlesElapsedRest() {
    let lock = makeDate(2026, 12, 27, 9, 0, 30)
    let unlock = makeDate(2026, 12, 27, 9, 1, 0)
    var tracker = AwayIntervalTracker()
    var engine = FatigueEngine()
    engine.setFatigue(50)

    check("locking starts an away interval",
          tracker.update(now: lock, locked: true, asleep: false) == .began)
    check("away interval reports away", tracker.isAway)

    engine.tick(deltaSeconds: 60, screenActive: true, resting: false,
                workMinutes: 40, restMinutes: 5, away: true)
    check("fatigue does not rise while away", abs(engine.fatigue - 50) < 0.0001)
    engine.tick(deltaSeconds: 60, screenActive: false, resting: true,
                workMinutes: 40, restMinutes: 5, away: true)
    check("fatigue does not recover while away", abs(engine.fatigue - 50) < 0.0001)

    let ended = tracker.update(now: unlock, locked: false, asleep: false)
    check("unlocking ends the away interval", isEnded(ended, elapsed: 30))
    check("away interval clears at end", !tracker.isAway)
    if case .ended(let elapsed) = ended {
        engine.applyAway(elapsedSeconds: elapsed, restMinutes: 5)
    }
    check("short away applies elapsed rest (30s at five-minute rest removes 10)",
          abs(engine.fatigue - 40) < 0.0001)

    let after = tracker.update(now: unlock.addingTimeInterval(1), locked: false, asleep: false)
    check("settled interval does not settle again", after == .none)
    check("fatigue stays unchanged after duplicate sync", abs(engine.fatigue - 40) < 0.0001)
}

@Test func testLongSleepSettlesFullElapsedToZero() {
    let sleep = makeDate(2026, 12, 27, 23, 0)
    let wake = makeDate(2026, 12, 28, 7, 0)
    var tracker = AwayIntervalTracker()
    var engine = FatigueEngine()
    engine.setFatigue(85)

    check("sleeping starts an away interval",
          tracker.update(now: sleep, locked: false, asleep: true) == .began)
    check("away stays active without timer ticks", tracker.isAway)

    let ended = tracker.update(now: wake, locked: false, asleep: false)
    check("waking ends the sleep interval", isEnded(ended, elapsed: 8 * 3600))
    if case .ended(let elapsed) = ended {
        engine.applyAway(elapsedSeconds: elapsed, restMinutes: 60)
    }
    check("overnight sleep recovers the full elapsed time to zero", engine.fatigue == 0)
    check("sleep interval clears at end", !tracker.isAway && tracker.startedAt == nil)
}

@Test func testOverlappingAndSerializedLockSleepSettleOnce() {
    let t0 = makeDate(2026, 12, 27, 10, 0)
    var tracker = AwayIntervalTracker()
    check("lock starts away",
          tracker.update(now: t0, locked: true, asleep: false) == .began)
    check("sleep during lock does not restart",
          tracker.update(now: t0.addingTimeInterval(120), locked: true, asleep: true) == .none)
    check("unlock during sleep keeps away",
          tracker.update(now: t0.addingTimeInterval(240), locked: false, asleep: true) == .none)
    check("relock during sleep keeps merged interval",
          tracker.update(now: t0.addingTimeInterval(300), locked: true, asleep: true) == .none)
    let ended = tracker.update(now: t0.addingTimeInterval(600), locked: false, asleep: false)
    check("both flags clearing settles merged elapsed once",
          isEnded(ended, elapsed: 600) && !tracker.isAway)
    check("subsequent sync does not settle again",
          tracker.update(now: t0.addingTimeInterval(601), locked: false, asleep: false) == .none)

    var reversed = AwayIntervalTracker()
    check("sleep starts away",
          reversed.update(now: t0, locked: false, asleep: true) == .began)
    check("lock during sleep merges",
          reversed.update(now: t0.addingTimeInterval(60), locked: true, asleep: true) == .none)
    check("wake during lock keeps away",
          reversed.update(now: t0.addingTimeInterval(1800), locked: true, asleep: false) == .none)
    let reversedEnded = reversed.update(now: t0.addingTimeInterval(1830), locked: false, asleep: false)
    check("unlock after wake settles merged interval once",
          isEnded(reversedEnded, elapsed: 1830) && !reversed.isAway)

    var repeated = AwayIntervalTracker()
    check("sleep starts repeated away",
          repeated.update(now: t0, locked: false, asleep: true) == .began)
    check("first lock during sleep merges",
          repeated.update(now: t0.addingTimeInterval(10), locked: true, asleep: true) == .none)
    check("unlock during sleep merges",
          repeated.update(now: t0.addingTimeInterval(20), locked: false, asleep: true) == .none)
    check("second lock during sleep merges",
          repeated.update(now: t0.addingTimeInterval(30), locked: true, asleep: true) == .none)
    check("unlock with sleep still on does not settle",
          repeated.update(now: t0.addingTimeInterval(40), locked: false, asleep: true) == .none)
    let final = repeated.update(now: t0.addingTimeInterval(50), locked: false, asleep: false)
    check("final transition settles one merged interval", isEnded(final, elapsed: 50))
}

@Test func testStartupCalibrationAndMissedStateReconciliation() {
    let launch = makeDate(2026, 12, 27, 8, 0)
    var lockedAtLaunch = AwayIntervalTracker()
    check("launch while already locked starts away",
          lockedAtLaunch.update(now: launch, locked: true, asleep: false) == .began)
    let lockedEnd = lockedAtLaunch.update(now: launch.addingTimeInterval(3600),
                                          locked: false, asleep: false)
    check("unlock after locked launch settles from launch",
          isEnded(lockedEnd, elapsed: 3600))

    var unlockedAtLaunch = AwayIntervalTracker()
    check("launch while unlocked stays present",
          unlockedAtLaunch.update(now: launch, locked: false, asleep: false) == .none
          && !unlockedAtLaunch.isAway)

    var missedLock = AwayIntervalTracker()
    check("no away while lock notification is missed",
          missedLock.update(now: launch, locked: false, asleep: false) == .none)
    check("periodic refresh starts away from detection time",
          missedLock.update(now: launch.addingTimeInterval(60), locked: true, asleep: false) == .began)
    let missedLockEnd = missedLock.update(now: launch.addingTimeInterval(360),
                                          locked: false, asleep: false)
    check("later refresh settles elapsed since detection",
          isEnded(missedLockEnd, elapsed: 300))

    var missedUnlock = AwayIntervalTracker()
    check("lock starts away before unlock is missed",
          missedUnlock.update(now: launch, locked: true, asleep: false) == .began)
    let correctedEnd = missedUnlock.update(now: launch.addingTimeInterval(180),
                                           locked: false, asleep: false)
    check("periodic refresh settles when a missed unlock is detected later",
          isEnded(correctedEnd, elapsed: 180))
}

@Test func testAwayEndClearsStateForNextInterval() {
    let t0 = makeDate(2026, 12, 27, 12, 0)
    var tracker = AwayIntervalTracker()
    check("first lock starts away",
          tracker.update(now: t0, locked: true, asleep: false) == .began)
    let first = tracker.update(now: t0.addingTimeInterval(100), locked: false, asleep: false)
    check("first interval settles and clears",
          isEnded(first, elapsed: 100) && !tracker.isAway && tracker.startedAt == nil)
    check("repeated unlocked state has no transition",
          tracker.update(now: t0.addingTimeInterval(150), locked: false, asleep: false) == .none)
    check("next lock starts a fresh interval",
          tracker.update(now: t0.addingTimeInterval(200), locked: true, asleep: false) == .began)
    let second = tracker.update(now: t0.addingTimeInterval(250), locked: false, asleep: false)
    check("second interval measures from its own start", isEnded(second, elapsed: 50))
}
