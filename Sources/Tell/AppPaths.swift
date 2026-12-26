import Foundation

enum AppPaths {
    /// `-TellDataDirectory <path>` on the command line reaches `UserDefaults.standard` under this key.
    static let overrideKey = "TellDataDirectory"

    static var dataDirectory: URL {
        if let path = UserDefaults.standard.string(forKey: overrideKey), !path.isEmpty {
            return URL(fileURLWithPath: (path as NSString).expandingTildeInPath, isDirectory: true)
        }
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        return support.appendingPathComponent("Tell", isDirectory: true)
    }

    /// Set only when the data directory is overridden, so a test run's Save panel opens inside it.
    static var overriddenDataDirectory: URL? {
        guard let path = UserDefaults.standard.string(forKey: overrideKey), !path.isEmpty else { return nil }
        return dataDirectory
    }

    static var logbookURL: URL { dataDirectory.appendingPathComponent("logbook.json") }
    static var settingsURL: URL { dataDirectory.appendingPathComponent("settings.json") }
}
