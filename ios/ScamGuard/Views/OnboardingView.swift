import SwiftUI
import ScamGuardCore

struct OnboardingView: View {
    @Environment(AppState.self) private var state
    @State private var page = 0

    private var pages: [(String, L10n.Key, L10n.Key)] {
        [("checkmark.shield.fill", .onb1Title, .onb1Text),
         ("text.magnifyingglass", .onb2Title, .onb2Text),
         ("iphone.gen3.radiowaves.left.and.right", .onb3Title, .onb3Text)]
    }

    var body: some View {
        @Bindable var state = state
        VStack(spacing: 24) {
            Picker("", selection: $state.settings.language) {
                ForEach(AppLanguage.allCases) { Text($0.displayName).tag($0) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            TabView(selection: $page) {
                ForEach(Array(pages.enumerated()), id: \.offset) { i, p in
                    VStack(spacing: 20) {
                        Image(systemName: p.0)
                            .font(.system(size: 72))
                            .foregroundStyle(Theme.gold, .white)
                            .frame(width: 150, height: 150)
                            .background(LinearGradient(colors: [Theme.brand, Theme.brandDark], startPoint: .top, endPoint: .bottom),
                                        in: RoundedRectangle(cornerRadius: 40, style: .continuous))
                        Text(state.t(p.1)).font(.title.bold()).multilineTextAlignment(.center)
                        Text(state.t(p.2)).font(.body).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 32)
                    .tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            Button {
                if page < pages.count - 1 {
                    withAnimation { page += 1 }
                } else {
                    Task {
                        await Notifier.requestAuthorization()
                        state.settings.onboardingDone = true
                        state.tab = .protection
                    }
                }
            } label: {
                Text(page < pages.count - 1 ? state.t(.continueButton) : state.t(.start))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.horizontal)
        }
        .padding(.vertical)
    }
}
