import SwiftUI
import UIKit
import Charts
import ScamGuardCore

struct HistoryView: View {
    @Environment(AppState.self) private var state
    @State private var filter: RiskLevel?
    @State private var confirmClear = false

    private var records: [CheckRecord] {
        guard let filter else { return state.history }
        return state.history.filter { $0.level == filter }
    }

    var body: some View {
        @Bindable var state = state
        NavigationStack {
            List {
                Section { StatsHeader(stats: Stats(state.history)) }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)

                Section {
                    Picker("", selection: $filter) {
                        Text(state.t(.filterAll)).tag(RiskLevel?.none)
                        Text(state.t(.statsScam)).tag(RiskLevel?.some(.scam))
                        Text(state.t(.statsSuspicious)).tag(RiskLevel?.some(.suspicious))
                        Text(state.t(.verdictSafe)).tag(RiskLevel?.some(.safe))
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }

                Section {
                    if records.isEmpty {
                        ContentUnavailableView(state.t(.historyEmpty), systemImage: "tray")
                    }
                    ForEach(records) { record in
                        Button { state.openedRecord = record } label: { RecordRow(record: record, lang: state.lang) }
                            .buttonStyle(.plain)
                    }
                    .onDelete { offsets in state.deleteRecords(Set(offsets.map { records[$0].id })) }
                } footer: {
                    Text(state.t(.anonymisedNote))
                }
            }
            .navigationTitle(state.t(.historyTitle))
            .toolbar {
                if !state.history.isEmpty {
                    Button(role: .destructive) { confirmClear = true } label: { Image(systemName: "trash") }
                        .accessibilityLabel(state.t(.deleteAll))
                }
            }
            .confirmationDialog(state.t(.deleteAllConfirm), isPresented: $confirmClear, titleVisibility: .visible) {
                Button(state.t(.deleteAll), role: .destructive) { state.clearHistory() }
                Button(state.t(.cancel), role: .cancel) {}
            }
            .sheet(item: $state.openedRecord) { record in RecordDetail(record: record) }
            .refreshable { state.reload() }
        }
    }
}

private struct StatsHeader: View {
    @Environment(AppState.self) private var state
    let stats: Stats

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                tile(state.t(.statsChecked), stats.total, Theme.brand, "tray.full.fill")
                tile(state.t(.statsScam), stats.scam, .red, "xmark.shield.fill")
                tile(state.t(.statsSuspicious), stats.suspicious, .orange, "exclamationmark.shield.fill")
            }
            VStack(alignment: .leading, spacing: 8) {
                Text(state.t(.last7)).font(.subheadline.weight(.semibold))
                Chart(Array(stats.last7Days.enumerated()), id: \.offset) { item in
                    BarMark(x: .value("day", dayLabel(item.offset)), y: .value("n", item.element))
                        .foregroundStyle(item.element > 0 ? Color.red.gradient : Theme.brand.opacity(0.3).gradient)
                        .cornerRadius(4)
                }
                .chartYAxis(.hidden)
                .frame(height: 90)
                if !stats.byType.isEmpty {
                    Text(state.t(.byType)).font(.subheadline.weight(.semibold)).padding(.top, 4)
                    ForEach(stats.byType, id: \.0) { type, n in
                        HStack {
                            Text(L10n.typeName(type, state.lang)).font(.footnote)
                            Spacer()
                            Text("\(n)").font(.footnote.monospacedDigit().bold())
                        }
                    }
                }
            }
            .card()
        }
        .padding(.vertical, 8)
    }

    private func tile(_ title: String, _ value: Int, _ color: Color, _ symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: symbol).foregroundStyle(color)
            Text("\(value)").font(.title2.bold().monospacedDigit())
            Text(title).font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
        }
        .card()
    }

    private func dayLabel(_ index: Int) -> String {
        let day = Calendar.current.date(byAdding: .day, value: index - 6, to: Date())!
        let f = DateFormatter()
        f.locale = Locale(identifier: state.lang == .kk ? "kk_KZ" : state.lang.rawValue)
        f.setLocalizedDateFormatFromTemplate("EEEEEE")
        return f.string(from: day)
    }
}

struct RecordRow: View {
    let record: CheckRecord
    let lang: AppLanguage

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: Theme.symbol(record.level))
                .font(.title2)
                .foregroundStyle(Theme.color(record.level))
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(record.scamType.map { L10n.typeName($0, lang) } ?? L10n.levelName(record.level, lang))
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text("\(Int((record.probability * 100).rounded()))%")
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(Theme.color(record.level))
                }
                Text(record.cleanText).font(.footnote).foregroundStyle(.secondary).lineLimit(2)
                HStack(spacing: 6) {
                    Image(systemName: Theme.symbol(record.source))
                    Text(L10n.sourceName(record.source, lang))
                    Text("·")
                    Text(record.date, format: .relative(presentation: .named))
                }
                .font(.caption2)
                .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

struct RecordDetail: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss
    let record: CheckRecord

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VerdictCard(verdict: VerdictDisplay(record), lang: state.lang)
                    VStack(alignment: .leading, spacing: 8) {
                        Label(L10n.sourceName(record.source, state.lang), systemImage: Theme.symbol(record.source))
                            .font(.subheadline.weight(.semibold))
                        Text(record.date.formatted(date: .long, time: .shortened)).font(.footnote).foregroundStyle(.secondary)
                        Text(record.cleanText).font(.callout).textSelection(.enabled)
                        Text(state.t(.anonymisedNote)).font(.caption).foregroundStyle(.tertiary)
                    }
                    .card()
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .toolbar { Button(state.t(.done)) { dismiss() } }
        }
        .presentationDragIndicator(.visible)
    }
}
