import Foundation
import Testing
@testable import BlockerCore

struct DomainTests {
    @Test func testNormalizeStripsSchemePathAndWww() {
        #expect(Domain.normalize("https://www.YouTube.com/watch?v=1") == "youtube.com")
        #expect(Domain.normalize("  m.facebook.com  ") == "facebook.com")
        #expect(Domain.normalize("reddit.com:443/r/swift") == "reddit.com")
        #expect(Domain.normalize("news.ycombinator.com") == "news.ycombinator.com")
    }

    @Test func testNormalizeRejectsGarbage() {
        #expect(Domain.normalize("hello") == nil)
        #expect(Domain.normalize("bad domain.com") == nil)
        #expect(Domain.normalize("") == nil)
        #expect(Domain.normalize("a..com") == nil)
    }
}

struct HostsFileTests {
    let base = "127.0.0.1\tlocalhost\n::1 localhost\n"

    @Test func testRenderAddsSectionAndKeepsOriginal() {
        let out = HostsFile.render(original: base, domains: ["youtube.com"])
        #expect(out.hasPrefix(base))
        #expect(out.contains("0.0.0.0 youtube.com"))
        #expect(out.contains(":: www.youtube.com"))
        #expect(HostsFile.blockedDomains(in: out) == ["youtube.com"])
    }

    @Test func testRenderReplacesSection() {
        let once = HostsFile.render(original: base, domains: ["a.com", "b.com"])
        let twice = HostsFile.render(original: once, domains: ["b.com"])
        #expect(HostsFile.blockedDomains(in: twice) == ["b.com"])
        #expect(twice.components(separatedBy: HostsFile.beginMarker).count == 2)
        #expect(HostsFile.render(original: twice, domains: ["b.com"]) == twice)
    }

    @Test func testEmptyDomainsRemovesSection() {
        let blocked = HostsFile.render(original: base, domains: ["a.com"])
        #expect(HostsFile.render(original: blocked, domains: []) == base)
    }
}

struct FrictionTests {
    let t0 = Date(timeIntervalSince1970: 1_000_000)

    func makeState() -> State {
        var s = State()
        s.add(["youtube.com", "x.com"])
        return s
    }

    @Test func testCannotConfirmBeforeCooldown() {
        var s = makeState()
        s.request(.remove(domain: "x.com"), reason: "r", now: t0, challenge: "abc")
        #expect(s.confirm(typed: "abc", now: t0.addingTimeInterval(60)) == .tooEarly(remaining: Rules.cooldown - 60))
        #expect(s.domains == ["x.com", "youtube.com"])
    }

    @Test func testWrongTextKeepsRequest() {
        var s = makeState()
        s.request(.remove(domain: "x.com"), reason: "r", now: t0, challenge: "abc")
        let later = t0.addingTimeInterval(Rules.cooldown + 1)
        #expect(s.confirm(typed: "abd", now: later) == .wrongText)
        #expect(s.pending != nil)
        #expect(s.confirm(typed: "a b c", now: later) == .applied(.remove(domain: "x.com")))
        #expect(s.domains == ["youtube.com"])
        #expect(s.pending == nil)
    }

    @Test func testRequestExpires() {
        var s = makeState()
        s.request(.uninstall, reason: "r", now: t0, challenge: "abc")
        let late = t0.addingTimeInterval(Rules.cooldown + Rules.confirmWindow + 1)
        #expect(s.confirm(typed: "abc", now: late) == .expired)
        #expect(s.pending == nil)
    }

    @Test func testPauseIsTemporary() {
        var s = makeState()
        s.request(.pause(minutes: 10), reason: "r", now: t0, challenge: "abc")
        let at = t0.addingTimeInterval(Rules.cooldown + 1)
        #expect(s.confirm(typed: "abc", now: at) == .applied(.pause(minutes: 10)))
        #expect(s.activeDomains(at: at.addingTimeInterval(60)) == [])
        #expect(s.activeDomains(at: at.addingTimeInterval(601)) == ["x.com", "youtube.com"])
    }

    @Test func testChallengeShape() {
        let c = Challenge.make()
        #expect(c.count == Rules.challengeLength)
        #expect(Challenge.matches(typed: Challenge.grouped(c), challenge: c))
        #expect(Challenge.matches(typed: c.uppercased(), challenge: c))
        #expect(c == c.lowercased())
        #expect(!(c.contains("0") || c.contains("o") || c.contains("l") || c.contains("1")))
    }

    @Test func testChallengeAcceptsOnlyNextKey() {
        #expect(Challenge.accepts("a", at: 0, of: "ab3"))
        #expect(Challenge.accepts("B", at: 1, of: "ab3"))
        #expect(!Challenge.accepts("x", at: 1, of: "ab3"))
        #expect(!Challenge.accepts("3", at: 3, of: "ab3"))
    }
}

struct ReminderTests {
    @Test func remindersFallOnFiveMinuteMarks() {
        #expect(Rules.nextReminder(remaining: 20 * 60) == 15 * 60)
        #expect(Rules.nextReminder(remaining: 15 * 60 - 1) == 10 * 60)
        #expect(Rules.nextReminder(remaining: 4 * 60) == 0)
        #expect(Rules.nextReminder(remaining: 0) == 0)
    }
}

struct LocalizationTests {
    func specifiers(_ s: String) -> [String] {
        let regex = try! NSRegularExpression(pattern: "%(\\d\\$)?[@d]")
        let ns = s as NSString
        return regex.matches(in: s, range: NSRange(location: 0, length: ns.length))
            .map { ns.substring(with: $0.range) }.sorted()
    }

    @Test func everyLanguageHasEveryKeyWithMatchingPlaceholders() {
        for lang in Language.allCases {
            let table = Strings.table[lang]!
            for key in Key.allCases {
                let value = try! #require(table[key], "\(lang) missing \(key)")
                #expect(specifiers(value) == specifiers(Strings.en[key]!), "\(lang).\(key)")
            }
        }
    }

    @Test func formatsArguments() {
        #expect(Localizer(.tr)(.added, "a.com") == "Eklendi: a.com")
        #expect(Localizer(.en)(.blockedCount, 3) == "Blocked sites: 3")
        #expect(Language(loose: "Türkçe") == .tr)
        #expect(Language(loose: "DE") == .de)
    }
}

struct StateCompatTests {
    @Test func oldStateWithoutLanguageStillLoads() throws {
        let path = NSTemporaryDirectory() + "wb-\(UUID().uuidString).json"
        try #"{"domains":["a.com"]}"#.write(toFile: path, atomically: true, encoding: .utf8)
        let s = StateStore.load(from: path)
        #expect(s.domains == ["a.com"])
        #expect(s.language == nil)
    }
}
