import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct TellApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model = AppModel()

    var body: some Scene {
        Window("Tell", id: "main") {
            RootView(model: model)
                .frame(minWidth: 860, minHeight: 580)
                .background(WindowFrameKeeper(model: model))
                .task { await SelfTest.runIfRequested(model) }
        }
        .defaultSize(width: 1200, height: 780)
        .windowResizability(.contentMinSize)
    }
}
