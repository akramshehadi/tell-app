import SwiftUI
import TellCore

/// The window's content: the header, the notice strip when there is one, and the current screen. Every
/// screen draws in page space, the window below its title bar.
struct ContentView: View {
    @Bindable var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var headerFocus: String?

    static let bannerHeight: CGFloat = 32

    var body: some View {
        let theme = Theme.resolved(dark: colorScheme == .dark, increasedContrast: contrast == .increased)
        GeometryReader { proxy in
            let page = Page(size: proxy.size)
            let shift = model.banner == nil ? 0 : Self.bannerHeight
            let body = Page(size: CGSize(width: proxy.size.width, height: proxy.size.height - shift))
            ZStack(alignment: .topLeading) {
                theme.bg
                screen
                    .environment(\.page, body)
                    .offset(y: Page.titleBar + shift)
                    .id(screenKey)
                    .transition(.opacity)
                Header(model: model, focus: $headerFocus)
                    .environment(\.page, page)
                    .offset(y: Page.titleBar)
                if let banner = model.banner { bannerStrip(banner, page: page, theme: theme) }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
            .environment(\.theme, theme)
            .animation(reduceMotion || model.playing != nil ? nil : .easeOut(duration: 0.16), value: screenKey)
            .animation(.easeOut(duration: 0.16), value: model.banner)
        }
        .ignoresSafeArea()
        .background(WindowChrome(title: windowTitle))
        .onAppear { model.syncStage() }
        .onChange(of: model.draft) { model.scheduleDraftSave() }
    }

    @ViewBuilder private var screen: some View {
        switch model.screen {
        case .bench: BenchView(model: model)
        case .tell, .limit: TestView(model: model)
        case let .tellResult(entry), let .limitResult(entry): ResultView(model: model, entry: entry)
        case .logbook: LogbookView(model: model)
        }
    }

    /// Screens that share a view keep it, so the stage is not torn down between rounds.
    private var screenKey: String {
        switch model.screen {
        case .bench: return "bench"
        case .tell, .limit: return "test"
        case let .tellResult(entry), let .limitResult(entry): return "result-\(entry.id)"
        case .logbook: return "logbook"
        }
    }

    private var windowTitle: String {
        switch model.screen {
        case .bench: return "Tell \u{2014} Bench"
        case .tell, .limit: return "Tell \u{2014} Test"
        case .tellResult, .limitResult: return "Tell \u{2014} Result"
        case .logbook: return "Tell \u{2014} Logbook"
        }
    }

    private func bannerStrip(_ text: String, page: Page, theme: Theme) -> some View {
        let grid = page.grid
        return ZStack(alignment: .topLeading) {
            theme.ink
            cap(text, .system(size: 12, weight: .medium), size: 12, color: theme.bg, x: grid.margin, base: 20)
            if model.canRetrySave {
                bannerButton("Retry", page: page, theme: theme, x: grid.right - 140, action: model.retrySave)
            }
            bannerButton("Dismiss", page: page, theme: theme, x: grid.right - 64, action: { model.banner = nil })
        }
        .frame(width: page.width, height: Self.bannerHeight, alignment: .topLeading)
        .offset(y: Page.titleBar + 58)
        .accessibilityElement(children: .contain)
    }

    private func bannerButton(_ title: String, page: Page, theme: Theme, x: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 12, weight: .semibold)).foregroundColor(theme.bg).underline()
                .frame(width: 64, height: Self.bannerHeight, alignment: .trailing)
        }
        .buttonStyle(FlatButtonStyle())
        .offset(x: x)
    }
}
