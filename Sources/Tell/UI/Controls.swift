import AppKit
import Observation
import SwiftUI

/// Whether a focus mark may show. It stays off at launch and after any mouse click, and Tab or an arrow key inside
/// a segmented choice turns it on, so the mark answers "where will Return act" for keyboard users and never reads
/// as a state of the screen.
@MainActor @Observable
final class FocusVisibility {
    static let shared = FocusVisibility()
    private(set) var keyboard = false
    @ObservationIgnored private var monitor: Any?

    func show() { if !keyboard { keyboard = true } }

    func install() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown]) { [weak self] event in
            MainActor.assumeIsolated {
                if event.type == .keyDown {
                    if event.keyCode == 48 { self?.show() }
                } else if self?.keyboard == true {
                    self?.keyboard = false
                }
            }
            return event
        }
    }
}

/// Pressed feedback only. Focus is drawn by `PlacedButton`, never by the system ring.
struct FlatButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.65 : 1)
    }
}

/// How a focused control is marked: a 2 pt ink frame standing 4 pt off the control, or a 2 pt ink bar under it.
enum FocusMark { case outline, underline }

/// The key under focus on the current screen. Controls compare their own id with it.
typealias FocusID = FocusState<String?>.Binding

/// A real `Button` placed by page coordinates. `content` draws in the button's own space (origin top left).
struct PlacedButton<Content: View>: View {
    @Environment(\.theme) private var theme
    @Environment(\.forcedFocus) private var forced

    let id: String
    let x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat
    var enabled = true
    let label: String
    var hint: String?
    var value: String?
    var mark: FocusMark = .outline
    var shortcut: KeyboardShortcut?
    var focusable = true
    let focus: FocusID
    let action: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        let focused = (focus.wrappedValue == id && FocusVisibility.shared.keyboard) || forced == id
        Button(action: action) {
            ZStack(alignment: .topLeading) {
                content()
                if focused { focusMark }
            }
            .frame(width: w, height: h, alignment: .topLeading)
            .contentShape(Rectangle())
        }
        .buttonStyle(FlatButtonStyle())
        .keyboardShortcut(shortcut)
        .disabled(!enabled)
        .focusable(enabled && focusable)
        .focusEffectDisabled()
        .focused(focus, equals: id)
        .onKeyPress(keys: [.space, .return]) { _ in
            guard enabled else { return .ignored }
            action()
            return .handled
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(value ?? "")
        .accessibilityHint(hint ?? "")
        .accessibilityAddTraits(.isButton)
        // Replacing the element above drops the Button's own press action, so VoiceOver needs it restored.
        .accessibilityAction { if enabled { action() } }
        .offset(x: x, y: y)
    }

    @ViewBuilder private var focusMark: some View {
        switch mark {
        case .outline:
            Rectangle().strokeBorder(theme.ink, lineWidth: 2)
                .frame(width: w + 8, height: h + 8).offset(x: -4, y: -4).accessibilityHidden(true)
        case .underline:
            Rectangle().fill(theme.ink).frame(width: w, height: 2).offset(y: h + 4).accessibilityHidden(true)
        }
    }
}

/// One option of a segmented choice. The group is a single tab stop: only the selected option takes focus,
/// and the arrow keys move selection and focus together.
struct ChoiceTab: View {
    /// A caption that does not fit one line even at 9.5 pt breaks at a space into two. One that still does not fit
    /// stays a single, smaller line.
    static func wrap(_ text: String, avail: CGFloat) -> [String] {
        let font = nsMono(11)
        guard textWidth(text, nsMono(9.5)) > avail else { return [text] }
        var first = "", rest = text.split(separator: " ").map(String.init)
        while let word = rest.first {
            let next = first.isEmpty ? word : first + " " + word
            if textWidth(next, font) > avail { break }
            first = next
            rest.removeFirst()
        }
        let second = rest.joined(separator: " ")
        guard !first.isEmpty, textWidth(second, font) <= avail else { return [text] }
        return [first, second]
    }

    @Environment(\.theme) private var theme

    let id: String
    let title: String
    let sub: String
    let selected: Bool
    let x: CGFloat, y: CGFloat, w: CGFloat
    var enabled = true
    let focus: FocusID
    let hint: String
    let choose: () -> Void
    /// Moves selection by one option and returns the id to focus, or nil at the end of the group.
    let step: (Int) -> String?

    var body: some View {
        let lines = Self.wrap(sub, avail: w)
        PlacedButton(
            id: id, x: x, y: y, w: w, h: lines.count > 1 ? 78 : 64, enabled: enabled, label: title, hint: hint,
            value: selected ? "Selected" : "Not selected", mark: .underline, focusable: selected, focus: focus,
            action: choose
        ) {
            rect(0, 0, w, selected ? 4 : 1, selected ? theme.ink : theme.hair)
            cap(
                title, HN.f("Bold", 32), size: 32, color: selected ? theme.ink : theme.mute, x: 0, base: 40,
                tracking: -0.7, lsb: bearing(title, "HelveticaNeue-Bold", 32))
            ForEach(lines.indices, id: \.self) { index in
                let size = lines.count > 1 ? 11 : fitMono(lines[index], size: 11, avail: w)
                cap(lines[index], mono(size), size: size, color: theme.mute, x: 0, base: 60 + CGFloat(index) * 13)
            }
        }
        .onKeyPress(keys: [.leftArrow, .upArrow, .rightArrow, .downArrow]) { press in
            let delta = (press.key == .leftArrow || press.key == .upArrow) ? -1 : 1
            guard let next = step(delta) else { return .handled }
            FocusVisibility.shared.show()
            Task { @MainActor in focus.wrappedValue = next }
            return .handled
        }
    }
}
