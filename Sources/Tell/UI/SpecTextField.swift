import AppKit
import SwiftUI
import TellCore

/// A single-line monospaced field for one spec. Pasting two lines that both parse fills both fields,
/// which is why it needs its own field editor: the standard one would flatten the lines first.
struct SpecTextField: NSViewRepresentable {
    @Binding var text: String
    let label: String
    let hint: String
    let onFocusChange: (Bool) -> Void
    let onReturn: () -> Void
    /// Receives pasted text that spans lines. Returns true when it filled both fields.
    let onPasteLines: (String) -> Bool

    func makeNSView(context: Context) -> NSTextField {
        let field = SpecNSTextField()
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = nsMono(14, .medium)
        field.textColor = Self.inkColor
        field.usesSingleLineMode = false
        field.cell?.wraps = true
        field.maximumNumberOfLines = 2
        field.showsTruncation(true)
        field.clipsEditor()
        field.delegate = context.coordinator
        field.onFocusChange = { context.coordinator.parent.onFocusChange($0) }
        field.onPasteLines = { context.coordinator.parent.onPasteLines($0) }
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        context.coordinator.parent = self
        if field.stringValue != text { field.stringValue = text }
        field.setAccessibilityLabel(label)
        field.setAccessibilityHelp(hint)
        field.setAccessibilityRole(.textField)
    }

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    static let inkColor = NSColor.dynamic(light: 0x111111, dark: 0xF2F0EA)

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: SpecTextField
        init(parent: SpecTextField) { self.parent = parent }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            if parent.text != field.stringValue { parent.text = field.stringValue }
            (field as? SpecNSTextField)?.scrollsWhenTooLong()
        }

        func controlTextDidEndEditing(_ notification: Notification) { parent.onFocusChange(false) }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            guard selector == #selector(NSResponder.insertNewline(_:)) else { return false }
            parent.onReturn()
            return true
        }
    }
}

final class SpecNSTextField: NSTextField {
    var onFocusChange: ((Bool) -> Void)?
    var onPasteLines: ((String) -> Bool)?

    override class var cellClass: AnyClass? {
        get { SpecTextFieldCell.self }
        set {}
    }

    override func becomeFirstResponder() -> Bool {
        let accepted = super.becomeFirstResponder()
        if accepted {
            showsTruncation(false)
            scrollsWhenTooLong()
            onFocusChange?(true)
            (currentEditor() as? NSTextView)?.insertionPointColor = NSColor(hex: 0xE03A1E)
        }
        return accepted
    }

    override func textDidEndEditing(_ notification: Notification) {
        super.textDidEndEditing(notification)
        showsTruncation(true)
        isScrolling = false
    }

    private var isScrolling = false

    /// The field editor draws every line it has, so without a clip a long spec spills over what sits around the
    /// field. The field's own frame, two lines at a narrow width and one at a wide one, is all that shows.
    func clipsEditor() {
        wantsLayer = true
        layer?.masksToBounds = true
    }

    /// While a spec is edited, one that no longer fits the two lines scrolls along a single line inside the frame,
    /// which keeps the caret in view; shorter ones wrap again.
    func scrollsWhenTooLong() {
        guard currentEditor() != nil else { return }
        let overflows = Self.lineCount(stringValue, width: bounds.width) > 2
        guard overflows != isScrolling else { return }
        isScrolling = overflows
        lineBreakMode = overflows ? .byClipping : .byWordWrapping
        cell?.wraps = !overflows
        cell?.isScrollable = overflows
    }

    static func lineCount(_ text: String, width: CGFloat) -> Int {
        let cell = NSTextFieldCell(textCell: text)
        cell.font = nsMono(14, .medium)
        cell.wraps = true
        cell.isScrollable = false
        cell.lineBreakMode = .byWordWrapping
        let height = cell.cellSize(forBounds: NSRect(x: 0, y: 0, width: width, height: 10_000)).height
        return Int((height / 17).rounded())
    }

    /// A long spec wraps onto a second line and is never cut in the middle. Only a spec too long even for two
    /// lines loses its tail at rest; while it is edited every line stays reachable.
    func showsTruncation(_ truncating: Bool) {
        lineBreakMode = truncating ? .byTruncatingTail : .byWordWrapping
        // Setting a break mode resets wrapping, so wrapping is asked for after it.
        cell?.wraps = true
        cell?.isScrollable = false
    }

    /// Whether `text` needs a second line at this width, asked of the same cell that draws it.
    static func needsSecondLine(_ text: String, width: CGFloat) -> Bool {
        let cell = NSTextFieldCell(textCell: text)
        cell.font = nsMono(14, .medium)
        cell.wraps = true
        cell.isScrollable = false
        cell.lineBreakMode = .byWordWrapping
        return cell.cellSize(forBounds: NSRect(x: 0, y: 0, width: width, height: 10_000)).height > 24
    }

    override var intrinsicContentSize: NSSize { NSSize(width: NSView.noIntrinsicMetric, height: NSView.noIntrinsicMetric) }
}

private final class SpecTextFieldCell: NSTextFieldCell {
    private static let editor: SpecFieldEditor = {
        let editor = SpecFieldEditor()
        editor.isFieldEditor = true
        return editor
    }()

    override func fieldEditor(for controlView: NSView) -> NSTextView? { Self.editor }
}

private final class SpecFieldEditor: NSTextView {
    override func paste(_ sender: Any?) {
        guard let text = NSPasteboard.general.string(forType: .string),
              let field = delegate as AnyObject as? SpecNSTextField else { return super.paste(sender) }
        let lines = text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard lines.count > 1 else { return super.paste(sender) }
        if field.onPasteLines?(text) == true { return }
        insertText(lines.joined(separator: " "), replacementRange: selectedRange())
    }
}
