import Foundation
import TellCore

struct AppSettings: Codable, Equatable {
    var rounds = 12
    var soundsOn = true
    var discardLatePlays = true
    var windowFrame: String?
    var hasLaunchedBefore = false
    /// The Bench as it was left: both specs, what moves and the kind of test. Nil until it has been saved once.
    var draft: BenchDraft?

    init() {}

    /// Every key is optional so a file from an older build still loads.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = AppSettings()
        let decoded = try c.decodeIfPresent(Int.self, forKey: .rounds) ?? defaults.rounds
        rounds = [12, 24].contains(decoded) ? decoded : defaults.rounds
        soundsOn = try c.decodeIfPresent(Bool.self, forKey: .soundsOn) ?? defaults.soundsOn
        discardLatePlays = try c.decodeIfPresent(Bool.self, forKey: .discardLatePlays) ?? defaults.discardLatePlays
        windowFrame = try c.decodeIfPresent(String.self, forKey: .windowFrame)
        hasLaunchedBefore = try c.decodeIfPresent(Bool.self, forKey: .hasLaunchedBefore) ?? defaults.hasLaunchedBefore
        draft = try? c.decodeIfPresent(BenchDraft.self, forKey: .draft)
    }
}

struct SettingsStore {
    let url: URL

    init(url: URL = AppPaths.settingsURL) {
        self.url = url
    }

    /// Defaults when the file is missing or cannot be read. A bad file is overwritten by the next save.
    func load() -> AppSettings {
        guard let data = try? Data(contentsOf: url),
              let settings = try? JSONDecoder().decode(AppSettings.self, from: data) else {
            return AppSettings()
        }
        return settings
    }

    func save(_ settings: AppSettings) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(settings).write(to: url, options: .atomic)
    }
}
