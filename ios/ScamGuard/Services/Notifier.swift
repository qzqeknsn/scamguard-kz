import UserNotifications
import ScamGuardCore

/// Local "⚠️ Scam" notifications (used by the Shortcuts automation intent).
enum Notifier {
    static let recordKey = "recordID"

    @discardableResult
    static func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func isAuthorized() async -> Bool {
        let s = await UNUserNotificationCenter.current().notificationSettings()
        return s.authorizationStatus == .authorized || s.authorizationStatus == .provisional
    }

    static func post(_ v: Verdict, recordID: UUID?, lang: AppLanguage) async {
        let content = UNMutableNotificationContent()
        content.title = L10n.t(v.level == .scam ? .notifScamTitle : .notifSuspTitle, lang)
        if let t = v.scamType { content.subtitle = L10n.typeName(t, lang) }
        content.body = v.reasons(lang).prefix(2).joined(separator: "\n")
        content.sound = .default
        content.interruptionLevel = v.level == .scam ? .timeSensitive : .active
        if let recordID { content.userInfo = [recordKey: recordID.uuidString] }
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        try? await UNUserNotificationCenter.current().add(request)
    }
}
