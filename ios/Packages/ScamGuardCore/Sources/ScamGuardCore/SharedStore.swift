import Foundation

/// Where a check came from.
public enum CheckSource: String, Codable, CaseIterable, Sendable {
    case manual, clipboard, screenshot, share, shortcut, link
}

/// One entry of the history. Stores ONLY the anonymised text (privacy rule).
public struct CheckRecord: Codable, Identifiable, Hashable, Sendable {
    public var id = UUID()
    public var date = Date()
    public var source: CheckSource
    public var cleanText: String
    public var probability: Double
    public var level: RiskLevel
    public var scamType: ScamType?
    public var rules: [RuleID]
    public var hits: [RuleHit]

    public init(verdict v: Verdict, source: CheckSource) {
        self.source = source
        cleanText = v.cleanText
        probability = v.probability
        level = v.level
        scamType = v.scamType
        rules = v.hits.map(\.rule)
        hits = v.hits
    }
}

public struct BlockEntry: Codable, Identifiable, Hashable, Sendable {
    public enum Kind: String, Codable, Sendable { case phone, domain }
    public var id = UUID()
    public var kind: Kind
    /// phone: digits only (77011234567); domain: lower-case host (kaspi-bonus.top)
    public var value: String
    public var note: String
    public var added = Date()

    public init(kind: Kind, value: String, note: String = "") {
        self.kind = kind
        self.value = value
        self.note = note
    }

    /// Parses user input ("+7 701 123 45 67", "https://kaspi-bonus.top/x") into an entry.
    public static func parse(_ input: String, note: String = "") -> BlockEntry? {
        let s = input.trimmed
        let phone = PhoneNumber.normalize(s)
        if !phone.isEmpty && s.filter(\.isLetter).isEmpty { return BlockEntry(kind: .phone, value: phone, note: note) }
        let d = Rules.domain(of: s.lowercased())
        if d.contains("."), !d.contains(" ") { return BlockEntry(kind: .domain, value: d, note: note) }
        return nil
    }

    public var display: String { kind == .phone ? PhoneNumber.pretty(value) : value }
}

public struct AppSettings: Codable, Hashable, Sendable {
    /// nil = follow the language of each message for reasons, UI uses system language.
    public var language: AppLanguage = .system
    /// Sensitivity: lower threshold = more messages flagged.
    public var threshold: Double = 0.5
    /// SMS filter: also send "suspicious" (not only "scam") messages to Junk.
    public var filterSuspicious = false
    /// Shortcut automation: notify for suspicious messages too.
    public var notifySuspicious = true
    /// Call Directory: block numbers from the blocklist (false = only label them).
    public var blockCalls = true
    /// Keep anonymised history.
    public var keepHistory = true
    public var onboardingDone = false

    public init() {}
}

/// Data shared by the app and its extensions through the App Group container.
///
/// Note: the SMS filter extension runs in a read-only sandbox — it can READ the
/// settings and blocklist written here, but cannot write history.
public final class SharedStore: @unchecked Sendable {
    public static let shared = SharedStore()

    /// The App Group id comes from the target's Info.plist (key SGAppGroup, set in project.yml).
    public static var appGroupID: String {
        Bundle.main.object(forInfoDictionaryKey: "SGAppGroup") as? String ?? "group.kz.scamguard"
    }

    public let directory: URL
    private let queue = DispatchQueue(label: "scamguard.store")
    private let encoder: JSONEncoder = { let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; return e }()
    private let decoder: JSONDecoder = { let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d }()

    public static let historyLimit = 500

    public init(directory: URL? = nil) {
        if let directory {
            self.directory = directory
        } else if let group = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroupID) {
            self.directory = group
        } else {
            // Simulator without the entitlement / unit tests: fall back to the app's own folder.
            self.directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("ScamGuard", isDirectory: true)
        }
        try? FileManager.default.createDirectory(at: self.directory, withIntermediateDirectories: true)
    }

    private func url(_ name: String) -> URL { directory.appendingPathComponent(name) }

    private func load<T: Decodable>(_ name: String, default value: T) -> T {
        queue.sync {
            guard let data = try? Data(contentsOf: url(name)) else { return value }
            return (try? decoder.decode(T.self, from: data)) ?? value
        }
    }

    private func save<T: Encodable>(_ value: T, _ name: String) {
        queue.sync {
            guard let data = try? encoder.encode(value) else { return }
            try? data.write(to: url(name), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
    }

    // MARK: Settings
    public var settings: AppSettings {
        get { load("settings.json", default: AppSettings()) }
        set { save(newValue, "settings.json") }
    }

    // MARK: History
    public var history: [CheckRecord] {
        get { load("history.json", default: []) }
        set { save(Array(newValue.prefix(Self.historyLimit)), "history.json") }
    }

    @discardableResult
    public func record(_ verdict: Verdict, source: CheckSource) -> CheckRecord {
        let rec = CheckRecord(verdict: verdict, source: source)
        if settings.keepHistory { history = [rec] + history }
        return rec
    }

    // MARK: Blocklist
    public var blocklist: [BlockEntry] {
        get { load("blocklist.json", default: []) }
        set {
            save(newValue, "blocklist.json")
            save(ContentBlocker.rules(for: newValue), ContentBlocker.fileName)
        }
    }

    @discardableResult
    public func block(_ entry: BlockEntry) -> Bool {
        var list = blocklist
        guard !list.contains(where: { $0.kind == entry.kind && $0.value == entry.value }) else { return false }
        list.insert(entry, at: 0)
        blocklist = list
        return true
    }

    /// Safari content-blocker rules file (always exists after first call).
    public var contentBlockerURL: URL {
        let u = url(ContentBlocker.fileName)
        if !FileManager.default.fileExists(atPath: u.path) { save(ContentBlocker.rules(for: blocklist), ContentBlocker.fileName) }
        return u
    }

    public func wipe() {
        for name in ["history.json", "blocklist.json", "settings.json", ContentBlocker.fileName] {
            try? FileManager.default.removeItem(at: url(name))
        }
    }
}

/// Statistics over the history.
public struct Stats: Sendable {
    public let total: Int
    public let scam: Int
    public let suspicious: Int
    public let last7Days: [Int]   // scam+suspicious per day, oldest first
    public let byType: [(ScamType, Int)]

    public init(_ history: [CheckRecord], now: Date = Date()) {
        total = history.count
        scam = history.filter { $0.level == .scam }.count
        suspicious = history.filter { $0.level == .suspicious }.count
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        last7Days = (0..<7).reversed().map { back in
            let day = cal.date(byAdding: .day, value: -back, to: today)!
            return history.filter { $0.level != .safe && cal.isDate($0.date, inSameDayAs: day) }.count
        }
        var counts: [ScamType: Int] = [:]
        for r in history { if let t = r.scamType { counts[t, default: 0] += 1 } }
        byType = counts.sorted { $0.value > $1.value }
    }
}
