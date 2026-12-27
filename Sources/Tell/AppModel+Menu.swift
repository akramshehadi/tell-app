import AppKit
import TellCore

/// Everything the menu bar asks of the model that the screens do not already need.
extension AppModel {
    /// The undo manager text editing and Logbook deletes share: the first responder's, which is the window's.
    var undoManager: UndoManager? {
        let window = NSApp.keyWindow ?? mainWindow
        return window?.firstResponder?.undoManager ?? window?.undoManager
    }

    func observeUndoManagers() {
        for name in [Notification.Name.NSUndoManagerDidCloseUndoGroup, .NSUndoManagerDidUndoChange, .NSUndoManagerDidRedoChange] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.undoRevision += 1 }
            }
        }
    }

    /// In a Tell test the step back is the model's own. Elsewhere it is whatever the window's undo manager holds.
    var canUndo: Bool {
        _ = undoRevision
        switch screen {
        case .tell: return canUndoAnswer
        case .limit: return false
        default: return undoManager?.canUndo ?? false
        }
    }

    var undoTitle: String {
        _ = undoRevision
        if screen == .tell { return "Undo Answer" }
        return undoManager.map { $0.canUndo ? $0.undoMenuItemTitle : "Undo" } ?? "Undo"
    }

    func undo() {
        guard canUndo else { return }
        if screen == .tell { undoAnswer() } else { undoManager?.undo() }
    }

    var canRedo: Bool {
        _ = undoRevision
        return !screen.isTest && (undoManager?.canRedo ?? false)
    }

    var redoTitle: String {
        _ = undoRevision
        return undoManager.map { $0.canRedo ? $0.redoMenuItemTitle : "Redo" } ?? "Redo"
    }

    func redo() {
        guard canRedo else { return }
        undoManager?.redo()
    }

    // MARK: Difficulty

    private var onResult: Bool { screen.isResult || openedEntry != nil }

    /// Make It Harder after a clear verdict, Run 24 Rounds after "too close": both are the Cmd-D action.
    var canAdjustDifficulty: Bool { onResult && (canMakeHarder || canRun24) }

    /// Named for the action the result shows, so a "too close" test already at 24 rounds still reads Run 24 Rounds, dimmed.
    var difficultyTitle: String {
        if let entry = currentEntry, case let .tell(_, _, _, _, result) = entry.kind, result.verdict == .tooClose {
            return "Run 24 Rounds"
        }
        return "Make It Harder (Halves the Difference)"
    }

    func adjustDifficulty() {
        guard canAdjustDifficulty else { return }
        if canRun24 { run24() } else { makeHarder() }
    }

    // MARK: Speech

    /// Said by VoiceOver at once and not at all by anything else.
    func announce(_ text: String) {
        guard let window = mainWindow ?? NSApp.keyWindow else { return }
        NSAccessibility.post(
            element: window, notification: .announcementRequested,
            userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }
}
