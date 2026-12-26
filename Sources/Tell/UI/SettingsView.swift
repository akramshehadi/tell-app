import SwiftUI

/// The three standing choices, in the Settings window (Command-comma).
struct SettingsView: View {
    let model: AppModel

    var body: some View {
        Form {
            Picker("Rounds in a Tell test", selection: Binding(
                get: { model.settings.rounds }, set: { value in model.updateSettings { $0.rounds = value } })
            ) {
                Text("12").tag(12)
                Text("24").tag(24)
            }
            .pickerStyle(.segmented)
            Toggle("Sounds", isOn: flag(\.soundsOn))
            Toggle("Discard plays that dropped a frame", isOn: flag(\.discardLatePlays))
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func flag(_ keyPath: WritableKeyPath<AppSettings, Bool>) -> Binding<Bool> {
        Binding(get: { model.settings[keyPath: keyPath] }, set: { value in model.updateSettings { $0[keyPath: keyPath] = value } })
    }
}
