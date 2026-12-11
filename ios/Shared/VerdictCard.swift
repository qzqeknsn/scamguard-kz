import SwiftUI
import UIKit
import ScamGuardCore

/// Data needed to draw a verdict: built from a fresh Verdict or from a history record.
struct VerdictDisplay: Hashable {
    let level: RiskLevel
    let probability: Double
    let scamType: ScamType?
    let hits: [RuleHit]
    let cleanText: String

    init(_ v: Verdict) {
        level = v.level; probability = v.probability; scamType = v.scamType; hits = v.hits; cleanText = v.cleanText
    }
    init(_ r: CheckRecord) {
        level = r.level; probability = r.probability; scamType = r.scamType; hits = r.hits; cleanText = r.cleanText
    }

    func reasons(_ lang: AppLanguage) -> [(RuleID?, String)] {
        hits.isEmpty ? [(nil, L10n.t(.noSignals, lang))] : hits.map { ($0.rule, $0.reason(lang)) }
    }
    func advice(_ lang: AppLanguage) -> [String] {
        let key: L10n.Key = level == .scam ? .adviceScam : level == .suspicious ? .adviceSuspicious : .adviceSafe
        return L10n.t(key, lang).components(separatedBy: "\n")
    }
}

/// The verdict card: gauge, title, type, reasons, advice and optional actions.
struct VerdictCard<Actions: View>: View {
    let verdict: VerdictDisplay
    let lang: AppLanguage
    @ViewBuilder var actions: () -> Actions

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 16) {
                RiskGauge(probability: verdict.probability, level: verdict.level)
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.levelName(verdict.level, lang))
                        .font(.title2.bold())
                        .foregroundStyle(Theme.color(verdict.level))
                    if let t = verdict.scamType {
                        Label(L10n.typeName(t, lang), systemImage: "tag.fill")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    Text("\(L10n.t(.risk, lang)): \(Int((verdict.probability * 100).rounded()))%")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(L10n.t(.whyTitle, lang)).font(.headline)
                ForEach(Array(verdict.reasons(lang).enumerated()), id: \.offset) { _, item in
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: item.0.map(Theme.symbol) ?? "checkmark.circle")
                            .foregroundStyle(item.0?.weight.1 == true ? Theme.color(.scam) : Color.secondary)
                            .frame(width: 22)
                        Text(item.1).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(L10n.t(.whatToDo, lang)).font(.headline)
                ForEach(Array(verdict.advice(lang).enumerated()), id: \.offset) { i, line in
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(i + 1)")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .frame(width: 22, height: 22)
                            .background(Theme.color(verdict.level), in: Circle())
                        Text(line).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            actions()
        }
        .card()
        .overlay(alignment: .top) {
            Theme.color(verdict.level).frame(height: 5).clipShape(Capsule()).padding(.horizontal, 40)
        }
    }
}

extension VerdictCard where Actions == EmptyView {
    init(verdict: VerdictDisplay, lang: AppLanguage) {
        self.init(verdict: verdict, lang: lang) { EmptyView() }
    }
}
