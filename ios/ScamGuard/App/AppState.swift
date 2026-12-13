import SwiftUI
import ScamGuardCore

enum AppTab: Hashable { case check, history, protection, learn, settings }

/// App-wide state. Everything persists in the shared App Group store so the
/// extensions (SMS filter, calls, Safari, share sheet) see the same data.
@MainActor @Observable
final class AppState {
    private let store = SharedStore.shared

    var settings: AppSettings { didSet { store.settings = settings } }
    private(set) var history: [CheckRecord] = []
    private(set) var blocklist: [BlockEntry] = []

    var tab: AppTab = .check
    /// Record opened from a notification tap.
    var openedRecord: CheckRecord?

    init() {
        settings = store.settings
        reload()
        #if DEBUG
        applyDemo()
        #endif
    }

    #if DEBUG
    // MARK: Demo mode (video capture only): SIMCTL_CHILD_SG_DEMO=<scene>
    var demoText: String?
    var demoLink: String?

    static let demoScam = "Kaspi Bank: your account has been blocked due to suspicious activity. To restore access, confirm the SMS code at kaspi-secure.top/verify within 30 minutes."
    static let demoSafe = "Hey! Are we still meeting at 6 near the library? Don't forget the slides for our project."

    private func applyDemo() {
        guard let scene = ProcessInfo.processInfo.environment["SG_DEMO"] else { return }
        settings.language = .en
        settings.onboardingDone = scene != "onboarding"
        if scene.hasPrefix("check") || scene == "history" {
            store.history = []
            for (text, sender, src) in [
                ("Congratulations! You won an iPhone 17. Pay 990 tg delivery fee at prize-kz.click to claim it", "+7 701 555 0192", CheckSource.screenshot),
                ("Mom, I lost my phone, this is my new number. Urgently send 50000 tg to this card 4400 4302 1234 5678, I'll explain later", "+7 747 220 1188", .shortcut),
                (Self.demoSafe, "", .manual),
                ("Your parcel is held at customs. Pay the 1 200 tg fee within 24h: kazpost-delivery.site/pay", "", .share),
                ("Hi! Your order #4821 is ready for pickup until Friday.", "", .clipboard),
                (Self.demoScam, "+7 708 300 4455", .shortcut),
            ] {
                store.record(analyzer.analyze(text, sender: sender.isEmpty ? nil : sender), source: src)
            }
            history = store.history
        }
        switch scene {
        case "check-scam": demoText = Self.demoScam
        case "check-safe": demoText = Self.demoSafe
        case "link": demoLink = "https://kaspi-bonus.top/login"
        case "history": tab = .history
        case "protection": tab = .protection
        case "learn": tab = .learn
        case "settings": tab = .settings
        default: tab = .check
        }
    }
    #endif

    var lang: AppLanguage { settings.language }
    func t(_ key: L10n.Key) -> String { L10n.t(key, lang) }

    var analyzer: Analyzer {
        Analyzer(threshold: settings.threshold,
                 blockedDomains: Set(blocklist.filter { $0.kind == .domain }.map(\.value)),
                 blockedNumbers: Set(blocklist.filter { $0.kind == .phone }.map(\.value)))
    }

    /// Re-read data that extensions or the Shortcuts intent may have changed.
    func reload() {
        history = store.history
        blocklist = store.blocklist
    }

    @discardableResult
    func check(_ text: String, sender: String? = nil, source: CheckSource) -> Verdict {
        let v = analyzer.analyze(text, sender: sender)
        store.record(v, source: source)
        history = store.history
        return v
    }

    // MARK: History
    func deleteRecords(_ ids: Set<UUID>) {
        store.history = store.history.filter { !ids.contains($0.id) }
        history = store.history
    }

    func clearHistory() {
        store.history = []
        history = []
    }

    // MARK: Blocklist
    @discardableResult
    func block(_ entry: BlockEntry) -> Bool {
        let added = store.block(entry)
        blocklist = store.blocklist
        if added { Task { await ExtensionSync.reloadAll() } }
        return added
    }

    func unblock(_ ids: Set<UUID>) {
        store.blocklist = store.blocklist.filter { !ids.contains($0.id) }
        blocklist = store.blocklist
        Task { await ExtensionSync.reloadAll() }
    }

    func isBlocked(_ entry: BlockEntry) -> Bool {
        blocklist.contains { $0.kind == entry.kind && $0.value == entry.value }
    }

    func wipe() {
        store.wipe()
        let done = settings.onboardingDone
        settings = AppSettings()
        settings.onboardingDone = done
        reload()
        Task { await ExtensionSync.reloadAll() }
    }

    func open(recordID: UUID) {
        reload()
        if let r = history.first(where: { $0.id == recordID }) {
            tab = .history
            openedRecord = r
        }
    }
}
