import AppKit
import SwiftUI

struct FullScreenReminderView: View {
    @ObservedObject var session: BreakSessionModel
    let onSkip: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var palette: BreakPalette { session.background.palette }
    private var challengeActive: Bool { session.stage != .idle }

    var body: some View {
        ZStack {
            BreakBackdrop(background: session.background, image: session.backgroundImage)
            BreathingHalo(color: palette.halo, paused: challengeActive)
            Color(hex: 0x120903)
                .opacity(challengeActive ? 0.52 : 0)
                .animation(reduceMotion ? .linear(duration: 0.18) : .easeOut(duration: 0.2),
                           value: challengeActive)
            lockStage
                .scaleEffect(challengeActive && !reduceMotion ? 0.92 : 1)
                .offset(y: challengeActive && !reduceMotion ? -90 : 0)
                .opacity(challengeActive ? 0.30 : 1)
                .animation(reduceMotion ? .easeOut(duration: 0.18) : .easeOut(duration: 0.22),
                           value: challengeActive)
            if challengeActive {
                SkipChallengeCard(session: session, compact: false,
                                  onCancel: { session.cancelChallenge() },
                                  onFinished: onSkip)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 8)))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
        .ignoresSafeArea()
        .breakAppear()
        .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: challengeActive)
    }

    private var lockStage: some View {
        ZStack {
            VStack {
                BreakStatusChip(palette: palette)
                    .padding(.top, 56)
                Spacer(minLength: 0)
            }
            VStack(spacing: 0) {
                Text(session.title)
                    .font(.system(size: 24, weight: .regular))
                    .kerning(7.7)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .foregroundStyle(palette.titleInk)
                    .padding(.horizontal, 220)
                    .padding(.bottom, 38)
                BreakCountdownRing(session: session, palette: palette,
                                   size: 300, lineWidth: 3, fontSize: 80)
                if let screenTime = session.screenTimeText {
                    Text(screenTime)
                        .font(.system(size: 13))
                        .kerning(2.1)
                        .foregroundStyle(palette.muted)
                        .padding(.top, 38)
                }
            }
            if session.skipAvailable {
                VStack {
                    Spacer(minLength: 0)
                    BreakSkipButton(palette: palette) {
                        if session.requestSkip() { onSkip() }
                    }
                    .padding(.bottom, 64)
                }
            }
            VStack {
                Spacer(minLength: 0)
                HStack {
                    BreakBrandMark(color: palette.brandInk)
                    Spacer(minLength: 0)
                }
                .padding(.leading, 56)
                .padding(.bottom, 54)
            }
        }
    }
}

struct MiniReminderView: View {
    @ObservedObject var session: BreakSessionModel
    let onRequestSkip: () -> Void

    private var palette: BreakPalette { session.background.palette }

    var body: some View {
        ZStack(alignment: .topLeading) {
            BreakBackdrop(background: session.background, image: session.backgroundImage)
            BreathingHalo(color: palette.halo, paused: false, compact: true)
                .offset(x: -54, y: -36)
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center, spacing: 0) {
                    BreakStatusChip(palette: palette, compact: true)
                    Spacer(minLength: 0)
                    Image(systemName: "eye")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(palette.foreground.opacity(0.46))
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                HStack(alignment: .center, spacing: 20) {
                    BreakCountdownRing(session: session, palette: palette,
                                       size: 104, lineWidth: 2.5, fontSize: 27)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(session.title)
                            .font(.system(size: 19, weight: .regular))
                            .kerning(4.5)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .foregroundStyle(palette.titleInk)
                        if let screenTime = session.screenTimeText {
                            Text(screenTime)
                                .font(.system(size: 11.5))
                                .kerning(1.15)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                                .foregroundStyle(palette.muted)
                                .padding(.top, 9)
                        }
                        if session.skipAvailable {
                            BreakSkipButton(palette: palette, compact: true, action: onRequestSkip)
                                .padding(.top, 18)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 22)
                .padding(.top, 20)
                Spacer(minLength: 0)
            }
        }
        .frame(width: 360, height: 230, alignment: .topLeading)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(palette.panelStroke, lineWidth: 1)
        )
        .breakAppear()
    }
}

struct CompactChallengePanel: View {
    @ObservedObject var session: BreakSessionModel
    let onSkip: () -> Void
    let onCancel: () -> Void

    var body: some View {
        SkipChallengeCard(session: session, compact: true,
                          onCancel: onCancel, onFinished: onSkip)
            .frame(width: 508, height: 628, alignment: .center)
            .breakAppear()
    }
}
