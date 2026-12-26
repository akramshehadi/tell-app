import AppKit
import SwiftUI
import TellCore

/// Save Card: the result on paper as a PNG, written wherever the user chooses.
extension AppModel {
    var canSaveCard: Bool { currentEntry != nil && !cardPanelOpen && (mainWindow != nil || isPosed) }

    func saveCard() {
        guard canSaveCard, let entry = currentEntry, let window = mainWindow else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = LogText.cardFileName(for: entry)
        panel.canCreateDirectories = true
        if let directory = AppPaths.overriddenDataDirectory { panel.directoryURL = directory }
        panel.title = "Save Card"
        cardPanelOpen = true
        panel.beginSheetModal(for: window) { [weak self] response in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.cardPanelOpen = false
                guard response == .OK, let url = panel.url else { return }
                self.writeCard(entry, to: url, in: window)
            }
        }
    }

    /// Renders and writes; a failure is shown with the system's own reason. Returns whether the file was written.
    @discardableResult
    func writeCard(_ entry: LogEntry, to url: URL, in window: NSWindow? = nil) -> Bool {
        do {
            try CardRenderer.png(for: entry).write(to: url, options: .atomic)
            return true
        } catch {
            let alert = NSAlert(error: error)
            alert.messageText = "The card could not be saved."
            alert.informativeText = error.localizedDescription
            if let window { alert.beginSheetModal(for: window) } else { alert.runModal() }
            return false
        }
    }
}

enum CardRenderer {
    enum Failure: LocalizedError {
        case render
        var errorDescription: String? { "The picture could not be drawn." }
    }

    /// 2x, so the card is 2400 x 1500 pixels.
    @MainActor static func png(for entry: LogEntry) throws -> Data {
        let renderer = ImageRenderer(content: CardView(entry: entry))
        renderer.scale = 2
        renderer.proposedSize = ProposedViewSize(CardView.size)
        guard let image = renderer.cgImage else { throw Failure.render }
        let rep = NSBitmapImageRep(cgImage: image)
        guard let data = rep.representation(using: .png, properties: [:]) else { throw Failure.render }
        return data
    }
}
