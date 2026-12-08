import BlockerCore
import Foundation

// MARK: - Helpers

/// Language comes from the saved state; English until the user picks one at install.
var t = Localizer(StateStore.load().language ?? .en)

func fail(_ message: String) -> Never {
    FileHandle.standardError.write((t(.errorPrefix) + message + "\n").data(using: .utf8)!)
    exit(1)
}

func run(_ path: String, _ args: [String]) -> Int32 {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: path)
    p.arguments = args
    p.standardOutput = FileHandle.nullDevice
    p.standardError = FileHandle.nullDevice
    do { try p.run() } catch { return -1 }
    p.waitUntilExit()
    return p.terminationStatus
}

var selfPath: String {
    Bundle.main.executablePath ?? CommandLine.arguments[0]
}

/// Re-runs this command through sudo when it needs to write root-owned files.
func requireRoot() {
    guard geteuid() != 0 else { return }
    let args = ["sudo", selfPath] + CommandLine.arguments.dropFirst()
    let cArgs = args.map { strdup($0) } + [nil]
    execv("/usr/bin/sudo", cArgs)
    fail(t(.sudoFailed))
}

func save(_ state: State) {
    do { try StateStore.save(state) } catch { fail(t(.saveFailed, "\(error)")) }
}

/// Writes our section of /etc/hosts. Returns true when the file changed.
@discardableResult
func applyHosts(_ domains: [String]) -> Bool {
    let current = (try? String(contentsOfFile: HostsFile.path, encoding: .utf8)) ?? ""
    let desired = HostsFile.render(original: current, domains: domains)
    guard desired != current else { return false }
    do {
        try desired.write(toFile: HostsFile.path, atomically: true, encoding: .utf8)
        chmod(HostsFile.path, 0o644)
    } catch {
        FileHandle.standardError.write((t(.hostsWriteFailed, "\(error)") + "\n").data(using: .utf8)!)
        return false
    }
    _ = run("/usr/bin/dscacheutil", ["-flushcache"])
    _ = run("/usr/bin/killall", ["-HUP", "mDNSResponder"])
    return true
}

func prompt(_ text: String) -> String {
    print(text, terminator: "")
    fflush(stdout)
    return readLine() ?? ""
}

/// Reads the challenge one keystroke at a time. Wrong keys beep and are ignored, so a
/// typo never forces a restart. Pasting arrives as many bytes in a single read, so it
/// is rejected.
func readTyped(_ challenge: String) -> String? {
    var original = termios()
    tcgetattr(STDIN_FILENO, &original)
    var raw = original
    raw.c_lflag &= ~tcflag_t(ICANON | ECHO)
    tcsetattr(STDIN_FILENO, TCSANOW, &raw)
    defer { tcsetattr(STDIN_FILENO, TCSANOW, &original); print("") }

    var typed = ""
    var buf = [UInt8](repeating: 0, count: 256)
    while true {
        let n = read(STDIN_FILENO, &buf, buf.count)
        if n <= 0 { return nil }
        if n > 3 {
            print("\n" + t(.pasteDetected))
            return nil
        }
        for byte in buf[0..<n] {
            switch byte {
            case 10, 13: return typed
            case 127, 8:
                if !typed.isEmpty {
                    if typed.count % 5 == 0 { print("\u{8}", terminator: "") }
                    typed.removeLast()
                    print("\u{8} \u{8}", terminator: "")
                }
            case 3: return nil
            case 32: break
            case 33...126:
                let ch = Character(UnicodeScalar(byte))
                guard Challenge.accepts(ch, at: typed.count, of: challenge) else {
                    print("\u{7}", terminator: "")
                    break
                }
                typed.append(ch)
                print(String(ch), terminator: "")
                if typed.count == challenge.count { fflush(stdout); return typed }
                if typed.count % 5 == 0 { print(" ", terminator: "") }
            default: break
            }
        }
        fflush(stdout)
    }
}

let cooldownMinutes = Int(Rules.cooldown / 60)
let windowMinutes = Int(Rules.confirmWindow / 60)

// MARK: - Commands

func printHelp() {
    print(t(.help, cooldownMinutes, Rules.maxPauseMinutes))
}

func cmdAdd(_ args: [String]) {
    requireRoot()
    var domains: [String] = []
    var i = 0
    while i < args.count {
        if args[i] == "--preset" {
            guard i + 1 < args.count, let preset = Presets.all.first(where: { $0.id == args[i + 1] }) else {
                fail(t(.invalidPreset, Presets.all.map(\.id).joined(separator: ", ")))
            }
            domains += preset.domains
            i += 2
        } else {
            guard let d = Domain.normalize(args[i]) else { fail(t(.invalidSite, args[i])) }
            domains.append(d)
            i += 1
        }
    }
    guard !domains.isEmpty else { fail(t(.addUsage)) }
    var state = StateStore.load()
    let added = state.add(domains)
    save(state)
    applyHosts(state.activeDomains())
    print(added.isEmpty ? t(.allAlready) : t(.added, added.joined(separator: ", ")))
}

func cmdList() {
    let state = StateStore.load()
    if state.domains.isEmpty { print(t(.listEmpty)); return }
    state.domains.forEach { print($0) }
}

func cmdPresets() {
    for p in Presets.all {
        print("\(p.id) (\(t(p.nameKey))): " + p.domains.joined(separator: ", "))
    }
}

func cmdStatus() {
    let state = StateStore.load()
    let installed = FileManager.default.fileExists(atPath: Paths.launchDaemonPlist)
    print(installed ? t(.serviceInstalled) : t(.serviceNotInstalled))
    print(t(.blockedCount, state.domains.count))
    if let until = state.pausedUntil, state.isPaused() {
        print(t(.pausedStatus, formatDuration(until.timeIntervalSinceNow)))
    } else {
        print(t(.blockingOn))
    }
    if let pending = state.pending {
        print(t(.pendingRequest, pending.action.describe(t)))
        switch state.phase() {
        case .waiting(let r): print(t(.pendingWait, formatDuration(r)))
        case .ready: print(t(.pendingReady, formatDuration(pending.expiresAt.timeIntervalSinceNow)))
        case .expired: print(t(.pendingExpired))
        case nil: break
        }
    }
    print(t(.languageSet, (state.language ?? .en).nativeName))
}

func startRequest(_ action: Action) {
    requireRoot()
    var state = StateStore.load()
    if let pending = state.pending, state.phase() != .expired {
        fail(t(.alreadyPending, pending.action.describe(t)))
    }
    print(t(.requestLabel, action.describe(t)))
    print(t(.reasonPrompt, Rules.minReasonLength))
    let reason = prompt("> ").trimmingCharacters(in: .whitespacesAndNewlines)
    guard reason.count >= Rules.minReasonLength else { fail(t(.reasonTooShort)) }
    state.request(action, reason: reason)
    save(state)
    print(t(.requestOpened, cooldownMinutes, windowMinutes))
    waitForCooldown()
}

/// Stays in the terminal during the cooldown, printing the remaining time every
/// 5 minutes, then rings the bell and moves straight on to the confirmation.
func waitForCooldown() {
    let state = StateStore.load()
    guard let pending = state.pending else { fail(t(.noPending)) }
    switch state.phase() {
    case .expired: fail(t(.expiredRestart))
    case .ready: break
    case .waiting(let remaining):
        print("\n" + t(.countdown, formatDuration(remaining)))
        while true {
            let left = pending.unlocksAt.timeIntervalSinceNow
            if left <= 0 { break }
            let mark = Rules.nextReminder(remaining: left)
            Thread.sleep(forTimeInterval: left - mark)
            if mark > 0 { print(t(.minutesLeft, Int(mark / 60))) }
            fflush(stdout)
        }
        print("\u{7}\n" + t(.cooldownDone, windowMinutes))
    case nil: fail(t(.noPending))
    }
    cmdConfirm()
}

func cmdPause(_ args: [String]) {
    let minutes = args.first.flatMap(Int.init) ?? 15
    guard (1...Rules.maxPauseMinutes).contains(minutes) else {
        fail(t(.pauseRange, Rules.maxPauseMinutes))
    }
    startRequest(.pause(minutes: minutes))
}

func cmdRemove(_ args: [String]) {
    guard let raw = args.first, let d = Domain.normalize(raw) else { fail(t(.removeUsage)) }
    guard StateStore.load().domains.contains(d) else { fail(t(.notOnList, d)) }
    startRequest(.remove(domain: d))
}

func cmdCancel() {
    requireRoot()
    var state = StateStore.load()
    guard state.pending != nil else { print(t(.noPending)); return }
    state.pending = nil
    save(state)
    print(t(.cancelled))
}

func cmdConfirm() {
    requireRoot()
    var state = StateStore.load()
    guard let pending = state.pending else { fail(t(.noPending)) }
    switch state.phase() {
    case .waiting(let r): fail(t(.tooEarly, formatDuration(r)))
    case .expired:
        state.pending = nil
        save(state)
        fail(t(.expiredRestart))
    default: break
    }
    print(t(.requestLabel, pending.action.describe(t)))
    print(t(.yourReason, pending.reason))
    print(t(.typeChallenge))
    print(Challenge.grouped(pending.challenge) + "\n")
    guard let typed = readTyped(pending.challenge) else { fail(t(.aborted)) }

    switch state.confirm(typed: typed) {
    case .applied(let action):
        save(state)
        switch action {
        case .uninstall:
            uninstallEverything()
            print(t(.uninstalled))
        case .pause:
            applyHosts(state.activeDomains())
            print(t(.pausedDone, formatDuration(state.pausedUntil!.timeIntervalSinceNow)))
        case .remove(let d):
            applyHosts(state.activeDomains())
            print(t(.removedDone, d))
        }
    case .wrongText: fail(t(.wrongText))
    case .tooEarly(let r): fail(t(.tooEarly, formatDuration(r)))
    case .expired: save(state); fail(t(.expiredRestart))
    case .noRequest: fail(t(.noPending))
    }
}

func chooseLanguage() -> Language {
    print("")
    for (i, l) in Language.allCases.enumerated() {
        print("  \(i + 1)) \(l.nativeName) [\(l.rawValue)]")
    }
    while true {
        let answer = prompt(t(.chooseLanguage) + " ").trimmingCharacters(in: .whitespaces)
        if answer.isEmpty { return t.language }
        if let n = Int(answer), (1...Language.allCases.count).contains(n) { return Language.allCases[n - 1] }
        if let l = Language(loose: answer) { return l }
    }
}

func cmdLanguage(_ args: [String]) {
    requireRoot()
    let language: Language
    if let code = args.first {
        guard let l = Language(loose: code) else {
            fail(t(.invalidLanguage, Language.allCases.map(\.rawValue).joined(separator: ", ")))
        }
        language = l
    } else {
        language = chooseLanguage()
    }
    var state = StateStore.load()
    state.language = language
    save(state)
    t = Localizer(language)
    print(t(.languageSet, language.nativeName))
    print(t(.helpHint))
}

func launchDaemonPlist() -> String {
    """
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
    <plist version="1.0">
    <dict>
        <key>Label</key><string>\(Paths.label)</string>
        <key>ProgramArguments</key>
        <array><string>\(Paths.installedBinary)</string><string>daemon</string></array>
        <key>RunAtLoad</key><true/>
        <key>KeepAlive</key><true/>
        <key>StandardOutPath</key><string>\(Paths.logFile)</string>
        <key>StandardErrorPath</key><string>\(Paths.logFile)</string>
    </dict>
    </plist>
    """
}

func cmdInstall(_ args: [String]) {
    requireRoot()
    var state = StateStore.load()
    // First install (or `--lang` given): pick the language before anything else.
    if let i = args.firstIndex(of: "--lang"), i + 1 < args.count, let l = Language(loose: args[i + 1]) {
        state.language = l
    } else if state.language == nil {
        state.language = chooseLanguage()
    }
    t = Localizer(state.language ?? .en)

    let fm = FileManager.default
    do {
        try fm.createDirectory(atPath: "/usr/local/bin", withIntermediateDirectories: true)
        if URL(fileURLWithPath: selfPath).standardizedFileURL.path != Paths.installedBinary {
            if fm.fileExists(atPath: Paths.installedBinary) { try fm.removeItem(atPath: Paths.installedBinary) }
            try fm.copyItem(atPath: selfPath, toPath: Paths.installedBinary)
        }
        chmod(Paths.installedBinary, 0o755)
        try launchDaemonPlist().write(toFile: Paths.launchDaemonPlist, atomically: true, encoding: .utf8)
        chmod(Paths.launchDaemonPlist, 0o644)
        try StateStore.save(state)
    } catch {
        fail(t(.installFailed, "\(error)"))
    }
    _ = run("/bin/launchctl", ["bootout", "system/\(Paths.label)"])
    let status = run("/bin/launchctl", ["bootstrap", "system", Paths.launchDaemonPlist])
    guard status == 0 else { fail(t(.serviceStartFailed, Int(status))) }
    print(t(.installed, Int(daemonInterval)))
    print("\n" + t(.helpHint))
}

func uninstallEverything() {
    applyHosts([])
    let fm = FileManager.default
    try? fm.removeItem(atPath: Paths.launchDaemonPlist)
    try? fm.removeItem(atPath: Paths.supportDir)
    try? fm.removeItem(atPath: Paths.installedBinary)
    _ = run("/bin/launchctl", ["bootout", "system/\(Paths.label)"])
}

// MARK: - Daemon

let daemonInterval: TimeInterval = 30

func cmdDaemon() -> Never {
    guard geteuid() == 0 else { fail(t(.daemonRoot)) }
    signal(SIGHUP, SIG_IGN)
    var lastKnown = StateStore.load()
    while true {
        var state: State
        if FileManager.default.fileExists(atPath: Paths.stateFile) {
            state = StateStore.load()
        } else {
            // Deleting the state file is not a way out: restore the last list we saw.
            state = lastKnown
            try? StateStore.save(state)
        }
        if state.pausedUntil != nil && !state.isPaused() {
            state.pausedUntil = nil
            try? StateStore.save(state)
        }
        lastKnown = state
        if applyHosts(state.activeDomains()) {
            print("\(ISO8601DateFormatter().string(from: Date())) hosts updated (\(state.activeDomains().count) sites)")
            fflush(stdout)
        }
        Thread.sleep(forTimeInterval: daemonInterval)
    }
}

// MARK: - Entry

var args = Array(CommandLine.arguments.dropFirst())
let command = args.isEmpty ? "help" : args.removeFirst()

switch command {
case "install": cmdInstall(args)
case "language", "lang": cmdLanguage(args)
case "add": cmdAdd(args)
case "list", "ls": cmdList()
case "presets": cmdPresets()
case "status": cmdStatus()
case "pause": cmdPause(args)
case "remove", "rm": cmdRemove(args)
case "uninstall": startRequest(.uninstall)
case "wait": requireRoot(); waitForCooldown()
case "confirm": cmdConfirm()
case "cancel": cmdCancel()
case "daemon": cmdDaemon()
case "apply":
    requireRoot()
    applyHosts(StateStore.load().activeDomains())
case "help", "-h", "-help", "--help": printHelp()
case "version", "--version", "-v": print("blocker \(blockerVersion)")
default:
    printHelp()
    exit(1)
}
