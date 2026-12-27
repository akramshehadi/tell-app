import AppKit
import SwiftUI
import TellCore

/// The Bench: two specs, the plot they make together, what moves, which test, and Begin.
struct BenchView: View {
    @Bindable var model: AppModel
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page
    @FocusState private var focus: String?
    @State private var cache = AnalysisCache()
    @State private var field: String?
    @State private var edited = false

    private static let stimuli: [(StimulusKind, String, String)] = [
        (.slide, "Slide", "offset"), (.sheet, "Sheet", "present"), (.scale, "Scale", "grow"),
    ]

    var body: some View {
        let grid = page.grid
        let layout = BenchLayout(height: page.height, limit: model.draft.mode == .limit)
        let analysis = cache.analysis(for: model.draft)
        Surface {
            if model.openedOnExample && !edited { hint(grid, layout) }
            SpecFieldView(
                letter: "A", letterX: grid.x(1), fieldW: grid.w(5), lift: layout.lift, text: aBinding,
                status: SpecStatus(analysis.a, text: model.draft.aText, prompt: prompt(for: "A")), promptSize: promptSize(grid), focused: field == "A", focus: $focus, onFocusChange: { field = $0 ? "A" : (field == "A" ? nil : field) },
                onReturn: begin, onPasteLines: { paste($0, into: .a) })
            if model.draft.mode == .tell {
                SpecFieldView(
                    letter: "B", letterX: grid.x(7), fieldW: grid.w(5), lift: layout.lift, text: bBinding,
                    status: SpecStatus(analysis.b, text: model.draft.bText, prompt: prompt(for: "B")), promptSize: promptSize(grid), focused: field == "B", focus: $focus, onFocusChange: { field = $0 ? "B" : (field == "B" ? nil : field) },
                    onReturn: begin, onPasteLines: { paste($0, into: .b) })
            } else {
                limitDimension(grid, layout)
            }
            BenchPlot(
                a: analysis.specA, b: analysis.specB, gap: analysis.gap, scale: analysis.scale, layout: layout,
                mode: model.draft.mode)
            choices(grid, layout)
            sentence(grid, layout)
            beginBlock(grid, layout, analysis)
            footnote(grid, layout)
        }
        .onChange(of: model.draft.stimulus) { model.syncStage() }
        .onChange(of: model.draft) { _, _ in edited = true }
        .onAppear { model.syncStage() }
    }

    // MARK: Specs

    private var aBinding: Binding<String> { Binding(get: { model.draft.aText }, set: { model.draft.aText = $0; edited = true }) }
    private var bBinding: Binding<String> { Binding(get: { model.draft.bText }, set: { model.draft.bText = $0; edited = true }) }

    /// A clipboard of exactly two specs fills both fields; anything else is left to the field.
    private func paste(_ text: String, into target: BenchDraft.Field) -> Bool {
        let lines = text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard lines.count == 2, lines.allSatisfy({ if case .success = SpecParser.parse($0) { return true } else { return false } }) else {
            return false
        }
        model.draft.paste(text, into: target)
        return true
    }

    private func begin() { if model.canBegin { model.begin() } }

    private func prompt(for letter: String) -> String {
        letter == "A" ? "Paste a spec, like .spring(response: 0.35, dampingFraction: 0.8)"
            : "Paste a spec, like cubic-bezier(0.4, 0, 0.2, 1) 300ms"
    }

    /// `note` on one line at 12 pt if it fits, else on two at the largest size from 12 down to 11 that holds it.
    private static func noteLines(_ note: String, avail: CGFloat) -> (CGFloat, [String]) {
        if textWidth(note, nsMono(12)) <= avail { return (12, [note]) }
        var size: CGFloat = 12
        while size >= 11 {
            let words = note.split(separator: " ").map(String.init)
            var first = ""
            for word in words {
                let next = first.isEmpty ? word : first + " " + word
                if textWidth(next, nsMono(size)) > avail { break }
                first = next
            }
            let second = String(note.dropFirst(first.count)).trimmingCharacters(in: .whitespaces)
            if !first.isEmpty, textWidth(second, nsMono(size)) <= avail { return (size, [first, second]) }
            size -= 0.5
        }
        return (11, [note])
    }

    /// The prompts under two empty fields share one size, the one the longer needs, so they read as a pair.
    private func promptSize(_ grid: Grid) -> CGFloat {
        let letters = model.draft.mode == .tell ? ["A", "B"] : ["A"]
        return letters.map { fitMono(prompt(for: $0), size: 12, avail: grid.w(5)) }.min() ?? 12
    }

    private func hint(_ grid: Grid, _ layout: BenchLayout) -> some View {
        cap(
            "Tell is a blind test for motion. Paste two animations and find out whether you can see the difference.", mono(11), size: 11, color: theme.mute,
            x: grid.x(1), base: 70 - layout.lift)
    }

    /// Limit has one reference spec, so B's place holds the choice of what to change in it.
    private func limitDimension(_ grid: Grid, _ layout: BenchLayout) -> some View {
        let x = grid.x(7) + grid.pitch
        let up = layout.lift
        // Two tabs share the room to the right of the B, so "Duration" at 32 pt keeps a clear gap to "Bounce".
        let tabW = (grid.right - x - Grid.gutter) / 2
        let size = min(120, (grid.pitch - 6) / 0.72)
        return Surface {
            cap(
                "B", HN.f("Bold", size), size: size, color: theme.mute, x: grid.x(7), base: 186 - up, tracking: -2,
                lsb: bearing("B", "HelveticaNeue-Bold", size)).accessibilityHidden(true)
            label("What changes", theme, x: x, base: 107 - up)
            ForEach(Array([(LimitDimension.duration, "Duration", "how long"), (.bounce, "Bounce", "how springy")].enumerated()), id: \.offset) { index, item in
                ChoiceTab(
                    id: "dimension-\(item.0.rawValue)", title: item.1, sub: item.2, selected: model.draft.limitDimension == item.0,
                    x: x + CGFloat(index) * (tabW + Grid.gutter), y: 118 - up, w: tabW, focus: $focus,
                    hint: "What the Limit test changes in A.",
                    choose: { model.draft.limitDimension = item.0 },
                    step: { delta in
                        let next = index + delta
                        guard (0..<2).contains(next) else { return nil }
                        model.draft.limitDimension = next == 0 ? .duration : .bounce
                        return "dimension-\(next == 0 ? "duration" : "bounce")"
                    })
            }
            let note = "Uses spec A only. Each round plays it twice, once with the \(model.draft.limitDimension == .duration ? "duration" : "bounce") changed."
            // On the spec column, as the lines under spec A are, and 16 pt clear of the rule under the specs. It takes a
            // second line where one would not fit at 11 pt or more.
            let (noteSize, noteLines) = Self.noteLines(note, avail: grid.right - x)
            ForEach(noteLines.indices, id: \.self) { index in
                cap(
                    noteLines[index], mono(noteSize), size: noteSize, color: theme.ink, x: x,
                    base: 199 - up + CGFloat(index) * 13)
            }
        }
    }

    // MARK: Choices

    private func choices(_ grid: Grid, _ layout: BenchLayout) -> some View {
        Surface {
            label("What moves", theme, x: grid.x(1), base: layout.choiceLabelBase)
            label("Test", theme, x: grid.x(7), base: layout.choiceLabelBase)
            ForEach(Self.stimuli.indices, id: \.self) { index in
                let item = Self.stimuli[index]
                ChoiceTab(
                    id: "stimulus-\(item.0.rawValue)", title: item.1, sub: item.2, selected: model.draft.stimulus == item.0,
                    x: grid.x(1 + 2 * index), y: layout.tabsY, w: grid.w(2), focus: $focus,
                    hint: "The kind of motion the stage shows.",
                    choose: { model.draft.stimulus = item.0 },
                    step: { delta in
                        let next = index + delta
                        guard Self.stimuli.indices.contains(next) else { return nil }
                        model.draft.stimulus = Self.stimuli[next].0
                        return "stimulus-\(Self.stimuli[next].0.rawValue)"
                    })
            }
            ChoiceTab(
                id: "mode-tell", title: "Blind test", sub: "\(model.draft.rounds) rounds, X drawn at random",
                selected: model.draft.mode == .tell, x: grid.x(7), y: layout.tabsY, w: grid.w(3), focus: $focus,
                hint: "Finds out whether you can tell the two apart.",
                choose: { model.draft.mode = .tell },
                step: { delta in
                    guard delta > 0 else { return nil }
                    model.draft.mode = .limit
                    return "mode-limit"
                })
            ChoiceTab(
                id: "mode-limit", title: "Limit", sub: "the smallest you can feel", selected: model.draft.mode == .limit,
                x: grid.x(10), y: layout.tabsY, w: grid.w(3), focus: $focus,
                hint: "Finds the smallest change you can feel.",
                choose: { model.draft.mode = .limit },
                step: { delta in
                    guard delta < 0 else { return nil }
                    model.draft.mode = .tell
                    return "mode-tell"
                })
        }
    }

    // MARK: Sentence and Begin

    private func sentence(_ grid: Grid, _ layout: BenchLayout) -> some View {
        let limit = model.draft.mode == .limit
        let first = limit ? "You will see A twice, one of them altered." : "You will see A, B and an unlabelled X."
        let second = limit
            ? "Say which was \(model.draft.limitDimension == .duration ? "quicker" : "bouncier")." : "Say which one X was."
        // Begin starts at column 7, so the sentence keeps columns 1 to 6 and a narrow window sets it smaller.
        let avail = grid.x(7) - grid.x(1) - 24
        var size: CGFloat = 32
        while size > 18, max(hnWidth(first, "HelveticaNeue-Medium", size, tracking: -0.5), hnWidth(second, "HelveticaNeue-Medium", size, tracking: -0.5)) > avail {
            size -= 1
        }
        return Surface {
            rect(grid.margin, layout.ruleY, grid.content, 2, theme.ink)
            cap(withX(first, theme).font(HN.f("Medium", size)).tracking(-0.5), size: size, x: grid.x(1), base: layout.sentenceBases.0)
            cap(withX(second, theme).font(HN.f("Medium", size)).tracking(-0.5), size: size, x: grid.x(1), base: layout.sentenceBases.1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(first) \(second)")
    }

    private func beginBlock(_ grid: Grid, _ layout: BenchLayout, _ analysis: BenchAnalysis) -> some View {
        let x = grid.x(7), w = grid.right - x, h = layout.beginHeight
        let enabled = model.canBegin
        var reason: String?
        if case let .blocked(text) = analysis.readiness {
            reason = text
        } else if belowPixel(analysis) {
            reason = Self.belowPixelNote
        }
        return Surface {
            PlacedButton(
                id: "begin", x: x, y: layout.beginY, w: w, h: h, enabled: enabled, label: "Begin",
                hint: enabled ? "Starts the test." : (reason ?? ""), focus: $focus, action: begin
            ) {
                if enabled {
                    rect(0, 0, w, h, theme.accent)
                } else {
                    frameRect(0, 0, w, h, theme.faint, 1)
                }
                cap(
                    "Begin", HN.f("Bold", 30), size: 30, color: enabled ? theme.onAccent : theme.mute, x: 22, base: h / 2 + 6.5,
                    tracking: -0.6)
                // Where the RETURN hint stands when Begin works, the reason it does not stands when it does not.
                let right = w - 22, begun = 22 + hnWidth("Begin", "HelveticaNeue-Bold", 30, tracking: -0.6) + 24
                if enabled {
                    cap(
                        "RETURN  \u{21A9}", mono(11, .medium), size: 11, color: theme.onAccent, x: 0, base: h / 2 + 4.5,
                        width: w - 22, trailing: true)
                } else if let reason {
                    let avail = right - begun
                    let size = fitMono(reason, size: 11, avail: avail, floor: 9.5)
                    cap(
                        tailTruncated(reason, nsMono(size), to: avail), mono(size), size: size, color: theme.mute, x: begun,
                        base: h / 2 + size * 0.357, width: avail, trailing: true)
                }
            }
        }
    }

    private static let belowPixelNote = "On this display the two never differ by a full pixel."

    /// The largest gap, in points on this display, is under one device pixel: the test could not be fair.
    private func belowPixel(_ analysis: BenchAnalysis) -> Bool {
        guard model.draft.mode == .tell, let gap = analysis.gap else { return false }
        let size = CGSize(width: page.grid.content, height: 200)
        let layout = StageGeometry.layout(
            stimulus: model.draft.stimulus, size: size, objectSize: Theme.objectSize, reach: analysis.reach)
        let scale = Double(NSScreen.main?.backingScaleFactor ?? 2)
        return GapAnalysis.isBelowDisplayResolution(gap, travelPoints: Double(layout.travel), scale: scale)
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private func footnote(_ grid: Grid, _ layout: BenchLayout) -> some View {
        Group {
            if let base = layout.footnoteBase {
                cap(
                    reduceMotion
                        ? "Reduce Motion is on in System Settings. Tell still plays both motions, because motion is the thing it compares."
                        : model.draft.mode == .limit
                        ? LimitText.turnNote
                        : "Springs and curves are evaluated with Apple\u{2019}s own Spring and UnitCurve types.",
                    mono(10.5), size: 10.5, color: theme.mute, x: grid.x(1), base: base)
            }
        }
    }
}
