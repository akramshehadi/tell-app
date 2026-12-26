import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        NSWindow.allowsAutomaticWindowTabbing = false
    }

    private var menuObservers: [NSObjectProtocol] = []

    /// SwiftUI leaves an empty Format menu behind when its commands are replaced, and puts it back whenever it
    /// rebuilds the menu bar. So the main menu is watched for items being added or changed, and the empty one is
    /// hidden the moment it appears and taken out a turn later.
    func applicationDidFinishLaunching(_ notification: Notification) {
        for name in [NSMenu.didAddItemNotification, NSMenu.didChangeItemNotification] {
            menuObservers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { note in
                MainActor.assumeIsolated {
                    guard let menu = note.object as? NSMenu, menu === NSApp.mainMenu else { return }
                    Self.pruneEmptyMenus()
                }
            })
        }
        Self.pruneEmptyMenus()
    }

    func applicationDidUpdate(_ notification: Notification) { Self.pruneEmptyMenus() }

    @MainActor private static func pruneEmptyMenus() {
        guard let menu = NSApp.mainMenu else { return }
        let empty = menu.items.filter { $0.title == "Format" && ($0.submenu?.items.isEmpty ?? true) }
        guard !empty.isEmpty else { return }
        for item in empty { item.isHidden = true }
        DispatchQueue.main.async {
            for item in empty where item.menu != nil { item.menu?.removeItem(item) }
        }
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
                .task {
                    await SelfTest.runIfRequested(model)
                    await FrameSurvey.runIfRequested(model)
                }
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
