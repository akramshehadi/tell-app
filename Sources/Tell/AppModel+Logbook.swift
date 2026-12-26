import AppKit
import TellCore

extension AppModel {
    var selectedEntry: LogEntry? { logbook.entries.first { $0.id == selectedEntryID } }

    func canOpen(entry: LogEntry) -> Bool { !screen.isTest && logbook.entries.contains { $0.id == entry.id } }

    /// Shows the entry's plate or staircase again, in the Logbook, finished at once.
    func open(entry: LogEntry) {
        guard canOpen(entry: entry) else { return }
        selectedEntryID = entry.id
        openedEntry = entry
        screen = .logbook
        revealAnimates = false
        revealToken += 1
    }

    var canOpenSelected: Bool { screen == .logbook && openedEntry == nil && selectedEntry != nil }

    func openSelected() {
        guard canOpenSelected, let entry = selectedEntry else { return }
        open(entry: entry)
    }

    var canCloseEntry: Bool { screen == .logbook && openedEntry != nil }

    /// Back to the list with the same row selected.
    func closeEntry() {
        guard canCloseEntry else { return }
        openedEntry = nil
    }

    func canMoveSelection(by step: Int) -> Bool {
        guard screen == .logbook, openedEntry == nil, !logbook.entries.isEmpty else { return false }
        guard let index = logbook.entries.firstIndex(where: { $0.id == selectedEntryID }) else { return true }
        return logbook.entries.indices.contains(index + step)
    }

    /// Up is -1, Down is +1. With nothing selected either key lands on the first row.
    func moveSelection(by step: Int) {
        guard canMoveSelection(by: step) else { return }
        let entries = logbook.entries
        guard let index = entries.firstIndex(where: { $0.id == selectedEntryID }) else {
            selectedEntryID = entries.first?.id
            return
        }
        selectedEntryID = entries[index + step].id
    }

    // MARK: Delete

    func canDelete(entryID: UUID) -> Bool {
        screen == .logbook && openedEntry == nil && !logbook.isFromNewerVersion && logbook.entries.contains { $0.id == entryID }
    }

    var canDeleteSelected: Bool { selectedEntryID.map(canDelete(entryID:)) ?? false }

    func deleteSelected() {
        guard let id = selectedEntryID else { return }
        delete(entryID: id)
    }

    /// Removes the entry, selects the row that takes its place and registers the undo on the window.
    func delete(entryID: UUID) {
        guard canDelete(entryID: entryID) else { return }
        remove(entryID)
    }

    private func remove(_ entryID: UUID) {
        guard let index = logbook.entries.firstIndex(where: { $0.id == entryID }),
              let removed = logbook.remove(id: entryID) else { return }
        let entries = logbook.entries
        if selectedEntryID == entryID { selectedEntryID = entries.isEmpty ? nil : entries[min(index, entries.count - 1)].id }
        persistLogbook()
        registerRestore(of: removed)
    }

    /// Registering the opposite inside each undo is what makes redo work.
    private func registerRestore(of entry: LogEntry) {
        guard let manager = undoManager else { return }
        manager.registerUndo(withTarget: self) { model in
            MainActor.assumeIsolated { model.restore(entry) }
        }
        manager.setActionName("Delete Entry")
    }

    private func restore(_ entry: LogEntry) {
        logbook.insert(entry)
        selectedEntryID = entry.id
        persistLogbook()
        guard let manager = undoManager else { return }
        manager.registerUndo(withTarget: self) { model in
            MainActor.assumeIsolated { model.remove(entry.id) }
        }
        manager.setActionName("Delete Entry")
    }
}
