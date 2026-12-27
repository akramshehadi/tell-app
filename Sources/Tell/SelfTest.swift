import AppKit
import TellCore

/// Hidden check for runs without a person: `-TellSelfTest <report path>` plays one Tell session of 4 rounds and
/// one Limit session through the model's own intents, then looks at the Logbook, the card writer, the menu bar,
/// colour contrast and the accessibility tree, writes a JSON report and quits. Nothing else in the app refers to it.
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

        /// Plays each stimulus in turn (a play that is discarded is repeated) and records the frame log.
        func playAll(_ stimuli: [Stimulus], round: Int) async -> Bool {
            for stimulus in stimuli {
                var attempts = 0
                repeat {
                    attempts += 1
                    model.play(stimulus)
                    guard await wait(10, until: { model.playing == nil }) else { problem = "A play never finished."; return false }
                    let log = model.stage.lastFrameLog
                    plays.append([
                        "round": round, "stimulus": stimulus.rawValue, "counted": model.played.contains(stimulus),
                        "frames": log?.frameCount ?? 0, "lateFrames": log?.lateFrames ?? 0,
                        "worstGapMs": (log?.worstGap ?? 0) * 1000,
                    ])
                } while !model.played.contains(stimulus) && attempts < 5
            }
            return true
        }

        // `-TellSelfTestQuick YES` stops after the probes of the first screens, for iterating on them.
        let quick = UserDefaults.standard.bool(forKey: "TellSelfTestQuick")
        var report: [String: Any] = [:]
        func probeTree(_ key: String) async {
            try? await Task.sleep(nanoseconds: 400_000_000)
            report["ax_" + key] = SelfTestProbes.summary(SelfTestProbes.nodes(in: model.mainWindow))
        }
        // SwiftUI rebuilds the menu bar when the screen changes and brings an empty Format menu back with it.
        let expectedMenus = ["Tell", "File", "Edit", "View", "Test", "Window", "Help"]
        var menuChecks: [String: [String]] = [:]
        func checkMenus(_ when: String) async {
            try? await Task.sleep(nanoseconds: 300_000_000)
            let titles = SelfTestProbes.visibleMenuTitles()
            menuChecks[when] = titles
            if titles != expectedMenus, problem == nil { problem = "Menu bar after \(when): \(titles.joined(separator: ", "))" }
        }
        report["menus"] = SelfTestProbes.menuDump()
        report["contrast"] = SelfTestProbes.contrast()
        _ = await wait(5) { model.mainWindow != nil }
        try? await Task.sleep(nanoseconds: 500_000_000)
        await probeTree("bench")
        await checkMenus("launch")
        report["specFieldLabels"] = SelfTestProbes.fieldLabels(in: model.mainWindow)
        var presses: [String: Bool] = [:]
        presses["spec fields clip and scroll their text"] = SelfTestProbes.specFieldsStayInsideTheirFrame(in: model.mainWindow)

        // Presses through the accessibility tree, the way VoiceOver does, and checks that the model followed.
        func press(_ label: String) async -> Bool {
            let ok = SelfTestProbes.press(label, in: model.mainWindow)
            try? await Task.sleep(nanoseconds: 300_000_000)
            return ok
        }

        model.loadExample(Examples.all[0])
        model.draft.mode = .tell
        presses["Limit"] = await press("Limit") && model.draft.mode == .limit
        presses["Blind test"] = await press("Blind test") && model.draft.mode == .tell
        presses["Sheet"] = await press("Sheet") && model.draft.stimulus == .sheet
        presses["Slide"] = await press("Slide") && model.draft.stimulus == .slide
        presses["Logbook"] = await press("Logbook") && model.screen == .logbook
        model.show(.bench)
        try? await Task.sleep(nanoseconds: 400_000_000)
        model.draft.rounds = 4
        presses["Begin"] = await press("Begin") && model.screen == .tell
        if !(await wait(5) { model.stage.hasWindow }) { problem = "The stage never reached a window." }
        await probeTree("tell")
        await checkMenus("test screen")
        if quick { problem = "quick" }
        // The X key plays X, as Space does.
        if problem == nil, let event = SelfTestProbes.keyDown("x", keyCode: 7) {
            let handled = model.handleTestKey(event)
            presses["x key plays X"] = handled && model.playing == .x
            _ = await wait(10) { model.playing == nil }
        }
        // Round 1 is played and answered by pressing the buttons.
        for (label, stimulus) in [("Play A", Stimulus.a), ("Play B", .b), ("Play X", .x)] where problem == nil {
            var attempts = 0
            repeat {
                attempts += 1
                presses[label] = await press(label)
                guard await wait(10, until: { model.playing == nil }) else { problem = "\(label) never finished."; break }
                presses[label] = presses[label]! && model.played.contains(stimulus)
            } while presses[label] == false && attempts < 3
        }
        if problem == nil {
            presses["X is A"] = await press(Bool.random() ? "X is A" : "X is B") && model.tell?.currentIndex == 1
            if presses["X is A"] == true { answered = 1 }
        }
        while problem == nil, answered < 4 {
            guard await playAll([.a, .b, .x], round: answered + 1) else { break }
            guard model.canAnswer else { problem = "Answer was refused: \(model.answerBlockedReason ?? "unknown")"; break }
            model.answer(first: Bool.random())
            answered += 1
        }
        let tellScreen = name(of: model.screen)
        let dataDirectory = AppPaths.dataDirectory
        if let entry = model.currentEntry {
            let url = dataDirectory.appendingPathComponent("selftest-card-tell.png")
            report["tellCardWritten"] = model.writeCard(entry, to: url) && fileSize(url) > 10_000
        }
        let tellEntry = model.currentEntry
        model.revealSkipRequested += 1
        await probeTree("tellResult")
        await checkMenus("result screen")
        // The header link on a fresh result is the Logbook, which opens on the entry just kept; the Bench is one link on.
        let wayBack = "Logbook"
        var wayBackAttempts = 0
        while !SelfTestProbes.nodes(in: model.mainWindow).contains(where: { $0.label == wayBack }), wayBackAttempts < 20 {
            wayBackAttempts += 1
            try? await Task.sleep(nanoseconds: 500_000_000)
        }
        report["wayBackFromResult"] = wayBack
        report["wayBackAfterSeconds"] = Double(wayBackAttempts) * 0.5
        report["ax_tellResultLater"] = SelfTestProbes.summary(SelfTestProbes.nodes(in: model.mainWindow))
        presses["Logbook from a result"] = await press(wayBack) && model.screen == .logbook && model.selectedEntryID == tellEntry?.id
        presses["Bench from the Logbook"] = await press("Bench") && model.screen == .bench

        // A Limit session: random answers until it finishes (at most 40 rounds).
        var limitRounds = 0
        if problem == nil {
            model.newTest()
            model.loadExample(Examples.all[0])
            model.draft.mode = .limit
            model.begin()
            if model.screen != .limit { problem = "Limit test did not start (screen \(name(of: model.screen)))." }
            _ = await wait(5) { model.stage.hasWindow }
            try? await Task.sleep(nanoseconds: 400_000_000)
            while problem == nil, model.screen == .limit, limitRounds < LimitSession.maxTrials {
                guard await playAll([.a, .b], round: limitRounds + 1) else { break }
                guard model.canAnswer else { problem = "Limit answer refused: \(model.answerBlockedReason ?? "unknown")"; break }
                model.answer(first: Bool.random())
                limitRounds += 1
            }
            if problem == nil, model.screen == .limit { model.endTest() }
        }
        report["limitRounds"] = limitRounds
        report["limitScreen"] = name(of: model.screen)
        report["limitEntryKind"] = model.currentEntry.map { entry -> String in
            if case .limit = entry.kind { return "limit" } else { return "tell" }
        } ?? "none"
        if let entry = model.currentEntry {
            let url = dataDirectory.appendingPathComponent("selftest-card-limit.png")
            report["limitCardWritten"] = model.writeCard(entry, to: url) && fileSize(url) > 10_000
        }
        let limitEntry = model.currentEntry
        model.revealSkipRequested += 1
        await probeTree("limitResult")

        // Run again from a result puts that entry's specs and test kind on the Bench, whatever the Bench held.
        if problem == nil, let entry = limitEntry, case let .limit(_, referenceText, result) = entry.kind {
            model.screen = .limitResult(entry)
            model.draft.mode = .tell
            model.draft.aText = "unrelated"
            model.runAgain()
            presses["Run again restores a Limit draft"] =
                model.draft.mode == .limit && model.draft.aText == referenceText && model.draft.limitDimension == result.dimension
            model.endTest()
        }
        if problem == nil, let entry = tellEntry, case let .tell(_, _, aText, bText, _) = entry.kind {
            model.screen = .tellResult(entry)
            model.draft.mode = .limit
            model.draft.aText = "unrelated"
            model.draft.bText = "unrelated"
            model.runAgain()
            presses["Run again restores a Tell draft"] = model.draft.mode == .tell && model.draft.aText == aText && model.draft.bText == bText
            model.endTest()
        }

        // Logbook: open, delete the selected entry, undo it.
        model.show(.logbook)
        await probeTree("logbook")
        await checkMenus("logbook")
        let before = model.logbook.entries.count
        report["logbookEntries"] = before
        if model.selectedEntryID == nil { model.moveSelection(by: 1) }
        report["logbookMenu"] = SelfTestProbes.menuDump()
        model.deleteSelected()
        let afterDelete = model.logbook.entries.count
        model.undo()
        report["deleteUndo"] = ["before": before, "afterDelete": afterDelete, "afterUndo": model.logbook.entries.count]

        let checks = problem == nil ? await SelfTestChecks.run(model, tellEntry: tellEntry) : SelfTestChecks.Outcome()
        report.merge(checks.values) { $1 }
        report["navigationAndKeyChecks"] = checks.passes
        if problem == nil, let failed = checks.passes.filter({ !$0.value }).keys.sorted().first { problem = "A check failed: \(failed)." }

        if problem == nil, let failed = presses.filter({ !$0.value }).keys.sorted().first { problem = "A press did not work: \(failed)." }
        report["menuTitles"] = menuChecks
        report["accessibilityPresses"] = presses
        report["roundsCompleted"] = answered
        report["tellScreen"] = tellScreen
        report["plays"] = plays
        report["finalScreen"] = name(of: model.screen)
        report["measuredRefreshRateHz"] = model.stage.refreshRate as Any? ?? NSNull()
        report["logbookFileExists"] = FileManager.default.fileExists(atPath: AppPaths.logbookURL.path)
        report["dataDirectory"] = dataDirectory.path
        report["soundEngineRunning"] = model.sound.isRunning
        if let problem, !(quick && problem == "quick") { report["problem"] = problem }
        if let data = try? JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys]) {
            try? data.write(to: URL(fileURLWithPath: path), options: .atomic)
        }
        NSApp.terminate(nil)
    }

    static func name(of screen: Screen) -> String {
        switch screen {
        case .bench: return "bench"
        case .tell: return "tell"
        case .limit: return "limit"
        case .tellResult: return "tellResult"
        case .limitResult: return "limitResult"
        case .logbook: return "logbook"
        }
    }

    private static func fileSize(_ url: URL) -> Int {
        ((try? FileManager.default.attributesOfItem(atPath: url.path))?[.size] as? Int) ?? 0
    }
}
