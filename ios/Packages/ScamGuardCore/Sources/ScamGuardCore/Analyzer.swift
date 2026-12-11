import Foundation

/// Kind of scam (shown as a title on the verdict card).
public enum ScamType: String, Codable, CaseIterable, Sendable {
    case bank_security, prize_payout, delivery, hijacked_account, investment, other
}

public enum RiskLevel: String, Codable, Sendable {
    case safe, suspicious, scam
}

/// Result of checking one message.
public struct Verdict: Codable, Hashable, Sendable {
    public let isScam: Bool
    /// Final scam probability, 0...1.
    public let probability: Double
    /// Raw ML probability (nil in rules-only mode).
    public let modelProbability: Double?
    public let scamType: ScamType?
    public let hits: [RuleHit]
    public let language: DetectedLanguage
    /// Anonymised, lower-cased text — the only form of the message that may be stored.
    public let cleanText: String

    /// "Suspicious" = below the threshold but with at least one strong signal or p ≥ 0.3.
    public var level: RiskLevel {
        if isScam { return .scam }
        if probability >= 0.3 || hits.contains(where: \.strong) { return .suspicious }
        return .safe
    }

    /// Confidence in the chosen label (0.5...1).
    public var confidence: Double { isScam ? probability : 1 - probability }

    public func reasons(_ lang: AppLanguage) -> [String] {
        hits.isEmpty ? [L10n.t(.noSignals, lang)] : hits.map { $0.reason(lang) }
    }
}

/// Full pipeline: preprocess -> rules -> model -> boost -> verdict.
public struct Analyzer: Sendable {
    /// A message is "scam" when the final probability ≥ threshold.
    public var threshold: Double
    /// Domains and phone numbers the user marked as scam (lower-case domains, digits-only phones).
    public var blockedDomains: Set<String>
    public var blockedNumbers: Set<String>
    public var useModel: Bool

    public init(threshold: Double = 0.5, blockedDomains: Set<String> = [], blockedNumbers: Set<String> = [],
                useModel: Bool = true) {
        self.threshold = threshold
        self.blockedDomains = blockedDomains
        self.blockedNumbers = blockedNumbers
        self.useModel = useModel
    }

    /// Analyzer configured from the shared App Group settings + blocklist.
    public static func configured() -> Analyzer {
        let store = SharedStore.shared
        let s = store.settings
        let bl = store.blocklist
        return Analyzer(threshold: s.threshold,
                        blockedDomains: Set(bl.filter { $0.kind == .domain }.map(\.value)),
                        blockedNumbers: Set(bl.filter { $0.kind == .phone }.map(\.value)))
    }

    public func analyze(_ text: String, sender: String? = nil) -> Verdict {
        let clean = Preprocessor.preprocess(text)
        let language = LanguageDetector.detect(clean)
        var hits = Rules.check(clean)

        // Blocklist: checked on the RAW text (numbers are anonymised away in `clean`).
        if let hit = blocklistHit(raw: text.lowercased(), sender: sender) {
            hits.insert(hit, at: 0)
        }

        let model = useModel ? ScamModel.shared : nil
        let pModel = model?.probability(clean)
        let p = pModel.map { Rules.boost($0, hits) } ?? Rules.probability(hits)
        let isScam = p >= threshold
        return Verdict(isScam: isScam, probability: p, modelProbability: pModel,
                       scamType: isScam ? Rules.scamType(hits) : nil, hits: hits,
                       language: language, cleanText: clean)
    }

    func blocklistHit(raw: String, sender: String?) -> RuleHit? {
        for url in Rules.links(in: raw) {
            let d = Rules.domain(of: url)
            if blockedDomains.contains(where: { d == $0 || d.hasSuffix("." + $0) }) {
                return RuleHit(rule: .blocklisted, match: d)
            }
        }
        guard !blockedNumbers.isEmpty else { return nil }
        var candidates = Preprocessor.phoneRe.matches(in: raw).map(\.text)
        if let sender { candidates.append(sender) }
        for c in candidates {
            let digits = PhoneNumber.normalize(c)
            if !digits.isEmpty && blockedNumbers.contains(digits) {
                return RuleHit(rule: .blocklisted, match: PhoneNumber.pretty(digits))
            }
        }
        return nil
    }
}

/// Phone numbers in the E.164-without-plus form used by CallKit (77011234567).
public enum PhoneNumber {
    /// Phone numbers written in a raw message ("+7 701 123 45 67", "8 (701) 123-45-67"), normalised.
    public static func find(in text: String) -> [String] {
        Preprocessor.phoneRe.matches(in: text).map { normalize($0.text) }.filter { !$0.isEmpty }
    }

    public static func normalize(_ s: String) -> String {
        var d = s.filter(\.isASCII).filter(\.isNumber)
        if d.count == 11 && d.hasPrefix("8") { d = "7" + d.dropFirst() }   // 8 701 ... -> 7 701 ...
        if d.count == 10 && d.hasPrefix("7") { d = "7" + d }                 // 701 ... -> 7 701 ...
        return d.count >= 7 ? d : ""
    }

    public static func pretty(_ digits: String) -> String {
        guard digits.count == 11, digits.hasPrefix("7") else { return "+" + digits }
        let a = Array(digits)
        return "+7 \(String(a[1...3])) \(String(a[4...6])) \(String(a[7...8])) \(String(a[9...10]))"
    }
}
