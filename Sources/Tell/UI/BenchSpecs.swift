import SwiftUI
import TellCore

/// A parse suggestion split into its lead-in and the part worth clicking. `replacement` is set only when the
/// suggested text is itself a spec that parses, so a click can put it straight into the field.
struct Suggestion {
    let lead: String
    let text: String
    let replacement: String?

    init(_ raw: String) {
        let prefix = "Try "
        guard raw.hasPrefix(prefix) else {
            lead = ""
            text = raw
            replacement = nil
            return
        }
        lead = prefix
        text = String(raw.dropFirst(prefix.count))
        let candidates = text.components(separatedBy: " or ")
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: ". ")) }
        replacement = candidates.first { if case .success = SpecParser.parse($0) { return true } else { return false } }
    }
}

enum SpecStatus {
    case ok(String, note: String?)
    case error(String, Suggestion?)

    init(_ result: Result<ParsedSpec, SpecParseError>) {
        switch result {
        case let .success(parsed): self = .ok(parsed.spec.summary, note: parsed.note)
        case let .failure(error): self = .error(error.message, error.suggestion.map(Suggestion.init))
        }
    }
}

/// One spec: the letter, an editable mono field on an underline, and its status line.
struct SpecFieldView: View {
    @Environment(\.theme) private var theme
    @Environment(\.forcedFocus) private var forced

    let letter: String
    let letterX: CGFloat
    let fieldW: CGFloat
    /// How far this block sits above its design position on a short window.
    let lift: CGFloat
    @Binding var text: String
    let status: SpecStatus
    let focused: Bool
    let focus: FocusID
    let onFocusChange: (Bool) -> Void
    let onReturn: () -> Void
    let onPasteLines: (String) -> Bool

    var body: some View {
        // The letter gives way before it can run into the field, which starts one grid pitch to its right.
        let size = min(120, ((fieldW + Grid.gutter) / 5 - 6) / 0.72)
        let fieldX = letterX + (fieldW + Grid.gutter) / 5
        let on = focused || forced == "spec\(letter)"
        let up = -lift
        Surface {
            cap(
                letter, HN.f("Bold", size), size: size, color: theme.ink, x: letterX, base: 186 + up, tracking: -2,
                lsb: bearing(letter, "HelveticaNeue-Bold", size))
            .accessibilityHidden(true)
            label("Spec \(letter)", theme, x: fieldX, base: 107 + up).accessibilityHidden(true)
            SpecTextField(
                text: $text, label: "Spec \(letter)", hint: "An animation to compare, such as a spring or a cubic bezier.",
                onFocusChange: onFocusChange, onReturn: onReturn, onPasteLines: onPasteLines
            )
            .frame(width: fieldW, height: 20)
            .offset(x: fieldX, y: 138 + up - 15)
            rect(fieldX, 148 + up, fieldW, on ? 2 : 1, on ? theme.accent : theme.ink)
            if forced == "spec\(letter)" { rect(fieldX + textWidth(text, nsMono(14, .medium)) + 1, 124 + up, 2, 18, theme.accent) }
            statusLine(fieldX: fieldX, up: up)
        }
    }

    @ViewBuilder private func statusLine(fieldX: CGFloat, up: CGFloat) -> some View {
        switch status {
        case let .ok(summary, note):
            rect(fieldX, 179 + up - (note == nil ? 0 : 18), 7, 7, theme.ink)
            let summarySize = fitMono(summary, size: 12, avail: fieldW - 17)
            cap(summary, mono(summarySize), size: summarySize, color: theme.ink, x: fieldX + 17, base: 186 + up - (note == nil ? 0 : 18))
            if let note {
                let noteSize = fitMono(note, size: 12, avail: fieldW - 17)
                cap(note, mono(noteSize), size: noteSize, color: theme.mute, x: fieldX + 17, base: 186 + up)
            }
        case let .error(message, suggestion):
            frameRect(fieldX, 161 + up, 7, 7, theme.ink, 1)
            let messageSize = fitMono(message, size: 12, avail: fieldW - 17, weight: .semibold)
            cap(message, mono(messageSize, .semibold), size: messageSize, color: theme.ink, x: fieldX + 17, base: 168 + up)
            if let suggestion { suggestionLine(suggestion, fieldX: fieldX, up: up) }
        }
    }

    @ViewBuilder private func suggestionLine(_ suggestion: Suggestion, fieldX: CGFloat, up: CGFloat) -> some View {
        let lead = Text(suggestion.lead).foregroundColor(theme.mute)
        if let replacement = suggestion.replacement {
            let width = textWidth(suggestion.lead + suggestion.text, nsMono(12))
            PlacedButton(
                id: "suggest\(letter)", x: fieldX + 17, y: 170 + up, w: width, h: 20, label: "Use \(replacement)",
                hint: "Replaces spec \(letter) with this suggestion.", mark: .underline, focus: focus,
                action: { text = replacement }
            ) {
                cap(Text("\(lead)\(Text(suggestion.text).foregroundColor(theme.ink).underline())").font(mono(12)), size: 12, x: 0, base: 16)
            }
        } else {
            cap(Text("\(lead)\(Text(suggestion.text).foregroundColor(theme.mute))").font(mono(12)), size: 12, x: fieldX + 17, base: 186 + up)
        }
    }
}
