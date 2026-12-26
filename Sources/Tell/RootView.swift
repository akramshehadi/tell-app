// TEMPORARY. This file is the part the designed screens replace. It is honest but plain: just enough
// controls to drive every intent on `AppModel` so the engine can be run and checked. Do not build on it.

import AppKit
import SwiftUI
import TellCore

struct RootView: View {
    @Bindable var model: AppModel
    @Environment(\.undoManager) private var undoManager
    @State private var confirmingEnd = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.headline)
            if let banner = model.banner {
                HStack {
                    Text(banner)
                    if model.canRetrySave { Button("Try Again") { model.retrySave() } }
                    Button("Dismiss") { model.banner = nil }
                }
            }
            switch model.screen {
            case .bench: bench
            case .tell, .limit: test
            case .tellResult, .limitResult: result
            case .logbook: logbook
            }
            StageRepresentable(controller: model.stage)
                .frame(height: 260)
                .overlay(alignment: .bottomTrailing) {
                    Text(model.stage.refreshRate.map { "\(Int($0.rounded())) Hz" } ?? "Refresh rate unknown").padding(6)
                }
        }
        .padding(16)
        .onAppear { model.syncStage() }
        .onChange(of: model.draft.stimulus) { model.syncStage() }
        .confirmationDialog("End this test? Answers so far are discarded.", isPresented: $confirmingEnd) {
            Button("End Test", role: .destructive) { model.endTest() }
        }
    }

    private var title: String {
        switch model.screen {
        case .bench: return "Bench"
        case .tell: return "Tell test, round \((model.tell?.currentIndex ?? 0) + 1) of \(model.tell?.rounds ?? 0)"
        case .limit: return "Limit test, round \((model.limit?.trials.count ?? 0)), reversal \(model.limit?.reversals ?? 0) of 8"
        case .tellResult: return "Tell result"
        case .limitResult: return "Limit result"
        case .logbook: return "Logbook"
        }
    }

    private var bench: some View {
        VStack(alignment: .leading, spacing: 8) {
            if model.isFirstLaunch { Text("You will see A, B and an unlabelled X. Say which one X was.") }
            specField("A", text: $model.draft.aText, parsed: model.draft.a, field: .a)
            if model.draft.mode == .tell {
                specField("B", text: $model.draft.bText, parsed: model.draft.b, field: .b)
            } else {
                Picker("Dimension", selection: $model.draft.limitDimension) {
                    Text("Duration").tag(LimitDimension.duration)
                    Text("Bounce").tag(LimitDimension.bounce)
                }.pickerStyle(.segmented)
            }
            HStack {
                Picker("Test", selection: $model.draft.mode) {
                    Text("Tell").tag(TestMode.tell)
                    Text("Limit").tag(TestMode.limit)
                }
                Picker("Stimulus", selection: $model.draft.stimulus) {
                    ForEach(StimulusKind.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                }
                Picker("Rounds", selection: roundsBinding) {
                    Text("12").tag(12)
                    Text("24").tag(24)
                }
                Menu("Examples") {
                    ForEach(Examples.all) { example in Button(example.name) { model.loadExample(example) } }
                }
            }
            HStack {
                Toggle("Sounds", isOn: settingBinding(\.soundsOn))
                Toggle("Discard late plays", isOn: settingBinding(\.discardLatePlays))
            }
            if model.belowDisplayResolution { Text("On this display the two never differ by a full pixel.") }
            HStack {
                Button("Begin") { model.begin() }.keyboardShortcut(.defaultAction).disabled(!model.canBegin)
                if case let .blocked(reason) = model.draft.readiness { Text(reason) }
                Button("Logbook") { model.show(.logbook) }.disabled(!model.canShow(.logbook))
            }
        }
    }

    private var roundsBinding: Binding<Int> {
        Binding(get: { model.draft.rounds }, set: { value in
            model.draft.rounds = value
            model.updateSettings { $0.rounds = value }
        })
    }

    private func settingBinding(_ keyPath: WritableKeyPath<AppSettings, Bool>) -> Binding<Bool> {
        Binding(get: { model.settings[keyPath: keyPath] }, set: { value in model.updateSettings { $0[keyPath: keyPath] = value } })
    }

    private func specField(
        _ name: String, text: Binding<String>, parsed: Result<ParsedSpec, SpecParseError>, field: BenchDraft.Field
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                TextField(name, text: text).font(.body.monospaced())
                Button("Paste into \(name)") {
                    model.draft.paste(NSPasteboard.general.string(forType: .string) ?? "", into: field)
                }
            }
            switch parsed {
            case let .success(spec): Text(spec.spec.summary + (spec.note.map { ". \($0)" } ?? ""))
            case let .failure(error): Text(error.message + (error.suggestion.map { " \($0)" } ?? ""))
            }
        }
    }

    private var test: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button("Play A") { model.play(.a) }.disabled(!model.canPlay(.a))
                Button("Play B") { model.play(.b) }.disabled(!model.canPlay(.b))
                if model.screen == .tell { Button("Play X") { model.play(.x) }.disabled(!model.canPlay(.x)) }
            }
            HStack {
                let limit = model.screen == .limit
                Button(limit ? "A was more" : "X is A") { model.answer(first: true) }.disabled(!model.canAnswer)
                Button(limit ? "B was more" : "X is B") { model.answer(first: false) }.disabled(!model.canAnswer)
                Button("Step Back") { model.undoAnswer() }.disabled(!model.canUndoAnswer)
                Button("End Test") { confirmingEnd = true }.disabled(!model.canEndTest)
            }
            Text(model.answerBlockedReason ?? " ")
            Text(model.notice ?? " ")
        }
    }

    private var result: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(model.resultText ?? "").font(.body.monospaced())
            actions
        }
    }

    private var actions: some View {
        HStack {
            Button("Copy Result") { model.copyResult() }.disabled(!model.canCopyResult)
            Button("Replay Reveal") { model.replayReveal() }.disabled(!model.canReplayReveal)
            Button("Run Again") { model.runAgain() }.disabled(!model.canRunAgain)
            Button("Run 24 rounds") { model.run24() }.disabled(!model.canRun24)
            Button("Make It Harder") { model.makeHarder() }.disabled(!model.canMakeHarder)
            Button("New Test") { model.newTest() }.disabled(!model.canNewTest)
        }
    }

    private var logbook: some View {
        VStack(alignment: .leading, spacing: 8) {
            if model.logbook.entries.isEmpty {
                Text("No tests yet. Finished tests are kept here, on this Mac.")
            } else {
                List(selection: $model.selectedEntryID) {
                    ForEach(model.logbook.entries) { entry in
                        Text(entry.date.formatted(date: .abbreviated, time: .shortened) + "  " + summary(of: entry)).tag(entry.id)
                    }
                    .onDelete { offsets in
                        for index in offsets { model.delete(entryID: model.logbook.entries[index].id, undoManager: undoManager) }
                    }
                }
                .frame(height: 160)
                .onDeleteCommand {
                    if let id = model.selectedEntryID { model.delete(entryID: id, undoManager: undoManager) }
                }
                Text(model.resultText ?? "Select an entry.").font(.body.monospaced())
            }
            actions
        }
    }

    private func summary(of entry: LogEntry) -> String {
        switch entry.kind {
        case let .tell(_, _, _, _, result): return "\(result.correct) of \(result.rounds), p = \(Stats.formatP(result.pValue))"
        case let .limit(_, _, result): return "limit, \(result.dimension.rawValue), \(result.threshold)"
        }
    }
}
