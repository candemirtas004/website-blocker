import Foundation

/// Reads and rewrites only our own marked section of /etc/hosts, leaving the rest untouched.
public enum HostsFile {
    public static let path = "/etc/hosts"
    public static let beginMarker = "# >>> website-blocker >>>"
    public static let endMarker = "# <<< website-blocker <<<"

    /// The hosts content with our section replaced by entries for `domains`
    /// (or removed entirely when `domains` is empty).
    public static func render(original: String, domains: [String]) -> String {
        var lines = stripSection(original)
        while let last = lines.last, last.trimmingCharacters(in: .whitespaces).isEmpty {
            lines.removeLast()
        }
        let unique = Array(Set(domains)).sorted()
        if !unique.isEmpty {
            lines.append("")
            lines.append(beginMarker)
            for domain in unique {
                for host in Domain.hostVariants(of: domain) {
                    lines.append("0.0.0.0 \(host)")
                    lines.append(":: \(host)")
                }
            }
            lines.append(endMarker)
        }
        return lines.joined(separator: "\n") + "\n"
    }

    /// Domains currently blocked by our section.
    public static func blockedDomains(in content: String) -> Set<String> {
        var inside = false
        var result = Set<String>()
        for line in content.components(separatedBy: "\n") {
            let t = line.trimmingCharacters(in: .whitespaces)
            if t == beginMarker { inside = true; continue }
            if t == endMarker { inside = false; continue }
            guard inside else { continue }
            let parts = t.split(whereSeparator: { $0 == " " || $0 == "\t" })
            if parts.count >= 2, let d = Domain.normalize(String(parts[1])) { result.insert(d) }
        }
        return result
    }

    static func stripSection(_ content: String) -> [String] {
        var inside = false
        var kept: [String] = []
        for line in content.components(separatedBy: "\n") {
            let t = line.trimmingCharacters(in: .whitespaces)
            if t == beginMarker { inside = true; continue }
            if t == endMarker { inside = false; continue }
            if !inside { kept.append(line) }
        }
        return kept
    }
}
