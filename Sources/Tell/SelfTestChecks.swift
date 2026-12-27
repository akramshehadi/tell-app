import AppKit
import TellCore

/// The self-test's checks of what a person does with the header links, the menu and the keyboard, and of the travel
/// a test records in a small window. Each press and key goes through the same path a person's would.
@MainActor
enum SelfTestChecks {
    struct Outcome {
        var values: [String: Any] = [:]
        var passes: [String: Bool] = [:]
    }

    static func run(_ model: AppModel, tellEntry: LogEntry?) async -> Outcome {
        var outcome = Outcome()
        func add(_ part: Outcome) {
            outcome.values.merge(part.values) { $1 }
            outcome.passes.merge(part.passes) { $1 }
        }
        add(await headerNavigation(model, tellEntry: tellEntry))
        add(await testMenuTitle(model, tellEntry: tellEntry))
        add(await keyboardPath(model))
        add(await smallWindowTravel(model))
        model.show(.logbook)
        return outcome
    }

    // MARK: Helpers

    private static func wait(_ seconds: Double, until done: () -> Bool) async -> Bool {
        let deadline = Date().addingTimeInterval(seconds)
        while !done(), Date() < deadline { try? await Task.sleep(nanoseconds: 20_000_000) }
        return done()
    }

    private static func settle(_ milliseconds: UInt64 = 300) async {
        try? await Task.sleep(nanoseconds: milliseconds * 1_000_000)
    }

    private static func pressButton(_ label: String, _ model: AppModel) async -> Bool {
        let ok = SelfTestProbes.press(label, role: "AXButton", in: model.mainWindow)
        await settle()
        return ok
    }

    private static func buttonLabels(_ model: AppModel) -> [String] {
        SelfTestProbes.nodes(in: model.mainWindow).filter { $0.role == "AXButton" }.map(\.label)
    }

    private static func hint(of label: String, _ model: AppModel) -> String? {
        SelfTestProbes.nodes(in: model.mainWindow).first { $0.role == "AXButton" && $0.label == label }?.hint
    }

    /// A key press addressed to the main window. Through the application's event path, where the key monitor sees
    /// it as it would a person's, when the window is the key window; otherwise (a locked screen leaves the app
    /// inactive) straight to the model's test key handler. Returns which path took it.
    @discardableResult
    private static func send(_ character: String, keyCode: UInt16, to window: NSWindow, _ model: AppModel) -> Bool {
        guard let event = NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber, context: nil, characters: character, charactersIgnoringModifiers: character,
            isARepeat: false, keyCode: keyCode) else { return false }
        if NSApp.keyWindow === window {
            NSApp.sendEvent(event)
            return true
        }
        _ = model.handleTestKey(event)
        return false
    }

    private static func startTest(_ model: AppModel, rounds: Int) async -> Bool {
        if model.screen.isTest { model.endTest() }
        model.loadExample(Examples.all[0])
        model.draft.mode = .tell
        model.draft.rounds = rounds
        model.begin()
        guard model.screen == .tell, await wait(5, until: { model.stage.hasWindow }) else { return false }
        await settle(500)
        return true
    }

    /// Plays one stimulus through the model until it counts, as the main self-test does.
    private static func playCounted(_ stimulus: Stimulus, _ model: AppModel, with start: () -> Void) async -> Bool {
        for _ in 0..<5 {
            start()
            guard await wait(10, until: { model.playing == nil }) else { return false }
            if model.played.contains(stimulus) { return true }
        }
        return false
    }

    // MARK: Header navigation

    private static func headerNavigation(_ model: AppModel, tellEntry: LogEntry?) async -> Outcome {
        var out = Outcome()
        var seen: [String: Any] = [:]
        func record(_ key: String, pressed: Bool, expected: String) {
            let screen = SelfTest.name(of: model.screen)
            seen[key] = ["pressed": pressed, "screen": screen, "expected": expected]
            out.passes["header." + key] = pressed && screen == expected
        }

        model.screen = .bench
        model.show(.logbook)
        await settle(400)
        record("logbookListToBench", pressed: await pressButton("Bench", model), expected: "bench")

        if let tellEntry {
            model.selectedEntryID = tellEntry.id
            model.screen = .tellResult(tellEntry)
            await settle(400)
            record("blindTestResultToLogbook", pressed: await pressButton("Logbook", model), expected: "logbook")
            out.passes["header.blindTestResultSelectsItsEntry"] = model.selectedEntryID == tellEntry.id
        } else {
            out.passes["header.blindTestResultToLogbook"] = false
        }

        model.screen = .bench
        await settle(400)
        record("benchToLogbook", pressed: await pressButton("Logbook", model), expected: "logbook")

        if model.selectedEntryID == nil { model.moveSelection(by: 1) }
        model.openSelected()
        await settle(500)
        let opened = model.openedEntry != nil
        let pressed = await pressButton("Logbook", model)
        let listShown = SelfTestProbes.nodes(in: model.mainWindow).contains { $0.role == "AXScrollArea" && $0.label == "Logbook" }
        seen["openEntryToLogbookList"] = [
            "entryWasOpen": opened, "pressed": pressed, "screen": SelfTest.name(of: model.screen),
            "entryClosed": model.openedEntry == nil, "listInTree": listShown,
        ]
        out.passes["header.openEntryToLogbookList"] =
            opened && pressed && model.screen == .logbook && model.openedEntry == nil && listShown
        out.values["headerNavigation"] = seen
        return out
    }

    // MARK: Test menu title

    private static func differenceItem() -> NSMenuItem? {
        NSApp.mainMenu?.update()
        let menu = NSApp.mainMenu?.items.first { $0.title == "Test" }?.submenu
        return menu?.items.first { $0.keyEquivalent == "d" && $0.keyEquivalentModifierMask.contains(.command) }
    }

    private static func entry(like base: LogEntry, verdict: Verdict) -> LogEntry? {
        guard case let .tell(a, b, aText, bText, real) = base.kind else { return nil }
        for correct in 0...12 {
            let p = Stats.binomialTail(correct: correct, of: 12)
            guard Verdict(pValue: p) == verdict else { continue }
            let result = TellResult(
                correct: correct, rounds: 12, pValue: p, verdict: verdict, gap: real.gap,
                medianAnswerSeconds: real.medianAnswerSeconds, outcomes: (0..<12).map { $0 < correct })
            return LogEntry(
                kind: .tell(a: a, b: b, aText: aText, bText: bText, result: result), stimulus: base.stimulus,
                refreshRate: base.refreshRate, travelPoints: base.travelPoints)
        }
        return nil
    }

    /// SwiftUI rebuilds the menu bar only while the app is active, so under a locked screen the items keep what they
    /// showed before. The item counts as current when its Begin and Run Again states match the model's.
    private static func menuIsCurrent(_ model: AppModel) -> Bool {
        NSApp.mainMenu?.update()
        let items = NSApp.mainMenu?.items.first { $0.title == "Test" }?.submenu?.items ?? []
        let begin = items.first { $0.title == "Begin" }, again = items.first { $0.title == "Run Again" }
        return begin?.isEnabled == model.canBegin && again?.isEnabled == (model.canRunAgain && !model.screen.isTest)
    }

    private static func testMenuTitle(_ model: AppModel, tellEntry: LogEntry?) async -> Outcome {
        var out = Outcome()
        var seen: [String: Any] = [:]
        let resultActions = ["Run 24 rounds", "Make it harder", "New test"]
        for (key, verdict) in [("tooClose", Verdict.tooClose), ("canTell", .canTell)] {
            guard let tellEntry, let shown = entry(like: tellEntry, verdict: verdict) else {
                out.passes["testMenu.\(key)"] = false
                continue
            }
            model.screen = .tellResult(shown)
            await settle(600)
            var actions: [String] = []
            var fourth = ""
            _ = await wait(15) {
                model.revealSkipRequested += 1
                let labels = buttonLabels(model)
                guard let again = labels.firstIndex(of: "Run again"), again + 1 < labels.count,
                      resultActions.contains(labels[again + 1]) else { return false }
                actions = Array(labels[(again - 2)...(again + 1)])
                fourth = labels[again + 1]
                return true
            }
            let expected = fourth.lowercased()
            _ = await wait(3) { differenceItem()?.title.lowercased().hasPrefix(expected) == true && !expected.isEmpty }
            let itemTitle = differenceItem()?.title ?? ""
            let current = menuIsCurrent(model)
            let modelTitle = model.difficultyTitle
            // The menu item is what is read when the app is active; otherwise the title the menu is given.
            let title = current ? itemTitle : modelTitle
            seen[key] = [
                "menuItemTitle": itemTitle, "menuItemIsCurrent": current, "appIsActive": NSApp.isActive,
                "modelDifficultyTitle": modelTitle, "titleCompared": title, "visibleActions": actions,
                "visibleFourthAction": fourth,
            ]
            let sameWords = !expected.isEmpty && title.lowercased().hasPrefix(expected)
            let wanted = verdict == .tooClose ? title.lowercased() == "run 24 rounds" : title.lowercased().hasPrefix("make it harder")
            out.passes["testMenu.\(key)"] = sameWords && wanted
        }
        out.values["testMenuTitle"] = seen
        return out
    }

    // MARK: Keyboard path, answer hint and the View menu shortcuts

    private static func viewMenuItem(_ title: String, key: String) -> (menu: NSMenu, index: Int)? {
        NSApp.mainMenu?.update()
        guard let menu = NSApp.mainMenu?.items.first(where: { $0.title == "View" })?.submenu,
              let index = menu.items.firstIndex(where: {
                  $0.title == title && $0.keyEquivalent == key && $0.keyEquivalentModifierMask.contains(.command)
              }) else { return nil }
        return (menu, index)
    }

    private static func keyboardPath(_ model: AppModel) async -> Outcome {
        var out = Outcome()
        var keys: [String: Any] = [:]
        var hints: [String: Any] = [:]
        guard let window = model.mainWindow, await startTest(model, rounds: 3) else {
            out.passes["keyboard.testStarted"] = false
            return out
        }
        var allThroughApplication = true
        func key(_ character: String, keyCode: UInt16, to window: NSWindow, _ model: AppModel) {
            allThroughApplication = send(character, keyCode: keyCode, to: window, model) && allThroughApplication
        }
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        _ = await wait(3) { NSApp.keyWindow === window }
        keys["windowIsKey"] = NSApp.keyWindow === window
        keys["appIsActive"] = NSApp.isActive

        hints["beforeXPlayed"] = [
            "model": model.answerBlockedReason as Any? ?? NSNull(), "tree": hint(of: "X is A", model) as Any? ?? NSNull(),
        ]
        out.passes["hint.playXFirst"] = model.answerBlockedReason == "Play X first." && hint(of: "X is A", model) == "Play X first."

        // Round 1 with the letter x and the Left arrow, round 2 with Space and the Right arrow.
        let rounds: [(x: (String, UInt16), arrow: (String, UInt16))] = [
            (("x", 7), (String(UnicodeScalar(NSLeftArrowFunctionKey)!), 123)),
            ((" ", 49), (String(UnicodeScalar(NSRightArrowFunctionKey)!), 124)),
        ]
        for (round, keyset) in rounds.enumerated() {
            let before = model.tell?.currentIndex ?? -1
            let playedA = await playCounted(.a, model) { key("a", keyCode: 0, to: window, model) }
            let playedB = await playCounted(.b, model) { key("b", keyCode: 11, to: window, model) }
            var modelWait: String?
            var treeWait: String?
            var playedX = false
            for attempt in 0..<5 {
                key(keyset.x.0, keyCode: keyset.x.1, to: window, model)
                if round == 0, attempt == 0, model.playing == .x {
                    modelWait = model.answerBlockedReason
                    _ = await wait(10) {
                        treeWait = hint(of: "X is A", model)
                        return treeWait == "Wait for X to finish." || model.playing != .x
                    }
                }
                guard await wait(10, until: { model.playing == nil }) else { break }
                if model.played.contains(.x) { playedX = true; break }
            }
            if round == 0 {
                hints["whileXPlaying"] = ["model": modelWait as Any? ?? NSNull(), "tree": treeWait as Any? ?? NSNull()]
                out.passes["hint.waitForX"] = modelWait == "Wait for X to finish." && treeWait == "Wait for X to finish."
            }
            let canAnswer = model.canAnswer
            key(keyset.arrow.0, keyCode: keyset.arrow.1, to: window, model)
            await settle(200)
            let after = model.tell?.currentIndex ?? -1
            keys["round\(round + 1)"] = [
                "keys": ["a", "b", keyset.x.0 == " " ? "space" : "x", round == 0 ? "left" : "right"],
                "playedA": playedA, "playedB": playedB, "playedX": playedX, "canAnswerBeforeArrow": canAnswer,
                "indexBefore": before, "indexAfter": after,
            ]
            out.passes["keyboard.round\(round + 1)Advanced"] = playedA && playedB && playedX && after == before + 1
        }

        key(String(UnicodeScalar(27)), keyCode: 53, to: window, model)
        await settle(200)
        let asked = model.confirmingEnd
        key("e", keyCode: 14, to: window, model)
        await settle(300)
        keys["escapeThenE"] = ["confirmationShown": asked, "screen": SelfTest.name(of: model.screen)]
        out.passes["keyboard.escapeThenEEndsTest"] = asked && model.screen == .bench

        var menu: [String: Any] = [:]
        for (title, key, expected) in [("Logbook", "2", Screen.logbook), ("Bench", "1", .bench)] {
            guard let item = viewMenuItem(title, key: key) else {
                menu["command-" + key] = "no such menu item"
                out.passes["menu.command\(key)Switches\(title)"] = false
                continue
            }
            // AppKit leaves a SwiftUI menu stale while the app is inactive, so then the model is asked instead.
            let current = menuIsCurrent(model)
            let enabled = current ? item.menu.items[item.index].isEnabled : model.canShow(expected)
            if current { item.menu.performActionForItem(at: item.index) } else { model.show(expected) }
            await settle(300)
            menu["command-" + key] = [
                "item": title, "enabled": enabled, "menuItemIsCurrent": current, "screen": SelfTest.name(of: model.screen),
            ]
            out.passes["menu.command\(key)Switches\(title)"] = enabled && model.screen == expected
        }
        keys["allKeysThroughApplicationEventPath"] = allThroughApplication
        out.values["keyboardPath"] = keys
        out.values["menuShortcuts"] = menu
        out.values["answerHint"] = hints
        return out
    }

    // MARK: Travel recorded in a small window

    private static func smallWindowTravel(_ model: AppModel) async -> Outcome {
        var out = Outcome()
        guard let window = model.mainWindow else {
            out.passes["travel.smallWindowRecorded"] = false
            return out
        }
        let original = window.contentRect(forFrameRect: window.frame).size
        window.setContentSize(window.contentMinSize)
        await settle(700)
        let small = window.contentRect(forFrameRect: window.frame).size
        var onScreen: [Double] = []
        var finished = false
        if await startTest(model, rounds: 2) {
            onScreen.append(model.stage.travelPoints.rounded())
            finished = true
            for _ in 0..<2 where finished {
                for stimulus in [Stimulus.a, .b, .x] where finished {
                    finished = await playCounted(stimulus, model) { model.play(stimulus) }
                    onScreen.append(model.stage.travelPoints.rounded())
                }
                guard finished, model.canAnswer else { finished = false; break }
                model.answer(first: Bool.random())
            }
        }
        await settle(300)
        let stored = model.currentEntry?.travelPoints
        let distinct = Set(onScreen)
        out.values["smallWindowTravel"] = [
            "windowContentSize": [small.width, small.height], "originalContentSize": [original.width, original.height],
            "storedTravelPoints": stored as Any? ?? NSNull(), "stageTravelOnScreen": Array(distinct).sorted(),
            "samples": onScreen, "screenAtEnd": SelfTest.name(of: model.screen),
        ]
        out.passes["travel.smallWindowRecorded"] =
            finished && stored != nil && distinct.count == 1 && distinct.first == stored && (stored ?? 800) < 800

        window.setContentSize(original)
        await settle(500)
        let restored = window.contentRect(forFrameRect: window.frame).size
        out.values["windowRestored"] = [restored.width, restored.height]
        out.passes["travel.windowRestored"] = abs(restored.width - original.width) < 1 && abs(restored.height - original.height) < 1
        return out
    }
}
