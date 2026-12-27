import TellCore

/// What the Bench knows about the two specs. Parsing a spring scans its whole settle, so this is computed
/// once per change of the draft and not once per redraw.
struct BenchAnalysis {
    let a: Result<ParsedSpec, SpecParseError>
    let b: Result<ParsedSpec, SpecParseError>
    let gap: Gap?
    let readiness: Readiness
    /// The chart's axes, which exist before either spec can be read. B only counts in a blind test, and once it can be read.
    let scale: ChartScale
    /// How far past the travel's end the motions go, for sizing the stage the test will use.
    let reach: Double

    init(_ draft: BenchDraft) {
        a = draft.a
        b = draft.b
        gap = draft.gap
        readiness = draft.readiness
        let specA: MotionSpec? = if case let .success(parsed) = draft.a { parsed.spec } else { nil }
        let specB: MotionSpec? = if draft.mode == .tell, case let .success(parsed) = draft.b { parsed.spec } else { nil }
        scale = ChartScale(a: specA, b: specB)
        reach = specA.map { PlateGeometry.reach(a: $0, b: specB ?? $0) } ?? 1
    }

    var specA: MotionSpec? { if case let .success(parsed) = a { return parsed.spec } else { return nil } }
    var specB: MotionSpec? { if case let .success(parsed) = b { return parsed.spec } else { return nil } }
}

/// Holds the last analysis. A reference type so a view body can reuse it without a state write.
final class AnalysisCache {
    private var draft: BenchDraft?
    private var analysis: BenchAnalysis?

    func analysis(for current: BenchDraft) -> BenchAnalysis {
        if let draft, draft == current, let analysis { return analysis }
        let fresh = BenchAnalysis(current)
        draft = current
        analysis = fresh
        return fresh
    }
}
