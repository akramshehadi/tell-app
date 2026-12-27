import SwiftUI
import TellCore

/// The test screen for Tell and for Limit: the stage, the play letters, the question and the answers.
struct TestView: View {
    let model: AppModel
    @Environment(\.theme) private var theme
    @Environment(\.page) private var page
    @FocusState private var focus: String?
    @State private var flash = false

    var body: some View {
        let grid = page.grid
        let layout = TestLayout(height: page.height)
        let limit = model.screen == .limit
        Surface {
            StageBand(model: model, layout: layout)
            letters(grid, layout, limit: limit)
            if model.confirmingEnd {
                confirmation(grid, layout)
            } else {
                question(grid, layout, limit: limit)
            }
            if limit {
                ProgressStrokes(
                    count: LimitSession.maxTrials, done: limitAnswered, y: layout.strokesY, height: layout.strokesHeight, packed: true)
            } else {
                ProgressStrokes(
                    count: model.tell?.rounds ?? model.draft.rounds, done: model.tell?.currentIndex ?? 0, y: layout.strokesY,
                    height: layout.strokesHeight)
            }
            footer(grid, layout, limit: limit)
            if let notice = model.notice {
                cap(notice, mono(10.5), size: 10.5, color: theme.accent, x: grid.margin, base: layout.noticeBase)
            }
        }
        .onAppear { configureStage() }
        .onChange(of: model.refusedAnswers) {
            flash = true
            withAnimation(.easeInOut(duration: 0.4)) { flash = false }
        }
    }

    /// `trials` holds the unanswered current trial too, so the answered ones are counted by their answer.
    private var limitAnswered: Int { model.limit?.trials.filter { $0.answeredFirst != nil }.count ?? 0 }

    private func configureStage() {
        model.stage.objectColor = Theme.stageObject
        model.stage.objectCornerRadius = Theme.objectRadius
        model.stage.objectSize = Theme.objectSize
        model.syncStage()
    }

    // MARK: Letters

    private func letters(_ grid: Grid, _ layout: TestLayout, limit: Bool) -> some View {
        let stimuli: [(Stimulus, String, String, CGFloat)] = limit
            ? [(.a, "A", "A", 24), (.b, "B", "B", 24)] : [(.a, "A", "A", 24), (.b, "B", "B", 24), (.x, "X", "SPACE", 62)]
        let span = limit ? 6 : 4
        return Surface {
            ForEach(stimuli.indices, id: \.self) { index in
                let item = stimuli[index]
                LetterCell(
                    letter: item.1, keyName: item.2, keyWidth: item.3, x: grid.x(1 + index * span), w: grid.w(span), layout: layout,
                    playing: model.playing == item.0, played: model.played.contains(item.0), enabled: model.canPlay(item.0),
                    focus: $focus, action: { model.play(item.0) })
            }
        }
    }

    // MARK: Question and answers

    private func question(_ grid: Grid, _ layout: TestLayout, limit: Bool) -> some View {
        let quicker = model.draft.limitDimension == .duration ? "quicker" : "bouncier"
        let blocked = model.answerBlockedReason
        let enabled = model.canAnswer
        let title = limit ? "Which was \(quicker)?" : "Which was X?"
        let size = headlineSize(title, grid, answersAt: limit ? 9 : 7)
        return Surface {
            cap(
                (limit ? Text(title).foregroundColor(theme.ink) : withX(title, theme)).font(HN.f("Bold", size)).tracking(-2.4 * size / 64),
                size: size, x: grid.x(1), base: layout.questionBase, lsb: bearing("W", "HelveticaNeue-Bold", size))
            .accessibilityAddTraits(.isHeader)
            .accessibilityLabel(title)
            if limit {
                answer("a", "A", "\u{2190}", grid.x(9), grid.w(2), layout, enabled, "Chooses A as the \(quicker) one.", blocked, "A was \(quicker)")
                answer("b", "B", "\u{2192}", grid.x(11), grid.w(2), layout, enabled, "Chooses B as the \(quicker) one.", blocked, "B was \(quicker)")
                reason(blocked, x: grid.x(9), layout)
            } else {
                answer("a", "X is A", "\u{2190}", grid.x(7), grid.w(3), layout, enabled, "Says X was A.", blocked, "Left arrow")
                answer("b", "X is B", "\u{2192}", grid.x(10), grid.w(3), layout, enabled, "Says X was B.", blocked, "Right arrow")
                reason(blocked, x: grid.x(7), layout)
            }
        }
    }

    /// The question is 64 pt where it fits beside the answers, and smaller where it would run under them.
    private func headlineSize(_ title: String, _ grid: Grid, answersAt column: Int) -> CGFloat {
        let avail = grid.x(column) - grid.x(1) - 24
        let wide = hnWidth(title, "HelveticaNeue-Bold", 64, tracking: -2.4)
        return wide > avail ? max(32, (64 * avail / wide).rounded(.down)) : 64
    }

    private func answer(
        _ id: String, _ text: String, _ arrow: String, _ x: CGFloat, _ w: CGFloat, _ layout: TestLayout, _ enabled: Bool,
        _ hint: String, _ blocked: String?, _ caption: String
    ) -> some View {
        Surface {
            AnswerControl(
                id: "answer-\(id)", text: text, arrow: arrow, x: x, y: layout.answersY, w: w, enabled: enabled,
                hint: blocked ?? hint, focus: $focus, action: { model.answer(first: id == "a") })
            if blocked == nil {
                cap(caption, mono(10.5), size: 10.5, color: theme.mute, x: x, base: layout.captionBase, tracking: 0)
                    .accessibilityHidden(true)
            }
        }
    }

    /// Why the answers do nothing, said once under the pair and not under each button.
    @ViewBuilder private func reason(_ blocked: String?, x: CGFloat, _ layout: TestLayout) -> some View {
        if let blocked {
            cap(blocked, mono(10.5), size: 10.5, color: theme.mute, x: x, base: layout.captionBase, tracking: 0)
                .opacity(flash ? 0.25 : 1)
                .accessibilityHidden(true)
        }
    }

    private func confirmation(_ grid: Grid, _ layout: TestLayout) -> some View {
        Surface {
            let size = headlineSize("End this test?", grid, answersAt: 7)
            cap("End this test?", HN.f("Bold", size), size: size, color: theme.ink, x: grid.x(1), base: layout.questionBase,
                tracking: -2.4 * size / 64, lsb: bearing("E", "HelveticaNeue-Bold", size))
                .accessibilityAddTraits(.isHeader)
            cap(
                "Answers so far are discarded.", mono(12), size: 12, color: theme.ink, x: grid.x(1), base: layout.captionBase)
            AnswerControl(
                id: "end", text: "End test", arrow: "E", x: grid.x(7), y: layout.answersY, w: grid.w(3), enabled: true,
                hint: "Discards the answers so far and returns to the Bench.", focus: $focus, action: model.endTest)
            AnswerControl(
                id: "keep", text: "Keep going", arrow: "\u{238B}", x: grid.x(10), y: layout.answersY, w: grid.w(3), enabled: true,
                hint: "Returns to the test.", focus: $focus, action: model.keepGoing)
            cap("Press E", mono(10.5), size: 10.5, color: theme.mute, x: grid.x(7), base: layout.captionBase)
            cap("Escape or Return", mono(10.5), size: 10.5, color: theme.mute, x: grid.x(10), base: layout.captionBase)
        }
        .onAppear { focus = "keep" }
    }

    // MARK: Footer

    private func footer(_ grid: Grid, _ layout: TestLayout, limit: Bool) -> some View {
        let tracking: CGFloat = 1.6
        let rounds = model.tell?.rounds ?? model.draft.rounds
        let round = limit ? "Round \(limitAnswered + 1)  \u{00B7}  Turn \(model.limit?.reversals ?? 0) of \(LimitSession.maxReversals)"
            : "Round \(min((model.tell?.currentIndex ?? 0) + 1, rounds)) of \(rounds)"
        let ends = "  \u{00B7}  Esc ends the test"
        let right = limit
            ? "A turn is a switch between right and wrong. The test ends after \(LimitSession.maxReversals)."
            : "Nothing is marked right or wrong until the end."
        // The sentence on the right survives a narrow window by setting smaller, never by being dropped.
        let leftWidth = hnWidth(round.uppercased(), "HelveticaNeue-Bold", 10.5, tracking: tracking)
            + hnWidth(ends.uppercased(), "HelveticaNeue-Medium", 10.5, tracking: tracking)
        let avail = grid.right - grid.x(1) - leftWidth - 24
        let size = fitMono(right, size: 10.5, avail: avail, floor: 8.5)
        return Surface {
            cap(
                Text(round.uppercased()).font(HN.f("Bold", 10.5)).tracking(tracking).foregroundColor(theme.ink)
                    + Text(ends.uppercased()).font(HN.f("Medium", 10.5)).tracking(tracking).foregroundColor(theme.mute),
                size: 10.5, x: grid.x(1), base: layout.footerBase)
            cap(
                right, mono(size), size: size, color: theme.mute, x: grid.right - avail, base: layout.footerBase, width: avail,
                trailing: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(round). Escape ends the test. \(right)")
    }
}
