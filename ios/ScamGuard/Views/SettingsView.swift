import SwiftUI
import UIKit
import ScamGuardCore

struct SettingsView: View {
    @Environment(AppState.self) private var state
    @State private var confirmWipe = false
    @State private var notificationsOn = true

    private let levels: [(L10n.Key, Double)] = [(.sensLow, 0.65), (.sensNormal, 0.5), (.sensHigh, 0.35)]

    var body: some View {
        @Bindable var state = state
        NavigationStack {
            Form {
                Section {
                    Picker(state.t(.language), selection: $state.settings.language) {
                        ForEach(AppLanguage.allCases) { Text($0.displayName).tag($0) }
                    }
                }

                Section {
                    Picker(state.t(.sensitivity), selection: $state.settings.threshold) {
                        ForEach(levels, id: \.1) { key, value in Text(state.t(key)).tag(value) }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text(state.t(.sensitivity))
                } footer: {
                    Text(state.t(.sensHint))
                }

                Section {
                    Toggle(state.t(.filterSuspicious), isOn: $state.settings.filterSuspicious)
                    Toggle(state.t(.notifySuspicious), isOn: $state.settings.notifySuspicious)
                    Toggle(state.t(.keepHistory), isOn: $state.settings.keepHistory)
                }

                Section {
                    Toggle(state.t(.blockCalls), isOn: $state.settings.blockCalls)
                        .onChange(of: state.settings.blockCalls) { _, _ in Task { await ExtensionSync.reloadAll() } }
                } footer: {
                    Text(state.t(.blockCallsHint))
                }

                Section(state.t(.notifications)) {
                    if notificationsOn {
                        Label(state.t(.statusOn), systemImage: "bell.badge.fill").foregroundStyle(.green)
                    } else {
                        Button(state.t(.notificationsAllow), systemImage: "bell") {
                            Task {
                                if await Notifier.requestAuthorization() { notificationsOn = true }
                                else { ExtensionSync.openAppSettings() }
                            }
                        }
                    }
                }

                Section(state.t(.privacyTitle)) {
                    Text(state.t(.privacyText)).font(.footnote).foregroundStyle(.secondary)
                    Button(state.t(.wipe), role: .destructive) { confirmWipe = true }
                }

                Section(state.t(.about)) {
                    LabeledContent("ScamGuard", value: appVersion)
                    LabeledContent("Engine", value: ScamModel.shared == nil ? "rules" : "TF-IDF + LogReg + rules")
                    LabeledContent("RU · KZ · EN", value: "offline")
                }
            }
            .navigationTitle(state.t(.settingsTitle))
            .confirmationDialog(state.t(.wipeConfirm), isPresented: $confirmWipe, titleVisibility: .visible) {
                Button(state.t(.delete), role: .destructive) { state.wipe() }
                Button(state.t(.cancel), role: .cancel) {}
            }
            .task { notificationsOn = await Notifier.isAuthorized() }
        }
    }

    private var appVersion: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(v) (\(b))"
    }
}
