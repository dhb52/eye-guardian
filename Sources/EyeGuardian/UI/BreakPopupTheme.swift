import AppKit
import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

enum BreakDusk {
    static let gradient = LinearGradient(
        stops: [
            .init(color: Color(hex: 0x2E1A0D), location: 0),
            .init(color: Color(hex: 0x4E2A11), location: 0.32),
            .init(color: Color(hex: 0x7B4014), location: 0.56),
            .init(color: Color(hex: 0xA8540B), location: 0.78),
            .init(color: Color(hex: 0x8A4612), location: 1),
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let ink = Color(hex: 0xFAF4ED)
    static let accent = Color(hex: 0xF0932B)
}

struct BreakPalette {
    let isLight: Bool
    let foreground: Color
    let muted: Color
    let chipFill: Color
    let chipStroke: Color
    let skipFill: Color
    let skipStroke: Color
    let ringTrack: Color
    let ringStart: Color
    let ringEnd: Color
    let halo: Color
    let dot: Color
    let panelStroke: Color

    var chipInk: Color { foreground.opacity(isLight ? 0.80 : 0.88) }
    var skipInk: Color { foreground.opacity(isLight ? 0.86 : 0.84) }
    var titleInk: Color { foreground.opacity(isLight ? 0.96 : 0.92) }
    var brandInk: Color { foreground.opacity(isLight ? 0.55 : 0.48) }
}

extension PopupBackground {
    var palette: BreakPalette {
        let white = Color(hex: 0xFAF4ED)
        switch self {
        case .system:
            return BreakPalette(
                isLight: false,
                foreground: white,
                muted: white.opacity(0.68),
                chipFill: Color.white.opacity(0.07),
                chipStroke: Color.white.opacity(0.16),
                skipFill: Color.white.opacity(0.05),
                skipStroke: Color.white.opacity(0.22),
                ringTrack: Color.white.opacity(0.16),
                ringStart: Color(hex: 0xFFE0B6),
                ringEnd: Color(hex: 0xFF9E45),
                halo: Color(hex: 0xFFB65E),
                dot: Color(hex: 0xFFC46B),
                panelStroke: Color(hex: 0xFFD6A0).opacity(0.18)
            )
        case .dark:
            return BreakPalette(
                isLight: false,
                foreground: white,
                muted: white.opacity(0.62),
                chipFill: Color.white.opacity(0.05),
                chipStroke: Color.white.opacity(0.10),
                skipFill: Color.white.opacity(0.04),
                skipStroke: Color.white.opacity(0.15),
                ringTrack: Color.white.opacity(0.10),
                ringStart: Color(hex: 0xFFD6A4),
                ringEnd: Color(hex: 0xF5913B),
                halo: Color(hex: 0xFFAE54),
                dot: Color(hex: 0xFFB55E),
                panelStroke: Color.white.opacity(0.10)
            )
        case .purple:
            return BreakPalette(
                isLight: false,
                foreground: white,
                muted: white.opacity(0.62),
                chipFill: Color.white.opacity(0.06),
                chipStroke: Color.white.opacity(0.14),
                skipFill: Color.white.opacity(0.05),
                skipStroke: Color.white.opacity(0.18),
                ringTrack: Color.white.opacity(0.12),
                ringStart: Color(hex: 0xE4D4FF),
                ringEnd: Color(hex: 0xB58CFF),
                halo: Color(hex: 0xB58CFF),
                dot: Color(hex: 0xC9A7FF),
                panelStroke: Color.white.opacity(0.14)
            )
        case .light:
            let ink = Color(hex: 0x2E1B0C)
            return BreakPalette(
                isLight: true,
                foreground: ink,
                muted: ink.opacity(0.62),
                chipFill: Color.white.opacity(0.42),
                chipStroke: ink.opacity(0.10),
                skipFill: Color.white.opacity(0.20),
                skipStroke: ink.opacity(0.26),
                ringTrack: ink.opacity(0.12),
                ringStart: Color(hex: 0x3A2412),
                ringEnd: Color(hex: 0x8A5220),
                halo: Color(hex: 0xF0AE58),
                dot: Color(hex: 0xC9741F),
                panelStroke: ink.opacity(0.12)
            )
        case .customImage:
            return BreakPalette(
                isLight: false,
                foreground: white,
                muted: white.opacity(0.68),
                chipFill: Color.white.opacity(0.10),
                chipStroke: Color.white.opacity(0.22),
                skipFill: Color.white.opacity(0.08),
                skipStroke: Color.white.opacity(0.24),
                ringTrack: Color.white.opacity(0.20),
                ringStart: Color(hex: 0xFFE0B6),
                ringEnd: Color(hex: 0xFF9E45),
                halo: Color(hex: 0xFFB65E),
                dot: Color(hex: 0xFFC46B),
                panelStroke: Color.white.opacity(0.18)
            )
        }
    }
}

struct BreakBackdrop: View {
    let background: PopupBackground
    let image: NSImage?

    var body: some View {
        GeometryReader { geo in
            ZStack {
                switch background {
                case .system:
                    BreakDusk.gradient
                    RadialGradient(colors: [BreakDusk.accent.opacity(0.38), BreakDusk.accent.opacity(0)],
                                   center: UnitPoint(x: 0.5, y: 1.0), startRadius: 0,
                                   endRadius: max(geo.size.width, geo.size.height) * 0.85)
                    vignette(size: geo.size, color: Color(hex: 0x140800).opacity(0.42))
                case .dark:
                    LinearGradient(colors: [Color(hex: 0x221D1A), Color(hex: 0x0B0A09)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    RadialGradient(colors: [BreakDusk.accent.opacity(0.18), BreakDusk.accent.opacity(0)],
                                   center: .center, startRadius: 0,
                                   endRadius: max(geo.size.width, geo.size.height) * 0.55)
                    vignette(size: geo.size, color: Color.black.opacity(0.42))
                case .purple:
                    LinearGradient(colors: [Color(hex: 0x2A1B47), Color(hex: 0x140E25)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    RadialGradient(colors: [Color(hex: 0x9670F0).opacity(0.30), Color(hex: 0x9670F0).opacity(0)],
                                   center: .center, startRadius: 0,
                                   endRadius: max(geo.size.width, geo.size.height) * 0.55)
                    vignette(size: geo.size, color: Color.black.opacity(0.42))
                case .light:
                    LinearGradient(colors: [Color(hex: 0xFCF3E6), Color(hex: 0xF7E2C6), Color(hex: 0xEFC28D),
                                            Color(hex: 0xE09C58), Color(hex: 0xC87833)],
                                   startPoint: .top, endPoint: .bottom)
                    RadialGradient(colors: [Color.white.opacity(0.60), Color.white.opacity(0)],
                                   center: .top, startRadius: 0,
                                   endRadius: max(geo.size.width, geo.size.height) * 0.55)
                    vignette(size: geo.size, color: Color(hex: 0x5C2C08).opacity(0.22))
                case .customImage:
                    if let image {
                        Image(nsImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                        Color.black.opacity(0.45)
                    } else {
                        BreakDusk.gradient
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
    }

    private func vignette(size: CGSize, color: Color) -> some View {
        RadialGradient(stops: [
            .init(color: Color.clear, location: 0.5),
            .init(color: color, location: 1.0),
        ], center: .center, startRadius: 0, endRadius: max(size.width, size.height) * 0.78)
    }
}

struct BreathingHalo: View {
    let color: Color
    let paused: Bool
    var compact = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var outerSize: CGFloat { compact ? 280 : 760 }
    private var innerSize: CGFloat { compact ? 150 : 380 }

    var body: some View {
        Group {
            if reduceMotion || paused {
                halo(scale: 1, opacity: paused ? 0.15 : 0.40)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
                    halo(scale: scale(at: context.date), opacity: brightness(at: context.date))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func halo(scale: CGFloat, opacity: Double) -> some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [color.opacity(0.55), color.opacity(0.17), color.opacity(0)],
                                     center: .center, startRadius: 0, endRadius: outerSize / 2))
                .frame(width: outerSize, height: outerSize)
            Circle()
                .fill(RadialGradient(colors: [color.opacity(0.85), color.opacity(0.30), color.opacity(0)],
                                     center: .center, startRadius: 0, endRadius: innerSize / 2))
                .frame(width: innerSize, height: innerSize)
        }
        .scaleEffect(scale)
        .opacity(opacity)
    }

    private func phase(at date: Date) -> Double {
        let t = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10)
        let linear = t < 4 ? t / 4 : 1 - (t - 4) / 6
        return linear * linear * (3 - 2 * linear)
    }

    private func scale(at date: Date) -> CGFloat { 0.92 + 0.16 * phase(at: date) }

    private func brightness(at date: Date) -> Double { 0.32 + 0.16 * phase(at: date) }
}

struct BreakStatusChip: View {
    let palette: BreakPalette
    var compact = false

    var body: some View {
        HStack(spacing: compact ? 7 : 10) {
            Circle()
                .fill(palette.dot)
                .frame(width: compact ? 5 : 6, height: compact ? 5 : 6)
                .shadow(color: palette.dot.opacity(0.85), radius: compact ? 4 : 6)
            Text(L10n.t("StateResting"))
                .font(.system(size: compact ? 10.5 : 12.5, weight: .medium))
                .kerning(compact ? 2.3 : 3.25)
                .foregroundStyle(palette.chipInk)
        }
        .padding(.horizontal, compact ? 12 : 20)
        .padding(.vertical, compact ? 5 : 9)
        .background(Capsule().fill(palette.chipFill))
        .overlay(Capsule().strokeBorder(palette.chipStroke, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

struct BreakCountdownRing: View {
    @ObservedObject var session: BreakSessionModel
    let palette: BreakPalette
    let size: CGFloat
    let lineWidth: CGFloat
    let fontSize: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .inset(by: lineWidth / 2)
                .stroke(palette.ringTrack, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0, min(1, session.progress)))
                .stroke(LinearGradient(colors: [palette.ringStart, palette.ringEnd],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .padding(lineWidth / 2)
                .rotationEffect(.degrees(-90))
                .shadow(color: palette.ringEnd.opacity(0.45), radius: lineWidth * 3)
                .animation(.linear(duration: 0.25), value: session.progress)
            Text(session.timeText)
                .font(.system(size: fontSize, weight: .light))
                .monospacedDigit()
                .kerning(fontSize > 40 ? 0.4 : 0.15)
                .foregroundStyle(palette.foreground)
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(session.timeText))
    }
}

struct BreakSkipButton: View {
    let palette: BreakPalette
    var compact = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(L10n.t("Skip"))
                .font(.system(size: compact ? 12 : 13.5))
                .kerning(compact ? 2.16 : 2.97)
                .foregroundStyle(palette.skipInk)
                .padding(.horizontal, compact ? 18 : 34)
                .padding(.vertical, compact ? 7 : 11)
                .background(Capsule().fill(palette.skipFill))
                .overlay(Capsule().strokeBorder(palette.skipStroke, lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(L10n.t("Skip")))
    }
}

struct BreakBrandMark: View {
    let color: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "eye")
                .font(.system(size: 11.5, weight: .medium))
            Text(L10n.t("AppName").uppercased())
                .font(.system(size: 11, weight: .semibold))
                .kerning(3.3)
        }
        .foregroundStyle(color)
        .accessibilityHidden(true)
    }
}

private final class BreakAppearState: ObservableObject {
    @Published var appeared = false
}

private struct BreakAppearModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var state = BreakAppearState()

    func body(content: Content) -> some View {
        content
            .opacity(state.appeared ? 1 : 0)
            .onAppear {
                if reduceMotion {
                    state.appeared = true
                } else {
                    withAnimation(.easeOut(duration: 0.25)) { state.appeared = true }
                }
            }
    }
}

extension View {
    func breakAppear() -> some View {
        modifier(BreakAppearModifier())
    }
}
