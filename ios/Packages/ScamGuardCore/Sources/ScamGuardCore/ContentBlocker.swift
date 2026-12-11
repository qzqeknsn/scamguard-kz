import Foundation

/// Builds Safari Content Blocker rules (JSON) from the blocklist + built-in phishing patterns.
public enum ContentBlocker {
    public static let fileName = "blockerList.json"

    public struct Rule: Codable, Sendable {
        public struct Trigger: Codable, Sendable {
            public var urlFilter: String
            enum CodingKeys: String, CodingKey { case urlFilter = "url-filter" }
        }
        public struct Action: Codable, Sendable { public var type = "block" }
        public var trigger: Trigger
        public var action = Action()
    }

    /// Built-in: brand names on typical phishing zones (kaspi-bonus.top, halyk-priz.xyz ...).
    /// WebKit's url-filter has no `|` or `$`, so there is one rule per brand × zone.
    static var builtIn: [Rule] {
        Rules.brandTokens.sorted().flatMap { brand in
            Rules.suspiciousTLDs.sorted().map { tld in
                Rule(trigger: .init(urlFilter: "^https?://([a-z0-9.-]*[.-])?\(brand)[a-z0-9-]*\\.\(tld)[/:]"))
            }
        }
    }

    public static func rules(for list: [BlockEntry]) -> [Rule] {
        builtIn + list.filter { $0.kind == .domain }.map { e in
            let escaped = e.value.replacingOccurrences(of: ".", with: "\\.")
            return Rule(trigger: .init(urlFilter: "^https?://([a-z0-9.-]*\\.)?\(escaped)[/:]"))
        }
    }
}
