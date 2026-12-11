import AppIntents
import ScamGuardCore

/// "Check message" action for Shortcuts. Used by the personal automation
/// "When I get a message → ScamGuard: Check message (Message content)",
/// which is the iOS way to check every incoming SMS / iMessage automatically.
struct CheckMessageIntent: AppIntent {
    static let title: LocalizedStringResource = "Проверить сообщение"
    static let description = IntentDescription(
        "ScamGuard проверяет текст на мошенничество прямо на телефоне и присылает уведомление «⚠️ Мошенники», если находит угрозу. Возвращает: scam, suspicious или safe.")
    static let openAppWhenRun = false

    @Parameter(title: "Текст сообщения")
    var text: String

    @Parameter(title: "Отправитель")
    var sender: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Проверить \(\.$text)") { \.$sender }
    }

    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        let store = SharedStore.shared
        let settings = store.settings
        let verdict = Analyzer.configured().analyze(text, sender: sender)
        let record = store.record(verdict, source: .shortcut)

        let notify = verdict.level == .scam || (verdict.level == .suspicious && settings.notifySuspicious)
        if notify {
            await Notifier.post(verdict, recordID: settings.keepHistory ? record.id : nil, lang: settings.language)
        }
        // No dialog: in a "Run Immediately" automation it would pop up for every message.
        // The user is warned by the notification above only when there is a threat.
        return .result(value: verdict.level.rawValue)
    }
}

struct ScamGuardShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: CheckMessageIntent(),
            phrases: [
                "Проверить сообщение в \(.applicationName)",
                "Check a message with \(.applicationName)",
                "\(.applicationName) хабарламаны тексер",
            ],
            shortTitle: "Проверить сообщение",
            systemImageName: "checkmark.shield"
        )
    }
}
