import SwiftUI
import UIKit
import PhotosUI
import ScamGuardCore

struct CheckView: View {
    @Environment(AppState.self) private var state
    @State private var text = ""
    @State private var sender = ""
    @State private var source: CheckSource = .manual
    @State private var verdict: Verdict?
    @State private var photo: PhotosPickerItem?
    @State private var recognizing = false
    @State private var toast: String?
    @State private var link = ""
    @State private var linkResult: (RiskLevel, String)?
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 20) {
                        header
                        inputCard
                        if let verdict {
                            VerdictCard(verdict: VerdictDisplay(verdict), lang: state.lang) { verdictActions(verdict) }
                                .id("verdict")
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                        linkCard
                        examples
                    }
                    .padding()
                    .animation(.spring(duration: 0.4), value: verdict)
                }
                .onChange(of: verdict) { _, v in
                    if v != nil { withAnimation { proxy.scrollTo("verdict", anchor: .top) } }
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("ScamGuard")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(state.t(.done)) { focused = false }
                }
            }
            .overlay(alignment: .bottom) { toastView }
        }
        .onChange(of: photo) { _, item in if let item { Task { await recognize(item) } } }
        #if DEBUG
        .task {
            if let t = state.demoText { state.demoText = nil; text = t; try? await Task.sleep(for: .milliseconds(300)); runCheck() }
            if let l = state.demoLink { state.demoLink = nil; link = l; checkLink() }
        }
        #endif
    }

    // MARK: Header
    private var header: some View {
        HStack(spacing: 14) {
            Image(systemName: "checkmark.shield.fill")
                .font(.system(size: 34))
                .foregroundStyle(Theme.gold, .white)
                .padding(12)
                .background(LinearGradient(colors: [Theme.brand, Theme.brandDark], startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(state.t(.checkTitle)).font(.title3.bold())
                Text("RU · KZ · EN · offline").font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
        }
    }

    // MARK: Input
    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text(state.t(.checkPlaceholder))
                        .foregroundStyle(.tertiary)
                        .padding(.top, 8).padding(.leading, 5)
                }
                TextEditor(text: $text)
                    .focused($focused)
                    .frame(minHeight: 130)
                    .scrollContentBackground(.hidden)
            }
            .overlay(alignment: .center) {
                if recognizing {
                    ProgressView(state.t(.recognizing)).padding().background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                }
            }

            TextField(state.t(.senderOptional), text: $sender)
                .textContentType(.telephoneNumber)
                .font(.subheadline)
                .padding(10)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))
                .focused($focused)

            HStack(spacing: 10) {
                PasteButton(payloadType: String.self) { strings in
                    guard let s = strings.first, !s.trimmed.isEmpty else { return }
                    Task { @MainActor in
                        text = s
                        source = .clipboard
                        runCheck()
                    }
                }
                .buttonBorderShape(.capsule)
                .labelStyle(.titleAndIcon)

                PhotosPicker(selection: $photo, matching: .images) {
                    Label(state.t(.scanScreenshot), systemImage: "camera.viewfinder")
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)

                Spacer()
                if !text.isEmpty {
                    Button { clear() } label: { Image(systemName: "xmark.circle.fill").font(.title3) }
                        .foregroundStyle(.secondary)
                        .accessibilityLabel(state.t(.clear))
                }
            }

            Button(action: runCheck) {
                Label(state.t(.checkButton), systemImage: "magnifyingglass")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 14))
            .disabled(text.trimmed.isEmpty)
        }
        .card()
    }

    @ViewBuilder
    private func verdictActions(_ v: Verdict) -> some View {
        let candidates = blockCandidates(v)
        HStack(spacing: 10) {
            if !candidates.isEmpty {
                Menu {
                    ForEach(candidates, id: \.self) { entry in
                        Button(entry.display) { addToBlocklist(entry) }
                            .disabled(state.isBlocked(entry))
                    }
                } label: {
                    Label(state.t(.addToBlocklist), systemImage: "hand.raised.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.red)
            }
            if v.level != .safe {
                ShareLink(item: "\(state.t(.shareWarningText))\n\n«\(text.trimmed)»") {
                    Label(state.t(.shareWarning), systemImage: "megaphone.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
        .font(.subheadline.weight(.semibold))
    }

    // MARK: Link checker
    private var linkCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(state.t(.linkCheck), systemImage: "link").font(.headline)
            HStack {
                TextField(state.t(.linkPlaceholder), text: $link)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($focused)
                    .onSubmit(checkLink)
                    .padding(10)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))
                Button(action: checkLink) { Image(systemName: "arrow.right.circle.fill").font(.title) }
                    .disabled(link.trimmed.isEmpty)
            }
            if case let (level, message)? = linkResult {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: Theme.symbol(level)).foregroundStyle(Theme.color(level)).font(.title3)
                    Text(message).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                }
                .transition(.opacity)
            }
        }
        .card()
    }

    // MARK: Examples
    private var examples: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(state.t(.examples)).font(.headline).padding(.horizontal, 4)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(LearnContent.examples, id: \.self) { ex in
                        Button {
                            text = ex
                            sender = ""
                            source = .manual
                            runCheck()
                        } label: {
                            Text(ex)
                                .font(.footnote)
                                .multilineTextAlignment(.leading)
                                .lineLimit(4)
                                .frame(width: 220, height: 80, alignment: .topLeading)
                                .padding(12)
                                .background(.background, in: RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 4)
                .padding(.bottom, 4)
            }
        }
    }

    @ViewBuilder private var toastView: some View {
        if let toast {
            Text(toast)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(.thinMaterial, in: Capsule())
                .padding(.bottom, 12)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    // MARK: Actions
    private func runCheck() {
        focused = false
        let s = sender.trimmed
        verdict = state.check(text, sender: s.isEmpty ? nil : s, source: source)
        source = .manual
        UINotificationFeedbackGenerator().notificationOccurred(
            verdict?.level == .scam ? .error : verdict?.level == .suspicious ? .warning : .success)
    }

    private func clear() {
        text = ""; sender = ""; verdict = nil; source = .manual; photo = nil
    }

    private func checkLink() {
        let raw = link.trimmed
        guard !raw.isEmpty else { return }
        focused = false
        let analyzer = state.analyzer
        let domain = Rules.domain(of: raw.lowercased())
        if analyzer.blockedDomains.contains(where: { domain == $0 || domain.hasSuffix("." + $0) }) {
            linkResult = (.scam, RuleHit(rule: .blocklisted, match: domain).reason(state.lang))
        } else if let hit = Rules.inspect(link: raw.lowercased()) {
            let level: RiskLevel = hit.strong ? .scam : .suspicious
            linkResult = (level, hit.reason(state.lang))
        } else if Rules.isOfficial(domain) {
            linkResult = (.safe, state.t(.linkOfficial))
        } else {
            linkResult = (.suspicious, state.t(.linkUnknown))
        }
        // Dangerous links are kept in the history like messages.
        if let r = linkResult, r.0 != .safe { state.check(raw, source: .link) }
    }

    private func blockCandidates(_ v: Verdict) -> [BlockEntry] {
        var out: [BlockEntry] = []
        if let e = BlockEntry.parse(sender), !sender.trimmed.isEmpty { out.append(e) }
        for url in Rules.links(in: text.lowercased()) {
            let d = Rules.domain(of: url)
            if !Rules.isOfficial(d), !Rules.shorteners.contains(d), !out.contains(where: { $0.value == d }) {
                out.append(BlockEntry(kind: .domain, value: d))
            }
        }
        for p in PhoneNumber.find(in: text) where !out.contains(where: { $0.value == p }) {
            out.append(BlockEntry(kind: .phone, value: p))
        }
        return out
    }

    private func addToBlocklist(_ entry: BlockEntry) {
        let added = state.block(entry)
        show(added ? state.t(.added) : state.t(.alreadyAdded))
    }

    private func show(_ message: String) {
        withAnimation { toast = message }
        Task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation { toast = nil }
        }
    }

    private func recognize(_ item: PhotosPickerItem) async {
        recognizing = true
        defer { recognizing = false; photo = nil }
        guard let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data),
              let recognized = try? await TextRecognizer.recognize(image),
              !recognized.trimmed.isEmpty else {
            show(state.t(.nothingRecognized))
            return
        }
        text = recognized
        source = .screenshot
        runCheck()
    }
}
