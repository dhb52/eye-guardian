import Foundation
import SwiftUI

struct SkipChallengeCard: View {
    @ObservedObject var session: BreakSessionModel
    let compact: Bool
    let onCancel: () -> Void
    let onFinished: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var answerFocused: Bool
    @StateObject private var state = ChallengeCardState()

    private var isSuccess: Bool {
        if case .success = session.stage { return true }
        return false
    }

    private var stageError: Bool {
        if case .challenge(_, _, let error) = session.stage { return error }
        return false
    }

    private var operands: (a: Int, b: Int) {
        switch session.stage {
        case .challenge(let a, let b, _): return (a, b)
        case .success(let a, let b): return (a, b)
        case .idle: return (0, 0)
        }
    }

    private var answerBinding: Binding<String> {
        Binding(
            get: { session.answer },
            set: { session.setAnswer($0) }
        )
    }

    private var cornerRadius: CGFloat { compact ? 26 : 30 }
    private var fieldRadius: CGFloat { compact ? 15 : 18 }
    private var fieldHeight: CGFloat { compact ? 52 : 62 }
    private var keyGap: CGFloat { compact ? 8 : 10 }
    private var keyHeight: CGFloat { compact ? 40 : 46 }
    private var keyRadius: CGFloat { compact ? 11 : 13 }
    private var actionHeight: CGFloat { compact ? 40 : 44 }
    private var actionRadius: CGFloat { compact ? 12 : 14 }

    private var fieldBorder: Color {
        if isSuccess { return Color(hex: 0x6FD08C).opacity(0.85) }
        if stageError { return Color(hex: 0xF56A5A).opacity(0.90) }
        return Color(hex: 0xFFAA54).opacity(0.62)
    }

    private var fieldGlow: Color {
        if isSuccess { return Color(hex: 0x6FD08C).opacity(0.26) }
        if stageError { return Color(hex: 0xF56A5A).opacity(0.26) }
        return Color(hex: 0xFFA040).opacity(answerFocused ? 0.22 : 0.10)
    }

    var body: some View {
        VStack(spacing: 0) {
            icon
            Text(L10n.t("SkipChallengeTitle"))
                .font(.system(size: compact ? 16 : 18, weight: .medium))
                .kerning(compact ? 3.2 : 3.6)
                .foregroundStyle(Color(hex: 0xFAF4ED).opacity(0.94))
                .padding(.top, compact ? 10 : 13)
            Text(L10n.t("SkipChallengeSubtitle"))
                .font(.system(size: compact ? 11 : 12))
                .kerning(compact ? 0.55 : 0.72)
                .foregroundStyle(Color(hex: 0xFAF4ED).opacity(0.46))
                .padding(.top, compact ? 5 : 7)
            Text("\(operands.a) × \(operands.b) = ?")
                .font(.system(size: compact ? 36 : 44, weight: .light))
                .monospacedDigit()
                .foregroundStyle(Color(hex: 0xFAF4ED).opacity(0.95))
                .padding(.top, compact ? 16 : 24)
            answerField
                .padding(.top, compact ? 12 : 16)
            errorHint
                .padding(.top, 6)
            keypad
                .padding(.top, 10)
            actions
                .padding(.top, compact ? 16 : 20)
        }
        .padding(.horizontal, compact ? 30 : 40)
        .padding(.top, compact ? 26 : 34)
        .padding(.bottom, compact ? 24 : 30)
        .frame(width: compact ? 420 : 560)
        .background(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color(hex: 0x382110).opacity(0.95), Color(hex: 0x1E130B).opacity(0.97)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
        )
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(Color(hex: 0xFFD096).opacity(0.16), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.55), radius: compact ? 26 : 44, x: 0, y: compact ? 14 : 28)
        .background(WindowKeyObserver { focusAnswer() })
        .modifier(ShakeEffect(animatableData: state.shake))
        .onAppear {
            focusAnswer()
        }
        .onChange(of: session.stage) { stage in
            handleStageChange(stage)
        }
        .onDisappear {
            state.finishTask?.cancel()
        }
    }

    private var icon: some View {
        ZStack {
            Circle().fill(Color.white.opacity(0.06))
            Circle().strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
            Image(systemName: "lock")
                .font(.system(size: compact ? 13 : 15, weight: .medium))
                .foregroundStyle(Color(hex: 0xFFCD8C).opacity(0.92))
        }
        .frame(width: compact ? 36 : 42, height: compact ? 36 : 42)
        .accessibilityHidden(true)
    }

    private var answerField: some View {
        ZStack {
            RoundedRectangle(cornerRadius: fieldRadius, style: .continuous)
                .fill(Color.white.opacity(0.05))
            TextField("", text: answerBinding)
                .textFieldStyle(.plain)
                .font(.system(size: compact ? 26 : 32, weight: .medium))
                .monospacedDigit()
                .multilineTextAlignment(.center)
                .foregroundStyle(Color(hex: 0xFDF8F2))
                .tint(Color(hex: 0xFFB55E))
                .focused($answerFocused)
                .disabled(isSuccess)
                .onSubmit { submit() }
                .padding(.horizontal, compact ? 30 : 38)
                .accessibilityLabel(Text(L10n.t("AnswerField")))
            if isSuccess {
                HStack {
                    Spacer(minLength: 0)
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: compact ? 16 : 19, weight: .semibold))
                        .foregroundStyle(Color(hex: 0x7CDB98))
                        .padding(.trailing, compact ? 14 : 18)
                }
            }
        }
        .frame(height: fieldHeight)
        .overlay(
            RoundedRectangle(cornerRadius: fieldRadius, style: .continuous)
                .strokeBorder(fieldBorder, lineWidth: 1.5)
        )
        .shadow(color: fieldGlow, radius: 8)
    }

    private var errorHint: some View {
        Text(L10n.t("ChallengeError"))
            .font(.system(size: compact ? 11 : 12))
            .foregroundStyle(Color(hex: 0xFF8A7A))
            .opacity(stageError ? 1 : 0)
            .frame(height: compact ? 14 : 18)
            .accessibilityHidden(!stageError)
    }

    private var keypad: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: keyGap), count: 3),
            spacing: keyGap
        ) {
            ForEach(1...9, id: \.self) { digit in
                keypadButton(action: { session.appendDigit(digit) }) {
                    Text("\(digit)")
                        .font(.system(size: compact ? 16 : 18))
                        .monospacedDigit()
                        .foregroundStyle(Color(hex: 0xFAF4ED).opacity(0.90))
                }
                .accessibilityLabel(Text("\(digit)"))
            }
            keypadButton(action: { session.clearAnswer() }) {
                Text(L10n.t("ClearAnswer"))
                    .font(.system(size: compact ? 11 : 12.5))
                    .kerning(compact ? 0.9 : 1.0)
                    .foregroundStyle(Color(hex: 0xFAF4ED).opacity(0.52))
            }
            keypadButton(action: { session.appendDigit(0) }) {
                Text("0")
                    .font(.system(size: compact ? 16 : 18))
                    .monospacedDigit()
                    .foregroundStyle(Color(hex: 0xFAF4ED).opacity(0.90))
            }
            keypadButton(action: { session.deleteLastDigit() }) {
                Image(systemName: "delete.left")
                    .font(.system(size: compact ? 13 : 15))
                    .foregroundStyle(Color(hex: 0xFAF4ED).opacity(0.90))
            }
            .accessibilityLabel(Text(L10n.t("DeleteLastDigit")))
        }
        .frame(width: compact ? 300 : 336)
        .opacity(isSuccess ? 0.45 : 1)
    }

    private func keypadButton<Label: View>(action: @escaping () -> Void,
                                           @ViewBuilder label: () -> Label) -> some View {
        Button {
            guard !isSuccess else { return }
            action()
            focusAnswer()
        } label: {
            label()
                .frame(maxWidth: .infinity, minHeight: keyHeight)
                .background(
                    RoundedRectangle(cornerRadius: keyRadius, style: .continuous)
                        .fill(Color.white.opacity(0.05))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: keyRadius, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                )
                .contentShape(RoundedRectangle(cornerRadius: keyRadius, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isSuccess)
        .focusable(false)
    }

    private var actions: some View {
        HStack(spacing: compact ? 10 : 12) {
            Button {
                cancel()
            } label: {
                HStack(spacing: compact ? 6 : 7) {
                    Text("esc")
                        .font(.system(size: compact ? 9.5 : 10.5, weight: .regular, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.58))
                        .padding(.horizontal, compact ? 5 : 6)
                        .padding(.vertical, compact ? 1.5 : 2)
                        .background(RoundedRectangle(cornerRadius: compact ? 4 : 5).fill(Color.white.opacity(0.05)))
                        .overlay(
                            RoundedRectangle(cornerRadius: compact ? 4 : 5)
                                .strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
                        )
                    Text(L10n.t("CancelAndRest"))
                        .font(.system(size: compact ? 12 : 13.5))
                        .kerning(compact ? 0.24 : 0.54)
                        .foregroundStyle(Color(hex: 0xFAF4ED).opacity(0.78))
                }
                .frame(maxWidth: .infinity, minHeight: actionHeight)
                .overlay(
                    RoundedRectangle(cornerRadius: actionRadius, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
                )
                .contentShape(RoundedRectangle(cornerRadius: actionRadius, style: .continuous))
            }
            .buttonStyle(.plain)
            .focusable(false)
            .disabled(isSuccess)
            .opacity(isSuccess ? 0.5 : 1)

            Button {
                submit()
            } label: {
                HStack(spacing: 5) {
                    if isSuccess {
                        Image(systemName: "checkmark")
                            .font(.system(size: compact ? 12 : 13.5, weight: .bold))
                    }
                    Text(L10n.t("SubmitAndSkip"))
                        .font(.system(size: compact ? 13 : 14.5, weight: .semibold))
                        .kerning(compact ? 0.39 : 0.58)
                }
                .foregroundStyle(Color(hex: 0x2A1607))
                .frame(maxWidth: .infinity, minHeight: actionHeight)
                .background(
                    RoundedRectangle(cornerRadius: actionRadius, style: .continuous)
                        .fill(
                            isSuccess
                                ? LinearGradient(colors: [Color(hex: 0x8CE0A4), Color(hex: 0x55B874)],
                                                 startPoint: .top, endPoint: .bottom)
                                : LinearGradient(colors: [Color(hex: 0xFFB55F), Color(hex: 0xEE8B2D)],
                                                 startPoint: .top, endPoint: .bottom)
                        )
                )
                .shadow(color: (isSuccess ? Color(hex: 0x55B874) : Color(hex: 0xEE8B2D)).opacity(0.30),
                        radius: 12, x: 0, y: 8)
                .contentShape(RoundedRectangle(cornerRadius: actionRadius, style: .continuous))
            }
            .buttonStyle(.plain)
            .focusable(false)
            .disabled(isSuccess)
        }
    }

    private func focusAnswer() {
        guard !isSuccess else { return }
        answerFocused = true
        DispatchQueue.main.async {
            answerFocused = true
        }
    }

    private func cancel() {
        guard !isSuccess else { return }
        session.cancelChallenge()
        onCancel()
    }

    private func submit() {
        guard !isSuccess else { return }
        if session.submitChallenge() {
            answerFocused = false
        } else {
            focusAnswer()
        }
    }

    private func handleStageChange(_ stage: BreakSessionModel.Stage) {
        switch stage {
        case .challenge(_, _, let error):
            if error && !state.lastError && !reduceMotion {
                withAnimation(.linear(duration: 0.3)) { state.shake += 1 }
            }
            state.lastError = error
        case .success:
            state.lastError = false
            answerFocused = false
            state.finishTask?.cancel()
            state.finishTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 400_000_000)
                guard !Task.isCancelled else { return }
                onFinished()
            }
        case .idle:
            state.lastError = false
        }
    }
}

private final class ChallengeCardState: ObservableObject {
    @Published var shake: CGFloat = 0
    @Published var lastError = false
    var finishTask: Task<Void, Never>?
}

private struct WindowKeyObserver: NSViewRepresentable {
    let onBecomeKey: () -> Void

    func makeNSView(context: Context) -> ObserverView {
        let view = ObserverView()
        view.onBecomeKey = onBecomeKey
        return view
    }

    func updateNSView(_ nsView: ObserverView, context: Context) {
        nsView.onBecomeKey = onBecomeKey
    }

    final class ObserverView: NSView {
        var onBecomeKey: (() -> Void)?
        private var observer: NSObjectProtocol?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let observer {
                NotificationCenter.default.removeObserver(observer)
                self.observer = nil
            }
            guard let window else { return }
            if window.isKeyWindow {
                onBecomeKey?()
            }
            observer = NotificationCenter.default.addObserver(
                forName: NSWindow.didBecomeKeyNotification, object: window, queue: .main
            ) { [weak self] _ in
                Task { @MainActor in
                    self?.onBecomeKey?()
                }
            }
        }

        deinit {
            if let observer {
                NotificationCenter.default.removeObserver(observer)
            }
        }
    }
}

private struct ShakeEffect: GeometryEffect {
    var travel: CGFloat = 6
    var shakes: CGFloat = 3
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        let dx = travel * sin(animatableData * .pi * 2 * shakes)
        return ProjectionTransform(CGAffineTransform(translationX: dx, y: 0))
    }
}
