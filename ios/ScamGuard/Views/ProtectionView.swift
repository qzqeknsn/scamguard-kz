import SwiftUI
import UIKit
import ScamGuardCore

struct ProtectionView: View {
    @Environment(AppState.self) private var state
    @Environment(\.scenePhase) private var scenePhase
    @State private var callsOn: Bool?
    @State private var safariOn: Bool?
    @State private var syncing = false
    @State private var synced = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Text(state.t(.protIntro))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    LayerCard(symbol: "message.badge.filled.fill", color: .green,
                              title: state.t(.smsTitle), text: state.t(.smsDesc), steps: state.t(.smsSteps),
                              status: nil, button: state.t(.openSettings)) { ExtensionSync.openAppSettings() }

                    LayerCard(symbol: "bolt.badge.checkmark.fill", color: .purple,
                              title: state.t(.autoTitle), text: state.t(.autoDesc), steps: state.t(.autoSteps),
                              status: nil, button: state.t(.openShortcuts)) { ExtensionSync.openShortcuts() }

                    LayerCard(symbol: "phone.down.fill", color: .red,
                              title: state.t(.callsTitle), text: state.t(.callsDesc), steps: state.t(.callsSteps),
                              status: callsOn, button: state.t(.openSettings)) { ExtensionSync.openCallSettings() }

                    LayerCard(symbol: "safari.fill", color: .blue,
                              title: state.t(.safariTitle), text: state.t(.safariDesc), steps: state.t(.safariSteps),
                              status: safariOn, button: state.t(.openSettings)) { ExtensionSync.openAppSettings() }

                    LayerCard(symbol: "square.and.arrow.up.fill", color: .orange,
                              title: state.t(.shareTitle), text: state.t(.shareDesc), steps: state.t(.shareSteps),
                              status: nil, button: nil) {}

                    NavigationLink { BlocklistView() } label: {
                        HStack {
                            Image(systemName: "hand.raised.fill").foregroundStyle(.white)
                                .frame(width: 40, height: 40).background(.red.gradient, in: RoundedRectangle(cornerRadius: 10))
                            VStack(alignment: .leading) {
                                Text(state.t(.blocklistTitle)).font(.headline)
                                Text("\(state.blocklist.count)").font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                        }
                        .card()
                    }
                    .buttonStyle(.plain)

                    Button {
                        Task {
                            syncing = true
                            await ExtensionSync.reloadAll()
                            await refreshStatus()
                            syncing = false
                            synced = true
                        }
                    } label: {
                        HStack {
                            if syncing { ProgressView() } else { Image(systemName: synced ? "checkmark" : "arrow.triangle.2.circlepath") }
                            Text(synced ? state.t(.synced) : state.t(.syncExtensions))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    DisclosureGroup {
                        Text(state.t(.iosLimit)).font(.footnote).foregroundStyle(.secondary).padding(.top, 6)
                    } label: {
                        Label(state.t(.howItWorks), systemImage: "info.circle").font(.subheadline.weight(.semibold))
                    }
                    .card()
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(state.t(.protTitle))
            .task { await refreshStatus() }
            .onChange(of: scenePhase) { _, p in if p == .active { Task { await refreshStatus() } } }
        }
    }

    private func refreshStatus() async {
        callsOn = await ExtensionSync.callDirectoryEnabled()
        safariOn = await ExtensionSync.safariEnabled()
    }
}

private struct LayerCard: View {
    @Environment(AppState.self) private var state
    let symbol: String
    let color: Color
    let title: String
    let text: String
    let steps: String
    /// nil = iOS gives no way to read the status.
    let status: Bool?
    let button: String?
    let action: () -> Void
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(color.gradient, in: RoundedRectangle(cornerRadius: 10))
                Text(title).font(.headline)
                Spacer()
                statusBadge
            }
            Text(text).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            DisclosureGroup(isExpanded: $expanded) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(steps.components(separatedBy: "\n").enumerated()), id: \.offset) { i, step in
                        HStack(alignment: .top, spacing: 10) {
                            Text("\(i + 1)").font(.caption.bold()).foregroundStyle(.white)
                                .frame(width: 22, height: 22).background(color, in: Circle())
                            Text(step).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    if let button {
                        Button(button, action: action).buttonStyle(.borderedProminent).tint(color).padding(.top, 4)
                    }
                }
                .padding(.top, 8)
            } label: {
                Text(state.t(.stepsTitle)).font(.subheadline.weight(.semibold))
            }
        }
        .card()
    }

    @ViewBuilder private var statusBadge: some View {
        if let status {
            Text(status ? state.t(.statusOn) : state.t(.statusOff))
                .font(.caption.bold())
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background((status ? Color.green : Color.orange).opacity(0.15), in: Capsule())
                .foregroundStyle(status ? Color.green : Color.orange)
        }
    }
}

struct BlocklistView: View {
    @Environment(AppState.self) private var state
    @State private var input = ""
    @State private var note = ""
    @State private var invalid = false

    var body: some View {
        List {
            Section {
                TextField(state.t(.blocklistPlaceholder), text: $input)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onSubmit(add)
                TextField(state.t(.blocklistNote), text: $note)
                Button(state.t(.blocklistAdd), systemImage: "plus.circle.fill", action: add)
                    .disabled(input.trimmed.isEmpty)
            } footer: {
                if invalid { Text(state.t(.blocklistInvalid)).foregroundStyle(.red) }
            }

            Section {
                if state.blocklist.isEmpty {
                    Text(state.t(.blocklistEmpty)).font(.subheadline).foregroundStyle(.secondary)
                }
                ForEach(state.blocklist) { entry in
                    HStack(spacing: 12) {
                        Image(systemName: entry.kind == .phone ? "phone.fill" : "globe")
                            .foregroundStyle(.red)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.display).font(.body.monospaced())
                            if !entry.note.isEmpty { Text(entry.note).font(.caption).foregroundStyle(.secondary) }
                        }
                        Spacer()
                        Text(entry.added, format: .dateTime.day().month()).font(.caption2).foregroundStyle(.tertiary)
                    }
                }
                .onDelete { offsets in state.unblock(Set(offsets.map { state.blocklist[$0].id })) }
            }
        }
        .navigationTitle(state.t(.blocklistTitle))
        .toolbar { if !state.blocklist.isEmpty { EditButton() } }
    }

    private func add() {
        guard let entry = BlockEntry.parse(input, note: note.trimmed) else { invalid = true; return }
        invalid = false
        state.block(entry)
        input = ""; note = ""
    }
}
