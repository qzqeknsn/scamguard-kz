import SwiftUI
import UserNotifications
import ScamGuardCore

@main
struct ScamGuardApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var state = AppState()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(state)
                .tint(Theme.brand)
                .onAppear { delegate.state = state }
                .onChange(of: scenePhase) { _, phase in
                    // The Shortcuts intent and share extension write history while we're in the background.
                    if phase == .active { state.reload() }
                }
        }
    }
}

/// Handles taps on "⚠️ Scam" notifications: opens the record in History.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    weak var state: AppState?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard let raw = response.notification.request.content.userInfo[Notifier.recordKey] as? String,
              let id = UUID(uuidString: raw) else { return }
        await MainActor.run { state?.open(recordID: id) }
    }
}
