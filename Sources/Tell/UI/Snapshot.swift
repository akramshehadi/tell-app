import AppKit
import SwiftUI
import TellCore

/// `-TellSnapshot <directory>`: renders each screen from fixed sample state to a PNG, light and dark, at the
/// design size and at the smallest and a large window, then exits. Nothing is shown and nothing is played.
@MainActor
enum Snapshot {
    struct Shot {
        let name: String
        var size = CGSize(width: 1200, height: 780)
        var dark = false
        var phase: Double?
        var restAt: Double?
        /// The control drawn as if it had the keyboard focus.
        var focus: String?
        let model: () -> AppModel
        var view: (() -> AnyView)?
    }

    static func run(into directory: String) -> Never {
        guard UserDefaults.standard.string(forKey: AppPaths.overrideKey) != nil else {
            FileHandle.standardError.write(Data("-TellSnapshot needs -TellDataDirectory so nothing is written to the real data.\n".utf8))
            exit(2)
        }
        NSApplication.shared.setActivationPolicy(.prohibited)
        let url = URL(fileURLWithPath: directory, isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        _ = AppModel()   // writes the settings, so later models are not on a first launch
        writeCards(into: url)
        var report: [LayoutReport.Entry] = []
        var rules: [String: CGFloat] = [:]
        for shot in shots() {
            guard let (png, marks) = render(shot) else { print("failed", shot.name); continue }
            try? png.write(to: url.appendingPathComponent("\(shot.name).png"))
            report.append(LayoutReport.entry(name: shot.name, size: shot.size, gridded: shot.view == nil, marks: marks))
            if shot.name.hasPrefix("bench-"), let y = LayoutReport.benchRuleY(marks: marks, size: shot.size) { rules[shot.name] = y }
            print("wrote", shot.name)
        }
        LayoutReport.matchRules(
            rules, pairs: [("bench-light", "bench-limit-light"), ("bench-small", "bench-limit-small"), ("bench-large", "bench-limit-large")],
            into: &report)
        let problems = LayoutReport.write(report, to: url.appendingPathComponent("layout-report.json"))
        print("layout problems", problems)
        exit(0)
    }

    // MARK: Rendering

    static func render(_ shot: Shot) -> (png: Data, marks: [Mark])? {
        let model = shot.model()
        let marks = MarkBox()
        let theme = shot.dark ? Theme.dark : Theme.light
        let root: AnyView
        if let view = shot.view {
            root = AnyView(view().frame(width: shot.size.width, height: shot.size.height))
        } else {
            root = AnyView(
                ContentView(model: model)
                    .environment(\.frozenPhase, shot.phase)
                    .environment(\.forcedFocus, shot.focus)
                    .overlay(alignment: .top) { FakeTitleBar(title: title(model), theme: theme, width: shot.size.width) }
                    .frame(width: shot.size.width, height: shot.size.height))
        }
        let host = NSHostingView(
            rootView: root.environment(\.measuring, true).onPreferenceChange(MarksKey.self) { marks.marks = $0 })
        let window = NSWindow(
            contentRect: CGRect(origin: .zero, size: shot.size), styleMask: [.borderless], backing: .buffered,
            defer: false)
        window.appearance = NSAppearance(named: shot.dark ? .darkAqua : .aqua)
        window.contentView = host
        window.setFrame(CGRect(origin: .zero, size: shot.size), display: false)
        host.frame = CGRect(origin: .zero, size: shot.size)
        spin(0.5)
        if let rest = shot.restAt {
            model.stage.rest(at: rest)
            spin(0.1)
        }
        host.layoutSubtreeIfNeeded()
        let scale = 2
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(shot.size.width) * scale, pixelsHigh: Int(shot.size.height) * scale,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0,
            bitsPerPixel: 0)
        else { return nil }
        rep.size = shot.size
        host.cacheDisplay(in: host.bounds, to: rep)
        guard let png = rep.representation(using: .png, properties: [:]) else { return nil }
        return (png, marks.marks)
    }

    private final class MarkBox: @unchecked Sendable { var marks: [Mark] = [] }

    private static func spin(_ seconds: TimeInterval) {
        RunLoop.main.run(until: Date().addingTimeInterval(seconds))
    }

    private static func title(_ model: AppModel) -> String {
        switch model.screen {
        case .bench: return "Tell · Bench"
        case .tell, .limit: return "Tell · Test"
        case .tellResult, .limitResult: return "Tell · Result"
        case .logbook: return "Tell · Logbook"
        }
    }
}

/// The real title bar is not part of the content view, so snapshots draw a stand-in to show the 40 pt it takes.
private struct FakeTitleBar: View {
    let title: String
    let theme: Theme
    let width: CGFloat

    var body: some View {
        ZStack {
            theme.bg
            HStack(spacing: 8) {
                ForEach([0xFF5F57, 0xFEBC2E, 0x28C840], id: \.self) { hex in
                    Circle().fill(Color(nsColor: NSColor(hex: UInt32(hex)))).frame(width: 12, height: 12)
                }
                Spacer()
            }
            .padding(.leading, 16)
            Text(title).font(.system(size: 13, weight: .semibold)).foregroundColor(theme.mute)
        }
        .frame(width: width, height: Page.titleBar)
    }
}
