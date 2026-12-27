import SwiftUI

/// Where one placed element ended up, in window points, so a snapshot can check the layout against its window.
struct Mark: Equatable {
    var rect: CGRect
    /// The words of a piece of text, nil for a shape.
    var text: String?
    /// The display line of a screen: its verdict, headline or title.
    var display = false
}

struct MarksKey: PreferenceKey {
    static var defaultValue: [Mark] = []
    static func reduce(value: inout [Mark], nextValue: () -> [Mark]) { value += nextValue() }
}

private struct MeasuringKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    /// Only a snapshot measures; the running app pays nothing for it.
    var measuring: Bool {
        get { self[MeasuringKey.self] }
        set { self[MeasuringKey.self] = newValue }
    }
}

private struct Marked: ViewModifier {
    static let capSpace = "cap"

    @Environment(\.measuring) private var measuring
    let text: String?
    /// Text placed by `cap` is a cap-height tall box inside a taller line box; the mark is the first, found
    /// through the coordinate space `cap` names around it.
    let capHeight: CGFloat?
    /// `cap` shifts its box left by the first glyph's side bearing so the ink, not the box, sits on the grid line.
    var bearing: CGFloat = 0
    var display = false

    func body(content: Content) -> some View {
        if measuring {
            content.background(
                GeometryReader { proxy in
                    Color.clear.preference(key: MarksKey.self, value: [Mark(rect: rect(proxy), text: text, display: display)])
                })
        } else {
            content
        }
    }

    private func rect(_ proxy: GeometryProxy) -> CGRect {
        let global = proxy.frame(in: .global)
        guard let capHeight else { return global }
        let inside = proxy.frame(in: .named(Self.capSpace))
        return CGRect(x: global.minX + bearing, y: global.minY - inside.minY, width: max(0, global.width - bearing), height: capHeight)
    }
}

private struct CapSpace: ViewModifier {
    @Environment(\.measuring) private var measuring

    func body(content: Content) -> some View {
        if measuring { content.coordinateSpace(name: Marked.capSpace) } else { content }
    }
}

extension View {
    func marked(_ text: String? = nil) -> some View { modifier(Marked(text: text, capHeight: nil)) }
    /// The text of `cap`: its mark is `capHeight` tall, from the top of its capitals.
    func markedText(_ words: String, capHeight: CGFloat, bearing: CGFloat = 0, display: Bool = false) -> some View {
        modifier(Marked(text: words, capHeight: capHeight, bearing: bearing, display: display))
    }
    func capSpace() -> some View { modifier(CapSpace()) }
}
