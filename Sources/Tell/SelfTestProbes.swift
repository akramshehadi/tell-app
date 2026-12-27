import AppKit
import SwiftUI

/// Read-only probes for the self-test report: the menu bar, colour contrast and the accessibility tree.
@MainActor
enum SelfTestProbes {
    static func menuDump() -> [[String: Any]] {
        func describe(_ item: NSMenuItem) -> [String: Any] {
            var entry: [String: Any] = ["title": item.title, "enabled": item.isEnabled]
            if item.isHidden { entry["hidden"] = true }
            if !item.keyEquivalent.isEmpty {
                var mods: [String] = []
                if item.keyEquivalentModifierMask.contains(.shift) { mods.append("shift") }
                if item.keyEquivalentModifierMask.contains(.control) { mods.append("control") }
                if item.keyEquivalentModifierMask.contains(.option) { mods.append("option") }
                if item.keyEquivalentModifierMask.contains(.command) { mods.append("command") }
                entry["key"] = (mods + [item.keyEquivalent == "\r" ? "return" : item.keyEquivalent]).joined(separator: "+")
            }
            if let sub = item.submenu { entry["items"] = sub.items.filter { !$0.isSeparatorItem }.map(describe) }
            return entry
        }
        NSApp.mainMenu?.update()
        return (NSApp.mainMenu?.items ?? []).map(describe)
    }

    /// The titles of the menus a person can see in the menu bar.
    static func visibleMenuTitles() -> [String] {
        (NSApp.mainMenu?.items ?? []).filter { !$0.isHidden }.map(\.title)
    }

    // MARK: Contrast

    private static func rgb(_ color: Color) -> (Double, Double, Double) {
        let c = NSColor(color).usingColorSpace(.sRGB) ?? .black
        return (Double(c.redComponent), Double(c.greenComponent), Double(c.blueComponent))
    }

    private static func luminance(_ c: (Double, Double, Double)) -> Double {
        func lin(_ v: Double) -> Double { v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * lin(c.0) + 0.7152 * lin(c.1) + 0.0722 * lin(c.2)
    }

    private static func ratio(_ fg: Color, alpha: Double = 1, on bg: Color) -> Double {
        let f = rgb(fg), b = rgb(bg)
        let mixed = (f.0 * alpha + b.0 * (1 - alpha), f.1 * alpha + b.1 * (1 - alpha), f.2 * alpha + b.2 * (1 - alpha))
        let hi = max(luminance(mixed), luminance(b)), lo = min(luminance(mixed), luminance(b))
        return ((hi + 0.05) / (lo + 0.05) * 100).rounded() / 100
    }

    static func contrast() -> [String: Any] {
        var report: [String: Any] = [:]
        for (name, theme) in [
            ("light", Theme(dark: false)), ("dark", Theme(dark: true)),
            ("light+increased", Theme(dark: false, increasedContrast: true)), ("dark+increased", Theme(dark: true, increasedContrast: true)),
        ] {
            let mute = theme.increasedContrast ? 0.78 : 0.60, faint = theme.increasedContrast ? 0.60 : 0.50
            report[name] = [
                "ink": ratio(theme.ink, on: theme.bg), "mute": ratio(theme.ink, alpha: mute, on: theme.bg),
                "faint": ratio(theme.ink, alpha: faint, on: theme.bg), "accentText": ratio(theme.accent, on: theme.bg),
                "onAccent": ratio(theme.onAccent, on: theme.accent), "amber": ratio(theme.amber, on: theme.bg),
                "blue": ratio(theme.blue, on: theme.bg),
            ]
        }
        return report
    }

    // MARK: Accessibility tree

    struct Node {
        let element: NSObject
        let role: String
        let label: String
        let value: String
        let hint: String
    }

    /// SwiftUI's accessibility nodes answer the accessibility selectors without declaring the protocol, so they are
    /// asked by name.
    private static func ask(_ object: NSObject, _ selector: String) -> Any? {
        guard object.responds(to: NSSelectorFromString(selector)) else { return nil }
        return object.value(forKey: selector)
    }

    static func nodes(in window: NSWindow?) -> [Node] {
        guard let root = window?.contentView else { return [] }
        var found: [Node] = []
        func visit(_ object: NSObject, depth: Int) {
            guard depth < 40 else { return }
            let role = (ask(object, "accessibilityRole") as? String) ?? ""
            let label = (ask(object, "accessibilityLabel") as? String) ?? ""
            let value = (ask(object, "accessibilityValue") as? String) ?? ""
            let hint = (ask(object, "accessibilityHelp") as? String) ?? ""
            found.append(Node(element: object, role: role, label: label, value: value, hint: hint))
            for child in (ask(object, "accessibilityChildren") as? [Any]) ?? [] { if let next = child as? NSObject { visit(next, depth: depth + 1) } }
        }
        visit(root, depth: 0)
        return found
    }

    static func summary(_ nodes: [Node]) -> [String] {
        nodes.filter { !$0.role.isEmpty || !$0.label.isEmpty }.map { "\($0.role)|\($0.label)|\($0.value)|\($0.hint)" }
    }

    /// The labels the spec fields themselves carry, read from the views rather than through the tree.
    static func fieldLabels(in window: NSWindow?) -> [String] {
        var labels: [String] = []
        func walk(_ view: NSView) {
            if let field = view as? SpecNSTextField { labels.append("\(field.accessibilityLabel() ?? "nil")|\(field.accessibilityRole()?.rawValue ?? "nil")") }
            view.subviews.forEach(walk)
        }
        if let root = window?.contentView { walk(root) }
        return labels
    }

    /// Whether every spec field is one line that cuts what it draws at its own frame, scrolls sideways while it is
    /// edited with a spec too long for it, and ends in an ellipsis once it is left.
    @MainActor static func specFieldsStayInsideTheirFrame(in window: NSWindow?) -> Bool {
        var fields: [SpecNSTextField] = []
        func walk(_ view: NSView) {
            if let field = view as? SpecNSTextField { fields.append(field) }
            view.subviews.forEach(walk)
        }
        if let root = window?.contentView { walk(root) }
        guard let field = fields.first, fields.allSatisfy({ $0.layer?.masksToBounds == true && $0.maximumNumberOfLines == 1 }) else {
            return false
        }
        let original = field.stringValue
        defer {
            field.stringValue = original
            window?.makeFirstResponder(nil)
        }
        guard window?.makeFirstResponder(field) == true else { return false }
        field.stringValue = String(repeating: "0.25, ", count: 40)
        guard field.cell?.isScrollable == true, field.cell?.wraps == false else { return false }
        window?.makeFirstResponder(nil)
        return field.cell?.isScrollable == false && field.lineBreakMode == .byTruncatingTail
    }

    /// A key press as the key monitor would see it, for probing the keys without a person at the keyboard.
    static func keyDown(_ character: String, keyCode: UInt16) -> NSEvent? {
        NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
            characters: character, charactersIgnoringModifiers: character, isARepeat: false, keyCode: keyCode)
    }

    /// Presses the first element with this label (and role, when given), as VoiceOver would. False when there is none or it cannot be pressed.
    static func press(_ label: String, role: String? = nil, in window: NSWindow?) -> Bool {
        guard let node = nodes(in: window).first(where: { $0.label == label && (role == nil || $0.role == role) }),
              node.element.responds(to: NSSelectorFromString("accessibilityPerformPress")) else { return false }
        _ = node.element.perform(NSSelectorFromString("accessibilityPerformPress"))
        return true
    }
}
