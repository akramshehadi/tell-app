import AppKit
import SwiftUI

/// Keeps the window frame in `settings.json` rather than in UserDefaults. Closing the window quits the
/// app, so saving on close and on terminate covers every exit; a live resize saves as it ends.
struct WindowFrameKeeper: NSViewRepresentable {
    let model: AppModel

    func makeNSView(context: Context) -> NSView { KeeperView(model: model) }
    func updateNSView(_ view: NSView, context: Context) {}

    private final class KeeperView: NSView {
        let model: AppModel

        init(model: AppModel) {
            self.model = model
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("Created in code") }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            model.mainWindow = window
            window.setFrameAutosaveName("")
            if let saved = model.settings.windowFrame { window.setFrame(from: saved) }
            let center = NotificationCenter.default
            for name in [NSWindow.willCloseNotification, NSWindow.didEndLiveResizeNotification] {
                center.addObserver(self, selector: #selector(save), name: name, object: window)
            }
            center.addObserver(self, selector: #selector(save), name: NSApplication.willTerminateNotification, object: nil)
            center.addObserver(self, selector: #selector(closeHelp), name: NSWindow.willCloseNotification, object: window)
        }

        /// Closing the main window quits the app, so a Help window open beside it goes with it.
        @objc private func closeHelp() { HelpWindow.shared.close() }

        @objc private func save() {
            guard let window else { return }
            let descriptor = window.frameDescriptor
            model.updateSettings { $0.windowFrame = descriptor }
        }
    }
}
