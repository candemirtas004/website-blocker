import Foundation

public enum Domain {
    /// Turns user input like "https://www.YouTube.com/watch?v=1" into "youtube.com".
    /// Returns nil when the input does not look like a domain.
    public static func normalize(_ input: String) -> String? {
        var s = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let range = s.range(of: "://") { s = String(s[range.upperBound...]) }
        if let slash = s.firstIndex(where: { $0 == "/" || $0 == "?" || $0 == "#" }) {
            s = String(s[..<slash])
        }
        if let at = s.lastIndex(of: "@") { s = String(s[s.index(after: at)...]) }
        if let colon = s.firstIndex(of: ":") { s = String(s[..<colon]) }
        while s.hasSuffix(".") { s.removeLast() }
        for prefix in ["www.", "m.", "mobile."] where s.hasPrefix(prefix) {
            s = String(s.dropFirst(prefix.count))
        }
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789-.")
        guard s.contains("."),
              !s.hasPrefix("."), !s.contains(".."),
              s.unicodeScalars.allSatisfy({ allowed.contains($0) }),
              s != "localhost"
        else { return nil }
        return s
    }

    /// Hostnames written to the hosts file for one blocked domain.
    /// The hosts file has no wildcards, so common subdomains are listed explicitly.
    public static func hostVariants(of domain: String) -> [String] {
        [domain, "www.\(domain)", "m.\(domain)", "mobile.\(domain)"]
    }
}
