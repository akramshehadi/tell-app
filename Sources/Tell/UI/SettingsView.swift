import AppKit
import SwiftUI

/// The standing choices, in the Settings window (Command-comma): ruled rows in the Exam style, each applied
/// and saved the moment it changes.
struct SettingsView: View {
    static let width: CGFloat = 480
    /// Every band is 28 pt from its rule to its title's baseline and 28 pt from its last baseline to the next rule.
    /// A band with a note is taller by the note, and the last band ends in its action's own ruled cell.
    private static let bandHeights: [CGFloat] = [108, 108, 141, 140]
    private static let top: CGFloat = 26
    private static let bottomMargin: CGFloat = 24
    static let height: CGFloat = top + bandHeights.reduce(0, +) + bottomMargin

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @FocusState private var focus: String?

    let model: AppModel

    private let margin: CGFloat = 32

    var body: some View {
        let theme = Theme.resolved(dark: colorScheme == .dark, increasedContrast: contrast == .increased)
        Surface {
            theme.bg
            rect(margin, 24, Self.width - 2 * margin, 2, theme.ink)
            choiceRow(
                0, theme: theme, title: "Rounds per test", options: [("12", 12), ("24", 24)], selected: model.settings.rounds,
                hint: "How many rounds a blind test has.") { value in model.updateSettings { $0.rounds = value } }
            choiceRow(
                1, theme: theme, title: "Sounds", options: [("On", true), ("Off", false)], selected: model.settings.soundsOn,
                hint: "Plays the small sounds of the test.") { value in model.updateSettings { $0.soundsOn = value } }
            choiceRow(
                2, theme: theme, title: "Discard plays with a late frame", options: [("On", true), ("Off", false)],
                selected: model.settings.discardLatePlays, hint: "Throws away a play in which the display dropped a frame.",
                note: "A late frame changes the motion you saw. A discarded play is shown again."
            ) { value in model.updateSettings { $0.discardLatePlays = value } }
            dataRow(theme: theme)
        }
        .environment(\.theme, theme)
        .frame(width: Self.width, height: Self.height, alignment: .topLeading)
        .background(theme.bg)
    }

    private func top(_ index: Int) -> CGFloat { Self.top + Self.bandHeights[..<index].reduce(0, +) }

    private func choiceRow<Value: Equatable>(
        _ index: Int, theme: Theme, title: String, options: [(String, Value)], selected: Value, hint: String, note: String? = nil,
        choose: @escaping (Value) -> Void
    ) -> some View {
        let y = top(index)
        let ids = options.indices.map { "\(title)-\($0)" }
        return Surface {
            label(title, theme, x: margin, base: y + 28, size: 9.5, color: theme.ink, bold: true)
            ForEach(options.indices, id: \.self) { position in
                ChoiceTab(
                    id: ids[position], title: options[position].0, sub: "", selected: options[position].1 == selected,
                    x: margin + CGFloat(position) * 104, y: y + 40, w: 88, focus: $focus, hint: hint,
                    choose: { choose(options[position].1) },
                    step: { delta in
                        let next = position + delta
                        guard options.indices.contains(next) else { return nil }
                        choose(options[next].1)
                        return ids[next]
                    })
            }
            if let note {
                cap(note, HN.f("Regular", 12), size: 12, color: theme.mute, x: margin, base: y + 113, width: Self.width - 2 * margin)
            }
            rect(margin, y + Self.bandHeights[index], Self.width - 2 * margin, 1, theme.hair)
        }
    }

    private func dataRow(theme: Theme) -> some View {
        let y = top(3)
        let path = AppPaths.dataDirectory.path
        let avail = Self.width - 2 * margin
        let line = Self.elided(path, size: 11, avail: avail)
        return Surface {
            label("Data", theme, x: margin, base: y + 28, size: 9.5, color: theme.ink, bold: true)
            cap(line.text, mono(line.size), size: line.size, color: theme.ink, x: margin, base: y + 56)
                .accessibilityLabel("Data folder, \(path)")
            cap("Nothing leaves this Mac.", HN.f("Regular", 12), size: 12, color: theme.mute, x: margin, base: y + 80)
            // An action cell as on the result screens: ink hairlines above and below, its label at the left.
            let cell: CGFloat = 44
            rect(margin, y + 96, Self.width - 2 * margin, 1, theme.ink)
            rect(margin, y + 96 + cell, Self.width - 2 * margin, 1, theme.ink)
            PlacedButton(
                id: "finder", x: margin - 12, y: y + 97, w: Self.width - 2 * margin + 24, h: cell - 1, label: "Show in Finder",
                hint: "Opens the folder that holds your Logbook and settings.", mark: .underline, focus: $focus,
                action: showInFinder
            ) {
                cap("Show in Finder", HN.f("Medium", 15), size: 15, color: theme.ink, x: 12, base: (cell - 1) / 2 + 5.5)
            }
        }
    }

    /// The path whole when it fits, else its first two folders and as many of its last ones as fit, with the folders
    /// in between replaced by an ellipsis, so no folder name is ever cut. A name too long even alone falls back to fitLine.
    private static func elided(_ path: String, size: CGFloat, avail: CGFloat) -> (text: String, size: CGFloat) {
        let font = nsMono(size)
        guard textWidth(path, font) > avail else { return (path, size) }
        let parts = path.split(separator: "/", omittingEmptySubsequences: true).map(String.init)
        guard parts.count > 3 else { return fitLine(path, size: size, avail: avail, floor: 10) }
        let head = "/" + parts[..<2].joined(separator: "/")
        var tail = [String]()
        for part in parts[2...].reversed() {
            let candidate = head + "/\u{2026}/" + ([part] + tail).joined(separator: "/")
            if textWidth(candidate, font) > avail { break }
            tail.insert(part, at: 0)
        }
        guard !tail.isEmpty else { return fitLine(path, size: size, avail: avail, floor: 10) }
        return (head + "/\u{2026}/" + tail.joined(separator: "/"), size)
    }

    private func showInFinder() {
        let url = AppPaths.dataDirectory
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }
}
