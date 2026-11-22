import Foundation

public enum Paths {
    public static let label = "com.websiteblocker.daemon"
    public static let supportDir = "/Library/Application Support/WebsiteBlocker"
    public static let stateFile = supportDir + "/state.json"
    public static let installedBinary = "/usr/local/bin/blocker"
    public static let launchDaemonPlist = "/Library/LaunchDaemons/\(label).plist"
    public static let logFile = "/var/log/website-blocker.log"
}

public enum StateStore {
    public static func load(from path: String = Paths.stateFile) -> State {
        guard let data = FileManager.default.contents(atPath: path) else { return State() }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode(State.self, from: data)) ?? State()
    }

    public static func save(_ state: State, to path: String = Paths.stateFile) throws {
        try FileManager.default.createDirectory(atPath: (path as NSString).deletingLastPathComponent,
                                                withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(state).write(to: URL(fileURLWithPath: path), options: .atomic)
        chmod(path, 0o644)
    }
}
