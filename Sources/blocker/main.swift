import BlockerCore
import Foundation

// MARK: - Helpers

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(("hata: " + message + "\n").data(using: .utf8)!)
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
    fail("sudo çalıştırılamadı")
}

func save(_ state: State) {
    do { try StateStore.save(state) } catch { fail("durum kaydedilemedi: \(error)") }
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
        FileHandle.standardError.write("hosts yazılamadı: \(error)\n".data(using: .utf8)!)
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

/// Reads the challenge one keystroke at a time. Pasting arrives as many bytes in a
/// single read, so it is rejected.
func readTyped() -> String? {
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
            print("\nYapıştırma algılandı. Elle yazman lazım.")
            return nil
        }
        for byte in buf[0..<n] {
            switch byte {
            case 10, 13: return typed
            case 127, 8:
                if !typed.isEmpty { typed.removeLast(); print("\u{8} \u{8}", terminator: "") }
            case 3: return nil
            case 32...126:
                let ch = Character(UnicodeScalar(byte))
                typed.append(ch)
                print(String(ch), terminator: "")
            default: break
            }
        }
        fflush(stdout)
    }
}

// MARK: - Commands

func printHelp() {
    print("""
    blocker: açılışta başlayan, kapatması zor site engelleyici

    Kurulum
      blocker install              Servisi kur ve açılışta başlat
    Siteler
      blocker add <site> ...       Site ekle (anında)
      blocker add --preset <ad>    Hazır grup ekle (blocker presets)
      blocker list                 Engellenen siteler
      blocker presets              Hazır gruplar
      blocker status               Durum
    Zor adımlar (sebep yaz, \(Int(Rules.cooldown / 60)) dk bekle, uzun metni elle yaz)
      blocker pause [dk]           Geçici duraklat (en fazla \(Rules.maxPauseMinutes) dk)
      blocker remove <site>        Siteyi listeden çıkar
      blocker uninstall            Tamamen kaldır
      blocker confirm              Bekleyen isteği onayla
      blocker cancel               Bekleyen isteği iptal et
    """)
}

func cmdAdd(_ args: [String]) {
    requireRoot()
    var domains: [String] = []
    var i = 0
    while i < args.count {
        if args[i] == "--preset" {
            guard i + 1 < args.count, let preset = Presets.all.first(where: { $0.id == args[i + 1] }) else {
                fail("geçersiz grup. Seçenekler: " + Presets.all.map(\.id).joined(separator: ", "))
            }
            domains += preset.domains
            i += 2
        } else {
            guard let d = Domain.normalize(args[i]) else { fail("geçersiz site: \(args[i])") }
            domains.append(d)
            i += 1
        }
    }
    guard !domains.isEmpty else { fail("site belirt: blocker add youtube.com") }
    var state = StateStore.load()
    let added = state.add(domains)
    save(state)
    applyHosts(state.activeDomains())
    print(added.isEmpty ? "Hepsi zaten listede." : "Eklendi: " + added.joined(separator: ", "))
}

func cmdList() {
    let state = StateStore.load()
    if state.domains.isEmpty { print("Liste boş. Ekle: blocker add youtube.com"); return }
    state.domains.forEach { print($0) }
}

func cmdPresets() {
    for p in Presets.all {
        print("\(p.id) (\(p.name)): " + p.domains.joined(separator: ", "))
    }
}

func cmdStatus() {
    let state = StateStore.load()
    let installed = FileManager.default.fileExists(atPath: Paths.launchDaemonPlist)
    print("Servis: " + (installed ? "kurulu" : "kurulu değil (blocker install)"))
    print("Engellenen site: \(state.domains.count)")
    if let until = state.pausedUntil, state.isPaused() {
        print("DURAKLATILDI, \(formatDuration(until.timeIntervalSinceNow)) sonra geri gelir")
    } else {
        print("Engelleme: açık")
    }
    if let pending = state.pending {
        print("Bekleyen istek: \(pending.action.description)")
        switch state.phase() {
        case .waiting(let r): print("  Onay için \(formatDuration(r)) daha bekle")
        case .ready: print("  Onaylanabilir: blocker confirm (\(formatDuration(pending.expiresAt.timeIntervalSinceNow)) içinde)")
        case .expired: print("  Süresi doldu")
        case nil: break
        }
    }
}

func startRequest(_ action: Action) {
    requireRoot()
    var state = StateStore.load()
    if let pending = state.pending, state.phase() != .expired {
        fail("zaten bekleyen bir istek var (\(pending.action.description)). blocker status / blocker cancel")
    }
    print("İstek: \(action.description)")
    print("Gerçekten gerekli mi? Bunu neden yapıyorsun, açıkça yaz (en az \(Rules.minReasonLength) karakter):")
    let reason = prompt("> ").trimmingCharacters(in: .whitespacesAndNewlines)
    guard reason.count >= Rules.minReasonLength else { fail("sebep çok kısa, istek açılmadı") }
    state.request(action, reason: reason)
    save(state)
    print("""

    Tamam. \(Int(Rules.cooldown / 60)) dk sonra `blocker confirm` çalıştır.
    Sonrasında \(Int(Rules.confirmWindow / 60)) dk içinde onaylamazsan istek iptal olur.
    Bu sürede fikrin değişirse: blocker cancel
    """)
}

func cmdPause(_ args: [String]) {
    let minutes = args.first.flatMap(Int.init) ?? 15
    guard (1...Rules.maxPauseMinutes).contains(minutes) else {
        fail("süre 1 ile \(Rules.maxPauseMinutes) dk arasında olmalı")
    }
    startRequest(.pause(minutes: minutes))
}

func cmdRemove(_ args: [String]) {
    guard let raw = args.first, let d = Domain.normalize(raw) else { fail("site belirt: blocker remove youtube.com") }
    guard StateStore.load().domains.contains(d) else { fail("\(d) listede yok") }
    startRequest(.remove(domain: d))
}

func cmdCancel() {
    requireRoot()
    var state = StateStore.load()
    guard state.pending != nil else { print("Bekleyen istek yok."); return }
    state.pending = nil
    save(state)
    print("İstek iptal edildi. İyi karar.")
}

func cmdConfirm() {
    requireRoot()
    var state = StateStore.load()
    guard let pending = state.pending else { fail("bekleyen istek yok") }
    switch state.phase() {
    case .waiting(let r): fail("henüz erken, \(formatDuration(r)) daha bekle")
    case .expired:
        state.pending = nil
        save(state)
        fail("isteğin süresi dolmuş, baştan başlaman lazım")
    default: break
    }
    print("İstek: \(pending.action.description)")
    print("Sebebin: \"\(pending.reason)\"")
    print("\nDevam etmek için aşağıdaki metni elle yaz (boşluklar önemsiz, yapıştırma çalışmaz):\n")
    print(Challenge.grouped(pending.challenge) + "\n")
    guard let typed = readTyped() else { fail("vazgeçildi") }

    switch state.confirm(typed: typed) {
    case .applied(let action):
        save(state)
        switch action {
        case .uninstall:
            uninstallEverything()
            print("Engelleyici kaldırıldı.")
        case .pause:
            applyHosts(state.activeDomains())
            print("Duraklatıldı. \(formatDuration(state.pausedUntil!.timeIntervalSinceNow)) sonra engel geri gelir.")
        case .remove(let d):
            applyHosts(state.activeDomains())
            print("\(d) listeden çıkarıldı.")
        }
    case .wrongText: fail("metin eşleşmedi. Tekrar dene: blocker confirm")
    case .tooEarly(let r): fail("henüz erken, \(formatDuration(r)) daha bekle")
    case .expired: save(state); fail("isteğin süresi dolmuş")
    case .noRequest: fail("bekleyen istek yok")
    }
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

func cmdInstall() {
    requireRoot()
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
        if !fm.fileExists(atPath: Paths.stateFile) { try StateStore.save(State()) }
    } catch {
        fail("kurulum başarısız: \(error)")
    }
    _ = run("/bin/launchctl", ["bootout", "system/\(Paths.label)"])
    let status = run("/bin/launchctl", ["bootstrap", "system", Paths.launchDaemonPlist])
    guard status == 0 else { fail("servis başlatılamadı (launchctl \(status))") }
    print("""
    Kuruldu. Servis açılışta otomatik başlar ve her \(Int(daemonInterval)) sn'de engeli tazeler.
    Site ekle: blocker add youtube.com   ya da   blocker add --preset social
    """)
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
    guard geteuid() == 0 else { fail("daemon root olarak çalışmalı") }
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
            print("\(ISO8601DateFormatter().string(from: Date())) hosts güncellendi (\(state.activeDomains().count) site)")
            fflush(stdout)
        }
        Thread.sleep(forTimeInterval: daemonInterval)
    }
}

// MARK: - Entry

var args = Array(CommandLine.arguments.dropFirst())
let command = args.isEmpty ? "help" : args.removeFirst()

switch command {
case "install": cmdInstall()
case "add": cmdAdd(args)
case "list", "ls": cmdList()
case "presets": cmdPresets()
case "status": cmdStatus()
case "pause": cmdPause(args)
case "remove", "rm": cmdRemove(args)
case "uninstall": startRequest(.uninstall)
case "confirm": cmdConfirm()
case "cancel": cmdCancel()
case "daemon": cmdDaemon()
case "apply":
    requireRoot()
    applyHosts(StateStore.load().activeDomains())
case "help", "-h", "--help": printHelp()
default:
    printHelp()
    exit(1)
}
