import AppKit
import SwiftUI

final class ReminderPanel: NSPanel {
    var onEscape: (() -> Void)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func cancelOperation(_ sender: Any?) {
        onEscape?()
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {
            onEscape?()
            return
        }
        super.keyDown(with: event)
    }
}

@MainActor
final class ReminderWindowController {
    private var panels: [ReminderPanel] = []
    private var challengePanel: ReminderPanel?
    private weak var previousApp: NSRunningApplication?
    private var activeObserver: NSObjectProtocol?
    private var skipHandler: (() -> Void)?

    func show(session: BreakSessionModel, onSkip: @escaping () -> Void) {
        hide(restoreFocus: false)
        skipHandler = onSkip
        previousApp = NSWorkspace.shared.frontmostApplication

        activeObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.bringPanelsForward()
            }
        }

        if session.style == .miniPopup {
            presentMini(session: session)
        } else {
            presentFullScreen(session: session, onSkip: onSkip)
        }
        NSApp.activate(ignoringOtherApps: true)
    }

    func hide(restoreFocus: Bool = true) {
        dismissChallengePanel()
        for panel in panels {
            panel.onEscape = nil
            panel.contentViewController = nil
            panel.orderOut(nil)
            panel.close()
        }
        panels.removeAll()
        skipHandler = nil

        if let activeObserver {
            NotificationCenter.default.removeObserver(activeObserver)
            self.activeObserver = nil
        }

        if restoreFocus,
           let previousApp,
           previousApp.processIdentifier != ProcessInfo.processInfo.processIdentifier {
            previousApp.activate(options: [])
        }
        previousApp = nil
    }

    func activateForInput() {
        guard let panel = challengePanel ?? panels.first else { return }
        panel.styleMask.remove(.nonactivatingPanel)
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func bringPanelsForward() {
        for panel in panels { panel.orderFrontRegardless() }
        challengePanel?.orderFrontRegardless()
        if let panel = challengePanel ?? panels.first, !panel.isKeyWindow {
            panel.makeKey()
        }
    }

    private func presentFullScreen(session: BreakSessionModel, onSkip: @escaping () -> Void) {
        let escape: () -> Void = { [weak self, weak session] in
            guard let session else { return }
            if session.handleEscape() {
                onSkip()
            } else if case .challenge = session.stage {
                self?.activateForInput()
            }
        }
        for (index, screen) in NSScreen.screens.enumerated() {
            let panel = ReminderPanel(contentRect: screen.frame,
                                      styleMask: [.borderless],
                                      backing: .buffered,
                                      defer: false)
            panel.level = .screenSaver
            panel.collectionBehavior = [.canJoinAllSpaces, .stationary,
                                        .fullScreenAuxiliary, .ignoresCycle]
            panel.isOpaque = true
            panel.backgroundColor = .black
            panel.hasShadow = false
            panel.isReleasedWhenClosed = false
            panel.hidesOnDeactivate = false
            panel.onEscape = escape
            panel.contentViewController = NSHostingController(
                rootView: FullScreenReminderView(session: session, onSkip: onSkip)
            )
            panel.setFrame(screen.frame, display: true)
            panel.orderFrontRegardless()
            if index == 0 {
                panel.makeKey()
            }
            panels.append(panel)
        }
    }

    private func presentMini(session: BreakSessionModel) {
        let size = NSSize(width: 360, height: 230)
        let panel = ReminderPanel(contentRect: NSRect(origin: .zero, size: size),
                                  styleMask: [.borderless, .nonactivatingPanel],
                                  backing: .buffered,
                                  defer: false)
        panel.level = .floating
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isMovableByWindowBackground = true
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.isReleasedWhenClosed = false
        panel.onEscape = { [weak self, weak session] in
            guard let session else { return }
            if case .idle = session.stage {
                self?.requestMiniSkip(session: session)
            }
        }
        panel.contentViewController = NSHostingController(
            rootView: MiniReminderView(session: session) { [weak self, weak session] in
                guard let session else { return }
                self?.requestMiniSkip(session: session)
            }
        )
        panel.setContentSize(size)

        if let visible = NSScreen.main?.visibleFrame {
            panel.setFrameOrigin(NSPoint(x: visible.maxX - size.width - 16,
                                         y: visible.maxY - size.height - 16))
        }
        panel.orderFrontRegardless()
        panels.append(panel)
    }

    private func requestMiniSkip(session: BreakSessionModel) {
        if session.requestSkip() {
            skipHandler?()
        } else if case .challenge = session.stage {
            presentCompactChallenge(session: session)
        }
    }

    private func presentCompactChallenge(session: BreakSessionModel) {
        guard challengePanel == nil else { return }
        let size = NSSize(width: 508, height: 628)
        let panel = ReminderPanel(contentRect: NSRect(origin: .zero, size: size),
                                  styleMask: [.borderless],
                                  backing: .buffered,
                                  defer: false)
        panel.level = .screenSaver
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary,
                                    .fullScreenAuxiliary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false

        let cancel: () -> Void = { [weak self, weak session] in
            guard let session else { return }
            session.cancelChallenge()
            self?.dismissChallengePanel()
        }
        panel.onEscape = cancel
        panel.contentViewController = NSHostingController(
            rootView: CompactChallengePanel(
                session: session,
                onSkip: { [weak self] in self?.skipHandler?() },
                onCancel: cancel
            )
        )
        panel.setContentSize(size)

        if let visible = NSScreen.main?.visibleFrame {
            panel.setFrameOrigin(NSPoint(x: visible.midX - size.width / 2,
                                         y: visible.midY - size.height / 2))
        }
        panel.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKey()
        challengePanel = panel
    }

    private func dismissChallengePanel() {
        guard let panel = challengePanel else { return }
        challengePanel = nil
        panel.onEscape = nil
        panel.contentViewController = nil
        panel.orderOut(nil)
        panel.close()
    }
}
