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
    }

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
