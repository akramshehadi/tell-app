import SwiftUI
import TellCore

/// A parse suggestion split into lines, one candidate per line: `Try ...` then `or ...`. `replacement` is set
/// only when a line's text is itself a spec that parses, so a click can put it straight into the field.
struct Suggestion {
    struct Line {
        let lead: String
        let text: String
        let replacement: String?
    }

    let lines: [Line]

    init(_ raw: String) {
        let prefix = "Try "
        guard raw.hasPrefix(prefix) else {
            lines = [Line(lead: "", text: raw, replacement: nil)]
            return
        }
        let candidates = String(raw.dropFirst(prefix.count)).components(separatedBy: " or ")
        lines = candidates.prefix(2).enumerated().map { index, candidate in
            let text = index == 1 && candidates.count > 2 ? candidates[1...].joined(separator: " or ") : candidate
            let cleaned = candidate.trimmingCharacters(in: CharacterSet(charactersIn: ". "))
            let parses: Bool
            if case .success = SpecParser.parse(cleaned) { parses = true } else { parses = false }
            return Line(lead: index == 0 ? prefix : "or ", text: text, replacement: parses ? cleaned : nil)
        }
    }
}

enum SpecStatus {
    case ok(String, note: String?)
    /// Nothing typed yet. A prompt, not a complaint.
    case empty(String)
    case error(String, Suggestion?)

    init(_ result: Result<ParsedSpec, SpecParseError>, text: String, prompt: String) {
        if BenchDraft.isEmpty(text) {
            self = .empty(prompt)
            return
        }
        switch result {
        case let .success(parsed): self = .ok(parsed.spec.summary, note: parsed.note)
        case let .failure(error): self = .error(error.message, error.suggestion.map(Suggestion.init))
        }
    }

    /// The size each caption line would have if it were alone in a line `lineWidth` wide.
    func fittedSizes(lineWidth: CGFloat) -> [CGFloat] {
        switch self {
        case let .ok(summary, note):
            return ([summary] + (note.map { [$0] } ?? [])).map { fitMono($0, size: SpecFieldView.captionMax, avail: lineWidth, floor: SpecFieldView.captionFloor) }
        case .empty:
            return []
        case let .error(message, suggestion):
            let message = fitMono(message, size: SpecFieldView.captionMax, avail: lineWidth, floor: SpecFieldView.captionFloor, weight: .semibold)
            return [message] + (suggestion?.lines ?? []).map {
                fitMono($0.text, size: SpecFieldView.captionMax, avail: lineWidth - textWidth($0.lead, nsMono(SpecFieldView.captionMax)), floor: SpecFieldView.captionFloor)
            }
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
    /// The size of the prompt under an empty field, shared by A and B so the two read alike.
    var promptSize: CGFloat?
    /// The size of the spec at rest and of the lines under it, each shared by A and B so the two read as a pair.
    var textSize: CGFloat = SpecTextField.size
    var captionSize: CGFloat = SpecFieldView.captionMax
    let focused: Bool
    let focus: FocusID
    let onFocusChange: (Bool) -> Void
    let onReturn: () -> Void
    let onPasteLines: (String) -> Bool

    static let captionMax: CGFloat = 12
    static let captionFloor: CGFloat = 10

    /// The status lines sit one marker's width right of the field and never past its right end, at any window size.
    static func lineWidth(fieldW: CGFloat) -> CGFloat { fieldW - 17 }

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
                width: fieldW, editing: on, restSize: textSize,
                onFocusChange: onFocusChange, onReturn: onReturn, onPasteLines: onPasteLines
            )
            .frame(width: fieldW, height: 20)
            .clipped()
            .offset(x: fieldX, y: 123 + up)
            rect(fieldX, 148 + up, fieldW, on ? 2 : 1, on ? theme.accent : theme.ink)
            if forced == "spec\(letter)" { rect(fieldX + min(textWidth(text, nsMono(SpecTextField.size, .medium)) + 1, fieldW - 2), 124 + up, 2, 18, theme.accent) }
            statusLine(fieldX: fieldX, up: up)
        }
    }

    private var lineWidth: CGFloat { Self.lineWidth(fieldW: fieldW) }

    @ViewBuilder private func statusLine(fieldX: CGFloat, up: CGFloat) -> some View {
        switch status {
        case let .ok(summary, note):
            let summaryLine = fitLine(summary, size: captionSize, avail: lineWidth)
            rect(fieldX, 179 + up - (note == nil ? 0 : 18), 7, 7, theme.ink)
            cap(summaryLine.text, mono(summaryLine.size), size: summaryLine.size, color: theme.ink, x: fieldX + 17, base: 186 + up - (note == nil ? 0 : 18))
            if let note {
                let noteLine = fitLine(note, size: captionSize, avail: lineWidth)
                cap(noteLine.text, mono(noteLine.size), size: noteLine.size, color: theme.mute, x: fieldX + 17, base: 186 + up)
            }
        case let .empty(prompt):
            // A prompt is a sentence, so it loses its tail rather than its middle.
            let size = promptSize ?? fitMono(prompt, size: 12, avail: fieldW)
            cap(tailTruncated(prompt, nsMono(size), to: fieldW), mono(size), size: size, color: theme.mute, x: fieldX, base: 186 + up)
        case let .error(message, suggestion):
            frameRect(fieldX, 161 + up, 7, 7, theme.ink, 1)
            let line = fitLine(message, size: captionSize, avail: lineWidth, weight: .semibold)
            cap(line.text, mono(line.size, .semibold), size: line.size, color: theme.ink, x: fieldX + 17, base: 168 + up)
            if let suggestion {
                ForEach(suggestion.lines.indices, id: \.self) { index in
                    suggestionLine(suggestion.lines[index], index: index, fieldX: fieldX, up: up)
                }
            }
        }
    }

    @ViewBuilder private func suggestionLine(_ line: Suggestion.Line, index: Int, fieldX: CGFloat, up: CGFloat) -> some View {
        let leadWidth = textWidth(line.lead, nsMono(Self.captionMax))
        let fitted = fitLine(line.text, size: captionSize, avail: lineWidth - leadWidth)
        let size = fitted.size
        let base = 186 + up + CGFloat(index) * 15
        let lead = Text(line.lead).foregroundColor(theme.mute)
        if let replacement = line.replacement {
            let width = leadWidth * size / Self.captionMax + textWidth(fitted.text, nsMono(size))
            PlacedButton(
                id: "suggest\(letter)\(index)", x: fieldX + 17, y: base - 16, w: min(width, lineWidth), h: 20,
                label: "Use \(replacement)", hint: "Replaces spec \(letter) with this suggestion.", mark: .underline, focus: focus,
                action: { text = replacement }
            ) {
                cap(Text("\(lead)\(Text(fitted.text).foregroundColor(theme.ink).underline())").font(mono(size)), size: size, x: 0, base: 16)
            }
        } else {
            cap(Text("\(lead)\(Text(fitted.text).foregroundColor(theme.mute))").font(mono(size)), size: size, x: fieldX + 17, base: base)
        }
    }
}
