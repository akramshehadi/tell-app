import AppKit
import SwiftUI
import TellCore

/// A single-line monospaced field for one spec. Pasting two lines that both parse fills both fields,
/// which is why it needs its own field editor: the standard one would flatten the lines first.
struct SpecTextField: NSViewRepresentable {
    typealias NSViewType = SpecNSTextField
    @Binding var text: String
    let label: String
    let hint: String
    /// The width the text has, and whether it is shown as being edited (the snapshots draw a caret without a real edit).
    let width: CGFloat
    var editing = false
    /// The size the spec has at rest; the Bench sets A and B to one.
    var restSize = SpecTextField.size
    let onFocusChange: (Bool) -> Void
    let onReturn: () -> Void
    /// Receives pasted text that spans lines. Returns true when it filled both fields.
    let onPasteLines: (String) -> Bool

    func makeNSView(context: Context) -> SpecNSTextField {
        let field = SpecNSTextField()
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = nsMono(Self.size, .medium)
        field.textColor = Self.inkColor
        field.usesSingleLineMode = true
        field.maximumNumberOfLines = 1
        field.showsTruncation(true)
        field.clipsEditor()
        field.delegate = context.coordinator
        field.onFocusChange = { context.coordinator.parent.onFocusChange($0) }
        field.onPasteLines = { context.coordinator.parent.onPasteLines($0) }
        return field
    }

    func updateNSView(_ field: SpecNSTextField, context: Context) {
        context.coordinator.parent = self
        if field.stringValue != text { field.stringValue = text }
        field.forcedEditing = editing
        field.restSize = restSize
        field.setAccessibilityLabel(label)
        field.setAccessibilityHelp(hint)
        field.setAccessibilityRole(.textField)
    }

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    static let size: CGFloat = 14
    static let restFloor: CGFloat = 10.5

    /// At rest a spec that does not fit is set smaller, down to the floor, before it ends in an ellipsis.
    static func fittedSize(_ text: String, width: CGFloat) -> CGFloat {
        fitMono(text, size: size, avail: width - 2, floor: restFloor, weight: .medium)
    }
    static let inkColor = NSColor.dynamic(light: 0x111111, dark: 0xF2F0EA)

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: SpecTextField
        init(parent: SpecTextField) { self.parent = parent }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            if parent.text != field.stringValue { parent.text = field.stringValue }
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
    /// The size the text has when it is not being edited. Editing always uses the normal size and scrolls.
    var restSize = SpecTextField.size { didSet { if restSize != oldValue { applyFont() } } }
    var forcedEditing = false {
        didSet {
            guard forcedEditing != oldValue else { return }
            showsTruncation(!(forcedEditing || editing))
            applyFont()
        }
    }
    private var editing = false

    private func applyFont() {
        font = nsMono(editing || forcedEditing ? SpecTextField.size : restSize, .medium)
    }

    override class var cellClass: AnyClass? {
        get { SpecTextFieldCell.self }
        set {}
    }

    override func becomeFirstResponder() -> Bool {
        // The editor is set up inside super, so it must already find a scrolling single line.
        editing = true
        applyFont()
        showsTruncation(false)
        let accepted = super.becomeFirstResponder()
        if !accepted {
            editing = false
            applyFont()
            showsTruncation(true)
        }
        if accepted {
            onFocusChange?(true)
            (currentEditor() as? NSTextView)?.insertionPointColor = NSColor(hex: 0xE03A1E)
        }
        return accepted
    }

    override func textDidEndEditing(_ notification: Notification) {
        super.textDidEndEditing(notification)
        editing = false
        applyFont()
        showsTruncation(!forcedEditing)
    }

    /// The field editor draws all it has, so without a clip a long spec spills over what sits around the field.
    func clipsEditor() {
        wantsLayer = true
        layer?.masksToBounds = true
    }

    /// A spec is one line at every size. At rest a long one ends in an ellipsis; while it is edited the line scrolls
    /// sideways to keep the caret in view. Setting a break mode resets wrapping and scrolling, so both are asked for after it.
    func showsTruncation(_ truncating: Bool) {
        lineBreakMode = truncating ? .byTruncatingTail : .byClipping
        cell?.wraps = false
        cell?.isScrollable = !truncating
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

    /// The stock cell insets the text by two points at each side. The spec starts on the column and may use all of it.
    override func drawingRect(forBounds rect: NSRect) -> NSRect {
        var inner = super.drawingRect(forBounds: rect)
        inner.origin.x = rect.minX
        inner.size.width = rect.width
        return inner
    }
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
