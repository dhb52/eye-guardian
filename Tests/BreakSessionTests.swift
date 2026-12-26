import Foundation
import Testing

@testable import EyeGuardianKit

@MainActor
private func makeSession(skipMode: SkipMode) -> BreakSessionModel {
    BreakSessionModel(totalSeconds: 300,
                      style: .fullScreen,
                      skipMode: skipMode,
                      showsSkipButton: true,
                      title: "休息一下",
                      screenTimeText: nil,
                      background: .system,
                      imagePath: nil)
}

@MainActor
@Test func testSkipChallengeSuccess() {
    let session = makeSession(skipMode: .challenge)
    check("skip starts a challenge", session.requestSkip() == false)
    guard case .challenge(let a, let b, let error) = session.stage else {
        check("challenge stage present", false)
        return
    }
    check("challenge starts without error", !error)
    check("operands stay in range", (11...29).contains(a) && (3...9).contains(b))

    session.setAnswer("\(a * b)")
    check("correct answer enters success", session.submitChallenge())
    check("success keeps operands", session.stage == .success(a: a, b: b))
    session.cancelChallenge()
    check("cancel is ignored during success", session.stage == .success(a: a, b: b))
    check("escape is ignored during success",
          session.handleEscape() == false && session.stage == .success(a: a, b: b))
}

@MainActor
@Test func testSkipChallengeInputAndRetry() {
    let session = makeSession(skipMode: .challenge)
    _ = session.requestSkip()
    guard case .challenge(let a, let b, _) = session.stage else {
        check("challenge stage present", false)
        return
    }

    session.setAnswer("1a2b3c4")
    check("answer keeps only digits up to three", session.answer == "123")
    session.clearAnswer()
    check("clear empties the answer", session.answer.isEmpty)

    session.appendDigit(1)
    session.appendDigit(2)
    session.appendDigit(3)
    session.appendDigit(4)
    check("keypad caps the answer at three digits", session.answer == "123")
    session.deleteLastDigit()
    check("delete removes the last digit", session.answer == "12")

    session.setAnswer("\(a * b + 1)")
    check("wrong answer flags an error and clears input",
          session.submitChallenge() == false
            && session.stage == .challenge(a: a, b: b, error: true)
            && session.answer.isEmpty)
    session.appendDigit(9)
    check("typing clears the error",
          session.stage == .challenge(a: a, b: b, error: false) && session.answer == "9")

    check("escape cancels the challenge without skipping",
          session.handleEscape() == false && session.stage == .idle && session.answer.isEmpty)
    check("skip opens a fresh challenge", session.requestSkip() == false && session.stage != .idle)
}

@MainActor
@Test func testSkipModesAndEscape() {
    let button = makeSession(skipMode: .button)
    check("button skip returns true", button.requestSkip())
    check("escape skips in button mode", button.handleEscape())

    let none = makeSession(skipMode: .none)
    check("none mode cannot skip", none.requestSkip() == false && none.handleEscape() == false)
}
