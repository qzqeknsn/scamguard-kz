import Foundation

/// Thin wrapper over NSRegularExpression (ICU) so the Python patterns of the
/// prototype can be used almost verbatim: look-behinds, inline (?i:) groups, \b, \w.
struct Rx {
    let re: NSRegularExpression

    init(_ pattern: String, caseInsensitive: Bool = false) {
        var options: NSRegularExpression.Options = []
        if caseInsensitive { options.insert(.caseInsensitive) }
        // Patterns are static and covered by tests; a bad one is a programming error.
        re = try! NSRegularExpression(pattern: pattern, options: options)
    }

    struct Match {
        let text: String
        let groups: [String?]
        let range: Range<String.Index>
    }

    func firstMatch(in s: String) -> Match? {
        let ns = NSRange(s.startIndex..., in: s)
        guard let m = re.firstMatch(in: s, range: ns) else { return nil }
        return Self.convert(m, in: s)
    }

    func matches(in s: String) -> [Match] {
        let ns = NSRange(s.startIndex..., in: s)
        return re.matches(in: s, range: ns).compactMap { Self.convert($0, in: s) }
    }

    func contains(_ s: String) -> Bool { firstMatch(in: s) != nil }

    func replace(in s: String, with template: String) -> String {
        re.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s),
                                    withTemplate: NSRegularExpression.escapedTemplate(for: template))
    }

    /// Replace every match with the string returned by `transform`.
    func replace(in s: String, _ transform: (Match) -> String) -> String {
        var out = ""
        var cursor = s.startIndex
        for m in matches(in: s) {
            out += s[cursor..<m.range.lowerBound]
            out += transform(m)
            cursor = m.range.upperBound
        }
        out += s[cursor...]
        return out
    }

    /// Python's re.split for a pattern without capturing groups.
    func split(_ s: String) -> [String] {
        var parts: [String] = []
        var cursor = s.startIndex
        for m in matches(in: s) {
            parts.append(String(s[cursor..<m.range.lowerBound]))
            cursor = m.range.upperBound
        }
        parts.append(String(s[cursor...]))
        return parts
    }

    private static func convert(_ m: NSTextCheckingResult, in s: String) -> Match? {
        guard let r = Range(m.range, in: s) else { return nil }
        var groups: [String?] = []
        if m.numberOfRanges > 1 {
            for i in 1..<m.numberOfRanges {
                if let gr = Range(m.range(at: i), in: s) { groups.append(String(s[gr])) } else { groups.append(nil) }
            }
        }
        return Match(text: String(s[r]), groups: groups, range: r)
    }

    static func escape(_ s: String) -> String { NSRegularExpression.escapedPattern(for: s) }
}

extension String {
    /// Python's str.strip() for whitespace.
    public var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
