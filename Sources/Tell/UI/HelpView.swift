import SwiftUI

/// The Help window: 620 pt wide, resizable in height, scrolling, set in the Exam typography.
struct HelpView: View {
    static let width: CGFloat = 620

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let theme = Theme.resolved(dark: colorScheme == .dark, increasedContrast: contrast == .increased)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Help")
                    .font(HN.f("Bold", 56)).tracking(-2).foregroundColor(theme.ink)
                    .padding(.top, 32).padding(.bottom, 8)
                    .accessibilityAddTraits(.isHeader)
                ForEach(Array(HelpContent.sections.enumerated()), id: \.element.id) { index, section in
                    heading(section.title, number: index + 1, theme: theme)
                    ForEach(section.paragraphs, id: \.self) { paragraph in body(paragraph, theme: theme) }
                }
                heading("Keys", number: HelpContent.sections.count + 1, theme: theme)
                keysTable(theme: theme)
                heading("Spec formats", number: HelpContent.sections.count + 2, theme: theme)
                ForEach(HelpContent.formats) { format in
                    Text(format.title).font(HN.f("Bold", 15)).foregroundColor(theme.ink).padding(.top, 10)
                    ForEach(format.lines, id: \.self) { line in body(line, theme: theme) }
                    Text(format.example)
                        .font(mono(12, .medium)).foregroundColor(theme.ink).textSelection(.enabled)
                        .padding(.vertical, 6).padding(.horizontal, 10)
                        .overlay(Rectangle().strokeBorder(theme.hair, lineWidth: 1))
                        .padding(.top, 6)
                }
                Color.clear.frame(height: 40)
            }
            .padding(.horizontal, 40)
            .frame(width: Self.width, alignment: .leading)
        }
        .frame(width: Self.width)
        .background(theme.bg)
    }

    private func heading(_ title: String, number: Int, theme: Theme) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Rectangle().fill(theme.ink).frame(height: 2)
            Text("\(number)  \(title.uppercased())")
                .font(HN.f("Bold", 10)).tracking(1.6).foregroundColor(theme.ink)
        }
        .padding(.top, 32).padding(.bottom, 6)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    /// Runs between ** marks are set in bold: the term a paragraph defines.
    private func runs(_ text: String) -> Text {
        text.components(separatedBy: "**").enumerated().reduce(Text("")) { out, run in
            Text("\(out)\(Text(run.element).font(HN.f(run.offset % 2 == 1 ? "Bold" : "Regular", 14)))")
        }
    }

    private func body(_ text: String, theme: Theme) -> some View {
        runs(text)
            .lineSpacing(4).foregroundColor(theme.ink)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 11)
    }

    private func keysTable(theme: Theme) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(HelpContent.keys.enumerated()), id: \.offset) { _, entry in
                HStack(alignment: .firstTextBaseline) {
                    Text(entry.0).font(HN.f("Regular", 13)).foregroundColor(theme.ink)
                    Spacer(minLength: 12)
                    Text(entry.1).font(.system(size: 11, weight: .medium)).tracking(0.5).foregroundColor(theme.ink)
                }
                .padding(.vertical, 8)
                .overlay(alignment: .top) { Rectangle().fill(theme.hair).frame(height: 1) }
                .accessibilityElement(children: .combine)
            }
        }
        .overlay(alignment: .bottom) { Rectangle().fill(theme.ink).frame(height: 1) }
        .padding(.top, 8)
    }
}
