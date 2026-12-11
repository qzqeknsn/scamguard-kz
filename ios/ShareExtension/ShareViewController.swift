import UIKit
import SwiftUI
import UniformTypeIdentifiers
import ScamGuardCore

/// "Share → ScamGuard" from WhatsApp, Telegram, Mail, Photos...
/// Accepts text, a link or a screenshot (read with on-device OCR).
final class ShareViewController: UIViewController {
    private let model = ShareModel()

    override func viewDidLoad() {
        super.viewDidLoad()
        let root = ShareRootView(model: model) { [weak self] in
            self?.extensionContext?.completeRequest(returningItems: nil)
        }
        let host = UIHostingController(rootView: root)
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)

        let items = extensionContext?.inputItems as? [NSExtensionItem] ?? []
        Task { await model.load(items) }
    }
}

@MainActor @Observable
final class ShareModel {
    enum Phase { case loading, empty, done(Verdict, String) }
    var phase: Phase = .loading
    let lang = SharedStore.shared.settings.language

    func load(_ items: [NSExtensionItem]) async {
        var parts: [String] = []
        for item in items {
            if let s = item.attributedContentText?.string, !s.trimmed.isEmpty { parts.append(s) }
            for provider in item.attachments ?? [] {
                if let s = await text(from: provider) { parts.append(s) }
            }
        }
        // De-duplicate (apps often send the same text as both content text and attachment).
        var seen = Set<String>()
        let text = parts.map(\.trimmed).filter { !$0.isEmpty && seen.insert($0).inserted }.joined(separator: "\n")
        guard !text.isEmpty else { phase = .empty; return }

        let verdict = Analyzer.configured().analyze(text)
        SharedStore.shared.record(verdict, source: .share)
        phase = .done(verdict, text)
    }

    private func text(from provider: NSItemProvider) async -> String? {
        if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier),
           let url = try? await provider.loadItem(forTypeIdentifier: UTType.url.identifier) as? URL {
            if url.isFileURL, let image = UIImage(contentsOfFile: url.path) { return try? await TextRecognizer.recognize(image) }
            return url.absoluteString
        }
        if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
            let item = try? await provider.loadItem(forTypeIdentifier: UTType.plainText.identifier)
            if let s = item as? String { return s }
            if let d = item as? Data { return String(data: d, encoding: .utf8) }
        }
        if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
            let item = try? await provider.loadItem(forTypeIdentifier: UTType.image.identifier)
            var image: UIImage?
            if let i = item as? UIImage { image = i }
            else if let d = item as? Data { image = UIImage(data: d) }
            else if let u = item as? URL, let d = try? Data(contentsOf: u) { image = UIImage(data: d) }
            if let image { return try? await TextRecognizer.recognize(image) }
        }
        return nil
    }
}

struct ShareRootView: View {
    let model: ShareModel
    let close: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    switch model.phase {
                    case .loading:
                        ProgressView(L10n.t(.recognizing, model.lang)).padding(.top, 60)
                    case .empty:
                        ContentUnavailableView(L10n.t(.nothingRecognized, model.lang), systemImage: "text.viewfinder")
                    case .done(let verdict, let text):
                        VerdictCard(verdict: VerdictDisplay(verdict), lang: model.lang)
                        Text(text)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .card()
                        Label(L10n.t(.savedToHistory, model.lang), systemImage: "checkmark.circle")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(L10n.t(.shareExtTitle, model.lang))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button(L10n.t(.close, model.lang), action: close) }
        }
        .tint(Theme.brand)
    }
}
