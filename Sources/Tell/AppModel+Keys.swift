import AppKit

/// The keys that have no menu key equivalent to carry them, and the plain-letter and arrow keys the Test menu
/// only displays. A local monitor sees them before the menu does, so each is handled once.
extension AppModel {
    func installKeyMonitor() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            MainActor.assumeIsolated { self?.handle(event) ?? false } ? nil : event
        }
    }

    /// True when the event was used. Text editing, sheets, other windows and every command shortcut are left alone.
    private func handle(_ event: NSEvent) -> Bool {
        let window = NSApp.keyWindow
        guard let window, window === mainWindow, window.attachedSheet == nil, NSApp.modalWindow == nil else { return false }
        guard !(window.firstResponder is NSTextView),
              event.modifierFlags.intersection([.command, .control, .option, .shift]).isEmpty else { return false }
        if screen.isTest { return handleTestKey(event) }
        if screen == .logbook { return handleLogbookKey(event) }
        guard revealRunning, screen.isResult else { return false }
        revealSkipRequested += 1
        return true
    }

    private func handleLogbookKey(_ event: NSEvent) -> Bool {
        switch event.keyCode {
        case 126: moveSelection(by: -1)
        case 125: moveSelection(by: 1)
        case 53 where canCloseEntry: closeEntry()
        case 51, 117: deleteSelected()
        default:
            // A replay in an opened entry is skipped by any other key, as on a result screen.
            guard revealRunning, openedEntry != nil else { return false }
            revealSkipRequested += 1
        }
        return true
    }

    func handleTestKey(_ event: NSEvent) -> Bool {
        let key = event.charactersIgnoringModifiers?.lowercased()
        if confirmingEnd {
            switch (event.keyCode, key) {
            case (53, _), (36, _), (76, _): keepGoing()
            case (_, "e"?): endTest()
            default: break
            }
            return true
        }
        switch (event.keyCode, key) {
        case (53, _): askToEnd()
        case (123, _): if !event.isARepeat { answer(first: true) }
        case (124, _): if !event.isARepeat { answer(first: false) }
        case (_, "a"?): if !event.isARepeat { play(.a) }
        case (_, "b"?): if !event.isARepeat { play(.b) }
        case (_, let character?) where screen == .tell && (character == " " || character == "x"): if !event.isARepeat { play(.x) }
        default: return false
        }
        return true
    }
}
