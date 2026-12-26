import AppKit
import SwiftUI

/// Gives the window the paper ground and a title bar with no chrome of its own: the content runs up under
/// the traffic lights and the header draws the title.
struct WindowChrome: NSViewRepresentable {
    let title: String

    func makeNSView(context: Context) -> NSView { NSView() }

    func updateNSView(_ view: NSView, context: Context) {
        DispatchQueue.main.async {
            guard let window = view.window else { return }
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.styleMask.insert(.fullSizeContentView)
            window.backgroundColor = Theme.windowBackground
            window.title = title
        }
    }
}
