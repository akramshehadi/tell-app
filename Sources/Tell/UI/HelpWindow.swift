import AppKit
import SwiftUI

/// The Help window, made on first use and brought forward afterwards. It is 620 pt wide and only its height can change.
@MainActor
final class HelpWindow {
    static let shared = HelpWindow()
    private var window: NSWindow?

    var isOpen: Bool { window?.isVisible ?? false }

    func show() {
        if let window {
            window.makeKeyAndOrderFront(nil)
            return
        }
        let host = NSHostingController(rootView: HelpView())
        let made = NSWindow(contentViewController: host)
        made.title = "Tell Help"
        made.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        made.isReleasedWhenClosed = false
        made.contentMinSize = NSSize(width: HelpView.width, height: 320)
        made.contentMaxSize = NSSize(width: HelpView.width, height: 4000)
        made.setContentSize(NSSize(width: HelpView.width, height: 720))
        made.center()
        made.makeKeyAndOrderFront(nil)
        window = made
    }

    func close() { window?.close() }
}
