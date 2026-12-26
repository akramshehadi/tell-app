import AppKit
import TellCore

/// Hidden check for late frames: `-TellFrameSurvey <report path>` opens the real window and stage, waits a second,
/// runs 200 plays back to back (slide, sheet and scale in turn, the Bench's own pair of specs) through the model's
/// own play intent, writes the counts as JSON and quits.
@MainActor
enum FrameSurvey {
    static let playCount = 200

    static func runIfRequested(_ model: AppModel) async {
        guard let path = UserDefaults.standard.string(forKey: "TellFrameSurvey") else { return }

        func wait(_ seconds: Double, until done: () -> Bool) async -> Bool {
            let deadline = Date().addingTimeInterval(seconds)
            while !done(), Date() < deadline { try? await Task.sleep(nanoseconds: 10_000_000) }
            return done()
        }

        var problem: String?
        var plays = 0, playsWithLate = 0, frames = 0, late = 0
        var worstGap = 0.0
        var perKind: [String: [String: Int]] = [:]

        _ = await wait(5) { model.mainWindow != nil }
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        let kinds: [StimulusKind] = [.slide, .sheet, .scale]

        var sessions = 0
        run: while plays < playCount, problem == nil {
            let kind = kinds[sessions % kinds.count]
            sessions += 1
            model.draft.mode = .tell
            model.draft.rounds = 24
            model.draft.stimulus = kind
            if model.screen != .bench { model.newTest() }
            model.begin()
            guard model.screen == .tell, await wait(5, until: { model.stage.hasWindow }) else {
                problem = "The test did not start."
                break
            }
            try? await Task.sleep(nanoseconds: 300_000_000)
            // One stimulus kind per session, so a session of 24 rounds is never cut by the kind changing.
            var rounds = 0
            while model.screen == .tell, plays < playCount, rounds < 8 {
                for stimulus in [Stimulus.a, .b, .x] where plays < playCount {
                    model.play(stimulus)
                    guard model.playing != nil else { problem = "A play was refused."; break run }
                    guard await wait(10, until: { model.playing == nil }) else { problem = "A play never finished."; break run }
                    guard let log = model.stage.lastFrameLog else { continue }
                    plays += 1
                    frames += log.frameCount
                    late += log.lateFrames
                    worstGap = max(worstGap, log.worstGap)
                    if log.lateFrames > 0 { playsWithLate += 1 }
                    var count = perKind[kind.rawValue] ?? ["plays": 0, "playsWithLateFrame": 0]
                    count["plays", default: 0] += 1
                    if log.lateFrames > 0 { count["playsWithLateFrame", default: 0] += 1 }
                    perKind[kind.rawValue] = count
                }
                if model.canAnswer { model.answer(first: Bool.random()) }
                rounds += 1
            }
            if model.screen == .tell { model.endTest() }
        }

        var report: [String: Any] = [
            "plays": plays, "playsWithAtLeastOneLateFrame": playsWithLate, "totalFrames": frames, "lateFrames": late,
            "worstGapMs": (worstGap * 1000 * 10).rounded() / 10,
            "displayRateHz": model.stage.refreshRate as Any? ?? NSNull(), "byStimulus": perKind,
        ]
        if let problem { report["problem"] = problem }
        if let data = try? JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys]) {
            try? data.write(to: URL(fileURLWithPath: path), options: .atomic)
        }
        NSApp.terminate(nil)
    }
}
