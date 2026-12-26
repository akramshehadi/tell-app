import AppKit
import TellCore

/// Hidden check for runs without a person: `-TellSelfTest <report path>` plays one Tell session of 4 rounds
/// through the model's own intents, writes a JSON report and quits. Nothing else in the app refers to it.
@MainActor
enum SelfTest {
    static func runIfRequested(_ model: AppModel) async {
        guard let path = UserDefaults.standard.string(forKey: "TellSelfTest") else { return }
        var plays: [[String: Any]] = []
        var answered = 0
        var problem: String?

        func wait(_ seconds: Double, until done: () -> Bool) async -> Bool {
            let deadline = Date().addingTimeInterval(seconds)
            while !done(), Date() < deadline { try? await Task.sleep(nanoseconds: 20_000_000) }
            return done()
        }

        model.loadExample(Examples.all[0])
        model.draft.mode = .tell
        model.draft.rounds = 4
        model.begin()
        if !(await wait(5) { model.stage.hasWindow }) { problem = "The stage never reached a window." }
        rounds: while problem == nil, answered < 4 {
            for stimulus in [Stimulus.a, .b, .x] {
                var attempts = 0
                repeat {
                    attempts += 1
                    model.play(stimulus)
                    guard await wait(10, until: { model.playing == nil }) else { problem = "A play never finished."; break rounds }
                    let log = model.stage.lastFrameLog
                    plays.append([
                        "round": answered + 1, "stimulus": stimulus.rawValue, "counted": model.played.contains(stimulus),
                        "frames": log?.frameCount ?? 0, "lateFrames": log?.lateFrames ?? 0,
                        "worstGapMs": (log?.worstGap ?? 0) * 1000,
                    ])
                } while !model.played.contains(stimulus) && attempts < 5
            }
            guard model.canAnswer else { problem = "Answer was refused: \(model.answerBlockedReason ?? "unknown")"; break }
            model.answer(first: Bool.random())
            answered += 1
        }

        let screenName: String
        switch model.screen {
        case .bench: screenName = "bench"
        case .tell: screenName = "tell"
        case .limit: screenName = "limit"
        case .tellResult: screenName = "tellResult"
        case .limitResult: screenName = "limitResult"
        case .logbook: screenName = "logbook"
        }
        var report: [String: Any] = [
            "roundsCompleted": answered, "plays": plays, "finalScreen": screenName,
            "measuredRefreshRateHz": model.stage.refreshRate as Any? ?? NSNull(),
            "logbookFileExists": FileManager.default.fileExists(atPath: AppPaths.logbookURL.path),
            "dataDirectory": AppPaths.dataDirectory.path, "soundEngineRunning": model.sound.isRunning,
        ]
        if let problem { report["problem"] = problem }
        if let data = try? JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys]) {
            try? data.write(to: URL(fileURLWithPath: path), options: .atomic)
        }
        NSApp.terminate(nil)
    }
}
