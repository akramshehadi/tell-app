import AppKit
import SwiftUI
import TellCore

/// The menu bar. Every item calls a model intent and is disabled by the model's own `can` flag. The plain-letter
/// and arrow keys of the Test menu are carried by the key monitor alone: giving those items key equivalents would take letters away from the text fields.
struct TellCommands: Commands {
    let model: AppModel

    var body: some Commands {
        FileMenuCommands(model: model)
        EditMenuCommands(model: model)
        ViewMenuCommands(model: model)
        TestMenuCommands(model: model)
        HelpMenuCommands()
    }
}

struct FileMenuCommands: Commands {
    let model: AppModel

    var body: some Commands {
        CommandGroup(replacing: .appInfo) {
            Button("About Tell", action: Self.showAbout)
        }
        CommandGroup(replacing: .newItem) {
            Button("New Test", action: model.newTest)
                .keyboardShortcut("n").disabled(!model.canNewTest)
            Menu("Examples") {
                ForEach(Examples.all) { example in
                    Button(example.name) { model.loadExample(example) }.disabled(!model.canLoadExample(example))
                }
            }
            Divider()
            Button("Save Card\u{2026}", action: model.saveCard)
                .keyboardShortcut("s").disabled(!model.canSaveCard)
            Button("Close") { NSApp.keyWindow?.performClose(nil) }
                .keyboardShortcut("w")
        }
        CommandGroup(replacing: .saveItem) {}
    }

    @MainActor private static func showAbout() {
        let credits = NSAttributedString(
            string: "A blind test for motion.",
            attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.labelColor])
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
    }
}

struct EditMenuCommands: Commands {
    let model: AppModel

    var body: some Commands {
        CommandGroup(replacing: .undoRedo) {
            Button(model.undoTitle, action: model.undo)
                .keyboardShortcut("z").disabled(!model.canUndo)
            Button(model.redoTitle, action: model.redo)
                .keyboardShortcut("z", modifiers: [.command, .shift]).disabled(!model.canRedo)
        }
        CommandGroup(replacing: .textEditing) {}
        CommandGroup(replacing: .textFormatting) {}
        CommandGroup(after: .pasteboard) {
            Divider()
            Button("Copy Result", action: model.copyResult)
                .keyboardShortcut("c", modifiers: [.command, .shift]).disabled(!model.canCopyResult)
        }
    }
}

struct ViewMenuCommands: Commands {
    let model: AppModel

    var body: some Commands {
        CommandGroup(replacing: .toolbar) {
            Button("Bench") { model.show(.bench) }
                .keyboardShortcut("1").disabled(!model.canShow(.bench))
            Button("Logbook") { model.show(.logbook) }
                .keyboardShortcut("2").disabled(!model.canShow(.logbook))
        }
        CommandGroup(replacing: .sidebar) {}
    }
}

struct HelpMenuCommands: Commands {
    var body: some Commands {
        CommandGroup(replacing: .help) {
            Button("Tell Help") { HelpWindow.shared.show() }
                .keyboardShortcut("?", modifiers: .command)
        }
    }
}

struct TestMenuCommands: Commands {
    let model: AppModel

    var body: some Commands {
        CommandMenu("Test") {
            Button("Begin", action: model.begin)
                .keyboardShortcut(.return, modifiers: .command).disabled(!model.canBegin)
            Divider()
            Button("Play A") { model.play(.a) }
                .disabled(!model.canPlay(.a))
            Button("Play B") { model.play(.b) }
                .disabled(!model.canPlay(.b))
            Button("Play X") { model.play(.x) }
                .disabled(!model.canPlay(.x))
            Divider()
            Button("Answer A") { model.answer(first: true) }
                .disabled(!model.canAnswer)
            Button("Answer B") { model.answer(first: false) }
                .disabled(!model.canAnswer)
            Button("End Test", action: model.askToEnd)
                .keyboardShortcut(".").disabled(!model.canEndTest)
            Divider()
            Button("Replay Reveal", action: model.replayReveal)
                .keyboardShortcut("r").disabled(!model.canReplayReveal)
            Button("Run Again", action: model.runAgain)
                .keyboardShortcut("r", modifiers: [.command, .shift]).disabled(!model.canRunAgain || model.screen.isTest)
            Button(model.difficultyTitle, action: model.adjustDifficulty)
                .keyboardShortcut("d").disabled(!model.canAdjustDifficulty)
        }
    }
}
