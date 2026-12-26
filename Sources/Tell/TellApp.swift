import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        NSWindow.allowsAutomaticWindowTabbing = false
    }

    /// SwiftUI leaves an empty Format menu behind when its commands are replaced, and puts it back
    /// whenever it rebuilds the menu bar.
    func applicationDidUpdate(_ notification: Notification) {
        guard let menu = NSApp.mainMenu, let format = menu.item(withTitle: "Format"),
              format.submenu?.items.isEmpty ?? true else { return }
        menu.removeItem(format)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

struct TellApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model = AppModel()

    var body: some Scene {
        Window("Tell", id: "main") {
            ContentView(model: model)
                .frame(minWidth: 860, minHeight: 580)
                .background(WindowFrameKeeper(model: model))
                .task { await SelfTest.runIfRequested(model) }
        }
        .defaultSize(width: 1200, height: 780)
        .windowResizability(.contentMinSize)
        .commands { TellCommands(model: model) }
        Settings { SettingsView(model: model) }
    }
}

/// Starts the app, or with `-TellSnapshot <directory>` renders the screens to PNGs without showing a window.
@main
enum Launcher {
    static func main() {
        if let directory = UserDefaults.standard.string(forKey: "TellSnapshot") {
            MainActor.assumeIsolated { Snapshot.run(into: directory) }
        } else {
            TellApp.main()
        }
    }
}
