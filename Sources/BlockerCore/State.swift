import Foundation

public enum Rules {
    /// Wait between asking to turn something off and being allowed to confirm it.
    public static let cooldown: TimeInterval = 20 * 60
    /// After the cooldown, how long the confirmation stays open before the request expires.
    public static let confirmWindow: TimeInterval = 15 * 60
    public static let maxPauseMinutes = 30
    public static let minReasonLength = 20
    public static let challengeLength = 40
    /// While waiting out the cooldown, the remaining time is printed at every multiple of this.
    public static let reminderInterval: TimeInterval = 5 * 60

    /// The next remaining-time mark (a multiple of `reminderInterval`, or 0) below `remaining`.
    public static func nextReminder(remaining: TimeInterval) -> TimeInterval {
        guard remaining > 0 else { return 0 }
        return max(0, ((remaining / reminderInterval).rounded(.up) - 1) * reminderInterval)
    }
}

public enum Action: Codable, Equatable, Sendable {
    case pause(minutes: Int)
    case remove(domain: String)
    case uninstall

    public func describe(_ t: Localizer) -> String {
        switch self {
        case .pause(let m): return t(.actionPause, m)
        case .remove(let d): return t(.actionRemove, d)
        case .uninstall: return t(.actionUninstall)
        }
    }
}

public struct PendingRequest: Codable, Equatable, Sendable {
    public var action: Action
    public var reason: String
    public var createdAt: Date
    public var challenge: String

    public var unlocksAt: Date { createdAt.addingTimeInterval(Rules.cooldown) }
    public var expiresAt: Date { unlocksAt.addingTimeInterval(Rules.confirmWindow) }
}

public enum RequestPhase: Equatable {
    case waiting(remaining: TimeInterval)
    case ready
    case expired
}

public struct State: Codable, Equatable, Sendable {
    public var domains: [String] = []
    public var pausedUntil: Date?
    public var pending: PendingRequest?
    public var language: Language?

    public init() {}

    public func isPaused(at now: Date = Date()) -> Bool {
        guard let pausedUntil else { return false }
        return pausedUntil > now
    }

    /// The domains that should be in /etc/hosts right now.
    public func activeDomains(at now: Date = Date()) -> [String] {
        isPaused(at: now) ? [] : domains
    }

    /// Adds domains, returning the ones that were new.
    @discardableResult
    public mutating func add(_ newDomains: [String]) -> [String] {
        let fresh = newDomains.filter { !domains.contains($0) }
        domains = Array(Set(domains + fresh)).sorted()
        return Array(Set(fresh)).sorted()
    }

    public func phase(at now: Date = Date()) -> RequestPhase? {
        guard let pending else { return nil }
        if now < pending.unlocksAt { return .waiting(remaining: pending.unlocksAt.timeIntervalSince(now)) }
        if now > pending.expiresAt { return .expired }
        return .ready
    }

    public mutating func request(_ action: Action, reason: String, now: Date = Date(),
                                 challenge: String = Challenge.make()) {
        pending = PendingRequest(action: action, reason: reason, createdAt: now, challenge: challenge)
    }

    /// Applies the pending action if the cooldown has passed and `typed` matches the challenge.
    public mutating func confirm(typed: String, now: Date = Date()) -> ConfirmResult {
        guard let pending else { return .noRequest }
        switch phase(at: now) {
        case .waiting(let r): return .tooEarly(remaining: r)
        case .expired:
            self.pending = nil
            return .expired
        default: break
        }
        guard Challenge.matches(typed: typed, challenge: pending.challenge) else { return .wrongText }
        self.pending = nil
        switch pending.action {
        case .pause(let m): pausedUntil = now.addingTimeInterval(TimeInterval(m * 60))
        case .remove(let d): domains.removeAll { $0 == d }
        case .uninstall: break
        }
        return .applied(pending.action)
    }
}

public enum ConfirmResult: Equatable {
    case noRequest
    case tooEarly(remaining: TimeInterval)
    case expired
    case wrongText
    case applied(Action)
}

public enum Challenge {
    // Lowercase only (no Shift) and no look-alikes (0/o, 1/l/i) so it is easy to type.
    static let alphabet = Array("abcdefghjkmnpqrstuvwxyz23456789")

    public static func make(length: Int = Rules.challengeLength) -> String {
        String((0..<length).map { _ in alphabet.randomElement()! })
    }

    /// Shown in groups of five for readability; spaces are ignored when checking.
    public static func grouped(_ s: String) -> String {
        stride(from: 0, to: s.count, by: 5).map { i -> String in
            let start = s.index(s.startIndex, offsetBy: i)
            let end = s.index(start, offsetBy: min(5, s.count - i))
            return String(s[start..<end])
        }.joined(separator: " ")
    }

    public static func matches(typed: String, challenge: String) -> Bool {
        typed.filter { !$0.isWhitespace }.lowercased() == challenge.lowercased()
    }

    /// Whether `key` is the right next character after `typedCount` correct ones.
    public static func accepts(_ key: Character, at typedCount: Int, of challenge: String) -> Bool {
        guard typedCount < challenge.count else { return false }
        let expected = challenge[challenge.index(challenge.startIndex, offsetBy: typedCount)]
        return key.lowercased() == expected.lowercased()
    }
}

public func formatDuration(_ seconds: TimeInterval) -> String {
    let s = Int(seconds.rounded(.up))
    let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
    return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec) : String(format: "%02d:%02d", m, sec)
}
