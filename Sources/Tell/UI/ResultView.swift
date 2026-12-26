import SwiftUI
import TellCore

/// A finished test: the reveal for Tell, the staircase for Limit. The Logbook shows the same two.
struct ResultView: View {
    let model: AppModel
    let entry: LogEntry
    @Environment(\.frozenPhase) private var frozenPhase

    var body: some View {
        switch entry.kind {
        case let .tell(a, b, aText, bText, result):
            RevealView(model: model, entry: entry, a: a, b: b, aText: aText, bText: bText, result: result, frozenPhase: frozenPhase)
        case let .limit(reference, _, result):
            LimitResultView(model: model, entry: entry, reference: reference, result: result, frozenPhase: frozenPhase)
        }
    }
}
