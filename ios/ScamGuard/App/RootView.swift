import SwiftUI
import ScamGuardCore

struct RootView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var state = state
        if !state.settings.onboardingDone {
            OnboardingView()
        } else {
            TabView(selection: $state.tab) {
                CheckView()
                    .tabItem { Label(state.t(.tabCheck), systemImage: "text.magnifyingglass") }
                    .tag(AppTab.check)
                HistoryView()
                    .tabItem { Label(state.t(.tabHistory), systemImage: "clock.arrow.circlepath") }
                    .tag(AppTab.history)
                ProtectionView()
                    .tabItem { Label(state.t(.tabProtection), systemImage: "checkmark.shield") }
                    .tag(AppTab.protection)
                LearnView()
                    .tabItem { Label(state.t(.tabLearn), systemImage: "graduationcap") }
                    .tag(AppTab.learn)
                SettingsView()
                    .tabItem { Label(state.t(.tabSettings), systemImage: "gearshape") }
                    .tag(AppTab.settings)
            }
        }
    }
}
